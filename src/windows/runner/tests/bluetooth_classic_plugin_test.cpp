// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
// Link the runner's Bluetooth, PCM output, playback and codec objects with the
// Flutter wrapper/import libraries, windowsapp.lib, winmm.lib, user32.lib and
// avrt.lib. Put windows\flutter\ephemeral on PATH for flutter_windows.dll.
// Uses a fake Flutter messenger; no RFCOMM connection or audio device is opened.
#include "..\bluetooth_classic_plugin.h"
#include "..\ble_availability.h"
#include "..\native_pcm_output.h"
#include "..\rfcomm_read.h"

#include <flutter/binary_messenger.h>
#include <flutter/method_result_functions.h>
#include <flutter/standard_method_codec.h>

#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <future>
#include <map>
#include <stdexcept>
#include <thread>

#define CHECK(condition)                                                  \
  do {                                                                    \
    if (!(condition)) {                                                   \
      std::fprintf(stderr, "FAILED line %d: %s\n", __LINE__, #condition);   \
      std::abort();                                                       \
    }                                                                     \
  } while (false)

namespace {
using EV = flutter::EncodableValue;
constexpr char kChannel[] = "com.htcommander/bluetooth_classic";

winrt::Windows::Foundation::IAsyncOperation<uint32_t> DelayedRead() {
  co_await winrt::resume_after(std::chrono::milliseconds(650));
  co_return 42;
}

void TestBleAvailability() {
  constexpr auto timeout = HRESULT_FROM_WIN32(ERROR_TIMEOUT);
  const auto lookup_timeout = []() -> bool {
    throw winrt::hresult_error(timeout, L"BLE connection-state lookup timed out");
  };
  const auto should_not_scan = []() -> bool {
    CHECK(false);
    return false;
  };
  CHECK(CheckBleAvailability([] { return true; }, should_not_scan));
  CHECK(!CheckBleAvailability([] { return false; }, [] { return false; }));
  CHECK(CheckBleAvailability(lookup_timeout, [] { return true; }));

  try {
    CheckBleAvailability(lookup_timeout, [] { return false; });
    CHECK(false);
  } catch (const winrt::hresult_error& error) {
    CHECK(error.code() == timeout);
  }

  try {
    CheckBleAvailability(lookup_timeout, []() -> bool {
      throw std::runtime_error("Adapter stopped scanning");
    });
    CHECK(false);
  } catch (const std::runtime_error& error) {
    CHECK(std::string(error.what()) == "Adapter stopped scanning");
  }

  try {
    CheckBleAvailability([]() -> bool { throw winrt::hresult_error(E_ACCESSDENIED); },
                         should_not_scan);
    CHECK(false);
  } catch (const winrt::hresult_error& error) {
    CHECK(error.code() == E_ACCESSDENIED);
  }
}

class Messenger : public flutter::BinaryMessenger {
 public:
  std::map<std::string, flutter::BinaryMessageHandler> handlers;

  void Send(const std::string&, const uint8_t*, size_t,
            flutter::BinaryReply = nullptr) const override {}

  void SetMessageHandler(const std::string& channel,
                         flutter::BinaryMessageHandler handler) override {
    if (handler) {
      handlers[channel] = std::move(handler);
    } else {
      handlers.erase(channel);
    }
  }

  void Call(const std::string& method, flutter::BinaryReply reply,
            std::unique_ptr<EV> arguments = nullptr) {
    const auto bytes = flutter::StandardMethodCodec::GetInstance()
                           .EncodeMethodCall(flutter::MethodCall<EV>(method, std::move(arguments)));
    // Keep the invoked handler alive while teardown unregisters its channel.
    const auto handler = handlers.at(kChannel);
    handler(bytes->data(), bytes->size(), std::move(reply));
  }
};
}  // namespace

int main() {
  using namespace std::chrono_literals;
  winrt::init_apartment();
  TestBleAvailability();
  std::atomic<bool> running{true};
  CHECK(WaitForRfcommRead(DelayedRead(), running) == 42);
  auto read = DelayedRead();
  running.store(false);
  CHECK(!WaitForRfcommRead(read, running));
  CHECK(read.Status() == winrt::Windows::Foundation::AsyncStatus::Canceled);
  winrt::uninit_apartment();

  Messenger messenger;
  auto output = std::make_shared<NativePcmOutput>();
  auto plugin = std::make_unique<BluetoothClassicPlugin>(&messenger, output);

  // StandardMethodCodec decodes null arguments as a null pointer, not a map.
  for (const auto* method : {"send", "sendAudio", "connect", "sendPreparedAudio"}) {
    bool rejected = false;
    messenger.Call(method, [&](const uint8_t* data, size_t length) {
      flutter::MethodResultFunctions<EV> result(
          [](const EV*) { std::abort(); },
          [&](const std::string& code, const std::string&, const EV*) {
            CHECK(code == "INVALID_ARGS");
            rejected = true;
          },
          [] { std::abort(); });
      CHECK(flutter::StandardMethodCodec::GetInstance()
                .DecodeAndProcessResponseEnvelope(data, length, &result));
    });
    CHECK(rejected);
  }

  for (const auto* method : {"connect", "disconnect", "send", "connectAudio",
                            "disconnectAudio", "sendAudio", "blePair", "bleUnpair"}) {
    for (const auto& arguments : {
             EV(42), EV(flutter::EncodableMap{{EV("address"), EV(42)}}),
             EV(flutter::EncodableMap{{EV("address"), EV("00:00:00:00:00:00")},
                                     {EV("data"), EV("not bytes")}})}) {
      if (std::holds_alternative<flutter::EncodableMap>(arguments) &&
          std::get<flutter::EncodableMap>(arguments).size() == 2 &&
          std::string(method) != "send" && std::string(method) != "sendAudio") continue;
      bool rejected = false;
      messenger.Call(method, [&](const uint8_t* data, size_t length) {
        flutter::MethodResultFunctions<EV> result(
            [](const EV*) { std::abort(); },
            [&](const std::string& code, const std::string&, const EV*) {
              CHECK(code == "INVALID_ARGS");
              rejected = true;
            }, [] { std::abort(); });
        CHECK(flutter::StandardMethodCodec::GetInstance()
                  .DecodeAndProcessResponseEnvelope(data, length, &result));
      }, std::make_unique<EV>(arguments));
      CHECK(rejected);
    }
  }

  // An availability reply is deliberately held in flight. Destruction must
  // join even this non-connection worker before invalidating its messenger.
  std::promise<void> entered;
  auto started = entered.get_future();
  std::promise<void> release;
  auto gate = release.get_future().share();
  std::atomic<bool> replied{false};
  std::atomic<bool> destroyed{false};
  messenger.Call("isAvailable", [&](const uint8_t*, size_t) {
    entered.set_value();
    gate.wait();
    CHECK(!destroyed.load());
    replied.store(true);
  });
  CHECK(started.wait_for(10s) == std::future_status::ready);
  std::thread unblock([&] {
    std::this_thread::sleep_for(50ms);
    CHECK(!destroyed.load());
    release.set_value();
  });
  plugin.reset();
  destroyed.store(true);
  CHECK(replied.load());
  unblock.join();
  CHECK(messenger.handlers.empty());
  std::puts("bluetooth_classic_plugin_test: passed");
}
