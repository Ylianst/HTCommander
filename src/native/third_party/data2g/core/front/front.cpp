#include "front/front.hpp"

#include <algorithm>
#include <array>
#include <bit>
#include <cmath>
#include <cstdlib>
#include <functional>
#include <limits>
#include <numbers>
#include <stdexcept>
#include <tuple>

#include "hand/handcall.hpp"
#include "config/config.hpp"
#include "dsp/dsp.hpp"
#include "waveform/dsp.hpp"
#include "util/pool.hpp"

namespace data2g::front {

namespace {

constexpr int FRONT_LEN = static_cast<int>(FLOOR.size());
constexpr int K = HDR_K + HDR_CRC;

struct Template {
    Kind kind;
    int index;
    const cpm::Grid* g;
    std::span<const std::uint8_t> pat;
    double thr;
};

std::vector<Template> templates(bool narrow) {
    if (narrow) return {{Kind::narrow, 0, &floor_grid(), NARROW, THRESHOLD_NARROW}};
    std::vector<Template> t;
    for (std::size_t i = 0; i < FAMILY.size(); ++i)
        t.push_back({Kind::ofdm, static_cast<int>(i), &OFDM_GRID, FAMILY[i], THRESHOLD_OFDM});
    t.push_back({Kind::floor, 0, &floor_grid(), FLOOR, THRESHOLD_FLOOR});
    t.push_back({Kind::mid, 0, &floor_grid(), FLOOR_MID, THRESHOLD_MID});
    return t;
}

// np.sum over a fancy-indexed row: numpy's pairwise order (dsp::pairwise_sum)
double picked_sum(const Mat<double>& M, std::span<const std::uint8_t> pat, std::size_t row0 = 0) {
    std::vector<double> v(pat.size());
    for (std::size_t r = 0; r < pat.size(); ++r) v[r] = M[row0 + r][pat[r]];
    return dsp::pairwise_sum(v);
}

int gray(int v) { return v ^ (v >> 1); }

}  // namespace

std::string_view Hit::band() const {
    return kind == Kind::ofdm && index < static_cast<int>(FAMILY_BAND.size()) ? FAMILY_BAND[index]
                                                                               : std::string_view{};
}

std::string_view Hit::light() const {
    const int i = index - static_cast<int>(FAMILY_BAND.size());
    return kind == Kind::ofdm && i >= 0 && i < static_cast<int>(LIGHT_GRIDS.size()) ? LIGHT_GRIDS[i]
                                                                                     : std::string_view{};
}

bool enabled() { return config::PROFILE == "hf"; }

bool is_light(std::string_view grid) {
    return std::find(LIGHT_GRIDS.begin(), LIGHT_GRIDS.end(), grid) != LIGHT_GRIDS.end();
}

std::pair<int, int> floor_copy_rows(const cpm::Grid& g) {
    const int n = floor_head_samples(), first = FLOOR_MID_AT - n;
    if (n % g.T || first % g.T) throw std::logic_error("floor copy not on the grid's rows");
    return {first / g.T, n / g.T};
}

const cpm::Grid& floor_grid() {
    static const cpm::Grid& g = *cpm::grid("c16r25");
    return g;
}

int band_front(std::string_view sync_band) {
    const std::string_view b = sync_band == "n4" ? "n10" : sync_band;
    for (std::size_t i = 0; i < FAMILY_BAND.size(); ++i)
        if (FAMILY_BAND[i] == b) return static_cast<int>(i);
    throw std::invalid_argument("no front for sync band");
}

std::vector<double> tones_audio(const cpm::Grid& g, std::span<const std::uint8_t> sym, double peak) {
    const std::vector<int> t(sym.begin(), sym.end());
    auto x = cpm::tones(g, t);
    for (auto& v : x) v *= peak / std::numbers::sqrt2;
    return x;
}

std::vector<double> tones_ahead(const cpm::Grid& g, std::span<const std::uint8_t> sym, double peak) {
    auto a = tones_audio(g, sym, 1.0);
    const double k = peak / waveform::envelope_peak(a);
    for (auto& v : a) v *= k;
    return a;
}

std::span<const std::uint8_t> light_front(std::string_view grid) {
    const auto it = std::find(LIGHT_GRIDS.begin(), LIGHT_GRIDS.end(), grid);
    if (it == LIGHT_GRIDS.end()) throw std::invalid_argument("not a light grid");
    return FAMILY[FAMILY_BAND.size() + static_cast<std::size_t>(it - LIGHT_GRIDS.begin())];
}

std::int64_t ofdm_end(const Hit& h) { return h.start + ofdm_samples(); }

int ofdm_samples() { return static_cast<int>(FAMILY[0].size()) * OFDM_GRID.T; }
int front_tail() { return (FRONT_LEN + 1) * floor_grid().T; }
int floor_head_samples() { return (FRONT_LEN + FLOOR_HDR_SYMS) * floor_grid().T; }

double lam(const cpm::Grid& g, std::span<const std::uint8_t> pat, std::span<const double> x, std::int64_t s0,
           double cfo) {
    const Mat<double> E = cpm::energies(g, x, s0, static_cast<int>(pat.size()), cfo);
    return picked_sum(cpm::tone_llr(g, E), pat);
}

std::pair<std::int64_t, double> refine(const cpm::Grid& g, std::span<const std::uint8_t> pat,
                                       std::span<const double> x, std::int64_t s0, double cfo) {
    const int T = g.T, n = static_cast<int>(pat.size());
    std::tuple<double, std::int64_t, double> best{-std::numeric_limits<double>::infinity(), 0, 0.0};
    for (int dt = -T / 8; dt <= T / 8; dt += std::max(1, T / 32))
        for (int i = 0; i < 5; ++i) {
            const double f = cfo + (-0.125 + i * 0.0625) * g.rate;
            const Mat<double> E = cpm::energies(g, x, s0 + dt, n, f);
            const double sc = picked_sum(E, pat) / (dsp::pairwise_sum(E.data) + 1e-30);
            best = std::max(best, std::tuple{sc, s0 + dt, f});  // Python's max over (score, s, f)
        }
    return {std::get<1>(best), std::get<2>(best)};
}

std::vector<Hit> scan(std::span<const double> x, std::int64_t lo, std::int64_t hi,
                      const std::array<const cpm::CoarseTrack*, 2>* tracks, std::int64_t x0, bool narrow) {
    const std::int64_t len = static_cast<std::int64_t>(x.size());
    if (hi < 0) hi = len;
    std::vector<Hit> out;
    const auto tpl = templates(narrow);
    const cpm::Grid* const grids[2] = {&OFDM_GRID, &floor_grid()};
    for (int gi = 0; gi < 2; ++gi) {
        const cpm::Grid* g = grids[gi];
        std::size_t longest = 0;  // its templates' rows
        for (const auto& t : tpl)
            if (t.g == g) longest = std::max(longest, t.pat.size());
        if (!longest) continue;
        const int extra = static_cast<int>(std::ceil(REACH_HZ / g->rate)), T = g->T;
        const std::size_t nb = static_cast<std::size_t>(g->m + 2 * extra);
        const std::int64_t a = std::max<std::int64_t>(0, lo - T);
        const std::int64_t b = std::min(len, hi + static_cast<std::int64_t>(longest + 1) * T);
        std::vector<std::pair<std::int64_t, Mat<double>>> rows;  // per timing phase: its offset in seg, coarse_rows
        if (tracks && (*tracks)[static_cast<std::size_t>(gi)] && ((x0 + a) % (T / 4)) == 0) {
            rows = (*tracks)[static_cast<std::size_t>(gi)]->rows(x0 + a, x0 + b);
        } else {
            const auto seg =
                x.subspan(static_cast<std::size_t>(a), static_cast<std::size_t>(std::max<std::int64_t>(0, b - a)));
            rows.resize(4);
            pool::parallel_for(4, [&](std::size_t ph) {
                const std::size_t off = static_cast<std::size_t>(static_cast<int>(ph) * T / 4);
                rows[ph] = {static_cast<std::int64_t>(off),
                            off < seg.size() ? cpm::coarse_rows(*g, seg.subspan(off), extra) : Mat<double>(0, 4 * nb)};
            });
        }
        const int nd = 2 * extra + 1;
        std::vector<double> acc(static_cast<std::size_t>(nd));
        for (const auto& t : tpl) {
            if (t.g != g) continue;
            const int n = static_cast<int>(t.pat.size());
            const double inv_n = 1.0 / static_cast<double>(n);
            std::vector<std::tuple<double, std::int64_t, double>> cands;
            for (const auto& [off, E4] : rows) {
                const int J = static_cast<int>(E4.rows) - n + 1;
                for (int q = 0; q < 4; ++q) {
                    const std::size_t qoff = static_cast<std::size_t>(q) * nb;
                    for (int j = 0; j < J; ++j) {
                        // Accumulate across d contiguously per row r (exact same r = 0..n-1 order -> bit-exact).
                        const double* r0 = E4[static_cast<std::size_t>(j)] + qoff + t.pat[0];
                        for (int d = 0; d < nd; ++d) acc[static_cast<std::size_t>(d)] = r0[d];
                        for (int r = 1; r < n; ++r) {
                            const double* rp = E4[static_cast<std::size_t>(j + r)] + qoff + t.pat[r];
                            for (int d = 0; d < nd; ++d) acc[static_cast<std::size_t>(d)] += rp[d];
                        }
                        double best = -std::numeric_limits<double>::infinity();
                        int dk = 0;
                        for (int d = 0; d < nd; ++d) {
                            const double s = acc[static_cast<std::size_t>(d)] * inv_n;
                            if (s > best) best = s, dk = d;
                        }
                        if (!(best > t.thr)) continue;
                        const std::int64_t s0 = a + off + static_cast<std::int64_t>(j) * T;
                        if (lo <= s0 && s0 < hi) cands.emplace_back(best, s0, (dk - extra + q / 4.0) * g->rate);
                    }
                }
            }
            std::sort(cands.begin(), cands.end(), std::greater<>());
            std::vector<std::int64_t> taken;
            for (const auto& [score, s0, f] : cands) {  // the best per front length, then the second stage
                if (std::any_of(taken.begin(), taken.end(),
                                [&](std::int64_t u) { return std::llabs(s0 - u) < static_cast<std::int64_t>(n) * T; }))
                    continue;
                taken.push_back(s0);
                const double v = lam(*g, t.pat, x, s0, f);
                if (t.kind != Kind::ofdm) {  // its head's read decides and refines (floor_lock): noise makes many
                    if (v > (t.kind == Kind::narrow ? NARROW_LAMBDA_THR : FLOOR_LAMBDA_THR) * n / 16) out.push_back({t.kind, t.index, s0, f, score, v});
                } else if (v > LAMBDA_THR * n / 16) {
                    const auto [s, fr] = refine(*g, t.pat, x, s0, f);
                    out.push_back({t.kind, t.index, s, fr, score, v});
                }
            }
        }
    }
    std::stable_sort(out.begin(), out.end(), [](const Hit& p, const Hit& q) { return p.start < q.start; });
    return out;
}

// --- the floor header ---

int FloorHeader::value() const { return (version << 10) | (mode << 6) | (n_data << 2) | (int(dup) << 1) | reserved; }

FloorHeader FloorHeader::of(int v) {
    return {(v >> 6) & 15, (v >> 2) & 15, bool((v >> 1) & 1), v >> 10, v & 1};
}

int crc8(int v, int n) {
    int reg = CRC8_INIT;
    for (int i = n - 1; i >= 0; --i) {
        const int fb = ((reg >> 7) & 1) ^ ((v >> i) & 1);
        reg = ((reg << 1) & 0xFF) ^ (fb ? CRC8_POLY : 0);
    }
    return reg;
}

std::array<std::uint8_t, FLOOR_HDR_SYMS> floor_header_tones(const FloorHeader& h) {
    const int w = (h.value() << HDR_CRC) | crc8(h.value());
    std::array<std::uint8_t, FLOOR_HDR_SYMS> v{};
    for (int i = 0; i < K; ++i)
        if ((w >> (K - 1 - i)) & 1)
            for (int j = 0; j < FLOOR_HDR_SYMS; ++j) v[j] ^= GEN[i][j];
    for (auto& s : v) s = static_cast<std::uint8_t>(gray(s));
    return v;
}

namespace {
constexpr int N_WORDS = 1 << HDR_K;
using Tones = std::array<std::uint8_t, FLOOR_HDR_SYMS>;

// front._words: every header's tones, by its 12 bits' value
const std::vector<Tones>& words() {
    static const std::vector<Tones> t = [] {
        std::vector<Tones> v(N_WORDS);
        for (int i = 0; i < N_WORDS; ++i) v[static_cast<std::size_t>(i)] = floor_header_tones(FloorHeader::of(i));
        return v;
    }();
    return t;
}

// A word's tone LLRs from row `row0` of L, summed in numpy's pairwise order (8 accumulators, then a tree), as
// Python's sum over _words
template <std::size_t N>
double word_sum(const Mat<double>& L, const std::array<std::uint8_t, N>& t, std::size_t row0) {
    static_assert(N % 8 == 0 && N <= 128);  // (past 128 terms numpy splits the sum)
    double r[8];
    for (std::size_t k = 0; k < 8; ++k) {
        r[k] = L[row0 + k][t[k]];
        for (std::size_t j = k + 8; j < N; j += 8) r[k] += L[row0 + j][t[j]];
    }
    return ((r[0] + r[1]) + (r[2] + r[3])) + ((r[4] + r[5]) + (r[6] + r[7]));
}

// front.best_word over the words `dup_only` lets in: score(i) each one's score, the first best one taken
template <class Score>
HeadRead best_word(bool dup_only, Score score) {
    int best = -1;
    double sc = -std::numeric_limits<double>::infinity(), next = sc;
    for (int i = 0; i < N_WORDS; ++i) {
        if (dup_only && !((i >> 1) & 1)) continue;
        const double v = score(i);
        if (v > sc) next = sc, sc = v, best = i;
        else if (v > next) next = v;
    }
    HeadRead out{std::nullopt, sc, sc - next};
    if (best >= 0) {
        out.best = FloorHeader::of(best);
        if (known(out.best)) out.header = out.best;
    }
    return out;
}
}  // namespace

bool known(const FloorHeader& h) {
    if (h.version != VERSION || h.reserved) return false;
    if (h.mode == MODE_CONNECT) return (h.n_data >> cpm::CONNECT_HASH_BITS) < static_cast<int>(CONNECT_GRIDS.size());
    if (h.mode == MODE_CALL) return h.n_data < static_cast<int>(CALL_SYMS.size());
    return h.mode < static_cast<int>(FLOOR_MODES.size()) && h.n_data <= tables::CPM.max_data;
}

std::optional<double> hold_s(const FloorHeader& h, bool narrow) {
    if (h.version == VERSION) {
        if (!narrow && (h.mode < static_cast<int>(FLOOR_MODES.size()) || h.mode == MODE_CALL || h.mode == MODE_CONNECT))
            return std::nullopt;
    } else if (h.version == 3) {
        return std::nullopt;
    }
    return HOLD_S[static_cast<std::size_t>(h.value() & ((1 << HOLD_BITS) - 1))];
}

HeadRead read_floor_head(std::span<const double> x, std::optional<std::int64_t> s1, std::optional<std::int64_t> s2,
                         double cfo) {
    const cpm::Grid& g = floor_grid();
    const auto copy = [&](std::int64_t s) { return cpm::tone_llr(g, cpm::energies(g, x, s, FRONT_LEN + FLOOR_HDR_SYMS, cfo)); };
    std::optional<Mat<double>> L1, L2;
    double f1 = 0.0, f2 = 0.0;
    if (s1) L1 = copy(*s1), f1 = picked_sum(*L1, FLOOR);
    if (s2) L2 = copy(*s2), f2 = picked_sum(*L2, FLOOR_MID);
    const auto& t = words();
    return best_word(s2.has_value(), [&](int i) {
        double w = 0.0;
        if (L1) w += f1 + word_sum(*L1, t[static_cast<std::size_t>(i)], FRONT_LEN);
        if (L2) w += f2 + word_sum(*L2, t[static_cast<std::size_t>(i)], FRONT_LEN);
        return w;
    });
}

// --- the 200 Hz head (#508) ---

std::array<std::uint8_t, NARROW_HDR_SYMS> narrow_header_tones(const FloorHeader& h) {
    const int w = (h.value() << HDR_CRC) | crc8(h.value());
    std::array<std::uint8_t, NARROW_HDR_SYMS> v{};
    for (std::size_t j = 0; j < v.size(); ++j) {
        int sum = 0;
        for (int i = 0; i < K; ++i)
            if ((w >> (K - 1 - i)) & 1) sum += NARROW_GEN[static_cast<std::size_t>(i)][j];
        v[j] = static_cast<std::uint8_t>(NARROW_LO + sum % NARROW_M);
    }
    return v;
}

std::vector<std::uint8_t> narrow_head_symbols(const FloorHeader& h) {
    std::vector<std::uint8_t> s(NARROW.begin(), NARROW.end());
    const auto t = narrow_header_tones(h);
    s.insert(s.end(), t.begin(), t.end());
    return s;
}

int narrow_head_samples() { return (static_cast<int>(NARROW.size()) + NARROW_HDR_SYMS) * floor_grid().T; }
int narrow_tail() { return (static_cast<int>(NARROW.size()) + 1) * floor_grid().T; }

NarrowRead read_narrow_head(std::span<const double> x, std::int64_t s, double cfo) {
    static const auto words = [] {  // front._narrow_words
        std::vector<std::array<std::uint8_t, NARROW_HDR_SYMS>> v(N_WORDS);
        for (int i = 0; i < N_WORDS; ++i) v[static_cast<std::size_t>(i)] = narrow_header_tones(FloorHeader::of(i));
        return v;
    }();
    const cpm::Grid& g = floor_grid();
    const Mat<double> L = cpm::tone_llr(g, cpm::energies(g, x, s, static_cast<int>(NARROW.size()) + NARROW_HDR_SYMS, cfo));
    const double f = picked_sum(L, NARROW);
    int best = 0;
    double sc = -std::numeric_limits<double>::infinity(), next = sc;
    for (int i = 0; i < N_WORDS; ++i) {
        const double v = f + word_sum(L, words[static_cast<std::size_t>(i)], NARROW.size());
        if (v > sc) next = sc, sc = v, best = i;
        else if (v > next) next = v;
    }
    return {FloorHeader::of(best), sc, sc - next};
}

std::optional<NarrowHead> narrow_head(std::span<const double> x, const Hit& hit) {
    if (hit.start < 0 || hit.start + narrow_head_samples() > static_cast<std::int64_t>(x.size())) return std::nullopt;
    const auto r = read_narrow_head(x, hit.start, hit.cfo);
    if (r.score < NARROW_COARSE_LLR) return std::nullopt;
    const auto [s, f] = refine(floor_grid(), narrow_head_symbols(r.header), x, hit.start, hit.cfo);
    const auto q = read_narrow_head(x, s, f);
    if (q.score < NARROW_LLR || q.margin < NARROW_MARGIN) return std::nullopt;
    return NarrowHead{q.header, s, f - NARROW_OFFSET_HZ, q.score};
}

FloorHeader floor_header_for(const cpm::Spec& spec, int n_data, bool dup, std::optional<int> connect_hash) {
    if (connect_hash) {
        if (*connect_hash < 0 || *connect_hash >= 1 << cpm::CONNECT_HASH_BITS)
            throw std::invalid_argument("connect hash out of range");
        const auto it = std::find(CONNECT_GRIDS.begin(), CONNECT_GRIDS.end(), spec.grid);
        if (it == CONNECT_GRIDS.end()) throw std::invalid_argument("no CONNECT header on this grid");
        const int gi = static_cast<int>(it - CONNECT_GRIDS.begin());
        return {MODE_CONNECT, (gi << cpm::CONNECT_HASH_BITS) | *connect_hash, false};
    }
    const auto it = std::find(FLOOR_MODES.begin(), FLOOR_MODES.end(), spec.name);
    if (it == FLOOR_MODES.end()) throw std::invalid_argument("not a floor header mode");
    return {static_cast<int>(it - FLOOR_MODES.begin()), n_data, dup};
}

namespace {
std::vector<std::uint8_t> with_header(std::span<const std::uint8_t> front, const FloorHeader& h) {
    std::vector<std::uint8_t> s(front.begin(), front.end());
    const auto t = floor_header_tones(h);
    s.insert(s.end(), t.begin(), t.end());
    return s;
}
}  // namespace

std::vector<std::uint8_t> floor_head_symbols(const FloorHeader& h) { return with_header(FLOOR, h); }
std::vector<std::uint8_t> floor_copy_symbols(const FloorHeader& h) { return with_header(FLOOR_MID, h); }

std::pair<double, std::optional<Hit>> prime_score(std::span<const double> x, std::int64_t lo, std::int64_t hi,
                                                  double cfo) {
    const cpm::Grid& g = floor_grid();
    const int T = g.T, n = FRONT_LEN + FLOOR_HDR_SYMS;
    struct Cand {
        double fl;
        std::int64_t s0;
        double f;
        Mat<double> L;
    };
    std::vector<Cand> cands;
    const std::int64_t last = std::min<std::int64_t>(hi, static_cast<std::int64_t>(x.size()) - n * T);
    const std::int64_t first = std::max<std::int64_t>(0, lo);
    // Starts a whole symbol apart cover the same symbols but one, so each symbol's FFT is done once per phase (a
    // quarter-symbol offset) and reused. Python redoes them for every start: the same energies, but for rounding.
    const std::size_t n_df = PRIME_CFO.size(), m = static_cast<std::size_t>(g.m);
    std::vector<Mat<double>> rows(4 * n_df);
    for (std::size_t ph = 0; ph < 4; ++ph) {
        const std::int64_t s = first + static_cast<std::int64_t>(ph) * (T / 4);
        if (s > last) break;
        for (std::size_t d = 0; d < n_df; ++d)
            rows[ph * n_df + d] = cpm::energies(g, x, s, n + static_cast<int>((last - s) / T), cfo + PRIME_CFO[d] * g.rate);
    }
    std::size_t step = 0;
    for (std::int64_t s0 = first; s0 <= last; s0 += T / 4, ++step)
        for (std::size_t d = 0; d < n_df; ++d) {
            const double* r = rows[step % 4 * n_df + d][step / 4];
            Mat<double> E(static_cast<std::size_t>(n), m);
            std::copy(r, r + static_cast<std::size_t>(n) * m, E.data.begin());
            Mat<double> L = cpm::tone_llr(g, E);
            const double fl = picked_sum(L, FLOOR);
            cands.push_back({fl, s0, cfo + PRIME_CFO[d] * g.rate, std::move(L)});
        }
    std::stable_sort(cands.begin(), cands.end(), [](const Cand& p, const Cand& q) { return p.fl > q.fl; });
    std::pair<double, std::optional<Hit>> best{-std::numeric_limits<double>::infinity(), std::nullopt};
    for (std::size_t i = 0; i < cands.size() && i < static_cast<std::size_t>(PRIME_TOP); ++i) {
        const auto& c = cands[i];
        const auto r = best_word(false, [&](int w) { return c.fl + word_sum(c.L, words()[static_cast<std::size_t>(w)], FRONT_LEN); });
        if (r.header && r.header->mode != MODE_CALL && r.score > best.first) best = {r.score, Hit{Kind::floor, 0, c.s0, c.f, 0.0, c.fl}};
    }
    return best;
}

namespace {
bool has(std::span<const std::string_view> grids, std::string_view g) {
    return std::find(grids.begin(), grids.end(), g) != grids.end();
}
}  // namespace

HeadFit fit_floor_head(std::span<const double> x, std::int64_t s0, double cfo, bool own, bool both) {
    const auto read = [&](std::int64_t s, double f) {
        return read_floor_head(x, s >= 0 ? std::optional(s) : std::nullopt,
                               both ? std::optional(s + FLOOR_MID_AT) : std::nullopt, f);
    };
    const auto r = read(s0, cfo);
    if (!r.header || r.score < COARSE_LLR) return {std::nullopt, r.score, r.margin, s0, cfo};
    const std::int64_t at = own ? 0 : FLOOR_MID_AT;
    const auto [s, f] = refine(floor_grid(), own ? floor_head_symbols(*r.header) : floor_copy_symbols(*r.header), x, s0 + at, cfo);
    const auto q = read(s - at, f);
    return {q.header, q.score, q.margin, s - at, f};
}

std::optional<cpm::Lock> floor_lock(std::span<const double> x, const Hit& hit, double gate, double margin,
                                    bool calls) {
    if (hit.kind != Kind::floor && hit.kind != Kind::mid) throw std::invalid_argument("floor_lock: not a floor hit");
    const bool own = hit.kind == Kind::floor;
    bool both = !own;  // the header read from copies 1 and 2 combined
    std::int64_t s0 = own ? hit.start : hit.start - FLOOR_MID_AT;
    const std::int64_t s2 = s0 + FLOOR_MID_AT;  // copy 2, if the burst has one
    const bool have2 = s2 + floor_head_samples() <= static_cast<std::int64_t>(x.size());
    if (own ? s0 < 0 : !have2) return std::nullopt;  // its head starts before x; its copy isn't whole
    auto r = fit_floor_head(x, s0, hit.cfo, own, both);
    const auto read = [&] { return r.header && r.score >= gate && r.margin >= margin; };
    if (!read() && own && have2) {
        r = fit_floor_head(x, s0, hit.cfo, own, true);
        both = true;
    }
    if (!read()) return std::nullopt;
    s0 = r.start;
    const double f = r.cfo;
    const FloorHeader* h = &*r.header;
    const bool connect = h->mode == MODE_CONNECT, call = h->mode == MODE_CALL;
    if (call && !calls) return std::nullopt;
    const cpm::Spec* spec = call      ? &handcall::spec()
                            : connect ? cpm::connect_spec_for(CONNECT_GRIDS[static_cast<std::size_t>(h->n_data >> cpm::CONNECT_HASH_BITS)])
                                      : cpm::spec(FLOOR_MODES[static_cast<std::size_t>(h->mode)]);
    const int n_data = connect || call ? 0 : h->n_data;
    const bool dup = connect ? false : h->dup;
    const std::int64_t start = s0 + floor_head_samples();
    const cpm::Grid& gr = cpm::grid_of(*spec);
    const int n_rows = call ? CALL_SYMS[static_cast<std::size_t>(h->n_data)] + (dup ? floor_copy_rows(gr).second : 0)
                            : cpm::layout(gr, cpm::stream_symbols(gr, n_data, dup)).n;
    cpm::Lock l{spec, n_data, dup, start, f, hit.score, hit.lam, 0.0, start + static_cast<std::int64_t>(n_rows) * gr.T,
                both ? s2 + floor_head_samples() : start};
    l.copies = both ? 2 : 1;
    l.head = s0;
    if (connect) l.connect_hash = h->n_data & ((1 << cpm::CONNECT_HASH_BITS) - 1);
    if (call) l.call = h->n_data;
    return l;
}

std::optional<NarrowHead> unknown_head(std::span<const double> x, const Hit& hit) {
    if (hit.kind != Kind::floor || hit.start < 0 ||
        hit.start + floor_head_samples() > static_cast<std::int64_t>(x.size()))
        return std::nullopt;
    const auto r = read_floor_head(x, hit.start, std::nullopt, hit.cfo);
    if (r.header || r.score < COARSE_LLR) return std::nullopt;
    const auto [s, f] = refine(floor_grid(), floor_head_symbols(r.best), x, hit.start, hit.cfo);
    const auto q = read_floor_head(x, s, std::nullopt, f);
    if (q.header || q.score < FLOOR_LLR || q.margin < HOLD_MARGIN) return std::nullopt;
    return NarrowHead{q.best, s, f, q.score};
}

std::optional<cpm::Lock> light_lock(std::span<const double> x, const Hit& hit, int copies) {
    const cpm::Grid& g = *cpm::grid(hit.light());
    const std::int64_t s0 = ofdm_end(hit);
    if (s0 + cpm::hdr_span(g, copies) > static_cast<std::int64_t>(x.size())) return std::nullopt;
    auto l = cpm::lock_at(g, x, s0, hit.cfo, hit.score, copies);
    if (l) l->head = hit.start;
    return l;
}

std::optional<cpm::Lock> prime_lock(std::span<const double> x, std::int64_t lo, std::int64_t hi, double cfo) {
    const auto [sc, hit] = prime_score(x, lo, hi, cfo);
    if (!hit || sc < PRIME_THR) return std::nullopt;
    return floor_lock(x, *hit, PRIME_THR, PRIME_MARGIN);
}

std::int64_t prime_need(std::span<const std::string_view> grids) {
    std::int64_t n = std::any_of(grids.begin(), grids.end(), [](std::string_view g) { return !is_light(g); })
                         ? floor_head_samples() : 0;
    for (const auto g : grids)
        if (is_light(g)) n = std::max<std::int64_t>(n, ofdm_samples() + cpm::hdr_span(*cpm::grid(g), 2));
    return n + floor_grid().T;
}

std::optional<cpm::Lock> prime_any(std::span<const double> x, std::int64_t lo, std::int64_t hi, double cfo,
                                   std::span<const std::string_view> grids) {
    if (std::any_of(grids.begin(), grids.end(), [](std::string_view g) { return !is_light(g); }))
        if (auto l = prime_lock(x, lo, hi, cfo); l && has(grids, l->spec->grid)) return l;
    for (const auto g : grids)
        if (is_light(g)) {
            const int n = ofdm_samples();
            if (auto l = cpm::prime_lock(*cpm::grid(g), x, lo + n, hi + n, cfo)) {
                l->head = l->start - n;
                return l;
            }
        }
    return std::nullopt;
}

}  // namespace data2g::front
