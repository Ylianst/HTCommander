// Keeps one direction of the sound card going (issue #444): opens the device, notices when it stops moving audio
// (unplugged, its driver reset, the sound server restarted: backends often don't say), and opens it again every
// few seconds until it is back.
//
// Meanwhile the station carries on. A lost input is replaced by silence at real time: captured samples are the
// engine's clock, so without them every session timer would stop too. A lost output's queued audio is discarded
// and PlaybackFifo::stopped() is set, so the transmitter doesn't key the radio with nothing to send.
//
// A device call can block for good (a frozen sound server), so all of one device's calls, from opening it to
// closing it, are made on a thread of its own that nothing joins: waits for it are bounded, and one that hangs is
// left behind. A device left behind can come back to life at any time, so it never touches the station's FIFO:
// it has a Gate, which stands in for the FIFO and is disconnected from it when the device is given up.
#pragma once

#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstddef>
#include <cstdint>
#include <exception>
#include <functional>
#include <memory>
#include <mutex>
#include <span>
#include <string>
#include <thread>

#include "audio/fifo.hpp"

namespace data2g::audio {

class CaptureGate final : public CaptureFifo {
public:
    using Fifo = CaptureFifo;
    CaptureGate() : CaptureFifo(1, 1.0) {}
    void write(std::span<const double> x) override;
    void connect(CaptureFifo* to);  // nullptr: what the device writes goes nowhere, from when this returns
    std::uint64_t moved() const { return moved_.load(std::memory_order_relaxed); }  // device calls so far

private:
    std::mutex gate_m_;  // contended only by connect()
    CaptureFifo* to_ = nullptr;
    std::atomic<std::uint64_t> moved_{0};
};

class PlaybackGate final : public PlaybackFifo {
public:
    using Fifo = PlaybackFifo;
    PlaybackGate() : PlaybackFifo(1, 0.0, 1.0) {}
    std::size_t pull(std::span<float> out) override;
    void connect(PlaybackFifo* to);  // nullptr: the device plays silence, from when this returns
    std::uint64_t moved() const { return moved_.load(std::memory_order_relaxed); }

private:
    std::mutex gate_m_;
    PlaybackFifo* to_ = nullptr;
    std::atomic<std::uint64_t> moved_{0};
};

// Seconds.
struct KeeperTiming {
    double dead_s = 2.0;   // a device that moves nothing for this long is lost (a working one moves audio every ~40 ms)
    double retry_s = 3.0;  // between tries to open it again
    double open_s = 5.0;   // for an open to return, and then for its first audio (Bluetooth is slow)
    double close_s = 2.0;  // ~Keeper's wait for the device to close
};

template <class Gate>
class Keeper {
public:
    using Fifo = typename Gate::Fifo;
    struct Opened {
        std::shared_ptr<void> device;  // deleting it closes the device
        std::string description;       // for the log
    };
    // Opens the device on the FIFO (a Gate); throws if it can't. Called on a thread that may outlive the Keeper,
    // so it owns what it uses.
    using Open = std::function<Opened(Fifo&)>;
    using Log = std::function<void(bool error, const std::string&)>;

    // Opens the device; throws what `open` throws, or std::runtime_error if it takes over open_s. `what`: "audio
    // input", for the log. `fifo` outlives the Keeper.
    Keeper(Fifo& fifo, std::string what, Open open, Log log, KeeperTiming t = {});
    ~Keeper();
    Keeper(const Keeper&) = delete;
    Keeper& operator=(const Keeper&) = delete;

    bool lost() const { return lost_; }                              // any thread
    const std::string& description() const { return description_; }  // the device first opened

private:
    using Clock = std::chrono::steady_clock;
    enum class State { OPENING, OPEN, FAILED, CLOSED };
    // One device, from open to close: shared by the Keeper and the device's thread.
    struct Session {
        Gate gate;
        std::mutex m;
        std::condition_variable cv;
        State state = State::OPENING;  // m, as the rest
        bool close = false;
        // Handed over, never shared: the Keeper takes it out, so only one thread ever holds it. TSan can't see
        // exception_ptr's reference count (it is inside libstdc++), and calls freeing a shared one a race.
        std::exception_ptr error;
        std::string description;
    };

    void begin();    // session_: a new device, opening
    void give_up();  // session_: disconnected, told to close, left behind
    void lose();
    void run();
    void watch(Clock::time_point now);
    void idle(Clock::time_point now);  // while lost: in the device's place

    Fifo& fifo_;
    const std::string what_;
    const Open open_;
    const Log log_;
    const KeeperTiming t_;
    std::string description_;
    std::atomic<bool> lost_{false};
    // device threads, the left-behind ones too
    std::shared_ptr<std::atomic<int>> live_ = std::make_shared<std::atomic<int>>(0);

    // the Keeper's thread (and the constructor, before it starts)
    std::shared_ptr<Session> session_;
    bool connected_ = false;
    std::uint64_t seen_ = 0;   // session_->gate.moved()
    Clock::time_point since_;  // when seen_ last changed, or the open began
    Clock::time_point retry_at_, idle_from_;
    std::string last_error_;

    std::mutex m_;
    std::condition_variable cv_;
    bool stop_ = false;  // m_
    std::thread thread_;
};

using CaptureKeeper = Keeper<CaptureGate>;
using PlaybackKeeper = Keeper<PlaybackGate>;

}  // namespace data2g::audio
