#include "waveform/dsp.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <numbers>
#include <numeric>
#include <stdexcept>
#include <string>

#include "dsp/dsp.hpp"
#include "tables/predictor.hpp"
#include "util/simd.hpp"

namespace data2g::waveform {
namespace {

using config::FS;

constexpr double TWO_PI = 2.0 * std::numbers::pi;
constexpr int HET_G = std::gcd(config::FCENTER, FS);
constexpr int HET_PERIOD = FS / HET_G;  // 16 at 8 kHz, 32 at 16
constexpr int HET_STEP = config::FCENTER / HET_G;  // 3

// k / period is exact for a power-of-two period: as accurate as exp() can be
const std::array<cdouble, HET_PERIOD>& het_table() {
    static const auto t = [] {
        std::array<cdouble, HET_PERIOD> out;
        for (int k = 0; k < HET_PERIOD; ++k) out[static_cast<std::size_t>(k)] = std::polar(1.0, -TWO_PI * k / HET_PERIOD);
        return out;
    }();
    return t;
}

double mean_square(std::span<const double> x) {
    std::vector<double> sq(x.size());
    for (std::size_t i = 0; i < x.size(); ++i) sq[i] = x[i] * x[i];
    return dsp::pairwise_sum(sq) / static_cast<double>(x.size());
}

}  // namespace

std::vector<cdouble> to_baseband(std::span<const double> x, std::int64_t n0) {
    const auto& h = het_table();
    std::int64_t k = (HET_STEP * (n0 % HET_PERIOD)) % HET_PERIOD;
    if (k < 0) k += HET_PERIOD;
    std::vector<cdouble> out(x.size());
    for (std::size_t n = 0; n < x.size(); ++n) {
        out[n] = x[n] * h[static_cast<std::size_t>(k)];
        k += HET_STEP;
        if (k >= HET_PERIOD) k -= HET_PERIOD;
    }
    return out;
}

namespace {

// Vectorized exp(-2*pi*i * wrap_cycles(f_hz * n / FS)) * z[n]: exact same cycle rounding as
// data2g.waveform.dsp.freq_correct, with quarter-turn reduction + degree-16/15 Taylor on [-pi/4, pi/4]
// (< 1e-16 truncation error) so the whole loop auto-vectorizes in DATA2G_SIMD_CLONES.
DATA2G_SIMD_CLONES void freq_correct_kernel(const cdouble* __restrict z, cdouble* __restrict out, std::size_t n,
                                            double f_hz) {
    const double* src = reinterpret_cast<const double*>(z);
    double* dst = reinterpret_cast<double*>(out);
    constexpr double fs = static_cast<double>(FS);
    for (std::size_t i = 0; i < n; ++i) {
        const double c = (f_hz * static_cast<double>(i)) / fs;
        const double f = c - std::floor(c);  // [0, 1)
        const double qf = std::floor(4.0 * f + 0.5);  // nearest quarter-turn: 0..4
        const double t = -TWO_PI * (f - 0.25 * qf);   // [-pi/4, pi/4]
        const double t2 = t * t;
        const double cv =
            1.0 +
            t2 * (-1.0 / 2.0 +
                  t2 * (1.0 / 24.0 +
                        t2 * (-1.0 / 720.0 +
                              t2 * (1.0 / 40320.0 +
                                    t2 * (-1.0 / 3628800.0 +
                                          t2 * (1.0 / 479001600.0 +
                                                t2 * (-1.0 / 87178291200.0 + t2 * (1.0 / 20922789888000.0))))))));
        const double sv =
            t * (1.0 +
                 t2 * (-1.0 / 6.0 +
                       t2 * (1.0 / 120.0 +
                             t2 * (-1.0 / 5040.0 +
                                   t2 * (1.0 / 362880.0 +
                                         t2 * (-1.0 / 39916800.0 +
                                               t2 * (1.0 / 6227020800.0 + t2 * (-1.0 / 1307674368000.0))))))));
        const int q = static_cast<int>(qf);
        double pr = (q & 1) ? sv : cv;
        double pi = (q & 1) ? -cv : sv;
        if (q & 2) {
            pr = -pr;
            pi = -pi;
        }
        const double zr = src[2 * i], zi = src[2 * i + 1];
        dst[2 * i] = zr * pr - zi * pi;
        dst[2 * i + 1] = zr * pi + zi * pr;
    }
}

}  // namespace

std::vector<cdouble> freq_correct(std::span<const cdouble> z, double f_hz) {
    if (f_hz == 0.0) return std::vector<cdouble>(z.begin(), z.end());
    std::vector<cdouble> out(z.size());
    freq_correct_kernel(z.data(), out.data(), z.size(), f_hz);
    return out;
}

std::vector<cdouble> analytic(std::span<const double> x) {
    const std::size_t n = x.size();
    if (n < static_cast<std::size_t>(config::ANALYTIC_MIN)) return dsp::hilbert(x);
    constexpr std::size_t SEG = config::ANALYTIC_SEG, M = config::ANALYTIC_MARGIN, KEEP = SEG - 2 * M;
    std::vector<double> p(M + n + M + KEEP, 0.0);  // zeros past either end
    std::copy(x.begin(), x.end(), p.begin() + M);
    std::vector<cdouble> out(n);
    for (std::size_t s = 0; s < n; s += KEEP) {
        const auto z = dsp::hilbert(std::span<const double>(p.data() + s, SEG));
        std::copy_n(z.begin() + M, std::min(KEEP, n - s), out.begin() + static_cast<std::ptrdiff_t>(s));
    }
    return out;
}

double envelope_peak(std::span<const double> x) {
    double m = 0.0;
    for (const cdouble& z : analytic(x)) m = std::max(m, std::abs(z));
    return m;
}

std::vector<double> tx_condition(std::span<const double> x, double clip_headroom_db, std::span<const double> overshoot,
                                 std::size_t active_lo, std::size_t active_hi, std::pair<double, double> bandpass,
                                 const Projector& project, std::span<const double> closing, bool by_input) {
    active_hi = std::min(active_hi, x.size());
    active_lo = std::min(active_lo, active_hi);
    const auto active = [&](std::span<const double> v) { return v.subspan(active_lo, active_hi - active_lo); };
    std::vector<double> out(x.begin(), x.end());
    const double power = mean_square(active(x));
    if (!(power > 0)) return out;  // silence, or (NaN) an empty active range
    // mean envelope power is 2x mean real power
    const double thresh = std::sqrt(2 * power) * std::pow(10.0, clip_headroom_db / 20);
    const std::vector<double> taps = dsp::firwin_bandpass(config::TX_FILTER_TAPS, bandpass.first, bandpass.second, FS);
    std::vector<double> ks(overshoot.begin(), overshoot.end());
    if (project) ks.insert(ks.end(), closing.begin(), closing.end());
    for (std::size_t i = 0; i < ks.size(); ++i) {
        const double k = ks[i];
        const std::vector<cdouble> z = analytic(out);
        // most samples are under the threshold: scale exactly 1, so skip abs and pow there (the
        // margin keeps a sample whose abs() rounds onto the threshold on the full path)
        const double below2 = thresh * thresh * (1 - 1e-12);
        for (std::size_t j = 0; j < out.size(); ++j) {
            if (std::norm(z[j]) < below2) {
                out[j] = z[j].real();
                continue;
            }
            double scale = std::min(1.0, thresh / std::max(std::abs(z[j]), 1e-12));
            // numpy computes `** 2.0` as a square, any other power with pow
            if (k == 2.0) scale = scale * scale;
            else if (k != 1.0) scale = std::pow(scale, k);
            out[j] = z[j].real() * scale;
        }
        out = dsp::convolve_same(out, taps);
        if (project && i < overshoot.size()) out = project(out);
    }
    const double rms = std::sqrt(by_input ? power : mean_square(active(out)));
    for (double& v : out) v /= rms;
    return out;
}

double clip_level(double clip_headroom_db) { return std::sqrt(2.0) * std::pow(10.0, clip_headroom_db / 20); }

std::optional<double> tx_regrowth_db(std::string_view mode, int cap) {
    if (cap < 0 || cap > 2) throw std::out_of_range("no bandwidth cap " + std::to_string(cap));
    for (const auto& r : tables::TX_REGROWTH_DB)
        if (r.mode == mode) return r.db[cap];
    return std::nullopt;
}

double tx_front_db(std::string_view mode, int cap) {
    if (cap < 0 || cap > 2) throw std::out_of_range("no bandwidth cap " + std::to_string(cap));
    for (const auto& r : tables::TX_FRONT_DB)
        if (r.mode == mode) return r.db[cap];
    throw std::out_of_range("no TX front level for " + std::string(mode) + ": run scripts/tx_regrowth.py --write");
}

double tx_regrowth_db_of(std::string_view mode, int cap) {
    if (const auto r = tx_regrowth_db(mode, cap)) return *r;
    throw std::out_of_range("no TX regrowth for " + std::string(mode) + ": run scripts/tx_regrowth.py --write");
}

LimiterGain::LimiterGain(std::size_t n, int half, double target)
    : n_(n), h_(static_cast<std::size_t>(half)), target_(target), d0_(RING), m_(RING), d1_(RING), d2_(RING) {
    if (half < 1 || 16 * h_ > RING / 2) throw std::invalid_argument("LimiterGain: half-width out of range");
}

namespace {
std::size_t clamp_index(std::ptrdiff_t i, std::size_t n) {
    return i < 0 ? 0 : std::min(static_cast<std::size_t>(i), n - 1);
}
}  // namespace

void LimiterGain::zero(std::vector<double>& r, std::size_t a, std::size_t b) {
    if (b - a >= RING) {
        std::fill(r.begin(), r.end(), 0.0);
        return;
    }
    for (std::size_t i = a; i < b; ++i) r[i & MASK] = 0.0;
}

bool LimiterGain::quiet(Stage& st, std::vector<double>& out, std::size_t reach, std::size_t limit) {
    // no sample over the target within `reach` of st.done: this stage's output there is exactly 0, so the
    // quiet stretch up to where one comes into reach (or `limit`) is zeroed and skipped; the window then
    // starts afresh
    const std::size_t k = st.done;
    while (st.cursor < hot_.size() && hot_[st.cursor] + reach < k) ++st.cursor;
    if (st.cursor < hot_.size() && hot_[st.cursor] <= k + reach) return false;
    const std::size_t next = st.cursor < hot_.size() ? hot_[st.cursor] - reach : n_;
    st.done = std::max(k + 1, std::min(next, limit));
    zero(out, k, st.done);
    st.cold = true;
    return true;
}

void LimiterGain::run_max(std::size_t avail) {
    // m[k] = max d0[clamp(k - 2h .. k + 2h)]: the window's nonzero count slides, the max is taken only where one is
    const auto w = static_cast<std::ptrdiff_t>(2 * h_);
    const std::size_t limit = avail == n_ ? n_ : (avail > 2 * h_ ? avail - 2 * h_ : 0);
    auto d0 = [&](std::ptrdiff_t t) { return d0_[clamp_index(t, n_) & MASK]; };
    auto& st = max_;
    while (st.done < limit) {
        if (quiet(st, m_, 2 * h_, limit)) continue;
        const auto k = static_cast<std::ptrdiff_t>(st.done);
        if (st.cold) {
            st.nz = 0;
            for (std::ptrdiff_t t = k - w; t <= k + w; ++t) st.nz += d0(t) != 0.0;
            st.cold = false;
        } else {
            st.nz += (d0(k + w) != 0.0) - (d0(k - w - 1) != 0.0);
        }
        double m = 0.0;
        if (st.nz)
            for (std::ptrdiff_t t = k - w; t <= k + w; ++t) m = std::max(m, d0(t));
        m_[st.done++ & MASK] = m;
    }
}

void LimiterGain::run_box(const std::vector<double>& in, std::vector<double>& out, Stage& st, std::size_t reach,
                          std::size_t avail) {
    // out[k] = mean in[clamp(k - h .. k + h)], a running sum, reset to exactly 0 where the window holds no nonzero
    const auto w = static_cast<std::ptrdiff_t>(h_);
    const double norm = 1.0 / static_cast<double>(2 * h_ + 1);
    const std::size_t limit = avail == n_ ? n_ : (avail > h_ ? avail - h_ : 0);
    auto at = [&](std::ptrdiff_t t) { return in[clamp_index(t, n_) & MASK]; };
    while (st.done < limit) {
        if (quiet(st, out, reach, limit)) continue;
        const auto k = static_cast<std::ptrdiff_t>(st.done);
        if (st.cold) {
            st.sum = 0.0;
            st.nz = 0;
            for (std::ptrdiff_t t = k - w; t <= k + w; ++t) {
                const double v = at(t);
                st.sum += v;
                st.nz += v != 0.0;
            }
            st.cold = false;
        } else {
            const double a = at(k + w), b = at(k - w - 1);
            st.sum += a - b;
            st.nz += (a != 0.0) - (b != 0.0);
        }
        if (!st.nz) st.sum = 0.0;
        out[st.done++ & MASK] = st.sum * norm;
    }
}

void LimiterGain::push(std::span<const double> env) {
    if (fed_ + env.size() > n_) throw std::invalid_argument("LimiterGain: more envelope than samples");
    if (env.size() > MAX_PUSH) throw std::invalid_argument("LimiterGain: push at most MAX_PUSH samples at a time");
    for (double e : env) {
        if (e > target_) {  // d0 = 1 - min(1, target / env): nonzero only here
            d0_[fed_ & MASK] = 1.0 - target_ / e;
            hot_.push_back(fed_);
        } else {
            d0_[fed_ & MASK] = 0.0;
        }
        ++fed_;
    }
    if (!n_) return;
    run_max(fed_);
    run_box(m_, d1_, box1_, 3 * h_, max_.done);
    run_box(d1_, d2_, box2_, 4 * h_, box1_.done);
    first_ = ready_;
    ready_ = box2_.done;
}

std::vector<double> limiter_gain(std::span<const double> env) {
    LimiterGain g(env.size());
    std::vector<double> out(env.size());
    std::size_t done = 0;
    for (std::size_t a = 0; a < env.size(); a += LimiterGain::MAX_PUSH) {
        g.push(env.subspan(a, std::min(LimiterGain::MAX_PUSH, env.size() - a)));
        for (; done < g.ready(); ++done) out[done] = g[done];
    }
    return out;
}

double papr_db(std::span<const double> x) {
    if (x.empty()) throw std::invalid_argument("papr_db of no samples");
    const std::vector<cdouble> z = dsp::hilbert(x);
    std::vector<double> env2(z.size());
    for (std::size_t i = 0; i < z.size(); ++i) {
        const double a = std::abs(z[i]);
        env2[i] = a * a;
    }
    const double mean = dsp::pairwise_sum(env2) / static_cast<double>(env2.size());
    return 10 * std::log10(*std::max_element(env2.begin(), env2.end()) / mean);
}

}  // namespace data2g::waveform
