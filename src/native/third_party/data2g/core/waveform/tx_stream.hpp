#pragma once
// A burst's sound-card audio built a piece at a time (streaming TX, #412): tx_condition(by_input)'s clip
// passes, the front ahead, arq::full_scale's fixed gain and limiter (LimiterGain, 4 TX_LIMITER_HALF of
// look-ahead), as one pipeline of stages that each fill ANALYTIC_SEG-aligned chunks once the stage before
// has the samples they read. The same samples as the
// batch path to rounding (the analytic signal's blocks are on the same grid; the FIR's FFT blocks are not:
// within 1e-14), so a burst can go on the air before its end is built.
//
// The input before the clipper (OFDM symbols, CPM tones, a universal front inside it) is cheap and is
// given whole: its active power sets the clip threshold. Long signals only (>= config::ANALYTIC_MIN
// samples, where analytic is blocked); FM's output-RMS scale needs the whole burst. ACE (tx_condition's
// `project`) streams where its gain is measured (modem::ace_gain): each symbol's projection then reads
// that symbol alone, so a pass's symbol is projected once its samples are filtered.

#include <complex>
#include <cstddef>
#include <cstdint>
#include <functional>
#include <span>
#include <memory>
#include <optional>
#include <utility>
#include <vector>

#include "waveform/dsp.hpp"

namespace data2g::waveform {

class TxStream {
public:
    // tx_condition's `project` a symbol at a time: after overshoot pass `pass`, symbol `i` (starting at
    // cells[i], sym_len samples, which it alone reads and writes) projected in place in that pass's output.
    struct Projection {
        std::vector<std::int64_t> cells;
        std::size_t sym_len = 0;
        std::function<void(std::size_t pass, std::size_t i, std::span<double> x)> apply;
    };

    // x, clip_headroom_db, overshoot, active, bandpass: as tx_condition(..., by_input=true). front: audio
    // to go ahead of the conditioned burst, in the same units (front::tones_ahead). gain: full_scale's,
    // 1 / full_level. The output is front then burst, times gain, through the limiter (arq::full_scale's).
    // project: with `closing`, tx_condition's (ACE), the closing passes after the overshoot ones.
    TxStream(std::vector<double> x, double clip_headroom_db, std::vector<double> overshoot, std::size_t active_lo,
             std::size_t active_hi, std::pair<double, double> bandpass, std::vector<double> front, double gain,
             std::vector<double> closing = {}, std::shared_ptr<const Projection> project = nullptr);

    std::size_t size() const { return out_.size(); }
    std::size_t ready() const { return ready_; }
    // Build until at least `want` output samples are ready (or all of them); returns ready().
    std::size_t produce(std::size_t want);
    // All size() samples; those below ready() are final.
    std::span<const double> output() const { return out_; }

    static bool fits(std::size_t n);  // long enough to stream (the blocked analytic signal)

private:
    struct Pass {
        double k;
        std::vector<double> clipped, out;
        std::size_t blocks = 0, done = 0;  // analytic blocks clipped; output samples filtered
        bool project = false;              // an overshoot pass under ACE: its symbols projected in turn
        std::size_t next = 0;              // of `order_`, the first symbol not yet projected
    };
    std::size_t ready(const Pass& s) const;  // its samples final: filtered, and projected where it projects
    double in(std::size_t pass, std::size_t i) const;  // pass `pass`'s input sample i
    std::size_t in_ready(std::size_t pass) const;
    bool advance(std::size_t pass);  // one more chunk of pass `pass` (passes_.size(): the limiter)
    double limiter_in(std::size_t i) const;

    std::vector<double> x_, front_;
    std::vector<std::complex<double>> taps_spectrum_, spec_;  // the FIR's spectrum; a chunk's (scratch)
    std::vector<double> seg_, buf_;  // an analytic block's input, a chunk's FIR input (scratch)
    std::vector<Pass> passes_;
    std::shared_ptr<const Projection> project_;
    std::vector<std::size_t> order_;  // the projection's symbols by start
    std::vector<double> out_;
    std::optional<LimiterGain> lim_;  // over out_: front and burst
    std::vector<double> env_;         // a block's envelope (scratch)
    std::size_t n_, taps_, limiter_blocks_ = 0, ready_ = 0;
    double thresh_ = 0.0, scale_ = 1.0;  // the clip threshold; 1 / sqrt(input power) times gain
};

}  // namespace data2g::waveform
