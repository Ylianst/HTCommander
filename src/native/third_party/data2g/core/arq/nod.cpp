#include "arq/nod.hpp"

#include <algorithm>
#include <cmath>
#include <complex>
#include <numbers>
#include <numeric>

#include "config/config.hpp"
#include "dsp/dsp.hpp"
#include "dsp/fft.hpp"
#include "util/pool.hpp"

namespace data2g::arq::nod {

const cpm::Grid& grid() {
    static const cpm::Grid& g = *cpm::grid("c16r25");
    return g;
}

namespace {
std::uint64_t splitmix64(std::uint64_t& state) {
    std::uint64_t z = (state += 0x9E3779B97F4A7C15ULL);
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
    return z ^ (z >> 31);
}
}  // namespace

Family family(const FamilyKey& key) {
    std::uint64_t state = 0x5167ULL << 48 | (static_cast<std::uint64_t>(key[0]) & 0xFFFFFFFFULL) << 16 |
                          static_cast<std::uint64_t>(key[1] & 1) << 8 | static_cast<std::uint64_t>(key[2] & 7) << 4 |
                          static_cast<std::uint64_t>(key[3] & 7);
    Family f(M);
    for (int i = 0; i < M * L; i += 16) {
        const std::uint64_t z = splitmix64(state);
        for (int j = 0; j < 16; ++j) f[(i + j) / L][(i + j) % L] = static_cast<int>((z >> (4 * j)) & 15);
    }
    return f;
}

std::vector<double> waveform(std::span<const int, L> seq, int cap) {
    const cpm::Grid& g = grid();
    return cpm::bandpass(g, cpm::tones(g, seq, cpm::tx_filter(g, cap).glide), cap);
}

double thr(std::int64_t n_pos) { return THR + TAIL * std::log(std::max(1.0, static_cast<double>(n_pos) / THR_POS)); }
double sq_thr(std::int64_t n_pos) {
    return SQ_THR + SQ_TAIL * std::log(std::max(1.0, static_cast<double>(n_pos) / THR_POS));
}

namespace {
// The one meaning over t with the runner-up under it, or nullopt (nod._accept).
std::optional<int> accept(const std::array<double, M>& score, double t) {
    std::array<int, M> order;
    std::iota(order.begin(), order.end(), 0);
    std::stable_sort(order.begin(), order.end(), [&](int a, int b) { return score[a] > score[b]; });
    if (score[order[0]] < t || score[order[1]] >= t || order[0] >= N_MEANINGS) return std::nullopt;
    return order[0];
}
}  // namespace

std::optional<Detection> detect(std::span<const double> x, std::int64_t lo, std::int64_t hi, double cfo,
                                const Family& fam) {
    const cpm::Grid& g = grid();
    const std::int64_t T = g.T;
    const std::int64_t step = T / 4;
    const std::int64_t n_pos = std::max<std::int64_t>(0, (hi - lo) / T) + 1;
    const std::size_t rows = static_cast<std::size_t>(n_pos + L);
    const std::size_t m_tones = static_cast<std::size_t>(g.m);
    const std::size_t uT = static_cast<std::size_t>(T);

    // Mix x once over the union of all 4 quarter-symbol phases, re-anchoring every 64 samples.
    const std::size_t total_N = static_cast<std::size_t>(3 * step) + rows * uT;
    std::vector<dsp::cdouble> z_all(total_N);
    dsp::mix_reanchored(x, lo, total_N, g.f0 + cfo, config::FS, z_all.data());

    struct PhaseRes {
        Mat<dsp::cdouble> Z;
        Mat<double> E;
        std::array<double, M> best;
        std::array<std::int64_t, M> where_m{};
    };
    std::array<PhaseRes, 4> phases;
    pool::parallel_for(4, [&](std::size_t pi) {
        auto& pr = phases[pi];
        pr.best.fill(-INFINITY);
        std::vector<dsp::cdouble> F(rows * uT);
        dsp::fft_rows_into(&z_all[pi * static_cast<std::size_t>(step)], F.data(), rows, uT, true);
        pr.Z = Mat<dsp::cdouble>(rows, m_tones);
        pr.E = Mat<double>(rows, m_tones);
        for (std::size_t r = 0; r < rows; ++r) {
            const dsp::cdouble* src = &F[r * uT];
            dsp::cdouble* zdst = pr.Z[r];
            double* edst = pr.E[r];
            for (std::size_t b = 0; b < m_tones; ++b) {
                zdst[b] = src[b];
                edst[b] = std::norm(src[b]);
            }
        }
        const Mat<double> TL = cpm::tone_llr(g, pr.E);
        const std::int64_t p_off = static_cast<std::int64_t>(pi) * step;
        for (std::int64_t m = 0; m < n_pos; ++m) {
            const std::int64_t s0 = lo + p_off + m * T;
            if (s0 > hi) continue;
            for (int k = 0; k < M; ++k) {
                double sq = 0.0;
                for (int l = 0; l < L; ++l) sq += TL[static_cast<std::size_t>(m + l)][fam[k][l]];
                if (sq > pr.best[k]) pr.best[k] = sq, pr.where_m[k] = m;
            }
        }
    });

    std::array<double, M> best, coh;
    std::array<std::int64_t, M> where{};
    std::array<int, M> best_pi;
    std::array<std::int64_t, M> best_m{};
    best.fill(-INFINITY);
    coh.fill(-INFINITY);
    best_pi.fill(-1);
    for (int pi = 0; pi < 4; ++pi) {
        const auto& pr = phases[static_cast<std::size_t>(pi)];
        const std::int64_t p_off = static_cast<std::int64_t>(pi) * step;
        for (int k = 0; k < M; ++k) {
            if (pr.best[k] > best[k]) {
                best[k] = pr.best[k];
                best_pi[k] = pi;
                best_m[k] = pr.where_m[k];
                where[k] = lo + p_off + pr.where_m[k] * T;
            }
        }
    }

    std::array<int, M> order;
    std::iota(order.begin(), order.end(), 0);
    std::stable_sort(order.begin(), order.end(), [&](int a, int b) { return best[a] > best[b]; });
    for (int j = 0; j < TOPK; ++j) {
        const int k = order[j];
        Mat<dsp::cdouble> Z(L, m_tones);
        Mat<double> E(L, m_tones);
        if (best_pi[k] >= 0) {
            const auto& pr = phases[static_cast<std::size_t>(best_pi[k])];
            const std::size_t r0 = static_cast<std::size_t>(best_m[k]);
            std::copy_n(pr.Z[r0], static_cast<std::size_t>(L) * m_tones, Z.data.data());
            std::copy_n(pr.E[r0], static_cast<std::size_t>(L) * m_tones, E.data.data());
        } else {
            Z = cpm::bins(g, x, where[k], L, cfo);
            for (std::size_t i = 0; i < Z.data.size(); ++i) E.data[i] = std::norm(Z.data[i]);
        }
        const auto ll = cpm::coh_run_llr(g, Z, fam[k], cpm::noise_n0(E));
        coh[k] = std::accumulate(ll.begin(), ll.end(), 0.0);
    }
    const auto c = accept(coh, thr(n_pos)), q = accept(best, sq_thr(n_pos));
    if (c && q && *c != *q) return std::nullopt;  // the two scores name different meanings
    if (!c && !q) return std::nullopt;
    const int k = c ? *c : *q;
    return Detection{k, where[k], c ? coh[k] : best[k]};
}

Meaning meaning(int i) { return {i < 10, REPLY_STEPS[static_cast<std::size_t>((i % 10) / 2)], (i % 2) != 0}; }

std::optional<int> index(bool all, int step, bool dup) {
    const auto it = std::find(REPLY_STEPS.begin(), REPLY_STEPS.end(), step);
    if (it == REPLY_STEPS.end()) return std::nullopt;
    return (all ? 0 : 10) + static_cast<int>(it - REPLY_STEPS.begin()) * 2 + (dup ? 1 : 0);
}

std::string describe(int i) {
    const Meaning m = meaning(i);
    return std::string("('") + (m.all ? "all" : "unchanged") + "', " + std::to_string(m.step) + ", " +
           std::to_string(m.dup ? 1 : 0) + ")";
}

}  // namespace data2g::arq::nod
