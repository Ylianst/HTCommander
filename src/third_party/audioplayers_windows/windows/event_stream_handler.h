#pragma once

#include <windows.h>

#include <flutter/encodable_value.h>
#include <flutter/event_channel.h>

#include <cstdio>
#include <deque>
#include <functional>
#include <mutex>
#include <optional>
#include <system_error>

using namespace flutter;

template <typename T = EncodableValue>
class EventStreamHandler : public StreamHandler<T> {
 public:
  EventStreamHandler() {
    const HINSTANCE instance = GetModuleHandleW(nullptr);
    static const ATOM window_class = [instance] {
      WNDCLASSW cls{};
      cls.lpfnWndProc = WindowProc;
      cls.hInstance = instance;
      cls.lpszClassName = L"HTCommanderAudioplayersEventWindow";
      const ATOM atom = RegisterClassW(&cls);
      if (!atom) ThrowWindowError("RegisterClassW");
      return atom;
    }();
    window_ = CreateWindowExW(0, MAKEINTRESOURCEW(window_class), L"", 0, 0, 0,
                              0, 0, HWND_MESSAGE, nullptr, instance, this);
    if (!window_) ThrowWindowError("CreateWindowExW");
  }

  ~EventStreamHandler() override { DestroyWindow(window_); }

  void Success(std::unique_ptr<T> data) {
    Enqueue([value = std::move(*data)](EventSink<T>& sink) {
      sink.Success(value);
    });
  }

  void Error(const std::string& error_code,
             const std::string& error_message,
             const T* error_details = nullptr) {
    Enqueue([error_code, error_message,
             details = error_details ? std::optional<T>(*error_details)
                                     : std::nullopt](EventSink<T>& sink) {
      if (details) {
        sink.Error(error_code, error_message, *details);
      } else {
        sink.Error(error_code, error_message);
      }
    });
  }

 protected:
  std::unique_ptr<StreamHandlerError<T>> OnListenInternal(
      const T* arguments,
      std::unique_ptr<EventSink<T>>&& events) override {
    std::lock_guard<std::mutex> lock(mutex_);
    sink_ = std::move(events);
    return nullptr;
  }

  std::unique_ptr<StreamHandlerError<T>> OnCancelInternal(
      const T* arguments) override {
    std::lock_guard<std::mutex> lock(mutex_);
    pending_.clear();
    sink_.reset();
    return nullptr;
  }

 private:
  using Event = std::function<void(EventSink<T>&)>;
  static constexpr UINT kDrainMessage = WM_APP + 1;

  static void ThrowWindowError(const char* operation) {
    throw std::system_error(static_cast<int>(GetLastError()),
                            std::system_category(), operation);
  }

  // Media Foundation and source-resolution threads queue owned event values.
  // Only the platform thread that created the window may send them to Flutter.
  void Enqueue(Event event) {
    std::lock_guard<std::mutex> lock(mutex_);
    if (!sink_) return;
    pending_.push_back(std::move(event));
    if (pending_.size() == 1 && !PostMessageW(window_, kDrainMessage, 0, 0)) {
      std::fprintf(stderr, "[Audioplayers] Unable to post playback event: %lu\n",
                   GetLastError());
      pending_.clear();
    }
  }

  void Drain() {
    std::deque<Event> events;
    {
      std::lock_guard<std::mutex> lock(mutex_);
      events.swap(pending_);
    }
    for (const auto& event : events) event(*sink_);
  }

  static LRESULT CALLBACK WindowProc(HWND hwnd, UINT message, WPARAM wparam,
                                     LPARAM lparam) {
    if (message == WM_NCCREATE) {
      const auto* create = reinterpret_cast<const CREATESTRUCTW*>(lparam);
      SetWindowLongPtrW(hwnd, GWLP_USERDATA,
                        reinterpret_cast<LONG_PTR>(create->lpCreateParams));
    } else if (message == kDrainMessage) {
      auto* handler = reinterpret_cast<EventStreamHandler*>(
          GetWindowLongPtrW(hwnd, GWLP_USERDATA));
      if (handler) handler->Drain();
      return 0;
    }
    return DefWindowProcW(hwnd, message, wparam, lparam);
  }

  HWND window_ = nullptr;
  std::mutex mutex_;
  std::unique_ptr<EventSink<T>> sink_;
  std::deque<Event> pending_;
};
