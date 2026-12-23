// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
/// The Data2G FM station (the vendored upstream C++ core behind our C ABI,
/// native/data2g_fm_ffi.h). Used from the modem isolate only.
library;

export 'data2g_native_stub.dart'
    if (dart.library.ffi) 'data2g_native_ffi.dart';
export 'data2g_types.dart';
