// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#include "../native/dart_dsp.h"
#include "../native/xara_dsp.h"
#include <array>
#include <cassert>
#include <cmath>
#include <limits>
#include <iostream>
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#endif

int main() {
  // A zero-result correlation window need not contain length samples.
  double sample = 1, correlation = 1, output = 123;
  const double* empty = &sample;
#ifdef _WIN32
  void* guard = VirtualAlloc(nullptr, 4096, MEM_RESERVE, PAGE_NOACCESS);
  assert(guard);
  empty = static_cast<const double*>(guard);
#endif
  ht_dart_corr_normalize(empty, 1, 1, &correlation, 1, 0, &output);
  assert(output == 123);
#ifdef _WIN32
  assert(VirtualFree(guard, 0, MEM_RELEASE));
#endif

  const double maximum = std::numeric_limits<float>::max();
  const double midpoint = maximum + std::ldexp(1.0, 103);
  const std::array<double, 8> re = {maximum, maximum + std::ldexp(1.0, 102),
      midpoint, -midpoint, 1e300, -1e300,
      std::numeric_limits<double>::infinity(),
      std::numeric_limits<double>::quiet_NaN()};
  std::array<double, 8> im{};
  std::array<float, 16> diff{}, row{};
  ht_xara_append_spectrum(diff.data(), 1, 0, re.data(), im.data(),
      nullptr, row.data(), 8, 0);
  assert(row[0] == maximum && row[2] == maximum);
  for (int k : {2, 3, 4, 5, 6}) {
    assert(std::isinf(row[2 * k]));
    assert(std::signbit(row[2 * k]) == std::signbit(re[k]));
  }
  assert(std::isnan(row[14]));
  for (float value : diff) assert(value == 0);
  std::cout << "Native DSP crash hardening tests passed\n";
}
