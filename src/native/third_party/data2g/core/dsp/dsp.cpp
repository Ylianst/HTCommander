#include "dsp/dsp.hpp"

#include <algorithm>
#include <cmath>
#include <numbers>
#include <stdexcept>

#include "dsp/fft.hpp"

namespace data2g::dsp {
namespace {

constexpr double PI = std::numbers::pi;

// numpy's pairwise summation (loops_utils.h.src) over n contiguous
// doubles. width 2 is its complex form: interleaved (re, im), n counting
// doubles, which pairs its 8 accumulators differently.
void pairwise(const double* a, std::size_t n, int width, double* out) {
    if (n < 8) {
        for (int w = 0; w < width; ++w) out[w] = -0.0;
        for (std::size_t i = 0; i < n; i += static_cast<std::size_t>(width))
            for (int w = 0; w < width; ++w) out[w] += a[i + static_cast<std::size_t>(w)];
        return;
    }
    if (n <= 128) {
        double r[8];
        for (std::size_t j = 0; j < 8; ++j) r[j] = a[j];
        std::size_t i = 8;
        for (; i < n - n % 8; i += 8)
            for (std::size_t j = 0; j < 8; ++j) r[j] += a[i + j];
        if (width == 1) {
            out[0] = ((r[0] + r[1]) + (r[2] + r[3])) + ((r[4] + r[5]) + (r[6] + r[7]));
        } else {
            out[0] = (r[0] + r[2]) + (r[4] + r[6]);
            out[1] = (r[1] + r[3]) + (r[5] + r[7]);
        }
        for (; i < n; i += static_cast<std::size_t>(width))
            for (int w = 0; w < width; ++w) out[w] += a[i + static_cast<std::size_t>(w)];
        return;
    }
    std::size_t n2 = n / 2;
    n2 -= n2 % 8;
    double lo[2], hi[2];
    pairwise(a, n2, width, lo);
    pairwise(a + n2, n - n2, width, hi);
    for (int w = 0; w < width; ++w) out[w] = lo[w] + hi[w];
}

// numpy.sinc: sin(pi x)/(pi x), with x == 0 replaced by 1e-20.
double sinc(double x) {
    const double y = PI * (x == 0.0 ? 1.0e-20 : x);
    return std::sin(y) / y;
}

}  // namespace

double pairwise_sum(std::span<const double> a) {
    double s;
    pairwise(a.data(), a.size(), 1, &s);
    return 0.0 + s;  // the reduction's initial value
}

cdouble pairwise_sum(std::span<const cdouble> a) {
    double s[2];
    pairwise(reinterpret_cast<const double*>(a.data()), 2 * a.size(), 2, s);
    return {0.0 + s[0], 0.0 + s[1]};
}

double quantile(std::vector<double> v, double q) {
    if (v.empty()) throw std::invalid_argument("quantile of an empty array");
    const std::size_t n = v.size();
    const double vi = static_cast<double>(n - 1) * q;
    std::size_t prev = static_cast<std::size_t>(std::floor(vi)), next = prev + 1;
    if (vi >= static_cast<double>(n - 1)) prev = next = n - 1;
    const double gamma = vi - std::floor(vi);
    std::nth_element(v.begin(), v.begin() + static_cast<std::ptrdiff_t>(prev), v.end());
    const double a = v[prev];
    const double b = next == prev ? a : *std::min_element(v.begin() + static_cast<std::ptrdiff_t>(prev) + 1, v.end());
    const double diff = b - a;
    return gamma >= 0.5 ? b - diff * (1 - gamma) : a + diff * gamma;
}

namespace {

// scipy.signal.firwin for one band [left, right] (fractions of Nyquist),
// Hamming window, scale=True at `scale_at` (0: DC, else the band centre).
std::vector<double> firwin_band(int numtaps, double left, double right, double scale_at) {
    const double alpha = 0.5 * (numtaps - 1);
    // Hamming, sym=True: 0.54 + (1 - 0.54) cos(linspace(-pi, pi, numtaps))
    const double step = (PI - -PI) / static_cast<double>(numtaps - 1);
    std::vector<double> h(static_cast<std::size_t>(numtaps)), m(h.size());
    for (int i = 0; i < numtaps; ++i) {
        const auto u = static_cast<std::size_t>(i);
        m[u] = static_cast<double>(i) - alpha;
        const double fac = i == numtaps - 1 ? PI : static_cast<double>(i) * step + -PI;
        const double win = 0.54 + (1.0 - 0.54) * std::cos(fac);  // general_hamming: 1 - alpha, not 0.46
        h[u] = (right * sinc(right * m[u]) - left * sinc(left * m[u])) * win;
    }
    std::vector<double> resp(h.size());
    for (std::size_t i = 0; i < h.size(); ++i) resp[i] = h[i] * std::cos(PI * m[i] * scale_at);
    const double s = pairwise_sum(resp);
    for (double& v : h) v /= s;
    return h;
}

}  // namespace

std::vector<double> firwin_bandpass(int numtaps, double lo_hz, double hi_hz, double fs) {
    const double nyq = 0.5 * fs, left = lo_hz / nyq, right = hi_hz / nyq;
    return firwin_band(numtaps, left, right, 0.5 * (left + right));  // unit gain at the passband centre
}

std::vector<double> firwin_lowpass(int numtaps, double cutoff_hz, double fs) {
    return firwin_band(numtaps, 0.0, cutoff_hz / (0.5 * fs), 0.0);  // unit gain at DC
}

std::vector<cdouble> hilbert(std::span<const double> x) {
    const std::size_t n = x.size();
    if (n == 0) return {};
    // the real input's half spectrum (r2c: half a complex FFT's work); the negative half stays zero
    std::vector<cdouble> spectrum(n, 0.0);  // r2c fills bins 0..n/2
    pocketfft::r2c(pocketfft::shape_t{n}, pocketfft::stride_t{sizeof(double)}, pocketfft::stride_t{sizeof(cdouble)},
                   std::size_t{0}, true, x.data(), spectrum.data(), 1.0);
    const std::size_t pos_end = n % 2 == 0 ? n / 2 : (n + 1) / 2;
    for (std::size_t i = 1; i < pos_end; ++i) spectrum[i] *= 2.0;
    return fft(spectrum, false);
}

std::vector<double> convolve_same(std::span<const double> a, std::span<const double> v) {
    const std::ptrdiff_t n = static_cast<std::ptrdiff_t>(a.size()), m = static_cast<std::ptrdiff_t>(v.size());
    if (n < m) throw std::invalid_argument("convolve_same: len(a) < len(v)");
    // out[i] = sum_t v[t] a[i + offset - t]. Tap-major, so the loop over
    // outputs vectorizes without reassociating any one sum (numpy's order
    // is BLAS ddot's, unknowable: tolerance-class either way)
    const std::ptrdiff_t offset = (m - 1) / 2;
    std::vector<double> out(a.size(), 0.0);
    // A long filter on a long signal: overlap-save with real FFTs of FFT_CONV_N, a block's
    // N - m + 1 outputs at a time (within 1e-14 of the direct sum; the TX filter's 201 taps on a
    // 126k-sample burst: 194 ms direct, data2g-bench-tx on a CM4).
    constexpr std::ptrdiff_t FFT_CONV_N = 4096, FFT_CONV_MIN_TAPS = 64;
    if (m >= FFT_CONV_MIN_TAPS && 2 * m <= FFT_CONV_N && n > FFT_CONV_N) {
        const std::size_t N = FFT_CONV_N, nc = N / 2 + 1;
        const std::ptrdiff_t L = FFT_CONV_N - m + 1;
        const pocketfft::shape_t shape{N};
        const pocketfft::stride_t sr{sizeof(double)}, sc{sizeof(cdouble)};
        std::vector<double> buf(N, 0.0);
        std::vector<cdouble> H(nc), X(nc);
        std::copy(v.begin(), v.end(), buf.begin());
        pocketfft::r2c(shape, sr, sc, 0, true, buf.data(), H.data(), 1.0);
        // full convolution index k = i + offset; a block's input starts m - 1 before its first output
        for (std::ptrdiff_t k0 = offset; k0 < offset + n; k0 += L) {
            const std::ptrdiff_t s = k0 - (m - 1);
            for (std::ptrdiff_t j = 0; j < FFT_CONV_N; ++j)
                buf[static_cast<std::size_t>(j)] = s + j >= 0 && s + j < n ? a[static_cast<std::size_t>(s + j)] : 0.0;
            pocketfft::r2c(shape, sr, sc, 0, true, buf.data(), X.data(), 1.0);
            for (std::size_t j = 0; j < nc; ++j) X[j] *= H[j];
            pocketfft::c2r(shape, sc, sr, 0, false, X.data(), buf.data(), 1.0 / static_cast<double>(N));
            const std::ptrdiff_t cnt = std::min(L, offset + n - k0);
            std::copy_n(buf.begin() + (m - 1), cnt, out.begin() + (k0 - offset));
        }
        return out;
    }
    for (std::ptrdiff_t t = 0; t < m; ++t) {
        const std::ptrdiff_t shift = offset - t;  // out[i] reads a[i + shift]
        const std::ptrdiff_t lo = std::max<std::ptrdiff_t>(0, -shift), hi = std::min(n, n - shift);
        const double vt = v[static_cast<std::size_t>(t)];
        const double* src = a.data() + shift;
        for (std::ptrdiff_t i = lo; i < hi; ++i) out[static_cast<std::size_t>(i)] += vt * src[i];
    }
    return out;
}

std::size_t next_fast_len(std::size_t n) { return pocketfft::detail::util::good_size_cmplx(n); }

std::vector<cdouble> fftconvolve_valid(std::span<const cdouble> a, std::span<const cdouble> v) {
    if (a.size() < v.size() || v.empty()) throw std::invalid_argument("fftconvolve_valid: need len(a) >= len(v) > 0");
    const std::size_t n = next_fast_len(a.size() + v.size() - 1);
    std::vector<cdouble> pa(n), pv(n);
    std::copy(a.begin(), a.end(), pa.begin());
    std::copy(v.begin(), v.end(), pv.begin());
    auto [fa, fv] = fft_pair(pa, pv, true);
    for (std::size_t i = 0; i < n; ++i) fa[i] *= fv[i];
    const std::vector<cdouble> conv = fft(fa, false);
    const auto first = conv.begin() + static_cast<std::ptrdiff_t>(v.size() - 1);
    return {first, first + static_cast<std::ptrdiff_t>(a.size() - v.size() + 1)};
}

void mix_symbols(std::span<const double> x, std::int64_t start, int n_sym, std::size_t T, double freq_hz, double fs,
                 cdouble* dst) {
    constexpr std::int64_t BLK = 64;
    const double w = (-2.0 * std::numbers::pi) * freq_hz;
    double arg_k[BLK], tab_r[BLK], tab_i[BLK];
    for (std::int64_t k = 0; k < BLK; ++k) {
        const double ak = w * (static_cast<double>(k) / fs);
        arg_k[k] = ak;
        tab_r[k] = std::cos(ak);
        tab_i[k] = std::sin(ak);
    }
    const std::int64_t len = static_cast<std::int64_t>(x.size());
    const std::int64_t Ti = static_cast<std::int64_t>(T);
    for (int r = 0; r < n_sym; ++r) {
        const std::int64_t sym_start = start + static_cast<std::int64_t>(r) * Ti;
        const std::int64_t s_begin = std::max<std::int64_t>(0, sym_start);
        const std::int64_t s_end = std::min<std::int64_t>(len, sym_start + Ti);
        cdouble* out = dst + static_cast<std::size_t>(r) * T;
        for (std::int64_t s0 = s_begin; s0 < s_end; s0 += BLK) {
            const double arg0 = w * (static_cast<double>(s0) / fs);
            const double ar = std::cos(arg0), ai = std::sin(arg0);
            const std::int64_t n = std::min(BLK, s_end - s0);
            const double* xp = x.data() + static_cast<std::size_t>(s0);
            cdouble* op = out + static_cast<std::size_t>(s0 - sym_start);
            for (std::int64_t k = 0; k < n; ++k) {
                const double cr0 = ar * tab_r[k] - ai * tab_i[k];
                const double ci0 = ar * tab_i[k] + ai * tab_r[k];
                // First-order phase correction for floating-point rounding between w*(s0/fs)+w*(k/fs)
                // and w*((s0+k)/fs): |delta| ~ 1e-12, so delta^2/2 ~ 1e-24 (matches per-sample cos/sin to ~1 ULP).
                const double delta = (w * (static_cast<double>(s0 + k) / fs) - arg0) - arg_k[k];
                const double cr = cr0 - delta * ci0;
                const double ci = ci0 + delta * cr0;
                const double v = xp[k];
                op[k] = {v * cr, v * ci};
            }
        }
    }
}

void mix_reanchored(std::span<const double> x, std::int64_t start, std::size_t N, double freq_hz, double fs,
                    cdouble* dst) {
    mix_symbols(x, start, 1, N, freq_hz, fs, dst);
}

}  // namespace data2g::dsp
