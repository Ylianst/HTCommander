#include "flutter_window.h"

#include <optional>
#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"
#include <desktop_multi_window/desktop_multi_window_plugin.h>

// Individual plugin headers so detached (secondary) windows can register every
// plugin needed by detached tabs. Keep this list in sync with the sub-window
// callback below.
#include <audioplayers_windows/audioplayers_windows_plugin.h>
#include <desktop_drop/desktop_drop_plugin.h>
#include <desktop_updater/desktop_updater_plugin_c_api.h>
#include <pasteboard/pasteboard_plugin.h>
#include <permission_handler_windows/permission_handler_windows_plugin.h>
#include <record_windows/record_windows_plugin_c_api.h>
#include <screen_retriever_windows/screen_retriever_windows_plugin_c_api.h>
#include <url_launcher_windows/url_launcher_windows.h>

namespace {

class DetachedWindowMessenger : public flutter::BinaryMessenger {
 public:
  DetachedWindowMessenger(flutter::BinaryMessenger* messenger,
                          FlutterDesktopMessengerRef native_messenger)
      : messenger_(messenger), native_messenger_(native_messenger) {}

  void Send(const std::string& channel, const uint8_t* message, size_t size,
            flutter::BinaryReply reply) const override {
    messenger_->Send(channel, message, size, std::move(reply));
  }

  void SetMessageHandler(const std::string& channel,
                         flutter::BinaryMessageHandler handler) override {
    // Flutter disconnects the messenger before destroying registrar-owned
    // plugins. At that point the engine can no longer dispatch these handlers.
    if (handler || FlutterDesktopMessengerIsAvailable(native_messenger_)) {
      messenger_->SetMessageHandler(channel, std::move(handler));
    }
  }

 private:
  flutter::BinaryMessenger* messenger_;
  FlutterDesktopMessengerRef native_messenger_;
};

class DetachedWindowPlugin : public flutter::Plugin {
 public:
  DetachedWindowPlugin(flutter::PluginRegistrarWindows* registrar,
                       FlutterDesktopMessengerRef native_messenger, HWND window)
      : registrar_(registrar),
        window_(window),
        messenger_(registrar->messenger(), native_messenger),
        channel_(&messenger_, "htcommander/detached_window",
                 &flutter::StandardMethodCodec::GetInstance()),
        pcm_(&messenger_),
        bluetooth_(&messenger_, pcm_.output()) {
    delegate_id_ = registrar_->RegisterTopLevelWindowProcDelegate(
        [this](HWND hwnd, UINT message, WPARAM, LPARAM)
            -> std::optional<LRESULT> {
          if (hwnd != window_ || message != WM_CLOSE || !prevent_close_) {
            return std::nullopt;
          }
          if (!close_requested_) {
            close_requested_ = true;
            channel_.InvokeMethod("closeRequested", nullptr);
          }
          return 0;
        });
    channel_.SetMethodCallHandler([this](const auto& call, auto result) {
      if (call.method_name() == "preventClose") {
        prevent_close_ = true;
        result->Success();
      } else if (call.method_name() == "close") {
        // Let the channel reply finish before tearing down its engine.
        if (!::PostMessageW(window_, WM_CLOSE, 0, 0)) {
          close_requested_ = false;
          result->Error("closeFailed", "Could not queue detached window close");
          return;
        }
        prevent_close_ = false;
        result->Success();
      } else {
        result->NotImplemented();
      }
    });
  }

  ~DetachedWindowPlugin() override {
    channel_.SetMethodCallHandler(nullptr);
    registrar_->UnregisterTopLevelWindowProcDelegate(delegate_id_);
  }

 private:
  flutter::PluginRegistrarWindows* registrar_;
  HWND window_;
  DetachedWindowMessenger messenger_;
  flutter::MethodChannel<> channel_;
  PcmPlayerPlugin pcm_;
  BluetoothClassicPlugin bluetooth_;
  int delegate_id_;
  bool prevent_close_ = false;
  bool close_requested_ = false;
};

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  pcm_player_plugin_ = std::make_unique<PcmPlayerPlugin>(
      flutter_controller_->engine()->messenger());
  bluetooth_plugin_ = std::make_unique<BluetoothClassicPlugin>(
      flutter_controller_->engine()->messenger(), pcm_player_plugin_->output());
  tts_plugin_ = std::make_unique<TtsPlugin>(
      flutter_controller_->engine()->messenger());

  // Detached tabs open in secondary windows created by desktop_multi_window.
  // Those windows run in their own Flutter engine, which does NOT get plugins
  // registered automatically - so record, file_picker, etc. would throw
  // MissingPluginException and crash the detached window. Register the plugins
  // (and the app-specific native plugins) for every sub-window as it is
  // created.
  //
  // IMPORTANT: window_manager is deliberately NOT registered for sub-windows.
  // Its Windows plugin keeps its Flutter MethodChannel in a single
  // process-global variable that RegisterWithRegistrar overwrites on every
  // call. Registering it here would rebind that global channel to the
  // sub-window's engine, so the MAIN window's WM_CLOSE handler would emit its
  // "close" event to the wrong (or, once the detached window is closed,
  // destroyed) engine. Because the main window uses setPreventClose(true), it
  // would then silently refuse to close after a tab was detached. Use a
  // per-engine close handler for detached windows instead.
  DesktopMultiWindowSetWindowCreatedCallback([](void* controller) {
    auto* view_controller =
        reinterpret_cast<flutter::FlutterViewController*>(controller);
    auto* engine = view_controller->engine();
    HWND window =
        ::GetAncestor(view_controller->view()->GetNativeWindow(), GA_ROOT);
    ::SetWindowTextW(window, L"HTCommander - Detached Tab");

    // Skip window_manager and flutter_tts: their channels are process-global,
    // and detached tabs do not use the Windows flutter_tts backend.
    AudioplayersWindowsPluginRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("AudioplayersWindowsPlugin"));
    DesktopDropPluginRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("DesktopDropPlugin"));
    DesktopMultiWindowPluginRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("DesktopMultiWindowPlugin"));
    DesktopUpdaterPluginCApiRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("DesktopUpdaterPluginCApi"));
    PasteboardPluginRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("PasteboardPlugin"));
    PermissionHandlerWindowsPluginRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("PermissionHandlerWindowsPlugin"));
    RecordWindowsPluginCApiRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("RecordWindowsPluginCApi"));
    ScreenRetrieverWindowsPluginCApiRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("ScreenRetrieverWindowsPluginCApi"));
    UrlLauncherWindowsRegisterWithRegistrar(
        engine->GetRegistrarForPlugin("UrlLauncherWindows"));

    auto native_registrar = engine->GetRegistrarForPlugin("DetachedWindowPlugin");
    auto* registrar = flutter::PluginRegistrarManager::GetInstance()
                          ->GetRegistrar<flutter::PluginRegistrarWindows>(
                              native_registrar);
    registrar->AddPlugin(std::make_unique<DetachedWindowPlugin>(
        registrar, FlutterDesktopPluginRegistrarGetMessenger(native_registrar),
        window));
  });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  bluetooth_plugin_.reset();
  pcm_player_plugin_.reset();
  tts_plugin_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      if (flutter_controller_) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
