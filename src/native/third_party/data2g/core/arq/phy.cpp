#include "arq/phy.hpp"

#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <numeric>
#include <set>
#include <tuple>

#include "constellation/constellation.hpp"
#include "util/cancel.hpp"
#include "util/pool.hpp"
#include "cpm/cpm.hpp"
#include "dsp/dsp.hpp"
#include "waveform/dsp.hpp"
#include "generated/config.hpp"
#include "arq/nod.hpp"
#include "arq/probe.hpp"
#include "equalizer/equalizer.hpp"
#include "front/front.hpp"

namespace data2g::arq {

namespace {

using cd = std::complex<double>;

const codes::Spec& ctl_code(const Mode& m) {
    return m.is_cpm() ? codes::spec(cpm::ctl(cpm::grid_of(*m.cpm))) : codes::spec(*m.ofdm);
}

const codes::Spec& data_code(const Mode& m) { return m.is_cpm() ? codes::spec(*m.cpm) : codes::spec(*m.ofdm); }

Mat<float> row_f(std::span<const double> v) {
    Mat<float> out(1, v.size());
    std::copy(v.begin(), v.end(), out.data.begin());
    return out;
}

// A control's combined buffer leaning toward its estimated padding (codes::pad_prior).
Mat<double> with_prior(const codes::Spec& s, std::span<const double> buf) {
    Mat<double> out(1, buf.size());
    out.data = codes::add_prior_buffer(s, buf, codes::pad_prior(s, codes::info_llrs_buffer(s, buf)));
    return out;
}

// A control mask's codeword index in the control stream (a compact CONNECT's is its only codeword).
int ctl_index(const MaskId& m) {
    const int i = m.seq - SEQ_MOD;
    return i < MAX_CTL ? i : 0;
}

// phy._sure: a decoded codeword's coded bits (mapping order, as sent) as DD's
// certain posterior: 30 (1 - 2 bit), or GF(M) log-probabilities 0 / -30 per symbol.
std::vector<double> known(const codes::Spec& s, std::span<const std::uint8_t> bits) {
    if (!s.gf) {
        std::vector<double> out(bits.size());
        for (std::size_t i = 0; i < bits.size(); ++i) out[i] = 30.0 * (1 - 2.0 * bits[i]);
        return out;
    }
    const int p = s.bits_per_cu, q = 1 << p;
    const std::size_t n = bits.size() / p;
    std::vector<double> out(n * q, -30.0);
    for (std::size_t i = 0; i < n; ++i) {
        int v = 0;
        for (int b = 0; b < p; ++b) v = v << 1 | (bits[i * p + b] & 1);
        out[i * q + v] = 0.0;
    }
    return out;
}

// The buffer decode_stored decodes: `soft` (this slot's, as received) flipped by the slot's scrambling and
// combined into what is stored (nullptr: nothing) at `rv`.
std::vector<double> combined_buffer(const codes::Spec& s, int slot, int rv, std::span<const double> soft,
                                    const std::vector<double>* stored) {
    const int rvs[1] = {rv};
    Mat<double> buf;
    if (stored) {
        buf = Mat<double>(1, stored->size());
        buf.data = *stored;
    }
    Mat<double> x(1, soft.size());
    x.data = codes::plain(s, soft, slot, rv);
    codes::combine(s, buf, x, rvs);
    return std::move(buf.data);
}

// decode_stored's body for one pass: combine, decode (with the posterior if DD), check the CRC under mask m.
DecodePass decode_pass(const codes::Spec& s, bool dd, int slot, int rv, std::uint32_t m, int top,
                       std::span<const double> soft, const std::vector<double>* stored) {
    DecodePass out;
    out.buf = combined_buffer(s, slot, rv, soft, stored);
    const std::uint32_t masks[1] = {m};
    const int plain[1] = {codes::PLAIN};
    if (!dd) {
        Mat<double> b(1, out.buf.size());
        b.data = out.buf;
        auto p = codes::decode_buffer(s, b, top, masks, plain)[0];
        out.ok = p.ok;
        if (p.ok) out.data = std::move(p.data);
        return out;
    }
    auto d = codes::decode_posterior(s, {}, out.buf, top, rv);
    Mat<std::uint8_t> bits(1, d.bits.size());
    bits.data = d.bits;
    const std::uint8_t conv[1] = {static_cast<std::uint8_t>(d.ok)};
    auto p = codes::payloads(s, bits, conv, masks, plain)[0];
    out.ok = p.ok;
    if (p.ok) out.data = std::move(p.data);
    out.post = std::move(d.post);
    return out;
}

}  // namespace

bool dd_default() {
    static const bool on = [] {
        const char* v = std::getenv("DATA2G_DD");
        return !v || std::strcmp(v, "1") == 0;
    }();
    return on;
}

bool cpm_dd_default() {
    static const bool on = [] {
        const char* v = std::getenv("DATA2G_CPM_DD");
        return !v || std::strcmp(v, "1") == 0;
    }();
    return on;
}

bool pin_est_default() {
    static const bool on = [] {
        const char* v = std::getenv("DATA2G_PIN_EST");
        return !v || std::strcmp(v, "1") == 0;
    }();
    return on;
}

double monotonic() {
    return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count();
}

std::uint32_t mask_value(const MaskId& m) {
    if (m.key == 0) return m.seq == COMPACT_CONNECT.seq ? 0xC0C0C0u : 0;  // a compact CONNECT's
    const std::uint8_t b[4] = {static_cast<std::uint8_t>(m.key >> 8), static_cast<std::uint8_t>(m.key & 255),
                               static_cast<std::uint8_t>(m.direction), static_cast<std::uint8_t>(m.seq)};
    const std::uint32_t v = codes::crc32(b);
    return v ? v : 1;
}

std::vector<double> tone_scale(std::vector<double> x) {
    if constexpr (config::PROFILE == "fm") {
        const double g = std::sqrt(2.0) / config::FM_TX_PEAK;
        for (double& v : x) v *= g;
    }
    return x;
}

std::vector<double> full_scale(std::vector<double> x, const TxBurst* burst) {
    if constexpr (config::PROFILE == "fm") {
        for (double& v : x) v = std::clamp(v / config::FM_TX_PEAK, -1.0, 1.0);
        return x;
    }
    if (!burst || burst->nod || burst->probe || burst->level != 1.0 || !waveform::tx_regrowth_db(burst->submode, burst->cap)) {
        // the envelope, not the samples: w48's crests fall up to 1.8 dB between samples
        const double peak = waveform::envelope_peak(x);
        for (double& v : x) v /= peak;
        return x;
    }
    const double g = 1.0 / full_level(*burst);
    for (double& v : x) v *= g;
    const auto z = waveform::analytic(x);  // the limiter (phy.py full_scale): a smooth dip, then a sample clip
    waveform::LimiterGain lim(x.size());
    std::array<double, waveform::LimiterGain::MAX_PUSH> env;
    for (std::size_t a = 0; a < x.size(); a += env.size()) {
        const std::size_t len = std::min(env.size(), x.size() - a);
        for (std::size_t t = 0; t < len; ++t) env[t] = std::abs(z[a + t]);
        lim.push(std::span<const double>(env).first(len));
        for (std::size_t i = lim.first(); i < lim.ready(); ++i) x[i] = std::clamp(x[i] * lim[i], -1.0, 1.0);
    }
    return x;
}

std::unique_ptr<waveform::TxStream> tx_stream(const TxBurst& burst) {
    if (config::PROFILE != "hf" || burst.nod || burst.probe || burst.level != 1.0 ||
        !waveform::tx_regrowth_db(burst.submode, burst.cap))
        return nullptr;
    const Mode& md = mode_at(burst.submode);
    const std::size_t n = burst.slots.size();
    // before any encoding: what modem/cpm::tx_stream would turn away (ACE without a measured gain; a burst too short to stream, by its
    // length without the front, which is never more than its audio's) is built whole by the caller anyway
    if ((!md.is_cpm() && !md.ofdm->ace.empty() && !modem::ace_gain(*md.ofdm)) ||
        !waveform::TxStream::fits(static_cast<std::size_t>(burst_seconds(md, static_cast<int>(n), false, false) * config::FS)))
        return nullptr;
    const double gain = 1.0 / full_level(burst);
    if (md.is_cpm()) {  // as tx_audio
        const auto n_ctl = std::count_if(burst.slots.begin(), burst.slots.end(),
                                         [](const Slot& s) { return s.mask_id.seq >= SEQ_MOD; });
        std::vector<std::vector<std::uint8_t>> coded;
        for (std::size_t i = 0; i < n; ++i) {
            const auto& s = burst.slots[i];
            coded.push_back(codes::encode(static_cast<std::ptrdiff_t>(i) < n_ctl ? ctl_code(md) : data_code(md),
                                          s.payload, s.rv, mask_value(s.mask_id), static_cast<int>(i)));
        }
        std::optional<int> ch;
        if (!burst.connect_callee.empty() && n_ctl == 1 && n == 1)
            if (const auto info = cpm::connect_header_for(md.cpm->name))
                ch = config::connect_hash(burst.connect_callee, info->bits);
        return cpm::tx_stream(*md.cpm, coded, n_ctl == 2, burst.cap, ch, gain);
    }
    const auto& s = codes::spec(*md.ofdm);
    std::vector<std::uint8_t> bits;
    for (std::size_t i = 0; i < n; ++i) {
        const auto c = codes::encode(s, burst.slots[i].payload, burst.slots[i].rv, mask_value(burst.slots[i].mask_id),
                                     static_cast<int>(i));
        bits.insert(bits.end(), c.begin(), c.end());
    }
    std::optional<int> ch;
    if (!burst.connect_callee.empty() && n == 1)
        if (const auto info = modem::connect_header_for(md.ofdm->name))
            ch = config::connect_hash(burst.connect_callee, info->bits);
    return modem::tx_stream(
        codes::spread<std::uint8_t>(bits, static_cast<int>(n), md.ofdm->bits_per_cu, modem::spread_group(*md.ofdm),
                                    modem::spread_cells(*md.ofdm)), *md.ofdm,
        ch, burst.front, gain);
}

bool has_front(const TxBurst& burst) {
    const Mode& md = mode_at(burst.submode);
    if (!front::enabled()) return false;
    return md.is_cpm() ? front::is_light(md.cpm->grid) : burst.front;
}

double full_level(const TxBurst& burst) {
    const Mode& md = mode_at(burst.submode);
    double level = md.is_cpm() ? cpm::full_level(*md.cpm, burst.cap) : modem::full_level(*md.ofdm);
    if (has_front(burst)) {  // the front just under the limiter's target: never trimmed
        const double fl = md.is_cpm() ? cpm::front_level(*md.cpm, burst.cap) : modem::front_level(*md.ofdm);
        level = std::max(level, fl / config::TX_LIMITER_TARGET);
    }
    return level;
}

std::vector<double> tx_audio(const TxBurst& burst, std::string_view tx_path, std::optional<double> level) {
    if (burst.nod) {  // a nod (docs/arq.md §3b): its keyed sequence
        const auto& [meaning, key] = *burst.nod;
        return nod::waveform(nod::family(key).at(static_cast<std::size_t>(meaning)), burst.cap);
    }
    const Mode& md = mode_at(burst.submode);
    const std::size_t n = burst.slots.size();
    if (md.is_cpm()) {
        // control slots (masks >= SEQ_MOD) in the grid's short codeword; two
        // of them are one codeword at RV 0 and 1 (ARQ_DUP)
        const auto n_ctl = std::count_if(burst.slots.begin(), burst.slots.end(),
                                         [](const Slot& s) { return s.mask_id.seq >= SEQ_MOD; });
        std::vector<std::vector<std::uint8_t>> coded;
        for (std::size_t i = 0; i < n; ++i) {
            const auto& s = burst.slots[i];
            coded.push_back(codes::encode(static_cast<std::ptrdiff_t>(i) < n_ctl ? ctl_code(md) : data_code(md),
                                          s.payload, s.rv, mask_value(s.mask_id), static_cast<int>(i)));
        }
        std::optional<int> ch;
        if (!burst.connect_callee.empty() && n_ctl == 1 && n == 1)
            if (const auto info = cpm::connect_header_for(md.cpm->name))
                ch = config::connect_hash(burst.connect_callee, info->bits);
        return cpm::tx_audio(*md.cpm, coded, n_ctl == 2, burst.cap, ch);
    }
    const auto& s = codes::spec(*md.ofdm);
    std::vector<std::uint8_t> bits;
    for (std::size_t i = 0; i < n; ++i) {
        const auto c = codes::encode(s, burst.slots[i].payload, burst.slots[i].rv, mask_value(burst.slots[i].mask_id),
                                     static_cast<int>(i));
        bits.insert(bits.end(), c.begin(), c.end());
    }
    std::optional<int> ch;
    if (!burst.connect_callee.empty() && n == 1)
        if (const auto info = modem::connect_header_for(md.ofdm->name))
            ch = config::connect_hash(burst.connect_callee, info->bits);
    auto x = modem::modulate_bits(
        codes::spread<std::uint8_t>(bits, static_cast<int>(n), md.ofdm->bits_per_cu, modem::spread_group(*md.ofdm),
                                    modem::spread_cells(*md.ofdm)), *md.ofdm,
        tx_path, ch);
    if (burst.front) x = modem::with_front(std::move(x), *md.ofdm);
    const double g = level.value_or(burst.level);
    if (g != 1.0)
        for (double& v : x) v *= g;
    if (burst.probe) {
        const auto p = probe::waveform(tx_path.empty() ? std::string_view(modem::tx_path()) : tx_path, g);
        x.insert(x.end(), p.begin(), p.end());
    }
    return x;
}

const Mode& Heard::mode() const { return mode_at(ofdm ? ofdm->spec->name : cpm->spec->name); }
int Heard::n_cw() const { return ofdm ? ofdm->n_cw : static_cast<int>(cpm->soft.size()); }

std::shared_ptr<const SlotSoft> soft_bits(const Heard& r) {
    if (r.cpm) return std::make_shared<const SlotSoft>(r.cpm->soft);
    const auto soft = modem::burst_soft(*r.ofdm);
    auto out = std::make_shared<SlotSoft>();
    for (std::size_t c = 0; c < soft.rows; ++c) out->emplace_back(soft[c], soft[c] + soft.cols);
    return out;
}

namespace {

double n0_k_at(const modem::DataEstimate& est, std::size_t row, std::size_t k) {
    return est.n0_at(row, k);  // per carrier, per frame, or per data cell (scattered pilots' hot carriers)
}

}  // namespace

Measured measure(const Heard& r) {
    Measured out;
    if (r.cpm) {
        const auto& g = cpm::grid_of(*r.cpm->spec);
        const auto m = cpm::measure(g, r.cpm->E, static_cast<int>(r.cpm->E.rows), r.cpm->Z.rows ? &r.cpm->Z : nullptr);
        out.snr_est = m.snr_est;
        out.spread_est = m.spread_est;
        out.frames = m.frames;
        std::vector<cd> h(m.snr.size());
        for (std::size_t i = 0; i < h.size(); ++i) h[i] = std::sqrt(m.snr[i]);
        const std::vector<double> ones(h.size(), 1.0);
        for (std::size_t c = 0; c < CONSTS.size(); ++c) out.mi[c] = effective_mi(h, ones, CONSTS[c]);
        return out;
    }
    // effective MI against thermal noise and estimation error, not the
    // transmitter's clip noise (it belongs to the submode sent)
    const auto& R = *r.ofdm;
    const auto& est = R.est;
    std::vector<double> var(est.mse.data.size());
    const bool use_n0k = config::PROFILE == "fm" && data_mer_default();
    const auto nc = static_cast<std::size_t>(est.nc);
    if (use_n0k && nc > 0) {
        for (std::size_t row = 0; row < est.h.rows; ++row)
            for (std::size_t k = 0; k < nc; ++k) {
                const std::size_t i = row * nc + k;
                var[i] = n0_k_at(est, row, k) + est.mse.data[i];
            }
    } else {
        for (std::size_t i = 0; i < var.size(); ++i) var[i] = est.n0 + est.mse.data[i];
    }
    out.snr_est = modem::snr_db(est, R.band);
    out.spread_est = est.spread_hz;
    out.delay_est_ms = static_cast<double>(R.seen_support.second - R.seen_support.first) / config::FS * 1000;
    out.headroom = R.spec->headroom;
    out.frames = R.n_cw * R.spec->frames_per_cw;
    std::vector<double> h2(est.h.data.size());
    for (std::size_t i = 0; i < h2.size(); ++i) h2[i] = std::norm(est.h.data[i]);
    out.mi = effective_mi_all(h2, var);
    // n0_spread_db (phy.py): only a per-frame noise estimate (config::EST_WINDOW) has frames to compare
    // (per data cell, scattered pilots' hot carriers: a frame's 5 nc cells; the same every frame)
    const std::size_t per = est.n0_k.size() == static_cast<std::size_t>(est.n_f) * config::DATA_SYMS_PER_FRAME * nc
                                ? config::DATA_SYMS_PER_FRAME * nc : nc;
    if (nc > 0 && est.n0_k.size() >= 2 * per && est.n0_k.size() % per == 0) {
        std::vector<double> db(est.n0_k.size() / per);
        for (std::size_t f = 0; f < db.size(); ++f) {
            double s = 0.0;
            for (std::size_t k = 0; k < per; ++k) s += est.n0_k[f * per + k];
            db[f] = 10 * std::log10(s / static_cast<double>(per));
        }
        double mean = 0.0, ss = 0.0;
        for (double v : db) mean += v;
        mean /= static_cast<double>(db.size());
        for (double v : db) ss += (v - mean) * (v - mean);
        out.n0_spread_db = std::sqrt(ss / static_cast<double>(db.size()));  // np.std: population
    }
    return out;
}

Measured data_mer(const modem::Received& r, const std::map<int, std::vector<std::uint8_t>>& coded_bits,
                  const Measured& measured) {
    const auto& spec = *r.spec;
    const auto& est = r.est;
    const std::size_t n_rows = est.h.rows, nc = est.h.cols, N = n_rows * nc;
    if (N == 0) return measured;
    const auto* cst = constellation::find(spec.constellation);
    if (!cst) return measured;
    const auto pts = cst->points;
    const std::size_t M = pts.size();
    const double bw = 10.0 * std::log10(static_cast<double>(nc) * config::RS / config::SNR_REF_BW_HZ);

    // FM f108 >= 16-QAM is a flat-only band transmitted unclipped (headroom 40).
    const bool fm_noclip = config::PROFILE == "fm" && spec.band == "f108" && spec.bits_per_cu >= config::FM_FLAT_NOCLIP_BITS;
    const double clip_r = fm_noclip ? 0.0 : est.clip_ratio;

    std::vector<double> h2(N), base(N);
    double sig_sum = 0.0, base_sum = 0.0;
    for (std::size_t row = 0; row < n_rows; ++row) {
        const std::size_t off = row * nc;
        for (std::size_t k = 0; k < nc; ++k) {
            const std::size_t i = off + k;
            const double p = std::norm(est.h.data[i]);
            h2[i] = p;
            const double b = n0_k_at(est, row, k) + est.mse.data[i] + clip_r * p;
            base[i] = b;
            sig_sum += p;
            base_sum += b;
        }
    }
    const double sig_data = sig_sum / static_cast<double>(N);
    const double base_mean = base_sum / static_cast<double>(N);

    std::vector<std::uint8_t> ex_m(N, 0);
    double ex_err = 0.0;
    std::size_t n_ex = 0;
    if (!coded_bits.empty()) {
        // Compute all slots' cell layout once (avoiding O(n_cw * N) despread allocations).
        const std::size_t per_slot = static_cast<std::size_t>(spec.coded_bits / spec.bits_per_cu);
        const std::size_t syms = static_cast<std::size_t>(r.n_cw) * per_slot;
        std::vector<std::size_t> seq(syms);
        std::iota(seq.begin(), seq.end(), std::size_t{0});
        const auto all_cells = codes::despread<std::size_t>(seq, r.n_cw, 1, modem::spread_group(spec), modem::spread_cells(spec));
        const int bits_m = cst->m;
        for (const auto& [s, cbits] : coded_bits) {
            if (s < 0 || s >= r.n_cw || cbits.size() != static_cast<std::size_t>(spec.coded_bits)) continue;
            const std::size_t* cells = all_cells.data() + static_cast<std::size_t>(s) * per_slot;
            bool in_bounds = true;
            for (std::size_t j = 0; j < per_slot; ++j)
                if (cells[j] >= N) {
                    in_bounds = false;
                    break;
                }
            if (!in_bounds) continue;
            for (std::size_t j = 0; j < per_slot; ++j) {
                const std::size_t idx = cells[j];
                if (!ex_m[idx]) {
                    ex_m[idx] = 1;
                    ++n_ex;
                    int sym = 0;
                    for (int b = 0; b < bits_m; ++b) sym = (sym << 1) | (cbits[j * static_cast<std::size_t>(bits_m) + static_cast<std::size_t>(b)] & 1);
                    const cd yv = modem::data_row(r.raw, idx / nc)[idx % nc];
                    ex_err += std::norm(yv - est.h.data[idx] * pts[static_cast<std::size_t>(sym)]);
                }
            }
        }
    }
    const std::size_t n_u = N - n_ex;
    double v_data = 0.0;
    if (n_u == 0) {
        v_data = ex_err / static_cast<double>(N);
    } else {
        const std::size_t step = std::max<std::size_t>(1, (n_u + MER_MAX_EM_CELLS - 1) / MER_MAX_EM_CELLS);
        std::vector<std::size_t> sel;
        sel.reserve(std::min(n_u, MER_MAX_EM_CELLS));
        std::size_t u_pos = 0;
        for (std::size_t i = 0; i < N; ++i) {
            if (!ex_m[i]) {
                if (u_pos % step == 0) sel.push_back(i);
                ++u_pos;
            }
        }
        const std::size_t S = sel.size(), K = std::min(M, MER_EM_TOP_K);
        std::vector<double> d2k(S * K), bu(S), h2u(S);
        std::vector<double> d2_vec(M);
        double sum_hard = 0.0;
        for (std::size_t m = 0; m < S; ++m) {
            const std::size_t idx = sel[m];
            bu[m] = base[idx];
            h2u[m] = h2[idx];
            const cd yv = modem::data_row(r.raw, idx / nc)[idx % nc];
            if (h2u[m] > 1e-30) {
                const cd z = yv / est.h.data[idx];
                const double zr = z.real(), zi = z.imag(), h2m = h2u[m];
                for (std::size_t p = 0; p < M; ++p) {
                    const double dr = zr - pts[p].real(), di = zi - pts[p].imag();
                    d2_vec[p] = h2m * (dr * dr + di * di);
                }
            } else {
                const double y2 = std::norm(yv);
                std::fill(d2_vec.begin(), d2_vec.end(), y2);
            }
            if (M > K) std::nth_element(d2_vec.begin(), d2_vec.begin() + static_cast<std::ptrdiff_t>(K), d2_vec.end());
            double* dst = d2k.data() + m * K;
            double dmin = d2_vec[0];
            for (std::size_t k = 0; k < K; ++k) {
                dst[k] = d2_vec[k];
                if (d2_vec[k] < dmin) dmin = d2_vec[k];
            }
            sum_hard += dmin;
        }
        const double v_u_hard = sum_hard / static_cast<double>(S);
        v_data = std::max({(ex_err + v_u_hard * static_cast<double>(n_u)) / static_cast<double>(N) * 2.0,
                           base_mean, sig_data * 1e-4});
        double delta_em = std::max(0.0, (v_data - base_mean) / std::max(sig_data, 1e-30));
        for (int it = 0; it < MER_EM_ITERS; ++it) {
            double sum_e = 0.0;
            for (std::size_t m = 0; m < S; ++m) {
                const double inv_vc = 1.0 / std::max(bu[m] + delta_em * h2u[m], 1e-30);
                const double* row = d2k.data() + m * K;
                double dmin = row[0];
                for (std::size_t k = 1; k < K; ++k)
                    if (row[k] < dmin) dmin = row[k];
                double ws = 0.0, wd = 0.0;
                for (std::size_t k = 0; k < K; ++k) {
                    const double w = std::exp(-(row[k] - dmin) * inv_vc);
                    ws += w;
                    wd += w * row[k];
                }
                sum_e += wd / ws;
            }
            const double v_u = sum_e / static_cast<double>(S);
            v_data = (ex_err + v_u * static_cast<double>(n_u)) / static_cast<double>(N);
            delta_em = std::max(0.0, (v_data - base_mean) / std::max(sig_data, 1e-30));
        }
    }

    const double mer_db = 10.0 * std::log10(std::max(sig_data, 1e-30) / std::max(v_data, 1e-30)) + bw;
    const double db_fac = std::max(MER_DEADBAND_RATIO, 1.0 + 3.0 / std::sqrt(static_cast<double>(N)));
    const double excess = v_data > db_fac * base_mean ? (v_data - base_mean) : 0.0;
    const double delta = excess / std::max(sig_data, 1e-30);

    Measured out = measured;
    out.mer_db = mer_db;
    if (delta > 0.0) {
        const double snr_eff = 10.0 * std::log10(1.0 / (est.n0_snr / std::max(est.p_sig, 1e-30) + delta)) + bw;
        const double off = config::PROFILE == "fm" ? fm_mer_offset_db() : 0.0;
        out.snr_est = std::min(measured.snr_est, snr_eff + off);
        std::vector<double> var_d(N);
        if constexpr (config::PROFILE == "fm") {
            for (std::size_t row = 0; row < n_rows; ++row) {
                const std::size_t off_r = row * nc;
                for (std::size_t k = 0; k < nc; ++k) {
                    const std::size_t i = off_r + k;
                    var_d[i] = n0_k_at(est, row, k) + est.mse.data[i] + delta * h2[i];
                }
            }
        } else {
            for (std::size_t i = 0; i < N; ++i) var_d[i] = est.n0 + est.mse.data[i] + delta * h2[i];
        }
        out.mi = effective_mi_all(h2, var_d);
    }
    return out;
}

// --- ModemRx -------------------------------------------------------------------

std::optional<std::optional<Bytes>> ModemRx::reused(int slot, std::uint32_t m) const {
    if (!reader_) return std::nullopt;
    const auto it = reads_.find(slot);
    if (it == reads_.end()) return std::nullopt;
    return it->second.first == m ? std::optional<Bytes>(it->second.second) : std::nullopt;
}

std::optional<Bytes> ModemRx::note(int slot, std::uint32_t m, std::optional<Bytes> p) {
    if (p) reads_.try_emplace(slot, m, *p);
    return p;
}

void ModemRx::for_reader() {
    store_ = nullptr;
    reader_ = true;
}

std::optional<Bytes> ModemRx::decode_plain(int slot, const MaskId& mask) {
    if (auto r = reused(slot, mask_value(mask))) return *r;
    ++reads_run_;
    return note(slot, mask_value(mask), plain_read(slot, mask));
}

std::optional<Bytes> ModemRx::decode_stored(int slot, const MaskId& mask, int rv, std::optional<SoftEntry>& stored) {
    if (auto r = reused(slot, mask_value(mask))) return *r;
    ++reads_run_;
    return note(slot, mask_value(mask), stored_read(slot, mask, rv, stored));
}

std::optional<Bytes> ModemRx::decode_known(int slot, const MaskId& mask, ByteView tmpl, ByteView tmask, bool pair) {
    const int at = pair ? slot + 1 : slot;  // a pair's codeword, where a blind pair read (RV 1's slot) finds it
    if (auto r = reused(at, mask_value(mask))) return *r;
    ++reads_run_;
    return note(at, mask_value(mask), known_read(slot, mask, tmpl, tmask, pair));
}

ModemRx::ModemRx(Heard r, SoftStore* store, std::optional<double> dd_budget, std::shared_ptr<const SlotSoft> soft,
                 bool dd, Clock clock)
    : r_(std::move(r)), store_(store), soft_(std::move(soft)), dd_(dd), clock_(std::move(clock)), dd_total_(dd_budget) {
    // a partial burst's soft bits are made per ready slot as asked
    if (!soft_ && !(r_.ofdm && r_.ofdm->partial())) soft_ = soft_bits(r_);
    if (dd_budget) dd_until_ = clock_() + *dd_budget;
    const Mode& md = r_.mode();
    submode_ = std::string(md.name);
    n_cw_ = r_.n_cw();
    n_ctl_slots_ = r_.cpm ? 1 + r_.cpm->dup : 0;
    data_spec_ = &data_code(md);
    ctl_spec_ = &ctl_code(md);
}

const codes::Spec& ModemRx::spec(int slot) const { return slot < n_ctl_slots_ ? *ctl_spec_ : *data_spec_; }

bool ModemRx::dd(const codes::Spec& s) const {
    if (n_ctl_slots_)  // CPM: data slots (GF(M)), on the burst's complex bins
        return dd_ && cpm_dd_default() && r_.cpm && r_.cpm->Z.rows && s.gf;
    return dd_ && r_.ofdm && r_.ofdm->hp.rows && !s.polar;
}

bool ModemRx::late() const { return dd_until_ && clock_() >= *dd_until_; }

// The slot's soft bits on the estimate in use. A refined estimate's are
// made per slot as asked (modem::slot_soft; CPM: its coherent metric, cpm::dd_metric).
void ModemRx::make_soft(std::span<const int> slots) {
    if (soft_) return;
    std::vector<int> todo;
    for (int s : slots)
        if (!own_.count(s)) todo.push_back(s);
    if (todo.empty()) return;
    const auto& R = *r_.ofdm;
    if (!scale_made_) {
        scale_ = modem::soft_scale(R, R.est);
        scale_made_ = true;
    }
    std::vector<std::vector<double>> got(todo.size());
    pool::parallel_for(todo.size(), [&](std::size_t t) { got[t] = modem::slot_soft(R, R.est, todo[t], scale_); });
    for (std::size_t t = 0; t < todo.size(); ++t) own_[todo[t]] = std::move(got[t]);
}

std::vector<int> ModemRx::advance(Heard r, std::optional<double> budget_s) {
    if (!r.ofdm) throw std::invalid_argument("ModemRx::advance: an OFDM burst");
    r_ = std::move(r);
    // the slots decoded already need no soft bits: the rest's as asked, a whole burst's included
    soft_.reset();
    own_.clear();
    scale_made_ = false;
    memo_.clear();
    pinned_.clear();
    pairs_.clear();
    prepared_.clear();
    std::erase_if(raw_, [](const auto& kv) {
        return std::none_of(kv.second.usable.begin(), kv.second.usable.end(), [](auto u) { return u != 0; });
    });
    cur_ = DdState{nullptr, std::make_shared<std::map<int, std::vector<double>>>(), nullptr};
    sym_cache_ = {};  // its soft pilots were made on the last estimate's noise
    if (dd_total_) {
        const double left = std::max(0.0, *dd_total_ - dd_spent_);
        budget_s = budget_s ? std::min(*budget_s, left) : left;
    }
    const double t0 = clock_();
    dd_until_ = budget_s ? std::optional(t0 + *budget_s) : std::nullopt;
    std::vector<int> fresh;
    // a slot that failed mid-burst waits for the whole burst (phy.py's advance: retried on each window,
    // a failing 256l x39 burst was 110-128 LDPC tries on a Pi)
    const auto& rx = *r_.ofdm;
    const bool whole = !rx.partial();
    for (int s : modem::ready_slots(rx))
        if (!raw_.count(s) && (whole || !early_.count(s))) fresh.push_back(s);
    for (int s : fresh) decoded(s, spec(s));
    early_.insert(fresh.begin(), fresh.end());
    dd_spent_ += clock_() - t0;
    return fresh;
}

const std::vector<double>& ModemRx::slot_soft(int slot) {
    if (!cur_.refined()) {
        const int one[1] = {slot};
        make_soft(one);
        return made(slot);
    }
    auto& cache = *cur_.soft;
    auto it = cache.find(slot);
    if (it != cache.end()) return it->second;
    if (cur_.posts) return cache[slot] = cpm::dd_soft(*r_.cpm, cpm::dd_metric(*r_.cpm, *cur_.posts, slot), slot);
    return cache[slot] = modem::slot_soft(*r_.ofdm, *cur_.est, slot);
}

std::optional<Bytes> ModemRx::decode(int slot, const MaskId& mask, int rv, const SoftKey* key) {
    if (!key) return decode_plain(slot, mask);
    std::optional<SoftEntry> stored;
    if (store_) {
        auto it = store_->find(*key);
        if (it != store_->end()) stored = it->second;
    }
    auto out = decode_stored(slot, mask, rv, stored);
    if (!out && store_ && stored) (*store_)[*key] = std::move(*stored);
    return out;
}

void ModemRx::forget(const SoftKey& key) {
    if (store_) store_->erase(key);
}

std::optional<Bytes> ModemRx::early_read(int slot, std::uint32_t m, int rv) const {
    if (rv != 0 || !early_.count(slot)) return std::nullopt;
    const auto it = raw_.find(slot);
    if (it == raw_.end()) return std::nullopt;
    return codes::check(spec(slot), it->second.cands, it->second.usable, m);
}

std::optional<Bytes> ModemRx::plain_read(int slot, const MaskId& mask) {
    if (slot >= n_cw_) return std::nullopt;
    // CPM: its header says which slots are control (their own short
    // codeword); a blind ARQ_DUP pair probe on a data slot is a miss
    if (n_ctl_slots_ && (mask.seq >= SEQ_MOD) != (slot < n_ctl_slots_)) return std::nullopt;
    const std::uint32_t m = mask_value(mask);
    auto it = memo_.find({slot, m});
    if (it != memo_.end()) return it->second;
    const auto& s = spec(slot);
    const Raw& d = decoded(slot, s);
    auto got = codes::check(s, d.cands, d.usable, m);
    if (got)
        learn(slot, s, *got, 0, m);
    else if (mask.seq >= SEQ_MOD)
        got = check_pinned(slot, s, m, ctl_index(mask));  // a control (ctl_mask)
    auto& out = memo_[{slot, m}] = std::move(got);
    tried_.insert(slot);
    if (out) ok_.insert(slot);
    return out;
}

namespace {

// Raw rows' usable candidates as payload bytes, appended.
template <class R>
void add_payloads(const codes::Spec& s, const R& r, std::vector<Bytes>& out) {
    const std::size_t k = static_cast<std::size_t>(s.k), nb = static_cast<std::size_t>(s.payload_bytes);
    for (std::size_t l = 0; l < r.usable.size(); ++l) {
        if (!r.usable[l]) continue;
        Bytes p(nb, 0);
        for (std::size_t i = 0; i < 8 * nb; ++i) p[i / 8] |= static_cast<std::uint8_t>((r.cands[l * k + i] & 1) << (7 - i % 8));
        out.push_back(std::move(p));
    }
}

std::vector<Bytes> unique(std::vector<Bytes> out) {
    std::vector<Bytes> uniq;
    for (auto& p : out)
        if (std::find(uniq.begin(), uniq.end(), p) == uniq.end()) uniq.push_back(std::move(p));
    return uniq;
}

}  // namespace

std::vector<Bytes> ModemRx::raw(int slot) {
    if (slot >= n_cw_) return {};
    const auto& s = spec(slot);
    std::vector<Bytes> out;
    add_payloads(s, decoded(slot, s), out);
    // pinned candidates after the plain ones: LDPC's when it did not converge; polar's always (its list is never
    // empty). A broadcast control is one codeword per slot (CPM: one, twice at most).
    if (out.empty() || s.polar)
        for (int off : offsets(s, n_ctl_slots_ ? 0 : slot)) add_payloads(s, pinned(slot, s, off), out);
    return unique(std::move(out));
}

bool ModemRx::pair_ok(int slot) const {
    if (slot + 1 >= n_cw_) return false;
    return !n_ctl_slots_ || slot + 1 < n_ctl_slots_;
}

// Slots `slot` (RV 0) and `slot + 1` (RV 1) combined and decoded once, mask open; `off` >= 0: the payload past
// it known zero. No DD: a pair is a control, one short decode.
const ModemRx::Raw& ModemRx::paired(int slot, const codes::Spec& s, int off) {
    auto it = pairs_.find({slot, off});
    if (it != pairs_.end()) return it->second;
    auto b0 = combined_buffer(s, slot, 0, slot_soft(slot), nullptr);
    auto b1 = combined_buffer(s, slot + 1, 1, slot_soft(slot + 1), &b0);
    Mat<double> buf(1, b1.size());
    buf.data = std::move(b1);
    const auto known = off < 0 || off == EST ? std::vector<std::int8_t>{} : codes::zero_tail(s, off);
    auto d = codes::decode_buffer_raw(s, off == EST ? with_prior(s, buf.data) : buf, 1, known);
    return pairs_[{slot, off}] = Raw{std::move(d.cands.data), std::move(d.usable.data)};
}

bool ModemRx::converged(int slot, bool pair) {
    if (slot >= n_cw_ || (pair && !pair_ok(slot))) return false;
    const auto& s = spec(slot);
    if (s.polar) return false;
    const Raw& d = pair ? paired(slot, s, -1) : decoded(slot, s);
    return std::any_of(d.usable.begin(), d.usable.end(), [](auto u) { return u != 0; });
}

std::vector<Bytes> ModemRx::raw_pair(int slot) {
    if (!pair_ok(slot)) return {};
    const auto& s = spec(slot);
    std::vector<Bytes> out;
    add_payloads(s, paired(slot, s, -1), out);
    if (out.empty() || s.polar)
        for (int off : offsets(s, slot / 2)) add_payloads(s, paired(slot, s, off), out);
    return unique(std::move(out));
}

std::optional<Bytes> ModemRx::decode_pair(int slot, const MaskId& mask) {
    if (!pair_ok(slot)) return std::nullopt;
    const auto& s = spec(slot);
    const std::uint32_t m = mask_value(mask);
    std::vector<int> offs{-1};
    for (int off : offsets(s, ctl_index(mask))) offs.push_back(off);
    for (int off : offs) {
        const Raw& d = paired(slot, s, off);
        if (auto got = codes::check(s, d.cands, d.usable, m)) {
            learn(slot, s, *got, 0, m);
            learn(slot + 1, s, *got, 1, m);
            return got;
        }
    }
    return std::nullopt;
}

std::optional<Bytes> ModemRx::known_read(int slot, const MaskId& mask, ByteView tmpl, ByteView tmask, bool pair) {
    if (slot >= n_cw_ || (pair && !pair_ok(slot))) return std::nullopt;
    const auto& s = spec(slot);
    // polar only (phy.ModemRx.decode_known)
    if (!s.polar || (n_ctl_slots_ && slot >= n_ctl_slots_)) return std::nullopt;
    const std::uint32_t m = mask_value(mask);
    const auto known = codes::known_bits(s, tmpl, tmask);
    codes::Raw d;
    if (pair) {
        auto b0 = combined_buffer(s, slot, 0, slot_soft(slot), nullptr);
        auto b1 = combined_buffer(s, slot + 1, 1, slot_soft(slot + 1), &b0);
        Mat<double> buf(1, b1.size());
        buf.data = std::move(b1);
        d = codes::decode_buffer_raw(s, buf, 1, known);
    } else {
        d = codes::decode_raw_pinned(s, row_f(slot_soft(slot)), known, slot);
    }
    auto usable = d.usable.data;
    for (std::size_t l = PRIMED_PATHS; l < usable.size(); ++l) usable[l] = 0;
    auto got = codes::check(s, d.cands.data, usable, m);
    if (!got) return std::nullopt;
    // a pair's RV 1 is the same codeword: one more reception, at its own slot's scrambling
    double sc = codes::score(s, slot_soft(slot), *got, m, slot);
    if (pair) sc += codes::score(s, slot_soft(slot + 1), *got, m, slot + 1);
    if (sc < PRIMED_SCORE) {
        log_write("data2g.arq.phy", 20,
                  "primed control in slot " + std::to_string(slot) + ": CRC passed, score " + std::to_string(sc) +
                      " under " + std::to_string(PRIMED_SCORE) + " nats, dropped");
        return std::nullopt;
    }
    learn(slot, s, *got, 0, m);
    if (pair) learn(slot + 1, s, *got, 1, m);
    return got;
}

std::optional<Bytes> ModemRx::decode_repeat(int slot, const MaskId& mask, const SoftKey& key) {
    if (store_) {  // what was kept in another mode is not this burst's repeat
        auto it = store_->find(key);
        if (it != store_->end() && it->second.submode != submode_) store_->erase(it);
    }
    const bool had = coded_.count(slot) > 0;
    auto got = decode(slot, mask, 0, &key);
    if (got && !own_score(slot, mask, *got)) {
        reads_.erase(slot);  // not this burst's after all
        if (!had) coded_.erase(slot);
        return std::nullopt;
    }
    return got;
}

// The sum may decode to an earlier, different burst's codeword: it must score on this burst alone.
bool ModemRx::own_score(int slot, const MaskId& mask, ByteView payload) {
    const double sc = codes::score(spec(slot), slot_soft(slot), payload, mask_value(mask), slot);
    if (sc >= PRIMED_SCORE) return true;
    log_write("data2g.arq.phy", 20,
              "repeated control in slot " + std::to_string(slot) + ": CRC passed, score " + std::to_string(sc) +
                  " under " + std::to_string(PRIMED_SCORE) + " nats, dropped");
    return false;
}

// Control codeword i's payload offsets past which a cut (bytes of the control stream) knows it zero.
std::vector<int> ModemRx::offsets(const codes::Spec& s, int i) const {
    std::vector<int> out;
    if (s.gf) return out;  // nothing to pin (codes.decode_raw_pinned)
    if (!s.polar && pin_est_default()) return {EST};
    const std::span<const int> cuts = s.polar ? std::span<const int>(POLAR_PIN_CUTS) : std::span<const int>(PIN_CUTS);
    for (int c : cuts) {
        const int off = c - i * s.payload_bytes;
        if (off > 0 && off < s.payload_bytes && std::find(out.begin(), out.end(), off) == out.end()) out.push_back(off);
    }
    return out;
}

// The slot decoded alone with its payload past `off` bytes known zero.
const ModemRx::Raw& ModemRx::pinned(int slot, const codes::Spec& s, int off) {
    auto it = pinned_.find({slot, off});
    if (it != pinned_.end()) return it->second;
    const auto& soft = slot_soft(slot);
    codes::Raw d;
    if (off == EST) {
        const auto v = codes::add_prior(s, soft, codes::pad_prior(s, codes::info_llrs(s, soft, slot)), slot);
        Mat<float> m(1, v.size());
        m.data = v;
        const int idx[1] = {slot};
        d = codes::decode_raw(s, m, idx);
    } else {
        d = codes::decode_raw_pinned(s, row_f(soft), codes::zero_tail(s, off), slot);
    }
    return pinned_[{slot, off}] = Raw{std::move(d.cands.data), std::move(d.usable.data)};
}

// Control codeword i that failed alone, decoded again with its padding known,
// the shortest cut first; each try CRC-checked under m like any decode.
std::optional<Bytes> ModemRx::check_pinned(int slot, const codes::Spec& s, std::uint32_t m, int i) {
    for (int off : offsets(s, i)) {
        const Raw& d = pinned(slot, s, off);
        if (auto got = codes::check(s, d.cands, d.usable, m)) {
            learn(slot, s, *got, 0, m);
            return got;
        }
    }
    return std::nullopt;
}

// The slot decoded alone, mask left open, with DD while it fails to
// converge. A converged codeword is what was on air, whoever it was for: DD
// learns from it.
cpm::Pass cpm_pass(const cpm::Received& r, const codes::Spec& s, std::span<const double> soft,
                   const cpm::Posts& earlier, int slot, const std::function<bool()>& late) {
    cpm::Posts posts;
    for (const auto& [k, v] : earlier)
        if (k < slot) posts.emplace(k, v);
    std::vector<double> cur(soft.begin(), soft.end());
    codes::Posterior p;
    for (int i = 0; i <= CPM_DD_ITERS; ++i) {
        p = codes::decode_posterior(s, cur);
        if (p.ok || i == CPM_DD_ITERS || (late && late())) break;
        posts[slot] = std::move(p.post);
        cur = cpm::dd_soft(r, cpm::dd_metric(r, posts, slot), slot);
    }
    cpm::Pass out{codes::descramble(s, p.bits, slot), {static_cast<std::uint8_t>(p.ok)}, {}};
    if (p.ok) {
        Mat<std::uint8_t> b(1, p.bits.size());
        b.data = p.bits;
        out.post = known(s, codes::encode_info(s, b, 0).data);
    }
    return out;
}

cpm::PassFn cpm_pass_fn() {
    return [](const cpm::Received& r, int slot, const cpm::Posts& earlier) {
        return cpm_pass(r, codes::spec(*r.spec), r.soft[static_cast<std::size_t>(slot)], earlier, slot);
    };
}

// ModemRx._cpm_passes: every data slot's pass through `upto`, in slot order,
// each seeing only earlier passes' posteriors: the receiver's (made while the
// burst arrived, r.passes) where it has them.
void ModemRx::cpm_passes(int upto) {
    const auto& s = *data_spec_;
    for (int k = n_ctl_slots_; k <= upto; ++k) {
        if (passed_.count(k)) continue;
        const auto made = r_.cpm->passes.find(k);
        cpm::Pass p = made != r_.cpm->passes.end()
                          ? made->second
                          : cpm_pass(*r_.cpm, s, (*soft_)[static_cast<std::size_t>(k)], pass_post_, k,
                                     [this] { return late(); });
        passed_.insert(k);
        if (!p.post.empty()) {
            pass_post_[k] = p.post;
            post_.emplace(k, std::move(p.post));
        }
        raw_.emplace(k, Raw{std::move(p.cands), std::move(p.usable)});
    }
}

const ModemRx::Raw& ModemRx::decoded(int slot, const codes::Spec& s) {
    if (!raw_.count(slot) && n_ctl_slots_ && dd(s)) cpm_passes(slot);
    auto it = raw_.find(slot);
    if (it != raw_.end()) return it->second;
    const DdState saved = cur_;
    Raw out;
    for (int i = 0; i <= iters(); ++i) {
        if (!dd(s)) {
            const int idx[1] = {slot};
            auto d = codes::decode_raw(s, row_f(slot_soft(slot)), idx);
            out = {std::move(d.cands.data), std::move(d.usable.data)};
            break;
        }
        auto p = codes::decode_posterior(s, slot_soft(slot));
        out = {codes::descramble(s, p.bits, slot), {static_cast<std::uint8_t>(p.ok)}};
        if (p.ok) {
            Mat<std::uint8_t> b(1, p.bits.size());
            b.data = p.bits;
            auto coded = codes::encode_info(s, b, 0).data;
            post_[slot] = known(s, coded);
            if (!n_ctl_slots_ && r_.ofdm) coded_[slot] = std::move(coded);
            break;
        }
        if (i == iters() || late()) break;
        if (!refine(slot, s, std::move(p.post))) break;
    }
    if (std::none_of(out.usable.begin(), out.usable.end(), [](auto u) { return u != 0; })) undo(slot, saved);
    return raw_[slot] = std::move(out);
}

std::optional<Bytes> ModemRx::stored_read(int slot, const MaskId& mask, int rv, std::optional<SoftEntry>& stored) {
    if (slot >= n_cw_) return std::nullopt;
    if (n_ctl_slots_ && (mask.seq >= SEQ_MOD) != (slot < n_ctl_slots_)) return std::nullopt;
    const std::uint32_t m = mask_value(mask);
    const auto& s = spec(slot);
    tried_.insert(slot);
    if (auto p = early_read(slot, m, rv)) {  // decoded while the burst arrived
        learn(slot, s, *p, rv, m);
        ok_.insert(slot);
        return p;
    }
    if (stored && stored->submode != submode_) {  // a resend in another mode: what was kept can't combine
        log_write("data2g.arq.phy", 30,
                  format("soft bits stored in %s (slot %d rv %d), resent in %s slot %d rv %d: dropped",
                         stored->submode.c_str(), stored->slot, stored->rv, submode_.c_str(), slot, rv));
        stored.reset();
    }
    const int top = std::max(stored ? stored->top : 0, rv);
    const DdState saved = cur_;
    const std::vector<double>* kept = stored ? &stored->buf : nullptr;
    std::vector<double> buf;
    for (int i = 0; i <= iters(); ++i) {
        DecodePass ps;
        const auto pre = prepared_.find(slot);
        if (i == 0 && pre != prepared_.end() && !cur_.refined() && pre->second.rv == rv && pre->second.mask == m &&
            pre->second.had_stored == stored.has_value()) {
            ps = std::move(pre->second.pass);  // made ahead, on this same estimate and these same bits
            prepared_.erase(pre);
        } else {
            ps = decode_pass(s, dd(s), slot, rv, m, top, slot_soft(slot), kept);
        }
        buf = std::move(ps.buf);
        if (!dd(s)) {
            if (!ps.ok) break;
            learn(slot, s, ps.data, rv, m);
            ok_.insert(slot);
            return std::move(ps.data);
        }
        if (ps.ok) {
            learn(slot, s, ps.data, rv, m);
            ok_.insert(slot);
            return std::move(ps.data);
        }
        if (i == iters() || late()) break;
        // back to the codeword as sent (codes.plain: LDPC's signs flipped, GF(M)'s values permuted)
        if (!refine(slot, s, codes::plain(s, ps.post, slot, rv))) break;
    }
    prepared_.erase(slot);
    if (cur_.est != saved.est || cur_.posts != saved.posts) {
        undo(slot, saved);
        buf = combined_buffer(s, slot, rv, slot_soft(slot), kept);
    }
    if (kept && mask.seq >= SEQ_MOD) {  // a control combined (ARQ_DUP): its padding known
        for (int off : offsets(s, ctl_index(mask))) {
            Mat<double> b(1, buf.size());
            b.data = buf;
            const std::uint32_t masks[1] = {m};
            const int plain[1] = {codes::PLAIN};
            auto p = off == EST ? codes::decode_buffer(s, with_prior(s, buf), top, masks, plain)[0]
                                : codes::decode_buffer_pinned(s, b, top, codes::zero_tail(s, off), m)[0];
            if (p.ok) {
                learn(slot, s, p.data, rv, m);
                ok_.insert(slot);
                return std::move(p.data);
            }
        }
    }
    stored = SoftEntry{std::move(buf), top, submode_, slot, rv, mask};
    return std::nullopt;
}

// decode_stored's first pass for each request at once: the LDPC decodes are independent, and the session then
// asks for them one at a time. Only on the burst's own estimate (a DD re-estimate changes every slot's soft bits)
// and with every key distinct (two slots sharing one combine into the same stored buffer, in order).
void ModemRx::prepare(std::span<const DecodeRequest> reqs) {
    prepared_.clear();
    if (reqs.size() < 2 || cur_.refined() || pool::threads() < 2) return;
    std::set<SoftKey> keys;
    std::vector<const DecodeRequest*> todo;
    for (const auto& q : reqs) {
        if (q.slot >= n_cw_ || (n_ctl_slots_ && (q.mask.seq >= SEQ_MOD) != (q.slot < n_ctl_slots_))) continue;
        if (early_read(q.slot, mask_value(q.mask), q.rv)) continue;  // answered by advance()'s decode
        if (!keys.insert(q.key).second) return;
        todo.push_back(&q);
    }
    if (todo.size() < 2) return;
    {
        std::vector<int> slots;
        for (const auto* q : todo) slots.push_back(q->slot);
        make_soft(slots);
    }
    std::vector<Prepared> out(todo.size());
    try {
        pool::parallel_for(todo.size(), [&](std::size_t t) {
            const DecodeRequest& q = *todo[t];
            const std::vector<double>* kept = nullptr;
            if (store_)
                if (const auto it = store_->find(q.key); it != store_->end() && it->second.submode == submode_) kept = &it->second.buf;
            int top = q.rv;
            if (kept) top = std::max(store_->find(q.key)->second.top, q.rv);
            out[t] = {q.rv, mask_value(q.mask), kept != nullptr,
                      decode_pass(spec(q.slot), dd(spec(q.slot)), q.slot, q.rv, mask_value(q.mask), top, made(q.slot), kept)};
        });
    } catch (...) {
        return;  // the sequential decodes will meet whatever it was themselves
    }
    for (std::size_t t = 0; t < todo.size(); ++t) prepared_[todo[t]->slot] = std::move(out[t]);
}

void ModemRx::learn(int slot, const codes::Spec& s, const Bytes& payload, int rv, std::uint32_t m) {
    const bool is_ofdm = !n_ctl_slots_ && r_.ofdm;
    if (is_ofdm || dd(s)) {
        auto coded = codes::encode(s, payload, rv, m, slot);
        if (dd(s)) post_[slot] = known(s, coded);
        if (is_ofdm) coded_[slot] = std::move(coded);
    }
}

std::optional<Measured> ModemRx::measure_data(const Measured& m) {
    if (!data_mer_default() || n_ctl_slots_ || !r_.ofdm) return std::nullopt;
    const std::pair<std::size_t, double> key{coded_.size(), m.snr_est};
    if (mer_cache_ && mer_cache_->first == key) return mer_cache_->second;
    Measured out = data_mer(*r_.ofdm, coded_, m);
    mer_cache_ = {key, out};
    return out;
}

// DD after a failed decode of `slot`: its posterior joins the other slots'
// as soft pilots, the channel is re-estimated and the soft bits remade.
bool ModemRx::refine(int slot, const codes::Spec& s, std::vector<double> post) {
    ++refines_;
    post_[slot] = std::move(post);
    // The budget holds inside the work, not just between passes: a pass can cost seconds on a slow machine.
    const cancel::Expired expired = [this] { return late(); };
    const cancel::Scope scope(dd_until_ ? &expired : nullptr);
    try {
        remake_estimate(s);
        return true;
    } catch (const cancel::Cancelled&) {
        post_.erase(slot);  // a failed decode's posterior doesn't outlive the attempt
        dd_until_ = clock_();  // spent
        return false;
    }
}

// The blind pass (once), then the estimate re-made from every posterior held.
void ModemRx::remake_estimate(const codes::Spec& s) {
    if (!blind_) {
        // RV 0 slots the link has not asked about yet: parity checks alone
        // say they decoded (a resend at another RV simply fails).
        // split: one decode per slot on the pool, each stopping when it converges. Python decodes them as one
        // batch, which stops together: a burst's failing slots kept every converged one iterating to the limit.
        blind_ = true;
        if (n_ctl_slots_) {  // CPM: every slot's pass (a streaming receiver has made them)
            cpm_passes(n_cw_ - 1);
            auto cache = std::make_shared<std::map<int, std::vector<double>>>();
            cur_ = DdState{nullptr, cache, std::make_shared<const cpm::Posts>(post_)};
            return;
        }
        std::vector<int> todo;
        for (int i : modem::ready_slots(*r_.ofdm))  // a partial burst: the slots in so far
            if (!post_.count(i)) todo.push_back(i);
        make_soft(todo);
        std::vector<std::vector<double>> got(todo.size());
        std::vector<std::vector<std::uint8_t>> got_coded(todo.size());
        pool::parallel_for(todo.size(), [&](std::size_t t) {
            const auto& v = made(todo[t]);
            Mat<float> llr(1, v.size());
            std::copy(v.begin(), v.end(), llr[0]);
            const auto info = codes::decode_llrs(s, llr);
            if (info.ok[0]) {
                auto coded = codes::encode_info(s, info.bits, 0).data;
                got[t] = known(s, coded);
                got_coded[t] = std::move(coded);
            }
        });
        for (std::size_t t = 0; t < todo.size(); ++t) {
            if (!got[t].empty()) post_[todo[t]] = std::move(got[t]);
            if (!got_coded[t].empty()) coded_[todo[t]] = std::move(got_coded[t]);
        }
    }
    auto cache = std::make_shared<std::map<int, std::vector<double>>>();
    // CPM: the estimate is the posteriors themselves; each slot's metric is local (cpm::dd_metric), made as asked
    cur_ = n_ctl_slots_ ? DdState{nullptr, cache, std::make_shared<const cpm::Posts>(post_)}
                        : DdState{dd_estimate(), cache, nullptr};
}

// A failed decode's posterior can be confidently wrong, so neither it nor
// the estimate made from it outlives the attempt.
void ModemRx::undo(int slot, const DdState& saved) {
    post_.erase(slot);
    cur_ = saved;
}

// phy._dd_estimate: the burst's estimate re-made by equalizer::refine with
// post_'s soft symbols as pilots.
ModemRx::Est ModemRx::dd_estimate() const {
    const auto& R = *r_.ofdm;
    const auto& spec = *R.spec;
    const auto& est = R.est;
    const auto& pts = *constellation::find(spec.constellation);
    const int m = pts.m;
    const std::size_t M = pts.points.size(), cb = static_cast<std::size_t>(spec.coded_bits);
    std::vector<double> llr(static_cast<std::size_t>(n_cw_) * cb, 0.0);
    std::vector<std::uint8_t> have(llr.size(), 0);
    for (const auto& [s, v] : post_) {
        std::copy(v.begin(), v.end(), llr.begin() + static_cast<std::ptrdiff_t>(s * cb));
        std::fill_n(have.begin() + static_cast<std::ptrdiff_t>(s * cb), cb, 1);
    }
    const int grp = modem::spread_group(spec);
    const auto L = codes::spread<double>(llr, n_cw_, m, grp, modem::spread_cells(spec));
    const auto K = codes::spread<std::uint8_t>(have, n_cw_, m, grp, modem::spread_cells(spec));
    const std::size_t nc = R.raw.cols, rows = est.h.rows, n_sym = rows * nc;
    const double g = est.gain, p = est.p_sig;
    Mat<cd> z(rows, nc);
    Mat<double> w(rows, nc);
    SymCache& cache = sym_cache_;
    if (cache.valid.size() != n_sym) {
        cache.L.assign(n_sym * static_cast<std::size_t>(m), 0.0);
        cache.z.assign(n_sym, 0.0);
        cache.w.assign(n_sym, 0.0);
        cache.valid.assign(n_sym, 0);
    }
    // Per-symbol soft pilots: independent across j, parallelized in chunks.
    // Converged codewords (all |L| >= 30) take an O(m) hard-bit fast path;
    // soft symbols use factorized bit probabilities (m exp calls instead of M).
    constexpr std::size_t CHUNK = 256;
    const std::size_t n_chunks = (n_sym + CHUNK - 1) / CHUNK;
    pool::parallel_for(n_chunks, [&](std::size_t ci) {
        cancel::check();
        const std::size_t j0 = ci * CHUNK;
        const std::size_t j1 = std::min(n_sym, j0 + CHUNK);
        double p0[8], p1[8], prob[256];
        for (std::size_t j = j0; j < j1; ++j) {
            // no posterior for this symbol's codeword: no soft pilot (z, w stay 0), whatever the math says
            if (!K[j * m]) continue;
            const std::size_t row = j / nc, c = j % nc;
            double* cL = &cache.L[j * static_cast<std::size_t>(m)];
            if (cache.valid[j] && std::equal(cL, cL + m, &L[j * m])) {
                z[row][c] = cache.z[j];
                w[row][c] = cache.w[j];
                continue;
            }
            std::copy(&L[j * m], &L[j * m] + m, cL);
            cache.valid[j] = 1;
            cache.z[j] = 0.0;
            cache.w[j] = 0.0;
            bool all_hard = true;
            std::size_t hard_idx = 0;
            for (int b = 0; b < m; ++b) {
                const double lj = L[j * m + b];
                if (std::abs(lj) < 30.0) {
                    all_hard = false;
                    break;
                }
                hard_idx = (hard_idx << 1) | (lj < 0.0 ? 1u : 0u);
            }
            cd x = 0.0;
            double v = 0.0;
            if (all_hard) {
                x = pts.points[hard_idx];
                v = 0.0;
            } else {
                for (int b = 0; b < m; ++b) {
                    const double l = std::clamp(L[j * m + b], -30.0, 30.0);
                    p1[b] = 1.0 / (1.0 + std::exp(l));
                    p0[b] = 1.0 - p1[b];
                }
                prob[0] = 1.0;
                std::size_t cur = 1;
                for (int b = 0; b < m; ++b) {
                    const double q0 = p0[b], q1 = p1[b];
                    for (std::size_t a = cur; a-- > 0;) {
                        const double pa = prob[a];
                        prob[2 * a] = pa * q0;
                        prob[2 * a + 1] = pa * q1;
                    }
                    cur *= 2;
                }
                double e2 = 0.0;
                for (std::size_t a = 0; a < M; ++a) {
                    const double pa = prob[a];
                    x += pa * pts.points[a];
                    e2 += pa * std::norm(pts.points[a]);
                }
                v = std::max(e2 - std::norm(x), 0.0);
            }
            if (!(std::abs(x) > 1e-3)) continue;
            cache.z[j] = modem::data_row(R.raw, row)[c] / (g * x);
            // modem::noise_var's with |h|^2 at its expectation g^2 p, plus the soft symbol's own variance
            const double n0 = est.n0_at(row, c);
            cache.w[j] = g * g * std::norm(x) / (n0 + est.clip_ratio * (g * g) * p + g * g * p * v);
            z[row][c] = cache.z[j];
            w[row][c] = cache.w[j];
        }
    });
    Mat<cd> h;
    Mat<double> mse;
    if (R.sc) {  // scattered pilots (modem::ScInfo): the cells at their own symbols
        std::tie(h, mse) = modem::sc_refine(R, z, w);
    } else {
        const auto t = modem::symbol_times(R);
        std::tie(h, mse) = equalizer::refine(R.hp, t.pilots, z, w, t.rows, R.support, est.p_sig, est.filter_spread_hz,
                                             est.n0, equalizer::bb(config::band(spec.band)), est.slack);
    }
    auto out = std::make_shared<modem::DataEstimate>(est);
    for (std::size_t i = 0; i < h.data.size(); ++i) {
        out->h.data[i] = g * h.data[i];
        out->mse.data[i] = g * g * mse.data[i];
    }
    return out;
}

}  // namespace data2g::arq
