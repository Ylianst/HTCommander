#include "waveform/tx_stream.hpp"

#include <algorithm>
#include <cmath>
#include <complex>
#include <stdexcept>

#include "dsp/dsp.hpp"
#include "dsp/fft.hpp"
#include "generated/config.hpp"
#include "waveform/dsp.hpp"

namespace data2g::waveform {

namespace {

using cdouble = std::complex<double>;
constexpr std::size_t SEG = config::ANALYTIC_SEG, M = config::ANALYTIC_MARGIN, KEEP = SEG - 2 * M;
constexpr std::size_t FIR_N = 4096;  // a chunk's FFT FIR: KEEP outputs and the taps' reach either side

double mean_square(std::span<const double> v) {
    double s = 0.0;
    for (double x : v) s += x * x;
    return v.empty() ? 0.0 : s / static_cast<double>(v.size());
}

}  // namespace

bool TxStream::fits(std::size_t n) { return n >= static_cast<std::size_t>(config::ANALYTIC_MIN); }

TxStream::TxStream(std::vector<double> x, double clip_headroom_db, std::vector<double> overshoot, std::size_t active_lo,
                   std::size_t active_hi, std::pair<double, double> bandpass, std::vector<double> front, double gain,
                   std::vector<double> closing, std::shared_ptr<const Projection> project)
    : x_(std::move(x)), front_(std::move(front)), project_(std::move(project)), n_(x_.size()), taps_(0) {
    for (double& v : front_) v *= gain;
    out_.assign(front_.size() + n_, 0.0);
    lim_.emplace(out_.size());
    env_.resize(KEEP);
    seg_.resize(SEG);  // the limiter reads it even for silence
    active_hi = std::min(active_hi, n_);
    active_lo = std::min(active_lo, active_hi);
    const double power = mean_square(std::span<const double>(x_).subspan(active_lo, active_hi - active_lo));
    if (!(power > 0)) {  // silence: tx_condition returns it as it is
        scale_ = gain;
        return;
    }
    thresh_ = std::sqrt(2 * power) * std::pow(10.0, clip_headroom_db / 20);  // as tx_condition's
    scale_ = gain / std::sqrt(power);
    const auto taps = dsp::firwin_bandpass(config::TX_FILTER_TAPS, bandpass.first, bandpass.second, config::FS);
    taps_ = taps.size();
    if (2 * (taps_ - 1) + KEEP > FIR_N) throw std::invalid_argument("TxStream: TX filter too long for a chunk's FFT");
    buf_.assign(FIR_N, 0.0);
    std::copy(taps.begin(), taps.end(), buf_.begin());
    taps_spectrum_.resize(FIR_N / 2 + 1);
    pocketfft::r2c(pocketfft::shape_t{FIR_N}, pocketfft::stride_t{sizeof(double)}, pocketfft::stride_t{sizeof(cdouble)},
                   0, true, buf_.data(), taps_spectrum_.data(), 1.0);
    spec_.resize(taps_spectrum_.size());
    // as tx_condition: a pass per overshoot factor, each followed by the projection, then the closing passes
    for (double k : overshoot) passes_.push_back({k, std::vector<double>(n_), std::vector<double>(n_), 0, 0, project_ != nullptr});
    if (project_) {
        for (double k : closing) passes_.push_back({k, std::vector<double>(n_), std::vector<double>(n_)});
        order_.resize(project_->cells.size());
        for (std::size_t i = 0; i < order_.size(); ++i) order_[i] = i;
        std::sort(order_.begin(), order_.end(), [&](std::size_t a, std::size_t b) { return project_->cells[a] < project_->cells[b]; });
    }
}

double TxStream::in(std::size_t pass, std::size_t i) const { return pass == 0 ? x_[i] : passes_[pass - 1].out[i]; }

std::size_t TxStream::ready(const Pass& s) const {
    if (!s.project || s.next >= order_.size()) return s.done;
    return std::min(s.done, static_cast<std::size_t>(project_->cells[order_[s.next]]));
}

std::size_t TxStream::in_ready(std::size_t pass) const { return pass == 0 ? n_ : ready(passes_[pass - 1]); }

double TxStream::limiter_in(std::size_t i) const {
    if (i < front_.size()) return front_[i];
    i -= front_.size();
    return (passes_.empty() ? x_[i] : passes_.back().out[i]) * scale_;
}

bool TxStream::advance(std::size_t pass) {
    // seg_ and buf_ are shared by every stage: each fills one only after its recursive advance() calls return
    auto& seg = seg_;
    if (pass == passes_.size()) {  // the limiter, over front and burst: a block's envelope into LimiterGain, out what it finished
        const std::size_t m = out_.size(), j = limiter_blocks_;
        if (j * KEEP >= m) return false;
        const std::size_t need = std::min(n_, (j + 1) * KEEP + M > front_.size() ? (j + 1) * KEEP + M - front_.size() : 0);
        while (!passes_.empty() && ready(passes_.back()) < need) advance(pass - 1);
        for (std::size_t t = 0; t < SEG; ++t) {
            const std::size_t i = j * KEEP + t;
            seg[t] = i >= M && i - M < m ? limiter_in(i - M) : 0.0;
        }
        const auto z = dsp::hilbert(seg);
        const std::size_t len = std::min(KEEP, m - j * KEEP);
        for (std::size_t t = 0; t < len; ++t) env_[t] = std::abs(z[M + t]);
        lim_->push(std::span<const double>(env_).first(len));
        for (std::size_t i = ready_; i < lim_->ready(); ++i) out_[i] = std::clamp(limiter_in(i) * (*lim_)[i], -1.0, 1.0);
        ++limiter_blocks_;
        ready_ = lim_->ready();
        return true;
    }
    Pass& s = passes_[pass];
    if (s.done >= n_) return false;
    const std::size_t a = s.done, b = std::min(n_, a + KEEP), h = (taps_ - 1) / 2;
    // the analytic blocks this chunk's FIR reads (clipped samples a - h .. b + h)
    const std::size_t last = std::min((b + h - 1) / KEEP, (n_ - 1) / KEEP);
    const double below2 = thresh_ * thresh_ * (1 - 1e-12);  // as tx_condition: under it, scale exactly 1
    while (s.blocks <= last) {
        const std::size_t j = s.blocks, need = std::min(n_, (j + 1) * KEEP + M);
        while (in_ready(pass) < need) advance(pass - 1);
        for (std::size_t t = 0; t < SEG; ++t) {
            const std::size_t i = j * KEEP + t;
            seg[t] = i >= M && i - M < n_ ? in(pass, i - M) : 0.0;
        }
        const auto z = dsp::hilbert(seg);
        for (std::size_t t = 0; t < KEEP && j * KEEP + t < n_; ++t) {
            const cdouble c = z[M + t];
            double v = c.real();
            if (std::norm(c) >= below2) {
                double scale = std::min(1.0, thresh_ / std::max(std::abs(c), 1e-12));
                if (s.k == 2.0) scale = scale * scale;
                else if (s.k != 1.0) scale = std::pow(scale, s.k);
                v *= scale;
            }
            s.clipped[j * KEEP + t] = v;
        }
        ++s.blocks;
    }
    // the FIR on [a, b): np.convolve(clipped, taps, "same") there, as one linear FFT convolution
    auto& buf = buf_;
    std::fill(buf.begin(), buf.end(), 0.0);
    for (std::size_t t = 0; t < b - a + 2 * h; ++t) {
        const std::size_t i = a + t;  // clipped index i - h
        buf[t] = i >= h && i - h < n_ ? s.clipped[i - h] : 0.0;
    }
    auto& X = spec_;
    const pocketfft::shape_t shape{FIR_N};
    const pocketfft::stride_t sr{sizeof(double)}, sc{sizeof(cdouble)};
    pocketfft::r2c(shape, sr, sc, 0, true, buf.data(), X.data(), 1.0);
    for (std::size_t t = 0; t < X.size(); ++t) X[t] *= taps_spectrum_[t];
    pocketfft::c2r(shape, sc, sr, 0, false, X.data(), buf.data(), 1.0 / static_cast<double>(FIR_N));
    std::copy_n(buf.begin() + static_cast<std::ptrdiff_t>(2 * h), b - a, s.out.begin() + static_cast<std::ptrdiff_t>(a));
    s.done = b;
    if (s.project)  // every symbol now filtered whole: projected (it reads and writes only its own samples)
        while (s.next < order_.size() &&
               static_cast<std::size_t>(project_->cells[order_[s.next]]) + project_->sym_len <= s.done)
            project_->apply(pass, order_[s.next++], s.out);
    return true;
}

std::size_t TxStream::produce(std::size_t want) {
    want = std::min(want, out_.size());
    while (ready_ < want && advance(passes_.size())) {}
    return ready_;
}

}  // namespace data2g::waveform
