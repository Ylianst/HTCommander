# Native CW spectral front end

`CwDecoder` defaults to a native-asset Goertzel front end on Windows, Linux,
macOS and Android. Web and iOS continue to use Dart. `useNative: false` or
`--define=HT_CW_DART=true` selects the Dart reference. The decoder's
`usingNative` getter reports the selected implementation. Custom configurations
above 4096 probes or 1,048,576 samples/window also retain the Dart reference.

Only the spectral arithmetic moves to native code. Dart still owns sample
buffering, overlapping-window placement, absolute center timestamps, amplitude
and purity calculation, noise-floor tracking, debounce, idle completion, timing
estimation and Morse text. Native calls return compact energy / maximum power /
peak-probe-index triples for at most 256 complete windows at a time; partial
windows remain buffered and `flush()` does not pad them. Each call uploads the
window span once rather than crossing FFI for individual probes or windows.
Small input chunks may still produce only one complete window.

Probe coefficients are computed once in Dart and copied to native storage.
SSE2 and AArch64 NEON run up to four independent pairs of double-precision
probes at a time, keeping recurrence state in registers across the window.
Other targets use a scalar recurrence. Probe reduction still runs in
frequency order, with no fast-math or fused multiply-add. Both backends skip
the probe work for silent windows without skipping envelope timestamps.
Native input and output storage are retained across calls and resets.
`dispose()` releases native storage immediately
without emitting pending text; a native finalizer covers abandoned decoders.
Calls after disposal throw. Native errors (allocation, invalid arguments,
non-finite samples) are explicit rather than silently switching backend.

At transmission end, the decoder fits a dit length to both marks and gaps.
The gap evidence distinguishes all-dit and all-dah messages, where mark
lengths alone cannot identify the sending speed. The timing fit limits the
influence of unusually long pauses and clipped edges.

The public low-level `NativeCw.analyze` result is a Dart-owned snapshot that
remains safe after another call or disposal. Inputs are staged in Dart before
accessing native storage, including when a custom list getter disposes the
workspace. Decoder callbacks may reset or dispose the decoder; processing stops
before consuming stale windows. Processing and allocation calls are non-leaf;
only the constant-time result-pointer getter is leaf.

## Hook integration

`src/hook/build.dart` imports `src/hook/cw.dart` and calls its
`buildCw(input, output)` helper within the Windows/Linux/macOS/Android guard.
It builds `native/cw_dsp.cpp`, tracks `native/cw_dsp.h`, and registers
`package:htcommander/cw_dsp`. Android links the static C++ runtime. No external
DSP dependency is required.

## Validation and measurement

From `src`:

```powershell
dart format lib\radio\cw_decoder.dart lib\radio\native_cw.dart lib\radio\native_cw_ffi.dart lib\radio\native_cw_stub.dart hook\cw.dart test\cw_decoder_test.dart test\native_cw_test.dart benchmark\cw_decoder_benchmark.dart
flutter test test\cw_decoder_test.dart test\native_cw_test.dart
flutter test --dart-define=HT_CW_DART=true test\cw_decoder_test.dart test\native_cw_test.dart
dart run benchmark\cw_decoder_benchmark.dart
```

Tests compare direct per-window native metrics with an independent Dart
recurrence (including odd probe counts), and compare decoder text, WPM and
tone through tiny/large chunks, idle completion, repeated flush and reset.
Signals include clean and off-grid tones, random noise, silence, keyed
out-of-band tones, competing tones, and all-dit/all-dah messages in noise.

The benchmark checks text/WPM/tone and chunk-size parity, then reports separate
Dart and native medians after two warmup runs. It includes 640-, 2048- and
65536-sample PCM blocks to expose batching effects. Construction/disposal are
outside the timed streaming interval; conversion, buffering and flush are
inside.

Local Windows x64 JIT medians for 12.48 seconds of input, 640 samples per block:

| Input | Previous native kernel | Current native kernel | Current Dart |
| --- | ---: | ---: | ---: |
| Keyed 700 Hz | 29.03 ms | 12.44 ms | 15.45 ms |
| White noise | 29.90 ms | 25.37 ms | 38.59 ms |
| Digital silence | 27.88 ms | 7.25 ms | 5.15 ms |

The benchmark's text/WPM/tone parity checks passed. These are synthetic inputs
and local timings; re-run on the target device in the same execution mode
before drawing performance comparisons.
