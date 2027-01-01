// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
// Compile with native/sdr_fm.cpp using an optimized C++17 build.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <memory>
#include <vector>

extern "C" void* ht_sdr_fm_create(int input_rate, int offset_hz, int wide);
extern "C" void ht_sdr_fm_destroy(void* handle);
extern "C" int ht_sdr_fm_process(void* handle, const uint8_t* iq, int byte_count,
                                int16_t* flat, int16_t* voice, int capacity,
                                float* power_dbfs);

namespace {

constexpr double kTau = 6.283185307179586477;
constexpr int kAudioRate = 32000;
using Handle = std::unique_ptr<void, decltype(&ht_sdr_fm_destroy)>;

void check(bool pass, const char* message) {
    if (!pass) {
        std::cerr << message << '\n';
        std::exit(1);
    }
}

std::vector<uint8_t> fm(int rate, int count, int carrier, double amplitude,
                        int modulation = 0, double deviation = 0.0) {
    std::vector<uint8_t> iq(2 * count);
    for (int n = 0; n < count; ++n) {
        const double time = static_cast<double>(n) / rate;
        const double phase = kTau * carrier * time
            + (modulation ? deviation / modulation * std::sin(kTau * modulation * time) : 0.0);
        iq[2 * n] = static_cast<uint8_t>(std::lround(127.5 * (1.0 + amplitude * std::cos(phase))));
        iq[2 * n + 1] = static_cast<uint8_t>(std::lround(127.5 * (1.0 + amplitude * std::sin(phase))));
    }
    return iq;
}

struct Output {
    std::vector<int16_t> flat, voice;
    float power = 0.0f;
};

Output run(Handle& handle, const uint8_t* iq, int samples, int capacity) {
    Output out{std::vector<int16_t>(capacity), std::vector<int16_t>(capacity)};
    const int result = ht_sdr_fm_process(handle.get(), iq, samples * 2, out.flat.data(),
                                        out.voice.data(), capacity, &out.power);
    check(result >= 0 && result <= capacity, "FM process failed");
    out.flat.resize(result);
    out.voice.resize(result);
    return out;
}

double tone(const std::vector<int16_t>& samples, int frequency) {
    // The trailing 40 ms is steady-state and contains integral cycles.
    constexpr int kCount = kAudioRate / 25;
    check(samples.size() >= kCount, "Too few output samples for tone analysis");
    double i = 0.0, q = 0.0;
    for (int n = 0; n < kCount; ++n) {
        const double angle = kTau * n * frequency / kAudioRate;
        const double value = samples[samples.size() - kCount + n];
        i += value * std::cos(angle);
        q += value * std::sin(angle);
    }
    return 2.0 * std::hypot(i, q) / kCount;
}

void verify_stream(int rate, int offset, bool wide) {
    const int count = rate / 10;
    const int modulation = wide ? 2200 : 1200;
    const auto iq = fm(rate, count, offset, 0.70, modulation, 1000.0);
    Handle whole(ht_sdr_fm_create(rate, offset, wide), ht_sdr_fm_destroy);
    Handle split(ht_sdr_fm_create(rate, offset, wide), ht_sdr_fm_destroy);
    check(whole && split, "A supported FM profile/rate failed creation");
    const auto expected = run(whole, iq.data(), count, 3200);
    check(expected.flat.size() == 3200, "Unexpected 32 kHz output count");
    check(std::abs(expected.power - 20.0 * std::log10(0.70)) < 0.25, "Unexpected filtered power");
    const double flat = tone(expected.flat, modulation), voice = tone(expected.voice, modulation);
    check(std::abs(flat - 4096.0) < 85.0, "Flat discriminator frequency scale incorrect");
    check(wide ? voice > flat * 0.55 && voice < flat * 0.71
               : voice > flat * 0.8 && voice < flat * 0.94, "Voice de-emphasis not applied");

    // A rejected block must not consume samples or modify the meter.
    int16_t sample = 0;
    float meter = 42.0f;
    check(ht_sdr_fm_process(split.get(), iq.data(), count * 2, &sample, &sample, 1, &meter) < 0
        && meter == 42.0f, "Insufficient output capacity not rejected");
    check(ht_sdr_fm_process(split.get(), iq.data(), 1, &sample, &sample, 1, nullptr) < 0,
          "Odd IQ byte count not rejected");
    std::vector<int16_t> flat_split, voice_split;
    for (int start = 0; start < count;) {
        const int chunk = std::min(count - start, 1 + ((start * 17 + 11) % 1973));
        auto out = run(split, iq.data() + start * 2, chunk, (chunk * kAudioRate + rate - 1) / rate + 1);
        flat_split.insert(flat_split.end(), out.flat.begin(), out.flat.end());
        voice_split.insert(voice_split.end(), out.voice.begin(), out.voice.end());
        start += chunk;
    }
    check(expected.flat == flat_split && expected.voice == voice_split, "Block boundaries changed PCM");
}

float steady_power(int offset, int frequency, bool wide) {
    constexpr int kRate = 2048000;
    constexpr int kBlock = kRate / 100;
    const auto iq = fm(kRate, 2 * kBlock, frequency, 0.85);
    Handle handle(ht_sdr_fm_create(kRate, offset, wide), ht_sdr_fm_destroy);
    check(static_cast<bool>(handle), "Failed to create FM power test");
    run(handle, iq.data(), kBlock, 320);
    return run(handle, iq.data() + kBlock * 2, kBlock, 320).power;
}

}  // namespace

int main() {
    check(!ht_sdr_fm_create(48000, 0, 0), "Unsupported input rate accepted");
    check(!ht_sdr_fm_create(250000, -125000, 0), "Nyquist offset accepted");
    for (int rate : {250000, 1024000, 1536000, 2048000, 2400000}) {
        verify_stream(rate, rate / 13, false);
        verify_stream(rate, -rate / 11, true);
    }
    constexpr int kOffset = 350813;
    check(steady_power(kOffset, kOffset + 8000, true) > -2.0f, "Wide FM rejects its passband");
    check(steady_power(kOffset, kOffset + 8000, false) < -55.0f, "Narrow adjacent sideband leaked");
    check(steady_power(kOffset, kOffset + 12500, false) < -55.0f, "Narrow adjacent channel leaked");
    check(steady_power(kOffset, kOffset + 25000, true) < -55.0f, "Wide adjacent channel leaked");
    check(steady_power(kOffset, kOffset + 64000, true) < -55.0f, "Decimation alias leaked");
    check(steady_power(kOffset, kOffset - 512000 + 2000, false) < -55.0f, "Early-stage alias leaked");
    return 0;
}
