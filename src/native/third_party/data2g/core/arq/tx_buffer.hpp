#pragma once
// A transmission's sound-card audio (Engine::Out::tx_burst), filled by a builder thread while it plays
// (streaming TX, #412): its length is known up front, its samples come ready from the start. The engine
// keys once EngineConfig::tx_prebuffer_s is ready; whoever plays it waits on ready() for the rest.

#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstddef>
#include <functional>
#include <mutex>
#include <span>
#include <thread>
#include <vector>

namespace data2g::arq {

class TxBuffer {
public:
    // Built already: all of it ready.
    explicit TxBuffer(std::vector<double> whole);
    // `total` samples, the first head.size() of them ready (`head`); a thread runs build(*this) for the rest.
    TxBuffer(std::vector<double> head, std::size_t total, std::function<void(TxBuffer&)> build);
    ~TxBuffer();  // cancels the build and joins it
    TxBuffer(const TxBuffer&) = delete;
    TxBuffer& operator=(const TxBuffer&) = delete;

    std::size_t size() const { return buf_.size(); }
    std::size_t ready() const { return ready_.load(std::memory_order_acquire); }
    std::span<const double> view() const { return buf_; }  // samples below ready() are final
    // Until n samples (at most size()) are ready; false on timeout (a build that fell behind or failed).
    bool wait(std::size_t n, std::chrono::milliseconds timeout) const;

    // The builder's side.
    std::span<double> fill() { return buf_; }
    void publish(std::size_t n);  // samples below n are final
    bool cancelled() const { return cancel_.load(std::memory_order_relaxed); }

private:
    std::vector<double> buf_;
    std::atomic<std::size_t> ready_{0};
    std::atomic<bool> cancel_{false};
    mutable std::mutex mu_;
    mutable std::condition_variable cv_;
    std::thread th_;
};

}  // namespace data2g::arq
