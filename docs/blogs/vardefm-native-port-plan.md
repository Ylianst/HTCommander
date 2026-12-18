# Porting VardeFM Into HTCommander: Dart Link, Native SIMD Modem

*Engineering status, December 18, 2026. Based on VardeFM revision `747c319`
(workspace version 0.3.3 plus unreleased changes) and HTCommander revision
`d01d238`. The modem is now wired into HTCommander, but interoperability and
on-air operation have not yet been verified.*

[VardeFM](https://github.com/notepid/vardeFM) is an open FM data modem: adaptive
OFDM, LDPC forward error correction, and a reliable connected byte stream with
VardeFM-specific digipeating. Our
[first VardeFM article](vardefm-integration-plan.md) explained how the protocol
works and compared three ways of bringing it into HTCommander. It leaned
towards linking the upstream Rust code.

This article picks a different route, the one we already took with XARA and
DART:

> **Port VardeFM into HTCommander. The link layer and station go into Dart.
> The modem's numerical core (OFDM, LDPC, burst detection, demodulation) goes
> into C++, using SSE2/NEON SIMD with a scalar fallback, built by our existing
> native-assets hook. The pinned upstream Rust code is the test oracle, not
> part of the build.**

The on-air facts from the first article still hold. VardeFM speaks a
VARA-compatible *host* interface but its own *waveform*: both ends need
VardeFM, and it is a new modem next to AFSK, PSK, DART, and XARA, not a mode of
XARA.

## Implementation status

The [native FEC and wire framing](../../src/native/vardefm_ldpc.cpp), plus the
[OFDM transmitter](../../src/native/vardefm_ofdm.cpp), now build with
HTCommander's native-assets hook. The
[Dart transmitter](../../src/lib/hamlib/vardefm/native_modulator.dart)
returns a complete narrow- or wide-mode 48 kHz burst. The
[Dart streaming receiver](../../src/lib/hamlib/vardefm/native_receiver.dart)
takes consecutive chunks of 48 kHz audio and returns finished bursts with
CRC-checked headers, payload bytes, per-codeword validity, SNR, and the burst
end sample. The
[native tests](../../src/test/vardefm_native_fec_test.dart) pin all five
upstream graph hashes and check header/payload slot order, CRC rejection,
scalar/SIMD decoder parity, both mode lengths, all seven levels, header-only
bursts, and both Dart wrappers. From `src`, run
`flutter test test/vardefm_native_fec_test.dart` without a Rust toolchain.

An independent NumPy FFT receiver recovered each emitted narrow/wide
header and payload at every level after channel estimation from preamble B.
This checks the complete TX mapping, but it is a local round-trip—not yet a
comparison with upstream-generated audio or an on-air test.

The transmitter includes the seeded leader and preambles, pilot table, tilt,
RMS scaling, low-pass shaping and clip-and-filter. Its float32 radix-2 FFT is
currently scalar. An
[exact-position receive path](../../src/native/vardefm_rx.cpp) now demodulates
the header and payload, tracks pilots, estimates noise, and uses the native FEC
decoder. It recovers every single-codeword mode/level round-trip and a noisy
five-codeword wide 16QAM/SIMD batch.

The [streaming receive path](../../src/native/vardefm_rx.cpp) adds a bounded
sample buffer, filtered Schmidl-Cox detection, and SSE2/NEON preamble-B timing
correlation with a scalar fallback. It decodes the header once while waiting
for the payload. Carrier sense learns the background, ignores sub-tones, and
holds busy for pending data or an unknown burst kind without hiding the next
known frame. Tests cover back-to-back bursts at maximum codeword counts for
16QAM in both modes, fragmented and bulk input, and reset across audio gaps.
These are native loopbacks, not upstream interoperability tests. The optional
matched-filter detector, rescue passes, and channel/fading acceptance against
Rust fixtures remain to do.

On one Windows x64 development machine, a warmed-up batch of 24 synthetic
failing payload codewords (all 50 iterations) took about 15 ms with SSE2 versus
105–131 ms in native scalar code, depending on the code rate. These are medians
over seven runs per rate and path. This measures **LDPC only**, not waveform
processing, rescue passes, or the end-to-end decode-delay target. NEON is
implemented but has not been validated on ARM64.

An initial [Dart direct-mode link engine](../../src/lib/hamlib/vardefm/vardefm_link.dart)
now covers VFM1 connect/accept, the ConnectAck calls payload, segmented byte
transfer, cumulative and per-codeword acknowledgements, retry after a lost
response, and the Disc/DiscAck exchange (including answering a repeated Disc
after a lost DiscAck). Deterministic two-peer tests cover connect, data,
acknowledgement, unrelated session IDs, retry, and disconnect. The caller also
waits for the called station's first response after ConnectAck, as upstream
does.

The [station wrapper](../../src/lib/hamlib/vardefm/vardefm_station.dart) now
joins that link state machine to native burst modulation and streaming receive
on a host-advanced 48 kHz timeline. A native two-station loopback test decodes
the actual ConnectReq and ConnectAck waveforms. This checks more than the link
unit test, but it is still our own transmitter and receiver, not an upstream
interoperability test.

The [radio adapter](../../src/lib/radio/vardefm_modem.dart) now runs that
station in an isolate, converts the radio's 32 kHz PCM16 stream to and from the
48 kHz station clock, and exposes connect/send/disconnect/abort/listen
commands. `SoftwareModem` creates it per radio, forwards audio and carrier
state, publishes link/data events, and sends generated PCM through the existing
radio audio transmit path. VardeFM is selectable in the software-modem menu and
as a Terminal contact protocol. Its connected bytes stay out of AX.25 packet
capture and packet modulation; ordinary packet traffic continues through the
radio's hardware TNC.

With VardeFM selected, the Audio tab's **Signal Analysis** toggle shows SNR,
codeword CRC results, and the equalized I/Q constellation of the last received
burst with a valid header. Header-only bursts show the BPSK header constellation.
The decoder captures constellation points only while analysis is enabled.

The software-modem loopback test now connects two VardeFM isolates over
simulated radio PCM and verifies bidirectional stream bytes. The Terminal
handler test also checks its connect/send/disconnect command routing. These
tests validate the app path in-process, not Bluetooth playback timing or a
connection with an unmodified upstream station.
Terminal currently supports outgoing VardeFM contacts; VardeFM listening and
incoming BBS sessions are not wired yet.

This is deliberately not yet described as full link interoperability. The
current direct-link slice does not yet include upstream's collision retry slots,
busy-channel deadlines, complete retry/disconnect behavior, predicted-SNR
adaptation, or routed digipeating. The adapter's transmit-completion timing is
still estimated rather than driven by actual Bluetooth playback progress.
Bluetooth-path timing and interoperability with an unmodified upstream station
still need verification, so this is not yet a claim of on-air compatibility.

## What changed upstream since the first plan

VardeFM has moved about 200 commits since revision `0061388`. Several changes
matter here:

| Change | Where | Why it matters to us |
|---|---|---|
| `vardefm-engine` and a thread-free C ABI, `vardefm-ffi` | 0.3.3, [EMBEDDING.md][v-embedding], [vardefm.h][v-header] | The first plan said no FFI existed. Now there is one, so we have to explain why we are not using it (below). Its clock contract is still the right model for our port. |
| Rescue passes for 16QAM/64QAM | 0.3.3, [modem `lib.rs`][v-modem] | A burst with failures can decode its payload up to three times. This sets our worst-case CPU budget. |
| Matched-filter burst detector | Unreleased, [ofdm.rs][v-ofdm] | A second detector that finds weaker narrow-mode bursts, using FFT overlap-save correlation. It is a good SIMD target. |
| Retry slots for collisions | Unreleased, [PROTOCOL.md §3.2][v-protocol] | Timing only, still on-air compatible with 0.3.0-0.3.3. It must be part of our link port. |
| Frame end fix (#112) | Unreleased | The receiver now finds a burst that starts right after another. We port the fixed behavior. |
| License | [README][v-readme] | 0.3.3 and later are `MIT OR Apache-2.0`. Releases up to 0.3.2 were GPL-3.0-or-later. We port from the dual-licensed revision only. |

The protocol is still marked **draft v0**. Until 1.0, a minor-version bump means
an on-air change, and both stations must run the same minor version. We pin the
revision we port and track upstream changes against a source-to-port map, as we
do for XARA.

## Why port instead of linking `vardefm-ffi`?

The new C ABI is well designed. It has no threads or wall clock of its own,
time advances only by the audio samples it is fed, and panics stop at the
boundary. It is a credible option, and the Dart engine interface below is
designed so it could become a second backend. We still prefer a port as the
product path:

- **One native toolchain.** Every native component in HTCommander (radio audio
  codec, XARA, DART, packet modem, SSTV, CW, GSM, telemetry, SGP4, Reed-Solomon)
  is C/C++ built by `native_toolchain_c` from [hook/build.dart](../../src/hook/build.dart).
  Linking Rust would add `cargo`, rustup targets for Windows/Linux/macOS and
  every Android ABI, and cross-linking from the hook into every contributor and
  CI setup. The workstation this plan was written on does not even have
  `cargo` installed.
- **Same performance rules as our other modems.** Baseline SSE2 on x86-64, NEON
  on ARM64, scalar elsewhere, no AVX requirement, no fast-math, deterministic
  floating-point flags, an environment switch to disable SIMD, bounded FFI
  calls, and crash-hardening tests. A port lets us apply these rules and share
  kernels (FFT, resampling, PCM conversion) with XARA and DART.
- **The radio path is ours anyway.** The C ABI expects a sound card and PTT line.
  We have Bluetooth SBC audio, squelch-gated receive runs, radio-global transmit
  arbitration, and a receiving gate from `AudioDataStart`/`AudioDataEnd`. The
  adapter we need is mostly the same either way, and keeping the link layer in
  Dart lets it see those signals directly.
- **Precedent.** XARA was also an upstream Rust modem. The
  [XARA plan](xara-modem-integration-plan.md) ported it, then moved its hot paths
  to [C++ kernels](../../src/native/xara_dsp.cpp). In that first native step,
  XARA's receiver became about 3.0x/3.8x faster than the Dart reference
  (narrow/wide), and SIMD added about 17%/15% on top of native scalar code.

The cost is real: we maintain a port of a draft protocol. The mitigation is the
same as XARA's: pinned reference fixtures, exact checks wherever the arithmetic
allows them, a written source-to-port map, and interop tests against unmodified
upstream builds.

## Where the CPU time goes

VardeFM receives at 48 kHz. It detects a burst, decodes its header, waits for
the whole payload, and only then decodes the payload. **The reply waits for that
decode.** The peer answers 0.2 s after decoding finishes and retries after 1.2 s
without an answer. Upstream's own [`vardefm bench`][v-bench] grades a computer
by *decode delay*, the time from the end of a burst to its decoded result:
0.5 s or less is fine, and above 0.8 s replies may arrive too late.

On HTCommander the budget is tighter. Our reply also has to pass through
resampling, SBC encoding, Bluetooth buffering, and radio key-up before the peer
hears it. Every millisecond saved in decoding is margin for the radio path.

The payload work per burst follows from the protocol tables. Each codeword is
2400 coded bits, and a burst carries at most 24 codewords and 4 s of payload:

| Level | Modulation / rate | Narrow: symbols per codeword, max codewords | Wide: symbols per codeword, max codewords | Decode passes |
|---|---|---:|---:|---:|
| 0 | BPSK 1/2 | 60, 2 | 48, 6 | 1 |
| 1 | QPSK 1/2 | 30, 5 | 24, 13 | 1 |
| 2 | QPSK 3/4 | 30, 5 | 24, 13 | 1 |
| 3 | 16QAM 1/2 | 15, 11 | 12, 24 | up to 3 |
| 4 | 16QAM 3/4 | 15, 11 | 12, 24 | up to 3 |
| 5 | 64QAM 2/3 | 10, 16 | 8, 24 | up to 3 |
| 6 | 64QAM 5/6 | 10, 16 | 8, 24 | up to 3 |

The worst case is a failing wide 16QAM/64QAM burst. That is 24 codewords at the
full 50 layered min-sum iterations, followed by up to two rescue passes over the
codewords that still fail. Each payload graph has about 8,700-9,300 edges:

| Code (n, k) | Information edges | Parity edges | Total edges |
|---|---:|---:|---:|
| Header (400, 96) | 624 | 607 | 1,231 |
| Payload (2400, 1200) | 6,300 | 2,399 | 8,699 |
| Payload (2400, 1600) | 7,400 | 1,599 | 8,999 |
| Payload (2400, 1800) | 7,950 | 1,199 | 9,149 |
| Payload (2400, 2000) | 8,500 | 799 | 9,299 |

So LDPC decoding is the main payload cost. Listening to an empty channel costs
much less, but that cost is paid all the time: filtering and the Schmidl-Cox
running sums on every sample, and preamble-B fine timing (up to
`(2*3*ncp+1) * nfft` multiply-adds, about 787 k in narrow mode) at every
candidate plateau. The matched-filter detector adds an overlap-save FFT
correlation: 8192-point FFTs in narrow mode, 4096-point in wide.

Upstream spreads codewords across a burst's decode threads, by default one per
CPU core. We aim to get the same speed on one isolate thread with SIMD first,
then add threads only where measurements show we need them.

## The split: Dart above the burst, native below

VardeFM's crates already draw the line for us. Everything up to "bytes in a
burst ↔ 48 kHz float audio" is numerical work. Everything above it is state
machines and timers.

```text
            Terminal / Winlink B2F / BBS (unchanged)
                          |
       per-radio connected-stream commands and events
                          |
 ------------------- Dart (VardeFM isolate) -------------------
   host command parser      <- vardefm-engine/host.rs
   Station + engine clock   <- vardefm-engine/station.rs, engine.rs
   Link: ARQ, retry slots,  <- vardefm-link (lib, rx, tx, timing, digi)
         digipeating, rate adaptation
   Header pack/unpack, CRC  <- vardefm-modem/header.rs, vardefm-fec/crc.rs
                          |   12 header bytes + codeword bytes
 ----------------- C++ (ht_vardefm_dsp, SIMD) -----------------
   Burst modulator          <- vardefm-modem Modem::modulate
     scramble, LDPC encode, interleave, QAM map, OFDM IFFT,
     tilt, level RMS, clip-and-filter
   Burst receiver           <- vardefm-modem Receiver, BusyDetector
     sanitize, detection filters, Schmidl-Cox / matched filter,
     preamble-B timing, FFT demod, channel estimate, pilot
     tracking, noise model, LLR demap, deinterleave,
     LDPC decode, rescue passes, CRC-32
   LDPC graph construction  <- vardefm-fec/ldpc.rs (PEG)
                          |   48 kHz float32
 ------------------- Dart radio adapter -------------------
   48 <-> 32 kHz resampling, PCM16, jitter buffer, TX job tracking
                          |
           existing audio engine -> SBC -> Bluetooth -> radio
```

This boundary is coarser than DART's or XARA's, where framing stayed in Dart and
only individual kernels were native. There are two reasons.

1. **Float32 fidelity.** VardeFM computes in `f32` almost everywhere. Dart
   arithmetic is double precision, so a Dart port of the demodulator would round
   differently from the reference at every step. Keeping the whole chain from
   audio to LLRs to bits in native `float` lets us match upstream closely and
   keep upstream's few deliberate `f64` accumulators (the Schmidl-Cox sums and
   matched-filter energy) where upstream has them.
2. **Fewer FFI crossings.** One `push(samples)` call returning finished bursts,
   and one `modulate(header, payload)` call returning a burst, replace thousands
   of per-symbol calls. Native objects own their buffers and are freed by
   finalizers. As in our other kernels, no caller pointer is kept between calls.

Float32 has a SIMD bonus too: SSE2 and NEON registers hold **four** `float` lanes,
compared with two `double` lanes in the XARA and DART kernels.

We do **not** plan a pure-Dart numerical fallback. VardeFM will be offered where
the native hook builds and the radio audio path exists: Windows, Linux, macOS,
and Android. Web and iOS will show the mode as unavailable instead of running a
slow second implementation. The native **scalar** path stays as the reference
that the SIMD paths are checked against.

## SIMD plan, kernel by kernel

The main rule is **vectorize across independent work items, not within one
sum.** If each SIMD lane runs exactly the scalar sequence of operations on its
own item, SIMD output is bit-identical to scalar output. That turns SIMD
correctness into an exact test rather than a tolerance argument. XARA's
correlator uses the same trick. It requires `/fp:strict` on MSVC and
`-ffp-contract=off` elsewhere, as our existing hooks already set, so the compiler
does not fuse multiplies and adds differently from lane to lane.

### 1. LDPC decoding: one codeword per lane

This is the most important kernel. Every payload codeword in a burst uses the
**same graph**, so four codewords can be decoded in lockstep, one per lane:

- **Layout:** LLRs, running totals, and check messages are stored interleaved
  by lane (`total[var * 4 + lane]`, `r[edge * 4 + lane]`). The graph's CSR arrays
  (`check_ptr`, `check_vars`) are shared, so every lane walks the same edges
  with one set of index loads.
- **Arithmetic:** `v = total - r`, `|v|`, two-minimum tracking with strict `<`,
  sign parity, `max(0, min - 0.5)`, and the write-back `total = q + new` are all
  exact per-lane operations. A lane gives exactly the result scalar code would
  give for that codeword. That includes the first-index tie rule for the
  minimum, which a lane-wise compare-and-blend reproduces.
- **Early exit:** upstream checks parity after every iteration and returns as
  soon as the codeword is valid. In the vector version, each lane's parity check
  runs after each iteration. A converged lane copies out its hard decision and is
  masked from then on. The group stops when every lane has converged or 50
  iterations have run. A converged lane may keep computing harmlessly, but its
  saved result is never overwritten.
- **NaN/edge semantics:** Scalar and SIMD min/max operations differ in how
  they handle NaN. The native FEC ABI clamps finite and infinite LLRs to ±40
  as upstream does but explicitly rejects NaN LLRs. Tests deliberately
  exercise infinity clipping and NaN rejection.
- **Batching:** a burst's codewords are packed four at a time: 24 codewords make
  6 groups, and a 5-codeword QPSK burst makes one full group and one with a
  single live lane. Rescue passes repack only the codewords still failing.
  Header decoding is a single codeword and uses the scalar path.
- **Memory:** per group, about 9.3 k edges × 4 lanes × 4 bytes ≈ 149 KiB of
  messages plus 38 KiB of totals. This is reused across bursts, held per code
  rate, and allocated on first use.

AVX2 could run eight lanes, but HTCommander does not require AVX. If profiling
on desktop justifies it, an AVX2 path would be chosen at run time through
`cpuid`, behind the same bit-identity tests, and never assumed at build time.

If an Android phone still misses the decode-delay budget with SIMD alone, the
next step is a small **persistent** native worker pool (no thread creation per
burst) that splits the groups. It would be capped by a `decode_threads`-style
setting, as upstream does. We will measure before adding it.

### 2. LLR demapping: one constellation point per lane

Max-log demapping at 64QAM compares each axis value with all 8 PAM levels for
each of the 3 bits on that axis. That makes many small, independent
calculations, so four received points go through each step at once. The noise
variance per point (`noise_var[carrier] * symbol_noise_scale[symbol]`) is
computed the same way as upstream. The **rescue** demapper, which only counts the
levels that agree with known bits, uses the same loop with per-lane masks built
from the known-bit words. Points whose bits are all known produce zeros without
being demapped, as upstream does.

Deinterleaving is a gather through the burst-wide Fisher-Yates permutation. It
is memory-bound, so we cache the permutation per codeword count instead of
regenerating it for every burst as upstream does. Scrambling sequences are also
cached per codeword index.

### 3. Preamble-B fine timing: one candidate offset per lane

At each Schmidl-Cox plateau, upstream correlates `nfft` filtered samples against
the preamble-B template at every offset within ±3 cyclic prefixes, computing
energy and dot product in one sequential `f32` pass. Neighboring offsets
are independent, so four offsets are computed together. Each lane loads the
template value once and four adjacent audio samples, keeping upstream's
summation order in every lane. This kernel matters because it runs on every
plateau, including false ones from noise, voice, and squelch tails.

### 4. FFTs and the matched filter

VardeFM uses FFTs of 1024 (narrow) or 512 (wide) points for every OFDM symbol,
and 8192/4096 points for matched-filter detection. All inputs are real. We will
write a `float` split real/imaginary radix-2/4 FFT with precomputed twiddles in
the same style as the existing XARA FFT, vectorizing across independent
butterflies, so SIMD and scalar FFTs give bit-identical results. Real-input
transforms will use the standard half-length complex packing.

Our FFT will not round exactly like `rustfft`. That is fine: comparisons with
upstream use tolerances and decode results, while comparisons between our own
SIMD and scalar paths stay exact.

The matched filter's spectral product (input spectrum times the conjugated
template spectrum) is a straightforward four-lane complex multiply. The running
window energy stays in scalar `double`, as upstream has it.

### 5. Transmit path

Modulating a burst means one IFFT per symbol, the per-carrier tilt, RMS scaling
for the level, and clip-and-filter. Clip-and-filter applies a 4th-order
Butterworth low-pass forwards and backwards, twice, to the part that clipping
would remove, then clamps. The IIR filters run sample by sample, so SIMD helps
mainly with the IFFTs, the RMS measurement, and the clip residual. A burst lasts
at most about 4.5 s (216 k samples), and transmit happens at most once per turn,
so scalar code is acceptable where vectorizing does not help.

The 48 → 32 kHz conversion for the radio, and 32 → 48 kHz on receive, reuse the
existing SIMD streaming polyphase resampler that XARA already uses.

### 6. What stays scalar on purpose

- **IIR detection and busy filters.** These are 8th-order high-pass filters
  (narrow and wide), a 4th-order low-pass in wide mode, and the busy detector's
  band filter. Each output depends on the previous one, and the total work is a
  few hundred thousand biquad steps per second. They run natively and in order.
- **Schmidl-Cox running sums.** A sequential `double` recurrence, kept exactly
  as upstream has it.
- **PEG graph construction.** This is a protocol rule (§2.4): both ends must build
  identical graphs. The C++ port follows upstream's bit-set breadth-first search
  exactly and is checked against upstream's pinned FNV-1a graph hashes
  (`construction_is_stable`). Graphs are built once per process and shared by
  every radio. If building them at startup is too slow on Android, we will check
  in the generated CSR tables, about 9-10 k `uint16` edges per code, and keep the
  hash test as their guard.

## Native interface

The [native header](../../src/native/vardefm_dsp.h) defines a stateless
transmitter and a single-owner streaming receiver configured by bandwidth.
Each native push accepts at most 4,096 samples and fills one caller-owned
result. Dart splits larger chunks and drains all ready bursts. Reset drops
partial reception after an audio discontinuity while keeping the receiver's
sample count monotonic.

The receiver reads only the header fields it needs for decoding (kind, level,
and codeword count) and hands the 12 CRC-checked bytes to Dart. The future
Dart link layer will own the full header type. Peak and RMS dBFS, which
upstream includes in its receive reports, are not exposed yet.

Errors are returned as values and also written as a function-named stderr
diagnostic, as in our other kernels. Dart surfaces them as modem failures and
never silently falls back. `HT_VARDEFM_SCALAR=true` (environment variable or
Dart define) turns SIMD off while keeping the native code, as
`HT_XARA_SCALAR` and `HT_DART_SCALAR` do today.

## The Dart side

### A port of the link, station, and engine

The link layer is about 100 KB of Rust: session state, ARQ with selective
codeword bitmaps, 24-bit offsets, rate adaptation using each level's predicted
SNR, retry slots and randomized backoff, busy-channel deferral, keepalives,
graceful and abort disconnects with deadlines, and two-hop digipeating with
void segments. None of it is numerically heavy, all of it is about timing, and
its upstream tests are thorough. We port it to Dart close to line for line and
keep upstream's names, so later upstream fixes can be mapped across.

The initial Dart protocol foundation is now in
[vardefm_protocol.dart](../../src/lib/hamlib/vardefm/vardefm_protocol.dart):
CRC-16 header packing (including future/unknown kinds), call-sign and VARA
command parsing, direct/routed connect payloads, segment/void-codeword
encoding, and wrapped 24-bit offset expansion. Its fixture tests pin header
bytes to the upstream layout. The session, ARQ/timing, station and engine
state machines are still to be ported; this parser does not make the modem
selectable by itself.

The engine contract comes straight from the C ABI, because it already fits a
host that owns the audio:

- **One sample clock.** Time advances only by samples given to `rxAudio` plus
  `advance`. While keyed, or when squelch delivers no audio, the adapter calls
  `advance` so the PTT tail and watchdog still run.
- **`txPlayed(total)`.** Un-keying happens after the burst has actually played,
  plus `txtail`. The watchdog fires at burst length + 3 s. Flushed samples never
  count as played.
- **Host lines and data.** The same `CONNECT`/`DISCONNECT`/`ABORT`/`LISTEN`/`MYCALL`
  vocabulary and `CONNECTED`/`DISCONNECTED`/`PENDING`/`BUFFER` events, delivered
  as in-process messages rather than over TCP sockets.

We define this as a small Dart interface, `VardeFmEngine`. The port implements it.
A desktop-only test backend could implement the same interface over an
upstream-built `libvardefm` for interop runs, without affecting the product
build.

### Fitting HTCommander's radio path

This part follows the [first article](vardefm-integration-plan.md#the-hard-part-is-the-radio-clock)
and the [XARA integration](xara-modem-integration-plan.md). In short:

- `SoftwareModemMode.vardefm` is **appended** to the enum, with its own settings
  (narrow/wide, maximum level, leader/txdelay, tail, detector, drive). Persisted
  values and contact protocols are appended, never renumbered.
- A `VardeFmModem` isolate wrapper modeled on
  [xara_modem.dart](../../src/lib/radio/xara_modem.dart) owns the engine and the
  native objects. It exchanges 32 kHz PCM16, commands, and events with
  [software_modem.dart](../../src/lib/radio/software_modem.dart).
- **Receive:** resample 32 → 48 kHz in a stream, absorb jitter with a bounded
  buffer, and fill squelch gaps with zeros as XARA does. Feed the radio's
  receiving state into VardeFM's busy decision as well as its own in-band busy
  detector.
- **Transmit:** VardeFM's leader replaces silent pre-roll. Bursts go out
  through `TransmitVoicePCM` with `IsDataFrame: true`. `txPlayed` is driven
  from the Bluetooth sender's real progress plus a measured, configurable radio
  latency (like XARA's `TxLatencyMs`), **never** from the moment the PCM was
  queued.
- **Streams, not packets:** terminal and Winlink bytes go straight into the
  connected stream. VardeFM uses its own broker events and capture frame type,
  not XARA's, and never enters the AX.25 path. Unsupported VARA commands
  (`CHAT`, `COMPRESSION`, `BW…`, CQ, `SN`) get no UI.

Narrow mode comes first. Wide mode needs the flat 9600-baud data port, so it
stays experimental until we have measured it.

## Proposed layout

```text
src/native/vardefm_dsp.h           C ABI (above)
src/native/vardefm_ldpc.cpp        PEG, encode, scalar + lane-parallel min-sum
src/native/vardefm_ofdm.cpp        float FFT, modulator, clip-and-filter, demodulator
src/native/vardefm_rx.cpp          detection filters, Schmidl-Cox, matched filter,
                                   busy detector, streaming receiver, LLRs, rescue
src/hook/vardefm.dart              buildVardeFm(): CBuilder 'ht_vardefm_dsp',
                                   asset 'vardefm_dsp'
src/lib/hamlib/vardefm/            Dart: header, CRC, link, station, host, engine,
                                   native_modem(.dart/_ffi/_stub)
src/lib/radio/vardefm_modem.dart   isolate wrapper and radio adapter
src/test/vardefm/                  ported tests, fixtures, SIMD/scalar parity
src/benchmark/vardefm_native_benchmark.dart
```

The hook entry matches the existing `buildDartModem`: C++17, `/O2 /fp:strict`
on Windows, `-O3 -ffp-contract=off` elsewhere, `c++_static` on Android, and
header dependencies registered so edits trigger a rebuild.

## How we will prove it

Correctness gates, in the order the work lands:

1. **Graphs.** All five LDPC graphs reproduce upstream's pinned FNV-1a hashes.
   Any mismatch means no interoperability.
2. **Exact encoding.** Header bits, scrambled and encoded codewords, interleaver
   slots, and constellation points match fixtures generated from `747c319`
   exactly.
3. **Transmit audio.** Modulated bursts for each mode and level match upstream
   reference audio within a small documented tolerance. The tolerance is there
   because the FFT implementations differ. Leader, preambles, length, and peak
   limiting are checked separately.
4. **Receive against upstream.** Our receiver decodes upstream-generated bursts,
   clean and through upstream's FM channel simulator at several CNRs and with
   fading, with the same per-codeword outcomes and SNR within tolerance.
   Upstream decodes ours (a maintainer workflow with the pinned Rust build).
5. **Coding gain.** Frame-error-rate points for each code and level stay within
   upstream's 0.25 dB gate margin of `perf/ldpc.toml` and `perf/levels.toml`.
6. **SIMD parity.** SIMD and scalar native paths give **bit-identical** LLRs,
   decoded bits, iteration counts, and detector decisions on the same inputs.
   This includes partial lane groups, rescue repacking, infinity clipping,
   and NaN rejection.
7. **Link behavior.** Upstream's link scenarios (connect, busy, abort, timing,
   retry slots, digipeating, mixed-version notes) are ported as deterministic
   Dart tests.
8. **On air.** Narrow-mode transfers in both directions between HTCommander and
   an unmodified upstream `vardefm` on a PC, byte-exact, before any throughput
   claim.

Ordinary `flutter test` runs use checked-in fixtures and do not need `cargo` or a
VardeFM checkout. Regenerating fixtures is a documented, optional maintainer step
against the pinned revision.

Performance gates mirror upstream's `bench`, so the numbers can be compared
directly. For each mode and level, we measure the clean and worst-case decode
delay of a full burst, with the worst case including rescue passes, plus idle
CPU per detector. Each is measured with SIMD, scalar native, and (on a
maintainer machine) upstream Rust. The target is upstream's verdict, worst-case
decode delay ≤ 0.5 s at every level, on our reference Android phone as well as
desktop. If a device misses it, we lower its default maximum level rather than
let replies arrive late. We will publish measured numbers when we have them,
not estimates.

## Delivery order

1. **Native FEC:** PEG and hashes, encode, scalar min-sum, then the
   lane-parallel decoder and its parity tests. Benchmark immediately, because
   this kernel decides whether we need threads.
2. **Native modulator:** OFDM transmit and clip-and-filter, checked against fixtures.
3. **Native receiver:** both detectors, demodulation, LLRs, rescue passes, busy
   detection. Upstream bursts decode.
4. **Dart link and engine:** port with upstream's scenarios. Two in-process
   engines connect through native audio.
5. **HTCommander integration:** modem mode, isolate, Bluetooth timing, terminal
   and Winlink streams, settings, capture.
6. **On-air narrow trials,** then digipeating, then wide mode.

## Licensing

We port from `747c319`, which is `MIT OR Apache-2.0`, and keep the
"Copyright (c) 2026 The VardeFM contributors" notice in ported files, as XARA's
kernels keep XARA's. Nothing is taken from the GPL-licensed 0.3.2 or earlier
releases.

## Summary

VardeFM becomes HTCommander's fifth software modem. Its link layer moves to Dart,
where timing and radio state live, and its numerical core moves to native code,
where SIMD helps. The main SIMD gain comes from decoding four LDPC codewords at
a time, possible because every codeword in a burst shares one graph. The same
lane-per-item approach covers preamble timing and LLR demapping, and it lets us
require bit-identical SIMD and scalar output. Upstream Rust stays the oracle.
The first milestone is a native LDPC decoder that matches upstream's graph
hashes and error-rate curves, with measured decode delays.

### Source trail

VardeFM links are pinned to the inspected revision `747c319`.

- [Protocol specification (draft v0)][v-protocol]
- [Embedding guide and C ABI contract][v-embedding] · [C header][v-header]
- [Burst modem, levels, decode threads, rescue passes][v-modem]
- [Streaming receiver][v-receiver]
- [OFDM, detectors, demodulation][v-ofdm]
- [LDPC construction and layered offset min-sum][v-ldpc]
- [QAM max-log demapping][v-qam]
- [Engine clock, PTT tail, and watchdog][v-engine]
- [Receive benchmark and decode-delay thresholds][v-bench]
- [Changelog][v-changelog] · [License note][v-readme]

[v-protocol]: https://github.com/notepid/vardeFM/blob/747c319/docs/PROTOCOL.md
[v-embedding]: https://github.com/notepid/vardeFM/blob/747c319/docs/EMBEDDING.md
[v-header]: https://github.com/notepid/vardeFM/blob/747c319/crates/vardefm-ffi/include/CVardeFM/vardefm.h
[v-modem]: https://github.com/notepid/vardeFM/blob/747c319/crates/vardefm-modem/src/lib.rs
[v-receiver]: https://github.com/notepid/vardeFM/blob/747c319/crates/vardefm-modem/src/receiver.rs
[v-ofdm]: https://github.com/notepid/vardeFM/blob/747c319/crates/vardefm-dsp/src/ofdm.rs
[v-ldpc]: https://github.com/notepid/vardeFM/blob/747c319/crates/vardefm-fec/src/ldpc.rs
[v-qam]: https://github.com/notepid/vardeFM/blob/747c319/crates/vardefm-dsp/src/qam.rs
[v-engine]: https://github.com/notepid/vardeFM/blob/747c319/crates/vardefm-engine/src/engine.rs
[v-bench]: https://github.com/notepid/vardeFM/blob/747c319/crates/vardefm-cli/src/bench.rs
[v-changelog]: https://github.com/notepid/vardeFM/blob/747c319/CHANGELOG.md
[v-readme]: https://github.com/notepid/vardeFM/blob/747c319/README.md
