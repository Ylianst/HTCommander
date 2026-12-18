// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
// Adapted from vardeFM 747c319, vardefm-dsp/src/{ofdm,params,filter,prng,qam}.rs
// and vardefm-modem/src/lib.rs. Copyright (c) 2026 The VardeFM contributors.
// Licensed under Apache 2.0 (one of upstream's MIT OR Apache-2.0 options).
#include "vardefm_fft.h"
#include "vardefm_ofdm.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <complex>
#include <cstdio>
#include <limits>
#include <new>
#include <vector>

namespace {

using namespace ht_vfm;

constexpr std::array<float, 7> kNarrowRms = {0.30f, 0.30f, 0.30f, 0.30f, 0.30f, 0.25f, 0.25f};
constexpr std::array<float, 7> kWideRms = {0.50f, 0.50f, 0.50f, 0.40f, 0.40f, 0.30f, 0.30f};

int invalid(const char* function) {
  std::fprintf(stderr, "%s: invalid native arguments\n", function);
  return -1;
}

int allocation_failed(const char* function) {
  std::fprintf(stderr, "%s: native allocation failed\n", function);
  return -2;
}

struct Lowpass {
  std::array<Biquad, 2> sections;

  explicit Lowpass(float cutoff)
      : sections{Biquad::butterworth(cutoff, kButterworthQ4[0]),
                 Biquad::butterworth(cutoff, kButterworthQ4[1])} {}

  float process(float x) {
    for (auto& section : sections) x = section.process(x);
    return x;
  }

  void process(std::vector<float>& samples) {
    for (auto& sample : samples) sample = process(sample);
  }
};

float tilt_gain(const Mode& p, int carrier) {
  if (p.tilt_db_octave == 0.0f) return 1.0f;
  const float first_hz = static_cast<float>(p.first_bin) * kSampleRate / p.nfft;
  const float frequency = static_cast<float>(p.first_bin + carrier) * kSampleRate / p.nfft;
  const float octaves = std::log2(frequency / first_hz);
  return std::pow(10.0f, p.tilt_db_octave * octaves / 20.0f);
}

}  // namespace

std::vector<float> ht_vfm::make_symbol(
    const Mode& p, const std::vector<std::complex<float>>& carriers) {
  std::vector<std::complex<float>> spectrum(p.nfft);
  for (int k = 0; k < p.carriers; ++k) {
    const int bin = p.first_bin + k;
    const auto value = carriers[k] * tilt_gain(p, k);
    spectrum[bin] = value;
    spectrum[p.nfft - bin] = std::conj(value);
  }
  ht_vfm::fft(spectrum, true);
  const float scale = 1.0f / std::sqrt(static_cast<float>(p.nfft));
  std::vector<float> out;
  out.reserve(p.nfft + p.ncp);
  for (int i = p.nfft - p.ncp; i < p.nfft; ++i) out.push_back(spectrum[i].real() * scale);
  for (const auto& value : spectrum) out.push_back(value.real() * scale);
  return out;
}

namespace {

float pam(int word, int bits) {
  int gray = word;
  for (int shift = word >> 1; shift != 0; shift >>= 1) gray ^= shift;
  return 2.0f * gray - static_cast<float>((1 << bits) - 1);
}

std::complex<float> map_symbol(const uint8_t* bits, int level) {
  if (level == 0) return {bits[0] == 0 ? 1.0f : -1.0f, 0.0f};
  const int axis_bits = bits_per_symbol(level) / 2;
  int real_word = 0, imag_word = 0;
  for (int i = 0; i < axis_bits; ++i) {
    real_word = (real_word << 1) | bits[i];
    imag_word = (imag_word << 1) | bits[i + axis_bits];
  }
  const float scale = 1.0f / std::sqrt(
      2.0f * (static_cast<float>((1 << axis_bits) * (1 << axis_bits)) - 1.0f) / 3.0f);
  return {pam(real_word, axis_bits) * scale, pam(imag_word, axis_bits) * scale};
}

void append_symbol(const Mode& p, const std::vector<std::complex<float>>& carriers,
                   std::vector<float>& output) {
  auto symbol = make_symbol(p, carriers);
  output.insert(output.end(), symbol.begin(), symbol.end());
}

bool valid_burst_header(const uint8_t* header) {
  const int level = (header[1] >> 2) & 7;
  const int words = ((header[1] & 3) << 3) | (header[2] >> 5);
  const int request = (header[2] >> 2) & 7;
  if (level >= 7 || words > 24 || request >= 7) return false;
  uint16_t crc = 0xffff;
  for (int i = 0; i < 10; ++i) {
    crc ^= static_cast<uint16_t>(header[i] << 8);
    for (int bit = 0; bit < 8; ++bit) {
      crc = static_cast<uint16_t>((crc << 1) ^ ((crc & 0x8000) ? 0x1021 : 0));
    }
  }
  return crc == static_cast<uint16_t>((header[10] << 8) | header[11]);
}

int32_t modulate(int mode, float txdelay, const uint8_t* header,
                 const uint8_t* payload, int payload_len,
                 float* out, int out_len) {
  if ((mode != 0 && mode != 1) || !std::isfinite(txdelay) ||
      txdelay < 0.0f || txdelay > 2.0f || !header || payload_len < 0 ||
      !out || out_len < 1 || !valid_burst_header(header)) {
    return invalid(__func__);
  }
  const int32_t required_samples = ht_vfm_burst_samples(mode, txdelay, header);
  if (required_samples < 0) return required_samples;
  const Mode p = mode_for(mode);
  const int level = (header[1] >> 2) & 7;
  const int words = ((header[1] & 3) << 3) | (header[2] >> 5);
  const int info_bits = information_bits(level);
  const int bytes_per_word = info_bits / 8 - 4;
  const int data_bits = data_carriers(p);
  const int bps = bits_per_symbol(level);
  const int data_symbols_per_word = symbols_per_codeword(p, level);
  const int symbol_len = p.symbol_len();
  const int header_symbols = 400 / data_bits;
  const float symbol_duration = static_cast<float>(symbol_len) / kSampleRate;
  const int leader_symbols = static_cast<int>(
      std::ceil(txdelay / symbol_duration));
  if (words > max_words(p, level) || payload_len != words * bytes_per_word ||
      (words > 0 && !payload)) {
    return invalid(__func__);
  }
  const int64_t total_symbols = static_cast<int64_t>(leader_symbols) + 2 +
      header_symbols + static_cast<int64_t>(words) * data_symbols_per_word;
  const int64_t sample_count = total_symbols * symbol_len;
  if (sample_count != required_samples || out_len < sample_count) {
    return invalid(__func__);
  }

  try {
    std::vector<uint8_t> header_slots(400);
    if (ht_vfm_encode_slots(96, header, 12, 1, header_slots.data(),
                            static_cast<int>(header_slots.size())) != 0) {
      return -2;
    }
    std::vector<uint8_t> payload_slots(words * 2400);
    if (words > 0 &&
        ht_vfm_encode_slots(info_bits, payload, payload_len, words, payload_slots.data(),
                            static_cast<int>(payload_slots.size())) != 0) {
      return -2;
    }

    std::vector<int> pilots, data_indices;
    for (int carrier = 0; carrier < p.carriers; ++carrier) {
      if (carrier % 6 == 0 || carrier == p.carriers - 1) {
        pilots.push_back(carrier);
      } else {
        data_indices.push_back(carrier);
      }
    }
    std::vector<float> pilot_table(32 * pilots.size());
    uint32_t pilot_seed = 0x5eed0001u;
    for (auto& value : pilot_table) value = bpsk(pilot_seed);

    std::vector<float> output;
    output.reserve(static_cast<size_t>(sample_count));
    std::vector<std::complex<float>> carriers(p.carriers);
    uint32_t leader_seed = 0x5eed00c3u;
    constexpr float inv_sqrt2 = 0.7071067811865475244f;
    for (int symbol = 0; symbol < leader_symbols; ++symbol) {
      for (auto& carrier : carriers) {
        carrier = {bpsk(leader_seed) * inv_sqrt2,
                   bpsk(leader_seed) * inv_sqrt2};
      }
      append_symbol(p, carriers, output);
    }

    uint32_t preamble_a_seed = 0x5eed00a1u;
    for (int carrier = 0; carrier < p.carriers; ++carrier) {
      const float value = bpsk(preamble_a_seed);
      const int bin = p.first_bin + carrier;
      carriers[carrier] = (bin % 2 == 0)
          ? std::complex<float>(value * 1.4142135623730950488f, 0.0f)
          : std::complex<float>(0.0f, 0.0f);
    }
    append_symbol(p, carriers, output);

    append_symbol(p, preamble_b(p), output);

    for (int symbol = 0; symbol < header_symbols; ++symbol) {
      std::fill(carriers.begin(), carriers.end(), std::complex<float>{});
      for (int i = 0; i < data_bits; ++i) {
        carriers[data_indices[i]] = {header_slots[symbol * data_bits + i] == 0
            ? 1.0f : -1.0f, 0.0f};
      }
      for (size_t i = 0; i < pilots.size(); ++i) {
        carriers[pilots[i]] = {pilot_table[(symbol % 32) * pilots.size() + i], 0.0f};
      }
      append_symbol(p, carriers, output);
    }

    const int total_payload_bits = words * 2400;
    int data_position = 0;
    int payload_symbol = 0;
    while (data_position < total_payload_bits) {
      std::fill(carriers.begin(), carriers.end(), std::complex<float>{});
      for (int i = 0; i < data_bits; ++i) {
        const int base = data_position + i * bps;
        carriers[data_indices[i]] = map_symbol(payload_slots.data() + base, level);
      }
      for (size_t i = 0; i < pilots.size(); ++i) {
        const int pilot_symbol = header_symbols + payload_symbol;
        carriers[pilots[i]] = {
            pilot_table[(pilot_symbol % 32) * pilots.size() + i], 0.0f};
      }
      append_symbol(p, carriers, output);
      data_position += data_bits * bps;
      ++payload_symbol;
    }
    if (output.size() != static_cast<size_t>(sample_count)) return -2;

    float energy = 0.0f;
    for (float sample : output) energy += sample * sample;
    const float rms = (mode == 0 ? kNarrowRms : kWideRms)[level];
    const float gain = rms / std::max(std::sqrt(energy / output.size()), 1e-12f);
    for (float& sample : output) sample *= gain;

    const float top_hz = static_cast<float>(p.first_bin + p.carriers - 1) *
        kSampleRate / p.nfft;
    const float cutoff = top_hz * 1.15f;
    Lowpass first(cutoff);
    first.process(output);
    for (int pass = 0; pass < 2; ++pass) {
      std::vector<float> correction(output.size());
      bool any = false;
      for (size_t i = 0; i < output.size(); ++i) {
        const float clipped = std::clamp(output[i], -1.0f, 1.0f);
        correction[i] = clipped - output[i];
        any |= correction[i] != 0.0f;
      }
      if (!any) break;
      Lowpass forward(cutoff);
      forward.process(correction);
      std::reverse(correction.begin(), correction.end());
      Lowpass backward(cutoff);
      backward.process(correction);
      std::reverse(correction.begin(), correction.end());
      for (size_t i = 0; i < output.size(); ++i) output[i] += correction[i];
    }
    for (size_t i = 0; i < output.size(); ++i) {
      out[i] = std::clamp(output[i], -1.0f, 1.0f);
    }
    return static_cast<int32_t>(sample_count);
  } catch (const std::bad_alloc&) {
    return allocation_failed(__func__);
  }
}

}  // namespace

int32_t ht_vfm_burst_samples(int32_t mode, float txdelay_s,
                             const uint8_t* header) {
  if ((mode != 0 && mode != 1) || !std::isfinite(txdelay_s) ||
      txdelay_s < 0.0f || txdelay_s > 2.0f || !header ||
      !valid_burst_header(header)) {
    return invalid(__func__);
  }
  const Mode p = mode_for(mode);
  const int level = (header[1] >> 2) & 7;
  const int words = ((header[1] & 3) << 3) | (header[2] >> 5);
  if (words > max_words(p, level)) return invalid(__func__);
  const int ndata = data_carriers(p);
  const int bps = bits_per_symbol(level);
  const int symbol_len = p.nfft + p.ncp;
  const float symbol_duration = static_cast<float>(symbol_len) / kSampleRate;
  const int leader = static_cast<int>(std::ceil(txdelay_s / symbol_duration));
  const int header_symbols = 400 / ndata;
  const int payload_symbols = words * (2400 / (ndata * bps));
  const int64_t samples = static_cast<int64_t>(
      leader + 2 + header_symbols + payload_symbols) * symbol_len;
  if (samples < 1 || samples > 1000000) return invalid(__func__);
  return static_cast<int32_t>(samples);
}

int32_t ht_vfm_modulate(int32_t mode, float txdelay_s, const uint8_t* header,
                        const uint8_t* payload, int32_t payload_len,
                        float* out, int32_t out_len) {
  return modulate(mode, txdelay_s, header, payload, payload_len, out, out_len);
}
