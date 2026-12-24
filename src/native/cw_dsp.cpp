// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#include "cw_dsp.h"

#include <algorithm>
#include <cmath>
#include <new>
#include <stdexcept>
#include <utility>
#include <vector>

#if defined(__SSE2__) || defined(_M_X64) || (defined(_M_IX86_FP) && _M_IX86_FP >= 2)
#include <emmintrin.h>
#define HT_CW_SSE2
#elif defined(_M_ARM64) && defined(_MSC_VER) && !defined(__clang__)
#include <arm64_neon.h>
#define HT_CW_NEON
#elif defined(__aarch64__)
#include <arm_neon.h>
#define HT_CW_NEON
#endif

namespace {
struct Cw {
  std::vector<double> coefficients, input, metrics;
  int window, hop, prepared = 0;
  Cw(const double* c, int probes, int w, int h)
      : coefficients(c, c + probes), window(w), hop(h) {}
};

#if defined(HT_CW_SSE2)
using Pair = __m128d;
Pair broadcast(double x) { return _mm_set1_pd(x); }
Pair load(const double* x) { return _mm_loadu_pd(x); }
void store(double* x, Pair v) { _mm_storeu_pd(x, v); }
Pair step(Pair x, Pair c, Pair s1, Pair s2) {
  return _mm_sub_pd(_mm_add_pd(x, _mm_mul_pd(c, s1)), s2);
}
#elif defined(HT_CW_NEON)
using Pair = float64x2_t;
Pair broadcast(double x) { return vdupq_n_f64(x); }
Pair load(const double* x) { return vld1q_f64(x); }
void store(double* x, Pair v) { vst1q_f64(x, v); }
Pair step(Pair x, Pair c, Pair s1, Pair s2) {
  return vsubq_f64(vaddq_f64(x, vmulq_f64(c, s1)), s2);
}
#endif

struct Peak {
  double power = 0.0;
  int index = -1;

  void consider(int p, double c, double s1, double s2) {
    const double value = s1 * s1 + s2 * s2 - c * s1 * s2;
    if (value > power) {
      power = value;
      index = p;
    }
  }
};

#if defined(HT_CW_SSE2) || defined(HT_CW_NEON)
template <size_t... I>
void analyzePairs(const double* samples, int window, const double* c,
                  int p, int probes, Peak& peak, std::index_sequence<I...>) {
  const auto coefficientPair = [&](size_t j) {
    const int first = p + static_cast<int>(2 * j);
    return first + 1 < probes ? load(c + first) : broadcast(c[first]);
  };
  const Pair coeff[] = {coefficientPair(I)...};
  Pair s1[sizeof...(I)] = {};
  Pair s2[sizeof...(I)] = {};
  // Unroll over independent pairs to keep coefficients and recurrence state
  // in registers throughout the sample loop.
  for (int i = 0; i < window; ++i) {
    const Pair x = broadcast(samples[i]);
    const auto advance = [&](size_t j) {
      const Pair next = step(x, coeff[j], s1[j], s2[j]);
      s2[j] = s1[j];
      s1[j] = next;
    };
    (advance(I), ...);
  }
  const auto reduce = [&](size_t j) {
    double a[2], b[2];
    store(a, s1[j]);
    store(b, s2[j]);
    const int first = p + static_cast<int>(2 * j);
    peak.consider(first, c[first], a[0], b[0]);
    if (first + 1 < probes) {
      peak.consider(first + 1, c[first + 1], a[1], b[1]);
    }
  };
  (reduce(I), ...);
}
#endif

void analyze(const Cw& state, const double* samples, double* result) {
  double energy = 0.0;
  for (int i = 0; i < state.window; ++i) {
    const double x = samples[i];
    energy += x * x;
  }

  Peak peak;
  // Fully silent windows still report timing metrics, but need no probes.
  // Check the samples as well: nonzero subnormals can have zero energy.
  if (energy != 0.0 || !std::all_of(samples, samples + state.window,
                                    [](double x) { return x == 0.0; })) {
    const auto* c = state.coefficients.data();
    const int probes = static_cast<int>(state.coefficients.size());
    int p = 0;
#if defined(HT_CW_SSE2) || defined(HT_CW_NEON)
    for (; p + 7 < probes; p += 8) {
      analyzePairs(samples, state.window, c, p, probes, peak,
                   std::make_index_sequence<4>{});
    }
    switch ((probes - p + 1) / 2) {
      case 4:
        analyzePairs(samples, state.window, c, p, probes, peak,
                     std::make_index_sequence<4>{});
        break;
      case 3:
        analyzePairs(samples, state.window, c, p, probes, peak,
                     std::make_index_sequence<3>{});
        break;
      case 2:
        analyzePairs(samples, state.window, c, p, probes, peak,
                     std::make_index_sequence<2>{});
        break;
      case 1:
        analyzePairs(samples, state.window, c, p, probes, peak,
                     std::make_index_sequence<1>{});
        break;
    }
#else
    for (; p < probes; ++p) {
      double s1 = 0.0, s2 = 0.0;
      for (int i = 0; i < state.window; ++i) {
        const double next = samples[i] + c[p] * s1 - s2;
        s2 = s1;
        s1 = next;
      }
      peak.consider(p, c[p], s1, s2);
    }
#endif
  }
  result[0] = energy;
  result[1] = peak.power;
  result[2] = peak.index;
}
}  // namespace

void* ht_cw_create(const double* coefficients, int32_t probes,
                   int32_t window, int32_t hop) {
  if (!coefficients || probes < 1 || probes > 4096 ||
      window < 1 || window > 1048576 || hop < 1 || hop > window) return nullptr;
  for (int i = 0; i < probes; ++i) {
    if (!std::isfinite(coefficients[i])) return nullptr;
  }
  try {
    return new Cw(coefficients, probes, window, hop);
  } catch (const std::bad_alloc&) {
    return nullptr;
  } catch (const std::length_error&) {
    return nullptr;
  }
}

void ht_cw_destroy(void* state) { delete static_cast<Cw*>(state); }

double* ht_cw_prepare(void* state, int32_t windows) {
  if (!state) return nullptr;
  auto& cw = *static_cast<Cw*>(state);
  cw.prepared = 0;
  if (windows < 1 || windows > 256) return nullptr;
  try {
    const size_t count = cw.window + static_cast<size_t>(windows - 1) * cw.hop;
    cw.input.resize(count);
    cw.metrics.resize(static_cast<size_t>(windows) * 3);
    cw.prepared = windows;
    return cw.input.data();
  } catch (const std::bad_alloc&) {
    return nullptr;
  } catch (const std::length_error&) {
    return nullptr;
  }
}

int32_t ht_cw_process(void* state, int32_t windows) {
  if (!state) return -1;
  auto& cw = *static_cast<Cw*>(state);
  if (windows < 1 || windows != cw.prepared) return -1;
  for (const double x : cw.input) {
    if (!std::isfinite(x)) return -2;
  }
  for (int w = 0; w < windows; ++w) {
    analyze(cw, cw.input.data() + static_cast<size_t>(w) * cw.hop,
            cw.metrics.data() + w * 3);
  }
  return 0;
}

const double* ht_cw_metrics(const void* state) {
  if (!state) return nullptr;
  const auto& cw = *static_cast<const Cw*>(state);
  return cw.prepared > 0 ? cw.metrics.data() : nullptr;
}
