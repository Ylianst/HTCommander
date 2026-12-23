# Bringing Data2G FM Into HTCommander: A Third Open FM Modem

*Design proposal, December 23, 2026, with an implementation update below.
Based on Data2G revision `d1f9ff8a` (native version `1.0.0-beta4`) and
HTCommander revision `c28b3f33`. Data2G FM now builds into HTCommander and
passes loopback tests, but it has not been tested over the air yet.*

HTCommander already has two connected-mode software modems for FM handhelds:
[XARA](xara-modem-integration-plan.md), which speaks the VARA FM waveform, and
[VardeFM](vardefm-native-port-plan.md), an open modem with its own waveform.
[Data2G][d2g] by Andrew Rodland is best known as an open HF modem.
It is a VARA HF-compatible TNC with OFDM, LDPC and polar codes, hybrid ARQ,
and a learned rate shifter.

The question for this article was whether Data2G also has something we can
use on VHF/UHF FM. **It does.** The same source tree builds a second
**FM profile**, with its own sample rate, its own bands, two measured mode
ladders tuned for FM radios, and a sounding "ping" that checks levels and
bandwidth. Below, we cover what the FM profile is, how it differs from
Data2G HF, and how we would add it to HTCommander as a fourth software modem
alongside AFSK/PSK, XARA and VardeFM.

Before anything else, a compatibility note, as in the VardeFM article:

> **Data2G FM is its own waveform.** It does not interoperate with VARA FM,
> XARA or VardeFM. It does not interoperate with Data2G *HF* either. Both
> ends of a link need a Data2G FM build. In HTCommander it would be a
> separate modem choice, not a mode of an existing one.

## Status: built and tested, not yet released

Upstream is careful about the FM profile's status, and we should be too:

- The profile is selected when the program is built. `config.py` still calls
  FM a *draft* ([config.py][d2g-config]). In the native build it is the
  `DATA2G_PROFILE=fm` CMake option ([CMakeLists.txt][d2g-cmake]).
- CI builds the FM profile, runs its C++ tests and runs the Python suite
  against the C++ core on every change ([native-build.yml][d2g-ci]). The
  release workflow does not package it yet: `fm: false  # FM is not released
  yet: built and tested, not packaged` ([release.yml][d2g-release]).
- The FM section of the User's Guide is written but hidden in an HTML comment
  until FM ships ([user-guide.md][d2g-guide]). That section names the FM
  programs `data2g-fm`, `data2g-host-fm` and `data2g-web-fm`.
- The two FM ladders were "approved 2026-11-17, subject to on-air testing".
  There is a written [on-air test plan][d2g-onair] with four radios (IC-9700,
  TH-D75, FT-8800R, UV-50X3) and five pairings, plus the tooling it needs.
- The FM wire protocol is FM version **6**, on a compatibility-break line
  that stays "open until v1.0.0". Data2G's 1.0 promise of a stable on-air
  protocol covers what it releases. Until FM is released, we should assume
  it can still change and pin the exact revision we build.

That is about where VardeFM's "draft v0" protocol stood when we started on
it. It is a reason to pin and test carefully, not a reason to wait.

## Implementation update

We followed the plan below, and Data2G FM is now a software-modem choice in
HTCommander. It has **not** been tested over the air yet. This is what
exists today, and where it differs from the plan.

**What is in the tree**

- `src/native/third_party/data2g/`: the pinned upstream core, the FM profile
  tables, pocketfft and zlib's deflate/inflate files.
  `src/tools/vendor_data2g.py` applies a recorder formatting compatibility patch
  for older Apple deployment targets; `UPSTREAM.md` records the revision.
- `src/native/data2g_fm_ffi.{h,cpp}`: the C ABI shim, `ht_d2g_*`. It is
  close to the sketch below, but transmit audio is pulled separately
  (`ht_d2g_tx_pending` / `ht_d2g_take_tx`) rather than returned from `step`,
  and `ht_d2g_set_timing` changes PTT delay, TX latency and turnaround on a
  live station.
- `src/hook/data2g.dart`: builds `ht_data2g_fm` beside the VardeFM library.
- `src/lib/hamlib/data2g/` and `src/lib/radio/data2g_fm_modem.dart`: the FFI
  bindings and an isolate-backed `Data2gFmModem`.
- `software_modem.dart`: `SoftwareModemMode.data2gfm`, plus the broker
  commands `Data2gFmConnect` / `Send` / `Disconnect` / `Abort` / `Ping`, and
  the events `Data2gFmLinkState` / `Event` / `DataReceived` / `Buffer`.
- User interface:
  - A **Data2G FM** entry in the software-modem menu, with a Narrow/Wide
    submenu and a timing dialog shared with XARA.
  - A **Data2G FM** Terminal contact protocol.
  - Signal Analysis showing each burst's submode, SNR, codewords and
    constellation.
  - An About-box credit.

**Two build surprises**

- *MSVC object names.* MSVC writes each object file using the source's
  base name. Data2G has several sources that share a name across
  directories (`cpm`, `dsp`, `ldpc`, `predictor` and others), and its
  `arq/compress.cpp` collides with zlib's `compress.c`. Those objects
  silently overwrote each other, and the link failed. The hook now compiles
  each colliding source through a one-line `#include` wrapper with a
  unique name, which leaves the vendored files untouched.
- *No `Z_PREFIX`.* We first built zlib with `Z_PREFIX` to keep its symbols
  private. That macro also renames Data2G's own `arq::inflate` in every file
  that includes `zlib.h`. Instead, the zlib symbols stay private because the
  library does not export them (hidden visibility, no DLL exports).

**Measurements (Windows x64, MSVC)**

- A clean build of the native library takes about 80 seconds.
- `ht_data2g_fm.dll` is 3.4 MB, compared with about 0.25 MB for VardeFM. It
  was 5.5 MB until the build put each function and table in its own section
  (`/Gy /Gw`; `-ffunction-sections -fdata-sections` plus `--gc-sections` or
  `-dead_strip` elsewhere). The FM profile picks modes with a calibrated
  threshold model, so the linker can then drop the HF neural predictor's
  2.1 MB of weights, which upstream still generates. Speed is unchanged.
- `/arch:AVX2` makes the engine only about 1.5% faster: two stations moving
  20 KB use about 1.3% of one core each. The default SSE2/NEON build stays.

**Tests**

- `data2g_native_test.dart` runs two native stations back to back, with
  noise added. They connect and carry 3,000 bytes in a single
  `f108-64l-r67` burst. They then disconnect, and the test checks the
  analysis data reported for each burst.
- `data2g_fm_software_modem_test.dart` runs two stations in real time
  through the broker, both isolates and the 32↔16 kHz resampling. It
  connects, moves data both ways, disconnects and checks Signal Analysis.
- `terminal_handler_test.dart` checks that a Data2G FM contact locks the
  radio with the `Data2GFM` modem and uses only the `Data2gFm*` commands.

**Decisions taken while building it**

- **Clock.** The isolate feeds received audio as soon as it arrives. When
  the radio is not sending audio, it fills in silence up to wall-clock time
  minus 200 ms. While the radio is receiving, it fills in silence only after
  a stall of a second or more, so Bluetooth jitter does not interleave
  zeros with real audio.
- **Bandwidth.** Narrow (`BW1200`) is the default and Wide (`BW2300`) is
  opt-in. There is no separate 500 Hz option yet.
- **TX path.** The TX path is `mic`. The flat path exists in the
  configuration but is not shown in the user interface.
- **Timing.** The defaults are 250 ms key-up, 300 ms TX latency and 1.5 s
  advertised turnaround. Changing the timing applies immediately, without
  dropping a link.
- **Incoming connections go to the BBS.** The modem listens only while a BBS
  is enabled on that radio, so a station without a BBS stays silent. A
  station calling our callsign gets the BBS banner and menu, the same as over
  AX.25 or XARA. The isolate tags each `CONNECTED` with whether we dialed it.
  That keeps the Terminal's outgoing session apart from BBS callers, even when
  both stations share a callsign. Winlink client sessions over Data2G FM are
  still to come.
  So is a Ping button in the user interface: the broker command exists, but
  nothing in the UI calls it yet.

**Still to do before release**

- Build and test on Linux, macOS and Android.
- Byte-for-byte comparison with upstream's `data2g-host-fm` (step 2 of the
  validation plan below).
- The on-air session with an upstream station (step 5 of the plan).
- Ask the author for the written license statement described under
  [Licensing](#licensing).

The rest of this article is the original design proposal.

## What the FM profile is

Data2G HF and Data2G FM are one codebase. `config.py` chooses a profile once,
at process start (`DATA2G_PROFILE`, default `hf`), and many constants depend
on that choice. The native build does the same at compile time. The profile's
generated tables in `native/profiles/fm/generated/` replace the same-named HF
files in `core/generated/`, and its `config.hpp` sets `FS = 16000` as a
`constexpr`.

The table below lists the main differences, with the reasons upstream gives
in its source comments and study documents:

| | HF profile | FM profile | Why (upstream's reasoning) |
|---|---|---|---|
| Audio sample rate | 8 kHz | **16 kHz** | Room for a wide band up to about 5.6 kHz on a 9600 port |
| OFDM grid | 50 Hz carriers, 4 ms CP | 50 Hz carriers, 2 ms CP (320 + 32 samples) | The same grid, so narrow and wide bands share one design |
| OFDM bands | `n4`, `n10`, `w`, `w48` | `n10`, `w`, **`f55`**, **`f108`** | FM's own narrow and wide bands; no `n4` or `w48` |
| Constant-envelope FSK/CPM modes | Yes (robust floor) | Compiled in, never selected | Not useful on FM: the floor is `n10` OFDM |
| Universal "front" tone sequence | Yes | No | FM needs no cheap HF-style band scan |
| Frequency search | ±150 Hz | **±12.5 Hz** | FM audio has no tuning offset; 6.7× less detector CPU at the same loss |
| Preamble detection threshold | 24.1 | 28.7 | Set above the noise peaks from open-squelch hiss, measured |
| Codeword interleaving / channel estimate | Whole burst | **8-frame windows** | Lets codewords decode while the burst is still arriving |
| Decoding while the burst arrives | Off | **On** | Cuts end-of-burst-to-payload time 2-4× on a Pi 4 |
| Per-symbol noise in the demapper | Off | **On** | An FM click hits a whole OFDM symbol; 0.9-2.25 dB on mobile paths |
| Assumed Doppler spread | 2.0 Hz | 0.2 Hz | FM audio sees RF fading as clicks, not as fading tones |
| Transmit level | Per-burst peak normalization (PEP) | **One fixed scale** | FM deviation goes by RMS, not peak |
| TX path setting | Ignored | **`mic` or `flat`** | Pre-emphasis and limiter versus a flat 9600 port |
| Mid-burst busy sensing | On by default | Off by default | Thresholds not yet measured on FM audio |
| Hand bursts (net check-ins) | Frequency slots | **Time slots** | An FM receiver captures one carrier; simultaneous senders are lost |
| Header CRC seed | `PROTOCOL_VERSION` | `PROTOCOL_VERSION ^ 0x20` | HF and FM preambles are the same analog waveform, so headers must not cross over |

The last row matters for coexistence. An HF and an FM station on the same
audio path find each other's preambles, but then reject each other's headers.
Only one in 64 is accepted by chance, and its burst then fails to decode.

### Four bands, three bandwidth caps

The FM profile's ARQ chooses from four OFDM bands. The audio ranges below are
carrier center frequencies on the 50 Hz grid, computed from each band's first
carrier and carrier count in [config.py][d2g-config]:

| Band | Carriers | Audio range | Used for | Bandwidth cap |
|---|---:|---|---|---|
| `n10` | 10 | 1300-1750 Hz | Robust floor; connect frames fit `n10-qpsk-r1/5` | `500` |
| `w` | 24 | 950-2100 Hz | Low-rate data, ACKs | `NARROW` |
| `f55` | 55 | 450-3150 Hz | FM narrow data ladder (any FM radio) | `NARROW` |
| `f108` | 108 | 300-5650 Hz | FM wide data ladder (flat 9600 ports only) | `WIDE` |

The bandwidth caps reuse VARA FM's `NARROW` / `WIDE` names ([modes.py][d2g-modes]).
`NARROW` stays inside a radio's ordinary 300-3400 Hz voice path. `WIDE` needs
a flat path at **both** ends, such as a 9600-baud data port or a receiver's
IF output. Per-direction capabilities (wide one way, narrow the other) are
listed upstream as later work.

### The two FM ladders

Each FM band has a "ladder" of 14 data modes, from QPSK with heavy coding to
learned 256-point constellations at high code rates. Upstream measured them
on its FM channel simulator ([fmchannel.py][d2g-fmchannel]) with 30 paired
trials per point. The rate is a full burst's payload over its airtime, before
turnaround, ACKs and retransmissions. The CNR is where a static channel
reaches 10% codeword loss (the "knee"). For `f55` the knee is given for a mic
TX path / a flat one.

| Rung | `f55` mode | bit/s | Knee CNR, dB (mic / flat) | `f108` mode | bit/s | Knee CNR, dB (flat) |
|---:|---|---:|---|---|---:|---:|
| 0 | `f55-qpsk-r21` | 730 | 1.25 / 0.25 | `f108-qpsk-r21` | 1,475 | 2.25 |
| 1 | `f55-qpsk-r40` | 1,421 | 2.75 / 2.0 | `f108-qpsk-r41` | 2,870 | 4.0 |
| 2 | `f55-qpsk-r60` | 2,138 | 4.0 / 3.25 | `f108-qpsk-r60` | 4,237 | 5.5 |
| 3 | `f55-16qam-r47` | 3,379 | 5.25 / 4.5 | `f108-16qam-r41` | 5,739 | 6.5 |
| 4 | `f55-64l-r50` | 5,417 | 7.0 / 6.25 | `f108-64l-r40` | 8,474 | 8.5 |
| 5 | `f55-64l-r67` | 7,321 | 8.5 / 7.5 | `f108-64l-r50` | 10,620 | 10.0 |
| 6 | `f55-64l-r75` | 8,179 | 9.75 / 8.25 | `f108-64l-r59` | 12,658 | 11.5 |
| 7 | `f55-64l-r80` | 8,743 | 10.5 / 9.0 | `f108-64l-r67` | 14,374 | 13.0 |
| 8 | `f55-64l-r83` | 9,118 | 11.25 / 9.25 | `f108-64l-r75` | 16,091 | 14.75 |
| 9 | `f55-256l-r67` | 9,708 | 14.25 / 10.0 | `f108-64l-r80` | 17,163 | 15.75 |
| 10 | `f55-256l-r72` | 10,405 | 15.75 / 11.0 | `f108-256l-r67` | 19,202 | 17.5 |
| 11 | `f55-256l-r80` | 11,585 | 19.25 / 13.25 | `f108-256l-r75` | 21,508 | 19.75 |
| 12 | `f55-256l-r83` | 12,068 | 21.25 / 14.0 | `f108-256l-r80` | 22,956 | 21.25 |
| 13 | `f55-256l-r88` | 12,712 | 27.25 / 15.75 | `f108-256l-r87` | 25,102 | 23.75 |

`64l` and `256l` are learned constellations, not square QAM. They were
optimized for SNR after Data2G's clipper ([constellation.py][d2g-const]). The
gap between the mic and flat columns at the top of `f55` is the cost of the
radio's limiter. For a mic path, Data2G sends the 64-point modes at 0.70 and
the 256-point modes at 0.55 of full level, so that the limiter rarely acts
(`FM_MIC_GAIN`). The extra headroom costs SNR at the top of the ladder.

For comparison, VardeFM's published full-burst rates are about 0.7-7.4 kbit/s
narrow and 1.9-18.7 kbit/s wide. The figures are not measured the same way,
and none of them is Winlink throughput through a Bluetooth handheld. They
only show that the `f55` ladder reaches higher at the top. Its 256-point
rungs need far more SNR than a handheld's audio path may deliver, as we
discuss below.

The ARQ also keeps `n10` and `w` data modes and a few polar-coded ACK modes.
The gear shifter's recommendation table has 48 entries on FM
(`FM_RECOMMEND` in [modes.py][d2g-modes]).

### From bytes to audio (and back)

In outline, a Data2G FM burst looks like a Data2G HF one:

```text
PTT delay (silence) | 20 ms lead-in | preamble (8 repeats) | header (4 symbols)
    | data frames: 1 pilot row + 5 data rows, 132 ms each
    | second header copy after frame 2 | ... | 20 ms lead-out
```

- **Preamble and header.** The receiver finds the preamble with a matched
  filter that compares neighboring repeats. The header is 16 bits (submode,
  codeword count, CRC-6 seeded with the profile tag), sent with a strong
  linear code. On `f55` and `f108`, a second copy of the header follows
  later in the burst, and the receiver combines both copies.
- **Codewords.** QC-LDPC data codewords, with polar codes for ACKs and
  control. Every codeword is spread over all carriers: cells rotate by symbol
  when the codeword count shares a factor with the carrier count (protocol
  6). On FM, codewords are interleaved within 8-frame windows (about 1 s),
  so a window's codewords can be decoded while the rest of the burst is
  still arriving.
- **Transmit shaping.** A mic path gets the reduced levels for the top modes
  described above. A flat path gets a fixed +3 dB/octave tilt, and no
  clipping from 16-QAM up: on FM, clipping buys no deviation, because
  deviation goes by RMS. Every burst goes out at one fixed scale (about
  -14 dBFS RMS), not HF's per-burst peak normalization.
- **Receive.** Each OFDM symbol gets its own noise estimate, because a
  squelch or multipath click spoils a whole symbol. The channel is estimated
  per window, then refined with decision-directed (DD) re-estimation within
  a time budget.

Above the waveform is Data2G's hybrid ARQ, with soft combining of
retransmitted parity, transparent compression with a preset dictionary, and a
small neural-net outcome predictor that picks the next mode. On FM that
predictor uses the per-band thresholds measured for FM
(`predictor.fm_outcome`, [codes_data/fm/][d2g-fmdata]). Both stations
advertise their own **turnaround time** in `CONNECT` / `CONNECT_ACK`, in
tenths of a second up to 6.3 s ([arq.md §6-7][d2g-arq]). The peer's reply
timers allow for it. We return to this below: it is the most useful feature
for our Bluetooth path.

### Ping: a built-in level and bandwidth check

The FM profile adds `PING call [NARROW|WIDE]` to the host interface. One
exchange measures **both directions** with a sounding probe. Each side reports
the band it received, SNR, tilt, noise tilt, SINAD, RMS, peak and clipping.
The modem then adds plain-language verdicts ([host.py][d2g-host]), such as
"level OK", a suspected limiter (a mic radio set to `tx_path flat`), or a
suggestion to switch to `flat` on what looks like a 9600 port. The on-air test
plan uses ping to set every station's audio level once.

This is a good match for HTCommander. Our biggest unknowns are SBC and the
handhelds' audio paths, and ping measures exactly those.

### CPU cost

Upstream benchmarked the frozen FM ladders on a Raspberry Pi 4 with two
threads ([pi-bench-fm.md][d2g-pibench]):

- Listening to an idle channel costs about **5% of one core**.
- The `f108` top rung (26 codewords, 25.1 kbit/s) is decoded 175-208 ms after
  the burst ends. The `f55` top rungs take 88-107 ms.
- A failing burst can run DD to its 1 s budget and finish up to 1.34 s late.
  Upstream points out this is close to its own turnaround assumption.

Any desktop, and most phones HTCommander runs on, has more CPU than a Pi 4.
CPU is not our constraint here. Bluetooth latency is.

## Integrating it into HTCommander

### What HTCommander already provides

The VardeFM work already built most of what a new FM modem needs:

- **[software_modem.dart](../../src/lib/radio/software_modem.dart)** holds
  `SoftwareModemMode { none, afsk1200, psk2400, xara, vardefm }`. It creates
  one modem instance per radio, forwards receive PCM and the radio's
  receiving state, and sends generated PCM out through `TransmitVoicePCM`
  with `IsDataFrame: true`.
- **[vardefm_modem.dart](../../src/lib/radio/vardefm_modem.dart)** runs a
  station in its own isolate and resamples the radio's **32 kHz PCM16**. It
  exposes connect/send/disconnect/abort/listen commands and link events
  through the data broker. Terminal uses those commands for contacts.
- **[hook/build.dart](../../src/hook/build.dart)** builds every native
  component with `native_toolchain_c`. VardeFM has its own
  [hook/vardefm.dart](../../src/hook/vardefm.dart).
- The Audio tab's **Signal Analysis** view already shows SNR, codeword
  results and the constellation of a received burst for XARA and VardeFM.

### Port, link, or run it beside us?

For both XARA and VardeFM we chose to **port** the upstream code. The link
layer went to Dart and the numerical core to C++, because both upstreams are
Rust, and adding `cargo` to every platform build was too costly. Data2G is a
different case:

| | XARA | VardeFM | Data2G FM |
|---|---|---|---|
| Upstream language | Rust | Rust | **C++20** core (plus a Python reference) |
| Core's dependencies | — | — | Threads, zlib, vendored pocketfft. No Qt in `core/` (enforced by `tools/check_layering.py`) |
| Size | Ported in full | Link layer and DSP ported | About 35,500 lines of hand-written core C++, plus generated tables (`predictor.cpp` alone is 7.8 MB) |
| Sample rate | 48 kHz | 48 kHz | **16 kHz**, an exact 2:1 from our 32 kHz |
| Clocking | Sample-timed | Sample-timed | Sample-timed: `Engine::step(x) -> {audio, ptt}` |

There are three ways we could bring Data2G FM in:

1. **Run `data2g-host-fm` beside HTCommander.** Data2G runs as its own
   process, and HTCommander talks to it over the VARA TCP ports. This needs
   no build work, but the audio is the problem. Data2G expects a sound card
   or a TCI server, and HTCommander's audio is Bluetooth SBC inside our own
   process. We would have to write a TCI server, or ask users to set up
   virtual audio cables, and run two programs with two settings files. It is
   fine for a lab bench, but not as a product.
2. **Port it, as we did with VardeFM.** This is not a good fit. 35k lines of
   tightly tuned DSP, ARQ and a learned rate shifter are checked against
   Python under a written "parity contract" ([ARCHITECTURE.md][d2g-arch]). A
   port would mean keeping our copy in step with an FM protocol that is
   still a draft, and nothing would be gained: the code is already in a
   language our hook compiles.
3. **Compile the upstream C++ core as a native asset, with a small C ABI shim
   of our own.** ← **Recommended.**

Option 3 keeps "one native toolchain", the reason we rejected
`vardefm-ffi`. It is C++ built by `native_toolchain_c`, as all our other
native code is. It also avoids carrying a port, and it gives us upstream's
own tests as the oracle.

### Architecture

```text
            Terminal / Winlink B2F / BBS (unchanged)
                          |
     per-radio connected-stream commands and events (data broker)
                          |
 ----------------- Dart: Data2gFmModem (isolate) -----------------
   VARA-style command/event mapping, settings, link state,
   32 kHz PCM16 <-> 16 kHz float (exact 2:1 polyphase),
   receive gaps filled with zeros, TX burst collection, PTT timing
                          |   FFI: opaque handle, plain C types
 ------------ C++: ht_data2g_fm (our shim + upstream core) ----------
   data2g_fm_ffi.cpp (ours)   create / step / command / data in/out /
                              poll events / set tx path / destroy;
                              every exception caught at the boundary
   data2g::host::Host         VARA command semantics (no sockets)
   data2g::arq::Engine        receiver, session, gear shifter, TX
   modem, codes, ldpc, polar, equalizer, waveform, predictor, ...
   profiles/fm/generated/*    FM tables in place of HF's
                          |   16 kHz float64
 --------------------- existing radio path ---------------------
   audio engine -> SBC -> Bluetooth -> radio (and back)
```

### The native build: `hook/data2g.dart`

- **Vendored, pinned source.** Copy Data2G's `native/core/`,
  `native/profiles/fm/` and `native/third_party/pocketfft/` at a pinned
  revision into `src/native/third_party/data2g/`, **unmodified**. Add an
  `UPSTREAM.md` that records the revision and the copy script. Our own code
  lives outside that directory.
- **Profile substitution.** Do what Data2G's CMake does. Build
  `core/**/*.cpp`, but replace each `core/generated/X.cpp` that has a
  `profiles/fm/generated/X.cpp` with the FM file, and put
  `profiles/fm/` first on the include path so that its `generated/config.hpp`
  wins.
- **Exclusions.** Leave out the device backends (`core/audio/{qt,miniaudio,android}`)
  and rig control (`core/rig/`): we need neither. `core/monitor/` and the
  CPM sources stay only if the engine needs them to link. We will find out
  in the first build and write the answer down.
- **Language and floating point.** Use `std: 'c++20'`, `/fp:precise` on
  MSVC, and `-fno-fast-math -ffp-contract=off` elsewhere. These are
  Data2G's own flags, and its parity tests rely on them. They are slightly
  different from VardeFM's `/fp:strict`. Define `DATA2G_VERSION`.
- **zlib.** Data2G uses raw deflate with a preset dictionary
  (`arq/frames.cpp`, `arq/burst.cpp`). It links system zlib where there is
  one, and otherwise builds a sha256-pinned zlib 1.3.2 from source
  (deflate/inflate files only) ([cmake/zlib.cmake][d2g-zlib]). We do the
  same. We vendor those zlib files for Windows and Android, and either
  vendor them or link the system copy on Linux and macOS.
- **Cost to measure.** The generated predictor and format tables are several
  megabytes of C++ source. Before merging, we record the clean-build time
  and library size for each platform.
- **Platforms.** Windows, Linux, macOS and Android, like the other modems
  (not web, and not iOS, where the software modems are disabled).
  `nativeData2gFmSupported` follows the same pattern as
  `nativeVardeFmSupported`.

### The C ABI shim

The shim is the only native code we write. Its job is to keep C++ types,
exceptions and threads from crossing the FFI boundary:

```c
typedef struct d2g_fm d2g_fm;               // owns an Engine and a Host

d2g_fm* d2g_fm_create(const char* mycall, const char* tx_path,  // "mic"|"flat"
                      double ptt_delay_s, double tx_latency_s,
                      double t_turn_s, uint64_t seed);
// Feed n samples at 16 kHz; get n samples out and the PTT state.
int  d2g_fm_step(d2g_fm*, const float* in, int n, float* out, int* ptt);
int  d2g_fm_command(d2g_fm*, const char* line);   // "LISTEN ON", "CONNECT A B", "PING B", ...
int  d2g_fm_data_in(d2g_fm*, const uint8_t* p, int n);
// Drain host output after a step: status lines (CONNECTED, DISCONNECTED,
// BUFFER, PTT, SN, BITRATE, PINGACK, PINGVERDICT, ...) and session bytes.
int  d2g_fm_poll_line(d2g_fm*, char* buf, int cap);
int  d2g_fm_poll_data(d2g_fm*, uint8_t* buf, int cap);
// Last burst's submode, SNR, decoded/failed codewords, constellation (optional).
int  d2g_fm_last_burst(d2g_fm*, d2g_fm_burst_info* info, float* iq, int iq_cap);
const char* d2g_fm_last_error(d2g_fm*);
void d2g_fm_destroy(d2g_fm*);
```

Using `host::Host` instead of driving `arq::Engine` directly has a real
benefit. `Host` implements VARA command semantics (`MYCALL`, `LISTEN`,
`CONNECT`, `DISCONNECT`, `ABORT`, `BUFFER`, `SN`, `BITRATE` and so on) "over
an `arq::Engine`, no sockets, no audio" ([host.hpp][d2g-hosthpp]). That is
the vocabulary our Winlink and Terminal code already knows from XARA. We
skip `ACCEPT`'s outgoing data connection and return session bytes through
`d2g_fm_poll_data`.

For the engine's threads, we start in **synchronous mode** (`worker =
false`). `step()` then returns each block's output deterministically, which
makes tests reproducible, and the whole engine runs on our isolate's thread.
Data2G's internal worker pool still spreads LDPC decoding across cores.
Worker mode, which runs the session stage on its own thread so that a long
decode doesn't delay the burst search, is a later option once we have
measurements. In worker mode the session state may be touched only through
`Engine::post()` and the after-block callback, so the shim would have to
change to match.

### The Dart side

Following `VardeFmModem`:

- **`lib/hamlib/data2g/`**: the FFI bindings plus a stub for unsupported
  platforms (`native_data2g_ffi.dart`, `native_data2g_stub.dart`).
- **`lib/radio/data2g_fm_modem.dart`**: `Data2gFmModemConfig` and an
  isolate-backed `Data2gFmModem`, with the same `pushRx` / `onTransmit` /
  `onEvent` / `setRadioReceiving` / `setAnalysis` / `dispose` surface as
  `VardeFmModem`.
- **Resampling.** Bluetooth gives us 32 kHz PCM16, and Data2G FM runs at
  16 kHz. That is an exact 2:1 decimation with an anti-alias low-pass, and
  2:1 interpolation on transmit. It is simpler than VardeFM's 32↔48 kHz, and
  we can reuse the XARA resampler.
- **A continuous clock.** The engine's clock is its sample count, and the
  radio stops sending audio when squelch closes. The isolate fills those
  gaps with zeros in real time, so that timers (reply windows, retries,
  link-lost) keep running. This is what the engine itself does while
  transmitting.
- **Transmit.** When `step()` raises PTT, we collect the burst and convert it
  to 32 kHz PCM16. HTCommander must keep its level: Data2G sends one fixed
  scale on FM on purpose. We send it through `TransmitVoicePCM` with
  `IsDataFrame: true`, as VardeFM does. Unlike HF, the FM profile has no
  per-burst peak normalization that our gain stage could undo, so the one
  thing to calibrate is a single output gain, and ping is the tool for it.
- **[software_modem.dart](../../src/lib/radio/software_modem.dart)**: add
  `SoftwareModemMode.data2gfm`, parse `DATA2GFM`, add a branch in
  `_buildInstance`, publish `Data2gFmLinkState`, and add broker commands
  `Data2gFmConnect` / `Send` / `Disconnect` / `Abort` / `Ping`.
  `_getEncodingType` returns `unknown`, so session bytes stay out of AX.25
  packet capture, as with VardeFM.
- **User interface.** A new entry in the software-modem menu and a Terminal
  contact protocol. A settings section holds the TX path, the bandwidth cap,
  TX delay, TX latency and turnaround, with localized strings in all
  `app_*.arb` files. Signal Analysis shows the last burst's submode, SNR,
  codeword results and constellation (`Engine::set_on_burst`,
  `set_on_preview`). A **Ping** action shows both directions' reports and
  Data2G's verdicts.

### Radio-path decisions

**TX path: `mic`.** Through Bluetooth, a Benshi handheld's transmit audio
goes through the voice path, with pre-emphasis and a limiter. That is the
case Data2G calls `mic`. `flat` is for a 9600 data port. We default to `mic`,
and let ping tell the user if that looks wrong.

**Bandwidth cap: `NARROW`.** `WIDE` (`f108`) needs a flat path at both ends,
and a Bluetooth voice path is not flat. We offer `500` and `NARROW`, and keep
`WIDE` behind an "experimental" switch until ping on real handhelds shows
otherwise. This is the same position we took on XARA's and VardeFM's wide
modes.

**Expect the ladder to stop early.** The `f55` 256-point rungs need
14-27 dB of CNR on a mic path. Upstream's notes say the TH-D75's receive
audio "limits S/N to about 15 dB, which caps the speed of anything sent to
it". Our receive path adds SBC at the radio's default bitpool 18, which at
32 kHz mono gives 44-byte frames every 4 ms. That may well limit SNR first.
We measure it with ping before we promise any speed.

**Turnaround: use Data2G's own negotiation.** This is Data2G's biggest
advantage for us. VardeFM has a fixed 200 ms response turnaround. Data2G
lets each station advertise its own `t_turn` in `CONNECT` /
`CONNECT_ACK`, and the peer waits `t_turn + 1 s` for the reply to start
before retrying. Within its own `t_turn`, the engine fits DD decoding into
what is left after `tx_latency` and the PTT delay (`engine.cpp`). For
HTCommander:

- `ptt_delay_s` covers the time from PTT to radio key-up to the far
  receiver's squelch opening. Upstream measured about 0.2 s of slack before
  high-rate bursts start to fail.
- `tx_latency_s` covers our own queue: resampling, SBC encoding and
  Bluetooth buffering before audio reaches the radio.
- `t_turn_s` is advertised so that the peer waits long enough for us. We
  start conservative (for example 1.5-2.0 s), and lower it once we have
  measured Bluetooth latency.

The cost of a longer `t_turn` is goodput, not interoperability: the
protocol is designed to carry slow turnarounds.

**Busy detection.** Data2G's mid-burst busy sensing is off by default on FM.
Its preamble and header detection still mark the channel busy, and
HTCommander's carrier state stays the authority for listen-before-talk, as
it is for XARA and VardeFM.

### Known constraints

- **One TX path per process.** `modem::set_tx_path` is process-global in the
  native core. HTCommander can connect several radios. In a first version,
  all Data2G radios share one TX path setting, which is the normal case:
  every Benshi radio over Bluetooth is `mic`. Per-instance TX paths would
  need an upstream change.
- **The FM build is only FM.** `FS` and the tables are compile-time
  constants, so an HF build and an FM build of the core cannot be linked into
  the same library. They share symbol names. We have no HF use case on
  handhelds, so we build FM only.
- **Protocol pinning.** Both ends must run the same FM protocol version. The
  UI should show the pinned Data2G revision and FM protocol version, and the
  release notes should say which upstream Data2G FM build we interoperate
  with.

### Licensing

Data2G is under the **Artistic License 2.0**, with an additional
**"Data2G Interface Exception"** ([LICENSE][d2g-license],
[LICENSE_exception][d2g-exception]). Parts derived from Ion are under
Apache 2.0 ([LICENSE_ion][d2g-ion]). HTCommander is Apache 2.0. Our plan
fits these terms as follows:

- Section 8 of the Artistic License allows embedding the Package in a larger
  work "provided the result does not expose a direct interface to the
  Package". HTCommander uses Data2G internally for Terminal, Winlink and BBS,
  and exposes no Data2G ports.
- The exception goes further. It allows a larger work to expose Data2G's
  interfaces if it is "a significant work in its own right". It names "a
  station-control, logging, or digital-modes suite that includes the Package
  among its modes" as an example. That would cover any later feature that
  relays Data2G's interfaces, such as the agent API.
- We vendor the upstream files **unmodified**, keep their copyright notices
  and license files, and keep our shim in a separate file. Our build is then
  the Standard Version plus our own code, not a "Modified Version" that
  would have naming obligations under the License.

This is our reading, not legal advice. The exception also says "a written
statement from the Copyright Holder that a Larger Work qualifies is
conclusive". **We should ask the author for that statement** before we
ship.

## Validation plan

As for VardeFM, each step has an exit test:

1. **It builds.** `hook/data2g.dart` builds the FM core on Windows x64,
   Linux x64, macOS arm64/x64 and Android arm64-v8a. We record build time
   and library size. A smoke test creates an engine, steps one second of
   silence and destroys it.
2. **It matches upstream.** Our library's output should be identical to
   upstream's for the same input. We generate an FM sounding sequence with
   `DATA2G_PROFILE=fm python -m scripts.sounding make` and check that our
   build decodes every mode the reference decodes. We modulate the same
   seeded bursts with our build and with `data2g-host-fm` and compare the
   samples. We also run Data2G's own FM ctests against the vendored copy in
   CI, so an update shows any drift.
3. **Two engines connect.** Two `Data2gFmModem` isolates connect, transfer
   data both ways and disconnect over simulated 32 kHz PCM. One test runs
   through a clean channel, one through Data2G's FM channel simulator
   (recorded fixtures from `fmchannel.py`), and one through our SBC encode
   and decode. All run in synchronous mode, with fixed seeds.
4. **The HTCommander path works.** Terminal connects to Data2G FM through
   the software-modem menu, with ping and Signal Analysis working. We add
   squelch gaps and Bluetooth delivery jitter to the receive path.
5. **On the air with upstream.** HTCommander and a Benshi handheld work an
   unmodified `data2g-host-fm` on an IC-9700 or TH-D75, following upstream's
   [on-air test plan][d2g-onair]: ping to set levels, a recorded sounding
   sweep at two or three RF levels, then ARQ sessions, all logged and
   recorded for replay. The results set our defaults for `ptt_delay`,
   `tx_latency` and `t_turn`, and show where the ladder stops through SBC.
6. **Then the rest.** Listening and incoming sessions, Winlink B2F over Data2G
   FM (Pat works with Data2G HF as a VARA HF modem, and the FM test plan
   includes Pat's VARA FM session type), BBS, and perhaps later KISS
   broadcast groups and FM Hand rounds.

## Summary

- **Yes, Data2G has a usable FM profile.** It runs at 16 kHz with OFDM on a
  50 Hz grid. Its narrow band `f55` (450-3150 Hz) carries 0.73-12.7 kbit/s
  and its wide band `f108` (300-5650 Hz) 1.5-25.1 kbit/s. It adds a ping
  that measures level and bandwidth, decoding while the burst arrives, and
  turnaround negotiation. It is built and CI-tested, but not yet released,
  and its protocol is still a draft.
- **We would add it as a fourth software modem, `Data2G FM`, beside XARA and
  VardeFM.** It does not interoperate with either of them, or with Data2G HF.
- **Unlike XARA and VardeFM, we would not port it.** Its core is
  Qt-free C++20, so our existing native-assets hook can compile the pinned,
  unmodified upstream source with a small C ABI shim. The Dart side reuses
  the VardeFM adapter pattern with a simpler 2:1 resampler.
- **On a Bluetooth handheld, start with NARROW and `tx_path mic`.**
  Advertise a turnaround long enough for our Bluetooth latency, and let ping
  tell us how far up the `f55` ladder SBC and the radio allow us to go.

[d2g]: https://github.com/arodland/Data2G
[d2g-config]: https://github.com/arodland/Data2G/blob/d1f9ff8a/data2g/config.py
[d2g-modes]: https://github.com/arodland/Data2G/blob/d1f9ff8a/data2g/arq/modes.py
[d2g-host]: https://github.com/arodland/Data2G/blob/d1f9ff8a/data2g/host.py
[d2g-fmchannel]: https://github.com/arodland/Data2G/blob/d1f9ff8a/data2g/fmchannel.py
[d2g-const]: https://github.com/arodland/Data2G/blob/d1f9ff8a/data2g/constellation.py
[d2g-fmdata]: https://github.com/arodland/Data2G/tree/d1f9ff8a/data2g/codes_data/fm
[d2g-cmake]: https://github.com/arodland/Data2G/blob/d1f9ff8a/native/CMakeLists.txt
[d2g-zlib]: https://github.com/arodland/Data2G/blob/d1f9ff8a/native/cmake/zlib.cmake
[d2g-hosthpp]: https://github.com/arodland/Data2G/blob/d1f9ff8a/native/core/host/host.hpp
[d2g-ci]: https://github.com/arodland/Data2G/blob/d1f9ff8a/.github/workflows/native-build.yml
[d2g-release]: https://github.com/arodland/Data2G/blob/d1f9ff8a/.github/workflows/release.yml
[d2g-guide]: https://github.com/arodland/Data2G/blob/d1f9ff8a/docs/user-guide.md
[d2g-onair]: https://github.com/arodland/Data2G/blob/d1f9ff8a/docs/fm-onair-test-plan.md
[d2g-pibench]: https://github.com/arodland/Data2G/blob/d1f9ff8a/docs/pi-bench-fm.md
[d2g-arq]: https://github.com/arodland/Data2G/blob/d1f9ff8a/docs/arq.md
[d2g-arch]: https://github.com/arodland/Data2G/blob/d1f9ff8a/docs/ARCHITECTURE.md
[d2g-license]: https://github.com/arodland/Data2G/blob/d1f9ff8a/LICENSE
[d2g-exception]: https://github.com/arodland/Data2G/blob/d1f9ff8a/LICENSE_exception
[d2g-ion]: https://github.com/arodland/Data2G/blob/d1f9ff8a/LICENSE_ion
