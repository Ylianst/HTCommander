// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <numeric>
#include <vector>

#if defined(_M_X64) || defined(__SSE2__)
#include <xmmintrin.h>
#endif

#if defined(_WIN32)
#define HT_SDR_FM_EXPORT extern "C" __declspec(dllexport)
#else
#define HT_SDR_FM_EXPORT extern "C" __attribute__((visibility("default")))
#endif

namespace {

constexpr double kPi = 3.14159265358979323846;
constexpr int kAudioRate = 32000;
constexpr float kMeterFloor = -120.0f;
constexpr float kPcmPerHz = 32768.0f / 8000.0f;

struct Iq {
    float i;
    float q;
};

double window(double x) {
    return 0.35875 + 0.48829 * std::cos(x) + 0.14128 * std::cos(2.0 * x)
        + 0.01168 * std::cos(3.0 * x);
}

double lowpass(double cutoff, double t) {
    return t == 0.0 ? 2.0 * cutoff : std::sin(2.0 * kPi * cutoff * t) / (kPi * t);
}

int filter_length(int rate, int transition_hz) {
    // Four-term Blackman-Harris: the main lobe spans eight frequency bins.
    return ((8 * rate + transition_hz - 1) / transition_hz) | 1;
}

void make_kernel(float* taps, int count, double cutoff, double fractional_age = 0.0) {
    const int center = count / 2;
    double sum = 0.0;
    for (int n = 0; n < count; ++n) {
        const double t = n - center - fractional_age;
        const double h = lowpass(cutoff, t) * window(kPi * (n - center) / center);
        taps[n] = static_cast<float>(h);
        sum += h;
    }
    for (int n = 0; n < count; ++n) {
        taps[n] = static_cast<float>(taps[n] / sum);
    }
}

float dot(const float* input, const float* taps, int count) {
    int n = 0;
#if defined(_M_X64) || defined(__SSE2__)
    __m128 sum = _mm_setzero_ps();
    for (; n + 3 < count; n += 4) {
        sum = _mm_add_ps(sum, _mm_mul_ps(_mm_loadu_ps(input + n), _mm_loadu_ps(taps + n)));
    }
    float lanes[4];
    _mm_storeu_ps(lanes, sum);
    float a = lanes[0], b = lanes[1], c = lanes[2], d = lanes[3];
#else
    // Independent accumulators expose a four-lane reduction without requiring
    // fast-math or an instruction set beyond the platform baseline.
    float a = 0, b = 0, c = 0, d = 0;
    for (; n + 3 < count; n += 4) {
        a += input[n] * taps[n];
        b += input[n + 1] * taps[n + 1];
        c += input[n + 2] * taps[n + 2];
        d += input[n + 3] * taps[n + 3];
    }
#endif
    for (; n < count; ++n) a += input[n] * taps[n];
    return (a + b) + (c + d);
}

// Mirrored delay line: the latest FIR window is contiguous even at wraparound.
template <typename Buffer>
void store(Buffer& buffer, int head, int length, float sample) {
    buffer[head] = buffer[head + length] = sample;
}

class Halfband {
    static constexpr int kLength = 23;
    static constexpr int kCenter = kLength / 2;

    struct Kernel {
        std::array<float, 6> side{};
        float center;

        Kernel() {
            float taps[kLength];
            make_kernel(taps, kLength, 0.25);
            for (int n = 0; n < kCenter; n += 2) side[n / 2] = taps[n];
            center = taps[kCenter];
        }
    };
    static const Kernel kernel_;

public:
    bool push(Iq& sample) {
        head_ = head_ ? head_ - 1 : kLength - 1;
        store(i_, head_, kLength, sample.i);
        store(q_, head_, kLength, sample.q);
        odd_ = !odd_;
        if (odd_) return false;
        const float* i = i_.data() + head_;
        const float* q = q_.data() + head_;
        float out_i = kernel_.center * i[kCenter];
        float out_q = kernel_.center * q[kCenter];
        for (int n = 0; n < kCenter; n += 2) {
            const float h = kernel_.side[n / 2];
            out_i += h * (i[n] + i[kLength - 1 - n]);
            out_q += h * (q[n] + q[kLength - 1 - n]);
        }
        sample = {out_i, out_q};
        return true;
    }

private:
    std::array<float, 2 * kLength> i_{}, q_{};
    int head_ = 0;
    bool odd_ = false;
};

const Halfband::Kernel Halfband::kernel_{};

class ChannelFilter {
public:
    ChannelFilter(int rate, bool wide)
        : length_(filter_length(rate, wide ? 7500 : 3000)),
          i_(2 * length_), q_(2 * length_), taps_(length_) {
        // Narrow: 5–8 kHz transition for 12.5 kHz spacing.
        // Wide: 8.5–16 kHz transition for 25 kHz spacing.
        make_kernel(taps_.data(), length_, (wide ? 12250.0 : 6500.0) / rate);
    }

    Iq push(Iq sample) {
        head_ = head_ ? head_ - 1 : length_ - 1;
        store(i_, head_, length_, sample.i);
        store(q_, head_, length_, sample.q);
        return {
            dot(i_.data() + head_, taps_.data(), length_),
            dot(q_.data() + head_, taps_.data(), length_),
        };
    }

private:
    int length_, head_ = 0;
    std::vector<float> i_, q_, taps_;
};

class AudioResampler {
public:
    explicit AudioResampler(int rate)
        : rate_(rate), phase_step_(std::gcd(rate, kAudioRate)),
          length_(filter_length(rate, 4000)), history_(2 * length_),
          kernels_(static_cast<std::size_t>(kAudioRate / phase_step_) * length_) {
        // Exact rational phases, including 64 phases for 62.5 -> 32 kHz.
        for (int phase = 0; phase < kAudioRate; phase += phase_step_) {
            make_kernel(kernels_.data() + (phase / phase_step_) * length_,
                        length_, 14000.0 / rate, static_cast<double>(phase) / kAudioRate);
        }
    }

    int output_count(int input_count) const {
        return static_cast<int>((static_cast<int64_t>(input_count) * kAudioRate + phase_) / rate_);
    }

    bool push(float& sample) {
        head_ = head_ ? head_ - 1 : length_ - 1;
        store(history_, head_, length_, sample);
        phase_ += kAudioRate;
        if (phase_ < rate_) return false;
        phase_ -= rate_;
        sample = dot(history_.data() + head_,
                     kernels_.data() + (phase_ / phase_step_) * length_, length_);
        return true;
    }

private:
    int rate_, phase_step_, length_;
    int head_ = 0, phase_ = 0;
    std::vector<float> history_, kernels_;
};

class Biquad {
public:
    Biquad(double cutoff, bool highpass) {
        const double w = 2.0 * kPi * cutoff / kAudioRate;
        const double cos_w = std::cos(w);
        const double alpha = std::sin(w) / std::sqrt(2.0);
        const double a0 = 1.0 + alpha;
        b0_ = static_cast<float>((highpass ? 1.0 + cos_w : 1.0 - cos_w) / (2.0 * a0));
        b1_ = (highpass ? -2.0f : 2.0f) * b0_;
        a1_ = static_cast<float>(-2.0 * cos_w / a0);
        a2_ = static_cast<float>((1.0 - alpha) / a0);
    }

    float push(float sample) {
        const float output = b0_ * sample + z1_;
        z1_ = b1_ * sample - a1_ * output + z2_;
        z2_ = b0_ * sample - a2_ * output;
        return output;
    }

private:
    float b0_, b1_, a1_, a2_;
    float z1_ = 0.0f, z2_ = 0.0f;
};

class Mixer {
    static constexpr int kTableBits = 12;
    static constexpr int kFractionBits = 32 - kTableBits;
    static constexpr uint32_t kTableSize = 1u << kTableBits;
    using Table = std::array<Iq, kTableSize + 1>;

    static const Table& table() {
        static const Table values = [] {
            Table result{};
            for (uint32_t n = 0; n < kTableSize; ++n) {
                const double angle = 2.0 * kPi * n / kTableSize;
                result[n] = {static_cast<float>(std::cos(angle)), static_cast<float>(std::sin(angle))};
            }
            result[kTableSize] = result[0];
            return result;
        }();
        return values;
    }

public:
    Mixer(int rate, int offset_hz)
        : step_(static_cast<uint32_t>(std::llround(-offset_hz * 4294967296.0 / rate))),
          table_(step_ ? &table() : nullptr) {}

    Iq push(const uint8_t* iq) {
        const float i = (iq[0] - 127.5f) * (1.0f / 127.5f);
        const float q = (iq[1] - 127.5f) * (1.0f / 127.5f);
        if (!table_) return {i, q};
        const uint32_t n = phase_ >> kFractionBits;
        constexpr uint32_t kOne = 1u << kFractionBits;
        const float f = static_cast<float>(phase_ & (kOne - 1)) * (1.0f / kOne);
        phase_ += step_;
        const Iq a = (*table_)[n], b = (*table_)[n + 1];
        const float c = a.i + f * (b.i - a.i);
        const float s = a.q + f * (b.q - a.q);
        return {i * c - q * s, i * s + q * c};
    }

private:
    uint32_t phase_ = 0, step_;
    const Table* table_;
};

int16_t pcm(float hz) {
    const float scaled = hz * kPcmPerHz;
    const float rounded = scaled + (scaled < 0.0f ? -0.5f : 0.5f);
    return static_cast<int16_t>(std::clamp(rounded, -32768.0f, 32767.0f));
}

class FmDemodulator {
public:
    FmDemodulator(int rate, int offset, bool wide, int stages)
        : stage_count_(stages), factor_(1 << stages), mixer_(rate, offset),
          channel_(rate / factor_, wide), audio_(rate / factor_),
          hz_per_radian_(static_cast<float>((rate / factor_) / (2.0 * kPi))),
          deemphasis_alpha_(static_cast<float>(-std::expm1(-1.0 / (75e-6 * kAudioRate)))) {}

    int process(const uint8_t* iq, int count, int16_t* flat, int16_t* voice,
                int capacity, float* power_dbfs) {
        const int pending = count + decimation_phase_;
        const int channel_count = pending / factor_;
        const int required = audio_.output_count(channel_count);
        if (required > capacity) return -2;
        if (required && (!flat || !voice)) return -1;
        decimation_phase_ = pending % factor_;

        double power = 0.0;
        int written = 0;
        for (int n = 0; n < count; ++n, iq += 2) {
            Iq sample = mixer_.push(iq);
            int stage = 0;
            while (stage < stage_count_ && halfbands_[stage].push(sample)) ++stage;
            if (stage < stage_count_) continue;

            sample = channel_.push(sample);
            power += sample.i * sample.i + sample.q * sample.q;
            const float cross = sample.q * previous_.i - sample.i * previous_.q;
            const float real = sample.i * previous_.i + sample.q * previous_.q;
            previous_ = sample;
            float hz = (cross != 0.0f || real != 0.0f)
                ? std::atan2(cross, real) * hz_per_radian_ : 0.0f;
            if (!audio_.push(hz)) continue;

            flat[written] = pcm(hz);
            const float bandpassed = voice_low_.push(voice_high_.push(hz));
            deemphasis_ += deemphasis_alpha_ * (bandpassed - deemphasis_);
            voice[written++] = pcm(deemphasis_);
        }
        if (channel_count) {
            // A full-scale rotating complex carrier has unit power (0 dBFS).
            meter_dbfs_ = static_cast<float>(10.0 * std::log10(std::max(power / channel_count, 1e-12)));
        }
        if (power_dbfs) *power_dbfs = meter_dbfs_;
        return written;
    }

private:
    int stage_count_, factor_;
    int decimation_phase_ = 0;
    Mixer mixer_;
    std::array<Halfband, 5> halfbands_{};
    ChannelFilter channel_;
    AudioResampler audio_;
    float hz_per_radian_, deemphasis_alpha_;
    Iq previous_{0.0f, 0.0f};
    Biquad voice_high_{300.0, true}, voice_low_{3000.0, false};
    float deemphasis_ = 0.0f, meter_dbfs_ = kMeterFloor;
};

}  // namespace

HT_SDR_FM_EXPORT void* ht_sdr_fm_create(int input_rate, int offset_hz, int wide) {
    if (input_rate != 250000 && input_rate != 1024000 && input_rate != 1536000
        && input_rate != 2048000 && input_rate != 2400000) {
        return nullptr;
    }
    if (offset_hz <= -input_rate / 2 || offset_hz >= input_rate / 2) return nullptr;
    // Power-of-two decimation reaches 62.5, 64, 75 or 96 kHz on these inputs.
    int stages = 0;
    for (int rate = input_rate; rate > 96000; rate /= 2) ++stages;
    try {
        return new FmDemodulator(input_rate, offset_hz, wide != 0, stages);
    } catch (...) {
        return nullptr;
    }
}

HT_SDR_FM_EXPORT void ht_sdr_fm_destroy(void* handle) {
    delete static_cast<FmDemodulator*>(handle);
}

// Input is unsigned interleaved IQ; offset is target minus capture center.
// Flat output has a fixed ±8 kHz PCM scale; voice additionally applies a
// 300–3000 Hz bandpass and 75 µs de-emphasis. Both outputs are 32 kHz.
// ceil(iq_samples * 32000 / input_rate) + 1 is a safe capacity for any block.
// The optional meter averages channel power, or holds its last value if no
// new decimated IQ was produced.
// A short capacity (-2) or invalid arguments (-1) leave stream state intact.
HT_SDR_FM_EXPORT int ht_sdr_fm_process(void* handle, const uint8_t* iq, int byte_count,
                                      int16_t* flat, int16_t* voice, int capacity,
                                      float* power_dbfs) {
    if (!handle || byte_count < 0 || (byte_count & 1) || capacity < 0 || (byte_count && !iq)) {
        return -1;
    }
    return static_cast<FmDemodulator*>(handle)->process(
        iq, byte_count / 2, flat, voice, capacity, power_dbfs);
}
