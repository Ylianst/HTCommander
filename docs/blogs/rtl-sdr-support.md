# A $40 Receiver for the Whole Band: Planning RTL-SDR Support in HTCommander

*A research and design plan for adding the RTL-SDR Blog V3 and V4 dongles to
HTCommander as **receive-only radios**. The first goal is modest: tune one
2 m or 70 cm FM channel, pick channels the same way you do on a Bluetooth
handheld, and feed the audio to everything HTCommander already decodes. The
longer-term goal is the reason to use an SDR at all: watch a couple of megahertz
of the band at once, show it as a waterfall, and listen to several channels at
the same time. This post covers the hardware, how to get IQ samples onto every
platform, the DSP chain, how an SDR fits into the radio model, a licensing
problem we have to plan around, and a phased roadmap.*

---

## Why an SDR, and why receive-only?

HTCommander is built around Benshi handhelds. They are good radios, but each one
listens to one or two frequencies at a time. An RTL-SDR costs about as much as a
nice antenna and works differently. It samples a slice of spectrum about 2 MHz
wide, and software decides what to listen to inside that slice.

That opens up a few things a handheld can't do:

- **A second set of ears.** Leave the handheld on your voice repeater while the
  SDR copies APRS on 144.390 MHz, or the other way around.
- **Band awareness.** A waterfall shows which channels are active right now,
  across the whole slice, without scanning.
- **Many channels at once.** Several repeaters, simplex frequencies, and the
  APRS frequency can all be demodulated in parallel from one sample stream.
- **A cleaner data path.** The demodulated audio is computed in our own code. It
  never goes through the Bluetooth SBC codec, so it reaches the software modem
  with no codec artifacts. This is the same benefit that
  [Audio Receive Devices](audio-receive-devices.md) get from a cable tap.

**Receive-only** is a hardware fact, not just a design choice. The RTL2832U has
no transmit path. That simplifies a lot: we don't need PTT, transmit
interlocks, or band-plan checks. It also means the SDR radio must refuse every
transmit request politely, because many parts of HTCommander assume a radio can
transmit (see [Fitting into the radio model](#fitting-into-the-radio-model)).

## The hardware: V3 vs. V4

Both dongles are made by RTL-SDR Blog. Both use the Realtek RTL2832U, a DVB-T
demodulator chip that, in a "debug" mode, streams raw 8-bit I/Q samples over
USB 2.0. The main difference is the RF tuner in front of it.

| | **RTL-SDR Blog V3** | **RTL-SDR Blog V4** |
|---|---|---|
| Tuner | Rafael Micro **R820T2** | Rafael Micro **R828D** |
| Frequency coverage | ~24 MHz – 1.766 GHz (HF only via direct-sampling mode) | ~500 kHz – 1.766 GHz (built-in HF upconverter) |
| Reference | 28.8 MHz, 1 PPM TCXO | 28.8 MHz, 1 PPM TCXO |
| Front-end filtering | Basic | Switched HF/VHF/UHF input filters, broadcast-FM notch |
| Bias tee | Yes (software switchable) | Yes (software switchable) |
| Driver | Works with stock `librtlsdr` | **Needs the RTL-SDR Blog driver fork** |

For 2 m and 70 cm, the two dongles perform about the same. The V4's better
filtering helps near strong broadcast FM and paging transmitters, which can
desensitize a wideband receiver on 2 m. HF doesn't matter for this feature.

The driver row is the one that affects our design. The V4's R828D has
**switched input banks**, and the driver has to route the antenna to the right
one (HF, VHF, or UHF) every time it tunes. Stock R828D initialization leaves
all of them off. The V4 also uses a 28.8 MHz crystal, while other R828D designs
use 16 MHz. A driver that guesses wrong hears nothing, or tunes every frequency
off by a factor of 1.8. Stock Osmocom `librtlsdr` and many older bundled copies
don't handle this. Only the
[rtl-sdr-blog fork](https://github.com/rtlsdrblog/rtl-sdr-blog) does. So
whatever we use to talk to the dongle has to identify a V4 and handle it
correctly.

Limits that apply to both dongles:

- **Sample rate.** Up to 3.2 MS/s is possible, but **2.4 MS/s is the highest
  rate that runs reliably without dropped samples.** The tuner's IF filter rolls
  off near the edges, so about **2 MHz** of each capture is clean. We plan to
  use **2.048 MS/s**, for a reason explained in [the DSP section](#the-dsp-chain-one-fm-channel).
- **8-bit ADC.** Dynamic range is about 45–50 dB. A strong local signal in the
  slice can reduce sensitivity to weak ones. Gain control matters (see
  [Gain, PPM, and the DC spike](#gain-ppm-and-the-dc-spike)).
- **A DC spike.** Like most zero-IF receivers, the dongle shows a spike at the
  exact center frequency. We never put a channel there.

### How much of the band is "a large part"?

About 2 MHz of clean bandwidth sounds like a lot, so here is how it maps onto
the bands:

| Band (US example) | Width | One dongle covers |
|---|---|---|
| 2 m, 144–148 MHz | 4 MHz | About half. For example, 144.3–146.3 MHz (APRS, simplex, and the low repeater outputs) or 145.9–147.9 MHz (most repeater outputs). |
| 70 cm, 420–450 MHz | 30 MHz | A chosen 2 MHz segment, such as a repeater output sub-band. |

So "monitor a large part of the band" really means **monitor a chosen 2 MHz
window**. With two dongles you can cover all of 2 m. Band plans differ by
region, so the window should be a user setting, not a hard-coded value.

## Getting IQ samples onto every platform

This is the hardest part of the project. There are several possible paths, and
they differ in platform reach, packaging effort, and licensing.

### The licensing problem

**`librtlsdr` is GPL-2.0. HTCommander is Apache-2.0.** If we statically link,
or bundle and link, `librtlsdr` (or the rtl-sdr-blog fork) into the app, the
distributed program would fall under the GPL. The project has avoided this
before. For VardeFM we [port only the dual-licensed
revisions](vardefm-native-port-plan.md) and skip the earlier GPL releases. We
should do the same here. That rules out the obvious "copy librtlsdr into
`src/native` and add it to `hook/build.dart`" plan.

`libusb` itself is LGPL-2.1, which is fine to use as a **dynamically linked,
replaceable** library. The GPL part is the register-level knowledge of the
RTL2832U and the Rafael tuners, as written in `librtlsdr`.

Three options remain:

1. **Talk to the dongle over the network using `rtl_tcp`.** `rtl_tcp` is a small
   GPL program the user runs separately. It is a separate process with its own
   license, and we only implement an open wire protocol.
2. **Load a user-installed `librtlsdr` at runtime** with `DynamicLibrary.open`,
   without shipping it. This is common practice, but whether it creates a
   derived work is a legal gray area. It needs a real license review before we
   depend on it.
3. **Write our own Apache-2.0 RTL2832U + R820T2/R828D driver** on top of libusb,
   working only from datasheets and public register documentation (clean-room).
   This is the most work, and the R82xx tuners are poorly documented.

### Path A: `rtl_tcp` (recommended first step)

`rtl_tcp` ships with every RTL-SDR driver package, including the rtl-sdr-blog
release that supports the V4. It opens the dongle and serves raw samples over
TCP (default port **1234**). The protocol is very small:

- **On connect**, the server sends a 12-byte header: the magic `RTL0`, then two
  big-endian `uint32` values: **tuner type** (5 = R820T/R820T2, 6 = R828D) and
  the **number of gain steps**. The tuner type is how we identify a V3 vs. a V4.
- **After the header**, the server sends a continuous stream of interleaved
  **unsigned 8-bit I/Q** pairs, centered on 127.5.
- **Commands** sent to the server are fixed 5-byte frames: a 1-byte opcode
  followed by a big-endian `uint32` parameter.

| Opcode | Command | Parameter |
|---|---|---|
| `0x01` | Set center frequency | Hz |
| `0x02` | Set sample rate | samples/s |
| `0x03` | Gain mode | 0 = auto (tuner AGC), 1 = manual |
| `0x04` | Set gain | tenths of a dB (e.g. `496` = 49.6 dB) |
| `0x05` | Frequency correction | PPM (signed) |
| `0x08` | RTL2832 digital AGC | 0/1 |
| `0x0D` | Set gain by index | index into the tuner gain table |
| `0x0E` | Bias tee | 0/1 |

The client is a few hundred lines of Dart on top of `dart:io` sockets, and it
works anywhere `dart:io` does:

- **Desktop (Windows, Linux, macOS):** the user runs `rtl_tcp -a 127.0.0.1`
  locally and HTCommander connects to it.
- **Android:** the free
  [rtl_tcp_andro (SDR driver)](https://github.com/martinmarinov/rtl_tcp_andro-)
  app owns the USB device and serves `rtl_tcp` on localhost. HTCommander
  connects to it with no USB code of its own.
- **iOS:** iOS apps can't access a USB dongle, but they can connect to an
  `rtl_tcp` server running on a Raspberry Pi at the antenna. That is a useful
  setup in its own right, because the dongle can sit at the mast with a short
  coax run.

The bandwidth is manageable: 2.048 MS/s × 2 bytes = **about 4 MB/s (32 Mbit/s)**.
That is easy over loopback or wired Ethernet, possible on good Wi-Fi, and too
much for most internet links.

Two cautions:

- **`rtl_tcp` has no authentication.** Anyone who can reach the port can retune
  the dongle. The setup instructions should bind to `127.0.0.1` or a trusted
  LAN. HTCommander should warn when the host is not a private address.
- **The stream is a firehose.** If we read slower than 4 MB/s, the server
  buffers and latency grows without limit. The reader must run off the UI
  thread (see [Where the DSP runs](#where-the-dsp-runs)), and it should detect
  falling behind and drop whole blocks. Slowly drifting behind is worse.

### Path B: direct USB (desktop and Android)

Once the DSP and UX are proven over `rtl_tcp`, a native USB path removes the
extra program. The platform details are well understood:

| Platform | What it takes |
|---|---|
| **Windows** | The dongle shows up as a DVB-T TV tuner. The user must replace the driver with **WinUSB** once, using [Zadig](https://zadig.akeo.ie/). After that, libusb can open it. |
| **Linux** | Blacklist the `dvb_usb_rtl28xxu` kernel module, which otherwise claims the device, and install a udev rule so a non-root user can open it. |
| **macOS** | Nothing to install; libusb opens it directly. |
| **Android** | Use the USB Host API: `UsbManager` permission prompt, then `openDevice()` for a file descriptor. Pass the fd to libusb with `libusb_wrap_sys_device()`. This needs a USB-OTG capable phone, and the dongle draws noticeable power. |
| **iOS** | Not possible. Use Path A against a remote `rtl_tcp`. |
| **Web (standalone)** | **WebUSB** in Chromium browsers can drive the dongle from JavaScript. [Radio Receiver](https://github.com/jtarrio/radioreceiver) shows this works. It would be a later, separate transport. |

Path B still needs the driver itself, which brings back the licensing options
above (runtime-loaded `librtlsdr` vs. a clean-room driver). **We recommend
deciding this only after Path A ships**, once we know how many users actually
want a one-click USB experience instead of a running `rtl_tcp`.

All of these paths should sit behind a single **`IqSource` interface**:
start/stop, set frequency, sample rate, gain, PPM, and bias tee, plus a stream
of IQ blocks. The DSP and the radio model then never know whether samples came
from TCP, libusb, or WebUSB. It is the same idea as
[`RadioTransport`](../../src/lib/radio/radio_transport.dart) for Bluetooth radios.

```mermaid
flowchart LR
  subgraph Sources["IqSource implementations"]
    TCP["RtlTcpSource<br/>(dart:io socket)"]
    USB["RtlUsbSource<br/>(libusb via FFI, later)"]
    WEB["WebUsbSource<br/>(browser, later)"]
  end
  DSP["SDR DSP<br/>(native C++ + Dart fallback)"]
  RADIO["SdrRadio<br/>(virtual radio on the Data Broker)"]
  TCP --> DSP
  USB --> DSP
  WEB --> DSP
  DSP --> RADIO
```

## The DSP chain: one FM channel

HTCommander's receive pipeline (the software modem, speech-to-text, CW, SSTV, the
Comms tab recorder) expects **32 kHz, mono, 16-bit PCM**. The goal is to turn
2 MHz of 8-bit IQ into exactly that, efficiently.

The sample rate choice makes this simple: **2,048,000 / 64 = 32,000.** At
2.048 MS/s, a total decimation of 64 lands exactly on the app's audio rate, with
no fractional resampler anywhere in the chain. A 32 kS/s **complex** signal
covers ±16 kHz, which is plenty for an amateur FM channel:

- Narrow FM (12.5 kHz, ±2.5 kHz deviation): occupied bandwidth about 11 kHz.
- Wide FM (25 kHz, ±5 kHz deviation): Carson's rule gives 2 × (5 + 3) = 16 kHz.

Both fit with room to spare. The spare spectrum is also useful for squelch, as
explained below.

```mermaid
flowchart LR
  IQ["u8 I/Q<br/>2.048 MS/s"] --> CONV["Convert to float<br/>DC block"]
  CONV --> NCO["NCO mix<br/>channel → 0 Hz"]
  NCO --> D1["Decimate ÷8<br/>(halfband cascade)<br/>→ 256 kS/s"]
  D1 --> D2["Channel filter + ÷8<br/>(FIR, NFM/WFM width)<br/>→ 32 kS/s complex"]
  D2 --> FM["FM discriminator<br/>arg(x·x*₋₁)"]
  D2 --> RSSI["Channel power<br/>→ RSSI"]
  FM --> SQ["Noise squelch<br/>(6–12 kHz noise)"]
  FM --> AF["Audio LPF<br/>+ optional de-emphasis"]
  AF --> OUT["32 kHz int16 PCM<br/>AudioDataAvailable"]
  SQ --> OUT
  RSSI --> OUT
```

Step by step:

1. **Convert and remove DC.** Map each byte with `(b − 127.5) / 127.5`, then use
   a one-pole DC blocker to remove the residual offset.
2. **Mix the channel down to 0 Hz.** We **don't tune the dongle to the channel
   frequency.** We tune its LO somewhere else in the window (by default about
   250 kHz away), so the DC spike and the tuner's center artifacts stay out of
   the channel. A numerically controlled oscillator (NCO) shifts the wanted
   channel to 0 Hz.
3. **Decimate by 8** with a cascade of three halfband filters (2.048 M → 256 k).
   Halfbands are cheap because almost half of their taps are zero. This stage
   handles most of the sample throughput, so it is where performance matters.
4. **Channel filter and decimate by 8** (256 k → 32 k). This FIR filter sets the
   channel selectivity. It has two shapes, **narrow** and **wide**, chosen from
   the channel's existing `bandwidth` field so a channel behaves the same on
   the SDR as on the handheld.
5. **Demodulate FM** with the standard quadrature discriminator,
   `arg(x[n] · conj(x[n−1]))`, scaled so full deviation maps to a sensible
   PCM level.
6. **Shape the audio.** For the speaker, apply a 3 kHz low-pass and optional
   de-emphasis, and remove CTCSS tones with a high-pass filter. For the
   **modem**, keep the discriminator output **flat**. AFSK 1200 doesn't need
   shaping, and a flat discriminator is exactly what 9600-baud G3RUH packet
   needs later. That is something the Bluetooth audio path can never provide.

### Squelch and audio runs

A handheld tells HTCommander when its squelch opens and closes. The SDR has to
decide this itself. HTCommander already solves a similar problem.
[`_RadioPipelineFeeder`](../../src/lib/audio_rx/audio_rx_manager.dart) turns
sound-card audio into `AudioDataStart` / `AudioDataAvailable` / `AudioDataEnd`
runs with an RMS gate and a hang timer. The SDR can do better than RMS because
it has the RF signal:

- **Noise squelch**, the way real FM radios do it. Measure the energy in the
  discriminator output **above the voice band (about 6–12 kHz)**. With no
  carrier, the discriminator outputs loud wideband noise. When a carrier
  arrives, that noise drops sharply, whatever the audio content is. Our
  32 kHz rate gives us that 6–12 kHz band for free.
- **Carrier power (RSSI)** in the channel filter output, in dBFS. This drives
  the radio panel's signal bar through the existing `RxLevel` /
  `AudioPathActive` mechanism.

The 0–9 squelch levels the panel already sends (`SetSquelchLevel`) map to noise
thresholds, with hysteresis and a short hang time so runs don't break up during
fades. **Tone squelch** (CTCSS/DCS decode against the channel's `rxSubAudio`) is
a later addition. It belongs in the same stage, since the tone is in the flat
discriminator output we already have.

### Gain, PPM, and the DC spike

- **Gain.** Default to **manual gain** with a moderate value. The R820T2/R828D
  gain table has 29 steps from 0 to 49.6 dB. Expose it as a slider and keep the
  tuner AGC as an option. With an 8-bit ADC, too much gain near a strong signal
  causes intermodulation products that show up as phantom signals in the
  waterfall. The UI should show an **ADC clipping indicator** (the share of
  samples at 0 or 255) so users can set gain on purpose instead of guessing.
- **Frequency correction.** Both dongles have 1 PPM TCXOs, which is about 145 Hz
  of error at 145 MHz and 440 Hz at 440 MHz. That is negligible for FM, but we
  should still expose a PPM setting for dongles without a TCXO and for very
  narrow future modes.
- **DC spike.** We handle it with the LO offset in step 2. If the user tunes a
  channel that would land near the LO, we move the LO.

### Where the DSP runs

At 2.048 MS/s, step 3 alone performs tens of millions of multiply-adds per
second. That is the kind of workload HTCommander already moves to native code.
The plan follows the existing pattern:

- A **native C++ library** (`ht_sdr_dsp`), added to
  [`hook/build.dart`](../../src/hook/build.dart) next to `ht_xara_dsp`,
  `ht_packet_modem`, and the telemetry front ends, with SSE2/NEON halfband and
  FIR kernels. It is Apache-2.0 code we write ourselves, so the licensing problem
  above doesn't apply.
- A **bit-comparable Dart fallback** for web and iOS. It also serves as the
  reference in tests, using the same `useNative: false` parity approach as the
  radiosonde and SARSAT front ends.
- Everything runs **off the UI isolate**, next to the existing radio audio
  pipeline (see
  [Getting Audio Off the Main Thread](audio-isolate-threading.md)). Only 32 kHz
  PCM, RSSI, and occasional waterfall rows go back to the main isolate. The
  4 MB/s IQ stream never does.

## Fitting into the radio model

The user wants to *"allow tuning to channels just like the normal Bluetooth
radio."* HTCommander already has a pattern for things that look like radios but
aren't Benshi handhelds. EchoLink (device 200), APRS-IS (201), AllStarLink
(202/203), MeshCore (204), and the local BBS (205) each run as a **virtual
device on the Data Broker** with a fixed device id. An SDR fits this pattern.

### An `SdrRadio` that speaks the radio's broker vocabulary

`SdrRadio` owns an `IqSource` and the DSP. It publishes and answers the same
broker messages the radio panel and decoders already use for a
[`Radio`](../../src/lib/radio/radio.dart):

| Broker message | What the SDR does |
|---|---|
| `Channels` | Publishes its channel list as `RadioChannelInfo` objects: frequency, `rxMod`, `bandwidth`, name. |
| `HtStatus` | Publishes the current channel id, squelch-open state, and RSSI. |
| `ChannelChangeVfoA` / `B` | Selects a channel by moving the NCO, and retunes the dongle only when needed. |
| `VfoTune` / `VfoExit` | Keypad VFO entry (`freqHz`, `wide`), the same payload the handheld uses. |
| `SetVolumeLevel`, `SetSquelchLevel` | Local audio volume and the noise-squelch threshold. |
| `AudioDataStart` / `AudioDataAvailable` / `AudioDataEnd` | 32 kHz PCM runs tagged with the **channel name**, so the software modem, Comms tab, speech-to-text, CW, and SSTV all work unchanged. A run on a channel named `APRS` goes to the APRS decoder, as it does for a handheld. |
| `RxLevel`, `AudioPathActive` | Drives the panel's signal bar. |
| `TransmitDataFrame`, `TransmitVoicePCM` | **Rejected** with a clear "receive-only" result, never silently dropped. |

The software modem already keeps its state per device id and reads `HtStatus`
and per-run channel tags. Decoded packets from the SDR are therefore filed and
de-duplicated against the handheld's copies by the
[existing deduplicator](aprs-dual-modem.md), with no extra work.

### Should the SDR be in `ConnectedRadios`?

This is the main open design question. `ConnectedRadios` (device 1) is read by
**more than 30 places**: the APRS, Packets, Terminal, BBS, Mail, Torrent, and
Map tabs, the beacon and digipeater handlers, the AGWPE server, the web bridge,
Home Assistant, Android Auto, and others. Many of them assume that any radio in
the list can **transmit**.

- **Option 1: keep it out**, like EchoLink. Advertise it with its own
  `SdrAvailable` flag so the radio switcher lists it and the panel can tune it.
  Received packets still show up because they flow through the shared decoders.
  This is safe and needs no changes elsewhere.
- **Option 2: add it with a `ReceiveOnly: true` capability flag.** Then fix
  every consumer that would offer to transmit (beacon, digipeater, terminal
  connect, mail, torrent, AGWPE TX) so it skips receive-only radios.

**Recommendation:** start with **Option 1** so the first release can't
accidentally key up a dongle that has no transmitter. Move to Option 2 once a
receive-only capability is worth adding to the rest of the app.

### Channels and tuning

An RTL-SDR has no channel memory, so `SdrRadio` keeps its channel list in
HTCommander's own storage. To make it feel like the handheld:

- **Import channels** from a connected Benshi radio's current list (the same
  `RadioChannelInfo` model), from RepeaterBook, or from a
  [channel-share string](channel-share-string.md). Channels outside the dongle's
  range are greyed out.
- **Two kinds of retune.** If the new channel is **inside the current 2 MHz
  window**, only the NCO moves. That is instant and glitch-free, and it is what
  makes scrolling through repeaters feel like a real radio. If it is
  **outside**, the dongle's LO is retuned. The PLL needs a few milliseconds to
  settle and the first samples after a retune are discarded, so there is a short
  gap. The panel shows "retuning" during it.
- The **window center** can be set explicitly (for example "2 m low",
  "70 cm repeater outputs"), or follow the selected channel automatically.

## Beyond one channel: monitoring the window

Once single-channel FM works, the rest of the window is already in memory, so
monitoring it costs little extra.

**Waterfall.** A complex FFT of the wideband stream (for example 4096 points,
about 500 Hz per bin) produces the rows for a spectrum display. HTCommander
already has a native spectrogram renderer
([`spectrogram.cpp`](../../src/native/spectrogram.cpp)) and colormap for audio.
It needs a complex-input variant, but the rendering, colormap, and widget can
be reused. Tapping a signal in the waterfall tunes to it.

**Many channels at once.** Running step 2–4 of the single-channel chain once per
channel scales linearly with the channel count and runs at the full 2.048 MS/s
each time, so it doesn't scale. The usual answer is a **fast-convolution
(FFT-based) channelizer**:

1. Take **one forward FFT** of each overlapping block of the wideband stream.
   This is shared by all channels.
2. For each active channel, **select the bins around it**, multiply them by the
   channel filter's frequency response, and run a **small inverse FFT** that
   directly produces that channel's 32 kS/s complex baseband.
3. Demodulate and squelch each channel as above.

Most of the cost is the shared FFT. Each extra channel only costs a small
inverse FFT at 32 kS/s. Even a phone should handle a dozen channels.

**An activity list.** The same FFT bins give per-channel power, so the SDR can
show a live "who's active" list with last-heard times. A user could then
**pin** several channels: for example APRS on 144.390, the local repeater, and
a simplex calling frequency. Each pinned channel becomes its own audio stream
into the decoders, tagged with its own channel name, so APRS goes to the APRS
decoder and voice goes to speech-to-text. Audio output needs a policy
(loudest channel wins, or priority order, like a scanner) so the speaker
doesn't play three QSOs at once.

## Roadmap

| Phase | Deliverable | Notes |
|---|---|---|
| **0: Spike** | `RtlTcpSource` plus an IQ recorder. Capture `.cu8` test files on 2 m and 70 cm, including a known APRS burst. | Gives the DSP real test vectors before any UI exists. |
| **1: One FM channel** | `SdrRadio` as a virtual device: channel list, NCO tuning, keypad VFO, NFM/WFM filters, noise squelch, volume, RSSI, receive-only refusal. Audio flows into the existing decoders. | Path A only. Desktop and Android (with the SDR driver app), and iOS against a remote `rtl_tcp`. |
| **2: Native DSP** | `ht_sdr_dsp` with SIMD halfband/FIR kernels and Dart parity tests. | Can be done alongside Phase 1. Dart first, native once the numbers match. |
| **3: Waterfall** | Complex FFT, waterfall widget, click to tune, ADC clipping meter. | Reuses the spectrogram renderer and colormap. |
| **4: Multi-channel** | FFT channelizer, activity list, pinned channels, audio output policy. | This is where "monitor the band" happens. |
| **5: Direct USB** | `RtlUsbSource` for desktop and Android, after a licensing decision (runtime-loaded `librtlsdr` vs. a clean-room driver). | V4 detection and R828D input switching are required. |
| **Later** | CTCSS/DCS tone squelch, 9600-baud packet from the flat discriminator, satellite Doppler from the [satellite tracker](satellite-tracking.md), two-dongle full 2 m coverage, WebUSB. | Each is small once the core exists. |

## Testing

Everything before the speaker can be tested **offline from recorded IQ**:

- **Golden captures.** `rtl_sdr -f 144390000 -s 2048000 aprs.cu8` produces a
  file we can replay through `IqSource` in unit tests. A test passes when the
  expected APRS frames decode, and when a noise-only capture keeps the squelch
  closed.
- **Synthetic signals.** Generate FM at known frequency offsets, deviations, and
  SNRs in a test. Assert the measured RSSI, the squelch open/close SNR
  thresholds, and that a channel at the LO offset is not damaged by the
  DC-block.
- **Native/Dart parity.** The same inputs go through both implementations, with
  tight tolerances, as for the existing native DSP modules.
- **A fake `rtl_tcp` server** in tests checks header parsing, command encoding
  (big-endian, opcode table), V3/V4 identification from the tuner type, and
  drop-whole-blocks behavior when the consumer is slow.

The [AI agent radio testing](ai-agent-radio-testing.md) setup also fits well
here. A handheld can transmit test APRS packets and voice on a known channel
while the agent checks that the SDR decoded them, all on real hardware.

## Open questions

- **Licensing of Path B.** Is runtime-loading a user-installed `librtlsdr`
  acceptable for an Apache-2.0 app, or do we commit to a clean-room driver?
- **`ConnectedRadios` membership.** Option 1 for the first release. Do we ever
  need Option 2?
- **Audio policy for multiple channels.** Priority vs. loudest vs. "only the
  selected channel plays; the others only decode."
- **Mobile power and thermals.** A dongle at 2 MS/s plus DSP on a phone needs
  real measurements before we promise all-day monitoring.

## References

- RTL-SDR Blog, V4 product and driver notes: <https://www.rtl-sdr.com/V4/>
- RTL-SDR Blog driver fork (V4 support): <https://github.com/rtlsdrblog/rtl-sdr-blog>
- Osmocom rtl-sdr project and `rtl_tcp`: <https://osmocom.org/projects/rtl-sdr/wiki>
- rtl_tcp_andro (Android SDR driver): <https://github.com/martinmarinov/rtl_tcp_andro->
- Radio Receiver (WebUSB RTL-SDR in the browser): <https://github.com/jtarrio/radioreceiver>
- Zadig (WinUSB driver installer for Windows): <https://zadig.akeo.ie/>
- libusb `libusb_wrap_sys_device` (opening an Android USB file descriptor):
  <https://libusb.sourceforge.io/api-1.0/group__libusb__dev.html>
