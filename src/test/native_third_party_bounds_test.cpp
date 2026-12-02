#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <wil/cppwinrt.h>
#include <wil/resource.h>
#include <wil/result_macros.h>
#include <mfapi.h>
#include <mferror.h>
#include <functional>
#include <exception>
#include <cassert>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <limits>
#include <stdexcept>

#include "..\third_party\desktop_drop\windows\desktop_drop_windows_utils.h"
#include "..\third_party\audioplayers_windows\windows\MediaFoundationHelpers.h"
#include "..\third_party\audioplayers_windows\windows\audioplayers_helpers.h"

int main() {
  const std::wstring path = L"C:\\" + std::wstring(600, L'x') + L".wav";
  const size_t bytes = sizeof(DROPFILES) + (path.size() + 2) * sizeof(wchar_t);
  HGLOBAL memory = GlobalAlloc(GHND, bytes);
  assert(memory);
  auto* drop = static_cast<DROPFILES*>(GlobalLock(memory));
  assert(drop);
  drop->pFiles = sizeof(DROPFILES);
  drop->fWide = TRUE;
  memcpy(reinterpret_cast<char*>(drop) + sizeof(DROPFILES), path.c_str(),
         (path.size() + 1) * sizeof(wchar_t));
  GlobalUnlock(memory);
  assert(desktop_drop::FilePath(reinterpret_cast<HDROP>(memory), 0) == path);
  GlobalFree(memory);

  const wchar_t unterminated[] = {L'a', L'b', L'c'};
  assert(desktop_drop::ClipboardText(unterminated, sizeof(unterminated)) == L"abc");
  assert(desktop_drop::ClipboardText(unterminated, 1).empty());
  assert(desktop_drop::ClipboardText(nullptr, 8).empty());
  assert(desktop_drop::Utf8(L"").empty());
  assert(desktop_drop::Utf8(std::wstring(1, 0xD800)).empty());
  assert(desktop_drop::Utf8(L"a\u00E9") == "a\xC3\xA9");
  assert(ConvertSecondsToMs(std::numeric_limits<double>::quiet_NaN()) == 0);
  assert(ConvertSecondsToMs((std::numeric_limits<double>::max)()) == 0);
  assert(ConvertSecondsToMs(1.125) == 1125);

  auto apartment = wil::CoInitializeEx(COINIT_APARTMENTTHREADED);
  media::MFPlatformRef platform;
  platform.Startup();
  bool caught = false;
  try {
    media::RunSyncInMTA([] { throw std::runtime_error("work item failure"); });
  } catch (const std::runtime_error&) {
    caught = true;
  }
  assert(caught);
  bool completed = false;
  media::RunSyncInMTA([&] { completed = true; });
  assert(completed);
  std::cout << "Bundled drop bounds, media time and MTA failure tests passed\n";
}
