#include "util/linalg.hpp"

#include <cmath>
#include <cstddef>

#include "util/simd.hpp"

namespace data2g::linalg {

namespace {
// Right-looking outer-product Cholesky kernels (SIMD-vectorizable, exact same m = 0..j-1
// subtraction order as left-looking -> bit-exact). No std::vector inside DATA2G_SIMD_CLONES.
DATA2G_SIMD_CLONES bool cholesky_cd_impl(double* __restrict a, double* __restrict cr, double* __restrict ci, int n) {
    const std::size_t un = static_cast<std::size_t>(n);
    for (std::size_t j = 0; j < un; ++j) {
        const double d = a[2 * (j * un + j)];
        if (!(d > 0.0)) return false;
        const double ljj = std::sqrt(d), inv = 1.0 / ljj;
        a[2 * (j * un + j)] = ljj;
        a[2 * (j * un + j) + 1] = 0.0;
        for (std::size_t i = j + 1; i < un; ++i) {
            cr[i] = (a[2 * (i * un + j)] *= inv);
            ci[i] = (a[2 * (i * un + j) + 1] *= inv);
        }
        for (std::size_t i = j + 1; i < un; ++i) {
            const double xr = cr[i], xi = ci[i];
            double* __restrict ri = a + 2 * i * un;
            for (std::size_t k = j + 1; k <= i; ++k) {
                ri[2 * k] -= xr * cr[k] + xi * ci[k];
                ri[2 * k + 1] -= xi * cr[k] - xr * ci[k];
            }
        }
    }
    return true;
}

DATA2G_SIMD_CLONES bool cholesky_d_impl(double* __restrict a, double* __restrict c, int n) {
    const std::size_t un = static_cast<std::size_t>(n);
    for (std::size_t j = 0; j < un; ++j) {
        const double d = a[j * un + j];
        if (!(d > 0.0)) return false;
        const double ljj = std::sqrt(d), inv = 1.0 / ljj;
        a[j * un + j] = ljj;
        for (std::size_t i = j + 1; i < un; ++i) c[i] = (a[i * un + j] *= inv);
        for (std::size_t i = j + 1; i < un; ++i) {
            const double x = c[i];
            double* __restrict ri = a + i * un;
            for (std::size_t k = j + 1; k <= i; ++k) ri[k] -= x * c[k];
        }
    }
    return true;
}

DATA2G_SIMD_CLONES void forward_solve_cd_impl(const double* __restrict l, int n, double* __restrict b, int nrhs) {
    const std::size_t un = static_cast<std::size_t>(n), m = static_cast<std::size_t>(nrhs);
    for (std::size_t i = 0; i < un; ++i) {
        double* __restrict bi = b + 2 * i * m;
        for (std::size_t j = 0; j < i; ++j) {
            const double lr = l[2 * (i * un + j)], li = l[2 * (i * un + j) + 1];
            const double* __restrict bj = b + 2 * j * m;
            for (std::size_t c = 0; c < m; ++c) {
                bi[2 * c] -= lr * bj[2 * c] - li * bj[2 * c + 1];
                bi[2 * c + 1] -= lr * bj[2 * c + 1] + li * bj[2 * c];
            }
        }
        const double inv = 1.0 / l[2 * (i * un + i)];
        for (std::size_t c = 0; c < 2 * m; ++c) bi[c] *= inv;
    }
}

DATA2G_SIMD_CLONES void forward_solve_d_impl(const double* __restrict l, int n, double* __restrict b, int nrhs) {
    const std::size_t un = static_cast<std::size_t>(n), m = static_cast<std::size_t>(nrhs);
    for (std::size_t i = 0; i < un; ++i) {
        double* __restrict bi = b + i * m;
        for (std::size_t j = 0; j < i; ++j) {
            const double lij = l[i * un + j];
            const double* __restrict bj = b + j * m;
            for (std::size_t c = 0; c < m; ++c) bi[c] -= lij * bj[c];
        }
        const double inv = 1.0 / l[i * un + i];
        for (std::size_t c = 0; c < m; ++c) bi[c] *= inv;
    }
}
}  // namespace

bool cholesky(cd* a, int n) {
    thread_local std::vector<double> cr, ci;
    if (static_cast<int>(cr.size()) < n) cr.resize(static_cast<std::size_t>(n)), ci.resize(static_cast<std::size_t>(n));
    return cholesky_cd_impl(reinterpret_cast<double*>(a), cr.data(), ci.data(), n);
}

void forward_solve(const cd* l, int n, cd* b, int nrhs) {
    forward_solve_cd_impl(reinterpret_cast<const double*>(l), n, reinterpret_cast<double*>(b), nrhs);
}

bool cholesky(double* a, int n) {
    thread_local std::vector<double> c;
    if (static_cast<int>(c.size()) < n) c.resize(static_cast<std::size_t>(n));
    return cholesky_d_impl(a, c.data(), n);
}

void forward_solve(const double* l, int n, double* b, int nrhs) {
    forward_solve_d_impl(l, n, b, nrhs);
}

// Cyclic Jacobi, after SSTVAE's real jacobi_eigen (native/core/modem/
// modem.cpp), made Hermitian: each rotation first turns a_pq real with a
// phase e on q, then is the real one. Only rows p and q are read (columns
// follow by symmetry), and V is kept transposed, so every loop is contiguous.
std::vector<double> hermitian_eigen(std::vector<cd>& a, std::vector<cd>& v, int n) {
    const auto N = static_cast<std::size_t>(n);
    auto row = [N](std::vector<cd>& m, int r) { return reinterpret_cast<double*>(m.data() + static_cast<std::size_t>(r) * N); };
    auto at = [N](std::vector<cd>& m, int r, int c) -> cd& {
        return m[static_cast<std::size_t>(r) * N + static_cast<std::size_t>(c)];
    };
    std::vector<cd> vt(N * N, cd(0.0));
    for (int i = 0; i < n; ++i) at(vt, i, i) = 1.0;
    double norm = 0.0;
    for (const cd& x : a) norm += std::norm(x);
    for (int sweep = 0; sweep < 100; ++sweep) {
        double off = 0.0;
        for (int p = 0; p < n; ++p)
            for (int q = p + 1; q < n; ++q) off += std::norm(at(a, p, q));
        if (off <= 1e-30 * norm) break;
        for (int p = 0; p < n; ++p) {
            for (int q = p + 1; q < n; ++q) {
                double* ap = row(a, p);
                double* aq = row(a, q);
                const double mag = std::hypot(ap[2 * q], ap[2 * q + 1]);
                if (mag == 0.0) continue;
                const double er = ap[2 * q] / mag, ei = ap[2 * q + 1] / mag;  // e = a_pq / |a_pq|
                const double theta = (aq[2 * q] - ap[2 * p]) / (2.0 * mag);
                const double t = (theta >= 0 ? 1.0 : -1.0) / (std::abs(theta) + std::sqrt(theta * theta + 1.0));
                const double c = 1.0 / std::sqrt(t * t + 1.0);
                const double s = t * c;
                const double app = ap[2 * p] - t * mag, aqq = aq[2 * q] + t * mag;
                // rows: a_pk' = c a_pk - s e a_qk, a_qk' = s a_pk + c e a_qk
                for (int k = 0; k < n; ++k) {
                    const double pr = ap[2 * k], pi = ap[2 * k + 1];
                    const double qr = er * aq[2 * k] - ei * aq[2 * k + 1], qi = er * aq[2 * k + 1] + ei * aq[2 * k];
                    ap[2 * k] = c * pr - s * qr;
                    ap[2 * k + 1] = c * pi - s * qi;
                    aq[2 * k] = s * pr + c * qr;
                    aq[2 * k + 1] = s * pi + c * qi;
                }
                for (int k = 0; k < n; ++k) {  // columns by symmetry: a_kp = conj(a_pk)
                    at(a, k, p) = cd(ap[2 * k], -ap[2 * k + 1]);
                    at(a, k, q) = cd(aq[2 * k], -aq[2 * k + 1]);
                }
                at(a, p, p) = app;
                at(a, q, q) = aqq;
                at(a, p, q) = at(a, q, p) = 0.0;
                // V's columns: v_kp' = c v_kp - s conj(e) v_kq, v_kq' = s v_kp + c conj(e) v_kq
                double* vp = row(vt, p);
                double* vq = row(vt, q);
                for (int k = 0; k < n; ++k) {
                    const double pr = vp[2 * k], pi = vp[2 * k + 1];
                    const double qr = er * vq[2 * k] + ei * vq[2 * k + 1], qi = er * vq[2 * k + 1] - ei * vq[2 * k];
                    vp[2 * k] = c * pr - s * qr;
                    vp[2 * k + 1] = c * pi - s * qi;
                    vq[2 * k] = s * pr + c * qr;
                    vq[2 * k + 1] = s * pi + c * qi;
                }
            }
        }
    }
    v.resize(N * N);
    for (int i = 0; i < n; ++i)
        for (int j = 0; j < n; ++j) at(v, i, j) = at(vt, j, i);
    std::vector<double> lam(N);
    for (int i = 0; i < n; ++i) lam[static_cast<std::size_t>(i)] = at(a, i, i).real();
    return lam;
}

}  // namespace data2g::linalg
