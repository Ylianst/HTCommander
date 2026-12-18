// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:typed_data';

import 'native_receiver_types.dart';

bool get supported => false;

VardeFmReceiver createReceiver(int mode) =>
    throw UnsupportedError('VardeFM native receive is unavailable');

VardeFmRxResult decode(int mode, Float32List samples, int bStart) =>
    throw UnsupportedError('VardeFM native receive is unavailable');
