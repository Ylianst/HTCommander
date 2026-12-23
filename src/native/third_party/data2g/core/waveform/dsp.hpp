// data2g/waveform/dsp.py: heterodyne, frequency correction, the TX clipper.
#pragma once

#include <complex>
#include <cstddef>
#include <cstdint>
#include <functional>
#include <optional>
#include <string_view>
#include <limits>
#include <span>
#include <utility>
#include <vector>

#include "generated/config.hpp"

namespace data2g::waveform {

using cdouble = std::complex<double>;

// Real passband -> complex baseband, a pure heterodyne by FCENTER (16
// exact phasors). `n0`: x[0]'s index in a stream, so chunks share a phase.
std::vector<cdouble> to_baseband(std::span<const double> x, std::int64_t n0 = 0);

// z * exp(-2j pi f n / FS), the phase reduced to [0, 1) turn first.
std::vector<cdouble> freq_correct(std::span<const cdouble> z, double f_hz);

// modem.ace_projector's hook: the data cells back into their regions.
using Projector = std::function<std::vector<double>(std::span<const double>)>;

// The TX side's analytic signal (dsp.analytic): scipy's whole-signal hilbert below
// config::ANALYTIC_MIN samples, else overlap-save blocks of ANALYTIC_SEG on a grid from
// sample 0, each keeping its middle ANALYTIC_SEG - 2 * ANALYTIC_MARGIN.
std::vector<std::complex<double>> analytic(std::span<const double> x);

// Its envelope's peak, max |analytic(x)| (a burst's PEP level: arq::full_scale, front).
double envelope_peak(std::span<const double> x);

// Envelope clip-and-filter for PEP control (dsp.tx_condition): one pass
// per `overshoot` factor, each a clip of the analytic signal's magnitude
// (scale ** k) and the firwin(TX_FILTER_TAPS, bandpass) filter; with `project`, it
// runs after each of those passes, then the `closing` passes. Power, and
// the final unit-RMS level, over x[active_lo, active_hi) only; with
// `by_input`, scaled by the input's RMS instead, the clip threshold then at
// clip_level(clip_headroom_db) whatever the burst (HF, streaming TX #412).
std::vector<double> tx_condition(std::span<const double> x, double clip_headroom_db,
                                 std::span<const double> overshoot = config::CLIP_OVERSHOOT,
                                 std::size_t active_lo = 0,
                                 std::size_t active_hi = std::numeric_limits<std::size_t>::max(),
                                 std::pair<double, double> bandpass = {config::TX_BANDPASS[0], config::TX_BANDPASS[1]},
                                 const Projector& project = {}, std::span<const double> closing = {},
                                 bool by_input = false);

// dsp.clip_level: tx_condition(by_input)'s clip threshold, an envelope level in its output's units.
double clip_level(double clip_headroom_db);

// config.tx_regrowth_db: the mode's TX envelope regrowth past its clip threshold at this bandwidth
// cap (codes_data/tx_regrowth.json); nullopt for a mode not measured. tx_regrowth_db_of: required.
std::optional<double> tx_regrowth_db(std::string_view mode, int cap = 0);
double tx_regrowth_db_of(std::string_view mode, int cap = 0);
// config.tx_front_db: a front's envelope peak over its burst's clip threshold, the median regrowth
// (a typical burst's peak); throws for a mode not measured.
double tx_front_db(std::string_view mode, int cap = 0);

// dsp.limiter_gain, the HF TX limiter (arq::full_scale), fed an envelope a piece at a time (streaming
// TX): the dip a sample needs, 1 - min(1, target / env), as a running max over +-2 half, then two
// +-half boxcars, every window's edges held (scipy.ndimage's "nearest"). A sample's gain is final once
// the envelope is in 4 half past it (or to the end): read the gains [first(), ready()) a push finished
// before the next push (the stages keep RING samples, not the burst). Where no sample over the target is
// within 4 half, exactly 1, and skipped: a burst's quiet stretches cost a compare a sample.
class LimiterGain {
public:
    static constexpr std::size_t RING = 8192, MASK = RING - 1, MAX_PUSH = RING / 2;
    explicit LimiterGain(std::size_t n, int half = config::TX_LIMITER_HALF, double target = config::TX_LIMITER_TARGET);
    void push(std::span<const double> env);  // the next envelope samples, in order, at most MAX_PUSH
    std::size_t first() const { return first_; }
    std::size_t ready() const { return ready_; }
    double operator[](std::size_t i) const { return 1.0 - d2_[i & MASK]; }  // i in [first(), ready())

private:
    // one running stage: out[k] from in[clamp(k - lo .. k + hi)] (max, or mean), final once `in` is final past k + hi
    struct Stage {
        std::size_t done = 0, nz = 0;  // outputs final; nonzero inputs in the window
        double sum = 0.0;
        std::size_t cursor = 0;        // of hot_, the first that may still be in reach
        bool cold = true;              // the window to be summed afresh (at the start, after a skip)
    };
    static void zero(std::vector<double>& r, std::size_t a, std::size_t b);
    // its output at st.done is exactly 0 (no hot_ sample within `reach`): zeroes and skips the quiet stretch
    bool quiet(Stage& st, std::vector<double>& out, std::size_t reach, std::size_t limit);
    void run_max(std::size_t avail);
    void run_box(const std::vector<double>& in, std::vector<double>& out, Stage& st, std::size_t reach, std::size_t avail);
    std::size_t n_, h_;
    double target_;
    std::vector<double> d0_, m_, d1_, d2_;  // rings of RING: the dip needed; its running max; the boxcars
    std::vector<std::size_t> hot_;          // the samples over the target (d0 > 0), in order
    Stage max_, box1_, box2_;
    std::size_t fed_ = 0, first_ = 0, ready_ = 0;
};
std::vector<double> limiter_gain(std::span<const double> env);  // every sample's, at once

// Envelope (PEP) peak-to-average power ratio, dB.
double papr_db(std::span<const double> x);

}  // namespace data2g::waveform
