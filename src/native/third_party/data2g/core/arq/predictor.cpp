#include "arq/predictor.hpp"


#include <algorithm>
#include <array>
#include <bit>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <limits>
#include <stdexcept>
#include <string>
#include <string_view>
#include <utility>

#include "arq/burst.hpp"
#include "arq/modes.hpp"
#include "arq/phy.hpp"
#include "config/config.hpp"
#include "cpm/cpm.hpp"
#include "dsp/dsp.hpp"
#include "modem/modem.hpp"
#include "util/pool.hpp"
#include "util/simd.hpp"
#include "waveform/ofdm.hpp"

namespace data2g::arq {

namespace {

const tables::CapacityTable& table(std::string_view constellation) {
    const auto family = const_family(constellation);
    for (const auto& t : tables::CAPACITY)
        if (t.name == family) return t;
    throw std::out_of_range("no capacity table for " + std::string(constellation));
}

// np.interp, one point.
double interp(double x, std::span<const double> xp, std::span<const double> fp) {
    const std::size_t n = xp.size();
    if (x > xp[n - 1]) return fp[n - 1];
    if (x < xp[0]) return fp[0];
    const std::size_t j = static_cast<std::size_t>(std::upper_bound(xp.begin(), xp.end(), x) - xp.begin()) - 1;
    if (j == n - 1 || xp[j] == x) return fp[j];
    const double slope = (fp[j + 1] - fp[j]) / (xp[j + 1] - xp[j]);
    return slope * (x - xp[j]) + fp[j];
}

double sigmoid(double z) { return 1 / (1 + std::exp(-z)); }

}  // namespace

std::string_view const_family(std::string_view name) {
    if (name.starts_with("c64")) return "c64-snr18";
    if (name.starts_with("c256")) return "c256-snr26";
    return name;
}

double capacity(double snr_db, std::string_view constellation) {
    return interp(snr_db, tables::CAPACITY_GRID, table(constellation).mi);
}

double inv_capacity(double mi, std::string_view constellation) {
    const auto& t = table(constellation).mi;
    if (mi >= t.back() - 1e-5) return std::numeric_limits<double>::infinity();
    return interp(mi, t, tables::CAPACITY_GRID);
}

double band_bw_db(std::string_view band) {
    const auto& b = config::band(band);
    return 10.0 * std::log10(static_cast<double>(b.nc) * config::RS / config::SNR_REF_BW_HZ);
}

bool data_mer_default() {
    static const bool on = [] {
        const char* v = std::getenv("DATA2G_DATA_MER");
        return !v || std::strcmp(v, "1") == 0;
    }();
    return on;
}

double fm_mer_offset_db() {
    static const double off = [] {
        const char* v = std::getenv("DATA2G_FM_MER_OFFSET");
        return v && *v ? std::strtod(v, nullptr) : 2.0;
    }();
    return off;
}

double peak_db(std::string_view mode, int cap) {
    if (cap < 0 || cap > 2) throw std::out_of_range("no bandwidth cap " + std::to_string(cap));
    for (const auto& p : tables::MODE_PEAK_DB)
        if (p.mode == mode) return p.db[cap];
    throw std::out_of_range("no peak for mode " + std::string(mode));
}

std::array<double, 2> band_span_hz(std::string_view band) {
    if (const auto* g = cpm::grid(band)) return {g->f0 - g->bp, g->f0 + (g->m - 1) * g->rate + g->bp};
    auto f = waveform::band(band).freqs;
    std::sort(f.begin(), f.end());
    const double half = f.size() > 1 ? (f[1] - f[0]) / 2.0 : 25.0;
    return {static_cast<double>(f.front()) - half, static_cast<double>(f.back()) + half};
}

namespace {
double band_level(const std::array<double, 5>& db, std::string_view band) {
    const auto [lo, hi] = band_span_hz(band);
    double num = 0.0, den = 0.0;
    for (std::size_t i = 0; i < NOISE_BANDS_HZ.size(); ++i) {
        const double w = std::max(0.0, std::min(hi, NOISE_BANDS_HZ[i][1]) - std::max(lo, NOISE_BANDS_HZ[i][0]));
        num += w * std::pow(10.0, db[i] / 10);
        den += w;
    }
    if (den <= 0) return dsp::quantile(std::vector<double>(db.begin(), db.end()), 0.5);
    return 10 * std::log10(num / den);
}
}  // namespace

double noise_shift_db(const std::optional<NoiseLevels>& noise, std::string_view measured_band, std::string_view band,
                      double tail_weight, double deadband_db) {
    if (!noise) return 0.0;
    std::array<double, 5> loud{};
    for (std::size_t i = 0; i < loud.size(); ++i) loud[i] = noise->db[i] + noise->tail_db[i];
    const double med = band_level(noise->db, band) - band_level(noise->db, measured_band);
    const double l = band_level(loud, band) - band_level(loud, measured_band);
    const double shift = std::max(0.0, med) + tail_weight * std::max(0.0, l - std::max(0.0, med));
    return shift >= deadband_db ? shift : 0.0;
}

Measured shifted(const Measured& m, double shift_db) {
    if (shift_db == 0.0) return m;
    Measured out = m;
    out.snr_est -= shift_db;
    for (std::size_t i = 0; i < CONSTS.size(); ++i) {
        const auto& t = table(CONSTS[i]);
        const double snr = interp(m.mi[i], t.mi, tables::CAPACITY_GRID);  // the curve is increasing
        out.mi[i] = interp(snr - shift_db, tables::CAPACITY_GRID, t.mi);
    }
    return out;
}

double harq_boost_db(const Mode& m, std::span<const std::pair<int, double>> txs, double cur_mi) {
    if (txs.empty()) return 0.0;
    const auto cf = m.is_cpm() ? std::string_view("gray-qam4") : const_family(m.ofdm->constellation);
    const auto& tab = table(cf).mi;
    const double lo = tab.front() + HARQ_MI_FLOOR, hi = tab.back() - HARQ_MI_CEIL_MARGIN;
    const double snr_cur = interp(std::clamp(cur_mi, lo, hi), tab, tables::CAPACITY_GRID);
    const int cyc = rv_cycle(m);
    const int rv_next = ((txs.back().first % cyc + cyc) % cyc + 1) % cyc;
    const double B = mother_blocks(m);
    struct Seg {
        double a, b, g;
    };
    std::vector<Seg> segs;
    std::vector<double> pts{0.0, B};
    auto add_tx = [&](int rv, double mi) {
        const double g = std::pow(10.0, interp(std::clamp(mi, lo, hi), tab, tables::CAPACITY_GRID) / 10.0);
        double a = std::fmod(static_cast<double>((rv % cyc + cyc) % cyc), B);
        double rem = 1.0;
        while (rem > 1e-9) {
            const double step = std::min(rem, B - a);
            const double b = a + step;
            segs.push_back({a, b, g});
            pts.push_back(a);
            pts.push_back(b);
            rem -= step;
            a = std::abs(b - B) < 1e-9 ? 0.0 : b;
        }
    };
    for (const auto& [rv, mi] : txs) add_tx(rv, mi);
    add_tx(rv_next, cur_mi);
    std::sort(pts.begin(), pts.end());
    double mi_comb = 0.0;
    for (std::size_t i = 0; i + 1 < pts.size(); ++i) {
        const double w = pts[i + 1] - pts[i];
        if (w < 1e-9) continue;
        const double mid = 0.5 * (pts[i] + pts[i + 1]);
        double g_tot = 0.0;
        for (const auto& s : segs)
            if (s.a <= mid && mid < s.b) g_tot += s.g;
        if (g_tot > 0.0) mi_comb += w * interp(10.0 * std::log10(g_tot), tables::CAPACITY_GRID, tab);
    }
    mi_comb = std::min(hi, mi_comb * (1.0 - HARQ_IR_LOSS));
    const double snr_eq = interp(mi_comb, tab, tables::CAPACITY_GRID);
    return std::clamp(snr_eq - snr_cur, 0.0, HARQ_MAX_BOOST_DB);
}

double effective_mi(std::span<const std::complex<double>> h, std::span<const double> var,
                    std::string_view constellation) {
    if (h.size() != var.size() || h.empty()) throw std::invalid_argument("effective_mi: h and var must match");
    const auto& t = table(constellation);
    std::vector<double> mi(h.size());
    for (std::size_t i = 0; i < h.size(); ++i) {
        const double a = std::abs(h[i]);
        const double snr = 10 * std::log10(std::max(a * a / var[i], 1e-6));
        mi[i] = interp(snr, tables::CAPACITY_GRID, t.mi);
    }
    return dsp::pairwise_sum(mi) / static_cast<double>(mi.size());
}

std::array<double, CONSTS.size()> effective_mi_all(std::span<const double> h2, std::span<const double> var) {
    if (h2.size() != var.size() || h2.empty()) throw std::invalid_argument("effective_mi_all: h2 and var must match");
    const auto& grid = tables::CAPACITY_GRID;
    const std::size_t gn = grid.size();
    const double g0 = grid[0], g1 = grid[gn - 1];
    const double inv_step = static_cast<double>(gn - 1) / (g1 - g0);
    std::array<const double*, CONSTS.size()> tbl{};
    for (std::size_t c = 0; c < CONSTS.size(); ++c) tbl[c] = table(CONSTS[c]).mi.data();
    std::array<double, CONSTS.size()> sum{};
    const std::size_t N = h2.size();
    for (std::size_t i = 0; i < N; ++i) {
        const double snr = 10.0 * std::log10(std::max(h2[i] / var[i], 1e-6));
        if (snr <= g0) {
            for (std::size_t c = 0; c < CONSTS.size(); ++c) sum[c] += tbl[c][0];
        } else if (snr >= g1) {
            for (std::size_t c = 0; c < CONSTS.size(); ++c) sum[c] += tbl[c][gn - 1];
        } else {
            const double pos = (snr - g0) * inv_step;
            const auto j = std::min(static_cast<std::size_t>(pos), gn - 2);
            const double frac = (snr - grid[j]) / (grid[j + 1] - grid[j]);
            for (std::size_t c = 0; c < CONSTS.size(); ++c) sum[c] += tbl[c][j] + frac * (tbl[c][j + 1] - tbl[c][j]);
        }
    }
    std::array<double, CONSTS.size()> out{};
    const double inv_n = 1.0 / static_cast<double>(N);
    for (std::size_t c = 0; c < CONSTS.size(); ++c) out[c] = sum[c] * inv_n;
    return out;
}

std::vector<double> outcome_inputs(const Measured& m, std::string_view band, double gap, double seconds,
                                   const Prev* prev, std::span<const std::string_view> bands, bool energy) {
    std::vector<double> x = {m.snr_est, std::log(0.05 + m.spread_est), m.delay_est_ms};
    x.insert(x.end(), m.mi.begin(), m.mi.end());
    x.push_back(m.headroom);
    x.push_back(std::log2(m.frames));
    for (const auto b : bands) x.push_back(b == band ? 1.0 : 0.0);
    const Measured& pm = prev ? prev->m : m;
    const std::string_view pb = prev ? std::string_view(prev->band) : band;
    const double age = prev ? prev->age : 0.0;
    x.push_back(prev ? 1.0 : 0.0);
    x.insert(x.end(), pm.mi.begin(), pm.mi.end());
    x.push_back(pm.snr_est);
    x.push_back(std::log(0.05 + pm.spread_est));
    x.push_back(std::log2(1 + age));
    x.push_back(pb == band ? 1.0 : 0.0);
    x.push_back(std::log2(pm.frames));
    x.push_back(gap);
    x.push_back(std::log2(seconds));
    if (energy) {
        const std::array<double, 3> e = m.energy.value_or(std::array<double, 3>{});
        x.insert(x.end(), e.begin(), e.end());
    }
    return x;
}

namespace {

// Dense matmul accumulation: o[b, j] += sum_{i=0}^{in-1} h[b, i] * W[i, j].
// Streams W once (i outer) and unrolls 4 batch rows per i so each W[i, j] load is reused 4x
// while preserving the exact i = 0..in-1 accumulation order (0 ULP vs scalar).
DATA2G_SIMD_CLONES void dense_accum(const float* __restrict W, const float* __restrict h, float* __restrict o,
                                    std::size_t B, std::size_t in, std::size_t out) {
    for (std::size_t i = 0; i < in; ++i) {
        const float* __restrict w = W + i * out;
        std::size_t b = 0;
        for (; b + 4 <= B; b += 4) {
            const float h0 = h[(b + 0) * in + i];
            const float h1 = h[(b + 1) * in + i];
            const float h2 = h[(b + 2) * in + i];
            const float h3 = h[(b + 3) * in + i];
            float* __restrict o0 = o + (b + 0) * out;
            float* __restrict o1 = o + (b + 1) * out;
            float* __restrict o2 = o + (b + 2) * out;
            float* __restrict o3 = o + (b + 3) * out;
            for (std::size_t j = 0; j < out; ++j) {
                const float wj = w[j];
                o0[j] += h0 * wj;
                o1[j] += h1 * wj;
                o2[j] += h2 * wj;
                o3[j] += h3 * wj;
            }
        }
        for (; b < B; ++b) {
            const float hi = h[b * in + i];
            float* __restrict ob = o + b * out;
            for (std::size_t j = 0; j < out; ++j) ob[j] += hi * w[j];
        }
    }
}

// Branch-free SIMD-vectorizable bias add + float32 tanh via Lambert's continued-fraction
// Pade [13/12] approximant on [-8.5, 8.5] (max error 3.0e-7, well within LOGIT_TOL).
DATA2G_SIMD_CLONES void bias_act(float* __restrict o, const float* __restrict bias, std::size_t B, std::size_t out,
                                 bool act) {
    if (!act) {
        for (std::size_t b = 0; b < B; ++b) {
            float* __restrict ob = o + b * out;
            for (std::size_t j = 0; j < out; ++j) ob[j] += bias[j];
        }
        return;
    }
    for (std::size_t b = 0; b < B; ++b) {
        float* __restrict ob = o + b * out;
        for (std::size_t j = 0; j < out; ++j) {
            const float x = ob[j] + bias[j];
            float xc = simd::pick(x < -8.5f, -8.5f, x);
            xc = simd::pick(xc > 8.5f, 8.5f, xc);
            const float u = xc * xc;
            const float num =
                1.0f + u * (1.466666667e-01f +
                            u * (5.217391304e-03f +
                                 u * (6.625258799e-05f +
                                      u * (3.228683625e-07f +
                                           u * (5.179706351e-10f + u * 1.264885556e-13f)))));
            const float den =
                1.0f + u * (4.800000000e-01f +
                            u * (3.188405797e-02f +
                                 u * (6.625258799e-04f +
                                      u * (5.230467473e-06f +
                                           u * (1.519380530e-08f + u * 1.151045856e-11f)))));
            float y = (xc * num) / den;
            y = simd::pick(y < -1.0f, -1.0f, y);
            y = simd::pick(y > 1.0f, 1.0f, y);
            ob[j] = y;
        }
    }
}

// One dense layer over a batch: h (B, L.in) row-major -> (B, L.out), tanh if `act`.
std::vector<float> dense(const tables::MlpLayer& L, const std::vector<float>& h, std::size_t B, bool act) {
    const std::size_t in = static_cast<std::size_t>(L.in), out = static_cast<std::size_t>(L.out);
    std::vector<float> o(B * out, 0.0f);
    dense_accum(L.W.data(), h.data(), o.data(), B, in, out);
    bias_act(o.data(), L.b.data(), B, out, act);
    return o;
}

// Batched CNP encoding of B inputs (each with its log2(seconds) column dropped here).
std::vector<float> cnp_encode_batch(const tables::CnpModel& C, std::span<const std::vector<double>> xs) {
    const std::size_t B = xs.size(), nin = C.mean.size();
    std::vector<float> h(B * nin);
    for (std::size_t b = 0; b < B; ++b) {
        const auto& x = xs[b];
        if (x.size() != nin + 1) throw std::invalid_argument("outcome_logits: wrong input size");
        float* hb = h.data() + b * nin;
        for (std::size_t i = 0, k = 0; i < x.size(); ++i)
            if (static_cast<int>(i) != C.secs_col) hb[k] = static_cast<float>((x[i] - C.mean[k]) / C.std[k]), ++k;
    }
    for (const auto& L : C.enc) h = dense(L, h, B, true);
    return h;
}

// Head logits (P(usable), P(codeword)) per (mode, log2 seconds) query from one encoding.
// Hoists z @ W_head0[0:nz, :] once per encoding instead of repeating it B times, and splits
// large query batches across the thread pool (each row is independent -> bit-exact).
std::vector<std::array<double, 2>> cnp_heads(const tables::CnpModel& C, const float* z, std::size_t nz,
                                             const std::vector<std::pair<int, double>>& q) {
    const std::size_t nd = static_cast<std::size_t>(C.n_desc), nq = nd + 1, B = q.size();
    if (B == 0) return {};
    const auto& L0 = C.head[0];
    const std::size_t out0 = static_cast<std::size_t>(L0.out);
    std::vector<float> base(out0, 0.0f);
    dense_accum(L0.W.data(), z, base.data(), 1, nz, out0);
    std::vector<std::array<double, 2>> out(B);
    const std::size_t n_chunks = B >= 32 ? std::min<std::size_t>(4, (B + 15) / 16) : 1;
    const std::size_t chunk = (B + n_chunks - 1) / n_chunks;
    auto run_chunk = [&](std::size_t ci) {
        const std::size_t b0 = ci * chunk;
        const std::size_t b1 = std::min(B, b0 + chunk);
        if (b0 >= b1) return;
        const std::size_t bc = b1 - b0;
        std::vector<float> h_q(bc * nq);
        for (std::size_t b = 0; b < bc; ++b) {
            float* r = h_q.data() + b * nq;
            const float* d = C.desc.data() + static_cast<std::size_t>(q[b0 + b].first) * nd;
            std::copy(d, d + nd, r);
            r[nd] = static_cast<float>(q[b0 + b].second);
        }
        std::vector<float> h(bc * out0);
        for (std::size_t b = 0; b < bc; ++b) std::copy(base.begin(), base.end(), h.data() + b * out0);
        dense_accum(L0.W.data() + nz * out0, h_q.data(), h.data(), bc, nq, out0);
        bias_act(h.data(), L0.b.data(), bc, out0, C.head.size() > 1);
        for (std::size_t l = 1; l < C.head.size(); ++l) h = dense(C.head[l], h, bc, l + 1 < C.head.size());
        for (std::size_t b = 0; b < bc; ++b) out[b0 + b] = {h[2 * b], h[2 * b + 1]};
    };
    if (n_chunks == 1) run_chunk(0);
    else pool::parallel_for(n_chunks, run_chunk);
    return out;
}

bool is_cnp(int model) { return (model == 0 && tables::OUTCOME_IS_CNP) || (model == 2 && tables::OUTCOME_FAST_IS_CNP); }
// the CNP of model 0 (installed) or 2 (the fast region's)
const tables::CnpModel& cnp_of(int model) { return model == 2 ? tables::OUTCOME_FAST_CNP : tables::OUTCOME_CNP; }
bool energy_of(int model) {
    return model == 1 ? tables::OUTCOME_GATE_ENERGY : model == 2 ? tables::OUTCOME_FAST_ENERGY : tables::OUTCOME_ENERGY;
}

}  // namespace

std::vector<std::vector<double>> outcome_logits_batch(const std::vector<std::vector<double>>& xs, int model) {
    const auto& members = model == 1   ? tables::OUTCOME_GATE_MEMBERS
                          : model == 2 ? tables::OUTCOME_FAST_MEMBERS
                                       : tables::OUTCOME_MEMBERS;
    if (is_cnp(model)) {  // every mode at each input's own burst length
        const std::size_t n = tables::OUTCOME_MODES.size();
        const auto& C = cnp_of(model);
        const std::size_t nz = static_cast<std::size_t>(C.enc.back().out);
        const auto zs = cnp_encode_batch(C, xs);
        std::vector<std::vector<double>> out;
        out.reserve(xs.size());
        for (std::size_t b = 0; b < xs.size(); ++b) {
            std::vector<std::pair<int, double>> q(n);
            const double lsec = xs[b][static_cast<std::size_t>(C.secs_col)];
            for (std::size_t k = 0; k < n; ++k) q[k] = {static_cast<int>(k), lsec};
            const auto z = cnp_heads(C, zs.data() + b * nz, nz, q);
            std::vector<double> row(2 * n);
            for (std::size_t k = 0; k < n; ++k) row[k] = z[k][0], row[n + k] = z[k][1];
            out.push_back(std::move(row));
        }
        return out;
    }
    if (members.empty()) throw std::invalid_argument("outcome_logits: no such model shipped");
    const std::size_t B = xs.size();
    std::vector<std::vector<double>> psum(B);
    for (const auto& mem : members) {
        const std::size_t n_in = mem.mean.size();
        std::vector<float> h(B * n_in);  // (B, width) row-major
        for (std::size_t b = 0; b < B; ++b) {
            if (xs[b].size() != n_in) throw std::invalid_argument("outcome_logits: wrong input size");
            for (std::size_t i = 0; i < n_in; ++i) h[b * n_in + i] = static_cast<float>((xs[b][i] - mem.mean[i]) / mem.std[i]);
        }
        for (std::size_t l = 0; l < mem.layers.size(); ++l) h = dense(mem.layers[l], h, B, l + 1 < mem.layers.size());
        const std::size_t n_out = h.size() / std::max<std::size_t>(B, 1);
        for (std::size_t b = 0; b < B; ++b) {
            if (psum[b].empty()) psum[b].assign(n_out, 0.0);
            for (std::size_t j = 0; j < n_out; ++j)
                psum[b][j] += sigmoid(std::clamp(static_cast<double>(h[b * n_out + j]), -40.0, 40.0));
        }
    }
    for (auto& row : psum)
        for (auto& v : row) {
            const double p = std::clamp(v / static_cast<double>(members.size()), 1e-9, 1 - 1e-9);
            v = std::log(p / (1 - p));
        }
    return psum;
}

std::vector<double> outcome_logits(std::span<const double> x, int model) {
    return outcome_logits_batch({std::vector<double>(x.begin(), x.end())}, model)[0];
}

// FM (predictor.py fm_outcome, which has the measurements): no outcome model
// has seen an FM channel; each mode's threshold table row (MODE_THRESHOLDS,
// FM's own: snr_est at its 10% knee, static / flutter / mobile / worst) is
// P = 0.9. Steady noise (the shifter's median n0_spread_db under
// FM_FADING_SPREAD_DB): the static column, FM_SLOPE_STEADY logits per dB;
// fading: the mobile column, FM_SLOPE_FADING. A reading on another band is
// moved by the bands' snr_est offsets on the same channel.
namespace {
constexpr bool FM_THRESHOLD = config::PROFILE == "fm";
constexpr double FM_SLOPE_STEADY = 1.50, FM_SLOPE_FADING = 0.51;  // the calibration's fit (predictor.py)
constexpr double FM_FADING_SPREAD_DB = 1.0;  // predictor.py: flutter reaches 0.7

double fm_band_offset_db(std::string_view band) {  // snr_est against f55's, same channel (predictor.py)
    if (band == "w") return 0.8;
    if (band == "n10" || band == "f108") return -3.9;
    return 0.0;
}

// on steady noise, a reading on another band moved this much more for a mode on it (predictor.py)
double fm_steady_offset_db(std::string_view band) { return band == "f108" ? -1.0 : 0.0; }

Outcome fm_outcome(const Measured& meas, int mode, std::string_view measured_band) {
    const auto& row = tables::MODE_THRESHOLDS[static_cast<std::size_t>(mode)];
    const Mode* m = arq::mode(row.name);
    double snr = meas.snr_est;
    const bool fading = meas.n0_spread_db >= FM_FADING_SPREAD_DB;
    if (data_mer_default() && m && !measured_band.empty() && m->band == measured_band && !m->is_cpm()) {
        const auto cf = const_family(m->ofdm->constellation);
        for (std::size_t i = 0; i < CONSTS.size(); ++i) {
            if (CONSTS[i] == cf) {
                const double eq = inv_capacity(meas.mi[i], cf);
                if (std::isfinite(eq)) snr = std::min(snr, eq + band_bw_db(m->band) + fm_mer_offset_db());
                break;
            }
        }
    }
    if (m && !measured_band.empty()) {
        snr += fm_band_offset_db(m->band) - fm_band_offset_db(measured_band);
        if (m->band != measured_band && !fading) snr += fm_steady_offset_db(m->band);
    }
    const double k = fading ? FM_SLOPE_FADING : FM_SLOPE_STEADY;
    const double p = sigmoid(std::clamp(std::log(9.0) + k * (snr - row.db[fading ? 2 : 0]), -40.0, 40.0));
    return {p, p};
}
}  // namespace

int outcome_index(std::string_view submode) {
    if constexpr (FM_THRESHOLD) {
        const auto& t = tables::MODE_THRESHOLDS;
        const auto it = std::find_if(t.begin(), t.end(), [&](const auto& r) { return r.name == submode; });
        return it == t.end() ? -1 : static_cast<int>(it - t.begin());
    }
    const auto& names = tables::OUTCOME_MODES;
    const auto it = std::find(names.begin(), names.end(), submode);
    return it == names.end() ? -1 : static_cast<int>(it - names.begin());
}

bool outcome_knows(std::string_view submode) { return outcome_index(submode) >= 0; }

std::vector<std::vector<Outcome>> predict_outcomes(const std::vector<OutcomeQuery>& qs, std::string_view band,
                                                   double gap, const Prev* prev, int model) {
    if constexpr (FM_THRESHOLD) {
        std::vector<std::vector<Outcome>> out;
        for (const auto& q : qs) {
            std::vector<Outcome> row;
            for (std::size_t i = 0; i < tables::MODE_THRESHOLDS.size(); ++i) row.push_back(fm_outcome(q.m, static_cast<int>(i), band));
            out.push_back(std::move(row));
        }
        return out;
    }
    const bool energy = energy_of(model);
    std::vector<std::vector<double>> xs;
    xs.reserve(qs.size());
    for (const auto& q : qs) xs.push_back(outcome_inputs(q.m, band, gap, q.seconds, prev, tables::OUTCOME_BANDS, energy));
    auto zs = outcome_logits_batch(xs, model);
    const std::size_t n = tables::OUTCOME_MODES.size();
    std::vector<std::vector<Outcome>> out(qs.size(), std::vector<Outcome>(n));
    for (std::size_t q = 0; q < qs.size(); ++q) {
        const auto& z = zs[q];
        for (std::size_t i = 0; i < n; ++i)
            out[q][i] = {sigmoid(std::clamp(z[i], -40.0, 40.0)), sigmoid(std::clamp(z[n + i], -40.0, 40.0))};
    }
    return out;
}

namespace {
std::vector<Outcome> cnp_eval_queries(const tables::CnpModel& C, const float* enc, std::size_t nz,
                                      std::span<const ModeQuery> qs) {
    std::vector<std::pair<int, double>> q;
    q.reserve(qs.size());
    for (const auto& mq : qs) q.push_back({mq.mode, std::log2(mq.seconds)});
    const auto z = cnp_heads(C, enc, nz, q);
    std::vector<Outcome> out(qs.size());
    for (std::size_t i = 0; i < qs.size(); ++i)
        out[i] = {sigmoid(std::clamp(z[i][0], -40.0, 40.0)), sigmoid(std::clamp(z[i][1], -40.0, 40.0))};
    return out;
}
}  // namespace

std::vector<Outcome> predict_queries(const Measured& m, std::string_view band, double gap, const Prev* prev, int model,
                                     const std::vector<ModeQuery>& qs) {
    std::vector<Outcome> out(qs.size());
    if constexpr (FM_THRESHOLD) {
        for (std::size_t i = 0; i < qs.size(); ++i) out[i] = fm_outcome(m, qs[i].mode, band);
        return out;
    }
    if (is_cnp(model)) {
        const std::vector<std::vector<double>> xs = {
            outcome_inputs(m, band, gap, 1.0, prev, tables::OUTCOME_BANDS, energy_of(model))};
        const auto enc = cnp_encode_batch(cnp_of(model), xs);
        return cnp_eval_queries(cnp_of(model), enc.data(), enc.size(), qs);
    }
    std::vector<double> secs;
    for (const auto& mq : qs)
        if (std::find(secs.begin(), secs.end(), mq.seconds) == secs.end()) secs.push_back(mq.seconds);
    std::vector<OutcomeQuery> oq;
    for (const double sec : secs) oq.push_back({m, sec});
    const auto all = predict_outcomes(oq, band, gap, prev, model);
    for (std::size_t i = 0; i < qs.size(); ++i) {
        const auto k = static_cast<std::size_t>(std::find(secs.begin(), secs.end(), qs[i].seconds) - secs.begin());
        out[i] = all[k][static_cast<std::size_t>(qs[i].mode)];
    }
    return out;
}

std::vector<std::vector<Outcome>> predict_queries_batch(std::span<const Measured> ms, std::string_view band, double gap,
                                                        const Prev* prev, int model,
                                                        std::span<const std::vector<ModeQuery>> qss) {
    const std::size_t B = ms.size();
    std::vector<std::vector<Outcome>> out(B);
    if (B == 0) return out;
    if constexpr (!FM_THRESHOLD) {
        if (is_cnp(model)) {
            std::vector<std::vector<double>> xs;
            xs.reserve(B);
            for (std::size_t b = 0; b < B; ++b)
                xs.push_back(outcome_inputs(ms[b], band, gap, 1.0, prev, tables::OUTCOME_BANDS, energy_of(model)));
            const auto enc = cnp_encode_batch(cnp_of(model), xs);
            const std::size_t nz = enc.size() / B;
            for (std::size_t b = 0; b < B; ++b) out[b] = cnp_eval_queries(cnp_of(model), enc.data() + b * nz, nz, qss[b]);
            return out;
        }
    }
    for (std::size_t b = 0; b < B; ++b) out[b] = predict_queries(ms[b], band, gap, prev, model, qss[b]);
    return out;
}

std::vector<Outcome> predict_outcome(const Measured& m, std::string_view band, double gap, double seconds,
                                     const Prev* prev, int model) {
    return predict_outcomes({{m, seconds}}, band, gap, prev, model)[0];
}

}  // namespace data2g::arq
