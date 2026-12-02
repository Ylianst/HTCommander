// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
// Build with the Flutter wrapper/import libraries, sapi.lib, ole32.lib and
// user32.lib. Including the implementation also exercises numeric input bounds.
#include "..\tts_plugin.cpp"
#include <flutter/method_result_functions.h>
#include <cstdlib>
#include <map>

#define CHECK(condition) do { if (!(condition)) std::abort(); } while (false)

namespace {
class Messenger : public flutter::BinaryMessenger {
 public:
  std::map<std::string, flutter::BinaryMessageHandler> handlers;
  void Send(const std::string&, const uint8_t*, size_t,
            flutter::BinaryReply = nullptr) const override {}
  void SetMessageHandler(const std::string& channel,
                         flutter::BinaryMessageHandler handler) override {
    if (handler) handlers[channel] = std::move(handler);
    else handlers.erase(channel);
  }
  void Call(const std::string& method, flutter::BinaryReply reply,
            std::unique_ptr<EncodableValue> arguments = nullptr) {
    const auto bytes = flutter::StandardMethodCodec::GetInstance()
        .EncodeMethodCall(flutter::MethodCall<EncodableValue>(
            method, std::move(arguments)));
    handlers.at("com.htcommander/tts")(
        bytes->data(), bytes->size(), std::move(reply));
  }
};
}

int main() {
  CHECK(RateToSapi(std::numeric_limits<double>::infinity()) == 0);
  CHECK(RateToSapi(1e300) == 10);
  CHECK(BuildPitchXml(L"x", std::numeric_limits<double>::quiet_NaN()) ==
        L"<pitch absmiddle=\"0\">x</pitch>");

  Messenger messenger;
  auto plugin = std::make_unique<TtsPlugin>(&messenger);
  for (const auto* method : {"getVoices", "preview", "stopPreview", "synthesize"}) {
    bool replied = false;
    messenger.Call(method, [&](const uint8_t* data, size_t length) {
      flutter::MethodResultFunctions<EncodableValue> result(
          [&](const EncodableValue*) { replied = true; },
          [](const std::string&, const std::string&, const EncodableValue*) {
            std::abort();
          }, [] { std::abort(); });
      CHECK(flutter::StandardMethodCodec::GetInstance()
          .DecodeAndProcessResponseEnvelope(data, length, &result));
    });
    CHECK(replied);
  }
  // No message pumping: teardown must join the worker and resolve its posted
  // result before destroying the reply window/messenger.
  bool disconnected = false;
  messenger.Call("synthesize", [&](const uint8_t* data, size_t length) {
    flutter::MethodResultFunctions<EncodableValue> result(
        [](const EncodableValue*) { std::abort(); },
        [&](const std::string& code, const std::string&, const EncodableValue*) {
          CHECK(code == "DISCONNECTED");
          CHECK(!disconnected);
          disconnected = true;
        }, [] { std::abort(); });
    CHECK(flutter::StandardMethodCodec::GetInstance()
        .DecodeAndProcessResponseEnvelope(data, length, &result));
  },
      std::make_unique<EncodableValue>(EncodableMap{
          {EncodableValue("text"), EncodableValue("Hello")}}));
  plugin.reset();
  CHECK(disconnected);
  CHECK(messenger.handlers.empty());
  MSG message;
  while (PeekMessageW(&message, nullptr, 0, 0, PM_REMOVE)) {
    TranslateMessage(&message);
    DispatchMessageW(&message);
  }
  std::puts("tts_plugin_test: passed");
}
