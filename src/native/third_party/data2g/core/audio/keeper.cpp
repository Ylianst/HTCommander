#include "audio/keeper.hpp"

#include <algorithm>
#include <stdexcept>
#include <type_traits>
#include <utility>
#include <vector>

#include "generated/config.hpp"

namespace data2g::audio {

namespace {

constexpr auto TICK = std::chrono::milliseconds(50);  // half an engine block
constexpr int MAX_LIVE = 4;         // device threads at once: hung ones mustn't pile up
constexpr double MAX_IDLE_S = 5.0;  // the most silence at once (the machine slept: not hours of it)

std::chrono::steady_clock::duration secs(double s) {
    return std::chrono::duration_cast<std::chrono::steady_clock::duration>(std::chrono::duration<double>(s));
}

std::string text(const std::exception_ptr& e) {
    try {
        std::rethrow_exception(e);
    } catch (const std::exception& x) {
        return x.what();
    } catch (...) {
        return "unknown error";
    }
}

}  // namespace

void CaptureGate::write(std::span<const double> x) {
    if (x.empty()) return;
    moved_.fetch_add(1, std::memory_order_relaxed);
    std::lock_guard lock(gate_m_);
    if (to_) to_->write(x);
}

void CaptureGate::connect(CaptureFifo* to) {
    std::lock_guard lock(gate_m_);
    to_ = to;
}

std::size_t PlaybackGate::pull(std::span<float> out) {
    moved_.fetch_add(1, std::memory_order_relaxed);
    std::lock_guard lock(gate_m_);
    if (to_) return to_->pull(out);
    std::fill(out.begin(), out.end(), 0.0f);
    return 0;
}

void PlaybackGate::connect(PlaybackFifo* to) {
    std::lock_guard lock(gate_m_);
    if (to) to->set_output_latency(output_latency());  // the backend set the gate's
    to_ = to;
}

template <class Gate>
Keeper<Gate>::Keeper(Fifo& fifo, std::string what, Open open, Log log, KeeperTiming t)
    : fifo_(fifo), what_(std::move(what)), open_(std::move(open)), log_(std::move(log)), t_(t) {
    begin();
    {
        std::unique_lock lock(session_->m);
        session_->cv.wait_for(lock, secs(t_.open_s), [&] { return session_->state != State::OPENING; });
        if (session_->error) std::rethrow_exception(std::exchange(session_->error, nullptr));
        if (session_->state == State::OPENING) {
            session_->close = true;  // at once, if it ever opens
            throw std::runtime_error("timed out opening the " + what_);
        }
        description_ = session_->description;
    }
    session_->gate.connect(&fifo_);
    connected_ = true;
    since_ = Clock::now();
    thread_ = std::thread(&Keeper::run, this);
}

template <class Gate>
Keeper<Gate>::~Keeper() {
    {
        std::lock_guard lock(m_);
        stop_ = true;
    }
    cv_.notify_all();
    thread_.join();
    if (!session_) return;
    const auto s = session_;
    give_up();
    std::unique_lock lock(s->m);
    s->cv.wait_for(lock, secs(t_.close_s), [&] { return s->state == State::CLOSED || s->state == State::FAILED; });
}

template <class Gate>
void Keeper<Gate>::begin() {
    session_ = std::make_shared<Session>();
    connected_ = false;
    seen_ = 0;
    since_ = Clock::now();
    ++*live_;
    std::thread([s = session_, open = open_, live = live_] {
        Opened dev;
        std::exception_ptr error;
        try {
            dev = open(s->gate);
        } catch (...) {
            error = std::current_exception();
        }
        const bool failed = error != nullptr;
        {
            std::unique_lock lock(s->m);
            s->error = std::exchange(error, nullptr);
            s->description = dev.description;
            s->state = failed ? State::FAILED : State::OPEN;
            s->cv.notify_all();
            if (!failed) s->cv.wait(lock, [&] { return s->close; });
        }
        dev.device.reset();
        --*live;
        if (failed) return;
        std::lock_guard lock(s->m);
        s->state = State::CLOSED;
        s->cv.notify_all();
    }).detach();
}

template <class Gate>
void Keeper<Gate>::give_up() {
    session_->gate.connect(nullptr);
    {
        std::lock_guard lock(session_->m);
        session_->close = true;
        session_->cv.notify_all();
    }
    session_.reset();
    connected_ = false;
}

template <class Gate>
void Keeper<Gate>::lose() {
    const auto last_moved = since_;
    give_up();
    retry_at_ = Clock::now();
    if (lost_) {  // opened again, and no better
        retry_at_ += secs(t_.retry_s);
        return;
    }
    idle_from_ = last_moved;
    if constexpr (std::is_same_v<Gate, PlaybackGate>) fifo_.set_stopped(true);
    lost_ = true;
    log_(true, "the " + what_ + " stopped; reopening it");
}

template <class Gate>
void Keeper<Gate>::watch(Clock::time_point now) {
    if (!session_) {
        if (now >= retry_at_ && *live_ < MAX_LIVE) begin();
        return;
    }
    State state;
    std::exception_ptr error;
    {
        std::lock_guard lock(session_->m);
        state = session_->state;
        error = std::exchange(session_->error, nullptr);
    }
    if (state == State::FAILED) {
        const std::string e = text(error);
        if (e != last_error_) log_(true, "reopening the " + what_ + ": " + e + " (will keep trying)");
        last_error_ = e;
        session_.reset();
        retry_at_ = now + secs(t_.retry_s);
        return;
    }
    const std::uint64_t moved = session_->gate.moved();
    if (moved == seen_) {
        const double limit = state == State::OPENING || seen_ == 0 ? t_.open_s : t_.dead_s;
        if (now - since_ > secs(limit)) lose();
        return;
    }
    seen_ = moved;
    since_ = now;
    if (connected_ || state != State::OPEN) return;
    // idle() has had its last turn: the FIFO has one thread on its device side at a time
    if constexpr (std::is_same_v<Gate, PlaybackGate>) fifo_.set_stopped(false);
    session_->gate.connect(&fifo_);
    connected_ = true;
    lost_ = false;
    last_error_.clear();
    log_(false, "the " + what_ + " is back");
}

template <class Gate>
void Keeper<Gate>::idle(Clock::time_point now) {
    if constexpr (std::is_same_v<Gate, CaptureGate>) {
        idle_from_ = std::max(idle_from_, now - secs(MAX_IDLE_S));
        const auto n = static_cast<std::int64_t>(std::chrono::duration<double>(now - idle_from_).count() * config::FS);
        if (n <= 0) return;
        fifo_.write(std::vector<double>(static_cast<std::size_t>(n), 0.0));
        idle_from_ += secs(static_cast<double>(n) / config::FS);
    } else {
        (void)now;
        std::vector<float> junk(4096);
        while (const std::size_t n = fifo_.queued()) fifo_.pull(std::span(junk).first(std::min(n, junk.size())));
    }
}

template <class Gate>
void Keeper<Gate>::run() {
    std::unique_lock lock(m_);
    while (!cv_.wait_for(lock, TICK, [&] { return stop_; })) {
        lock.unlock();
        const auto now = Clock::now();
        watch(now);
        if (!connected_) idle(now);
        lock.lock();
    }
}

template class Keeper<CaptureGate>;
template class Keeper<PlaybackGate>;

}  // namespace data2g::audio
