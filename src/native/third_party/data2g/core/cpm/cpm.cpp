#include "cpm/cpm.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <limits>
#include <map>
#include <mutex>
#include <numbers>
#include <stdexcept>
#include <string>

#include "dsp/dsp.hpp"
#include "front/front.hpp"
#include "dsp/fft.hpp"
#include "util/pool.hpp"
#include "waveform/dsp.hpp"

namespace data2g::cpm {

namespace {

using cdouble = std::complex<double>;
constexpr double FS = config::FS;
constexpr double PI = std::numbers::pi;

// numpy's pairwise summation (add.reduce over a contiguous run), so sums,
// means and shares round as the reference's do.
double np_sum(const double* a, std::size_t n) { return dsp::pairwise_sum(std::span<const double>(a, n)); }

double np_sum(const std::vector<double>& v) { return np_sum(v.data(), v.size()); }
double np_mean(const std::vector<double>& v) { return np_sum(v) / static_cast<double>(v.size()); }

// numpy's npy_logaddexp.
double logaddexp(double x, double y) {
    if (x == y) return x + std::numbers::ln2;
    const double d = x - y;
    if (d > 0) return x + std::log1p(std::exp(-d));
    if (d <= 0) return y + std::log1p(std::exp(d));
    return d;
}

void mix_symbols(std::span<const double> x, std::int64_t start, int n_sym, std::size_t T, double freq_hz,
                 cdouble* dst) {
    dsp::mix_symbols(x, start, n_sym, T, freq_hz, FS, dst);
}

void mix_reanchored(std::span<const double> x, std::int64_t start, std::size_t N, double freq_hz, cdouble* dst) {
    dsp::mix_reanchored(x, start, N, freq_hz, FS, dst);
}

// Sum kept sub-window energies |Z[r * g.L + l][k]|^2 (l >= g.guard) for `count` symbols starting at symbol `row0`.
void bins_to_energies(const Grid& g, const Mat<cdouble>& Z, std::size_t row0, std::size_t count, Mat<double>& E_all) {
    const std::size_t gl = static_cast<std::size_t>(g.L), gm = static_cast<std::size_t>(g.m);
    const std::size_t guard = static_cast<std::size_t>(g.guard);
    for (std::size_t i = 0; i < count; ++i) {
        const std::size_t r = row0 + i;
        double* er = E_all[r];
        for (std::size_t l = guard; l < gl; ++l) {
            const cdouble* zr = Z[r * gl + l];
            for (std::size_t k = 0; k < gm; ++k) {
                const double e = zr[k].real() * zr[k].real() + zr[k].imag() * zr[k].imag();
                er[k] = l == guard ? e : er[k] + e;
            }
        }
    }
}

// rows x T complex, contiguous -> each row's forward FFT (numpy's fft, axis=1).
std::vector<cdouble> fft_rows(const cdouble* z, std::size_t rows, std::size_t T) {
    std::vector<cdouble> out(rows * T);
    if (!rows) return out;
    const pocketfft::shape_t shape{rows, T};
    const pocketfft::stride_t stride{static_cast<std::ptrdiff_t>(T * sizeof(cdouble)),
                                     static_cast<std::ptrdiff_t>(sizeof(cdouble))};
    pocketfft::c2c(shape, stride, stride, pocketfft::shape_t{1}, true, z, out.data(), 1.0);
    return out;
}

std::vector<cdouble> fft_rows(const std::vector<cdouble>& z, std::size_t rows, std::size_t T) {
    return fft_rows(z.data(), rows, T);
}

// `rows` symbols of T real samples from x, each zero-padded to 4T -> |rfft|^2 (numpy's rfft(n=4T),
// re^2 + im^2) for bins [bin0, bin0 + n_bins) only (detect's coarse stage).
Mat<double> padded_power_slice(const double* x, std::size_t rows, std::size_t T, std::size_t bin0, std::size_t n_bins) {
    const std::size_t N = 4 * T, nf = 2 * T + 1;
    Mat<double> P(rows, n_bins);
    if (!rows) return P;
    std::vector<double> in(rows * N, 0.0);
    for (std::size_t r = 0; r < rows; ++r)
        std::copy(x + r * T, x + (r + 1) * T, in.begin() + static_cast<std::ptrdiff_t>(r * N));
    std::vector<cdouble> out(rows * nf);
    pocketfft::r2c(pocketfft::shape_t{rows, N},
                   pocketfft::stride_t{static_cast<std::ptrdiff_t>(N * sizeof(double)), static_cast<std::ptrdiff_t>(sizeof(double))},
                   pocketfft::stride_t{static_cast<std::ptrdiff_t>(nf * sizeof(cdouble)), static_cast<std::ptrdiff_t>(sizeof(cdouble))},
                   pocketfft::shape_t{1}, true, in.data(), out.data(), 1.0);
    for (std::size_t r = 0; r < rows; ++r) {
        const cdouble* src = out.data() + r * nf + bin0;
        double* dst = P[r];
        for (std::size_t k = 0; k < n_bins; ++k) dst[k] = src[k].real() * src[k].real() + src[k].imag() * src[k].imag();
    }
    return P;
}

// |Z[:, :nb]| ** 2 as re^2 + im^2 (cpm.py's _sq).
Mat<double> power(const std::vector<cdouble>& Z, std::size_t rows, std::size_t T, std::size_t nb) {
    Mat<double> E(rows, nb);
    for (std::size_t r = 0; r < rows; ++r)
        for (std::size_t k = 0; k < nb; ++k) {
            const cdouble z = Z[r * T + k];
            E[r][k] = z.real() * z.real() + z.imag() * z.imag();
        }
    return E;
}

// cpm._tone_energy: n_sym symbols of mixed samples z (bin 0 at DC) -> (n_sym, nb) energies: one FFT a symbol,
// or (a wide grid) one per sub-window, the kept sub-windows' energies summed in turn. Bins `rate` apart either way.
Mat<double> tone_energy(const Grid& g, const cdouble* z, std::size_t n_sym, std::size_t nb) {
    if (g.L == 1) return power(fft_rows(z, n_sym, g.T), n_sym, g.T, nb);
    const std::size_t L = g.L, ns = nsub(g);
    const auto F = fft_rows(z, n_sym * L, ns);
    Mat<double> E(n_sym, nb);
    for (std::size_t r = 0; r < n_sym; ++r)
        for (std::size_t l = g.guard; l < L; ++l)
            for (std::size_t k = 0; k < nb; ++k) {
                const cdouble v = F[(r * L + l) * ns + k];
                const double e = v.real() * v.real() + v.imag() * v.imag();
                E[r][k] = l == static_cast<std::size_t>(g.guard) ? e : E[r][k] + e;
            }
    return E;
}

Mat<double> tone_energy(const Grid& g, const std::vector<cdouble>& z, std::size_t n_sym, std::size_t nb) {
    return tone_energy(g, z.data(), n_sym, nb);
}

// Python's round() for the half-way cases (banker's), as the layout uses it.
int py_round(double v) { return static_cast<int>(std::nearbyint(v)); }

std::int64_t floor_div(std::int64_t a, std::int64_t b) { return a / b - ((a % b != 0) && ((a < 0) != (b < 0))); }

std::vector<int> gray(int m) {
    std::vector<int> g(m);
    for (int i = 0; i < m; ++i) g[i] = i ^ (i >> 1);
    return g;
}

// The median of each row's energies without its largest, over all rows (np.median of the flattened rest).
double median_rest(const Mat<double>& E) {
    std::vector<double> v;
    v.reserve(E.rows * (E.cols - 1));
    for (std::size_t r = 0; r < E.rows; ++r) {
        const double* row = E[r];
        std::size_t mi = 0;
        double mv = row[0];
        for (std::size_t k = 1; k < E.cols; ++k)
            if (row[k] > mv) mv = row[k], mi = k;
        for (std::size_t k = 0; k < E.cols; ++k)
            if (k != mi) v.push_back(row[k]);
    }
    const std::size_t n = v.size(), h = n / 2;
    std::nth_element(v.begin(), v.begin() + h, v.end());
    if (n % 2) return v[h];
    const double hi = v[h], lo = *std::max_element(v.begin(), v.begin() + h);
    return (lo + hi) / 2;
}

std::vector<double> row_max(const Mat<double>& E) {
    std::vector<double> top(E.rows);
    for (std::size_t r = 0; r < E.rows; ++r) top[r] = *std::max_element(E[r], E[r] + E.cols);
    return top;
}

Mat<double> take_rows(const Mat<double>& E, std::span<const int> rows) {
    Mat<double> out(rows.size(), E.cols);
    for (std::size_t i = 0; i < rows.size(); ++i) std::copy(E[rows[i]], E[rows[i]] + E.cols, out[i]);
    return out;
}

}  // namespace

const Grid* grid(std::string_view name) {
    for (const auto& g : tables::CPM_GRIDS)
        if (g.name == name) return &g;
    return nullptr;
}

const Spec* spec(std::string_view name) {
    for (auto table : {tables::CPM_SPECS, tables::CPM_CTL})
        for (const auto& s : table)
            if (s.name == name) return &s;
    return nullptr;
}

const Grid& grid_of(const Spec& s) { return *grid(s.grid); }

const Spec& ctl(const Grid& g) {
    const std::less<const Grid*> lt;
    const auto on = tables::CPM_GRIDS;
    if (lt(&g, on.data()) || !lt(&g, on.data() + on.size()))
        throw std::invalid_argument(std::string(g.name) + ": not a tables::CPM_GRIDS row");
    return tables::CPM_CTL[&g - on.data()];
}

const std::vector<const Grid*>& grids() {
    static const std::vector<const Grid*> v = [] {
        std::vector<const Grid*> out;
        for (const auto& g : tables::CPM_GRIDS) out.push_back(&g);
        return out;
    }();
    return v;
}

const std::vector<const Spec*>& specs() {
    static const std::vector<const Spec*> v = [] {
        std::vector<const Spec*> out;
        for (const auto& s : tables::CPM_SPECS) out.push_back(&s);
        return out;
    }();
    return v;
}

std::vector<const Spec*> grid_specs(const Grid& g) {
    std::vector<const Spec*> out;
    for (const auto& s : tables::CPM_SPECS)
        if (s.grid == g.name) out.push_back(&s);
    return out;
}

bool shares_rows(const Grid& g, const Grid& h) {
    return g.L > 1 && h.L == 1 && g.m == h.m && g.rate == h.rate && g.f0 == h.f0;
}

std::optional<ConnectHeader> connect_header_for(std::string_view mode) {
    if (mode == "fsk16r25-r1/2") return ConnectHeader{"c16r25", CONNECT_INDEX, CONNECT_HASH_BITS};
    if (mode == "fsk8w50-r1/2") return ConnectHeader{"c8w50", CONNECT_INDEX, CONNECT_HASH_BITS};
    return std::nullopt;
}

int header_value(int index, int n_data, bool dup) {
    const int v = ((index + 2 * dup) << 6) | n_data;
    if (index < 0 || n_data < 0 || n_data >= 64 || v >= 1024) throw std::invalid_argument("cpm header out of range");
    return v;
}

int header_value_for(const Spec& s, int n_data, bool dup, std::optional<int> connect_hash) {
    if (connect_hash) {
        const auto ch = connect_header_for(s.name);
        if (!ch || n_data != 0 || dup || *connect_hash < 0 || *connect_hash >= (1 << ch->bits))
            throw std::invalid_argument("cpm connect_hash out of range");
        return header_value(ch->index, *connect_hash, false);
    }
    return header_value(s.index, n_data, dup);
}

std::span<const std::uint8_t> header_symbols(const Grid& g, int value) {
    return g.header_tones.subspan(static_cast<std::size_t>(value) * g.hdr_len, g.hdr_len);
}

int stream_symbols(const Grid& g, int n_data, bool dup) {
    return (1 + dup) * ctl(g).n_sym + n_data * tables::CPM.data_n / g.bits;
}

namespace {

Layout own_layout(const Grid& g, int n_sym);

// cpm._stream_dup: whether stream_symbols counted a duplicated control.
bool stream_dup(const Grid& g, int n_sym) {
    const int c = ctl(g).n_sym, d = tables::CPM.data_n / g.bits;
    return n_sym >= 2 * c && (n_sym - 2 * c) % d == 0;
}

// cpm._front_layout: no sync or header rows (the floor head before row 0 has them); a dup burst's second
// header copy takes front::floor_copy_rows inside the rows.
Layout front_layout(const Grid& g, int n_sym) {
    Layout L;
    L.hdr_rows.assign(tables::CPM.hdr_copies, {});  // empty copies, as Python's (e, e)
    L.front = 0;
    if (!stream_dup(g, n_sym)) {
        L.n = n_sym;
        for (int r = 0; r < n_sym; ++r) L.data_rows.push_back(r);
        return L;
    }
    const auto [first, k] = front::floor_copy_rows(g);
    L.n = n_sym + k;
    for (int r = 0; r < L.n; ++r)
        if (r < first || r >= first + k) L.data_rows.push_back(r);
    return L;
}

// cpm._light_layout: a LIGHT_GRIDS grid's own layout less its front block.
Layout light_layout(const Grid& g, int n_sym) {
    Layout L = own_layout(g, n_sym);
    const int f = L.front;
    L.n -= f;
    L.sync_rows.erase(L.sync_rows.begin(), L.sync_rows.begin() + f);
    L.sync_tones.erase(L.sync_tones.begin(), L.sync_tones.begin() + f);
    for (auto* v : {&L.sync_rows, &L.data_rows})
        for (auto& r : *v) r -= f;
    for (auto& rows : L.hdr_rows)
        for (auto& r : rows) r -= f;
    L.front = 0;
    return L;
}

Layout layout_for(const Grid& g, int n_sym, bool front_on) {
    if (front_on && front::is_light(g.name)) return light_layout(g, n_sym);
    if (front_on) return front_layout(g, n_sym);
    return own_layout(g, n_sym);
}

// Under the universal front a floor grid's bursts have no sync or header rows of their own (the floor head has
// them): the paths that read them raise, as Python's IndexError, instead of indexing empty rows.
void need_own_rows(const Grid& g, const char* what) {
    if (front::enabled() && !front::is_light(g.name))
        throw std::out_of_range(std::string(what) + ": " + std::string(g.name) +
                                " has no sync or header rows of its own under the universal front");
}

// cpm._front_block: the front block at a burst's rows 0.. (none under the universal front)
std::span<const std::uint8_t> front_block(const Grid& g) {
    return front::enabled() ? std::span<const std::uint8_t>{} : g.preamble;
}

}  // namespace

Layout layout(const Grid& g, int n_sym) { return layout_for(g, n_sym, front::enabled()); }

namespace {
Layout own_layout(const Grid& g, int n_sym) {
    const int H = g.hdr_len, D = std::max(1, py_round(tables::CPM.spacing_s * baud(g)));
    Layout L;
    int r = 0, i = 0;
    auto block = [&](std::span<const std::uint8_t> b) {
        for (auto t : b) {
            L.sync_rows.push_back(r++);
            L.sync_tones.push_back(t);
        }
    };
    auto header = [&] {
        L.hdr_rows.emplace_back(H);
        for (int k = 0; k < H; ++k) L.hdr_rows.back()[k] = r++;
    };
    for (int s = 0; s < std::max(n_sym, 1); s += D, ++i) {
        if (i < tables::CPM.hdr_copies) {  // a sync block before each header copy, none after
            block(i == 0 ? g.preamble : g.mid_block);
            header();
        }
        for (int d = std::min(D, n_sym - s); d > 0; --d) L.data_rows.push_back(r++);
    }
    while (static_cast<int>(L.hdr_rows.size()) < tables::CPM.hdr_copies) {
        block(g.mid_block);
        header();
    }
    L.n = r;
    L.front = static_cast<int>(g.preamble.size());
    return L;
}
}  // namespace

double burst_seconds(const Spec& s, int n_cw, bool dup) {
    const Grid& g = grid_of(s);
    const int n_data = std::max(0, n_cw - 1 - static_cast<int>(dup));
    const int head = !front::enabled() ? 0 : front::is_light(g.name) ? front::ofdm_samples() : front::floor_head_samples();
    return static_cast<double>(head) / FS + static_cast<double>(layout(g, stream_symbols(g, n_data, dup)).n * g.T) / FS +
           2 * tables::CPM.ramp_s;
}

std::vector<int> to_tones(const Grid& g, std::span<const std::uint8_t> bits) {
    if (bits.size() % g.bits) throw std::invalid_argument("bits not a whole number of symbols");
    const auto gr = gray(g.m);
    std::vector<int> out(bits.size() / g.bits);
    for (std::size_t i = 0; i < out.size(); ++i) {
        int idx = 0;
        for (int b = 0; b < g.bits; ++b) idx = (idx << 1) | (bits[i * g.bits + b] & 1);
        out[i] = gr[idx];
    }
    return out;
}

std::vector<double> tones(const Grid& g, std::span<const int> sym, double glide, double offset_hz) {
    const double f0 = g.f0 + offset_hz;
    const int T = g.T;
    std::vector<double> x(sym.size() * T);
    const int ng = static_cast<int>(glide * T);  // samples of glide
    double acc = 0.0;  // np.cumsum: sequential
    if (ng > 1) {
        // the tone index per sample, smoothed: np.convolve(np.pad(a, ng, "edge"),
        // hanning(ng + 2)[1:-1] normalized, "same")[ng:-ng], whose output i is
        // the full convolution's i + (ng - 1) / 2
        std::vector<double> w(ng);
        double sum = 0.0;
        for (int j = 0; j < ng; ++j) sum += w[j] = 0.5 - 0.5 * std::cos(2 * PI * (j + 1) / (ng + 1));
        for (auto& v : w) v /= sum;
        const auto L = static_cast<std::int64_t>(x.size());
        const auto at = [&](std::int64_t k) {  // the edge-padded sequence
            return static_cast<double>(sym[std::clamp<std::int64_t>(k - ng, 0, L - 1) / T]);
        };
        for (std::int64_t i = 0; i < L; ++i) {
            const std::int64_t c = i + ng + (ng - 1) / 2;
            double a = 0.0;
            for (int j = 0; j < ng; ++j) a += at(c - j) * w[j];
            acc += f0 + a * g.rate;
            x[i] = std::numbers::sqrt2 * std::cos(2 * PI * acc / FS);
        }
    } else {
        for (std::size_t i = 0; i < sym.size(); ++i) {
            const double f = f0 + static_cast<double>(sym[i]) * g.rate;
            for (int k = 0; k < T; ++k) {
                acc += f;
                x[i * T + k] = std::numbers::sqrt2 * std::cos(2 * PI * acc / FS);
            }
        }
    }
    const int n_ramp = static_cast<int>(tables::CPM.ramp_s * FS);
    const std::size_t n = x.size();
    for (int i = 0; i < n_ramp && static_cast<std::size_t>(i) < n; ++i) {
        const double ramp = (1 - std::cos(PI * (i + 0.5) / n_ramp)) / 2;
        x[i] *= ramp;
        x[n - 1 - i] *= ramp;
    }
    return x;
}

const tables::CpmTxFilter& tx_filter(const Grid& g, int cap) {
    if (cap < 0 || cap > 2) throw std::out_of_range("no bandwidth cap " + std::to_string(cap));
    return g.tx[cap];
}

std::vector<double> overshoot(const tables::CpmTxFilter& f) {
    std::vector<double> o(config::CLIP_OVERSHOOT.begin(), config::CLIP_OVERSHOOT.end());
    o.resize(static_cast<std::size_t>(f.passes), config::CLIP_OVERSHOOT.back());
    return o;
}

std::vector<double> bandpass(const Grid& g, std::span<const double> x, int cap, bool by_input) {
    const auto& f = tx_filter(g, cap);
    return waveform::tx_condition(x, g.clip_db, overshoot(f), 0, std::numeric_limits<std::size_t>::max(),
                                  {g.f0 - f.bp, g.f0 + (g.m - 1) * g.rate + f.bp}, {}, {}, by_input);
}

double full_level(const Spec& s, int cap) {
    return waveform::clip_level(grid_of(s).clip_db) * std::pow(10.0, waveform::tx_regrowth_db_of(s.name, cap) / 20);
}

std::unique_ptr<waveform::TxStream> tx_stream(const Spec& s, const std::vector<std::vector<std::uint8_t>>& coded,
                                              bool dup, int cap, std::optional<int> connect_hash, double gain) {
    if (config::PROFILE != "hf") return nullptr;
    const Grid& g = grid_of(s);
    auto x = modulate(s, coded, dup, cap, connect_hash);
    if (!waveform::TxStream::fits(x.size())) return nullptr;
    std::vector<double> f;
    if (front::enabled() && front::is_light(g.name))
        f = front::tones_ahead(front::OFDM_GRID, front::light_front(g.name), front_level(s, cap));
    const auto& tf = tx_filter(g, cap);
    return std::make_unique<waveform::TxStream>(std::move(x), g.clip_db, overshoot(tf), 0, std::numeric_limits<std::size_t>::max(),
                                                std::make_pair(g.f0 - tf.bp, g.f0 + (g.m - 1) * g.rate + tf.bp),
                                                std::move(f), gain);
}

double front_level(const Spec& s, int cap) {
    return waveform::clip_level(grid_of(s).clip_db) * std::pow(10.0, waveform::tx_front_db(s.name, cap) / 20);
}

namespace {
// cpm._front_audio: the head on the floor grid, the stream's rows on the burst's, a dup burst's second copy
// inside them; one phase-continuous constant-envelope signal (unit RMS), its tone steps glided (as Python's).
std::vector<double> front_audio(const Spec& s, const std::vector<int>& stream, int n_data, bool dup,
                                std::optional<int> connect_hash, double glide) {
    const Grid &g = grid_of(s), &h = front::floor_grid();
    const auto hdr = front::floor_header_for(s, n_data, dup, connect_hash);
    std::vector<std::pair<const Grid*, std::vector<int>>> segs;
    const auto ints = [](const std::vector<std::uint8_t>& v) { return std::vector<int>(v.begin(), v.end()); };
    segs.emplace_back(&h, ints(front::floor_head_symbols(hdr)));
    if (dup) {
        const int first = front::floor_copy_rows(g).first;
        segs.emplace_back(&g, std::vector<int>(stream.begin(), stream.begin() + first));
        segs.emplace_back(&h, ints(front::floor_copy_symbols(hdr)));
        segs.emplace_back(&g, std::vector<int>(stream.begin() + first, stream.end()));
    } else {
        segs.emplace_back(&g, stream);
    }
    std::vector<double> f;  // the frequency track, a sample a step
    for (const auto& [sg, sym] : segs)
        for (const int t : sym) f.insert(f.end(), static_cast<std::size_t>(sg->T), sg->f0 + static_cast<double>(t) * sg->rate);
    const int ng = static_cast<int>(glide * g.T);  // smoothed as tones(): np.convolve of the edge-padded track
    if (ng > 1) {
        std::vector<double> w(ng);
        double sum = 0.0;
        for (int j = 0; j < ng; ++j) sum += w[j] = 0.5 - 0.5 * std::cos(2 * PI * (j + 1) / (ng + 1));
        for (auto& v : w) v /= sum;
        const auto L = static_cast<std::int64_t>(f.size());
        std::vector<double> sm(f.size());
        for (std::int64_t i = 0; i < L; ++i) {
            const std::int64_t c = i + ng + (ng - 1) / 2;
            double a = 0.0;
            for (int j = 0; j < ng; ++j) a += f[static_cast<std::size_t>(std::clamp<std::int64_t>(c - j - ng, 0, L - 1))] * w[j];
            sm[static_cast<std::size_t>(i)] = a;
        }
        f = std::move(sm);
    }
    std::vector<double> x(f.size());
    double acc = 0.0;  // np.cumsum: sequential
    for (std::size_t i = 0; i < f.size(); ++i) {
        acc += f[i];
        x[i] = std::numbers::sqrt2 * std::cos(2 * PI * acc / FS);
    }
    const int n_ramp = static_cast<int>(tables::CPM.ramp_s * FS);
    const std::size_t n = x.size();
    for (int i = 0; i < n_ramp && static_cast<std::size_t>(i) < n; ++i) {
        const double ramp = (1 - std::cos(PI * (i + 0.5) / n_ramp)) / 2;
        x[i] *= ramp;
        x[n - 1 - i] *= ramp;
    }
    return x;
}
}  // namespace

std::vector<double> tx_audio(const Spec& s, const std::vector<std::vector<std::uint8_t>>& coded, bool dup, int cap,
                             std::optional<int> connect_hash) {
    const Grid& g = grid_of(s);
    auto x = bandpass(g, modulate(s, coded, dup, cap, connect_hash), cap, config::PROFILE != "fm");
    if (!front::enabled() || !front::is_light(g.name)) return x;
    const auto f = front::tones_ahead(front::OFDM_GRID, front::light_front(g.name), front_level(s, cap));
    x.insert(x.begin(), f.begin(), f.end());
    return x;
}

std::vector<double> modulate(const Spec& s, const std::vector<std::vector<std::uint8_t>>& coded, bool dup, int cap,
                             std::optional<int> connect_hash) {
    const Grid& g = grid_of(s);
    const int n_data = static_cast<int>(coded.size()) - 1 - dup;
    std::vector<int> stream;
    for (const auto& c : coded) {
        const auto t = to_tones(g, c);
        stream.insert(stream.end(), t.begin(), t.end());
    }
    if (front::enabled() && !front::is_light(g.name))
        return front_audio(s, stream, n_data, dup, connect_hash, tx_filter(g, cap).glide);
    const Layout L = layout(g, static_cast<int>(stream.size()));
    std::vector<int> sym(L.n);
    for (std::size_t i = 0; i < L.sync_rows.size(); ++i) sym[L.sync_rows[i]] = L.sync_tones[i];
    const auto h = header_symbols(g, header_value_for(s, n_data, dup, connect_hash));
    for (const auto& rows : L.hdr_rows)
        for (std::size_t i = 0; i < rows.size(); ++i) sym[rows[i]] = h[i];
    for (std::size_t i = 0; i < L.data_rows.size(); ++i) sym[L.data_rows[i]] = stream[i];
    return tones(g, sym, tx_filter(g, cap).glide);
}

Mat<double> energies(const Grid& g, std::span<const double> x, std::int64_t start, int n_sym, double cfo, int extra) {
    const std::size_t T = g.T, N = static_cast<std::size_t>(n_sym) * T;
    std::vector<cdouble> z(N);
    mix_symbols(x, start, n_sym, T, g.f0 - extra * g.rate + cfo, z.data());
    return tone_energy(g, z, n_sym, g.m + 2 * extra);
}

Mat<double> shares(const Mat<double>& E) {
    Mat<double> out(E.rows, E.cols);
    for (std::size_t r = 0; r < E.rows; ++r) {
        const double tot = np_sum(E[r], E.cols) + 1e-30;
        for (std::size_t k = 0; k < E.cols; ++k) out[r][k] = E[r][k] / tot;
    }
    return out;
}

// cpm._coarse_powers: x's whole symbols -> (shares n x 4 nb, raw powers for q in (0, 2) n x 2 nb),
// plus all 4 CFO fractions' raw powers into raw4 when requested (CoarseTrack row sharing).
std::pair<Mat<double>, Mat<double>> coarse_powers(const Grid& g, std::span<const double> x, int extra,
                                                  Mat<double>* raw4 = nullptr) {
    const std::size_t T = static_cast<std::size_t>(g.T), n = x.size() / T, nb = g.m + 2 * extra;
    Mat<double> sh(n, 4 * nb), raw(n, 2 * nb);
    if (raw4) *raw4 = Mat<double>(n, 4 * nb);
    if (!n) return {std::move(sh), std::move(raw)};
    const std::size_t L = static_cast<std::size_t>(g.L), ns = static_cast<std::size_t>(nsub(g));
    const std::int64_t bin0 = 4 * (static_cast<std::int64_t>(std::lround(g.f0 / g.rate)) - extra);
    const Mat<double> P = padded_power_slice(x.data(), n * L, ns, static_cast<std::size_t>(bin0), 4 * nb);
    Mat<double> E(n, nb);
    for (int q = 0; q < 4; ++q) {
        for (std::size_t r = 0; r < n; ++r)
            for (std::size_t b = 0; b < nb; ++b) {
                const std::size_t c = static_cast<std::size_t>(q) + 4 * b;
                double e = P[r * L + g.guard][c];
                for (std::size_t l = g.guard + 1; l < L; ++l) e += P[r * L + l][c];
                E[r][b] = e;
            }
        if (q == 0 || q == 2) {
            const std::size_t fr = q == 0 ? 0 : 1;
            for (std::size_t r = 0; r < n; ++r) std::copy(E[r], E[r] + nb, raw[r] + fr * nb);
        }
        if (raw4)
            for (std::size_t r = 0; r < n; ++r) std::copy(E[r], E[r] + nb, (*raw4)[r] + q * nb);
        const Mat<double> S = shares(E);
        for (std::size_t r = 0; r < n; ++r) std::copy(S[r], S[r] + nb, sh[r] + q * nb);
    }
    return {std::move(sh), std::move(raw)};
}

Mat<double> coarse_rows(const Grid& g, std::span<const double> x, int extra) {
    return coarse_powers(g, x, extra).first;
}

namespace {
double median_vec(std::vector<double>& v) {
    const std::size_t n = v.size(), mid = n / 2;
    std::nth_element(v.begin(), v.begin() + static_cast<std::ptrdiff_t>(mid), v.end());
    const double hi = v[mid];
    if (n % 2) return hi;
    return 0.5 * (*std::max_element(v.begin(), v.begin() + static_cast<std::ptrdiff_t>(mid)) + hi);
}

// cpm._presence_from_raw: carrier- and passband-immune M-FSK presence over per-phase raw power slices
// (each a pointer to n rows of 2 * nb doubles, fr=0 at [r*2*nb..], fr=1 at [r*2*nb + nb..]).
struct RawSlice {
    const double* data;
    std::size_t n;
};

double presence_from_raw(const Grid& g, std::span<const RawSlice> raws, int extra) {
    const int m = g.m;
    const std::size_t nb = static_cast<std::size_t>(m + 2 * extra);
    const int nk = 2 * extra + 1;
    const int drop = std::max(2, m / 8);
    const int keep = m - drop;
    double best = 0.0;
    std::vector<double> col, med(nb), Ew, pt(static_cast<std::size_t>(nk) * static_cast<std::size_t>(m));
    std::vector<double> ps1(nb + 1), ps2(nb + 1), prev_u(static_cast<std::size_t>(nk));
    std::vector<int> dq(nb), prev_tone(static_cast<std::size_t>(nk));
    for (const auto& rs : raws) {
        const std::size_t n = rs.n;
        if (n < 2) continue;
        col.resize(n);
        Ew.resize(n * nb);
        for (int fr = 0; fr < PRESENCE_FRACS; ++fr) {
            double max_med = 0.0;
            for (std::size_t b = 0; b < nb; ++b) {
                for (std::size_t r = 0; r < n; ++r) col[r] = rs.data[r * (2 * nb) + static_cast<std::size_t>(fr) * nb + b];
                med[b] = median_vec(col);
                if (med[b] > max_med) max_med = med[b];
            }
            const double floor = 1e-12 * max_med + 1e-30;
            for (std::size_t b = 0; b < nb; ++b) med[b] = 1.0 / std::max(med[b], floor);
            for (std::size_t r = 0; r < n; ++r) {
                const double* src = rs.data + r * (2 * nb) + static_cast<std::size_t>(fr) * nb;
                double* dst = Ew.data() + r * nb;
                for (std::size_t b = 0; b < nb; ++b) dst[b] = src[b] * med[b];
            }
            std::fill(pt.begin(), pt.end(), 0.0);
            // Single O(n * nb) pass over Ew: prefix sums for s1/s2 and monotonic deque for sliding-window argmax.
            for (std::size_t r = 0; r < n; ++r) {
                const double* row = Ew.data() + r * nb;
                ps1[0] = 0.0;
                ps2[0] = 0.0;
                std::size_t head = 0, tail = 0;
                for (std::size_t b = 0; b < nb; ++b) {
                    const double v = row[b];
                    ps1[b + 1] = ps1[b] + v;
                    ps2[b + 1] = ps2[b] + v * v;
                    while (tail > head && row[dq[tail - 1]] < v) --tail;  // strict <: first index wins ties
                    dq[tail++] = static_cast<int>(b);
                    if (b + 1 >= static_cast<std::size_t>(m)) {
                        const int k = static_cast<int>(b + 1) - m;
                        if (dq[head] < k) ++head;
                        const int best_b = dq[head];
                        const int a = best_b - k;
                        const double top = row[best_b];
                        double s1 = ps1[static_cast<std::size_t>(k + m)] - ps1[static_cast<std::size_t>(k)] - top;
                        double s2 = ps2[static_cast<std::size_t>(k + m)] - ps2[static_cast<std::size_t>(k)] - top * top;
                        if (a > 0) {
                            const double vl = row[best_b - 1];
                            s1 -= vl;
                            s2 -= vl * vl;
                        }
                        if (a + 1 < m) {
                            const double vr = row[best_b + 1];
                            s1 -= vr;
                            s2 -= vr * vr;
                        }
                        s1 = std::max(s1, 0.0);
                        s2 = std::max(s2, 0.0);
                        const double nt = s2 / (2.0 * s1 + 1e-30);
                        const double ratio = top / (nt + 1e-30);
                        const double ur = ratio / (ratio + PRESENCE_C);
                        const auto ku = static_cast<std::size_t>(k);
                        if (r > 0 && a != prev_tone[ku]) {
                            const double w = std::min(ur, prev_u[ku]);
                            double* ptk = pt.data() + ku * static_cast<std::size_t>(m);
                            ptk[static_cast<std::size_t>(a)] += w;
                            ptk[static_cast<std::size_t>(prev_tone[ku])] += w;
                        }
                        prev_tone[ku] = a;
                        prev_u[ku] = ur;
                    }
                }
            }
            for (int k = 0; k < nk; ++k) {
                double* ptk = pt.data() + static_cast<std::size_t>(k) * static_cast<std::size_t>(m);
                std::sort(ptk, ptk + m);
                double sum = 0.0;
                for (int j = 0; j < keep; ++j) sum += ptk[j];
                const double v = 0.5 * sum / static_cast<double>(n - 1);
                if (v > best) best = v;
            }
        }
    }
    return best;
}
}  // namespace

double presence(const Grid& g, std::span<const double> x, double reach_hz) {
    const int extra = static_cast<int>(std::ceil(reach_hz / g.rate));
    std::array<Mat<double>, PRESENCE_PHASES> mats;
    std::array<RawSlice, PRESENCE_PHASES> slices;
    for (int ph = 0; ph < PRESENCE_PHASES; ++ph) {
        const std::size_t s = static_cast<std::size_t>(ph * g.T / PRESENCE_PHASES);
        if (s < x.size()) mats[ph] = coarse_powers(g, x.subspan(s), extra).second;
        slices[ph] = {mats[ph].data.data(), mats[ph].rows};
    }
    return presence_from_raw(g, slices, extra);
}

bool present(const Grid& g, std::span<const double> x) {
    const double n = static_cast<double>(x.size() / static_cast<std::size_t>(g.T));
    if (n < PRESENCE_MIN_S * baud(g)) return false;
    return presence(g, x) >= g.presence_a + g.presence_b / std::sqrt(n);
}

CoarseTrack::CoarseTrack(const Grid& g, double reach_hz, CoarseTrack* source)
    : extra(static_cast<int>(std::ceil(reach_hz / g.rate))), g_(&g), source_(source) {
    if (source) {
        if (!shares_rows(g, *source->g_) || source->extra != extra)
            throw std::invalid_argument("CoarseTrack: " + std::string(g.name) + " does not share " +
                                        std::string(source->g_->name) + "'s rows");
        source->keep_raw_ = true;
        for (auto& p : source->P_) p.clear();
    }
}

// cpm.CoarseTrack._sourced: n rows (shares + raw q in (0, 2)) from stream sample nxt out of the source's energies.
bool CoarseTrack::sourced(std::int64_t nxt, std::int64_t n, std::vector<double>& out_e, std::vector<double>& out_r) const {
    const CoarseTrack& src = *source_;
    const std::int64_t Tp = src.g_->T, L = g_->L;
    const std::size_t nb = static_cast<std::size_t>(g_->m + 2 * extra), w = 4 * nb, wr = 2 * nb;
    for (int ph = 0; ph < 4; ++ph) {
        if (!src.s_[ph] || *src.s_[ph] > nxt || (nxt - *src.s_[ph]) % Tp) continue;
        const std::size_t i = static_cast<std::size_t>((nxt - *src.s_[ph]) / Tp), have = src.P_[ph].size() / w;
        if (i + static_cast<std::size_t>(L * n) > have || have != src.E_[ph].size() / w) continue;
        out_e.assign(static_cast<std::size_t>(n) * w, 0.0);
        out_r.assign(static_cast<std::size_t>(n) * wr, 0.0);
        for (std::int64_t r = 0; r < n; ++r) {
            for (std::size_t c = 0; c < w; ++c) {
                double e = src.P_[ph][(i + r * L + g_->guard) * w + c];
                for (std::int64_t l = g_->guard + 1; l < L; ++l) e += src.P_[ph][(i + r * L + l) * w + c];
                out_e[r * w + c] = e;
            }
            std::copy(&out_e[r * w], &out_e[r * w + nb], &out_r[r * wr]);
            std::copy(&out_e[r * w + 2 * nb], &out_e[r * w + 3 * nb], &out_r[r * wr + nb]);
        }
        for (std::size_t j = 0; j < out_e.size(); j += nb) {  // shares per (row, CFO fraction)
            const double tot = np_sum(&out_e[j], nb) + 1e-30;
            for (std::size_t b = 0; b < nb; ++b) out_e[j + b] /= tot;
        }
        return true;
    }
    return false;
}

void CoarseTrack::prune_memos(std::int64_t decided, std::int64_t decided_mid) {
    const std::int64_t T = g_->T;
    std::erase_if(fine_memo, [&](const FineMemo& m) { return m.s < (m.mid ? decided_mid : decided) - T; });
    std::erase_if(header_memo, [&](const HeaderMemo& m) { return m.s < decided; });
}

void CoarseTrack::feed(std::span<const double> buf, std::int64_t off) {
    const std::int64_t T = g_->T, end = off + static_cast<std::int64_t>(buf.size());
    std::erase_if(fine_memo, [&](const FineMemo& m) { return m.s < off + T; });  // (fine reaches T/8 before)
    std::erase_if(header_memo, [&](const HeaderMemo& m) { return m.s < off; });
    const std::size_t nb = static_cast<std::size_t>(g_->m + 2 * extra);
    const std::size_t w = 4 * nb, wr = 2 * nb;
    pool::parallel_for(4, [&](std::size_t ph_u) {
        const int ph = static_cast<int>(ph_u);
        auto& s = s_[ph];
        auto& E = E_[ph];
        auto& R = R_[ph];
        if (!s || *s < off) {
            const std::int64_t first = off + ((ph * T / 4 - off) % T + T) % T;
            if (s) {  // the rows still in buf
                const auto drop = std::min<std::size_t>(E.size() / w, static_cast<std::size_t>((first - *s) / T));
                E.erase(E.begin(), E.begin() + static_cast<std::ptrdiff_t>(drop * w));
                R.erase(R.begin(), R.begin() + static_cast<std::ptrdiff_t>(drop * wr));
                if (keep_raw_) {
                    auto& P = P_[ph];
                    const auto dp = std::min<std::size_t>(P.size() / w, static_cast<std::size_t>((first - *s) / T));
                    P.erase(P.begin(), P.begin() + static_cast<std::ptrdiff_t>(dp * w));
                }
            }
            s = first;
        }
        const std::int64_t nxt = *s + static_cast<std::int64_t>(E.size() / w) * T;
        if (end - nxt < T) return;
        if (keep_raw_) {
            Mat<double> raw4;
            auto [e_new, r_new] = coarse_powers(*g_, buf.subspan(static_cast<std::size_t>(nxt - off)), extra, &raw4);
            P_[ph].insert(P_[ph].end(), raw4.data.begin(), raw4.data.end());
            E.insert(E.end(), e_new.data.begin(), e_new.data.end());
            R.insert(R.end(), r_new.data.begin(), r_new.data.end());
            return;
        }
        std::vector<double> got_e, got_r;
        if (source_ && sourced(nxt, (end - nxt) / T, got_e, got_r)) {
            E.insert(E.end(), got_e.begin(), got_e.end());
            R.insert(R.end(), got_r.begin(), got_r.end());
            return;
        }
        auto [e_new, r_new] = coarse_powers(*g_, buf.subspan(static_cast<std::size_t>(nxt - off)), extra);
        E.insert(E.end(), e_new.data.begin(), e_new.data.end());
        R.insert(R.end(), r_new.data.begin(), r_new.data.end());
    });
}

std::vector<std::pair<std::int64_t, Mat<double>>> CoarseTrack::rows(std::int64_t a, std::int64_t b) const {
    const std::int64_t T = g_->T;
    const std::size_t w = 4 * (g_->m + 2 * extra);
    std::vector<std::pair<std::int64_t, Mat<double>>> out;
    for (int ph = 0; ph < 4; ++ph) {
        if (!s_[ph]) continue;
        const std::int64_t s = *s_[ph], have = static_cast<std::int64_t>(E_[ph].size() / w);
        const std::int64_t k0 = std::max<std::int64_t>(0, -floor_div(s - a, T));  // the first row starting at or after a
        const std::int64_t k1 = std::max(k0, std::min(have, floor_div(b - s, T)));  // rows ending by b
        Mat<double> M(static_cast<std::size_t>(k1 - k0), w);
        std::copy(E_[ph].begin() + static_cast<std::ptrdiff_t>(k0 * w), E_[ph].begin() + static_cast<std::ptrdiff_t>(k1 * w),
                  M.data.begin());
        out.emplace_back(s + k0 * T - a, std::move(M));
    }
    return out;
}

double CoarseTrack::presence(std::int64_t lo, std::int64_t hi) const {
    const std::int64_t T = g_->T;
    const std::size_t wr = 2 * static_cast<std::size_t>(g_->m + 2 * extra);
    std::array<RawSlice, 4> slices{};
    for (int ph = 0; ph < 4; ++ph) {
        if (!s_[ph]) continue;
        const std::int64_t s = *s_[ph], have = static_cast<std::int64_t>(R_[ph].size() / wr);
        const std::int64_t k0 = std::max<std::int64_t>(0, -floor_div(s - lo, T));
        const std::int64_t k1 = std::max(k0, std::min(have, floor_div(hi - s, T)));
        if (k1 - k0 >= 2) slices[ph] = {R_[ph].data() + static_cast<std::size_t>(k0) * wr, static_cast<std::size_t>(k1 - k0)};
    }
    return presence_from_raw(*g_, slices, extra);
}

bool CoarseTrack::present(std::int64_t lo, std::int64_t hi) const {
    const double n = static_cast<double>(std::max<std::int64_t>(0, hi - lo) / g_->T);
    if (n < PRESENCE_MIN_S * baud(*g_)) return false;
    return presence(lo, hi) >= g_->presence_a + g_->presence_b / std::sqrt(n);
}

Detection detect(const Grid& g, std::span<const double> x, double reach_hz, bool fine, bool front_only, int n_sym,
                 double floor, bool mid, const CoarseTrack* track, std::int64_t x0) {
    const Layout L = layout(g, n_sym ? n_sym : stream_symbols(g, 0, false));
    std::span<const int> rows = L.sync_rows, tones_ = L.sync_tones;
    if (front_only) {
        rows = rows.first(L.front);
        tones_ = tones_.first(L.front);
    }
    if (rows.empty())  // a burst under the universal front: its sync is the front's (front.hpp)
        throw std::out_of_range("cpm::detect: " + std::string(g.name) + " has no sync rows of its own here");
    std::vector<int> mid_rows_, mid_tones;
    if (mid) {
        mid_tones.assign(g.mid_block.begin(), g.mid_block.end());
        for (std::size_t i = 0; i < mid_tones.size(); ++i) mid_rows_.push_back(static_cast<int>(i));
        rows = mid_rows_;
        tones_ = mid_tones;
    }
    const std::size_t R = rows.size();
    const std::int64_t span = rows.back() + 1, T = g.T;
    const int extra = static_cast<int>(std::ceil(reach_hz / g.rate));
    const std::size_t nb = g.m + 2 * extra, ndk = 2 * extra + 1;
    Detection best{-1.0, 0, 0.0};
    const std::int64_t len = static_cast<std::int64_t>(x.size());
    // per timing phase: its first symbol's sample in x, coarse_rows of its symbols (cpm.py's detect)
    std::vector<std::pair<std::int64_t, Mat<double>>> C;
    if (track) {
        if (track->extra != extra) throw std::invalid_argument("detect: track's reach differs");
        C = track->rows(x0, x0 + len);
    } else {
        for (int ph = 0; ph < 4; ++ph) {
            const std::int64_t off = std::min(len, ph * T / 4);
            C.emplace_back(off, coarse_rows(g, x.subspan(static_cast<std::size_t>(off)), extra));
        }
    }
    for (int q = 0; q < 4; ++q) {
        const double frac = 0.25 * q;
        for (const auto& [off, E4] : C) {
            const std::int64_t n = static_cast<std::int64_t>(E4.rows);
            if (n < span) continue;
            Mat<double> E(static_cast<std::size_t>(n), nb);
            for (std::int64_t r = 0; r < n; ++r) std::copy(E4[r] + q * nb, E4[r] + (q + 1) * nb, E[r]);
            const std::int64_t J = n - span + 1;
            std::vector<double> S(ndk * J, 0.0);  // S[dk, j] = sum over r of E[rows_r + j, tone_r + dk]
            for (std::size_t dk = 0; dk < ndk; ++dk)
                for (std::int64_t j = 0; j < J; ++j) {
                    double acc = 0.0;
                    for (std::size_t r = 0; r < R; ++r) acc += E[rows[r] + j][tones_[r] + dk];
                    S[dk * J + j] = acc;
                }
            const std::size_t k = std::max_element(S.begin(), S.end()) - S.begin();
            if (S[k] / R > best.score) {
                const std::int64_t dk = static_cast<std::int64_t>(k) / J, j = static_cast<std::int64_t>(k) % J;
                best = {S[k] / R, off + j * T, (dk - extra) * g.rate + frac * g.rate};
            }
        }
    }
    if (fine && best.score >= floor) {  // timing to T/32, CFO to R/16
        // the fine search's samples: [best.start - T/8, best.start + span T + T/8]
        const bool whole = best.start + floor_div(-T, 8) >= 0 && best.start + T / 8 + span * T <= len;
        if (track && whole) {
            const std::int64_t s_abs = x0 + best.start;
            for (const auto& m : track->fine_memo)
                if (m.s == s_abs && m.cfo == best.cfo && m.front_only == front_only && m.mid == mid)
                    return {best.score, m.fine.start - x0, m.fine.cfo};
        }
        const Detection coarse = best;
        double top = 0;
        std::int64_t s_best = 0;
        double c_best = 0;
        bool first = true;
        std::vector<double> on(R), all(R * g.m);
        const std::int64_t step = std::max<std::int64_t>(1, T / 32), lo = floor_div(-T, 8), hi = T / 8;
        // energies() mixes by absolute sample, so one mix per CFO covers every timing offset (a slice of it
        // is what energies(x, s, ...) builds, bit for bit): 5 mixes, not 45
        const std::int64_t a0 = best.start + lo, N = span * T, M = (hi - lo) + N;
        std::vector<cdouble> zq(M), seg(N);
        for (int q = -2; q <= 2; ++q) {
            const double df = (0.0625 * q) * g.rate;
            const double c = best.cfo + df;
            const double w = (-2 * PI) * (g.f0 + c);
            for (std::int64_t i = 0; i < M; ++i) {
                const std::int64_t s = a0 + i;
                if (s < 0 || s >= len) {
                    zq[i] = 0.0;
                    continue;
                }
                const double arg = w * (static_cast<double>(s) / FS);
                zq[i] = {x[s] * std::cos(arg), x[s] * std::sin(arg)};
            }
            for (std::int64_t dt = lo; dt < hi + 1; dt += step) {
                const std::int64_t s = best.start + dt;
                std::copy(zq.begin() + (dt - lo), zq.begin() + (dt - lo) + N, seg.begin());
                const Mat<double> E = tone_energy(g, seg, span, g.m);
                for (std::size_t r = 0; r < R; ++r) {
                    on[r] = E[rows[r]][tones_[r]];
                    std::copy(E[rows[r]], E[rows[r]] + g.m, all.begin() + r * g.m);
                }
                const double v = np_sum(on) / np_sum(all);
                // Python's max over (score, start, cfo) tuples
                if (first || v > top || (v == top && (s > s_best || (s == s_best && c > c_best)))) {
                    top = v, s_best = s, c_best = c, first = false;
                }
            }
        }
        best.start = s_best;
        best.cfo = c_best;
        if (track && whole)
            track->fine_memo.push_back({x0 + coarse.start, coarse.cfo, front_only, mid, {best.score, x0 + best.start, best.cfo}});
    }
    return best;
}

namespace {

// cpm.spill: the share of Es each neighbour of a row's strongest tone holds over N0, 0..1 (#244).
double spill(const Mat<double>& E, double n0, double es) {
    std::vector<double> nb(E.rows);
    for (std::size_t r = 0; r < E.rows; ++r) {
        const auto a = static_cast<std::size_t>(std::max_element(E[r], E[r] + E.cols) - E[r]);  // np.argmax: first
        nb[r] = (a > 0 ? E[r][a - 1] : n0) + (a + 1 < E.cols ? E[r][a + 1] : n0) - 2 * n0;
    }
    return std::clamp(np_mean(nb) / 2 / es, 0.0, 1.0);
}

// np.median of v (reordered).
double np_median(std::vector<double>& v) {
    const std::size_t n = v.size(), h = n / 2;
    std::nth_element(v.begin(), v.begin() + h, v.end());
    if (n % 2) return v[h];
    const double hi = v[h], lo = *std::max_element(v.begin(), v.begin() + h);
    return (lo + hi) / 2;
}

// cpm.tone_floors: per-tone noise floors, N0 times the tone's median over the tones' median where it stands
// FLOOR_SIGMAS standard errors over that (a steady carrier), N0 elsewhere; empty where none does. median_se:
// sqrt(n) times the median's relative standard error (cpm._median_se: 1.44 exponential, a wide grid's k-sum less).
std::vector<double> tone_floors(const Mat<double>& E, double n0, double median_se = 1.44) {
    if (!E.rows) return {};
    std::vector<double> med(E.cols), col(E.rows);
    for (std::size_t k = 0; k < E.cols; ++k) {
        for (std::size_t r = 0; r < E.rows; ++r) col[r] = E[r][k];
        med[k] = np_median(col);
    }
    std::vector<double> sorted = med;
    const double ref = np_median(sorted);
    const double bar = ref * (1 + FLOOR_SIGMAS * median_se / std::sqrt(static_cast<double>(E.rows)));
    std::vector<double> nb(E.cols, n0);
    bool any = false;
    for (std::size_t k = 0; k < E.cols; ++k)
        if (med[k] > bar) nb[k] = n0 * (med[k] / ref), any = true;
    return any ? nb : std::vector<double>{};
}

// cpm._tone_gain: tone_metric as E * gain - offset. One N0 (gain, off empty): the square law's
// scale = Es / (N0 (N0 + Es)), the codeword's Es, N0 plus the spill. Per-tone floors (tone_floors):
// gain[k] = Es / (N_k (N_k + Es)), off[k] = ln(1 + Es / N_k). A wide grid's energies sum k sub-windows:
// Es and N0 are a sub-window's, the offset once per sub-window (k ln(1 + Es / N_k)).
struct ToneGain {
    double scale = 0.0;
    std::vector<double> gain, off;
    bool flat() const { return gain.empty(); }
    double at(double e, std::size_t k) const { return flat() ? e * scale : e * gain[k] - off[k]; }
};

ToneGain tone_gain(const Mat<double>& E, const Grid& g) {
    const double kd = kept(g);
    const auto top = row_max(E);
    const double mtop = np_mean(top);
    double n0 = median_rest(E) / g.noise_median;  // exponential: median = N0 ln 2 (k summed: gamma(k)'s)
    n0 = std::max(n0, 1e-12 * mtop + 1e-300);
    ToneGain out;
    auto nb = tone_floors(E, n0, g.median_se);
    if (!nb.empty()) {
        Mat<double> Ew(E.rows, E.cols);  // whitened, for Es and the spill
        for (std::size_t r = 0; r < E.rows; ++r)
            for (std::size_t k = 0; k < E.cols; ++k) Ew[r][k] = E[r][k] * (n0 / nb[k]);
        const double es = std::max(np_mean(row_max(Ew)) / kd - n0, 1e-3 * n0);
        const double sp = spill(Ew, kd * n0, kd * es) * es;
        out.gain.resize(E.cols);
        out.off.resize(E.cols);
        for (std::size_t k = 0; k < E.cols; ++k) {
            const double n = nb[k] + sp;
            out.gain[k] = es / (n + es) / n;
            out.off[k] = kd * std::log1p(es / n);
        }
        return out;
    }
    const double es = std::max(mtop / kd - n0, 1e-3 * n0);
    n0 += spill(E, kd * n0, kd * es) * es;
    out.scale = es / (n0 + es) / n0;
    return out;
}

// cpm._spill_level: N0, the per-tone floors (empty: none), the energies whitened by them, Es and spill().
struct SpillLevel {
    double n0;
    std::vector<double> nb;
    Mat<double> Ew;
    double es, a;
};

SpillLevel spill_level(const Mat<double>& E) {
    SpillLevel s;
    s.n0 = std::max(median_rest(E) / std::numbers::ln2, 1e-12 * np_mean(row_max(E)) + 1e-300);
    s.nb = tone_floors(E, s.n0);
    s.Ew = E;
    if (!s.nb.empty())
        for (std::size_t r = 0; r < E.rows; ++r)
            for (std::size_t k = 0; k < E.cols; ++k) s.Ew[r][k] = E[r][k] * (s.n0 / s.nb[k]);
    s.es = std::max(np_mean(row_max(s.Ew)) - s.n0, 1e-3 * s.n0);
    s.a = spill(s.Ew, s.n0, s.es);
    return s;
}

// tone_metric(g, E, use) where `use` uses leak_metric (ctl/data/dd on L=1 grids) and E's spill is significant.
std::optional<Mat<double>> leak_of(const Grid& g, const Mat<double>& E, Use use) {
    if (kept(g) != 1 || use == Use::lock || !spill_significant(E)) return std::nullopt;
    return leak_metric(E, LEAK_K);
}

// cpm.tone_metric where a tone has a floor of its own (one N0: E * scale, left to the callers).
Mat<double> tone_metric(const Mat<double>& E, const ToneGain& tg) {
    Mat<double> G(E.rows, E.cols);
    for (std::size_t r = 0; r < E.rows; ++r)
        for (std::size_t k = 0; k < E.cols; ++k) G[r][k] = tg.at(E[r][k], k);
    return G;
}

}  // namespace

Mat<double> tone_metric(const Grid& g, const Mat<double>& E, Use use) {
    if (auto G = leak_of(g, E, use)) return std::move(*G);
    const ToneGain tg = tone_gain(E, g);
    return tone_metric(E, tg);
}

bool spill_significant(const Mat<double>& E) {
    const SpillLevel s = spill_level(E);
    if (s.a <= 0) return false;
    std::vector<double> x(E.rows);  // the per-row terms spill() takes the mean of
    for (std::size_t r = 0; r < E.rows; ++r) {
        const double* w = s.Ew[r];
        const auto a = static_cast<std::size_t>(std::max_element(w, w + E.cols) - w);  // np.argmax: first
        x[r] = ((a > 0 ? w[a - 1] : s.n0) + (a + 1 < E.cols ? w[a + 1] : s.n0) - 2 * s.n0) / 2 / s.es;
    }
    const double mean = np_mean(x);
    std::vector<double> d2(x.size());
    for (std::size_t i = 0; i < x.size(); ++i) d2[i] = (x[i] - mean) * (x[i] - mean);
    const double sd = std::sqrt(np_mean(d2));  // np.std
    return s.a >= LEAK_Z * sd / std::sqrt(static_cast<double>(x.size()));
}

Mat<double> leak_metric(const Mat<double>& E, double k) {
    const SpillLevel s = spill_level(E);
    const std::size_t m = E.cols;
    const double ka = k * s.a * s.es, leak = s.a * s.es;
    std::vector<double> N(m), side_g(m), side_o(m), own_g(m), own_o(m, 0.0);
    for (std::size_t t = 0; t < m; ++t) {
        N[t] = (s.nb.empty() ? s.n0 : s.nb[t]) + ka;
        side_g[t] = leak / (N[t] + leak) / N[t];
        side_o[t] = std::log1p(leak / N[t]);
        own_g[t] = s.es / (N[t] + s.es) / N[t];
        if (!s.nb.empty()) own_o[t] = std::log1p(s.es / N[t]);  // a row constant only when the floors are equal
    }
    Mat<double> G(E.rows, m);
    for (std::size_t r = 0; r < E.rows; ++r)
        for (std::size_t t = 0; t < m; ++t) {
            double v = s.nb.empty() ? E[r][t] * own_g[t] : E[r][t] * own_g[t] - own_o[t];
            v += t > 0 ? E[r][t - 1] * side_g[t - 1] - side_o[t - 1] : 0.0;  // outside the grid: no term
            v += t + 1 < m ? E[r][t + 1] * side_g[t + 1] - side_o[t + 1] : 0.0;
            G[r][t] = v;
        }
    return G;
}

std::vector<double> symbol_ll(const Grid& g, const Mat<double>& E) {
    const auto gr = gray(g.m);
    std::vector<double> out(E.rows * g.m);
    if (const auto G = leak_of(g, E, Use::data)) {
        for (std::size_t r = 0; r < E.rows; ++r)
            for (int v = 0; v < g.m; ++v) out[r * g.m + v] = (*G)[r][gr[v]];
        return out;
    }
    const ToneGain tg = tone_gain(E, g);
    for (std::size_t r = 0; r < E.rows; ++r)
        for (int v = 0; v < g.m; ++v) out[r * g.m + v] = tg.at(E[r][gr[v]], gr[v]);
    return out;
}

std::vector<double> llrs(const Grid& g, const Mat<double>& E) {
    if (const auto G = leak_of(g, E, Use::ctl)) return bit_llrs(g, *G);
    const ToneGain tg = tone_gain(E, g);
    return tg.flat() ? bit_llrs(g, E, tg.scale) : bit_llrs(g, tone_metric(E, tg));
}

// cpm.bit_llrs: (n_sym, m) tone log-likelihoods (metric * scale) -> llrs's coded-bit LLRs (their marginals).
std::vector<double> bit_llrs(const Grid& g, const Mat<double>& metric, double scale) {
    const Mat<double>& E = metric;
    const auto gr = gray(g.m);
    std::vector<int> label(g.m);  // tone -> the bit group it carries
    for (int i = 0; i < g.m; ++i) label[gr[i]] = i;
    std::vector<double> out(E.rows * g.bits);
    for (std::size_t r = 0; r < E.rows; ++r)
        for (int b = 0; b < g.bits; ++b) {
            double l[2] = {-INFINITY, -INFINITY};
            bool any[2] = {false, false};
            for (int t = 0; t < g.m; ++t) {
                const int bit = (label[t] >> (g.bits - 1 - b)) & 1;
                const double m = E[r][t] * scale;
                l[bit] = any[bit] ? logaddexp(l[bit], m) : m;
                any[bit] = true;
            }
            out[r * g.bits + b] = l[0] - l[1];
        }
    return out;
}

namespace {

// cpm._all_words / header_rows / mid_rows: per grid, every valid word (regular + CONNECT_HEADER),
// each word's header rows for 1..HDR_COPIES, and the span they reach (symbols).
struct WordEntry {
    const Spec* spec = nullptr;
    int n_data = 0;
    bool dup = false;
    std::optional<int> connect_hash{};
    int value = 0;
};

struct WordRows {
    std::vector<WordEntry> words;
    std::vector<std::vector<std::vector<int>>> rows;  // [copies - 1][word]
    std::vector<int> span;                           // [copies - 1]
    std::vector<int> mid;                            // [word]: the row its mid block starts at (cpm.mid_rows)
};

const Spec* connect_spec(std::string_view grid_name) {
    if (grid_name == "c16r25") return spec("fsk16r25-r1/2");
    if (grid_name == "c8w50") return spec("fsk8w50-r1/2");
    return nullptr;
}

const WordRows& word_rows(const Grid& g) {
    need_own_rows(g, "cpm header rows");
    // per switch state (the parity tests toggle it); under the front a floor grid keeps its own layout's rows,
    // which nothing reads there (its header is the floor head's)
    static const auto build = [](bool front_on) {
        std::vector<std::pair<std::string_view, WordRows>> out;
        for (const auto& gg : tables::CPM_GRIDS) {
            WordRows w{{}, std::vector<std::vector<std::vector<int>>>(tables::CPM.hdr_copies),
                       std::vector<int>(tables::CPM.hdr_copies, 0), {}};
            auto add_word = [&](const Spec* s, int n, bool d, std::optional<int> ch, int val) {
                w.words.push_back({s, n, d, ch, val});
                const Layout L = layout_for(gg, stream_symbols(gg, n, d), front_on && front::is_light(gg.name));
                w.mid.push_back(L.sync_rows[L.front]);
                std::vector<int> r;
                for (int c = 0; c < tables::CPM.hdr_copies; ++c) {
                    r.insert(r.end(), L.hdr_rows[c].begin(), L.hdr_rows[c].end());
                    w.span[c] = std::max(w.span[c], r.back() + 1);
                    w.rows[c].push_back(r);
                }
            };
            for (const Spec* s : grid_specs(gg))
                for (bool d : {false, true})
                    for (int n = 0; n <= tables::CPM.max_data; ++n)
                        add_word(s, n, d, std::nullopt, header_value(s->index, n, d));
            if (const Spec* cs = connect_spec(gg.name))
                for (int h = 0; h < (1 << CONNECT_HASH_BITS); ++h)
                    add_word(cs, 0, false, h, header_value(CONNECT_INDEX, h, false));
            out.emplace_back(gg.name, std::move(w));
        }
        return out;
    };
    static const std::array cache{build(false), build(true)};
    for (const auto& [name, w] : cache[front::enabled()])
        if (name == g.name) return w;
    throw std::out_of_range("no CPM grid " + std::string(g.name));
}

Lock make_lock(const Grid& g, std::int64_t s0, double cfo, double score, const Header& h, int copies) {
    const Layout L = layout(g, stream_symbols(g, h.n_data, h.dup));
    Lock l{h.spec, h.n_data, h.dup, s0, cfo, score, h.score, h.score - h.runner_up,
           s0 + L.n * g.T, s0 + static_cast<std::int64_t>(L.hdr_rows[copies - 1].back() + 1) * g.T};
    l.copies = copies;
    l.connect_hash = h.connect_hash;
    return l;
}

}  // namespace

std::int64_t hdr_span(const Grid& g, int copies) {
    return static_cast<std::int64_t>(word_rows(g).span.at(copies - 1)) * g.T;
}

Mat<double> tone_llr(const Grid& g, const Mat<double>& E) {
    const ToneGain tg = tone_gain(E, g);
    const auto at = [&](std::size_t r, std::size_t k) { return tg.at(E[r][k], k); };
    const double lm = std::log(static_cast<double>(g.m));
    const double keep = std::log1p(-tables::CPM.llr_eps), floor_ = std::log(tables::CPM.llr_eps);
    Mat<double> L(E.rows, E.cols);
    for (std::size_t r = 0; r < E.rows; ++r) {
        double tot = at(r, 0);  // np.logaddexp.reduce: left to right
        for (std::size_t k = 1; k < E.cols; ++k) tot = logaddexp(tot, at(r, k));
        for (std::size_t k = 0; k < E.cols; ++k) L[r][k] = logaddexp(keep + (at(r, k) - tot + lm), floor_);
    }
    return L;
}

namespace {

double front_llr(const Grid& g, const Mat<double>& L) {
    const auto f = front_block(g);
    std::vector<double> v(f.size());
    for (std::size_t i = 0; i < v.size(); ++i) v[i] = L[i][f[i]];
    return np_sum(v);
}

// cpm._segments: tone_llr over header copies of hdr_len rows each, each copy's sum floored at 0.
double segments(const Grid& g, const Mat<double>& L, const std::vector<int>& rows, std::span<const std::uint8_t> t) {
    double out = 0.0;
    std::vector<double> v(g.hdr_len);
    for (std::size_t i = 0; i < rows.size(); i += g.hdr_len) {
        for (int j = 0; j < g.hdr_len; ++j) v[j] = L[rows[i + j]][t[j]];
        out += std::max(np_sum(v), 0.0);
    }
    return out;
}

}  // namespace

Header read_header(const Grid& g, std::span<const double> x, std::int64_t s0, double cfo, int copies) {
    const WordRows& W = word_rows(g);
    const auto& rows = W.rows.at(copies - 1);
    const Mat<double> L = tone_llr(g, energies(g, x, s0, W.span[copies - 1], cfo));
    const double front = front_llr(g, L);
    Header best{nullptr, 0, false, -INFINITY, -INFINITY, front, std::nullopt};
    for (std::size_t k = 0; k < W.words.size(); ++k) {
        const WordEntry& we = W.words[k];
        const auto t = header_symbols(g, we.value);
        const double score = std::max(front, 0.0) + segments(g, L, rows[k], t);
        // ties: the later word, as argsort(...)[::-1] over a stable sort
        if (score >= best.score) {
            best.runner_up = best.score;
            best = {we.spec, we.n_data, we.dup, score, best.runner_up, front, we.connect_hash};
        } else if (score > best.runner_up) {
            best.runner_up = score;
        }
    }
    return best;
}

namespace {
Soft soft_from_energies(const Grid& g, const Mat<double>& E_all, const Layout& L, int n_data, bool dup) {
    Soft out;
    out.E = take_rows(E_all, L.data_rows);
    std::size_t i = 0;
    for (int k = 0; k < 1 + dup + n_data; ++k) {
        const std::size_t n = k < 1 + dup ? ctl(g).n_sym : tables::CPM.data_n / g.bits;
        Mat<double> part(n, out.E.cols);
        std::copy(out.E[i], out.E[i] + n * out.E.cols, part.data.begin());
        out.slots.push_back(k < 1 + dup ? llrs(g, part) : symbol_ll(g, part));
        i += n;
    }
    return out;
}
}  // namespace

Soft soft(const Grid& g, std::span<const double> x, std::int64_t s0, double cfo, int n_data, bool dup) {
    const Layout L = layout(g, stream_symbols(g, n_data, dup));
    return soft_from_energies(g, energies(g, x, s0, L.n, cfo), L, n_data, dup);
}

namespace {

// cpm._lock_header: (the noncoherent reading if it passes; else, the grid having
// coh_lock gates and the noncoherent score reaching COH_PREGATE, the coherent
// reading if it passes them; else the noncoherent one; passed). copies 1: the
// first gates.
std::pair<Header, bool> lock_header(const Grid& g, std::span<const double> x, std::int64_t s0, double cfo, int copies) {
    const bool one = copies == 1;
    const Header h = read_header(g, x, s0, cfo, copies);
    if (h.score >= (one ? g.lock_llr1 : g.lock_llr2) &&
        h.score - h.runner_up >= (one ? tables::CPM.hdr_margin1 : tables::CPM.hdr_margin2))
        return {h, true};
    if (const auto gates = coh_lock(g); gates && h.score >= COH_PREGATE[one ? 0 : 1]) {
        const Header c = coh_read_header(g, x, s0, cfo, copies);
        if (c.score >= (*gates)[one ? 0 : 1] && c.score - c.runner_up >= (*gates)[one ? 2 : 3])
            return {c, true};
    }
    return {h, false};
}

}  // namespace

std::optional<Lock> lock_at(const Grid& g, std::span<const double> x, std::int64_t s0, double cfo, double score,
                            int copies) {
    const auto [h, ok] = lock_header(g, x, s0, cfo, copies);
    if (!ok) return std::nullopt;
    return make_lock(g, s0, cfo, score, h, copies);
}

const Spec* connect_spec_for(std::string_view grid_name) { return connect_spec(grid_name); }

double peak_ratio(const Grid& g, std::span<const double> x, std::int64_t s0, double cfo, bool mid) {
    const auto f = mid ? g.mid_block : g.preamble;
    const Mat<double> E = shares(energies(g, x, s0, static_cast<int>(f.size()), cfo));
    std::vector<double> on(f.size());
    for (std::size_t i = 0; i < f.size(); ++i) on[i] = E[i][f[i]];
    return np_mean(on) / np_mean(row_max(E));
}

std::optional<Lock> find(const Grid& g, std::span<const double> x, std::optional<double> threshold, double reach_hz,
                         bool front_only, std::int64_t lo, std::optional<std::int64_t> hi, bool wait,
                         const CoarseTrack* track, std::int64_t x0) {
    need_own_rows(g, "cpm::find");
    const double floor = threshold.value_or(g.sync_threshold);
    const std::int64_t len = static_cast<std::int64_t>(x.size()), T = g.T;
    const Layout L0 = layout(g, stream_symbols(g, 0, false));
    Detection d;
    if (lo || hi) {
        const std::int64_t span = ((front_only && L0.front ? L0.sync_rows[L0.front - 1] : L0.sync_rows.back()) + 2) * T;  // (front 0: [-1])
        const std::int64_t a = std::min(len, std::max<std::int64_t>(0, lo - T)), b = hi ? std::min(len, *hi + span + T) : len;
        d = detect(g, x.subspan(a, std::max<std::int64_t>(0, b - a)), reach_hz, true, front_only, 0, floor, false, track,
                   x0 + a);
        d.start += a;
        if (!(lo <= d.start && d.start < hi.value_or(len))) return std::nullopt;
    } else {
        d = detect(g, x, reach_hz, true, front_only, 0, floor, false, track, x0);
    }
    if (d.score < floor) return std::nullopt;
    if (d.start + hdr_span(g, 1) > len) return std::nullopt;  // its header copy is still arriving
    if (d.start < 0) return std::nullopt;  // its front is cut off
    if (threshold) return make_lock(g, d.start, d.cfo, d.score, read_header(g, x, d.start, d.cfo, 1), 1);
    std::optional<std::pair<Header, bool>> got;
    if (track)
        for (const auto& m : track->header_memo)
            if (m.s == x0 + d.start && m.cfo == d.cfo) {
                got = {m.h, m.ok};
                break;
            }
    if (!got) {
        got = lock_header(g, x, d.start, d.cfo, 1);
        if (track) track->header_memo.push_back({x0 + d.start, d.cfo, got->first, got->second});
    }
    const auto [h, ok] = *got;
    if (ok) return make_lock(g, d.start, d.cfo, d.score, h, 1);
    if (h.front < g.wait_llr) return std::nullopt;  // noise, or a burst's data or a later sync block, its front missed
    // a front, its first header copy faded: both copies, once the second is in
    Lock cand{};
    cand.wait = true;
    cand.start = d.start;
    cand.cfo = d.cfo;
    cand.score = d.score;
    cand.header_end = cand.end = d.start + hdr_span(g, 2);
    if (cand.header_end <= len) return late_lock(g, x, cand);
    if (wait) return cand;
    return std::nullopt;
}

std::optional<Lock> find_mid(const Grid& g, std::span<const double> x, std::int64_t lo,
                             std::optional<std::int64_t> hi, const CoarseTrack* track, std::int64_t x0) {
    need_own_rows(g, "cpm::find_mid");
    const std::int64_t T = g.T, nb = static_cast<std::int64_t>(g.mid_block.size()),
                       len = static_cast<std::int64_t>(x.size());
    const std::int64_t a = std::min(len, std::max<std::int64_t>(0, lo - T)),
                       b = hi ? std::min(len, *hi + (nb + 1) * T) : len;
    Detection d = detect(g, x.subspan(a, std::max<std::int64_t>(0, b - a)), 150.0, true, false, 0, g.mid_threshold, true,
                         track, x0 + a);
    d.start += a;
    if (d.score < g.mid_threshold || !(lo <= d.start && d.start < hi.value_or(len))) return std::nullopt;
    if (d.start + (nb + g.hdr_len) * T > len) return std::nullopt;  // its second header copy is still arriving
    // each word puts its mid block at its own row: read at the start it implies (cpm.read_mid)
    const WordRows& W = word_rows(g);
    const int copies = tables::CPM.hdr_copies;
    const auto& rows = W.rows[copies - 1];
    std::vector<std::pair<std::int64_t, Mat<double>>> L;
    Header best{nullptr, 0, false, -INFINITY, -INFINITY, 0.0, std::nullopt};
    std::int64_t best_s = 0;
    std::vector<double> vm(g.mid_block.size());
    for (std::size_t k = 0; k < W.words.size(); ++k) {
        const WordEntry& we = W.words[k];
        const std::int64_t b1 = W.mid[k], s0 = d.start - b1 * T;
        if (s0 < 0) continue;
        auto it = std::find_if(L.begin(), L.end(), [&](const auto& e) { return e.first == s0; });
        if (it == L.end()) {
            L.emplace_back(s0, tone_llr(g, energies(g, x, s0, W.span[copies - 1], d.cfo)));
            it = L.end() - 1;
        }
        const Mat<double>& Ls = it->second;
        const auto t = header_symbols(g, we.value);
        for (std::size_t i = 0; i < vm.size(); ++i) vm[i] = Ls[b1 + i][g.mid_block[i]];
        const double score = std::max(front_llr(g, Ls), 0.0) + np_sum(vm) + segments(g, Ls, rows[k], t);
        if (score >= best.score) {  // ties: the later word (read_header)
            best.runner_up = best.score;
            best = {we.spec, we.n_data, we.dup, score, best.runner_up, 0.0, we.connect_hash};
            best_s = s0;
        } else if (score > best.runner_up) {
            best.runner_up = score;
        }
    }
    if (!best.spec || best.score < g.mid_llr || best.score - best.runner_up < tables::CPM.hdr_margin2)
        return std::nullopt;
    return make_lock(g, best_s, d.cfo, d.score, best, copies);
}

std::optional<Lock> prime_lock(const Grid& g, std::span<const double> x, std::int64_t lo, std::int64_t hi, double cfo) {
    const WordRows& W = word_rows(g);
    const int copies = tables::CPM.hdr_copies;
    const auto& rows = W.rows[copies - 1];
    // a start a whole symbol later reads the same symbols one row on: per phase and CFO, one tone_llr over
    // the window and the rows after it (its scale from all of them), sliced per start (cpm.prime_lock)
    const std::int64_t step = std::max<std::int64_t>(1, g.T / PRIME_STEP);
    const std::size_t n_rows = static_cast<std::size_t>(W.span[copies - 1]);
    const std::int64_t n_pos = (hi - lo) / g.T + 1;
    std::vector<std::int64_t> phases;
    for (std::int64_t p = 0; p < g.T; p += step) phases.push_back(p);
    constexpr std::size_t NC = std::size(PRIME_CFO);
    std::vector<Mat<double>> LL;
    for (auto p : phases)
        for (double df : PRIME_CFO)
            LL.push_back(tone_llr(g, energies(g, x, lo + p, static_cast<int>(n_rows + n_pos), cfo + df * g.rate)));
    double best = -INFINITY, best_cfo = 0.0;
    std::int64_t best_s = 0;
    std::size_t best_k = 0;
    std::vector<double> vm(g.mid_block.size());
    for (std::int64_t m = 0; m < n_pos; ++m) {
        for (std::size_t pi = 0; pi < phases.size(); ++pi) {
            const std::int64_t s0 = lo + m * g.T + phases[pi];
            if (s0 > hi) continue;
            for (std::size_t ci = 0; ci < NC; ++ci) {
                const Mat<double>& all = LL[pi * NC + ci];
                Mat<double> L(n_rows, all.cols);
                std::copy(all[static_cast<std::size_t>(m)], all[static_cast<std::size_t>(m)] + n_rows * all.cols, L.data.begin());
                const double front = std::max(front_llr(g, L), 0.0);
                for (std::size_t k = 0; k < W.words.size(); ++k) {
                    const std::size_t b1 = static_cast<std::size_t>(W.mid[k]);
                    for (std::size_t i = 0; i < vm.size(); ++i) vm[i] = L[b1 + i][g.mid_block[i]];
                    const auto t = header_symbols(g, W.words[k].value);
                    const double sc = front + std::max(np_sum(vm), 0.0) + segments(g, L, rows[k], t);
                    if (sc > best) best = sc, best_s = s0, best_cfo = cfo + PRIME_CFO[ci] * g.rate, best_k = k;
                }
            }
        }
    }
    if (best < PRIME_LLR) return std::nullopt;
    const WordEntry& we = W.words[best_k];
    return make_lock(g, best_s, best_cfo, best, Header{we.spec, we.n_data, we.dup, best, best, 0.0, we.connect_hash}, copies);
}

std::int64_t confirm_end(const Grid& g, const Lock& l) {
    need_own_rows(g, "cpm::confirm_end");
    const Layout lay = layout(g, stream_symbols(g, l.n_data, l.dup));
    return l.start + static_cast<std::int64_t>(lay.hdr_rows[1].back() + 1) * g.T;
}

double confirm(const Grid& g, std::span<const double> x, const Lock& l) {
    need_own_rows(g, "cpm::confirm");
    const Layout lay = layout(g, stream_symbols(g, l.n_data, l.dup));
    const Mat<double> L = tone_llr(g, energies(g, x, l.start, lay.hdr_rows[1].back() + 1, l.cfo));
    const auto t = header_symbols(g, header_value_for(*l.spec, l.n_data, l.dup, l.connect_hash));
    const int b1 = lay.sync_rows[lay.front];
    std::vector<double> vm(g.mid_block.size()), vh(lay.hdr_rows[1].size());
    for (std::size_t i = 0; i < vm.size(); ++i) vm[i] = L[b1 + i][g.mid_block[i]];
    for (std::size_t i = 0; i < vh.size(); ++i) vh[i] = L[lay.hdr_rows[1][i]][t[i]];
    return np_sum(vm) + np_sum(vh);
}

std::optional<Lock> late_lock(const Grid& g, std::span<const double> x, const Lock& cand) {
    need_own_rows(g, "cpm::late_lock");
    const auto [h, ok] = lock_header(g, x, cand.start, cand.cfo, tables::CPM.hdr_copies);
    if (!ok) return std::nullopt;
    return make_lock(g, cand.start, cand.cfo, cand.score, h, tables::CPM.hdr_copies);
}

// data2g.cpm.spread: Doppler spread from the winning tone's energy, a
// least-squares fit of log c(k) = a - b k^2 over the lags 1.. whose
// autocovariance holds up; with none, too fast or no fading by the excess
// variance, unless the symbols on the same or adjacent winning tones (`tones`)
// are correlated: slow selective fading, unmeasured (constants: cpm.py's SPREAD_*).
// Grid points are (k - 200) / 400 and tone steps dv[i] are integers, so all 2*pi*gk*dv angles lie on a 400-pt circle.
struct Trig400 {
    double c[400], s[400];
    Trig400() {
        for (int i = 0; i < 400; ++i) {
            const double th = (2.0 * PI) * (static_cast<double>(i) / 400.0);
            c[i] = std::cos(th);
            s[i] = std::sin(th);
        }
    }
};
static const Trig400 trig;

// cpm._tone_delta: consecutive pairs p ~ exp(i (nu - 2 pi d delta)), d the tone step -> (the grid index - 200, delta),
// delta on the 401-point grid over +-0.5 (the first best, as np.argmax)
static std::pair<int, double> tone_delta(const std::vector<int>& d, const std::vector<cdouble>& p, std::size_t m) {
    // the pairs summed per tone step d first (cpm.py: np.unique, np.add.at): the grid's phase depends on d alone
    std::vector<cdouble> qd(2 * m - 1);
    std::vector<char> seen(2 * m - 1, 0);
    for (std::size_t i = 0; i < p.size(); ++i) {
        const auto j = static_cast<std::size_t>(d[i] + static_cast<int>(m) - 1);
        qd[j] += p[i];
        seen[j] = 1;
    }
    std::vector<int> dv;
    std::vector<cdouble> q;
    for (std::size_t j = 0; j < qd.size(); ++j)
        if (seen[j]) dv.push_back(static_cast<int>(j) - static_cast<int>(m) + 1), q.push_back(qd[j]);
    int best_k = 200;
    double best2 = -1.0;
    std::vector<int> idxs(q.size());
    for (std::size_t i = 0; i < q.size(); ++i) {
        int idx = (-200 * dv[i]) % 400;
        if (idx < 0) idx += 400;
        idxs[i] = idx;
    }
    for (int k = 0; k < 401; ++k) {
        double sr = 0.0, si = 0.0;
        for (std::size_t i = 0; i < q.size(); ++i) {
            const int idx = idxs[i];
            const double cr = trig.c[idx], ci = trig.s[idx];
            const double qr = q[i].real(), qi = q[i].imag();
            sr += cr * qr - ci * qi;
            si += cr * qi + ci * qr;
            int nxt = idx + dv[i];
            if (nxt >= 400) nxt -= 400;
            else if (nxt < 0) nxt += 400;
            idxs[i] = nxt;
        }
        const double v2 = sr * sr + si * si;
        if (v2 > best2) best2 = v2, best_k = k;
    }
    return {best_k - 200, best_k == 400 ? 0.5 : best_k * (1.0 / 400) + -0.5};
}

// data2g.cpm.fast_spread: past what the energies resolve, each row's winning-tone bin of Z is the channel
// (h = 1: every symbol starts at the same carrier phase); a fit of log |c(k)| = -b k^2 through the origin
// over the lags whose complex correlation holds up (constants: cpm.py's SPREAD_FAST_*).
static double fast_spread(const Grid& g, const Mat<std::complex<double>>& Z) {
    constexpr int LAGS = 4;
    constexpr double SIG = 2.5, MIN_HZ = 6.0, MAX_HZ = 40.0;
    constexpr std::size_t MIN_SYMS = 16;
    const std::size_t n = Z.rows;
    if (n < MIN_SYMS || Z.cols < 2) return MAX_HZ;
    Mat<double> P(Z.rows, Z.cols);
    std::vector<std::complex<double>> h(n);
    std::vector<double> ph(n);
    std::vector<int> w(n);
    for (std::size_t r = 0; r < n; ++r) {
        std::size_t t = 0;
        for (std::size_t k = 0; k < Z.cols; ++k) {
            P[r][k] = std::norm(Z[r][k]);
            if (P[r][k] > P[r][t]) t = k;  // np.argmax: the first of equals
        }
        w[r] = static_cast<int>(t);
        h[r] = Z[r][t];
        ph[r] = P[r][t];
    }
    // each bin's phase also turns with its tone (coh_metric's timing ramp, delta): taken out
    std::vector<int> d(n - 1);
    std::vector<cdouble> p_pair(n - 1);
    for (std::size_t i = 0; i + 1 < n; ++i) {
        d[i] = w[i + 1] - w[i];
        p_pair[i] = h[i + 1] * std::conj(h[i]) * ph[i + 1] * ph[i];
    }
    const double delta = tone_delta(d, p_pair, Z.cols).second;
    for (std::size_t r = 0; r < n; ++r) h[r] *= std::polar(1.0, 2 * PI * delta * w[r]);
    const double n0 = median_rest(P) / std::numbers::ln2;
    const double p = np_mean(ph), s = p - n0;
    if (s <= 0) return MAX_HZ;
    double c[LAGS];
    for (int k = 1; k <= LAGS; ++k) {
        std::complex<double> acc = 0.0;
        for (std::size_t i = 0; i + k < n; ++i) acc += h[i + k] * std::conj(h[i]);
        c[k - 1] = std::abs(acc / static_cast<double>(n - k));
    }
    int m = 0;
    while (m < LAGS && c[m] > SIG / std::sqrt(static_cast<double>(n)) * p) ++m;
    if (m == 0) return MAX_HZ;
    double sxy = 0.0, sxx = 0.0;
    for (int i = 0; i < m; ++i) {
        const double x = static_cast<double>((i + 1) * (i + 1));
        sxy += x * std::log(std::min(c[i] / s, 1.0));
        sxx += x * x;
    }
    const double b = -sxy / sxx;
    return std::clamp(std::sqrt(2 * std::max(b, 0.0)) * baud(g) / PI, MIN_HZ, MAX_HZ);
}

static double spread(const Grid& g, const std::vector<double>& top, double n0, const std::vector<int>& tones,
                     const Mat<std::complex<double>>* Z) {
    constexpr int LAGS = 8;
    constexpr double NEAR_Z = 2.0, NEAR_S0 = 0.08, NEAR_S1 = 0.16;  // cpm.SPREAD_NEAR_S
    constexpr std::size_t MIN_SYMS = 16;
    constexpr double KEEP = 0.05, MAX_HZ = 12.0, UNMEASURED_HZ = 2.0, EXCESS_MIN = 0.2, SIG = 2.5, EXCESS_FIT = 0.05;
    const std::size_t n = top.size();
    if (n < MIN_SYMS) return UNMEASURED_HZ;
    const double m0 = np_mean(top);
    std::vector<double> t(n), c(LAGS);
    for (std::size_t i = 0; i < n; ++i) t[i] = top[i] - m0;
    for (int k = 1; k <= LAGS; ++k) {
        std::vector<double> p(n - k);
        for (std::size_t i = 0; i + k < n; ++i) p[i] = t[i + k] * t[i];
        c[k - 1] = np_mean(p);
    }
    std::vector<double> sq(n);
    for (std::size_t i = 0; i < n; ++i) sq[i] = t[i] * t[i];
    const double v = np_mean(sq);
    const double s = std::max(m0 - n0, 1e-12);
    const double excess = (v - (2 * n0 * s + n0 * n0)) / (s * s);
    int m = 0;
    while (excess >= EXCESS_FIT && c[0] > SIG / std::sqrt(static_cast<double>(n)) * v && m < LAGS &&
           c[m] > KEEP * c[0])
        ++m;
    if (m < 2) {
        if (excess < EXCESS_MIN) return 0.0;
        // cpm._slow_by_near_tones
        double num = 0.0;
        std::size_t pairs = 0;
        // cpm._near_lags: the pairs NEAR_S0..NEAR_S1 apart in time
        // (a wide grid's at its symbol rate, baud)
        const auto lag0 = std::max<std::size_t>(1, static_cast<std::size_t>(std::ceil(NEAR_S0 * baud(g) - 1e-9)));
        const auto lag1 = static_cast<std::size_t>(std::floor(NEAR_S1 * baud(g) + 1e-9));
        for (std::size_t lag = lag0; lag <= lag1 && lag < n; ++lag) {
            std::vector<double> p;
            for (std::size_t i = 0; i + lag < n; ++i)
                if (std::abs(tones[i + lag] - tones[i]) <= 1) p.push_back(t[i + lag] * t[i]);
            num += np_sum(p);
            pairs += p.size();
        }
        const double np_ = static_cast<double>(pairs);
        if (pairs > 0 && v > 0 && num / np_ / v * std::sqrt(np_) > NEAR_Z) return UNMEASURED_HZ;
        return Z ? fast_spread(g, *Z) : MAX_HZ;
    }
    std::vector<double> x(m), y(m);
    for (int i = 0; i < m; ++i) {
        x[i] = static_cast<double>((i + 1) * (i + 1));
        y[i] = std::log(c[i]);
    }
    const double mx = np_mean(x), my = np_mean(y);
    std::vector<double> sxy(m), sxx(m);
    for (int i = 0; i < m; ++i) {
        sxy[i] = (x[i] - mx) * (y[i] - my);
        sxx[i] = (x[i] - mx) * (x[i] - mx);
    }
    const double b = -np_sum(sxy) / np_sum(sxx);
    const double hz = std::sqrt(std::max(b, 0.0)) * baud(g) / PI;
    if (hz >= MAX_HZ) return Z ? fast_spread(g, *Z) : MAX_HZ;  // at the energies' limit: the bins, if given
    return hz;
}

Measure measure(const Grid& g, const Mat<double>& E, int n_sym, const Mat<std::complex<double>>* Z) {
    // a wide grid: per sub-window (spread's noise variance is then approximate)
    const double kd = kept(g);
    auto top = row_max(E);
    for (auto& t : top) t /= kd;
    const double n0 = std::max(median_rest(E) / g.noise_median, 1e-300);
    Measure out;
    out.snr.resize(top.size());
    for (std::size_t i = 0; i < top.size(); ++i) out.snr[i] = std::max(top[i] / n0 - 1, 1e-6);
    double es_n0 = std::max(np_mean(top) - n0, 1e-12) / n0;
    // a carrier: for snr_est only, every tone scaled down to the quietest quarter's floor and Es back up
    // by the share kept (cpm.measure); the per-symbol snr and the spread stay as read
    if (!tone_floors(E, n0, g.median_se).empty()) {
        std::vector<double> med(E.cols), col(E.rows);
        for (std::size_t k = 0; k < E.cols; ++k) {
            for (std::size_t r = 0; r < E.rows; ++r) col[r] = E[r][k];
            med[k] = np_median(col);
        }
        std::vector<double> s = med;  // np.quantile(med, 0.25), linear
        std::sort(s.begin(), s.end());
        const double pos = 0.25 * static_cast<double>(s.size() - 1);
        const std::size_t lo = static_cast<std::size_t>(pos);
        const double q = lo + 1 < s.size() ? s[lo] + (pos - static_cast<double>(lo)) * (s[lo + 1] - s[lo]) : s[lo];
        std::vector<double> sc(E.cols);
        for (std::size_t k = 0; k < E.cols; ++k) sc[k] = q / std::max(med[k], q);
        Mat<double> Ew(E.rows, E.cols);
        for (std::size_t r = 0; r < E.rows; ++r)
            for (std::size_t k = 0; k < E.cols; ++k) Ew[r][k] = E[r][k] * sc[k];
        const double n0w = std::max(median_rest(Ew) / g.noise_median, 1e-300);
        es_n0 = std::max((np_mean(row_max(Ew)) / kd - n0w) / np_mean(sc), 1e-12) / n0w;
    }
    std::vector<int> tones(E.rows);  // np.argmax: the first of equals
    for (std::size_t r = 0; r < E.rows; ++r) {
        std::size_t k = 0;
        for (std::size_t j = 1; j < E.cols; ++j)
            if (E[r][j] > E[r][k]) k = j;
        tones[r] = static_cast<int>(k);
    }
    out.spread_est = spread(g, top, n0, tones, kept(g) == 1 ? Z : nullptr);
    out.snr_est = 10 * std::log10(es_n0 * g.rate / config::SNR_REF_BW_HZ);
    out.frames = std::max(1.0, static_cast<double>(n_sym * g.T) / config::FRAME_SAMPLES);
    return out;
}

std::pair<std::int64_t, double> refine(const Grid& g, std::span<const double> x, std::int64_t s0, double cfo,
                                       const Spec& spec, int n_data, bool dup, std::optional<int> connect_hash) {
    const Layout L = layout(g, stream_symbols(g, n_data, dup));
    const auto h = header_symbols(g, header_value_for(spec, n_data, dup, connect_hash));
    const int n = std::min(L.n, tables::CPM.refine_symbols);
    std::vector<int> known(n, -1);
    for (std::size_t i = 0; i < L.sync_rows.size(); ++i)
        if (L.sync_rows[i] < n) known[L.sync_rows[i]] = L.sync_tones[i];
    for (const auto& rows : L.hdr_rows)
        for (std::size_t i = 0; i < rows.size(); ++i)
            if (rows[i] < n) known[rows[i]] = h[i];
    std::vector<int> kr, ur;
    for (int r = 0; r < n; ++r) (known[r] >= 0 ? kr : ur).push_back(r);
    // the metric's weight fixed at the lock's placement: tone_metric(E0).sum() / E0.sum(), as Python reads it
    const Mat<double> E0 = energies(g, x, s0, n, cfo);
    const double tot = np_sum(E0.data.data(), E0.data.size());
    double w = 0.0;
    ToneGain tg;  // per-tone floors: the tones' own gains and offsets in place of w
    if (tot > 0) {
        tg = tone_gain(E0, g);
        if (tg.flat()) {
            std::vector<double> G0(E0.data.size());
            for (std::size_t i = 0; i < G0.size(); ++i) G0[i] = E0.data[i] * tg.scale;
            w = np_sum(G0) / tot;
        }
    }
    const auto sc = [&](double e, int k) { return tg.flat() ? e * w : e * tg.gain[k] - tg.off[k]; };
    const std::int64_t T = g.T, N = static_cast<std::int64_t>(n) * T;
    // the likelihood of mixed samples z (n symbols); the log-sum over tones max-shifted (numpy's
    // logaddexp.reduce rounds otherwise, within 1e-15: no tie it could break was seen)
    const auto ll = [&](const cdouble* z) {
        const Mat<double> E = tone_energy(g, z, n, g.m);
        std::vector<double> vk(kr.size()), vu(ur.size());
        for (std::size_t i = 0; i < kr.size(); ++i) vk[i] = sc(E[kr[i]][known[kr[i]]], known[kr[i]]);
        for (std::size_t i = 0; i < ur.size(); ++i) {
            const double* e = E[ur[i]];
            double mx;
            if (tg.flat()) {
                mx = *std::max_element(e, e + g.m) * w;
            } else {
                mx = sc(e[0], 0);
                for (int k = 1; k < g.m; ++k) mx = std::max(mx, sc(e[k], k));
            }
            double acc = 0.0;
            for (int k = 0; k < g.m; ++k) acc += std::exp(sc(e[k], k) - mx);
            vu[i] = mx + std::log(acc);
        }
        return np_sum(vk) + np_sum(vu);
    };
    std::int64_t bs = s0;
    double bc = cfo, bv = 0.0;
    const std::pair<std::int64_t, double> steps[] = {{std::max(1, g.T / 16), g.rate / 16},
                                                     {std::max(1, g.T / 64), g.rate / 64}};
    bool centre_known = false;
    for (const auto& [st, sf] : steps) {
        const std::int64_t s = bs, a0 = s - 2 * st, M = 4 * st + N;
        const double f = bc;
        // energies() mixes by absolute sample, so one mix per CFO serves every start. The stage mixes once
        // at its centre CFO; each other CFO is that times a rotation, e^(-2 pi i sf t / FS) to the power j,
        // whose phase repeats every FS / sf samples: one sincos per table entry, not per sample per CFO.
        std::vector<cdouble> z[5];
        z[2].assign(M, 0.0);
        mix_reanchored(x, a0, static_cast<std::size_t>(M), g.f0 + f, z[2].data());
        const double P = FS / sf;
        const std::int64_t Lt = (P == std::floor(P) && P <= static_cast<double>(M)) ? static_cast<std::int64_t>(P) : M;
        std::vector<cdouble> tab(Lt);
        for (std::int64_t q = 0; q < Lt; ++q) {
            const double arg = (-2 * PI) * (sf * static_cast<double>(q) / FS);
            tab[q] = {std::cos(arg), std::sin(arg)};
        }
        const double cyc = (-2 * PI) * std::fmod(sf * static_cast<double>(a0) / FS, 1.0);
        const cdouble c0{std::cos(cyc), std::sin(cyc)};
        for (int j : {-2, -1, 1, 2}) z[j + 2].resize(M);
        std::int64_t ti = 0;
        for (std::int64_t q = 0; q < M; ++q) {
            const cdouble r1 = c0 * tab[ti], r2 = r1 * r1, b = z[2][q];
            if (++ti == Lt) ti = 0;
            z[0][q] = b * std::conj(r2);
            z[1][q] = b * std::conj(r1);
            z[3][q] = b * r1;
            z[4][q] = b * r2;
        }
        // the 25 placements are independent: one pool task each (bit-identical for any pool size); the
        // second stage's centre is the first stage's best, already scored
        double v[5][5];
        pool::parallel_for(25, [&](std::size_t k) {
            const int i = static_cast<int>(k / 5), j = static_cast<int>(k % 5);
            if (centre_known && i == 2 && j == 2) return;
            v[i][j] = ll(z[j].data() + i * st);
        });
        if (centre_known) v[2][2] = bv;
        double top = -INFINITY;
        for (int i = -2; i <= 2; ++i)
            for (int j = -2; j <= 2; ++j)
                if (v[i + 2][j + 2] > top)  // Python's max: the first best
                    top = v[i + 2][j + 2], bs = s + i * st, bc = f + j * sf;
        bv = top;
        centre_known = true;
    }
    return {bs, bc};
}

Received receive(std::span<const double> x, const Lock& lock) {
    const Grid& g = grid_of(*lock.spec);
    return receive_refined(x, lock, refine(g, x, lock.start, lock.cfo, *lock.spec, lock.n_data, lock.dup, lock.connect_hash));
}

Received receive_refined(std::span<const double> x, const Lock& lock, std::pair<std::int64_t, double> at) {
    const Grid& g = grid_of(*lock.spec);
    const auto [s0, cfo] = at;
    if (!coherent(g)) {
        Soft s = soft(g, x, s0, cfo, lock.n_data, lock.dup);
        const int n = static_cast<int>(s.slots.size());
        return Received{lock.spec, n, 1 + lock.dup, lock.dup, std::move(s.slots), std::move(s.E), lock.cfo, lock.start,
                        lock.header_end, {}, {}, lock.connect_hash};
    }
    const Layout L = layout(g, stream_symbols(g, lock.n_data, lock.dup));
    Mat<cdouble> Z = bins(g, x, s0, L.n, cfo);
    Mat<double> E_all(static_cast<std::size_t>(L.n), static_cast<std::size_t>(g.m));
    bins_to_energies(g, Z, 0, static_cast<std::size_t>(L.n), E_all);
    Soft s = soft_from_energies(g, E_all, L, lock.n_data, lock.dup);
    const int n = static_cast<int>(s.slots.size());
    Received r{lock.spec, n, 1 + lock.dup, lock.dup, std::move(s.slots), std::move(s.E), lock.cfo, lock.start,
               lock.header_end, std::move(Z), {}, lock.connect_hash};
    if (coh_ctl())  // the control slots on the coherent metric (sync and header rows known, the rest square-law decided)
        for (int k = 0; k < r.n_ctl_slots; ++k)
            if (!ctl_square(g, r.E, k)) r.soft[k] = dd_soft(r, dd_metric(r, {}, k), k);
    return r;
}

bool ctl_square(const Grid& g, const Mat<double>& E, int slot) {
    if (kept(g) != 1) return false;
    const std::size_t n = ctl(g).n_sym, a = std::min(E.rows, slot * n), b = std::min(E.rows, (slot + 1) * n);
    Mat<double> Es(b - a, E.cols);
    std::copy(E[a], E[a] + (b - a) * E.cols, Es.data.begin());
    return spill_level(Es).a >= CTL_SQ && spill_significant(Es);
}

Stream::Stream(std::vector<double> x, const Lock& lock, PassFn pass)
    : x_(std::move(x)), lock_(lock), pass_(std::move(pass)) {
    const Grid& g = grid_of(*lock.spec);
    const Layout L = layout(g, stream_symbols(g, lock.n_data, lock.dup));
    const std::int64_t N = static_cast<std::int64_t>(std::min(L.n, tables::CPM.refine_symbols)) * g.T;
    // refine reads up to two steps of each stage past its window (its two grids)
    refine_need_ = lock.start + N + 2 * std::max(1, g.T / 16) + 2 * std::max(1, g.T / 64) + 1;
    advance();
}

void Stream::feed(std::span<const double> more) {
    x_.insert(x_.end(), more.begin(), more.end());
    advance();
}

void Stream::init_state() {
    const Grid& g = grid_of(*lock_.spec);
    layout_ = layout(g, stream_symbols(g, lock_.n_data, lock_.dup));
    rows_ = slot_rows(g, lock_.n_data, lock_.dup);
    const int n_ctl = 1 + lock_.dup;
    const int n_cw = n_ctl + lock_.n_data;
    slot_e_off_.resize(static_cast<std::size_t>(n_cw));
    std::size_t off = 0;
    for (int k = 0; k < n_cw; ++k) {
        slot_e_off_[static_cast<std::size_t>(k)] = off;
        off += rows_[static_cast<std::size_t>(k)].size();
    }
    const std::size_t gm = static_cast<std::size_t>(g.m);
    E_all_ = Mat<double>(static_cast<std::size_t>(layout_.n), gm, 0.0);
    r_ = Received{lock_.spec,
                  n_cw,
                  n_ctl,
                  lock_.dup,
                  std::vector<std::vector<double>>(static_cast<std::size_t>(n_cw)),
                  Mat<double>(layout_.data_rows.size(), gm, 0.0),
                  lock_.cfo,
                  lock_.start,
                  lock_.header_end,
                  coherent(g) ? Mat<cdouble>(static_cast<std::size_t>(layout_.n) * static_cast<std::size_t>(g.L), gm, 0.0)
                              : Mat<cdouble>{},
                  {},
                  lock_.connect_hash};
    slot_done_.assign(static_cast<std::size_t>(n_cw), false);
    ctl_coh_done_.assign(static_cast<std::size_t>(n_ctl), false);
    r_done_ = 0;
}

void Stream::compute_rows(int target) {
    if (target <= r_done_) return;
    const Grid& g = grid_of(*lock_.spec);
    const int count = target - r_done_;
    const std::int64_t chunk_start = at_->first + static_cast<std::int64_t>(r_done_) * g.T;
    if (coherent(g)) {
        const Mat<cdouble> Zc = bins(g, x_, chunk_start, count, at_->second);
        std::copy(Zc.data.begin(), Zc.data.end(), r_.Z[static_cast<std::size_t>(r_done_) * static_cast<std::size_t>(g.L)]);
        bins_to_energies(g, r_.Z, static_cast<std::size_t>(r_done_), static_cast<std::size_t>(count), E_all_);
    } else {
        const Mat<double> Ec = energies(g, x_, chunk_start, count, at_->second);
        std::copy(Ec.data.begin(), Ec.data.end(), E_all_[static_cast<std::size_t>(r_done_)]);
    }
    r_done_ = target;
}

void Stream::finalize_slots(bool all) {
    const Grid& g = grid_of(*lock_.spec);
    const int n_ctl = 1 + lock_.dup;
    const int n_cw = n_ctl + lock_.n_data;
    const std::size_t gm = static_cast<std::size_t>(g.m);
    for (int k = 0; k < n_cw; ++k) {
        const auto ku = static_cast<std::size_t>(k);
        if (slot_done_[ku]) continue;
        const auto& sr = rows_[ku];
        if (!all && !sr.empty() && sr.back() >= r_done_) continue;
        Mat<double> part(sr.size(), gm);
        const std::size_t e_off = slot_e_off_[ku];
        for (std::size_t i = 0; i < sr.size(); ++i) {
            const double* src = E_all_[static_cast<std::size_t>(sr[i])];
            std::copy_n(src, gm, part[i]);
            std::copy_n(src, gm, r_.E[e_off + i]);
        }
        r_.soft[ku] = k < n_ctl ? llrs(g, part) : symbol_ll(g, part);
        slot_done_[ku] = true;
    }
    if (coherent(g) && coh_ctl()) {
        const int ws = (coh_w(g) + g.L - 1) / g.L;
        for (int k = 0; k < n_ctl; ++k) {
            const auto ku = static_cast<std::size_t>(k);
            if (!slot_done_[ku] || ctl_coh_done_[ku]) continue;
            const auto& sr = rows_[ku];
            const int b = sr.empty() ? 0 : std::min(layout_.n, sr.back() + 1 + ws);
            if (!all && r_done_ < b) continue;
            if (!ctl_square(g, r_.E, k)) r_.soft[ku] = dd_soft(r_, dd_metric(r_, {}, k), k);
            ctl_coh_done_[ku] = true;
        }
    }
}

void Stream::advance() {
    const Grid& g = grid_of(*lock_.spec);
    const auto len = static_cast<std::int64_t>(x_.size());
    if (!at_ && len >= refine_need_) {
        at_ = refine(g, x_, lock_.start, lock_.cfo, *lock_.spec, lock_.n_data, lock_.dup, lock_.connect_hash);
        init_state();
    }
    if (!at_) return;
    const std::int64_t avail = len >= at_->first ? (len - at_->first) / g.T : 0;
    const int target = static_cast<int>(std::min<std::int64_t>(layout_.n, avail));
    if (target > r_done_) {
        compute_rows(target);
        finalize_slots(false);
    }
    if (!pass_) return;
    const int n_ctl = 1 + lock_.dup;
    const int ws = (coh_w(g) + g.L - 1) / g.L;
    for (int k = n_ctl; k < n_ctl + lock_.n_data; ++k) {
        if (passes_.count(k)) continue;
        const int b = std::min(layout_.n, rows_[static_cast<std::size_t>(k)].back() + 1 + ws);  // dd_metric's window
        if (r_done_ < b) break;  // its rows and its metric's window are not all in yet
        Pass p = pass_(r_, k, earlier_);
        if (!p.post.empty()) earlier_[k] = p.post;
        passes_[k] = std::move(p);
    }
}

Received Stream::finish() {
    const Grid& g = grid_of(*lock_.spec);
    if (!at_) {
        at_ = refine(g, x_, lock_.start, lock_.cfo, *lock_.spec, lock_.n_data, lock_.dup, lock_.connect_hash);
        init_state();
    }
    compute_rows(layout_.n);
    finalize_slots(true);
    r_.passes = std::move(passes_);
    return std::move(r_);
}

// --- coherent detection ---

namespace {

bool env_on(const char* name) {
    const char* v = std::getenv(name);
    return !v || std::strcmp(v, "1") == 0;
}

double sq_abs(cdouble z) {  // cpm.py's _sq: re^2 + im^2
    return z.real() * z.real() + z.imag() * z.imag();
}

Mat<double> power_of(const Mat<cdouble>& Z) {
    Mat<double> E(Z.rows, Z.cols);
    for (std::size_t i = 0; i < Z.data.size(); ++i) E.data[i] = sq_abs(Z.data[i]);
    return E;
}

// symbol rows -> their sub-window rows (a wide grid's bins: L a symbol)
std::vector<int> sub_rows(std::span<const int> rows, int L) {
    std::vector<int> out;
    out.reserve(rows.size() * L);
    for (int r : rows)
        for (int l = 0; l < L; ++l) out.push_back(r * L + l);
    return out;
}

Mat<cdouble> take_crows(const Mat<cdouble>& Z, std::span<const int> rows) {
    Mat<cdouble> out(rows.size(), Z.cols);
    for (std::size_t i = 0; i < rows.size(); ++i) std::copy(Z[rows[i]], Z[rows[i]] + Z.cols, out[i]);
    return out;
}

Mat<double> coh_metric_impl(const Mat<cdouble>& Z0, const Mat<double>& P1, int W, double n0, int Ls,
                            const std::vector<double>* precomp_nb);

std::vector<double> coh_run_llr_impl(const Grid& g, const Mat<cdouble>& Z, std::span<const int> t, double n0,
                                     const std::vector<double>* precomp_nb) {
    Mat<double> P(t.size(), Z.cols, 0.0);
    for (std::size_t i = 0; i < t.size(); ++i) P[i][t[i]] = 1.0;
    const Mat<double> L = coh_metric_impl(Z, P, coh_w(g, true), n0, g.L, precomp_nb);
    const double lm = std::log(static_cast<double>(g.m));
    const double keep = std::log1p(-tables::CPM.llr_eps), floor_ = std::log(tables::CPM.llr_eps);
    std::vector<double> out(t.size());
    for (std::size_t r = 0; r < L.rows; ++r) {
        double tot = L[r][0];  // np.logaddexp.reduce: left to right
        for (std::size_t k = 1; k < L.cols; ++k) tot = logaddexp(tot, L[r][k]);
        out[r] = logaddexp(keep + (L[r][t[r]] - tot + lm), floor_);
    }
    return out;
}

}  // namespace

// cpm._coh_run_llr: per-row tone_llr of known tones t over a run of consecutive rows, on coh_metric.
std::vector<double> coh_run_llr(const Grid& g, const Mat<cdouble>& Z, std::span<const int> t, double n0) {
    return coh_run_llr_impl(g, Z, t, n0, nullptr);
}

std::optional<std::array<double, 4>> coh_lock(const Grid& g) {
    static const bool on = env_on("DATA2G_CPM_COH_LOCK");
    if (!on) return std::nullopt;
    const double m1 = tables::CPM.hdr_margin1, m2 = tables::CPM.hdr_margin2;
    if (g.name == "c16r25") return std::array{34.0, 38.0, m1, m2};
    // c8r50's one-copy margin: early locks read another word where two of its bursts overlap (cpm.COH_LOCK)
    if (g.name == "c8r50") return std::array{36.0, 40.0, 14.0, m2};
    if (g.name == "c32r62") return std::array{36.0, 42.0, m1, m2};
    // c8w50 (with the dropped c16w125): 3000 noise hops' maxima (22.7, 28.6) and (22.8, 28.9) (wide_fsk_study.py cohcal)
    if (g.name == "c8w50") return std::array{30.0, 34.0, m1, m2};
    return std::nullopt;
}

int coh_w(const Grid& g, bool hdr) {
    if (g.L == 1) return hdr ? COH_HDR_W : COH_W;
    // cpm.WIDE_COH_W (data, header), in sub-window rows: about c8r50's windows in time
    if (g.name == "c8w50") return hdr ? 4 : 8;
    throw std::out_of_range("no coherent window for " + std::string(g.name));
}

bool coh_ctl() {
    static const bool on = env_on("DATA2G_CPM_COH_CTL");
    return on;
}

bool coh2d() {
    static const bool on = env_on("DATA2G_CPM_COH2D");
    return on;
}

Mat<cdouble> bins(const Grid& g, std::span<const double> x, std::int64_t start, int n_sym, double cfo) {
    const std::size_t T = g.T, N = static_cast<std::size_t>(n_sym) * T;
    std::vector<cdouble> z(N);
    mix_symbols(x, start, n_sym, T, g.f0 + cfo, z.data());
    const std::size_t rows = static_cast<std::size_t>(n_sym) * g.L, ns = nsub(g);  // a wide grid: its sub-windows
    const auto F = fft_rows(z, rows, ns);
    Mat<cdouble> out(rows, g.m);
    for (std::size_t r = 0; r < rows; ++r) std::copy_n(&F[r * ns], g.m, out[r]);
    return out;
}

namespace {

// Cyclic Jacobi eigensolver for real symmetric m x m C -> top d_dim eigenvectors scaled by sqrt(m) (cpm._slepian_basis).
Mat<double> slepian_basis(std::size_t m, std::size_t d_dim, double bw) {
    struct Key {
        std::size_t m, d;
        double bw;
    };
    static std::mutex mu;
    static std::vector<std::pair<Key, Mat<double>>> memo;
    {
        std::lock_guard<std::mutex> lk(mu);
        for (const auto& [k, v] : memo)
            if (k.m == m && k.d == d_dim && k.bw == bw) return v;
    }
    Mat<double> A(m, m, 0.0), V(m, m, 0.0);
    for (std::size_t i = 0; i < m; ++i) {
        V[i][i] = 1.0;
        for (std::size_t j = 0; j < m; ++j) {
            if (i == j) {
                A[i][j] = 1.0;
            } else {
                const double x = 2.0 * bw * (static_cast<double>(i) - static_cast<double>(j));
                A[i][j] = std::sin(PI * x) / (PI * x);
            }
        }
    }
    for (int sweep = 0; sweep < 40; ++sweep) {
        double off = 0.0;
        for (std::size_t p = 0; p < m; ++p)
            for (std::size_t q = p + 1; q < m; ++q) off += A[p][q] * A[p][q];
        if (off < 1e-30) break;
        for (std::size_t p = 0; p < m; ++p) {
            for (std::size_t q = p + 1; q < m; ++q) {
                const double apq = A[p][q];
                if (std::abs(apq) < 1e-18) continue;
                const double tau = (A[q][q] - A[p][p]) / (2.0 * apq);
                const double t = (tau >= 0.0 ? 1.0 : -1.0) / (std::abs(tau) + std::sqrt(1.0 + tau * tau));
                const double cs = 1.0 / std::sqrt(1.0 + t * t), sn = t * cs;
                A[p][p] -= t * apq;
                A[q][q] += t * apq;
                A[p][q] = A[q][p] = 0.0;
                for (std::size_t r = 0; r < m; ++r) {
                    if (r != p && r != q) {
                        const double arp = A[r][p], arq = A[r][q];
                        A[r][p] = A[p][r] = cs * arp - sn * arq;
                        A[r][q] = A[q][r] = sn * arp + cs * arq;
                    }
                    const double vrp = V[r][p], vrq = V[r][q];
                    V[r][p] = cs * vrp - sn * vrq;
                    V[r][q] = sn * vrp + cs * vrq;
                }
            }
        }
    }
    std::vector<std::size_t> idx(m);
    for (std::size_t i = 0; i < m; ++i) idx[i] = i;
    std::sort(idx.begin(), idx.end(), [&](std::size_t i, std::size_t j) { return A[i][i] > A[j][j]; });
    Mat<double> Phi(m, d_dim);
    const double scale = std::sqrt(static_cast<double>(m));
    for (std::size_t r = 0; r < m; ++r)
        for (std::size_t d = 0; d < d_dim; ++d) Phi[r][d] = V[r][idx[d]] * scale;
    {
        std::lock_guard<std::mutex> lk(mu);
        memo.emplace_back(Key{m, d_dim, bw}, Phi);
    }
    return Phi;
}

// Leave-one-row-out 2D Slepian channel estimate (cpm._loo_slepian).
// cpm._loo_slepian: leave-one-symbol-out (L rows: a wide grid's sub-windows) ridge on the Slepian basis Phi.
Mat<cdouble> loo_slepian(const Mat<cdouble>& Z, const Mat<double>& Pw, int W, double tau, const Mat<double>& Phi,
                         double lam, std::size_t Ls) {
    const std::size_t n = Z.rows, m = Z.cols, D = Phi.cols, tri = D * (D + 1) / 2;
    std::vector<double> kern(W + 1, 0.0);
    for (int l = 1; l <= W; ++l) kern[l] = std::exp(-static_cast<double>(l) / tau);
    Mat<double> br_re(n, D, 0.0), br_im(n, D, 0.0);
    Mat<double> G_tri(n, tri, 0.0);
    for (std::size_t r = 0; r < n; ++r) {
        double* bre = br_re[r];
        double* bim = br_im[r];
        double* gr = G_tri[r];
        for (std::size_t k = 0; k < m; ++k) {
            const double pw = Pw[r][k];
            const double zr = pw * Z[r][k].real(), zi = pw * Z[r][k].imag();
            const double* ph = Phi[k];
            std::size_t idx = 0;
            for (std::size_t a = 0; a < D; ++a) {
                const double pha = ph[a];
                bre[a] += zr * pha;
                bim[a] += zi * pha;
                const double pwa = pw * pha;
                for (std::size_t b = 0; b <= a; ++b) gr[idx++] += pwa * ph[b];
            }
        }
    }
    Mat<cdouble> H(n, m, 0.0);
    std::vector<double> L(D * D), Ltri(tri), rhs_re(D), rhs_im(D), c_re(D), c_im(D);
    for (std::size_t i = 0; i < n; ++i) {
        std::fill(Ltri.begin(), Ltri.end(), 0.0);
        std::fill(rhs_re.begin(), rhs_re.end(), 0.0);
        std::fill(rhs_im.begin(), rhs_im.end(), 0.0);
        const std::size_t lo = i >= static_cast<std::size_t>(W) ? i - W : 0;
        const std::size_t hi = std::min(n, i + static_cast<std::size_t>(W) + 1);
        for (std::size_t j = lo; j < hi; ++j) {
            if (j / Ls == i / Ls) continue;
            const double w = kern[j > i ? j - i : i - j];
            const double* bre = br_re[j];
            const double* bim = br_im[j];
            for (std::size_t a = 0; a < D; ++a) {
                rhs_re[a] += w * bre[a];
                rhs_im[a] += w * bim[a];
            }
            const double* gr = G_tri[j];
            for (std::size_t u = 0; u < tri; ++u) Ltri[u] += w * gr[u];
        }
        std::size_t idx = 0;
        for (std::size_t a = 0; a < D; ++a) {
            for (std::size_t b = 0; b <= a; ++b) L[a * D + b] = Ltri[idx++];
            L[a * D + a] += lam;
        }
        // Cholesky LL^T on D x D real SPD matrix L
        for (std::size_t a = 0; a < D; ++a) {
            for (std::size_t b = 0; b <= a; ++b) {
                double s = L[a * D + b];
                for (std::size_t c = 0; c < b; ++c) s -= L[a * D + c] * L[b * D + c];
                L[a * D + b] = (a == b) ? std::sqrt(std::max(s, 1e-30)) : s / L[b * D + b];
            }
        }
        for (std::size_t a = 0; a < D; ++a) {
            double sr = rhs_re[a], si = rhs_im[a];
            for (std::size_t b = 0; b < a; ++b) sr -= L[a * D + b] * c_re[b], si -= L[a * D + b] * c_im[b];
            c_re[a] = sr / L[a * D + a];
            c_im[a] = si / L[a * D + a];
        }
        for (std::size_t a = D; a-- > 0;) {
            double sr = c_re[a], si = c_im[a];
            for (std::size_t b = a + 1; b < D; ++b) sr -= L[b * D + a] * c_re[b], si -= L[b * D + a] * c_im[b];
            c_re[a] = sr / L[a * D + a];
            c_im[a] = si / L[a * D + a];
        }
        for (std::size_t k = 0; k < m; ++k) {
            double hr = 0.0, hi_ = 0.0;
            const double* ph = Phi[k];
            for (std::size_t a = 0; a < D; ++a) hr += c_re[a] * ph[a], hi_ += c_im[a] * ph[a];
            H[i][k] = {hr, hi_};
        }
    }
    return H;
}

Mat<double> coh_metric_impl(const Mat<cdouble>& Z0, const Mat<double>& P1, int W, double n0, int Ls,
                            const std::vector<double>* precomp_nb) {
    const std::size_t n = Z0.rows, m = Z0.cols, L = static_cast<std::size_t>(Ls);
    Mat<double> out(n, m);
    if (!n) return L == 1 ? out : Mat<double>(0, m);
    Mat<double> Prep;  // a wide grid: each symbol's row for each of its L sub-windows (np.repeat)
    if (L > 1) {
        Prep = Mat<double>(n, m);
        for (std::size_t r = 0; r < n; ++r) std::copy(P1[r / L], P1[r / L] + m, Prep[r]);
    }
    const Mat<double>& P = L > 1 ? Prep : P1;
    std::vector<int> t(n);
    std::vector<double> c(n);
    std::vector<cdouble> a(n);
    for (std::size_t r = 0; r < n; ++r) {
        t[r] = static_cast<int>(std::max_element(P[r], P[r] + m) - P[r]);
        c[r] = P[r][t[r]];
        a[r] = Z0[r][t[r]];
    }
    // consecutive pairs ~ exp(i (nu - 2 pi d delta)): the timing ramp's delta on a grid, then nu
    std::vector<cdouble> p(n - 1);
    std::vector<int> d(n - 1);
    for (std::size_t i = 0; i + 1 < n; ++i) {
        p[i] = a[i + 1] * std::conj(a[i]) * c[i + 1] * c[i];
        d[i] = t[i + 1] - t[i];
    }
    const auto [best_kk, delta] = tone_delta(d, p, m);
    // p_rot = p exp(2 pi i delta d) (cpm.coh_metric), from the trig table: delta d is on the 400-pt circle
    std::vector<cdouble> p_rot(p.size());
    double sr = 0.0, si = 0.0;
    for (std::size_t i = 0; i < p.size(); ++i) {
        int idx = (best_kk * d[i]) % 400;
        if (idx < 0) idx += 400;
        const double cr = trig.c[idx], ci = trig.s[idx];
        const double pr = p[i].real(), pi = p[i].imag();
        p_rot[i] = cdouble(pr * cr - pi * ci, pr * ci + pi * cr);
        sr += p_rot[i].real();
        si += p_rot[i].imag();
    }
    const double nu = std::atan2(si, sr);
    std::vector<cdouble> tk_rot(m);
    for (std::size_t k = 0; k < m; ++k) {
        const double tk = (2 * PI) * delta * static_cast<double>(k);
        tk_rot[k] = cdouble(std::cos(tk), std::sin(tk));
    }
    const auto rot_z = [&](double nu_val) {
        Mat<cdouble> Zout(n, m);
        for (std::size_t r = 0; r < n; ++r) {
            const double tr = -nu_val * static_cast<double>(r);
            const cdouble rot(std::cos(tr), std::sin(tr));
            for (std::size_t k = 0; k < m; ++k) Zout[r][k] = Z0[r][k] * tk_rot[k] * rot;
        }
        return Zout;
    };
    Mat<cdouble> Z = rot_z(nu);
    Mat<double> E(n, m);
    for (std::size_t r = 0; r < n; ++r)
        for (std::size_t k = 0; k < m; ++k) E[r][k] = sq_abs(Z[r][k]);
    std::vector<double> local_nb;
    if (!precomp_nb) local_nb = tone_floors(E, n0);
    const std::vector<double>& nb = precomp_nb ? *precomp_nb : local_nb;

    // h_i: the mean over rows j != i within +-W (cpm.coh_metric's convolve "same"); a wide grid's leaves
    // out row i's whole symbol (its tone is the unknown)
    const auto boxcar = [&](const Mat<cdouble>& Zmat) {
        std::vector<cdouble> ar(n), hr(n);
        for (std::size_t r = 0; r < n; ++r) {
            cdouble v = 0.0;
            for (std::size_t k = 0; k < m; ++k) v += P[r][k] * Zmat[r][k];
            ar[r] = v;
        }
        for (std::size_t i = 0; i < n; ++i) {
            cdouble v = 0.0;
            int cnt = 0;
            const std::size_t lo = i >= static_cast<std::size_t>(W) ? i - W : 0, hi = std::min(n, i + W + 1);
            if (L == 1) {
                for (std::size_t j = lo; j < hi; ++j)
                    if (j != i) v += ar[j], ++cnt;
                hr[i] = v / static_cast<double>(std::max(cnt, 1));
                continue;
            }
            for (std::size_t j = lo; j < hi; ++j) v += ar[j], ++cnt;
            const std::size_t s0 = i / L * L;
            cdouble own = ar[s0];
            for (std::size_t j = s0 + 1; j < s0 + L; ++j) own += ar[j];
            hr[i] = (v - own) / std::max(static_cast<double>(cnt) - static_cast<double>(L), 1.0);
        }
        return hr;
    };
    const std::vector<cdouble> h = boxcar(Z);
    Mat<cdouble> H(n, m);
    for (std::size_t r = 0; r < n; ++r)
        for (std::size_t k = 0; k < m; ++k) H[r][k] = h[r];

    // the 2D Slepian candidates on slots (header reads keep the boxcar); a wide grid's leave out row i's symbol
    if (coh2d() && W > COH_HDR_W && n >= static_cast<std::size_t>(COH2D_MIN_ROWS) * L) {
        Mat<double> Pw = P;
        if (!nb.empty()) {
            for (std::size_t r = 0; r < n; ++r)
                for (std::size_t k = 0; k < m; ++k) Pw[r][k] *= (n0 / nb[k]);
        }
        int near_cnt = 0;
        cdouble s_near = 0.0;
        for (std::size_t i = 0; i < p_rot.size(); ++i)
            if (std::abs(d[i]) <= COH2D_NEAR_TONE_STEP) s_near += p_rot[i], ++near_cnt;
        const bool has_sel = near_cnt >= COH2D_MIN_NEAR_PAIRS;
        const Mat<cdouble> Z_sel = has_sel ? rot_z(std::arg(s_near)) : Z;

        const int wf = std::min(W, COH2D_FAST_W);
        std::vector<cdouble> pwz_sum(n, 0.0);
        std::vector<double> pw_sum(n, 0.0);
        for (std::size_t r = 0; r < n; ++r)
            for (std::size_t k = 0; k < m; ++k) pwz_sum[r] += Pw[r][k] * Z[r][k], pw_sum[r] += Pw[r][k];
        std::vector<double> kern_fast(static_cast<std::size_t>(wf) + 1, 0.0);
        for (int l = 1; l <= wf; ++l) kern_fast[static_cast<std::size_t>(l)] = std::exp(-static_cast<double>(l) / COH2D_FAST_TAU);
        Mat<cdouble> H1(n, m);
        for (std::size_t i = 0; i < n; ++i) {
            cdouble num_v = 0.0;
            double den_v = 0.0;
            const std::size_t lo = i >= static_cast<std::size_t>(wf) ? i - wf : 0;
            const std::size_t hi = std::min(n, i + static_cast<std::size_t>(wf) + 1);
            for (std::size_t j = lo; j < hi; ++j) {
                if (j / L == i / L) continue;
                const double kw = kern_fast[j > i ? j - i : i - j];
                num_v += kw * pwz_sum[j];
                den_v += kw * pw_sum[j];
            }
            const cdouble hv = num_v / std::max(den_v, 1e-9);
            for (std::size_t k = 0; k < m; ++k) H1[i][k] = hv;
        }
        Mat<cdouble> H2(n, m), H3(n, m);
        const int n1 = static_cast<int>(n) - 1;
        if (m <= 16) {
            const double bw = COH2D_DELAY_S * (m <= 8 ? 50.0 : 25.0);
            H2 = loo_slepian(Z_sel, Pw, std::min(n1, COH2D_NARROW_SLOW_W), COH2D_NARROW_SLOW_TAU,
                             slepian_basis(m, std::min<std::size_t>(m, COH2D_NARROW_SLOW_D), bw), COH2D_NARROW_SLOW_LAM, L);
            H3 = loo_slepian(Z_sel, Pw, std::min(n1, COH2D_NARROW_FAST_W), COH2D_NARROW_FAST_TAU,
                             slepian_basis(m, std::min<std::size_t>(m, COH2D_NARROW_FAST_D), bw), COH2D_NARROW_FAST_LAM, L);
        } else {
            H2 = loo_slepian(Z_sel, Pw, std::min(n1, COH2D_WIDE_SLOW_W), COH2D_WIDE_SLOW_TAU,
                             slepian_basis(m, COH2D_WIDE_SLOW_D, COH2D_WIDE_SLOW_BW), COH2D_WIDE_SLOW_LAM, L);
            H3 = loo_slepian(Z_sel, Pw, std::min(n1, COH2D_WIDE_FAST_W), COH2D_WIDE_FAST_TAU,
                             slepian_basis(m, COH2D_WIDE_FAST_D, COH2D_WIDE_FAST_BW), COH2D_WIDE_FAST_LAM, L);
        }
        const auto loo_loss = [&](const Mat<cdouble>& Zc, const Mat<cdouble>& Hc) {
            std::vector<double> rsum(n), rbuf(m);
            for (std::size_t r = 0; r < n; ++r) {
                for (std::size_t k = 0; k < m; ++k) rbuf[k] = Pw[r][k] * sq_abs(Zc[r][k] - Hc[r][k]);
                rsum[r] = np_sum(rbuf);
            }
            return np_mean(rsum);
        };
        const double losses[4] = {loo_loss(Z, H), loo_loss(Z, H1), loo_loss(Z_sel, H2), loo_loss(Z_sel, H3)};
        int best_idx = 0;
        double best_loss = losses[0];
        for (int i = 1; i < 4; ++i)
            if (losses[i] < best_loss * (1.0 - COH2D_TIE_REL)) best_idx = i, best_loss = losses[i];
        if (best_idx > 0) {
            const bool use_sel = best_idx >= 2 && has_sel;
            if (use_sel) Z = Z_sel;
            const Mat<cdouble>& Hb = best_idx == 1 ? H1 : (best_idx == 2 ? H2 : H3);
            const std::vector<cdouble> hb0 = use_sel ? boxcar(Z) : h;
            double num = 0.0, den = 0.0;
            for (std::size_t r = 0; r < n; ++r) {
                for (std::size_t k = 0; k < m; ++k) {
                    const cdouble df = Hb[r][k] - hb0[r];
                    num += Pw[r][k] * ((Z[r][k] - hb0[r]) * std::conj(df)).real();
                    den += Pw[r][k] * sq_abs(df);
                }
            }
            const double alpha = std::clamp(num / std::max(den, 1e-30), 0.0, 1.0);
            for (std::size_t r = 0; r < n; ++r)
                for (std::size_t k = 0; k < m; ++k) H[r][k] = hb0[r] + alpha * (Hb[r][k] - hb0[r]);
        }
    }
    // a wide grid: the symbol's rows' log-likelihoods summed (n / L, m)
    const auto by_symbol = [&](Mat<double>& M) {
        if (L == 1) return std::move(M);
        Mat<double> S(n / L, m);
        for (std::size_t r = 0; r < n; ++r)
            for (std::size_t k = 0; k < m; ++k) S[r / L][k] = r % L ? S[r / L][k] + M[r][k] : M[r][k];
        return S;
    };
    std::vector<double> res(n), row(m);
    if (!nb.empty()) {  // per-tone floors: Z_k = h_i + CN(0, N_k + s2) on the sent tone, CN(0, N_k) elsewhere
        for (std::size_t r = 0; r < n; ++r) {
            for (std::size_t k = 0; k < m; ++k) row[k] = P[r][k] * (sq_abs(Z[r][k] - H[r][k]) - nb[k]);
            res[r] = np_sum(row);
        }
        const double s2 = std::max(np_mean(res), n0 * 1e-3);
        for (std::size_t r = 0; r < n; ++r)
            for (std::size_t k = 0; k < m; ++k)
                out[r][k] = E[r][k] / nb[k] - sq_abs(Z[r][k] - H[r][k]) / (nb[k] + s2) - std::log1p(s2 / nb[k]);
        return by_symbol(out);
    }
    for (std::size_t r = 0; r < n; ++r) {
        for (std::size_t k = 0; k < m; ++k) row[k] = P[r][k] * sq_abs(Z[r][k] - H[r][k]);
        res[r] = np_sum(row);
    }
    const double var = std::max(np_mean(res), n0 * (1 + 1e-3));
    for (std::size_t r = 0; r < n; ++r)
        for (std::size_t k = 0; k < m; ++k) out[r][k] = E[r][k] / n0 - sq_abs(Z[r][k] - H[r][k]) / var;
    return by_symbol(out);
}

}  // namespace

Mat<double> coh_metric(const Mat<cdouble>& Z0, const Mat<double>& P1, int W, double n0, int Ls) {
    return coh_metric_impl(Z0, P1, W, n0, Ls, nullptr);
}

double noise_n0(const Mat<double>& E, double noise_median) { return std::max(median_rest(E) / noise_median, 1e-30); }

Header coh_read_header(const Grid& g, std::span<const double> x, std::int64_t s0, double cfo, int copies) {
    const WordRows& WR = word_rows(g);
    const auto& rows = WR.rows.at(copies - 1);
    const Mat<cdouble> Z = bins(g, x, s0, WR.span[copies - 1], cfo);
    const double n0 = noise_n0(power_of(Z));
    const auto fb = front_block(g);
    const int F = static_cast<int>(fb.size()), H = g.hdr_len, nb = static_cast<int>(g.mid_block.size());
    Header best{nullptr, 0, false, -INFINITY, -INFINITY, 0.0, std::nullopt};
    double front = 0.0;
    // Cache extracted Z submatrix and its tone_floors per unique row set (shared across words).
    struct RowPrep {
        Mat<cdouble> Zsub;
        std::vector<double> floors;
    };
    std::map<std::vector<int>, RowPrep> prep_cache;
    auto prep_for = [&](const std::vector<int>& rr) -> const RowPrep& {
        if (auto it = prep_cache.find(rr); it != prep_cache.end()) return it->second;
        Mat<cdouble> Zsub = take_crows(Z, sub_rows(rr, g.L));
        auto fl = tone_floors(power_of(Zsub), n0);
        return prep_cache.emplace(rr, RowPrep{std::move(Zsub), std::move(fl)}).first->second;
    };
    for (std::size_t k = 0; k < WR.words.size(); ++k) {
        const WordEntry& we = WR.words[k];
        const auto t = header_symbols(g, we.value);
        const auto& r = rows[k];
        std::vector<int> ra, ta;
        ra.reserve(static_cast<std::size_t>(F + H));
        ta.reserve(static_cast<std::size_t>(F + H));
        for (int i = 0; i < F; ++i) ra.push_back(i), ta.push_back(fb[i]);
        for (int i = 0; i < H; ++i) ra.push_back(r[i]), ta.push_back(t[i]);
        const auto& pa = prep_for(ra);
        const auto la = coh_run_llr_impl(g, pa.Zsub, ta, n0, &pa.floors);
        front = std::max(front, np_sum(la.data(), F));
        double score = std::max(np_sum(la), 0.0);
        if (copies > 1) {
            std::vector<int> rb, tb;
            rb.reserve(static_cast<std::size_t>(nb + H));
            tb.reserve(static_cast<std::size_t>(nb + H));
            for (int i = 0; i < nb; ++i) rb.push_back(r[H] - nb + i), tb.push_back(g.mid_block[i]);
            for (int i = 0; i < H; ++i) rb.push_back(r[H + i]), tb.push_back(t[i]);
            const auto& pb = prep_for(rb);
            score += std::max(np_sum(coh_run_llr_impl(g, pb.Zsub, tb, n0, &pb.floors)), 0.0);
        }
        // ties: the later word, as read_header
        if (score >= best.score) {
            best.runner_up = best.score;
            best = {we.spec, we.n_data, we.dup, score, best.runner_up, 0.0, we.connect_hash};
        } else if (score > best.runner_up) {
            best.runner_up = score;
        }
    }
    best.front = front;
    return best;
}

std::vector<std::vector<int>> slot_rows(const Grid& g, int n_data, bool dup) {
    const Layout L = layout(g, stream_symbols(g, n_data, dup));
    std::vector<std::vector<int>> out;
    std::size_t i = 0;
    for (int k = 0; k < 1 + dup + n_data; ++k) {
        const std::size_t n = k < 1 + dup ? ctl(g).n_sym : tables::CPM.data_n / g.bits;
        out.emplace_back(L.data_rows.begin() + i, L.data_rows.begin() + i + n);
        i += n;
    }
    return out;
}

Mat<double> dd_metric(const Received& r, const Posts& post, int slot) {
    const Grid& g = grid_of(*r.spec);
    const int n_ctl = 1 + r.dup, n_data = static_cast<int>(r.soft.size()) - n_ctl;
    const Layout L = layout(g, stream_symbols(g, n_data, r.dup));
    const auto rows = slot_rows(g, n_data, r.dup);
    const auto& sr = rows.at(slot);
    const int W = coh_w(g), ws = (W + g.L - 1) / g.L;  // the window in symbols
    const int a = std::max(0, sr.front() - ws), b = std::min(L.n, sr.back() + 1 + ws);
    Mat<cdouble> Z((b - a) * g.L, g.m);  // a wide grid: the symbols' sub-windows
    std::copy(r.Z[a * g.L], r.Z[b * g.L - 1] + g.m, Z.data.begin());
    const Mat<double> Esub = power_of(Z);
    Mat<double> E(b - a, g.m);  // per symbol, its sub-windows' energies summed
    for (std::size_t i = 0; i < Esub.rows; ++i)
        for (int k = 0; k < g.m; ++k) E[i / g.L][k] = i % g.L ? E[i / g.L][k] + Esub[i][k] : Esub[i][k];
    const Mat<double> G = tone_metric(g, E, Use::dd);
    Mat<double> P(E.rows, E.cols);
    for (std::size_t i = 0; i < E.rows; ++i) {  // the square law's probabilities (or the leak model's)
        double mx = -INFINITY;
        for (int k = 0; k < g.m; ++k) mx = std::max(mx, G[i][k]);
        for (int k = 0; k < g.m; ++k) P[i][k] = std::exp(G[i][k] - mx);
        const double s = np_sum(P[i], g.m);
        for (int k = 0; k < g.m; ++k) P[i][k] /= s;
    }
    const auto h = header_symbols(g, header_value_for(*r.spec, n_data, r.dup, r.connect_hash));
    const auto known = [&](int row, int tone) {
        if (row < a || row >= b) return;
        std::fill(P[row - a], P[row - a] + g.m, 0.0);
        P[row - a][tone] = 1.0;
    };
    for (std::size_t i = 0; i < L.sync_rows.size(); ++i) known(L.sync_rows[i], L.sync_tones[i]);
    for (const auto& hr : L.hdr_rows)
        for (std::size_t i = 0; i < hr.size(); ++i) known(hr[i], h[i]);
    const auto gr = gray(g.m);
    for (const auto& [s, v] : post) {
        const auto& rr = rows.at(s);
        for (std::size_t i = 0; i < rr.size(); ++i) {
            if (rr[i] < a || rr[i] >= b) continue;
            const double* lp = &v[i * g.m];
            const double mx = *std::max_element(lp, lp + g.m);
            std::vector<double> q(g.m);
            for (int k = 0; k < g.m; ++k) q[k] = std::exp(lp[k] - mx);
            const double tot = np_sum(q);
            for (int k = 0; k < g.m; ++k) P[rr[i] - a][gr[k]] = q[k] / tot;  // value k on tone gray(k)
        }
    }
    const Mat<double> M = coh_metric(Z, P, W, noise_n0(E, g.noise_median), g.L);
    Mat<double> out(sr.size(), g.m);
    for (std::size_t i = 0; i < sr.size(); ++i) std::copy(M[sr[i] - a], M[sr[i] - a] + g.m, out[i]);
    return out;
}

std::vector<double> dd_soft(const Received& r, const Mat<double>& metric, int slot) {
    const Grid& g = grid_of(*r.spec);
    if (slot < 1 + r.dup) {
        auto v = bit_llrs(g, metric);
        for (auto& x : v) x = std::clamp(x, -30.0, 30.0);
        return v;
    }
    const auto gr = gray(g.m);
    std::vector<double> out(metric.rows * g.m);
    for (std::size_t i = 0; i < metric.rows; ++i) {
        const double mx = *std::max_element(metric[i], metric[i] + g.m);
        for (int v = 0; v < g.m; ++v) out[i * g.m + v] = std::clamp(metric[i][gr[v]] - mx, -60.0, 0.0);
    }
    return out;
}

}  // namespace data2g::cpm
