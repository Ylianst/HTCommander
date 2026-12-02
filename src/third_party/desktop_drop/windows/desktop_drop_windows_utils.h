#pragma once

#include <windows.h>
#include <shellapi.h>

#include <limits>
#include <string>
#include <vector>

namespace desktop_drop {

inline std::wstring FilePath(HDROP drop, UINT index) {
  const UINT length = DragQueryFileW(drop, index, nullptr, 0);
  if (length == 0 || length == (std::numeric_limits<UINT>::max)()) return {};
  std::vector<wchar_t> filename(static_cast<size_t>(length) + 1);
  if (DragQueryFileW(drop, index, filename.data(), length + 1) != length) return {};
  return std::wstring(filename.data(), length);
}

inline std::wstring ClipboardText(const wchar_t* data, size_t bytes) {
  if (!data) return {};
  const size_t capacity = bytes / sizeof(wchar_t);
  size_t length = 0;
  while (length < capacity && data[length] != L'\0') ++length;
  return std::wstring(data, length);
}

inline std::string Utf8(const std::wstring& text) {
  if (text.empty() || text.size() > static_cast<size_t>((std::numeric_limits<int>::max)())) return {};
  const int length = static_cast<int>(text.size());
  const int bytes = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS,
      text.data(), length, nullptr, 0, nullptr, nullptr);
  if (bytes <= 0) return {};
  std::string result(bytes, '\0');
  if (WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, text.data(), length,
      &result[0], bytes, nullptr, nullptr) != bytes) return {};
  return result;
}

}  // namespace desktop_drop
