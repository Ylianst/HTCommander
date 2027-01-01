#include "arq/tx_buffer.hpp"

#include <algorithm>
#include <exception>
#include <string>
#include <utility>

#include "arq/link.hpp"
#include "audio/thread.hpp"

namespace data2g::arq {

namespace {
constexpr const char* LOG = "data2g.engine";
constexpr int ERROR_LEVEL = 40;
}  // namespace

TxBuffer::TxBuffer(std::vector<double> whole) : buf_(std::move(whole)) { ready_.store(buf_.size()); }

TxBuffer::TxBuffer(std::vector<double> head, std::size_t total, std::function<void(TxBuffer&)> build)
    : buf_(std::move(head)) {
    const std::size_t have = buf_.size();
    buf_.resize(std::max(total, have), 0.0);
    ready_.store(have);
    th_ = std::thread([this, build = std::move(build)] {
        audio::thread_init("build");  // the station raises it over decoding: it computes, so not real-time
        try {
            build(*this);
        } catch (const std::exception& e) {  // the rest goes out as the silence it was allocated as
            log_write(LOG, ERROR_LEVEL, std::string("tx build: ") + e.what());
        }
        publish(buf_.size());
    });
}

TxBuffer::~TxBuffer() {
    cancel_.store(true, std::memory_order_relaxed);
    if (th_.joinable()) th_.join();
}

void TxBuffer::publish(std::size_t n) {
    {
        std::lock_guard lock(mu_);
        ready_.store(std::min(n, buf_.size()), std::memory_order_release);
    }
    cv_.notify_all();
}

bool TxBuffer::wait(std::size_t n, std::chrono::milliseconds timeout) const {
    n = std::min(n, buf_.size());
    if (ready() >= n) return true;
    std::unique_lock lock(mu_);
    return cv_.wait_for(lock, timeout, [&] { return ready() >= n; });
}

}  // namespace data2g::arq
