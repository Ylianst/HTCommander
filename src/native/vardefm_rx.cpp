// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
// Adapted from vardeFM 747c319, vardefm-dsp/src/{ofdm,qam,prng}.rs and
// vardefm-modem/src/{lib,receiver,busy}.rs. Copyright (c) 2026 The VardeFM contributors.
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
#include <optional>
#include <utility>
#include <vector>

#if defined(_M_X64) || defined(__x86_64__) || defined(__SSE2__)
#include <emmintrin.h>
#define HT_VFM_RX_SSE2
#elif defined(_M_ARM64)
#include <arm64_neon.h>
#define HT_VFM_RX_NEON
#elif defined(__aarch64__)
#include <arm_neon.h>
#define HT_VFM_RX_NEON
#endif

namespace {

using namespace ht_vfm;
using Complex = std::complex<float>;
constexpr float kSampleLimit = 4.0f;
constexpr int kMaxCodeBits = 2400;
constexpr int kHeaderCodeBits = 400;
constexpr int kMaxBuffered = 5 * static_cast<int>(kSampleRate);

int invalid(const char* function) {
  std::fprintf(stderr, "%s: invalid native arguments\n", function);
  return -1;
}

int allocation_failed(const char* function) {
  std::fprintf(stderr, "%s: native allocation failed\n", function);
  return -2;
}

float sanitize(float sample, float& last) {
  if (std::fabs(sample) <= kSampleLimit) last = sample;
  return last;
}

void carrier_indices(const Mode& p, std::vector<int>& data,
                     std::vector<int>& pilots) {
  for (int carrier = 0; carrier < p.carriers; ++carrier) {
    if (carrier % 6 == 0 || carrier == p.carriers - 1) {
      pilots.push_back(carrier);
    } else {
      data.push_back(carrier);
    }
  }
}

std::vector<float> pilot_table(size_t count) {
  std::vector<float> table(32 * count);
  uint32_t seed = 0x5eed0001u;
  for (auto& value : table) value = bpsk(seed);
  return table;
}

std::vector<Complex> carrier_fft(const float* samples, int sample_count,
                                 int start, const Mode& p) {
  if (start < 0 || start > sample_count - p.nfft) return {};
  std::vector<Complex> spectrum(p.nfft);
  for (int i = 0; i < p.nfft; ++i) spectrum[i] = {samples[start + i], 0.0f};
  ht_vfm::fft(spectrum, false);
  const float scale = 1.0f / std::sqrt(static_cast<float>(p.nfft));
  std::vector<Complex> out(p.carriers);
  for (int i = 0; i < p.carriers; ++i) {
    out[i] = spectrum[p.first_bin + i] * scale;
  }
  return out;
}

std::vector<Complex> pilot_ratios(const std::vector<Complex>& y,
                                 const std::vector<Complex>& channel,
                                 const std::vector<int>& pilots,
                                 const std::vector<float>& table,
                                 size_t symbol) {
  std::vector<Complex> ratios(pilots.size());
  for (size_t i = 0; i < pilots.size(); ++i) {
    const float pilot = table[(symbol % 32) * pilots.size() + i];
    ratios[i] = y[pilots[i]] / (channel[pilots[i]] * pilot);
  }
  return ratios;
}

std::vector<std::vector<Complex>> track_pilots(
    const std::vector<std::vector<Complex>>& ratios) {
  std::vector<std::vector<Complex>> tracked(ratios.size());
  for (size_t symbol = 0; symbol < ratios.size(); ++symbol) {
    const size_t first = symbol > 4 ? symbol - 4 : 0;
    const size_t last = std::min(ratios.size(), symbol + 5);
    tracked[symbol].resize(ratios[symbol].size());
    for (size_t pilot = 0; pilot < ratios[symbol].size(); ++pilot) {
      Complex sum{};
      for (size_t j = first; j < last; ++j) sum += ratios[j][pilot];
      tracked[symbol][pilot] = sum / static_cast<float>(last - first);
    }
  }
  return tracked;
}

Complex interpolate_pilots(const std::vector<Complex>& values,
                           const std::vector<int>& pilots, int carrier) {
  size_t hi = 1;
  while (hi < pilots.size() - 1 && pilots[hi] < carrier) ++hi;
  const int k0 = pilots[hi - 1], k1 = pilots[hi];
  const float t = static_cast<float>(carrier - k0) / (k1 - k0);
  const Complex a = values[hi - 1], b = values[hi];
  const float magnitude = std::abs(a) * (1.0f - t) + std::abs(b) * t;
  const float delta = std::arg(b * std::conj(a));
  return std::polar(magnitude, std::arg(a) + delta * t);
}

std::vector<Complex> smooth_channel(const std::vector<Complex>& raw) {
  Complex rotation{};
  for (size_t i = 0; i + 1 < raw.size(); ++i) {
    rotation += raw[i + 1] * std::conj(raw[i]);
  }
  const float slope = std::arg(rotation);
  std::vector<Complex> flat(raw.size()), result(raw.size());
  for (size_t i = 0; i < raw.size(); ++i) {
    flat[i] = raw[i] * std::polar(1.0f, -slope * static_cast<float>(i));
  }
  for (size_t i = 0; i < raw.size(); ++i) {
    const Complex left = flat[i == 0 ? i : i - 1];
    const Complex right = flat[std::min(i + 1, raw.size() - 1)];
    result[i] = (left + 2.0f * flat[i] + right) * 0.25f *
        std::polar(1.0f, slope * static_cast<float>(i));
  }
  return result;
}

void demap_axis(float value, int axis_bits, float noise_var,
                float* out) {
  const float levels = static_cast<float>(1 << axis_bits);
  const float scale = 1.0f / std::sqrt(2.0f * (levels * levels - 1.0f) / 3.0f);
  for (int bit = 0; bit < axis_bits; ++bit) {
    const int mask = 1 << (axis_bits - bit - 1);
    float d0 = std::numeric_limits<float>::infinity();
    float d1 = std::numeric_limits<float>::infinity();
    for (int word = 0; word < (1 << axis_bits); ++word) {
      int gray = word;
      for (int shift = word >> 1; shift != 0; shift >>= 1) gray ^= shift;
      const float point = (2.0f * gray - (levels - 1.0f)) * scale;
      const float delta = value - point;
      const float distance = delta * delta;
      if ((word & mask) == 0) d0 = std::min(d0, distance);
      else d1 = std::min(d1, distance);
    }
    out[bit] = (d1 - d0) / noise_var;
  }
}

int header_level(const uint8_t* header) {
  return (header[1] >> 2) & 7;
}

int header_words(const uint8_t* header) {
  return ((header[1] & 3) << 3) | (header[2] >> 5);
}

int needed_samples(int b_start, const Mode& p, int symbols) {
  const int64_t end = static_cast<int64_t>(b_start) - p.ncp / 2 +
      static_cast<int64_t>(symbols) * p.symbol_len() + p.nfft;
  return end > std::numeric_limits<int>::max() ? -1 : static_cast<int>(end);
}

struct HeaderRx {
  std::array<uint8_t, 12> bytes;
  std::vector<int> data_indices, pilots;
  std::vector<float> table;
  std::vector<Complex> preamble_channel;
  std::vector<std::vector<Complex>> symbols;

  int level() const { return header_level(bytes.data()); }
  int words() const { return header_words(bytes.data()); }
  int payload_size() const { return words() * (information_bits(level()) / 8 - 4); }
  int payload_symbols(const Mode& p) const { return words() * symbols_per_codeword(p, level()); }
};

int header_symbols(const Mode& p) { return kHeaderCodeBits / data_carriers(p); }

int decode_header(const float* samples, int count, int b, const Mode& p, int simd, HeaderRx& rx) {
  carrier_indices(p, rx.data_indices, rx.pilots);
  rx.table = pilot_table(rx.pilots.size());
  const int base = b - p.ncp / 2;
  const auto yb = carrier_fft(samples, count, base, p);
  if (yb.empty()) return -3;

  const auto known = preamble_b(p);
  rx.preamble_channel.resize(p.carriers);
  for (int i = 0; i < p.carriers; ++i) rx.preamble_channel[i] = yb[i] / known[i];
  const int symbols = header_symbols(p);
  rx.symbols.resize(symbols);
  std::vector<std::vector<Complex>> ratios(symbols);
  for (int i = 0; i < symbols; ++i) {
    rx.symbols[i] = carrier_fft(samples, count, base + (i + 1) * p.symbol_len(), p);
    if (rx.symbols[i].empty()) return -3;
    ratios[i] = pilot_ratios(rx.symbols[i], rx.preamble_channel, rx.pilots, rx.table, i);
  }
  const auto tracked = track_pilots(ratios);
  std::array<float, kHeaderCodeBits> llrs;
  int llr = 0;
  for (int symbol = 0; symbol < symbols; ++symbol) {
    for (int carrier : rx.data_indices) {
      const auto pilot = interpolate_pilots(tracked[symbol], rx.pilots, carrier);
      const auto equalized = rx.symbols[symbol][carrier] / (rx.preamble_channel[carrier] * pilot);
      // A frequency null carries no evidence for either bit.
      llrs[llr++] = std::isfinite(equalized.real()) ? 40.0f * equalized.real() : 0.0f;
    }
  }
  uint8_t ok = 0;
  const int status =
      ht_vfm_decode_slots(96, llrs.data(), kHeaderCodeBits, 1, simd, rx.bytes.data(), 12, &ok, 1);
  return status != 0 ? status : (ok ? 0 : -3);
}

void capture_point(ht_vfm_rx_burst& burst, Complex point) {
  const int index = 2 * burst.point_count++;
  burst.iq[index] = point.real();
  burst.iq[index + 1] = point.imag();
}

int finish_burst(const float* samples, int count, int b, const Mode& p, int simd,
                 const HeaderRx& rx, uint8_t* payload, uint8_t* ok, float& snr_db,
                 ht_vfm_rx_burst* analysis = nullptr) {
  const int level = rx.level(), words = rx.words();
  const int hdr_symbols = static_cast<int>(rx.symbols.size());
  const int payload_symbols = rx.payload_symbols(p);
  const int total_symbols = hdr_symbols + payload_symbols;
  const int base = b - p.ncp / 2;
  const auto& data_indices = rx.data_indices;
  const auto& pilots = rx.pilots;
  const auto& table = rx.table;
  const auto& header_rx = rx.symbols;
  std::array<uint8_t, kHeaderCodeBits> header_slots;
  if (ht_vfm_encode_slots(96, rx.bytes.data(), 12, 1, header_slots.data(), kHeaderCodeBits) != 0) {
    return -2;
  }

  // Preamble B plus the CRC-checked header form the channel training sequence.
  auto raw_channel = rx.preamble_channel;
  for (int symbol = 0; symbol < hdr_symbols; ++symbol) {
    for (size_t i = 0; i < data_indices.size(); ++i) {
      const int carrier = data_indices[i];
      const float sign = header_slots[symbol * data_indices.size() + i] == 0 ? 1.0f : -1.0f;
      raw_channel[carrier] += header_rx[symbol][carrier] * sign;
    }
    for (size_t i = 0; i < pilots.size(); ++i) {
      const float pilot = table[(symbol % 32) * pilots.size() + i];
      raw_channel[pilots[i]] += header_rx[symbol][pilots[i]] * pilot;
    }
  }
  for (Complex& value : raw_channel) {
    value /= static_cast<float>(hdr_symbols + 1);
  }
  const auto channel = smooth_channel(raw_channel);

  std::vector<std::vector<Complex>> payload_rx(payload_symbols);
  for (int symbol = 0; symbol < payload_symbols; ++symbol) {
    const int start = base + (hdr_symbols + symbol + 1) * p.symbol_len();
    payload_rx[symbol] = carrier_fft(samples, count, start, p);
    if (payload_rx[symbol].empty()) return -3;
  }

  std::vector<std::vector<Complex>> ratios(total_symbols);
  for (int symbol = 0; symbol < hdr_symbols; ++symbol) {
    ratios[symbol] = pilot_ratios(header_rx[symbol], channel, pilots, table, symbol);
  }
  for (int symbol = 0; symbol < payload_symbols; ++symbol) {
    ratios[hdr_symbols + symbol] =
        pilot_ratios(payload_rx[symbol], channel, pilots, table, hdr_symbols + symbol);
  }
  const auto tracked = track_pilots(ratios);
  float noise_var = 0.0f;
  size_t deviations = 0;
  for (size_t symbol = 0; symbol < ratios.size(); ++symbol) {
    for (size_t pilot = 0; pilot < pilots.size(); ++pilot) {
      const Complex delta = ratios[symbol][pilot] / tracked[symbol][pilot] - Complex(1.0f, 0.0f);
      const float power = std::norm(delta);
      if (std::isfinite(power)) {
        noise_var += power;
        ++deviations;
      }
    }
  }
  noise_var = deviations != 0 && std::isfinite(noise_var)
                  ? std::max(noise_var / static_cast<float>(deviations), 1e-6f)
                  : 1.0f;

  if (analysis && words == 0) {
    for (int symbol = 0; symbol < hdr_symbols && analysis->point_count < HT_VFM_RX_MAX_POINTS;
         ++symbol) {
      for (int carrier : data_indices) {
        if (analysis->point_count == HT_VFM_RX_MAX_POINTS) break;
        const Complex pilot = interpolate_pilots(tracked[symbol], pilots, carrier);
        const Complex point = header_rx[symbol][carrier] / (channel[carrier] * pilot);
        if (std::isfinite(point.real()) && std::isfinite(point.imag())) {
          capture_point(*analysis, point);
        }
      }
    }
  }

  std::vector<float> payload_llrs(words * kMaxCodeBits);
  const int bps = bits_per_symbol(level);
  int llr_index = 0;
  for (int symbol = 0; symbol < payload_symbols; ++symbol) {
    const size_t symbol_index = hdr_symbols + symbol;
    for (int carrier : data_indices) {
      const Complex pilot = interpolate_pilots(tracked[symbol_index], pilots, carrier);
      const Complex equalized = payload_rx[symbol][carrier] / (channel[carrier] * pilot);
      if (!std::isfinite(equalized.real()) || !std::isfinite(equalized.imag())) {
        llr_index += bps;  // Leave the erased carrier's LLRs at zero.
        continue;
      }
      if (analysis && analysis->point_count < HT_VFM_RX_MAX_POINTS) {
        capture_point(*analysis, equalized);
      }
      if (bps == 1) {
        payload_llrs[llr_index++] = 40.0f * equalized.real();
      } else {
        const int axis_bits = bps / 2;
        demap_axis(equalized.real(), axis_bits, noise_var, payload_llrs.data() + llr_index);
        llr_index += axis_bits;
        demap_axis(equalized.imag(), axis_bits, noise_var, payload_llrs.data() + llr_index);
        llr_index += axis_bits;
      }
    }
  }
  if (words > 0) {
    const int status = ht_vfm_decode_slots(information_bits(level), payload_llrs.data(), llr_index,
                                           words, simd, payload, rx.payload_size(), ok, words);
    if (status != 0) return status;
  }
  snr_db = -10.0f * std::log10(noise_var);
  return 0;
}

float normalized_correlation(const float* x, const float* t, int n, bool simd) {
  // Match the four accumulation lanes in scalar and SIMD builds.
  float dot[4]{}, energy[4]{};
#if defined(HT_VFM_RX_SSE2)
  if (simd) {
    __m128 d = _mm_setzero_ps(), e = _mm_setzero_ps();
    for (int i = 0; i < n; i += 4) {
      const auto a = _mm_loadu_ps(x + i);
      d = _mm_add_ps(d, _mm_mul_ps(a, _mm_loadu_ps(t + i)));
      e = _mm_add_ps(e, _mm_mul_ps(a, a));
    }
    _mm_storeu_ps(dot, d);
    _mm_storeu_ps(energy, e);
  } else
#elif defined(HT_VFM_RX_NEON)
  if (simd) {
    auto d = vdupq_n_f32(0.0f), e = vdupq_n_f32(0.0f);
    for (int i = 0; i < n; i += 4) {
      const auto a = vld1q_f32(x + i);
      d = vaddq_f32(d, vmulq_f32(a, vld1q_f32(t + i)));
      e = vaddq_f32(e, vmulq_f32(a, a));
    }
    vst1q_f32(dot, d);
    vst1q_f32(energy, e);
  } else
#else
  (void)simd;
#endif
  {
    for (int i = 0; i < n; i += 4) {
      for (int lane = 0; lane < 4; ++lane) {
        const float a = x[i + lane];
        dot[lane] += a * t[i + lane];
        energy[lane] += a * a;
      }
    }
  }
  const float e = energy[0] + energy[1] + energy[2] + energy[3];
  return e > 0.0f ? std::fabs(dot[0] + dot[1] + dot[2] + dot[3]) / std::sqrt(e) : 0.0f;
}

template <size_t N>
float filter_sample(std::array<Biquad, N>& filters, float x) {
  for (auto& f : filters) x = f.process(x);
  return x;
}

class CarrierSense {
 public:
  explicit CarrierSense(const Mode& p) {
    const float lo = std::max(400.0f, p.first_bin * kSampleRate / p.nfft);
    const float hi = (p.first_bin + p.carriers - 1) * kSampleRate / p.nfft;
    size_t i = 0;
    for (int pass = 0; pass < 2; ++pass) {
      for (float q : kButterworthQ4) {
        band_[i++] = Biquad::butterworth(lo, q, true);
        band_[i++] = Biquad::butterworth(hi, q);
      }
    }
    for (float q : kButterworthQ4) band_[i++] = Biquad::butterworth(lo, q, true);
  }

  bool busy() const { return quiet_ < kHold; }

  void resume() {
    quiet_ = kHold;
    sum_ = sq_ = 0.0;
    count_ = 0;
    wait_ = 100 * kBlock;
    muted_.reset();
    settle_ = 0;
  }

  void push(float raw) {
    const float x = filter_sample(band_, raw);
    // Let audio return and settle after local PTT without measuring its click.
    if (wait_ > 0) {
      --wait_;
      if (!muted_) muted_ = raw;
      if (std::fabs(raw - *muted_) >= kMinRms) {
        wait_ = 0;
        settle_ = 2 * kBlock;
      }
      return;
    }
    if (settle_ > 0) {
      --settle_;
      return;
    }
    sum_ += x;
    sq_ += x * x;
    if (++count_ != kBlock) return;

    const double mean = sum_ / count_;
    const float variance = static_cast<float>(sq_ / count_ - mean * mean);
    count_ = 0;
    sum_ = sq_ = 0.0;
    if (!std::isfinite(variance)) {
      for (auto& f : band_) f.reset();
      quiet_ = 0;
      return;
    }
    const float power = std::max(0.0f, variance);
    float background = power;
    if (history_size_ != 0) {
      auto sorted = history_;
      const auto percentile = sorted.begin() + history_size_ / 5;
      std::nth_element(sorted.begin(), percentile, sorted.begin() + history_size_);
      background = *percentile;
    }
    const bool loud = power > kMinRms * kMinRms && power > 4.0f * background;
    quiet_ = loud ? 0 : std::min(kHold, quiet_ + kBlock);
    history_[next_] = power;
    next_ = (next_ + 1) % history_.size();
    history_size_ = std::min(history_.size(), history_size_ + 1);
  }

 private:
  static constexpr float kMinRms = 0.01f;
  static constexpr int kBlock = 480;  // 10 ms at 48 kHz.
  static constexpr int kHold = 15 * kBlock;
  std::array<Biquad, 10> band_{};
  std::array<float, 200> history_{};
  size_t next_ = 0, history_size_ = 0;
  int quiet_ = kHold, count_ = 0, wait_ = 0, settle_ = 0;
  double sum_ = 0.0, sq_ = 0.0;
  std::optional<float> muted_;
};

std::vector<float> make_preamble_template(const Mode& p, std::array<Biquad, 4> highpass) {
  const auto symbol = make_symbol(p, preamble_b(p));
  std::vector<float> body(p.nfft);
  for (int period = 0; period < 4; ++period) {
    for (int i = 0; i < p.nfft; ++i) {
      body[i] = filter_sample(highpass, symbol[p.ncp + i]);
    }
  }
  float energy = 0.0f;
  for (float x : body) energy += x * x;
  const float norm = std::sqrt(energy);
  for (float& x : body) x /= norm;
  return body;
}

}  // namespace

struct ht_vfm_receiver {
  explicit ht_vfm_receiver(int mode, int use_simd) : p(mode_for(mode)), simd(use_simd), carrier(p) {
    for (size_t i = 0; i < hp.size(); ++i) {
      hp[i] = Biquad::butterworth(p.detect_low_hz, kButterworthQ8[i], true);
    }
    if (p.detect_high_hz > 0.0f) {
      for (size_t i = 0; i < lp.size(); ++i) {
        lp[i] = Biquad::butterworth(p.detect_high_hz, kButterworthQ4[i]);
      }
    }
    preamble_template = make_preamble_template(p, hp);
  }

  Mode p;
  int simd;
  CarrierSense carrier;
  std::array<Biquad, 4> hp;
  std::array<Biquad, 2> lp;
  std::vector<float> preamble_template, raw, highpassed, bandpassed;
  uint64_t base = 0, hold_until = 0;
  float last = 0.0f;
  int search = 0, plateau = 0, b = -1;
  double dot = 0.0, energy = 0.0;
  bool window_ready = false;
  std::optional<HeaderRx> header;

  bool busy() const {
    return header.has_value() || base + raw.size() < hold_until || carrier.busy();
  }

  void continue_search(int from) {
    search = from;
    plateau = 0;
    b = -1;
    header.reset();
    window_ready = false;
  }

  void reset() {
    base += raw.size();
    continue_search(0);
    raw.clear();
    highpassed.clear();
    bandpassed.clear();
    for (auto& f : hp) f.reset();
    for (auto& f : lp) f.reset();
    carrier.resume();
    hold_until = 0;
    last = 0.0f;
  }

  void append(const float* samples, int count) {
    const size_t size = raw.size() + count;
    const bool wide = p.detect_high_hz > 0.0f;
    const auto reserve = [size](std::vector<float>& buffer) {
      if (size > buffer.capacity()) {
        buffer.reserve(
            std::max(size, std::min(buffer.capacity() * 2, static_cast<size_t>(kMaxBuffered))));
      }
    };
    reserve(raw);
    reserve(highpassed);
    if (wide) reserve(bandpassed);
    for (int i = 0; i < count; ++i) {
      const float x = sanitize(samples[i], last);
      const float y = filter_sample(hp, x);
      carrier.push(x);
      raw.push_back(x);
      highpassed.push_back(y);
      if (wide) bandpassed.push_back(filter_sample(lp, y));
    }
  }

  int fine_timing(int midpoint) const {
    const int expected = std::max(0, midpoint - p.ncp / 2) + p.symbol_len() + p.ncp;
    const int span = 3 * p.ncp;
    float near = 0.0f, far = 0.0f;
    int near_at = -1, far_at = -1;
    for (int offset = -span; offset <= span; ++offset) {
      const int start = expected + offset;
      const float corr = normalized_correlation(highpassed.data() + start, preamble_template.data(),
                                                p.nfft, simd != 0);
      if (std::abs(offset) <= p.ncp) {
        if (corr > near) {
          near = corr;
          near_at = start;
        }
      } else if (corr > far) {
        far = corr;
        far_at = start;
      }
    }
    return far >= 0.45f && far > near ? far_at : (near >= 0.3f ? near_at : -1);
  }

  int detect() {
    const auto& sc = p.detect_high_hz > 0.0f ? bandpassed : highpassed;
    const int n = p.nfft, half = n / 2, l = p.symbol_len();
    // Keep the full fine-timing lookahead available regardless of chunk size.
    const int limit = static_cast<int>(sc.size()) - n - 2 * l;
    if (search >= limit) return -1;
    if (!window_ready) {
      dot = energy = 0.0;
      for (int i = search; i < search + half; ++i) {
        const double x = sc[i + half];
        dot += sc[i] * x;
        energy += x * x;
      }
      window_ready = true;
    }
    while (search < limit) {
      const int d = search++;
      const double x = sc[d], y = sc[d + half], z = sc[d + n];
      const bool above = energy > 1e-7 * half && dot > 0.0 && dot * dot > 0.3 * energy * energy;
      dot += y * z - x * y;
      energy += z * z - y * y;
      if (above) {
        // A plateau longer than a whole OFDM symbol is not a preamble.
        if (plateau <= l) ++plateau;
      } else if (plateau != 0) {
        const int length = plateau;
        plateau = 0;
        if (length > p.ncp / 4 && length <= l) {
          const int found = fine_timing(d - (length + 1) / 2);
          if (found >= 0) return found;
        }
      }
    }
    return -1;
  }

  int next(ht_vfm_rx_burst& out, bool capture_constellation) {
    const int count = static_cast<int>(raw.size()), hdr = header_symbols(p);
    const auto needed = [&](int symbols) { return needed_samples(b, p, symbols); };
    for (;;) {
      if (b < 0) b = detect();
      if (b < 0 || count < needed(hdr)) return 0;
      if (!header) {
        HeaderRx decoded;
        const int status = decode_header(raw.data(), count, b, p, simd, decoded);
        if (status == -3) {
          b = -1;
          continue;
        }
        if (status != 0) return status;
        if ((decoded.bytes[0] >> 5) > 4) {
          // A future burst kind must not hide a known burst that follows its header.
          const int words = std::min(decoded.words(), max_words(p, decoded.level()));
          if (words > 0) {
            const int symbols = hdr + words * symbols_per_codeword(p, decoded.level());
            hold_until = std::max(hold_until, base + needed(symbols) + p.ncp / 2);
          }
          continue_search(needed(hdr) + p.ncp / 2);
          continue;
        }
        if (decoded.words() > max_words(p, decoded.level())) {
          b = -1;
          continue;
        }
        header.emplace(std::move(decoded));
      }
      const int end_of_fft = needed(hdr + header->payload_symbols(p));
      if (count < end_of_fft) return 0;
      out.point_count = 0;
      const int status = finish_burst(raw.data(), count, b, p, simd, *header, out.payload,
                                      out.ok, out.snr_db, capture_constellation ? &out : nullptr);
      if (status != 0) return status;
      std::copy(header->bytes.begin(), header->bytes.end(), out.header);
      out.payload_len = header->payload_size();
      const int end = end_of_fft + p.ncp / 2;
      out.end_sample = base + end;
      hold_until = std::max(hold_until, out.end_sample);
      continue_search(end);
      return 1;
    }
  }

  void trim() {
    const int keep = b < 0 ? search : std::min(search, b - p.ncp / 2);
    // Retain the start of a plateau that is still arriving. The filters and
    // sliding sums already carry their state across the discarded samples.
    const int drop = keep - p.symbol_len() - p.ncp / 2;
    if (drop < 8 * p.symbol_len()) return;
    raw.erase(raw.begin(), raw.begin() + drop);
    highpassed.erase(highpassed.begin(), highpassed.begin() + drop);
    if (!bandpassed.empty()) bandpassed.erase(bandpassed.begin(), bandpassed.begin() + drop);
    base += drop;
    search -= drop;
    if (b >= 0) b -= drop;
  }
};

ht_vfm_receiver* ht_vfm_rx_create(int32_t mode, int32_t simd) {
  if ((mode != 0 && mode != 1) || (simd != 0 && simd != 1)) {
    invalid(__func__);
    return nullptr;
  }
  try {
    return new ht_vfm_receiver(mode, simd);
  } catch (const std::bad_alloc&) {
    allocation_failed(__func__);
    return nullptr;
  }
}

void ht_vfm_rx_destroy(ht_vfm_receiver* receiver) { delete receiver; }

void ht_vfm_rx_reset(ht_vfm_receiver* receiver) {
  if (!receiver) {
    invalid(__func__);
    return;
  }
  receiver->reset();
}

int32_t ht_vfm_rx_busy(const ht_vfm_receiver* receiver) {
  if (!receiver) return invalid(__func__);
  return receiver->busy() ? 1 : 0;
}

int32_t ht_vfm_rx_push(ht_vfm_receiver* receiver, const float* samples, int32_t sample_count,
                       int32_t capture_constellation, ht_vfm_rx_burst* out) {
  if (!receiver || sample_count < 0 || sample_count > HT_VFM_RX_CHUNK_SAMPLES ||
      (sample_count != 0 && !samples) || !out) {
    return invalid(__func__);
  }
  if (receiver->raw.size() + sample_count > kMaxBuffered) {
    std::fprintf(stderr, "%s: receive buffer exceeded its limit\n", __func__);
    return -2;
  }
  try {
    receiver->append(samples, sample_count);
    const int status = receiver->next(*out, capture_constellation != 0);
    receiver->trim();
    return status;
  } catch (const std::bad_alloc&) {
    return allocation_failed(__func__);
  }
}

int32_t ht_vfm_rx_decode_at(int32_t mode, const float* samples, int32_t sample_count,
                            int32_t b_start, int32_t simd, uint8_t* header_out,
                            uint8_t* payload_out, int32_t payload_capacity, int32_t* payload_len,
                            uint8_t* ok_out, int32_t ok_capacity, float* snr_db) {
  if ((mode != 0 && mode != 1) || !samples || sample_count < 1 || b_start < 0 ||
      (simd != 0 && simd != 1) || !header_out || !payload_len || payload_capacity < 0 ||
      ok_capacity < 0) {
    return invalid(__func__);
  }
  const Mode p = mode_for(mode);
  const int hdr_symbols = header_symbols(p);
  const int header_needed = needed_samples(b_start, p, hdr_symbols);
  if (b_start < p.ncp / 2 || header_needed < 0 || sample_count < header_needed) return -3;
  try {
    std::vector<float> clean(samples, samples + sample_count);
    float last = 0.0f;
    for (float& sample : clean) sample = sanitize(sample, last);
    HeaderRx rx;
    const int header_status = decode_header(clean.data(), sample_count, b_start, p, simd, rx);
    if (header_status != 0) return header_status;
    const int needed = needed_samples(b_start, p, hdr_symbols + rx.payload_symbols(p));
    if (needed < 0 || sample_count < needed) return -3;
    const int bytes = rx.payload_size();
    const int words = rx.words();
    if (payload_capacity < bytes || (bytes > 0 && !payload_out) || ok_capacity < words ||
        (words > 0 && !ok_out)) {
      return invalid(__func__);
    }
    float snr;
    const int status =
        finish_burst(clean.data(), sample_count, b_start, p, simd, rx, payload_out, ok_out, snr);
    if (status != 0) return status;
    std::copy(rx.bytes.begin(), rx.bytes.end(), header_out);
    *payload_len = bytes;
    if (snr_db) *snr_db = snr;
    return 0;
  } catch (const std::bad_alloc&) {
    return allocation_failed(__func__);
  }
}
