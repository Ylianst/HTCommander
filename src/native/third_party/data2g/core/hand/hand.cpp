#include "hand/hand.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <complex>
#include <cstdlib>
#include <limits>
#include <numbers>
#include <stdexcept>
#include <string>
#include <tuple>

#include "codes/codes.hpp"
#include "cpm/cpm.hpp"
#include "dsp/dsp.hpp"
#include "dsp/fft.hpp"
#include "waveform/dsp.hpp"
#include "polar/polar.hpp"
#include "tables/hand.hpp"

namespace data2g::hand {
namespace {

using cdouble = std::complex<double>;
constexpr double FS = config::FS;
constexpr double PI = std::numbers::pi;

// Symbol windows per strided block transform: 32 search starts (192 windows)
// or 8 nail offsets (216 windows), ~4 MB of transforms each (WIDE's: half).  Big enough that
// pocketfft's per-call setup is noise next to the arithmetic (one call per
// block instead of one per window) and that its own threads (dsp::fft_thread_count,
// which splits a batch's rows, never a single row) have something to divide;
// small enough that a block's transforms stay in the better caches. Taking
// the whole block at once measures no faster and costs 9 MB.
constexpr int SEARCH_CHUNK = 32;
constexpr int NAIL_CHUNK = 8;

// hand.grid of every channel: only m, rate, T, bits and f0 are read.
std::vector<cpm::Grid> make_grids(const Form& form) {
    std::vector<cpm::Grid> gs(static_cast<std::size_t>(form.n_channels));
    for (int i = 0; i < form.n_channels; ++i) {
        auto& g = gs[static_cast<std::size_t>(i)];
        g.name = "hand";
        g.m = M;
        g.rate = form.rate;
        g.center = channel_freq(i, form);
        g.bp = 50.0;
        g.T = static_cast<int>(std::lround(config::FS / form.rate));
        g.bits = 3;
        g.f0 = g.center - (M - 1) * form.rate / 2;
        // Python's round(): half to even, as nearbyint under the default rounding mode
        if (!form.exact) g.f0 = std::nearbyint(g.f0 / form.rate) * form.rate;
    }
    return gs;
}

bool wide(const Form& form) { return form.e == WIDE.e; }

const cpm::Grid& grid(int c, const Form& form) {
    static const std::vector<cpm::Grid> narrow_grids = make_grids(NARROW), wide_grids = make_grids(WIDE);
    return (wide(form) ? wide_grids : narrow_grids).at(static_cast<std::size_t>(c));
}

const polar::SCLDecoder& decoder(const Form& form) {
    static const polar::SCLDecoder narrow_dec(polar::PolarCode(K, NARROW.e, polar::ga_info_pos(K, NARROW.e)), codes::POLAR_LIST),
        wide_dec(polar::PolarCode(K, WIDE.e, polar::ga_info_pos(K, WIDE.e)), codes::POLAR_LIST);
    return wide(form) ? wide_dec : narrow_dec;
}

// Coded bit sent at place j (hand.interleaver). WIDE's is the Hand call's: the same seed and length.
std::size_t sent_bit(const Form& form, int j) {
    const auto i = static_cast<std::size_t>(j);
    return wide(form) ? tables::HAND_CALL_INTERLEAVER[i] : tables::HAND_INTERLEAVER[i];
}

struct Cand {
    std::int64_t start;
    double cfo;
};

// A window's decode scratch, reused across its channels, cfos and candidates:
// the mixed window plus a margin of silence on either side, and one batch's
// worth of transforms and energies.
//
// The margin is what lets the transforms read the mixed window in place: every
// symbol window the search and the nailing ask for lies inside z, and one that
// runs off the end of the capture reads zeros, exactly what hand.bins pads a
// short segment with. Without it each window would need its own gather and
// zero-fill (a previous form copied 1.35 MB per offset, 6200 times a round).
struct Scratch {
    std::int64_t left = 0;  // z's samples before y[0]
    std::int64_t n = 0;     // y's samples
    std::vector<cdouble> z;
    std::vector<cdouble> Z;  // one block's transforms
};

// The margins for one window: the lowest and highest symbol window either pass
// reaches. `nominal` is the slot; the search walks +-SEARCH_SAMPLES of it, the
// nailing another half symbol out from any candidate it found.
void prepare(Scratch& s, std::span<const double> y, std::int64_t nominal, int T, int n_sym) {
    s.n = static_cast<std::int64_t>(y.size());
    const std::int64_t lo = nominal - SEARCH_SAMPLES - T / 2;
    const std::int64_t hi = nominal + SEARCH_SAMPLES + T / 2 + static_cast<std::int64_t>(n_sym) * T;
    s.left = std::max<std::int64_t>(0, -lo);
    s.z.assign(static_cast<std::size_t>(s.left + s.n + std::max<std::int64_t>(0, hi - s.n)), cdouble{0, 0});
}

// hand.mix: the window mixed down for a cfo, at cpm._energies' own factor and
// absolute sample times, into the scratch's middle. The silence margins are
// already zero and stay that way, so this is one pass over y per cfo (7 plus
// 3x3 a channel), not one per (start, cfo) as cpm._energies would do.
// The oscillator is a phasor recurrence, set exactly every RESYNC samples, so
// one sincos per RESYNC rather than per sample. The drift over a stretch is
// ~1e-14, far inside the 1e-6 Python agreement.
void mix(Scratch& s, const cpm::Grid& g, std::span<const double> y, double cfo) {
    constexpr std::int64_t RESYNC = 256;
    const double w = (-2 * PI) * (g.f0 + cfo);
    const cdouble step = std::polar(1.0, w / FS);
    for (std::int64_t i0 = 0; i0 < s.n; i0 += RESYNC) {
        cdouble p = std::polar(1.0, w * (static_cast<double>(i0) / FS));
        const std::int64_t end = std::min(s.n, i0 + RESYNC);
        for (std::int64_t i = i0; i < end; ++i, p *= step)
            s.z[static_cast<std::size_t>(s.left + i)] = y[static_cast<std::size_t>(i)] * p;
    }
}

// Energies of a rectangle of symbol windows out of the mixed window: windows
// at base + a*stride + b*T for a < na, b < nb, in the same row order the
// Python reference walks them. One strided block transform (dsp::fft.hpp) over
// z, then the m bins cpm::measure and cpm::llrs read. `En` is the caller's, so
// two blocks can be scored against each other.
void block_energies(Scratch& s, std::int64_t base, int na, int nb, int stride, int T, int m, Mat<double>& En) {
    const std::size_t rows = static_cast<std::size_t>(na) * static_cast<std::size_t>(nb);
    if (s.Z.size() < rows * static_cast<std::size_t>(T)) s.Z.resize(rows * static_cast<std::size_t>(T));
    dsp::fft_block_into(s.z.data() + s.left + base, s.Z.data(), static_cast<std::size_t>(na), static_cast<std::size_t>(nb),
                        static_cast<std::size_t>(T), stride, T, true, dsp::fft_thread_count());
    if (En.rows != rows || En.cols != static_cast<std::size_t>(m)) En = Mat<double>(rows, static_cast<std::size_t>(m));
    for (std::size_t r = 0; r < rows; ++r)
        for (int k = 0; k < m; ++k) {
            const cdouble& c = s.Z[r * static_cast<std::size_t>(T) + static_cast<std::size_t>(k)];
            En[r][k] = c.real() * c.real() + c.imag() * c.imag();
        }
}

// hand.search: top (start, cfo) candidates by the sync blocks' tone shares --
// a share, so a strong stretch of data can't outscore a sync block in a fade.
// Each cfo's starts (61 with ROUND_FULL's T/8 step, 31 with ROUND_CHEAP's T/4)
// go through the Costas blocks as one strided block transform apiece; the
// score is the same sum of shares, block by block and tone by tone, that
// Python's sync_shares built.
std::vector<Cand> search(const cpm::Grid& g, Scratch& s, std::span<const double> y, std::int64_t nominal, const Round& round, const Form& form) {
    const int T = g.T;
    const int step = T / round.step_div;
    std::vector<std::tuple<double, std::int64_t, double>> cands;
    const double cstep = g.rate / 4;
    const std::int64_t first = nominal - SEARCH_SAMPLES;
    const int nstarts = static_cast<int>(2 * SEARCH_SAMPLES / step + 1);  // Python's range() count
    Mat<double> En;
    for (int i = 0;; ++i) {
        const double cfo = -SEARCH_HZ + i * cstep;  // np.arange's start + i * step
        if (cfo >= SEARCH_HZ + 1e-9) break;
        mix(s, g, y, cfo);
        std::vector<double> score(static_cast<std::size_t>(nstarts), 0.0);
        for (int r0 = 0; r0 < form.n_sym(); r0 += BLOCK)
            for (int a0 = 0; a0 < nstarts; a0 += SEARCH_CHUNK) {
                const int na = std::min(SEARCH_CHUNK, nstarts - a0);
                block_energies(s, first + static_cast<std::int64_t>(a0) * step + static_cast<std::int64_t>(r0) * T,
                               na, N_SYNC, step, T, g.m, En);
                const auto Sh = cpm::shares(En);
                for (int a = 0; a < na; ++a) {
                    double part = 0.0;
                    for (int j = 0; j < N_SYNC; ++j)
                        part += Sh[static_cast<std::size_t>(a * N_SYNC + j)][tables::HAND_SYNC[static_cast<std::size_t>(j)]];
                    score[static_cast<std::size_t>(a0 + a)] += part;
                }
            }
        for (int a = 0; a < nstarts; ++a) cands.emplace_back(score[static_cast<std::size_t>(a)], first + a * step, cfo);
    }
    std::sort(cands.begin(), cands.end(), std::greater<>());  // Python's sort(reverse=True) on the tuples
    std::vector<Cand> out;
    for (const auto& [share, start, cfo] : cands) {  // distinct peaks: half a symbol or a quarter tone apart
        const bool distinct = std::all_of(out.begin(), out.end(), [&](const Cand& o) {
            return std::abs(start - o.start) > T / 2 || std::abs(cfo - o.cfo) > g.rate / 4 + 1e-9;
        });
        if (distinct) out.push_back({start, cfo});
        if (static_cast<int>(out.size()) == round.top) break;
    }
    return out;
}

// hand.nail: a candidate -> (start, cfo, data-row energies) nailed in on T/16
// x rate/16 steps.  The search's T/8 step can land a quarter symbol off, and
// that leaks every symbol's energy across two bins: ~4 dB of the SNR
// reading, and the same leak in the soft bits, which is why nailing comes
// before the decode rather than after the CRC.  Metric: the data rows'
// winning shares.  df outer, dt inner: a tie goes to the same cell Python's
// loop order reaches first.  Only the data rows are transformed (the sync
// rows are thrown away by both passes here), as strided blocks of 27.
std::tuple<std::int64_t, double, Mat<double>> nail(const cpm::Grid& g, Scratch& s, std::span<const double> y,
                                                   std::int64_t start, double cfo, const Round& round, const Form& form) {
    const int T = g.T;
    const int ndt = T / (T / 16) + 1;  // -T/2 .. +T/2 step T/16
    const auto nb = static_cast<std::size_t>(form.blocks);
    const auto n_data = static_cast<std::size_t>(form.n_data());
    // the CFO steps: cheap nails on the search's own CFO grid
    const std::array<double, 3> all_dfs{-g.rate / 16, 0.0, g.rate / 16};
    const std::span<const double> dfs =
        round.nail_cfo ? std::span<const double>(all_dfs) : std::span<const double>(all_dfs.data() + 1, 1);
    std::int64_t best_start = start;
    double best_cfo = cfo, best_v = -std::numeric_limits<double>::infinity();
    Mat<double> best_En;
    std::vector<Mat<double>> Es(nb), Sh(nb);
    std::vector<double> top(n_data);
    for (double df : dfs) {
        mix(s, g, y, cfo + df);
        for (int d0 = 0; d0 < ndt; d0 += NAIL_CHUNK) {
            const int nd = std::min(NAIL_CHUNK, ndt - d0);
            const std::int64_t base = start - T / 2 + static_cast<std::int64_t>(d0) * (T / 16);
            for (std::size_t b = 0; b < nb; ++b) {
                block_energies(s, base + (static_cast<std::int64_t>(b) * BLOCK + N_SYNC) * T, nd, BLOCK_DATA, T / 16, T, g.m, Es[b]);
                Sh[b] = cpm::shares(Es[b]);
            }
            for (int d = 0; d < nd; ++d) {
                const auto row = [&](std::size_t k) { return static_cast<std::size_t>(d) * BLOCK_DATA + k % BLOCK_DATA; };
                for (std::size_t k = 0; k < n_data; ++k) {
                    const double* r = Sh[k / BLOCK_DATA][row(k)];
                    top[k] = *std::max_element(r, r + g.m);
                }
                const double v = dsp::pairwise_sum(top);
                if (v > best_v) {
                    best_v = v;
                    best_start = start - T / 2 + static_cast<std::int64_t>(d0 + d) * (T / 16);
                    best_cfo = cfo + df;
                    best_En = Mat<double>(n_data, static_cast<std::size_t>(g.m));
                    for (std::size_t k = 0; k < n_data; ++k) std::copy_n(Es[k / BLOCK_DATA][row(k)], g.m, best_En[k]);
                }
            }
        }
    }
    return {best_start, best_cfo, std::move(best_En)};
}

}  // namespace

const Form& form_for(bool wide) {
    if (wide && FM) throw std::invalid_argument("no WIDE Hands on FM");
    return wide ? WIDE : NARROW;
}

double channel_freq(int c, const Form& form) {
    if (FM) return CENTER;
    const double off = form.pitch / 2 + (c / 2) * form.pitch;
    return CENTER + (c % 2 ? off : -off);
}

int slot_ms() {
    static const int ms = [] {
        if (!FM) return 0;
        const char* v = std::getenv("DATA2G_HAND_SLOT_MS");
        char* end = nullptr;
        const long s = v ? std::strtol(v, &end, 10) : 1500;
        if ((v && (end == v || *end)) || s < SLOT_FIXED_MS || s > SLOT_MS_MAX)
            throw std::invalid_argument("DATA2G_HAND_SLOT_MS: " + std::to_string(SLOT_FIXED_MS) + " to " + std::to_string(SLOT_MS_MAX));
        return static_cast<int>(s);
    }();
    return ms;
}

int channels_within(double width_hz, const Form& form) {
    if (FM) return N_CHANNELS;
    int n = 0;
    for (int c = 0; c < form.n_channels; ++c) n += std::abs(channel_freq(c, form) - CENTER) + M * form.rate / 2 <= width_hz / 2;
    return n;
}

std::vector<std::uint8_t> payload_bits(std::uint64_t p) {
    std::vector<std::uint8_t> b(PAYLOAD);
    for (int i = 0; i < PAYLOAD; ++i) b[static_cast<std::size_t>(i)] = (p >> (PAYLOAD - 1 - i)) & 1;
    return b;
}

std::uint64_t payload_int(std::span<const std::uint8_t> bits) {
    std::uint64_t p = 0;
    for (int i = 0; i < PAYLOAD; ++i) p = (p << 1) | (bits[static_cast<std::size_t>(i)] & 1);
    return p;
}

namespace {
unsigned crc_reg(std::span<const std::uint8_t> bits, unsigned init) {
    unsigned c = init;
    for (auto b : bits) {
        const unsigned fb = ((c >> 15) & 1) ^ (b & 1);
        c = ((c << 1) & 0xFFFF) ^ (fb ? 0x1021 : 0);
    }
    return c;
}

// hand.seed_terms: each tag's term in channel c's CRC (the CRC is linear in its seed, so
// crc(bits, seed) = crc(bits, 0) ^ crc(zeros, seed): one CRC per list path checks every tag).
const std::array<unsigned, 256>& seed_terms(int c) {
    static const auto all = [] {
        std::array<std::array<unsigned, 256>, N_CHANNELS> t{};
        const std::vector<std::uint8_t> z(PAYLOAD, 0);
        for (int ch = 0; ch < N_CHANNELS; ++ch)
            for (int tag = 0; tag < 256; ++tag) t[static_cast<std::size_t>(ch)][static_cast<std::size_t>(tag)] = crc_reg(z, crc_init(tag, ch));
        return t;
    }();
    return all[static_cast<std::size_t>(c)];
}
}  // namespace

std::vector<std::uint8_t> crc16(std::span<const std::uint8_t> bits, unsigned init) {
    const unsigned c = crc_reg(bits, init);
    std::vector<std::uint8_t> out(16);
    for (int i = 0; i < 16; ++i) out[static_cast<std::size_t>(i)] = (c >> (15 - i)) & 1;
    return out;
}

std::vector<double> modulate(int tag, std::span<const std::uint8_t> payload, int c, const Form& form) {
    const cpm::Grid& g = grid(c, form);
    Mat<std::uint8_t> u(1, K);
    std::copy(payload.begin(), payload.end(), u[0]);
    const auto crc = crc16(payload, crc_init(tag, c));
    std::copy(crc.begin(), crc.end(), u[0] + PAYLOAD);
    const auto coded = decoder(form).code().encode(u);
    std::vector<std::uint8_t> sent(static_cast<std::size_t>(form.e));
    for (int j = 0; j < form.e; ++j) sent[static_cast<std::size_t>(j)] = coded[0][sent_bit(form, j)];
    const auto data = cpm::to_tones(g, sent);
    std::vector<int> sym;
    for (std::size_t b = 0; b < static_cast<std::size_t>(form.blocks); ++b) {
        sym.insert(sym.end(), tables::HAND_SYNC.begin(), tables::HAND_SYNC.end());
        for (std::size_t k = 0; k < BLOCK_DATA; ++k) sym.push_back(data[b * BLOCK_DATA + k]);
    }
    return cpm::tones(g, sym);
}

std::vector<double> tx_audio(int tag, std::uint64_t payload, int channel, double cfo, const Form& form) {
    auto x = modulate(tag, payload_bits(payload), channel, form);
    if (cfo != 0.0 && !FM) {  // hfchannel.freq_shift, the phase wrapped to one turn first
        const auto z = dsp::hilbert(x);
        for (std::size_t n = 0; n < x.size(); ++n) {
            const double c = cfo * static_cast<double>(n) / config::FS;
            x[n] = (z[n] * std::exp(dsp::cdouble(0.0, 2 * std::numbers::pi * (c - std::floor(c))))).real();
        }
    }
    const double peak = waveform::envelope_peak(x);
    for (double& v : x) v /= peak;
    return x;
}

std::vector<Decoded> decode_window(std::span<const double> y, int tag, std::span<const int> channels, std::int64_t nominal,
                                   Round round, const Form& form) {
    const auto& dec = decoder(form);
    std::vector<Decoded> out;
    if (channels.empty() || y.empty()) return out;
    Scratch s;
    const int T = grid(channels.front(), form).T;  // every channel's symbol is the same length
    if (!FM) prepare(s, y, nominal, T, form.n_sym());
    const auto n = static_cast<std::int64_t>(y.size());
    for (int c : channels) {
        const auto& g = grid(c, form);
        std::span<const double> yc = y;
        std::int64_t at = nominal + slot_offset(c);
        if (FM) {  // a slot's own stretch of the round's capture
            const std::int64_t lo = std::clamp<std::int64_t>(at - slot_samples(), 0, n);
            const std::int64_t hi = std::clamp<std::int64_t>(at + 2 * slot_samples(), 0, n);
            if (hi <= lo) continue;
            yc = y.subspan(static_cast<std::size_t>(lo), static_cast<std::size_t>(hi - lo));
            at -= lo;
            prepare(s, yc, at, T, form.n_sym());
        }
        const auto cands = search(g, s, yc, at, round, form);
        // hand.receive, one candidate at a time instead of all three and then a
        // batched decode: nailing is 2/3 of the work per channel and a burst on
        // the first candidate makes the other two nails dead weight. Same LLRs
        // either way (the decoder's rows are independent).
        for (const auto& cd : cands) {
            const auto [start, cfo, En] = nail(g, s, yc, cd.start, cd.cfo, round, form);
            const auto l = cpm::llrs(g, En);
            Mat<float> llr(1, static_cast<std::size_t>(form.e));
            for (int j = 0; j < form.e; ++j)
                llr[0][sent_bit(form, j)] = static_cast<float>(l[static_cast<std::size_t>(j)]);
            const auto res = dec.decode(llr);
            bool done = false;
            const auto& terms = seed_terms(c);
            for (int li = 0; li < dec.list_size() && !done; ++li) {
                const std::span<const std::uint8_t> u(res.paths[0] + static_cast<std::size_t>(li) * K, K);
                unsigned diff = crc_reg(u.first(PAYLOAD), 0);
                for (int i = 0; i < 16; ++i) diff ^= static_cast<unsigned>(u[static_cast<std::size_t>(PAYLOAD + i)] & 1) << (15 - i);
                int t = -1;
                if (tag >= 0) t = terms[static_cast<std::size_t>(tag)] == diff ? tag : -1;
                else t = static_cast<int>(std::find(terms.begin(), terms.end(), diff) - terms.begin());
                if (t < 0 || t > 255) continue;
                out.push_back({c, payload_int(u), cpm::measure(g, En, form.n_data()).snr_est,
                               1000.0 * static_cast<double>(start - at) / config::FS, t});
                done = true;
            }
            if (done) break;  // one Hand per channel: the other candidates are the same burst
        }
    }
    return out;
}

}  // namespace data2g::hand
