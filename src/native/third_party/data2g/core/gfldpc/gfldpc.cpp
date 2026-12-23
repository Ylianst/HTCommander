#include "gfldpc/gfldpc.hpp"

#include <algorithm>
#include <cmath>
#include <stdexcept>

#include "util/simd.hpp"

namespace data2g::gfldpc {

namespace {

constexpr unsigned POLY[] = {0, 0, 0, 0b1011, 0b10011, 0b100101};  // gfldpc.POLY by p
constexpr float FLOOR = 1e-20f;

// Unnormalized Walsh-Hadamard transform in place (Sylvester order: scipy.linalg.hadamard's).
// Compile-time Q (8, 16, 32) unrolls the butterfly stages into SIMD registers when inlined into
// the non-template DATA2G_SIMD_CLONES step functions below (Clang forbids target_clones on templates).
template <int Q>
inline void wht_q(double* __restrict a) {
    for (int h = 1; h < Q; h *= 2)
        for (int i = 0; i < Q; i += 2 * h)
            for (int j = i; j < i + h; ++j) {
                const double x = a[j], y = a[j + h];
                a[j] = x + y;
                a[j + h] = x - y;
            }
}

template <int Q>
inline void mul_norm_q(float* __restrict v, const float* __restrict w) {
    float mx = 0.0f;
    for (int a = 0; a < Q; ++a) {
        const float p = v[a] * w[a];
        v[a] = p;
        mx = p > mx ? p : mx;
    }
    const float k = mx > 0.0f ? 1.0f / mx : 1.0f;
    for (int a = 0; a < Q; ++a) {
        const float s = v[a] * k;
        v[a] = s > FLOOR ? s : FLOOR;
    }
}

template <int Q>
inline void mul_norm_into_q(const float* __restrict src, const float* __restrict w, float* __restrict dst) {
    float mx = 0.0f;
    for (int a = 0; a < Q; ++a) {
        const float p = src[a] * w[a];
        dst[a] = p;
        mx = p > mx ? p : mx;
    }
    const float k = mx > 0.0f ? 1.0f / mx : 1.0f;
    for (int a = 0; a < Q; ++a) {
        const float s = dst[a] * k;
        dst[a] = s > FLOOR ? s : FLOOR;
    }
}

template <int Q>
inline void v2c_msg_q(const float* __restrict fwd_j, const float* __restrict tmp, float* __restrict m) {
    float s = 0.0f;
    for (int a = 0; a < Q; ++a) {
        const float p = fwd_j[a] * tmp[a];
        m[a] = p;
        s += p;
    }
    const float k = 1.0f / s;
    for (int a = 0; a < Q; ++a) m[a] *= k;
}

template <int Q>
inline void cvec_mul(const double* __restrict a, const double* __restrict b, double* __restrict out) {
    for (int i = 0; i < Q; ++i) out[i] = a[i] * b[i];
}

template <int Q>
inline void cvec_mul_inplace(double* __restrict a, const double* __restrict b) {
    for (int i = 0; i < Q; ++i) a[i] *= b[i];
}

template <int Q, bool HasLeaf>
inline void var_step_impl(int n, const int* col_ptr, const int* col_edges, const std::uint8_t* var_is_leaf,
                          const float* __restrict ch, const float* __restrict c2v, float* __restrict v2c,
                          float* __restrict fwd, std::uint8_t* __restrict hard, float* __restrict last_post,
                          bool need_v2c) {
    for (int v = 0; v < n; ++v) {
        if constexpr (HasLeaf) {
            if (var_is_leaf[v]) continue;
        }
        const int* es = col_edges + col_ptr[v];
        const int d = col_ptr[v + 1] - col_ptr[v];
        for (int a = 0; a < Q; ++a) fwd[a] = ch[v * Q + a];  // fwd[j]: ch times the first j edges'
        for (int j = 0; j < d; ++j)
            mul_norm_into_q<Q>(&fwd[j * Q], &c2v[es[j] * Q], &fwd[(j + 1) * Q]);
        const float* post = &fwd[d * Q];
        int best = 0;
        float best_v = post[0];
        for (int a = 1; a < Q; ++a) {
            if (post[a] > best_v) {
                best_v = post[a];
                best = a;
            }
        }
        hard[v] = static_cast<std::uint8_t>(best);
        if (last_post) {
            for (int a = 0; a < Q; ++a) last_post[v * Q + a] = post[a];
        }
        if (!need_v2c) continue;
        float tmp[Q];
        for (int a = 0; a < Q; ++a) tmp[a] = 1.0f;  // the product of the edges past j
        for (int j = d - 1; j >= 0; --j) {
            v2c_msg_q<Q>(&fwd[j * Q], tmp, &v2c[es[j] * Q]);
            if (j) mul_norm_q<Q>(tmp, &c2v[es[j] * Q]);
        }
    }
}

template <int Q>
inline void chk_finish_edge(const double* __restrict R, const std::uint8_t* __restrict mhv, float* __restrict m) {
    double mx = 0.0;
    for (int a = 0; a < Q; ++a) mx = R[a] > mx ? R[a] : mx;
    const double k = mx > 0.0 ? 1.0 / mx : 1.0;
    float scaled[Q];
    for (int a = 0; a < Q; ++a) {
        const float v = static_cast<float>(R[a] > 0.0 ? R[a] * k : 0.0);
        scaled[a] = v > FLOOR ? v : FLOOR;
    }
    for (int a = 0; a < Q; ++a) m[a] = scaled[mhv[a]];
}

template <int Q, bool HasLeaf>
inline void chk_step_impl(int m_rows, const int* row_ptr, const std::uint16_t* row_h_q,
                          const std::uint16_t* row_hinv_q, const int* row_leaf_idx, const std::uint8_t* mul,
                          const float* __restrict v2c, const double* __restrict W_leaf, float* __restrict c2v,
                          double* __restrict W, double* __restrict cf) {
    for (int r = 0; r < m_rows; ++r) {
        const int e0 = row_ptr[r], e1 = row_ptr[r + 1];
        const int deg = e1 - e0;
        if (deg == 0) continue;
        for (int d = 0; d < deg; ++d) {
            const int e = e0 + d;
            double* w = &W[d * Q];
            if constexpr (HasLeaf) {
                const int li = row_leaf_idx[e];
                if (li >= 0) {
                    const double* src = &W_leaf[li * Q];
                    for (int y = 0; y < Q; ++y) w[y] = src[y];
                    continue;
                }
            }
            const std::uint8_t* mhi = mul + row_hinv_q[e];
            const float* m = &v2c[e * Q];
            for (int y = 0; y < Q; ++y) w[y] = m[mhi[y]];  // P_y[y] = P_x[h^-1 y]
            wht_q<Q>(w);
        }
        // products of the others' transforms: forward (0..deg-2), then backward
        for (int a = 0; a < Q; ++a) cf[a] = W[a];
        for (int d = 1; d < deg - 1; ++d) cvec_mul<Q>(&cf[(d - 1) * Q], &W[d * Q], &cf[d * Q]);
        double ct[Q];
        for (int a = 0; a < Q; ++a) ct[a] = 1.0;  // the backward product past d
        for (int d = deg - 1; d >= 0; --d) {
            const int e = e0 + d;
            bool do_edge = true;
            if constexpr (HasLeaf) do_edge = row_leaf_idx[e] < 0;
            if (do_edge) {
                double R[Q];
                if (d) cvec_mul<Q>(&cf[(d - 1) * Q], ct, R);
                else {
                    for (int a = 0; a < Q; ++a) R[a] = ct[a];
                }
                wht_q<Q>(R);
                chk_finish_edge<Q>(R, mul + row_h_q[e], &c2v[e * Q]);
            }
            if (d > 0) cvec_mul_inplace<Q>(ct, &W[d * Q]);
        }
    }
}

template <int Q>
inline void leaf_finish_impl(const int* leaf_rows, int n_leaf_rows, const int* row_ptr, const int* row_var,
                             const std::uint16_t* row_h_q, const std::uint16_t* row_hinv_q, const int* row_leaf_idx,
                             const std::uint8_t* mul, const float* __restrict ch, const float* __restrict v2c,
                             const double* __restrict W_leaf, std::uint8_t* __restrict hard,
                             float* __restrict last_post) {
    for (int ri = 0; ri < n_leaf_rows; ++ri) {
        const int r = leaf_rows[ri];
        const int e0 = row_ptr[r], e1 = row_ptr[r + 1];
        const int deg = e1 - e0;
        double W[32 * 16];  // deg <= dmax (<= 16), Q <= 32
        for (int d = 0; d < deg; ++d) {
            const int e = e0 + d;
            double* w = &W[d * Q];
            const int li = row_leaf_idx[e];
            if (li >= 0) {
                const double* src = &W_leaf[li * Q];
                for (int y = 0; y < Q; ++y) w[y] = src[y];
            } else {
                const std::uint8_t* mhi = mul + row_hinv_q[e];
                const float* m = &v2c[e * Q];
                for (int y = 0; y < Q; ++y) w[y] = m[mhi[y]];
                wht_q<Q>(w);
            }
        }
        for (int d = 0; d < deg; ++d) {
            const int e = e0 + d;
            if (row_leaf_idx[e] < 0) continue;
            double R[Q];
            for (int a = 0; a < Q; ++a) R[a] = 1.0;
            for (int j = 0; j < deg; ++j)
                if (j != d) cvec_mul_inplace<Q>(R, &W[j * Q]);
            wht_q<Q>(R);
            float msg[Q];
            chk_finish_edge<Q>(R, mul + row_h_q[e], msg);
            const int v = row_var[e];
            float post[Q];
            mul_norm_into_q<Q>(&ch[v * Q], msg, post);
            int best = 0;
            float best_v = post[0];
            for (int a = 1; a < Q; ++a) {
                if (post[a] > best_v) {
                    best_v = post[a];
                    best = a;
                }
            }
            hard[v] = static_cast<std::uint8_t>(best);
            if (last_post) {
                for (int a = 0; a < Q; ++a) last_post[v * Q + a] = post[a];
            }
        }
    }
}

#define DATA2G_GFLDPC_STEPS(Q)                                                                                        \
    DATA2G_SIMD_CLONES void var_step_##Q(int n, const int* col_ptr, const int* col_edges,                             \
                                         const std::uint8_t* var_is_leaf, const float* __restrict ch,                 \
                                         const float* __restrict c2v, float* __restrict v2c, float* __restrict fwd,   \
                                         std::uint8_t* __restrict hard, float* __restrict last_post, bool need_v2c,   \
                                         bool has_leaf) {                                                             \
        if (has_leaf)                                                                                                 \
            var_step_impl<Q, true>(n, col_ptr, col_edges, var_is_leaf, ch, c2v, v2c, fwd, hard, last_post, need_v2c); \
        else                                                                                                          \
            var_step_impl<Q, false>(n, col_ptr, col_edges, var_is_leaf, ch, c2v, v2c, fwd, hard, last_post, need_v2c);\
    }                                                                                                                 \
    DATA2G_SIMD_CLONES void chk_step_##Q(int m_rows, const int* row_ptr, const std::uint16_t* row_h_q,                \
                                         const std::uint16_t* row_hinv_q, const int* row_leaf_idx,                    \
                                         const std::uint8_t* mul, const float* __restrict v2c,                        \
                                         const double* __restrict W_leaf, float* __restrict c2v,                      \
                                         double* __restrict W, double* __restrict cf, bool has_leaf) {                \
        if (has_leaf)                                                                                                 \
            chk_step_impl<Q, true>(m_rows, row_ptr, row_h_q, row_hinv_q, row_leaf_idx, mul, v2c, W_leaf, c2v, W, cf); \
        else                                                                                                          \
            chk_step_impl<Q, false>(m_rows, row_ptr, row_h_q, row_hinv_q, row_leaf_idx, mul, v2c, W_leaf, c2v, W, cf);\
    }                                                                                                                 \
    DATA2G_SIMD_CLONES void leaf_finish_##Q(const int* leaf_rows, int n_leaf_rows, const int* row_ptr,                \
                                            const int* row_var, const std::uint16_t* row_h_q,                         \
                                            const std::uint16_t* row_hinv_q, const int* row_leaf_idx,                 \
                                            const std::uint8_t* mul, const float* __restrict ch,                      \
                                            const float* __restrict v2c, const double* __restrict W_leaf,             \
                                            std::uint8_t* __restrict hard, float* __restrict last_post) {             \
        leaf_finish_impl<Q>(leaf_rows, n_leaf_rows, row_ptr, row_var, row_h_q, row_hinv_q, row_leaf_idx, mul, ch,     \
                            v2c, W_leaf, hard, last_post);                                                            \
    }

DATA2G_GFLDPC_STEPS(8)
DATA2G_GFLDPC_STEPS(16)
DATA2G_GFLDPC_STEPS(32)
#undef DATA2G_GFLDPC_STEPS

}  // namespace

GF::GF(int p_) : p(p_), q(1 << p_), mul(static_cast<std::size_t>(q * q), 0), inv(static_cast<std::size_t>(q), 0) {
    if (p < 3 || p > 5) throw std::invalid_argument("GF(2^p): p must be 3, 4 or 5");
    std::vector<int> exp(static_cast<std::size_t>(q - 1)), log(static_cast<std::size_t>(q), 0);
    unsigned x = 1;
    for (int i = 0; i < q - 1; ++i) {
        exp[i] = static_cast<int>(x);
        log[x] = i;
        x <<= 1;
        if (x & static_cast<unsigned>(q)) x ^= POLY[p];
    }
    for (int a = 1; a < q; ++a) {
        for (int b = 1; b < q; ++b) mul[a * q + b] = static_cast<std::uint8_t>(exp[(log[a] + log[b]) % (q - 1)]);
        inv[a] = static_cast<std::uint8_t>(exp[(q - 1 - log[a]) % (q - 1)]);
    }
}

Code::Code(int p_, int n_, int n0_, int dmax_, std::span<const std::int16_t> var_, std::span<const std::uint8_t> h_)
    : p(p_), q(1 << p_), n(n_), n0(n0_ ? n0_ : n_), m(static_cast<int>(var_.size()) / dmax_), dmax(dmax_),
      var(var_.begin(), var_.end()), h(h_.begin(), h_.end()), gf_(p_) {
    if (var_.size() != h_.size() || var_.size() % static_cast<std::size_t>(dmax_))
        throw std::invalid_argument("gfldpc::Code: var and h must be m * dmax");
    build();
}

Code::Code(const Code& c, int n_) : p(c.p), q(c.q), n(n_), n0(std::min(c.n0, n_)), m(0), dmax(0), gf_(c.p) {
    // the rows within n_, as gfldpc.cut: their slots up to the widest kept row's
    std::vector<int> keep;
    for (int r = 0; r < c.m; ++r) {
        int top = -1, w = 0;
        for (int d = 0; d < c.dmax; ++d) {
            const int v = c.var[r * c.dmax + d];
            if (v >= 0) top = std::max(top, v), ++w;
        }
        if (top < n_) {
            keep.push_back(r);
            dmax = std::max(dmax, w);
        }
    }
    m = static_cast<int>(keep.size());
    for (int r : keep)
        for (int d = 0; d < dmax; ++d) {
            var.push_back(c.var[r * c.dmax + d]);
            h.push_back(c.h[r * c.dmax + d]);
        }
    build();
}

Code Code::cut(int n_) const { return Code(*this, n_); }

void Code::build() {
    // core rows (all symbols < n0) and extension rows by their own symbol
    std::vector<int> core;
    ext_rows_.assign(static_cast<std::size_t>(n - n0), -1);
    for (int r = 0; r < m; ++r) {
        int top = -1;
        for (int d = 0; d < dmax; ++d) top = std::max(top, var[r * dmax + d]);
        if (top < n0) core.push_back(r);
        else if (ext_rows_[top - n0] < 0) ext_rows_[top - n0] = r;
        else throw std::invalid_argument("gfldpc::Code: two extension rows own one symbol");
    }
    for (int r : ext_rows_)
        if (r < 0) throw std::invalid_argument("gfldpc::Code: an extension symbol without its row");
    // the core's reduced row-echelon form, pivots from the last column (gfldpc.GFCode._echelon)
    const int mc = static_cast<int>(core.size());
    std::vector<std::uint8_t> H(static_cast<std::size_t>(mc * n0), 0);
    for (int i = 0; i < mc; ++i)
        for (int d = 0; d < dmax; ++d) {
            const int v = var[core[i] * dmax + d];
            if (v >= 0) H[i * n0 + v] ^= h[core[i] * dmax + d];
        }
    const auto* mul = gf_.mul.data();
    int r = 0;
    std::vector<std::uint8_t> is_piv(static_cast<std::size_t>(n0), 0);
    for (int col = n0 - 1; col >= 0 && r < mc; --col) {
        int pr = -1;
        for (int i = r; i < mc; ++i)
            if (H[i * n0 + col]) {
                pr = i;
                break;
            }
        if (pr < 0) continue;
        if (pr != r) std::swap_ranges(H.begin() + pr * n0, H.begin() + (pr + 1) * n0, H.begin() + r * n0);
        const int iv = gf_.inv[H[r * n0 + col]];
        for (int j = 0; j < n0; ++j) H[r * n0 + j] = mul[iv * q + H[r * n0 + j]];
        for (int i = 0; i < mc; ++i) {
            const int f = H[i * n0 + col];
            if (i == r || !f) continue;
            for (int j = 0; j < n0; ++j) H[i * n0 + j] ^= mul[f * q + H[r * n0 + j]];
        }
        parity_.push_back(col);
        is_piv[col] = 1;
        ++r;
    }
    for (int c = 0; c < n0; ++c)
        if (!is_piv[c]) info_.push_back(c);
    const std::size_t k = info_.size();
    a_.resize(static_cast<std::size_t>(r) * k);
    for (int i = 0; i < r; ++i)
        for (std::size_t j = 0; j < k; ++j) a_[i * k + j] = H[i * n0 + info_[j]];
}

Mat<std::uint8_t> Code::encode(const Mat<std::uint8_t>& u) const {
    const std::size_t k = info_.size();
    if (u.cols != k) throw std::invalid_argument("gfldpc::Code::encode: expected (B, k)");
    const auto* mul = gf_.mul.data();
    Mat<std::uint8_t> x(u.rows, static_cast<std::size_t>(n), 0);
    for (std::size_t b = 0; b < u.rows; ++b) {
        std::uint8_t* xb = x[b];
        for (std::size_t j = 0; j < k; ++j) xb[info_[j]] = u[b][j];
        for (std::size_t i = 0; i < parity_.size(); ++i) {
            unsigned acc = 0;
            for (std::size_t j = 0; j < k; ++j) acc ^= mul[a_[i * k + j] * q + u[b][j]];
            xb[parity_[i]] = static_cast<std::uint8_t>(acc);
        }
        for (int e = 0; e < n - n0; ++e) {  // each extension symbol from its row, in order
            const int row = ext_rows_[e], own = n0 + e;
            unsigned acc = 0, hs = 0;
            for (int d = 0; d < dmax; ++d) {
                const int v = var[row * dmax + d];
                if (v < 0) continue;
                if (v == own) hs = h[row * dmax + d];
                else acc ^= mul[h[row * dmax + d] * q + xb[v]];
            }
            xb[own] = mul[gf_.inv[hs] * q + acc];
        }
    }
    return x;
}

bool Code::syndrome_ok(const std::uint8_t* x) const {
    const auto* mul = gf_.mul.data();
    for (int r = 0; r < m; ++r) {
        unsigned acc = 0;
        for (int d = 0; d < dmax; ++d) {
            const int v = var[r * dmax + d];
            if (v >= 0) acc ^= mul[h[r * dmax + d] * q + x[v]];
        }
        if (acc) return false;
    }
    return true;
}

Decoder::Decoder(const Code& code) : code_(code) {
    const auto& gf = code.gf();
    std::vector<std::vector<int>> cols(static_cast<std::size_t>(code.n));
    row_ptr_.reserve(static_cast<std::size_t>(code.m + 1));
    row_ptr_.push_back(0);
    for (int r = 0; r < code.m; ++r) {
        for (int d = 0; d < code.dmax; ++d) {
            const int slot = r * code.dmax + d;
            const int v = code.var[slot];
            if (v < 0) continue;
            const int e = static_cast<int>(row_var_.size());
            row_var_.push_back(v);
            row_h_q_.push_back(static_cast<std::uint16_t>(code.h[slot] * code.q));
            row_hinv_q_.push_back(static_cast<std::uint16_t>(gf.inv[code.h[slot]] * code.q));
            cols[static_cast<std::size_t>(v)].push_back(e);
        }
        row_ptr_.push_back(static_cast<int>(row_var_.size()));
    }
    num_edges_ = static_cast<int>(row_var_.size());
    col_ptr_.reserve(static_cast<std::size_t>(code.n + 1));
    col_ptr_.push_back(0);
    var_is_leaf_.assign(static_cast<std::size_t>(code.n), 0);
    for (int v = 0; v < code.n; ++v) {
        const auto& c = cols[static_cast<std::size_t>(v)];
        max_col_deg_ = std::max(max_col_deg_, static_cast<int>(c.size()));
        if (v >= code.n0 && c.size() == 1) var_is_leaf_[static_cast<std::size_t>(v)] = 1;
        col_edges_.insert(col_edges_.end(), c.begin(), c.end());
        col_ptr_.push_back(static_cast<int>(col_edges_.size()));
    }
    row_leaf_idx_.assign(static_cast<std::size_t>(num_edges_), -1);
    for (int r = 0; r < code.m; ++r) {
        bool has_leaf = false;
        for (int e = row_ptr_[r]; e < row_ptr_[r + 1]; ++e) {
            if (var_is_leaf_[static_cast<std::size_t>(row_var_[e])]) {
                row_leaf_idx_[e] = num_leaf_++;
                has_leaf = true;
            }
        }
        (has_leaf ? leaf_rows_ : core_rows_).push_back(r);
    }
}

namespace {

struct Scratch {
    std::vector<float> ch, c2v, v2c, v2c_next, fwd, last_post;
    std::vector<double> W, cf, W_leaf;
};

template <int Q>
Decoded decode_q(const Code& c, int num_edges, int max_col_deg, int num_leaf, const std::vector<int>& col_ptr,
                 const std::vector<int>& col_edges, const std::vector<int>& row_ptr, const std::vector<int>& row_var,
                 const std::vector<std::uint16_t>& row_h_q, const std::vector<std::uint16_t>& row_hinv_q,
                 const std::vector<int>& row_leaf_idx, const std::vector<std::uint8_t>& var_is_leaf,
                 const std::vector<int>& core_rows, const std::vector<int>& leaf_rows, const Mat<float>& ll, int iters,
                 bool posterior) {
    const int n = c.n, D = c.dmax;
    const auto* mul = c.gf().mul.data();
    Decoded out{Mat<std::uint8_t>(ll.rows, static_cast<std::size_t>(n)), std::vector<std::uint8_t>(ll.rows, 0),
                posterior ? Mat<float>(ll.rows, static_cast<std::size_t>(n * Q)) : Mat<float>()};
    const std::size_t E = static_cast<std::size_t>(num_edges);
    thread_local Scratch sc;
    const bool has_leaf = num_leaf > 0;
    sc.ch.resize(static_cast<std::size_t>(n * Q));
    sc.c2v.resize(E * Q);
    sc.v2c.resize(E * Q);
    if (has_leaf) sc.v2c_next.resize(E * Q);
    sc.fwd.resize(static_cast<std::size_t>((std::max(D, max_col_deg) + 1) * Q));
    if (posterior) sc.last_post.resize(static_cast<std::size_t>(n * Q));
    sc.W.resize(static_cast<std::size_t>(D * Q));
    sc.cf.resize(static_cast<std::size_t>(D * Q));
    sc.W_leaf.resize(static_cast<std::size_t>(num_leaf * Q));

    auto rows_ok = [&](const std::vector<int>& rows, const std::uint8_t* x) {
        for (int r : rows) {
            unsigned acc = 0;
            for (int e = row_ptr[r]; e < row_ptr[r + 1]; ++e) acc ^= mul[row_h_q[e] + x[row_var[e]]];
            if (acc) return false;
        }
        return true;
    };

    for (std::size_t b = 0; b < ll.rows; ++b) {
        std::uint8_t* hard = out.hard[b];
        for (int v = 0; v < n; ++v) {  // exp(ll - its max), plus initial argmax for it == 0
            const float* l = ll[b] + v * Q;
            int best = 0;
            float mx = l[0];
            for (int a = 1; a < Q; ++a)
                if (l[a] > mx) mx = l[a], best = a;
            hard[v] = static_cast<std::uint8_t>(best);
            float* cv = &sc.ch[v * Q];
            for (int a = 0; a < Q; ++a) cv[a] = std::max(std::exp(l[a] - mx), FLOOR);
        }
        // it == 0: c2v == 1.0f, so post == ch identically (bit-exact)
        bool ok = rows_ok(core_rows, hard) && rows_ok(leaf_rows, hard);
        float* lp = posterior ? sc.last_post.data() : nullptr;
        if (ok || iters == 0) {
            if (posterior) std::copy_n(sc.ch.data(), static_cast<std::size_t>(n * Q), lp);
        } else {
            // Initialize v2c[e] = ch[v] / sum(ch[v]) once per variable, and precompute W_leaf for leaf edges.
            for (int v = 0; v < n; ++v) {
                const int e0 = col_ptr[v], e1 = col_ptr[v + 1];
                if (e0 == e1) continue;
                const float* cv = &sc.ch[v * Q];
                float s = 0.0f;
                for (int a = 0; a < Q; ++a) s += cv[a];
                const float k = 1.0f / s;
                float norm_v[Q];
                for (int a = 0; a < Q; ++a) norm_v[a] = cv[a] * k;
                if (var_is_leaf[v]) {
                    const int e = col_edges[e0];
                    const int li = row_leaf_idx[e];
                    double* wl = &sc.W_leaf[li * Q];
                    const std::uint8_t* mhi = mul + row_hinv_q[e];
                    for (int y = 0; y < Q; ++y) wl[y] = norm_v[mhi[y]];
                    wht_q<Q>(wl);
                } else {
                    for (int j = e0; j < e1; ++j) std::copy_n(norm_v, Q, &sc.v2c[col_edges[j] * Q]);
                }
            }
            for (int it = 1; it <= iters; ++it) {
                if constexpr (Q == 8)
                    chk_step_8(c.m, row_ptr.data(), row_h_q.data(), row_hinv_q.data(), row_leaf_idx.data(), mul,
                               sc.v2c.data(), sc.W_leaf.data(), sc.c2v.data(), sc.W.data(), sc.cf.data(), has_leaf);
                else if constexpr (Q == 16)
                    chk_step_16(c.m, row_ptr.data(), row_h_q.data(), row_hinv_q.data(), row_leaf_idx.data(), mul,
                                sc.v2c.data(), sc.W_leaf.data(), sc.c2v.data(), sc.W.data(), sc.cf.data(), has_leaf);
                else
                    chk_step_32(c.m, row_ptr.data(), row_h_q.data(), row_hinv_q.data(), row_leaf_idx.data(), mul,
                                sc.v2c.data(), sc.W_leaf.data(), sc.c2v.data(), sc.W.data(), sc.cf.data(), has_leaf);
                const bool need_v2c = it < iters;
                float* v2c_dst = has_leaf ? sc.v2c_next.data() : sc.v2c.data();
                if constexpr (Q == 8)
                    var_step_8(n, col_ptr.data(), col_edges.data(), var_is_leaf.data(), sc.ch.data(), sc.c2v.data(),
                               v2c_dst, sc.fwd.data(), hard, lp, need_v2c, has_leaf);
                else if constexpr (Q == 16)
                    var_step_16(n, col_ptr.data(), col_edges.data(), var_is_leaf.data(), sc.ch.data(), sc.c2v.data(),
                                v2c_dst, sc.fwd.data(), hard, lp, need_v2c, has_leaf);
                else
                    var_step_32(n, col_ptr.data(), col_edges.data(), var_is_leaf.data(), sc.ch.data(), sc.c2v.data(),
                                v2c_dst, sc.fwd.data(), hard, lp, need_v2c, has_leaf);
                const bool core_ok = rows_ok(core_rows, hard);
                if (core_ok || it == iters) {
                    if (has_leaf) {
                        if constexpr (Q == 8)
                            leaf_finish_8(leaf_rows.data(), static_cast<int>(leaf_rows.size()), row_ptr.data(),
                                          row_var.data(), row_h_q.data(), row_hinv_q.data(), row_leaf_idx.data(), mul,
                                          sc.ch.data(), sc.v2c.data(), sc.W_leaf.data(), hard, lp);
                        else if constexpr (Q == 16)
                            leaf_finish_16(leaf_rows.data(), static_cast<int>(leaf_rows.size()), row_ptr.data(),
                                           row_var.data(), row_h_q.data(), row_hinv_q.data(), row_leaf_idx.data(), mul,
                                           sc.ch.data(), sc.v2c.data(), sc.W_leaf.data(), hard, lp);
                        else
                            leaf_finish_32(leaf_rows.data(), static_cast<int>(leaf_rows.size()), row_ptr.data(),
                                           row_var.data(), row_h_q.data(), row_hinv_q.data(), row_leaf_idx.data(), mul,
                                           sc.ch.data(), sc.v2c.data(), sc.W_leaf.data(), hard, lp);
                    }
                    ok = core_ok && (!has_leaf || rows_ok(leaf_rows, hard));
                    if (ok) break;
                }
                if (has_leaf && need_v2c) sc.v2c.swap(sc.v2c_next);
            }
        }
        // Compute log posteriors once on exit rather than on every iteration.
        if (posterior) {
            for (int v = 0; v < n; ++v) {
                const float* post = &sc.last_post[v * Q];
                const float mx = post[hard[v]];
                float* op = out.post[b] + v * Q;
                for (int a = 0; a < Q; ++a) op[a] = std::log(post[a] / mx);
            }
        }
        out.ok[b] = ok;
    }
    return out;
}

}  // namespace

// The same belief propagation as gfldpc.Decoder (flooding, the check in the
// Walsh-Hadamard domain), on probabilities in place of log-probabilities: no
// exp or log in the loop, decisions alike.
Decoded Decoder::decode(const Mat<float>& ll, int iters, bool posterior) const {
    const Code& c = code_;
    if (ll.cols != static_cast<std::size_t>(c.n * c.q)) throw std::invalid_argument("gfldpc::Decoder: expected (B, n * q)");
    if (c.q == 8)
        return decode_q<8>(c, num_edges_, max_col_deg_, num_leaf_, col_ptr_, col_edges_, row_ptr_, row_var_, row_h_q_,
                           row_hinv_q_, row_leaf_idx_, var_is_leaf_, core_rows_, leaf_rows_, ll, iters, posterior);
    if (c.q == 16)
        return decode_q<16>(c, num_edges_, max_col_deg_, num_leaf_, col_ptr_, col_edges_, row_ptr_, row_var_, row_h_q_,
                            row_hinv_q_, row_leaf_idx_, var_is_leaf_, core_rows_, leaf_rows_, ll, iters, posterior);
    return decode_q<32>(c, num_edges_, max_col_deg_, num_leaf_, col_ptr_, col_edges_, row_ptr_, row_var_, row_h_q_,
                        row_hinv_q_, row_leaf_idx_, var_is_leaf_, core_rows_, leaf_rows_, ll, iters, posterior);
}

Mat<std::uint8_t> pack(const Mat<std::uint8_t>& bits, int p, int k) {
    Mat<std::uint8_t> out(bits.rows, static_cast<std::size_t>(k), 0);
    for (std::size_t b = 0; b < bits.rows; ++b)
        for (std::size_t i = 0; i < bits.cols && i < static_cast<std::size_t>(k * p); ++i)
            out[b][i / p] |= static_cast<std::uint8_t>((bits[b][i] & 1) << (p - 1 - static_cast<int>(i % p)));
    return out;
}

Mat<std::uint8_t> unpack(const Mat<std::uint8_t>& x, int p) {
    Mat<std::uint8_t> out(x.rows, x.cols * p);
    for (std::size_t b = 0; b < x.rows; ++b)
        for (std::size_t i = 0; i < x.cols * p; ++i) out[b][i] = (x[b][i / p] >> (p - 1 - static_cast<int>(i % p))) & 1;
    return out;
}

}  // namespace data2g::gfldpc
