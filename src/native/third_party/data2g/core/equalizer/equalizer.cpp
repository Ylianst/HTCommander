#include "equalizer/equalizer.hpp"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <list>
#include <map>
#include <mutex>
#include <numbers>
#include <numeric>
#include <stdexcept>
#include <string>
#include <tuple>

#include "tables/gamma_q99.hpp"
#include "util/linalg.hpp"
#include "util/cancel.hpp"
#include "util/pool.hpp"
#include "util/simd.hpp"

namespace data2g::equalizer {

using config::FS;
using config::NCP;
using std::size_t;

namespace {

constexpr double PI = std::numbers::pi;

// exp(-2j*pi*x/FS) the way numpy evaluates `np.exp(-2j * np.pi * x / FS)`:
// the complex division by FS is a multiplication by 1/FS.
cd phasor(double x) { return std::polar(1.0, (-2.0 * PI * x) * (1.0 / FS)); }

double sq_abs(const cd& x) {
    const double a = std::abs(x);  // np.abs(x) ** 2
    return a * a;
}

// h @ conj(U) @ U.T, row by row.
Mat<cd> project(const Mat<cd>& h, const Basis& b) {
    const size_t nc = h.cols, r = static_cast<size_t>(b.r);
    Mat<cd> out(h.rows, nc);
    std::vector<cd> t(r);
    for (size_t p = 0; p < h.rows; ++p) {
        std::fill(t.begin(), t.end(), cd(0.0));
        for (size_t k = 0; k < nc; ++k)
            for (size_t j = 0; j < r; ++j) t[j] += h[p][k] * std::conj(b.u[k][j]);
        for (size_t c = 0; c < nc; ++c) {
            cd s = 0.0;
            for (size_t j = 0; j < r; ++j) s += t[j] * b.u[c][j];
            out[p][c] = s;
        }
    }
    return out;
}

// B over the support plus slack (nc x nd): B[k, j] = phasor(bb_k * d_j).
std::vector<cd> steering(std::span<const double> bb, int d0, int d1, int slack) {
    std::vector<cd> B;
    for (size_t k = 0; k < bb.size(); ++k)
        for (int d = d0 - slack; d <= d1 + slack; ++d) B.push_back(phasor(bb[k] * d));
    return B;
}

double mean_sq_diff(const Mat<cd>& a, const Mat<cd>& b) {
    double s = 0.0;
    for (size_t i = 0; i < a.data.size(); ++i) s += sq_abs(a.data[i] - b.data[i]);
    return s / static_cast<double>(a.data.size());
}

}  // namespace

std::vector<cd> gram(std::span<const double> bb, int d0, int d1, int slack) {
    const size_t nc = bb.size();
    const auto B = steering(bb, d0, d1, slack);
    const size_t nd = B.size() / nc;
    std::vector<cd> g(nc * nc);
    for (size_t k = 0; k < nc; ++k)
        for (size_t c = k; c < nc; ++c) {
            cd s = 0.0;
            for (size_t j = 0; j < nd; ++j) s += B[k * nd + j] * std::conj(B[c * nd + j]);
            g[k * nc + c] = s;
            g[c * nc + k] = std::conj(s);
        }
    return g;
}


std::vector<double> bb(const config::Band& band) {
    std::vector<double> out(static_cast<size_t>(band.nc));
    for (int k = 0; k < band.nc; ++k)
        out[static_cast<size_t>(k)] = config::CARRIER0 + config::RS * (band.k0 + k) - config::FCENTER;
    return out;
}

std::vector<char> hot_carriers(const Mat<cd>& h) {
    std::vector<char> hot(h.cols, 0);
    if (h.rows == 0 || h.cols == 0) return hot;
    std::vector<double> pw(h.cols, 0.0);
    for (size_t p = 0; p < h.rows; ++p)
        for (size_t c = 0; c < h.cols; ++c) pw[c] += sq_abs(h[p][c]);
    for (double& v : pw) v /= static_cast<double>(h.rows);
    std::vector<double> s = pw;
    std::ranges::sort(s);
    const size_t n = s.size();
    const double med = n % 2 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2;
    for (size_t c = 0; c < n; ++c) hot[c] = pw[c] > HOT_CARRIER * med;
    return hot;
}

std::vector<char> noisy_carriers(std::span<const double> n0_pre_k) {
    const size_t n = n0_pre_k.size();
    std::vector<char> noisy(n, 0);
    if (n == 0) return noisy;
    std::vector<double> s(n0_pre_k.begin(), n0_pre_k.end());
    std::ranges::sort(s);
    const double med = n % 2 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2;
    for (size_t c = 0; c < n; ++c) noisy[c] = n0_pre_k[c] > HOT_PREAMBLE_NOISE * med;
    return noisy;
}

double residual_cfo(const Mat<cd>& h, std::span<const char> exclude) {
    std::vector<char> hot = hot_carriers(h);
    if (exclude.size() == h.cols)
        for (size_t c = 0; c < h.cols; ++c) hot[c] = hot[c] || exclude[c];
    if (std::ranges::all_of(hot, [](char x) { return x != 0; })) std::ranges::fill(hot, 0);
    cd d = 0.0;
    for (size_t p = 1; p < h.rows; ++p)
        for (size_t c = 0; c < h.cols; ++c)
            if (!hot[c]) d += h[p][c] * std::conj(h[p - 1][c]);
    if (static_cast<int>(h.rows) >= HOT_INNOV_MIN_PILOTS && std::abs(d) > 0 && h.cols > 0) {
        const cd ph = d / std::abs(d);
        std::vector<double> innov(h.cols, 0.0);
        for (size_t p = 1; p < h.rows; ++p)
            for (size_t c = 0; c < h.cols; ++c) innov[c] += sq_abs(h[p][c] - ph * h[p - 1][c]);
        for (double& v : innov) v /= static_cast<double>(h.rows - 1);
        std::vector<double> s = innov;
        std::ranges::sort(s);
        const size_t n = s.size();
        const double med = n % 2 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2;
        std::vector<char> hot2 = hot;
        bool changed = false;
        for (size_t c = 0; c < n; ++c) {
            if (!hot2[c] && innov[c] > HOT_INNOV * med) {
                hot2[c] = 1;
                changed = true;
            }
        }
        if (changed && !std::ranges::all_of(hot2, [](char x) { return x != 0; })) {
            d = 0.0;
            for (size_t p = 1; p < h.rows; ++p)
                for (size_t c = 0; c < h.cols; ++c)
                    if (!hot2[c]) d += h[p][c] * std::conj(h[p - 1][c]);
        }
    }
    return std::abs(d) > 0 ? std::arg(d) / (2 * PI * FRAME_S) : 0.0;
}

std::vector<double> delay_profile(const Mat<cd>& h, std::span<const double> bb) {
    const size_t nc = bb.size(), nd = DELAY_MAX - DELAY_MIN + 1;
    if (h.cols != nc) throw std::invalid_argument("delay_profile: h_pilot and bb disagree on carriers");
    // np.hanning(nc + 2)[1:-1]
    const double m = static_cast<double>(nc + 2);
    std::vector<double> w(nc);
    for (size_t k = 0; k < nc; ++k) w[k] = 0.5 + 0.5 * std::cos(PI * (1.0 - m + 2.0 * static_cast<double>(k + 1)) / (m - 1));
    Mat<cd> steer(nc, nd);  // conj(steer)
    for (size_t k = 0; k < nc; ++k)
        for (size_t d = 0; d < nd; ++d) steer[k][d] = std::conj(phasor(bb[k] * (DELAY_MIN + static_cast<int>(d))));
    std::vector<double> p(nd, 0.0);
    std::vector<cd> g(nd), hw(nc);
    for (size_t f = 0; f < h.rows; ++f) {
        for (size_t k = 0; k < nc; ++k) hw[k] = h[f][k] * w[k];
        std::fill(g.begin(), g.end(), cd(0.0));
        for (size_t k = 0; k < nc; ++k)
            for (size_t d = 0; d < nd; ++d) g[d] += hw[k] * steer[k][d];
        for (size_t d = 0; d < nd; ++d) p[d] += sq_abs(g[d]);
    }
    for (double& x : p) x /= static_cast<double>(h.rows);
    return p;
}

Support delay_support(const Mat<cd>& h, std::span<const double> bb, double floor_db, double n0) {
    const auto p = delay_profile(h, bb);
    double thr = *std::max_element(p.begin(), p.end()) * std::pow(10.0, floor_db / 10);
    if (std::isfinite(n0) && SUPPORT_NOISE_Z != 0.0) {  // the profile's noise floor, gamma(n_p)/n_p (Wilson-Hilferty)
        const double nc = static_cast<double>(bb.size()), m = nc + 2, c = 1.0 / (9.0 * static_cast<double>(h.rows));
        double w2 = 0.0;
        for (size_t k = 0; k < bb.size(); ++k) {
            const double w = 0.5 + 0.5 * std::cos(PI * (1.0 - m + 2.0 * static_cast<double>(k + 1)) / (m - 1));
            w2 += w * w;
        }
        thr = std::max(thr, n0 * w2 * std::pow(1.0 - c + SUPPORT_NOISE_Z * std::sqrt(c), 3));
    }
    int first = -1, last = -1;
    for (size_t i = 1; i + 1 < p.size(); ++i)
        if (p[i] >= thr && p[i] >= p[i - 1] && p[i] >= p[i + 1]) {
            if (first < 0) first = static_cast<int>(i);
            last = static_cast<int>(i);
        }
    if (first < 0) first = last = static_cast<int>(std::max_element(p.begin(), p.end()) - p.begin());
    return {DELAY_MIN + first, DELAY_MIN + last};
}

int window_shift(Support s) {
    // Python's round(): half to even, as nearbyint in the default mode.
    return static_cast<int>(std::nearbyint((s.first + s.second - NCP) / 2.0));
}

namespace {

std::shared_ptr<const Basis> support_basis_0(std::span<const double> bb, int width) {
    using Key = std::pair<std::vector<double>, int>;
    using Node = std::pair<Key, std::shared_ptr<const Basis>>;
    constexpr size_t MAX_ENTRIES = 256;
    static std::mutex mutex;
    static std::list<Node> lru;
    static std::map<Key, std::list<Node>::iterator> cache;
    Key key{std::vector<double>(bb.begin(), bb.end()), width};
    {
        std::lock_guard lock(mutex);
        if (auto it = cache.find(key); it != cache.end()) {
            lru.splice(lru.begin(), lru, it->second);
            return it->second->second;
        }
    }
    const int nc = static_cast<int>(bb.size());
    // The SVD from an eigen-solve of the smaller Gram matrix: B B^H's
    // eigenvectors are U, B^H B's are V (then U = B V / s); s = sqrt(lambda).
    const auto B = steering(bb, 0, width - 1, 0);
    const size_t NC = static_cast<size_t>(nc), nd = B.size() / NC;
    const bool left = NC <= nd;
    const size_t n = left ? NC : nd;
    std::vector<cd> g(n * n);
    for (size_t i = 0; i < n; ++i)
        for (size_t j = i; j < n; ++j) {
            cd s = 0.0;
            if (left)
                for (size_t m = 0; m < nd; ++m) s += B[i * nd + m] * std::conj(B[j * nd + m]);
            else
                for (size_t m = 0; m < NC; ++m) s += std::conj(B[m * nd + i]) * B[m * nd + j];
            g[i * n + j] = s;
            g[j * n + i] = std::conj(s);
        }
    std::vector<cd> v;
    const auto lam = linalg::hermitian_eigen(g, v, static_cast<int>(n));
    std::vector<size_t> order(n);
    std::iota(order.begin(), order.end(), size_t{0});
    std::ranges::stable_sort(order, [&](size_t a, size_t b) { return lam[a] > lam[b]; });
    auto sv = [&](size_t i) { return std::sqrt(std::max(lam[order[i]], 0.0)); };
    auto b = std::make_shared<Basis>();
    for (size_t i = 0; i < n; ++i) b->r_full += sv(i) > sv(0) * 1e-2;
    b->r = std::min(b->r_full, nc - 2);
    const size_t r = static_cast<size_t>(b->r);
    b->u = Mat<cd>(NC, r);
    for (size_t j = 0; j < r; ++j)
        for (size_t k = 0; k < NC; ++k) {
            if (left) {
                b->u[k][j] = v[k * n + order[j]];
            } else {
                cd s = 0.0;
                for (size_t m = 0; m < nd; ++m) s += B[k * nd + m] * v[m * n + order[j]];
                b->u[k][j] = s / sv(j);
            }
        }
    b->keep.assign(NC, 1.0);
    for (size_t k = 0; k < NC; ++k) {
        double lev = 0.0;
        for (size_t j = 0; j < r; ++j) lev += std::norm(b->u[k][j]);
        b->keep[k] = 1 - lev;
    }
    std::lock_guard lock(mutex);
    if (auto it = cache.find(key); it != cache.end()) {
        lru.splice(lru.begin(), lru, it->second);
        return it->second->second;
    }
    while (cache.size() >= MAX_ENTRIES && !lru.empty()) {
        cache.erase(lru.back().first);
        lru.pop_back();
    }
    lru.emplace_front(std::move(key), std::move(b));
    cache.emplace(lru.front().first, lru.begin());
    return lru.front().second;
}

}  // namespace

std::shared_ptr<const Basis> support_basis(std::span<const double> bb, int d0, int d1, int slack) {
    const int nc = static_cast<int>(bb.size());
    if (nc < 3 || slack < 0 || d1 < d0 - 2 * slack) throw std::invalid_argument("support_basis: bad band or support");
    const int width = d1 - d0 + 2 * slack + 1;
    const int shift = d0 - slack;
    const auto base = support_basis_0(bb, width);
    if (shift == 0) return base;
    auto out = std::make_shared<Basis>();
    out->r = base->r;
    out->r_full = base->r_full;
    out->keep = base->keep;
    const size_t NC = static_cast<size_t>(nc), r = static_cast<size_t>(base->r);
    out->u = Mat<cd>(NC, r);
    for (size_t k = 0; k < NC; ++k) {
        const cd ph = phasor(bb[k] * shift);
        for (size_t j = 0; j < r; ++j) out->u[k][j] = ph * base->u[k][j];
    }
    return out;
}

Smoothed freq_smooth(const Mat<cd>& h, Support support, std::span<const double> bb, int slack) {
    const auto basis = support_basis(bb, support.first, support.second, slack);
    const int nc = static_cast<int>(bb.size());
    if (h.cols != bb.size()) throw std::invalid_argument("freq_smooth: h_pilot and bb disagree on carriers");
    Smoothed out{project(h, *basis), INF, basis->r, basis->keep};
    if (nc - basis->r_full >= 2) out.n0 = mean_sq_diff(h, out.hs) * nc / (nc - basis->r);
    return out;
}

double snr_noise(const Mat<cd>& h, const Mat<cd>& hs, double n0, int r, Support support, std::span<const double> bb) {
    if (!std::isfinite(n0)) return n0;
    const int nc = static_cast<int>(bb.size());
    const auto w = support_basis(bb, support.first, support.second, SNR_SLACK);
    if (nc - w->r_full >= SNR_MIN_DIMS) return mean_sq_diff(h, project(h, *w)) * nc / (nc - w->r);
    if (nc <= 4) {  // n4: the residual's change over the burst, its per-carrier mean out
        const size_t n_p = h.rows, NC = h.cols;
        std::vector<cd> mean(NC, 0.0);
        for (size_t p = 0; p < n_p; ++p)
            for (size_t c = 0; c < NC; ++c) mean[c] += h[p][c] - hs[p][c];
        for (cd& m : mean) m /= static_cast<double>(n_p);
        double s = 0.0;
        for (size_t p = 0; p < n_p; ++p)
            for (size_t c = 0; c < NC; ++c) s += sq_abs(h[p][c] - hs[p][c] - mean[c]);
        const double np = static_cast<double>(n_p);
        return s / (np * nc) * nc / (nc - r) * np / (np - 1);
    }
    return n0;
}

int support_slack(const Mat<cd>& h, Support support, std::span<const double> bb, double n0_pre) {
    const auto t = support_basis(bb, support.first, support.second, SUPPORT_SLACK);
    const auto p = support_basis(bb, support.first, support.second, PADDED_SLACK);
    if (p->r <= t->r || p->r_full > p->r) return SUPPORT_SLACK;  // the cap's cut is arbitrary (equalizer.py)
    const Mat<cd> hp = project(h, *p);
    const Mat<cd> ht = project(hp, *t);
    double n0 = n0_pre;
    if (!std::isfinite(n0)) {
        const int nc = static_cast<int>(bb.size());
        n0 = mean_sq_diff(h, project(h, *t)) * nc / (nc - t->r);
    }
    double gained = 0.0;
    for (size_t i = 0; i < hp.data.size(); ++i) gained += sq_abs(hp.data[i] - ht.data[i]);
    gained = gained / static_cast<double>(h.rows) / (p->r - t->r);
    return gained > PADDED_GAIN * n0 ? PADDED_SLACK : SUPPORT_SLACK;
}

std::vector<double> preamble_noise_k(const Mat<cd>& h) {
    std::vector<double> out(h.cols, 0.0);
    for (size_t p = 1; p < h.rows; ++p)
        for (size_t c = 0; c < h.cols; ++c) out[c] += sq_abs(h[p][c] - h[p - 1][c]);
    for (double& x : out) x = x / static_cast<double>(h.rows - 1) / 2;
    return out;
}

double preamble_noise(const Mat<cd>& h) {
    const auto k = preamble_noise_k(h);
    return std::accumulate(k.begin(), k.end(), 0.0) / static_cast<double>(k.size());
}

std::vector<double> per_carrier_noise(std::span<const double> power, int samples) {
    if (samples < 1 || samples > tables::GAMMA_Q99_MAX)
        throw std::out_of_range("per_carrier_noise: samples " + std::to_string(samples) + " outside the gamma table");
    const double q = tables::GAMMA_Q99[static_cast<size_t>(samples - 1)];
    std::vector<double> s(power.begin(), power.end());
    std::ranges::sort(s);
    const size_t n = s.size();
    const double med = n % 2 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2;
    const double lim = med * samples / (samples - 1.0 / 3) * q;
    std::vector<char> hot(n);
    for (size_t i = 0; i < n; ++i) hot[i] = power[i] > lim;
    if (std::ranges::all_of(hot, [](char x) { return x != 0; })) std::ranges::fill(hot, 0);
    double sum = 0.0;
    int cnt = 0;
    for (size_t i = 0; i < n; ++i)
        if (!hot[i]) sum += power[i], ++cnt;
    const double band = sum / cnt;
    std::vector<double> out(n, band);
    for (size_t i = 0; i < n; ++i)
        if (hot[i]) out[i] = std::max((samples * power[i] + NOISE_SHAPE_PRIOR * band) / (samples + NOISE_SHAPE_PRIOR), band);
    return out;
}

double doppler_corr(double dt, double spread_hz) {
    const double x = PI * (spread_hz / 2) * dt;
    return std::exp(-2 * (x * x));
}

double measure_spread(const Mat<cd>& hs, double n0_s) {
    if (hs.rows < 8) return DEFAULT_SPREAD_HZ;
    double pw = 0.0;
    for (const cd& x : hs.data) pw += sq_abs(x);
    const double p = pw / static_cast<double>(hs.data.size()) - n0_s;
    if (p <= 0) return DEFAULT_SPREAD_HZ;
    cd c = 0.0;
    for (size_t f = 1; f < hs.rows; ++f)
        for (size_t k = 0; k < hs.cols; ++k) c += hs[f][k] * std::conj(hs[f - 1][k]);
    const double rho = std::clamp(std::abs(c / static_cast<double>((hs.rows - 1) * hs.cols)) / p, 1e-3, 0.9999);
    const double sigma = std::sqrt(-std::log(rho) / 2) / (PI * FRAME_S);
    return std::clamp(2 * sigma, 0.02, 4.0);
}

double filter_spread(const Mat<cd>& hs, double n0_s, double measured) {
    const int n_p = static_cast<int>(hs.rows), nc = static_cast<int>(hs.cols);
    if (!LOO_SPREAD || n_p < LOO_MIN_PILOTS) return measured;
    double pw = 0.0;
    for (const cd& x : hs.data) pw += sq_abs(x);
    const double p = std::max(pw / static_cast<double>(hs.data.size()) - n0_s, 1e-12);
    std::array<double, SPREAD_GRID.size() + 1> cand{}, err{};
    std::copy(SPREAD_GRID.begin(), SPREAD_GRID.end(), cand.begin());
    cand.back() = measured;
    // K is real: [I | Re hs | Im hs] gives K^-1's diagonal and K^-1 hs from one real solve
    const int w = n_p + 2 * nc;
    std::vector<double> a, b;
    for (size_t i = 0; i < cand.size(); ++i) {
        a.assign(static_cast<size_t>(n_p * n_p), 0.0);
        b.assign(static_cast<size_t>(n_p * w), 0.0);
        for (int r = 0; r < n_p; ++r) {
            for (int c = 0; c < n_p; ++c)
                a[static_cast<size_t>(r * n_p + c)] = p * doppler_corr((r - c) * FRAME_S, cand[i]) + (r == c ? n0_s : 0.0);
            b[static_cast<size_t>(r * w + r)] = 1.0;
            for (int k = 0; k < nc; ++k) {
                b[static_cast<size_t>(r * w + n_p + k)] = hs[static_cast<size_t>(r)][k].real();
                b[static_cast<size_t>(r * w + n_p + nc + k)] = hs[static_cast<size_t>(r)][k].imag();
            }
        }
        linalg::lu_solve(a.data(), n_p, b.data(), w);
        double e = 0.0;
        for (int r = 0; r < n_p; ++r) {
            const double* row = &b[static_cast<size_t>(r * w)];
            double s = 0.0;
            for (int k = 0; k < nc; ++k) s += row[n_p + k] * row[n_p + k] + row[n_p + nc + k] * row[n_p + nc + k];
            e += s / (row[r] * row[r]);
        }
        err[i] = e / (static_cast<double>(n_p) * nc);
    }
    // the tolerance counts the error above the noise floor only (equalizer.py)
    const double emin = *std::min_element(err.begin(), err.end());
    const double lim = emin + LOO_TOL * std::max(emin - n0_s, 0.0);
    double best = 0.0;
    for (size_t i = 0; i < cand.size(); ++i)
        if (err[i] <= lim) best = std::max(best, cand[i]);
    return best;
}

Estimate estimate(const Mat<cd>& h_pilot, Support support, std::span<const double> bb, double n0_pre,
                  std::span<const double> n0_pre_k) {
    constexpr int S = config::SYMS_PER_FRAME - 1;
    const int n_p = static_cast<int>(h_pilot.rows), n_f = n_p - 1, nc = static_cast<int>(bb.size());
    if (n_p < 2) throw std::invalid_argument("estimate: need at least two pilots");
    const int slack = support_slack(h_pilot, support, bb, n0_pre);
    auto sm = freq_smooth(h_pilot, support, bb, slack);
    const Mat<cd>& hs = sm.hs;
    Estimate e;
    e.slack = slack;
    e.n_f = n_f;
    e.nc = nc;
    double n0 = sm.n0;
    if (std::isfinite(n0)) {
        std::vector<double> pk(static_cast<size_t>(nc), 0.0);
        for (int p = 0; p < n_p; ++p)
            for (int c = 0; c < nc; ++c) pk[static_cast<size_t>(c)] += sq_abs(h_pilot[static_cast<size_t>(p)][c] - hs[static_cast<size_t>(p)][c]);
        for (int c = 0; c < nc; ++c)
            pk[static_cast<size_t>(c)] = pk[static_cast<size_t>(c)] / n_p / std::max(sm.keep[static_cast<size_t>(c)], 1e-3);
        e.n0_k = per_carrier_noise(pk, n_p);
    } else if (static_cast<int>(n0_pre_k.size()) == nc) {
        e.n0_k = per_carrier_noise(n0_pre_k, PREAMBLE_DIFFS);
    }
    double n0_snr = snr_noise(h_pilot, hs, n0, sm.r, support, bb);
    if (!std::isfinite(n0)) n0 = n0_snr = n0_pre;
    if (!std::isfinite(n0)) throw std::invalid_argument("no noise estimate: pass n0_pre on a band this narrow");
    const double n0_s = n0 * sm.r / nc;
    const double spread = measure_spread(hs, n0_s);  // reported (a predictor input)
    const double fspread = filter_spread(hs, n0_s, spread);
    double pw = 0.0;
    for (const cd& x : hs.data) pw += sq_abs(x);
    const double p_sig = std::max(pw / static_cast<double>(hs.data.size()) - n0_s, 1e-12);

    e.h = Mat<cd>(static_cast<size_t>(n_f * S), static_cast<size_t>(nc));
    e.mse = Mat<double>(static_cast<size_t>(n_f * S), static_cast<size_t>(nc));
    std::vector<double> a, x, rdp, m_vec;
    int prev_rel = -1, prev_J = -1;
    for (int f = 0; f < n_f; ++f) {
        const int lo = std::max(0, std::min(f - TIME_TAPS + 1, n_p - 2 * TIME_TAPS));
        const int J = std::min(n_p, lo + 2 * TIME_TAPS) - lo;
        const int rel_f = f - lo;
        if (rel_f != prev_rel || J != prev_J) {
            prev_rel = rel_f;
            prev_J = J;
            a.assign(static_cast<size_t>(J * J), 0.0);
            for (int i = 0; i < J; ++i)
                for (int j = 0; j < J; ++j)
                    a[static_cast<size_t>(i * J + j)] =
                        p_sig * doppler_corr((i - j) * FRAME_S, fspread) + (i == j ? n0_s : 0.0);
            rdp.assign(static_cast<size_t>(S * J), 0.0);
            x.assign(static_cast<size_t>(J * S), 0.0);
            for (int s = 0; s < S; ++s) {
                const double t = rel_f * FRAME_S + (s + 1) / static_cast<double>(config::SYMS_PER_FRAME) * FRAME_S;
                for (int j = 0; j < J; ++j) {
                    const double v = p_sig * doppler_corr(t - j * FRAME_S, fspread);
                    rdp[static_cast<size_t>(s * J + j)] = v;
                    x[static_cast<size_t>(j * S + s)] = v;
                }
            }
            linalg::lu_solve(a.data(), J, x.data(), S);  // x[j, s] = W[s, j]
            m_vec.resize(static_cast<size_t>(S));
            for (int s = 0; s < S; ++s) {
                double m = 0.0;
                for (int j = 0; j < J; ++j) m += x[static_cast<size_t>(j * S + s)] * rdp[static_cast<size_t>(s * J + j)];
                m_vec[static_cast<size_t>(s)] = std::max(p_sig - m, 0.0);
            }
        }
        for (int s = 0; s < S; ++s) {
            auto* hrow = e.h[static_cast<size_t>(f * S + s)];
            for (int j = 0; j < J; ++j) {
                const double wsj = x[static_cast<size_t>(j * S + s)];
                const cd* hp = hs[static_cast<size_t>(lo + j)];
                for (int c = 0; c < nc; ++c) hrow[c] += wsj * hp[c];
            }
            std::fill_n(e.mse[static_cast<size_t>(f * S + s)], nc, m_vec[static_cast<size_t>(s)]);
        }
    }
    if (e.n0_k.empty() || !PER_CARRIER_NOISE) e.n0_k.assign(static_cast<size_t>(nc), n0);
    e.n0 = n0;
    e.n0_snr = n0_snr;
    e.p_sig = p_sig;
    e.spread_hz = spread;
    e.filter_spread_hz = fspread;
    return e;
}

Mat<cd> time_shift_phase(std::span<const double> shift, std::span<const double> bb) {
    Mat<cd> out(shift.size(), bb.size());
    for (size_t i = 0; i < shift.size(); ++i)
        for (size_t k = 0; k < bb.size(); ++k) out[i][k] = phasor(shift[i] * bb[k]);
    return out;
}

namespace {

// Unit-prior Doppler eigenbasis for refine()'s low-rank time pass, cached by (rel_0.1us, spread) across DD passes.
struct DopplerBasis {
    std::vector<double> lam, u;  // (Js), (Js, Js) row-major
};

std::shared_ptr<const DopplerBasis> doppler_eigen_cached(const std::vector<double>& rel,
                                                         const std::vector<std::int64_t>& rel_q, double spread) {
    using Key = std::pair<std::vector<std::int64_t>, double>;
    using Node = std::pair<Key, std::shared_ptr<const DopplerBasis>>;
    constexpr size_t MAX_ENTRIES = 32;
    static std::mutex mu;
    static std::list<Node> lru;
    static std::map<Key, std::list<Node>::iterator> cache;
    Key key{rel_q, spread};
    {
        std::lock_guard lk(mu);
        if (auto it = cache.find(key); it != cache.end()) {
            lru.splice(lru.begin(), lru, it->second);
            return it->second->second;
        }
    }
    const size_t Js = rel.size();
    auto b = std::make_shared<DopplerBasis>();
    b->lam.resize(Js);
    b->u.resize(Js * Js);
    std::vector<cd> a(Js * Js), v;
    for (size_t i = 0; i < Js; ++i)
        for (size_t j = 0; j < Js; ++j) a[i * Js + j] = doppler_corr(rel[i] - rel[j], spread);
    const auto lam = linalg::hermitian_eigen(a, v, static_cast<int>(Js));
    std::vector<size_t> ord(Js);
    std::iota(ord.begin(), ord.end(), size_t{0});
    std::stable_sort(ord.begin(), ord.end(), [&](size_t x, size_t y) { return lam[x] > lam[y]; });
    for (size_t k = 0; k < Js; ++k) {
        b->lam[k] = lam[ord[k]];
        for (size_t i = 0; i < Js; ++i) b->u[i * Js + k] = v[i * Js + ord[k]].real();
    }
    std::lock_guard lk(mu);
    if (auto it = cache.find(key); it != cache.end()) {
        lru.splice(lru.begin(), lru, it->second);
        return it->second->second;
    }
    while (cache.size() >= MAX_ENTRIES && !lru.empty()) {
        cache.erase(lru.back().first);
        lru.pop_back();
    }
    lru.emplace_front(std::move(key), std::move(b));
    cache.emplace(lru.front().first, lru.begin());
    return lru.front().second;
}

// Accumulate U^T D^-1 U (lower triangle) and U^T D^-1 v across nc carriers for one observation u.
DATA2G_SIMD_CLONES void accum_lowrank_row(const double* __restrict uu, const double* __restrict d0,
                                          const double* __restrict d1, const double* __restrict d2, size_t r, size_t nc,
                                          double* __restrict mall, double* __restrict qall) {
    for (size_t k = 0, kl = 0; k < r; ++k) {
        const double uk = uu[k];
        for (size_t l = 0; l <= k; ++l, ++kl) {
            const double a = uk * uu[l];
            double* __restrict mc = mall + kl * nc;
            for (size_t c = 0; c < nc; ++c) mc[c] += a * d0[c];
        }
        double* __restrict qr = qall + (2 * k) * nc;
        double* __restrict qi = qall + (2 * k + 1) * nc;
        for (size_t c = 0; c < nc; ++c) {
            qr[c] += uk * d1[c];
            qi[c] += uk * d2[c];
        }
    }
}

}  // namespace

std::pair<Mat<cd>, Mat<double>> refine(const Mat<cd>& h_pilot, std::span<const double> t_pilot, const Mat<cd>& z,
                                       const Mat<double>& w, const Mat<double>& t_rows, Support support,
                                       double p_sig, double spread, double n0, std::span<const double> bb,
                                       int slack) {
    const size_t nc = bb.size(), F = t_rows.rows, S = t_rows.cols, P = h_pilot.rows;
    if (h_pilot.cols != nc || z.cols != nc || w.cols != nc || z.rows != F * S || w.rows != F * S || t_pilot.size() != P)
        throw std::invalid_argument("refine: shapes disagree");
    const auto basis = support_basis(bb, support.first, support.second, slack);
    const Mat<cd> hs_p = project(h_pilot, *basis);
    std::vector<cd> rf = gram(bb, support.first, support.second, slack);
    const double scale = p_sig / (support.second - support.first + 2 * slack + 1);
    for (cd& x : rf) x = scale * x;
    auto Rf = [&](size_t r, size_t c) { return rf[r * nc + c]; };

    // Observations: the smoothed pilots, then each data row with anything
    // known, LMMSE-smoothed across carriers from its known ones.
    std::vector<double> times(t_pilot.begin(), t_pilot.end());
    Mat<cd> vals(P, nc);
    Mat<double> var(P, nc, n0 * basis->r / static_cast<double>(nc));
    vals.data = hs_p.data;
    // Rows are independent: one pool task each, gathered in row order after.
    struct RowObs {
        std::vector<cd> v;  // empty: nothing known in the row
        std::vector<double> var;
    };
    std::vector<RowObs> row_obs(F * S);
    pool::parallel_for(F * S, [&](size_t i) {
        cancel::check();
        thread_local std::vector<size_t> known;
        thread_local std::vector<cd> a, x;
        known.clear();
        for (size_t c = 0; c < nc; ++c)
            if (w[i][c] > 0) known.push_back(c);
        if (known.empty()) return;
        const size_t K = known.size(), nx = nc + 1;
        // S = Rf[k, k] + diag(1 / w), x = [Rf[k, :] | z[k]]
        a.assign(K * K, cd(0.0));
        x.assign(K * nx, cd(0.0));
        for (size_t u = 0; u < K; ++u) {
            for (size_t v = 0; v < K; ++v) a[u * K + v] = Rf(known[u], known[v]);
            a[u * K + u] += 1 / w[i][known[u]];
            for (size_t c = 0; c < nc; ++c) x[u * nx + c] = Rf(known[u], c);
            x[u * nx + nc] = z[i][known[u]];
        }
        std::vector<cd> vrow(nc, cd(0.0));
        std::vector<double> varrow(nc, 0.0);
        // Python's G = solve(S, Rf[k]).conj().T. S is Hermitian positive
        // definite, so with S = L L^H and Y = L^-1 x: vals = Y[:, :nc]^H Y[:, nc]
        // and G Rf[k, c] = |Y[:, c]|^2, forward solves only (2.5x faster).
        if (linalg::cholesky(a.data(), static_cast<int>(K))) {
            linalg::forward_solve(a.data(), static_cast<int>(K), x.data(), static_cast<int>(nx));
            // u outer, c inner: contiguous SIMD accumulation in exact u = 0..K-1 order (bit-exact)
            for (size_t u = 0; u < K; ++u) {
                const cd* yu = x.data() + u * nx;
                const double yzr = yu[nc].real(), yzi = yu[nc].imag();
                for (size_t c = 0; c < nc; ++c) {
                    const double yr = yu[c].real(), yi = yu[c].imag();
                    vrow[c] += cd(yr * yzr + yi * yzi, yr * yzi - yi * yzr);
                    varrow[c] += yr * yr + yi * yi;
                }
            }
            for (size_t c = 0; c < nc; ++c) varrow[c] = std::max(p_sig - varrow[c], 1e-9 * p_sig);
        } else {  // not numerically positive definite: LU, as numpy
            for (size_t u = 0; u < K; ++u) {
                for (size_t v = 0; v < K; ++v) a[u * K + v] = Rf(known[u], known[v]);
                a[u * K + u] += 1 / w[i][known[u]];
            }
            linalg::lu_solve(a.data(), static_cast<int>(K), x.data(), static_cast<int>(nx));  // G[c, u] = conj(x[u, c])
            for (size_t c = 0; c < nc; ++c) {
                cd hv = 0.0, m = 0.0;
                for (size_t u = 0; u < K; ++u) {
                    const cd g = std::conj(x[u * nx + c]);
                    hv += g * z[i][known[u]];
                    m += g * std::conj(Rf(c, known[u]));
                }
                vrow[c] = hv;
                varrow[c] = std::max(p_sig - m.real(), 1e-9 * p_sig);
            }
        }
        row_obs[i] = {std::move(vrow), std::move(varrow)};
    });
    for (size_t i = 0; i < F * S; ++i) {
        if (row_obs[i].v.empty()) continue;
        times.push_back(t_rows.data[i]);
        vals.data.insert(vals.data.end(), row_obs[i].v.begin(), row_obs[i].v.end());
        var.data.insert(var.data.end(), row_obs[i].var.begin(), row_obs[i].var.end());
    }
    vals.rows = var.rows = times.size();
    const size_t O = times.size();

    // Time: per frame, every observation within DD_TAPS frames of its middle.
    // Frames are independent: one pool task each.
    Mat<cd> h(F * S, nc);
    Mat<double> mse(F * S, nc);
    std::vector<std::vector<size_t>> obs_of(F);
    std::vector<double> mid_of(F);
    for (size_t f = 0; f < F; ++f) {
        // t_rows.mean(axis=1) bit for bit (a sequential sum: measured), since
        // an observation exactly DD_TAPS frames away sits on the boundary
        double mid = 0.0;
        for (size_t s = 0; s < S; ++s) mid += t_rows[f][s];
        mid /= static_cast<double>(S);
        mid_of[f] = mid;
        for (size_t o = 0; o < O; ++o)
            if (std::abs(times[o] - mid) <= DD_TAPS * FRAME_S) obs_of[f].push_back(o);
    }
    // The low-rank form (equalizer.refine): one basis for every window, the eigenpairs (largest first) of the
    // Doppler prior over the union of the windows' observation times less their frame's middle. A window holds
    // a subset of them (rows with nothing known, the burst's ends): its observations take their rows of U.
    std::map<std::int64_t, size_t> at;  // a time less the middle, in 0.1 us: its index in rel
    std::vector<double> rel;
    std::vector<std::int64_t> rel_q;
    std::vector<std::vector<size_t>> idx_of(F);
    for (size_t f = 0; f < F; ++f)
        for (size_t o : obs_of[f]) {
            const double t = times[o] - mid_of[f];
            const std::int64_t tq = std::llround(t * 1e7);
            const auto [it, fresh] = at.try_emplace(tq, rel.size());
            if (fresh) {
                rel.push_back(t);
                rel_q.push_back(tq);
            }
            idx_of[f].push_back(it->second);
        }
    const size_t Js = rel.size();
    std::vector<double> lam_s(Js);
    std::shared_ptr<const DopplerBasis> dbasis;
    if (Js) {
        dbasis = doppler_eigen_cached(rel, rel_q, spread);
        for (size_t k = 0; k < Js; ++k) lam_s[k] = p_sig * dbasis->lam[k];
    }
    const double* u_s = dbasis ? dbasis->u.data() : nullptr;
    pool::parallel_for(F, [&](size_t f) {
        cancel::check();
        const std::vector<size_t>& obs = obs_of[f];
        std::vector<double> rt, rdp, ar, xr, mm, xl, ub, psi, mall, qall, dinv, prior_s;
        const size_t J = obs.size();
        auto exact_prior = [&] {  // the exact solve's Rt and Rdp, made at its first carrier
            if (rt.size() == J * J && rdp.size() == S * J) return;
            rt.assign(J * J, 0.0);
            for (size_t u = 0; u < J; ++u)
                for (size_t v = 0; v < J; ++v) rt[u * J + v] = p_sig * doppler_corr(times[obs[u]] - times[obs[v]], spread);
            rdp.assign(S * J, 0.0);
            for (size_t s = 0; s < S; ++s)
                for (size_t u = 0; u < J; ++u) rdp[s * J + u] = p_sig * doppler_corr(t_rows[f][s] - times[obs[u]], spread);
        };
        // the kept rank: eigenvalues over DD_LOWRANK_TOL of the window's least observation variance; the low-rank
        // form only where it costs less than the exact solve
        size_t r = 0;
        if (J) {
            double least = INFINITY;
            for (size_t o : obs)
                for (size_t c = 0; c < nc; ++c) least = std::min(least, var[o][c]);
            while (r < Js && lam_s[r] > DD_LOWRANK_TOL * least) ++r;
            const double Jd = static_cast<double>(J), rd = static_cast<double>(r), Sd = static_cast<double>(S);
            if (Jd * rd * rd / 2 + rd * rd * rd / 6 + rd * rd * Sd >= Jd * Jd * Jd / 6 + Jd * Jd * (Sd + 2) / 2) r = 0;
        }
        const size_t W = S + 2, R2 = r * (r + 1) / 2;
        if (r) {
            // h(t) = psi(t) g, g ~ N(0, diag(lam)): psi(obs) = U's rows, psi(t) = k(t, rel) U / lam (Nystrom)
            ub.resize(J * r);
            for (size_t u = 0; u < J; ++u)
                for (size_t k = 0; k < r; ++k) ub[u * r + k] = u_s[idx_of[f][u] * Js + k];
            psi.assign(S * r, 0.0);
            for (size_t s = 0; s < S; ++s)
                for (size_t i = 0; i < Js; ++i) {
                    const double kt = p_sig * doppler_corr(t_rows[f][s] - mid_of[f] - rel[i], spread);
                    for (size_t k = 0; k < r; ++k) psi[s * r + k] += kt * u_s[i * Js + k];
                }
            for (size_t s = 0; s < S; ++s)
                for (size_t k = 0; k < r; ++k) psi[s * r + k] /= lam_s[k];
            prior_s.assign(S, 0.0);
            for (size_t s = 0; s < S; ++s)
                for (size_t k = 0; k < r; ++k) prior_s[s] += psi[s * r + k] * psi[s * r + k] * lam_s[k];
            // U^T D^-1 U (its lower triangle) and U^T D^-1 v, every carrier at once (the carriers innermost)
            mall.assign(R2 * nc, 0.0);
            qall.assign(2 * r * nc, 0.0);
            dinv.resize(3 * nc);
            for (size_t u = 0; u < J; ++u) {
                const double* vr = var[obs[u]];
                const cd* vv = vals[obs[u]];
                for (size_t c = 0; c < nc; ++c) {
                    dinv[c] = 1 / vr[c];
                    dinv[nc + c] = dinv[c] * vv[c].real();
                    dinv[2 * nc + c] = dinv[c] * vv[c].imag();
                }
                accum_lowrank_row(&ub[u * r], dinv.data(), dinv.data() + nc, dinv.data() + 2 * nc, r, nc, mall.data(),
                                  qall.data());
            }
        }
        for (size_t c = 0; c < nc; ++c) {
            if (r) {
                // with M = diag(1 / lam) + U^T D^-1 U = L L^T and Y = L^-1 [psi^T | U^T D^-1 Re v | U^T D^-1 Im v]:
                // h_s = Y_s . Y_v and mse_s = p_sig - psi_s lam psi_s^T + |Y_s|^2 (Woodbury: exact at full rank)
                mm.assign(r * r, 0.0);
                for (size_t k = 0, kl = 0; k < r; ++k)
                    for (size_t l = 0; l <= k; ++l, ++kl) mm[k * r + l] = mm[l * r + k] = mall[kl * nc + c];
                for (size_t k = 0; k < r; ++k) mm[k * r + k] += 1 / lam_s[k];
                if (linalg::cholesky(mm.data(), static_cast<int>(r))) {
                    xl.resize(r * W);
                    for (size_t k = 0; k < r; ++k) {
                        for (size_t s = 0; s < S; ++s) xl[k * W + s] = psi[s * r + k];
                        xl[k * W + S] = qall[(2 * k) * nc + c];
                        xl[k * W + S + 1] = qall[(2 * k + 1) * nc + c];
                    }
                    linalg::forward_solve(mm.data(), static_cast<int>(r), xl.data(), static_cast<int>(W));
                    for (size_t s = 0; s < S; ++s) {
                        double hr = 0.0, hi = 0.0, y2 = 0.0;
                        for (size_t k = 0; k < r; ++k) {
                            const double y = xl[k * W + s];
                            hr += y * xl[k * W + S];
                            hi += y * xl[k * W + S + 1];
                            y2 += y * y;
                        }
                        h[f * S + s][c] = cd(hr, hi);
                        mse[f * S + s][c] = std::max(p_sig - prior_s[s] + y2, 0.0);
                    }
                    continue;
                }
            }
            exact_prior();
            ar = rt;
            for (size_t u = 0; u < J; ++u) ar[u * J + u] += var[obs[u]][c];
            // A = rt + diag(var) is symmetric positive definite: with A = L L^T and Y = L^-1 [Rdp^T | Re v | Im v],
            // rdp_s^T A^-1 v = Y_s . Y_v and rdp_s^T A^-1 rdp_s = |Y_s|^2, forward solves only (the observation
            // pass's trick; LU, as numpy, only where A is not numerically positive definite).
            if (J && linalg::cholesky(ar.data(), static_cast<int>(J))) {
                const size_t W = S + 2;
                xr.resize(J * W);
                for (size_t u = 0; u < J; ++u) {
                    for (size_t s = 0; s < S; ++s) xr[u * W + s] = rdp[s * J + u];
                    xr[u * W + S] = vals[obs[u]][c].real();
                    xr[u * W + S + 1] = vals[obs[u]][c].imag();
                }
                linalg::forward_solve(ar.data(), static_cast<int>(J), xr.data(), static_cast<int>(W));
                for (size_t s = 0; s < S; ++s) {
                    double hr = 0.0, hi = 0.0, m = 0.0;
                    for (size_t u = 0; u < J; ++u) {
                        const double y = xr[u * W + s];
                        hr += y * xr[u * W + S];
                        hi += y * xr[u * W + S + 1];
                        m += y * y;
                    }
                    h[f * S + s][c] = cd(hr, hi);
                    mse[f * S + s][c] = std::max(p_sig - m, 0.0);
                }
                continue;
            }
            ar = rt;
            for (size_t u = 0; u < J; ++u) ar[u * J + u] += var[obs[u]][c];
            xr.resize(J * S);
            for (size_t u = 0; u < J; ++u)
                for (size_t s = 0; s < S; ++s) xr[u * S + s] = rdp[s * J + u];
            if (J) linalg::lu_solve(ar.data(), static_cast<int>(J), xr.data(), static_cast<int>(S));
            for (size_t s = 0; s < S; ++s) {
                cd hv = 0.0;
                double m = 0.0;
                for (size_t u = 0; u < J; ++u) {
                    hv += xr[u * S + s] * vals[obs[u]][c];
                    m += xr[u * S + s] * rdp[s * J + u];
                }
                h[f * S + s][c] = hv;
                mse[f * S + s][c] = std::max(p_sig - m, 0.0);
            }
        }
    });
    return {std::move(h), std::move(mse)};
}

}  // namespace data2g::equalizer
