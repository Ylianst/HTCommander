# Vendored Data2G (FM profile)

Copies of upstream files plus `tools/data2g-apple-charconv.patch`,
applied by `python tools/vendor_data2g.py`. The patch keeps Data2G
buildable at the macOS 12 and iOS 15 deployment targets by using
locale-independent round-trip formatting for recorder JSON where
floating-point `std::to_chars` is unavailable. It does not affect the
modem protocol. HTCommander's C ABI shim is `native/data2g_fm_ffi.cpp`.

- Data2G: https://github.com/arodland/Data2G at `d1f9ff8a74c4cc4dbd26938ef1d3ad878d60d2f0`
- Data2G version: `1.0.0-beta4`
- Copied: `native/core/` without `rig/`, `monitor/` and the `audio/qt`,
  `audio/android`, `audio/miniaudio` backends, and without the
  `core/generated/` files that `profiles/fm/generated/` replaces; `native/profiles/fm/`;
  `native/third_party/pocketfft/`; `LICENSE`, `LICENSE_exception`, `LICENSE_ion`.
- zlib 1.3.2: deflate/inflate sources only (Data2G's `cmake/zlib.cmake` set),
  from `zlib-1.3.2.tar.gz`, sha256 `bb329a0a2cd0274d05519d61c667c062e06990d72e125ee2dfa8de64f0119d16`.

Licenses: Data2G is Artistic License 2.0 with the Data2G Interface
Exception (`LICENSE`, `LICENSE_exception`); parts derived from Ion are
Apache 2.0 (`LICENSE_ion`); pocketfft is BSD-3-Clause; zlib is the zlib license.
