// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
// Adapted from vardeFM 747c319, vardefm-fec/src/ldpc.rs and
// vardefm-dsp/src/prng.rs, with wire framing from vardefm-modem/src/lib.rs
// and vardefm-fec/src/{crc,lib}.rs. Copyright (c) 2026 The VardeFM contributors.
// Licensed under Apache 2.0 (one of upstream's MIT OR Apache-2.0 options).
#include "vardefm_dsp.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <limits>
#include <new>
#include <numeric>
#include <vector>

#if defined(_MSC_VER) && (defined(_M_X64) || defined(_M_ARM64))
#include <intrin.h>
#endif
#if defined(__SSE2__) || defined(_M_X64)
#include <emmintrin.h>
#define HT_VFM_SSE2
#elif defined(_M_ARM64) && defined(_MSC_VER) && !defined(__clang__)
#include <arm64_neon.h>
#define HT_VFM_NEON
#elif defined(__aarch64__)
#include <arm_neon.h>
#define HT_VFM_NEON
#endif

namespace {

constexpr int kMaxBits = 2400;
constexpr int kMaxWords = 24;
constexpr int kMaxIterations = 50;
constexpr float kLlrLimit = 40.0f;
constexpr float kOffset = 0.5f;

int invalid(const char* function) {
  std::fprintf(stderr, "%s: invalid native arguments\n", function);
  return -1;
}

int alloc_failed(const char* function) {
  std::fprintf(stderr, "%s: native allocation failed\n", function);
  return -2;
}

int code_length(int k) {
  switch (k) {
    case 96: return 400;
    case 1200:
    case 1600:
    case 1800:
    case 2000: return kMaxBits;
    default: return 0;
  }
}

bool valid_word_count(int k, int words) {
  return words >= 1 && words <= (k == 96 ? 1 : kMaxWords);
}

int take_lowest(uint64_t& bits) {
#if defined(_MSC_VER) && (defined(_M_X64) || defined(_M_ARM64))
  unsigned long index;
  _BitScanForward64(&index, bits);
#elif defined(__GNUC__) || defined(__clang__)
  const int index = __builtin_ctzll(bits);
#else
  int index = 0;
  while (((bits >> index) & 1) == 0) ++index;
#endif
  bits &= bits - 1;
  return static_cast<int>(index);
}

void set_bit(uint64_t* bits, int position) {
  bits[position / 64] |= uint64_t{1} << (position % 64);
}

uint32_t next_random(uint32_t& seed) {
  seed ^= seed << 13;
  seed ^= seed >> 17;
  seed ^= seed << 5;
  return seed;
}

using Neighbors = std::vector<std::vector<uint16_t>>;

Neighbors peg(int n, int k, uint32_t seed) {
  const int m = n - k;
  const int high = std::min((4 * k + 5 * m) / 20, k / 2);
  const int low_degree = std::max(3, (3 * m + 2 * k - 1) / (2 * k));
  const int width = (m + 63) / 64;
  std::vector<uint64_t> adjacency(m * width);
  auto row = [&](int check) { return adjacency.data() + check * width; };
  std::vector<uint64_t> valid(width, ~uint64_t{0});
  if (m % 64 != 0) valid.back() = (uint64_t{1} << (m % 64)) - 1;

  // Two checks are adjacent if they share a variable, including the
  // staircase parity variables present before adding any information edges.
  for (int c = 1; c < m; ++c) {
    set_bit(row(c), c - 1);
    set_bit(row(c - 1), c);
  }
  std::vector<int> degree(m, 2);
  degree[0] = 1;
  Neighbors info(m);
  std::vector<int> candidates;
  candidates.reserve(m);
  std::vector<uint64_t> seen(width), frontier(width), next(width);
  for (int bit = 0; bit < k; ++bit) {
    const int edges = bit < k - high ? low_degree : 8;
    std::array<int, 8> connected;
    for (int edge = 0; edge < edges; ++edge) {
      std::fill(seen.begin(), seen.end(), 0);
      for (int i = 0; i < edge; ++i) set_bit(seen.data(), connected[i]);
      frontier = seen;
      int count = edge;
      int frontier_size = edge;
      while (frontier_size != 0) {
        std::fill(next.begin(), next.end(), 0);
        if (m - count < frontier_size) {
          for (int i = 0; i < width; ++i) {
            uint64_t remaining = ~seen[i] & valid[i];
            while (remaining != 0) {
              const int b = take_lowest(remaining);
              const auto* neighbors = row(i * 64 + b);
              for (int w = 0; w < width; ++w) {
                if ((neighbors[w] & frontier[w]) != 0) {
                  next[i] |= uint64_t{1} << b;
                  break;
                }
              }
            }
          }
        } else {
          for (int i = 0; i < width; ++i) {
            uint64_t bits = frontier[i];
            while (bits != 0) {
              const auto* neighbors = row(i * 64 + take_lowest(bits));
              for (int w = 0; w < width; ++w) next[w] |= neighbors[w];
            }
          }
          for (int i = 0; i < width; ++i) next[i] &= ~seen[i];
        }
        frontier_size = 0;
        for (int i = 0; i < width; ++i) {
          seen[i] |= next[i];
          for (uint64_t bits = next[i]; bits != 0; bits &= bits - 1) ++frontier_size;
        }
        count += frontier_size;
        if (count == m) break;
        frontier.swap(next);
      }

      // Use unreachable checks if any, otherwise the most distant frontier.
      // Ascending order and the seeded tie break are part of the waveform.
      candidates.clear();
      int best = std::numeric_limits<int>::max();
      for (int i = 0; i < width; ++i) {
        uint64_t bits = count == m ? next[i] : ~seen[i] & valid[i];
        while (bits != 0) {
          const int c = i * 64 + take_lowest(bits);
          if (degree[c] < best) {
            best = degree[c];
            candidates.clear();
          }
          if (degree[c] == best) candidates.push_back(c);
        }
      }
      const int check = candidates[next_random(seed) % candidates.size()];
      for (int i = 0; i < edge; ++i) {
        set_bit(row(check), connected[i]);
        set_bit(row(connected[i]), check);
      }
      connected[edge] = check;
      info[check].push_back(static_cast<uint16_t>(bit));
      ++degree[check];
    }
  }
  return info;
}

struct Code {
  const int k;
  const int n;
  std::vector<uint16_t> starts;
  std::vector<uint16_t> vars;
  int max_degree = 0;

  explicit Code(int info_bits) : k(info_bits), n(code_length(k)) {
    const auto info = peg(n, k, k == 96 ? 0x1d9c1000u : 0x1d9c0000u + k);
    starts.push_back(0);
    for (int c = 0; c < n - k; ++c) {
      const auto& row = info[c];
      vars.insert(vars.end(), row.begin(), row.end());
      vars.push_back(static_cast<uint16_t>(k + c));
      if (c != 0) vars.push_back(static_cast<uint16_t>(k + c - 1));
      max_degree = std::max(max_degree, static_cast<int>(vars.size()) - starts.back());
      starts.push_back(static_cast<uint16_t>(vars.size()));
    }
  }

  uint64_t hash() const {
    uint64_t hash = 0xcbf29ce484222325ULL;
    for (const auto* values : {&starts, &vars}) {
      for (auto v : *values) hash = (hash ^ v) * 0x100000001b3ULL;
    }
    return hash;
  }

  void encode(const uint8_t* info, uint8_t* out) const {
    std::copy_n(info, k, out);
    uint8_t parity = 0;
    for (int c = 0; c < n - k; ++c) {
      const int end = starts[c + 1] - (c == 0 ? 1 : 2);
      for (int e = starts[c]; e < end; ++e) parity ^= info[vars[e]];
      out[k + c] = parity;
    }
  }

  bool check(const uint8_t* hard) const {
    for (int c = 0; c < n - k; ++c) {
      int parity = 0;
      for (int e = starts[c]; e < starts[c + 1]; ++e) parity ^= hard[vars[e]];
      if (parity != 0) return false;
    }
    return true;
  }
};

template <int K>
const Code& cached_code() {
  static const Code code(K);
  return code;
}

const Code& code_for(int k) {
  switch (k) {
    case 96: return cached_code<96>();
    case 1200: return cached_code<1200>();
    case 1600: return cached_code<1600>();
    case 1800: return cached_code<1800>();
    default: return cached_code<2000>();  // Validated by the ABI.
  }
}

struct Scalar {
  using Value = float;
  static constexpr int width = 1;
  static float splat(float x) { return x; }
  static float load(const float* p) { return *p; }
  static void store(float* p, float x) { *p = x; }
  static float add(float a, float b) { return a + b; }
  static float sub(float a, float b) { return a - b; }
  static float abs(float x) { return std::fabs(x); }
  static float negate(float x) { return -x; }
  static float nonnegative(float x) { return x > 0.0f ? x : 0.0f; }
  static bool equal(float a, float b) { return a == b; }
  static bool less(float a, float b) { return a < b; }
  static bool xor_mask(bool a, bool b) { return a != b; }
  static float select(bool mask, float a, float b) { return mask ? a : b; }
};

#if defined(HT_VFM_SSE2)
struct Simd {
  using Value = __m128;
  static constexpr int width = 4;
  static Value splat(float x) { return _mm_set1_ps(x); }
  static Value load(const float* p) { return _mm_loadu_ps(p); }
  static void store(float* p, Value x) { _mm_storeu_ps(p, x); }
  static Value add(Value a, Value b) { return _mm_add_ps(a, b); }
  static Value sub(Value a, Value b) { return _mm_sub_ps(a, b); }
  static Value abs(Value x) { return _mm_andnot_ps(splat(-0.0f), x); }
  static Value negate(Value x) { return _mm_xor_ps(x, splat(-0.0f)); }
  static Value nonnegative(Value x) { return _mm_max_ps(x, splat(0.0f)); }
  static Value equal(Value a, Value b) { return _mm_cmpeq_ps(a, b); }
  static Value less(Value a, Value b) { return _mm_cmplt_ps(a, b); }
  static Value xor_mask(Value a, Value b) { return _mm_xor_ps(a, b); }
  static Value select(Value mask, Value a, Value b) {
    return _mm_or_ps(_mm_and_ps(mask, a), _mm_andnot_ps(mask, b));
  }
};
#elif defined(HT_VFM_NEON)
struct Simd {
  using Value = float32x4_t;
  static constexpr int width = 4;
  static Value splat(float x) { return vdupq_n_f32(x); }
  static Value load(const float* p) { return vld1q_f32(p); }
  static void store(float* p, Value x) { vst1q_f32(p, x); }
  static Value add(Value a, Value b) { return vaddq_f32(a, b); }
  static Value sub(Value a, Value b) { return vsubq_f32(a, b); }
  static Value abs(Value x) { return vabsq_f32(x); }
  static Value negate(Value x) { return vnegq_f32(x); }
  static Value nonnegative(Value x) {
    const auto zero = splat(0.0f);
    return select(less(zero, x), x, zero);
  }
  static uint32x4_t equal(Value a, Value b) { return vceqq_f32(a, b); }
  static uint32x4_t less(Value a, Value b) { return vcltq_f32(a, b); }
  static uint32x4_t xor_mask(uint32x4_t a, uint32x4_t b) { return veorq_u32(a, b); }
  static Value select(uint32x4_t mask, Value a, Value b) { return vbslq_f32(mask, a, b); }
};
#else
using Simd = Scalar;
#endif

template <typename Ops>
void decode(const Code& graph, const float* llrs, int words, int max_iter,
            uint8_t* out, uint8_t* iterations) {
  constexpr int lanes = Ops::width;
  const auto zero = Ops::splat(0.0f);
  const auto inf = Ops::splat(std::numeric_limits<float>::infinity());
  const auto offset = Ops::splat(kOffset);
  std::vector<float> totals(graph.n * lanes);
  std::vector<float> messages(graph.vars.size() * lanes);
  std::vector<float> q(graph.max_degree * lanes);
  std::array<std::array<uint8_t, kMaxBits>, lanes> hard;

  for (int first = 0; first < words; first += lanes) {
    const int live = std::min(words - first, lanes);
    int pending = live;
    std::fill(messages.begin(), messages.end(), 0.0f);
    for (int bit = 0; bit < graph.n; ++bit) {
      for (int lane = 0; lane < lanes; ++lane) {
        totals[bit * lanes + lane] = lane < live
            ? std::clamp(llrs[(first + lane) * graph.n + bit], -kLlrLimit, kLlrLimit)
            : 0.0f;
      }
    }
    for (int iter = 1; pending != 0 && iter <= max_iter; ++iter) {
      for (int check = 0; check < graph.n - graph.k; ++check) {
        const int start = graph.starts[check], end = graph.starts[check + 1];
        auto min1 = inf, min2 = inf, first_min = zero;
        auto neg = Ops::less(zero, zero);
        for (int e = start; e < end; ++e) {
          const auto v = Ops::sub(Ops::load(&totals[graph.vars[e] * lanes]),
                                  Ops::load(&messages[e * lanes]));
          const auto mag = Ops::abs(v);
          const auto smaller = Ops::less(mag, min1);
          min2 = Ops::select(smaller, min1, Ops::select(Ops::less(mag, min2), mag, min2));
          min1 = Ops::select(smaller, mag, min1);
          first_min = Ops::select(smaller, Ops::splat(static_cast<float>(e - start)), first_min);
          neg = Ops::xor_mask(neg, Ops::less(v, zero));
          Ops::store(&q[(e - start) * lanes], v);
        }
        for (int e = start; e < end; ++e) {
          const auto is_min = Ops::equal(first_min, Ops::splat(static_cast<float>(e - start)));
          const auto mag = Ops::nonnegative(Ops::sub(Ops::select(is_min, min2, min1), offset));
          const auto v = Ops::load(&q[(e - start) * lanes]);
          const auto sign = Ops::xor_mask(neg, Ops::less(v, zero));
          const auto message = Ops::select(sign, Ops::negate(mag), mag);
          Ops::store(&messages[e * lanes], message);
          Ops::store(&totals[graph.vars[e] * lanes], Ops::add(v, message));
        }
      }
      // Completed lanes can keep doing arithmetic without affecting their
      // neighbors, but their saved decisions and iteration counts are final.
      for (int lane = 0; lane < live; ++lane) {
        if (iterations[first + lane] != 0) continue;
        auto& bits = hard[lane];
        for (int i = 0; i < graph.n; ++i) bits[i] = totals[i * lanes + lane] < 0.0f;
        if (graph.check(bits.data())) {
          std::copy_n(bits.data(), graph.k, out + (first + lane) * graph.k);
          iterations[first + lane] = static_cast<uint8_t>(iter);
          --pending;
        }
      }
    }
  }
}

uint16_t crc16(const uint8_t* bytes, int count) {
  uint16_t crc = 0xffff;
  for (int i = 0; i < count; ++i) {
    crc ^= static_cast<uint16_t>(bytes[i] << 8);
    for (int bit = 0; bit < 8; ++bit) {
      crc = static_cast<uint16_t>((crc << 1) ^ ((crc & 0x8000) ? 0x1021 : 0));
    }
  }
  return crc;
}

uint32_t crc32(const uint8_t* bytes, int count) {
  uint32_t crc = 0xffffffffu;
  for (int i = 0; i < count; ++i) {
    crc ^= bytes[i];
    for (int bit = 0; bit < 8; ++bit) {
      crc = (crc >> 1) ^ ((crc & 1) ? 0xedb88320u : 0);
    }
  }
  return ~crc;
}

bool valid_header(const uint8_t* bytes) {
  const int level = (bytes[1] >> 2) & 7;
  const int words = ((bytes[1] & 3) << 3) | (bytes[2] >> 5);
  const int request = (bytes[2] >> 2) & 7;
  return level < 7 && words <= kMaxWords && request < 7 &&
      crc16(bytes, 10) == ((bytes[10] << 8) | bytes[11]);
}

std::vector<uint16_t> permutation(int size, uint32_t seed) {
  std::vector<uint16_t> slots(size);
  std::iota(slots.begin(), slots.end(), uint16_t{0});
  for (int i = size - 1; i > 0; --i) {
    std::swap(slots[i], slots[next_random(seed) % (i + 1)]);
  }
  return slots;
}

uint32_t scramble_seed(int k, int word) {
  return k == 96 ? 0x5c4affffu : 0x5c4a0000u + word;
}

int word_bytes(int k) {
  return k == 96 ? 12 : k / 8 - 4;
}

}  // namespace

int32_t ht_vfm_simd_width() { return Simd::width; }

int32_t ht_vfm_code_hash(int32_t k, uint64_t* hash) {
  if (code_length(k) == 0 || !hash) return invalid(__func__);
  try {
    *hash = code_for(k).hash();
    return 0;
  } catch (const std::bad_alloc&) {
    return alloc_failed(__func__);
  }
}

int32_t ht_vfm_ldpc_encode(int32_t k, const uint8_t* info, int32_t info_len,
                           uint8_t* out, int32_t out_len) {
  const int n = code_length(k);
  if (n == 0 || !info || info_len != k || !out || out_len < n ||
      std::any_of(info, info + k, [](uint8_t bit) { return bit > 1; })) {
    return invalid(__func__);
  }
  try {
    code_for(k).encode(info, out);
    return 0;
  } catch (const std::bad_alloc&) {
    return alloc_failed(__func__);
  }
}

int32_t ht_vfm_ldpc_decode(int32_t k, const float* llrs, int32_t llr_len,
                           int32_t words, int32_t max_iter, int32_t simd,
                           uint8_t* out, int32_t out_len,
                           uint8_t* iterations, int32_t iterations_len) {
  const int n = code_length(k);
  if (n == 0 || !valid_word_count(k, words) || !llrs || llr_len != words * n ||
      !out || out_len < words * k || !iterations || iterations_len < words ||
      max_iter < 1 || max_iter > kMaxIterations || (simd != 0 && simd != 1) ||
      std::any_of(llrs, llrs + llr_len, [](float x) { return std::isnan(x); })) {
    return invalid(__func__);
  }
  try {
    const auto& code = code_for(k);
    std::fill_n(iterations, words, uint8_t{0});
    std::fill_n(out, words * k, uint8_t{0});
    if (simd && words >= Simd::width) {
      decode<Simd>(code, llrs, words, max_iter, out, iterations);
    } else {
      decode<Scalar>(code, llrs, words, max_iter, out, iterations);
    }
    return 0;
  } catch (const std::bad_alloc&) {
    return alloc_failed(__func__);
  }
}

int32_t ht_vfm_encode_slots(int32_t k, const uint8_t* data, int32_t data_len,
                            int32_t words, uint8_t* slots, int32_t slots_len) {
  const int n = code_length(k), count = word_bytes(k);
  if (n == 0 || !valid_word_count(k, words) || !data || data_len != words * count ||
      !slots || slots_len < words * n || (k == 96 && !valid_header(data))) {
    return invalid(__func__);
  }
  try {
    const auto& graph = code_for(k);
    const auto perm = permutation(words * n, k == 96 ? 0x17e40002u : 0x17e40001u);
    std::array<uint8_t, kMaxBits / 8> bytes;
    std::array<uint8_t, kMaxBits> bits, codeword;
    for (int word = 0; word < words; ++word) {
      std::copy_n(data + word * count, count, bytes.data());
      if (k != 96) {
        const uint32_t crc = crc32(bytes.data(), count);
        for (int i = 0; i < 4; ++i) bytes[count + i] = static_cast<uint8_t>(crc >> (24 - 8 * i));
      }
      uint32_t seed = scramble_seed(k, word);
      for (int b = 0; b < k; ++b) {
        bits[b] = ((bytes[b / 8] >> (7 - b % 8)) & 1) ^ (next_random(seed) >> 31);
      }
      graph.encode(bits.data(), codeword.data());
      for (int b = 0; b < n; ++b) slots[perm[word * n + b]] = codeword[b];
    }
    return 0;
  } catch (const std::bad_alloc&) {
    return alloc_failed(__func__);
  }
}

int32_t ht_vfm_decode_slots(int32_t k, const float* slots, int32_t slots_len,
                            int32_t words, int32_t simd, uint8_t* data,
                            int32_t data_len, uint8_t* ok, int32_t ok_len) {
  const int n = code_length(k), count = word_bytes(k);
  if (n == 0 || !valid_word_count(k, words) || !slots || slots_len != words * n ||
      !data || data_len < words * count || !ok || ok_len < words ||
      (simd != 0 && simd != 1)) {
    return invalid(__func__);
  }
  try {
    const auto perm = permutation(words * n, k == 96 ? 0x17e40002u : 0x17e40001u);
    std::vector<float> llrs(perm.size());
    for (size_t i = 0; i < perm.size(); ++i) llrs[i] = slots[perm[i]];
    std::vector<uint8_t> bits(words * k);
    std::array<uint8_t, kMaxWords> iterations;
    const int status = ht_vfm_ldpc_decode(k, llrs.data(), slots_len, words, kMaxIterations,
                                         simd, bits.data(), words * k, iterations.data(), words);
    if (status != 0) return status;
    std::fill_n(data, words * count, uint8_t{0});
    std::fill_n(ok, words, uint8_t{0});
    for (int word = 0; word < words; ++word) {
      if (iterations[word] == 0) continue;
      std::array<uint8_t, kMaxBits / 8> bytes{};
      uint32_t seed = scramble_seed(k, word);
      for (int b = 0; b < k; ++b) {
        bytes[b / 8] = static_cast<uint8_t>((bytes[b / 8] << 1) |
            (bits[word * k + b] ^ (next_random(seed) >> 31)));
      }
      if (k == 96) {
        if (!valid_header(bytes.data())) continue;
      } else {
        uint32_t expected = 0;
        for (int i = 0; i < 4; ++i) expected = (expected << 8) | bytes[count + i];
        if (crc32(bytes.data(), count) != expected) continue;
      }
      ok[word] = 1;
      std::copy_n(bytes.data(), count, data + word * count);
    }
    return 0;
  } catch (const std::bad_alloc&) {
    return alloc_failed(__func__);
  }
}
