// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
// Adapted from vardeFM 747c319, vardefm-dsp/src/{filter,params,prng,ofdm}.rs.
// Copyright (c) 2026 The VardeFM contributors. Licensed under Apache 2.0.
#ifndef HT_VARDEFM_OFDM_H
#define HT_VARDEFM_OFDM_H

#include "vardefm_dsp.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <complex>
#include <cstdint>
#include <vector>

namespace ht_vfm {

constexpr float kSampleRate = 48000.0f;
constexpr float kPi = 3.14159265358979323846f;
constexpr std::array<float, 2> kButterworthQ4 = {0.5411961f, 1.306563f};
constexpr std::array<float, 4> kButterworthQ8 = {
    0.5097956f, 0.6013449f, 0.8999762f, 2.5629154f};

struct Mode {
  int nfft;
  int ncp;
  int first_bin;
  int carriers;
  float tilt_db_octave;
  float detect_low_hz;
  float detect_high_hz;

  int symbol_len() const { return nfft + ncp; }
};

inline Mode mode_for(int mode) {
  return mode == 0 ? Mode{1024, 128, 9, 49, 0.0f, 420.0f, 0.0f}
                   : Mode{512, 64, 3, 62, 3.0f, 340.0f, 2500.0f};
}

struct Biquad {
  float b0 = 0.0f, b1 = 0.0f, b2 = 0.0f, a1 = 0.0f, a2 = 0.0f;
  float z1 = 0.0f, z2 = 0.0f;

  static Biquad butterworth(float frequency, float q, bool highpass = false) {
    const float w0 = 2.0f * kPi * frequency / kSampleRate;
    const float s = std::sin(w0), c = std::cos(w0), alpha = s / (2.0f * q);
    const float a0 = 1.0f + alpha;
    const float b = highpass ? 1.0f + c : 1.0f - c;
    return {(b / 2.0f) / a0, (highpass ? -b : b) / a0, (b / 2.0f) / a0,
            (-2.0f * c) / a0, (1.0f - alpha) / a0};
  }

  float process(float x) {
    const float y = b0 * x + z1;
    z1 = b1 * x - a1 * y + z2;
    z2 = b2 * x - a2 * y;
    if (std::fabs(z1) < 1e-30f) z1 = 0.0f;
    if (std::fabs(z2) < 1e-30f) z2 = 0.0f;
    return y;
  }

  void reset() { z1 = z2 = 0.0f; }
};

inline float bpsk(uint32_t& seed) {
  seed ^= seed << 13;
  seed ^= seed >> 17;
  seed ^= seed << 5;
  return (seed >> 31) == 0 ? 1.0f : -1.0f;
}

inline std::vector<std::complex<float>> preamble_b(const Mode& p) {
  std::vector<std::complex<float>> carriers(p.carriers);
  uint32_t seed = 0x5eed00b2u;
  for (auto& carrier : carriers) carrier = {bpsk(seed), 0.0f};
  return carriers;
}

inline int data_carriers(const Mode& p) {
  int pilots = 0;
  for (int k = 0; k < p.carriers; ++k) {
    if (k % 6 == 0 || k == p.carriers - 1) ++pilots;
  }
  return p.carriers - pilots;
}

inline int bits_per_symbol(int level) {
  constexpr std::array<int, 7> values = {1, 2, 2, 4, 4, 6, 6};
  return values[level];
}

inline int information_bits(int level) {
  constexpr std::array<int, 7> values = {1200, 1200, 1800, 1200, 1800, 1600, 2000};
  return values[level];
}

inline int symbols_per_codeword(const Mode& p, int level) {
  return 2400 / (data_carriers(p) * bits_per_symbol(level));
}

inline int max_words(const Mode& p, int level) {
  const float symbol_duration = static_cast<float>(p.symbol_len()) / kSampleRate;
  const float word_duration = symbols_per_codeword(p, level) * symbol_duration;
  return std::clamp(static_cast<int>(4.0f / word_duration), 1, HT_VFM_RX_MAX_WORDS);
}

std::vector<float> make_symbol(
    const Mode& p, const std::vector<std::complex<float>>& carriers);

}  // namespace ht_vfm
#endif
