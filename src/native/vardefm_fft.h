// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#ifndef HT_VARDEFM_FFT_H
#define HT_VARDEFM_FFT_H

#include <algorithm>
#include <cmath>
#include <complex>
#include <vector>

namespace ht_vfm {
inline void fft(std::vector<std::complex<float>>& values, bool inverse) {
  constexpr float pi = 3.14159265358979323846f;
  const size_t n = values.size();
  for (size_t i = 1, j = 0; i < n; ++i) {
    size_t bit = n >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) std::swap(values[i], values[j]);
  }
  for (size_t length = 2; length <= n; length <<= 1) {
    const float angle = (inverse ? 2.0f : -2.0f) * pi / static_cast<float>(length);
    for (size_t start = 0; start < n; start += length) {
      for (size_t j = 0; j < length / 2; ++j) {
        const float phase = angle * static_cast<float>(j);
        const std::complex<float> twiddle(std::cos(phase), std::sin(phase));
        const auto even = values[start + j];
        const auto odd = values[start + j + length / 2] * twiddle;
        values[start + j] = even + odd;
        values[start + j + length / 2] = even - odd;
      }
    }
  }
}
}  // namespace ht_vfm

#endif
