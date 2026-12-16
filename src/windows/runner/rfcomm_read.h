// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#pragma once

#include <atomic>
#include <chrono>
#include <cstdint>
#include <future>
#include <memory>
#include <optional>

#include <winrt/Windows.Foundation.h>

inline std::optional<uint32_t> WaitForRfcommRead(
    const winrt::Windows::Foundation::IAsyncOperation<uint32_t>& read,
    const std::atomic<bool>& running) {
  // WinRT wait_for() installs a completion handler and may only be called
  // once per operation. Poll the future instead, so idle reads stay pending.
  auto completion = std::make_shared<std::promise<void>>();
  auto ready = completion->get_future();
  read.Completed([completion](const auto&, auto) { completion->set_value(); });
  while (running.load()) {
    if (ready.wait_for(std::chrono::milliseconds(250)) ==
        std::future_status::ready) {
      if (running.load()) return read.GetResults();
      return std::nullopt;
    }
  }
  read.Cancel();
  return std::nullopt;
}
