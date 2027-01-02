# One SDR, Many FM Channels: From Waterfall to Voice and Packets

*A desktop receive-only feature for HTCommander. The Radio tab manages FM
channels from a USB or `rtl_tcp` SDR and supports up to four simultaneously
active narrow or conventional-wide FM channels. Broadcast FM is not included.*

Once the SDR is connected, use the radio-name drop-down on the Radio tab to
switch between it and other connected radios. Use the **+** tile to add a
channel and right-click or long-press a yellow channel tile to edit, remove, or
enable it. Select a tile to tune the SDR and show its name and frequency on
VFO A. The Radio tab's **Channel Frequency** setting also shows frequencies
on the tiles when there's room. Select a voice channel to hear it; other
enabled channels that fit in the captured window continue decoding. Channels can use **APRS**,
**Comms + Voice**, or a Comms packet modem. New channels default to **Wide FM**
and squelch level **2**. Squelch is adjustable per channel; zero leaves voice
audio open. With SDR selected, the Audio tab's Squelch slider adjusts and saves
the selected channel's level. The slider is disabled when no channel is
selected. Packet decoders continue listening even when that channel's squelch
indicator is closed. If more than four channels fit, the selected channel gets
priority, followed by the first enabled channels.

Unselected, enabled channels in range use the same tile highlight as
Bluetooth VFO B, even if they are beyond the four-channel demodulation limit.

To import a shared FM channel, copy it from a Bluetooth radio, then right-click
or long-press an SDR channel tile (or **+**) and choose **Paste**. You can also
drag a shared channel from APRS or Comms onto the SDR channel grid. Review the
new channel and select **Save**. The editor keeps the name, RX frequency and FM
bandwidth, ignores transmit settings and tones, and defaults to **Voice**
with squelch **2**. If the name is **APRS**, rename it to save it as a voice
channel or select **APRS** usage.

To change the order, right-click or long-press a channel tile and select
**Reorder...**. Drag the handles or use the up and down arrows, then select
**Save**. This also works for EchoLink favorites and saved AllStarLink nodes
in the Radio tab, but not for Bluetooth radio channels.

If playback falls behind, the speaker drops excess audio rather than building
up delay. A gap in SDR samples ends the current Comms audio run without
reopening the speaker.

Saved channels in the visible spectrum appear by name alongside any Bluetooth
radio channel markers. Enabled SDR channels also show cyan receive triangles.
The waterfall markers are for reference; select, add, edit, remove, and enable
SDR channels from the Radio tab.

The native DSP uses SIMD where available to turn blocks of IQ directly into
32 kHz PCM. The Dart worker sends only audio blocks and state to the rest of
the app, which reuses Comms and the existing receive-only modem path. USB
flushes its IQ stream when the tuner moves. `rtl_tcp` has no sample boundary
marker for a tune command, so the receiver discards a short settling window;
a server with a larger IQ backlog can take longer to settle.

## A waterfall shows signals. What if it could listen to them?

A handheld normally listens to one frequency at a time. An SDR dongle gives
the computer something different: a stream of **I/Q samples** that describes a
whole slice of spectrum centered on the tuner frequency. The waterfall uses
those samples to show where the signals are. An FM demodulator can use the
same samples to recover the audio on one of those signals.

The interesting part is that we don't have to choose just one. Suppose your
local APRS channel, a repeater output, and a packet channel all fit in the
dongle's current slice. HTCommander could decode APRS on the first, play voice
from the second, and file decoded packets from the third in Comms. They would
listen **simultaneously**, not scan in rotation. A voice transmission wouldn't
make the modem miss the start of a burst on another frequency.

Move the tuner to another part of the band, and those channels stay saved but
stop listening. Bring them back into range and they resume automatically.
Zooming or panning the waterfall without moving the tuner doesn't change
which channels are heard. One dongle still has one tuner; it can't listen to a
local VHF repeater and a UHF channel hundreds of megahertz away at the same
time.

## What you could use it for

- **Follow local activity.** Listen to a club net or repeater output while
  watching APRS stations and messages arrive on the APRS tab.
- **Monitor packet traffic.** Give two packet frequencies different names, such
  as `Club Packet` and `Hilltop Packet`. Supported decoded messages show those
  names in Comms, so you know where they were heard.
- **Compare FM settings.** A filter that's too narrow can distort the voice or
  data, while one that's too wide can let more noise or a neighbor through.
  The spectrum, per-channel level, and squelch state help explain what you hear.
- **Listen to other analog FM.** The same principles apply to services such as
  weather voice broadcasts where available, using a matching channel profile.
  Broadcast FM radio is another possibility, but needs a much wider profile
  than a handheld's Wide setting.

This is listen-only. An SDR channel isn't a transmit target, and hearing a
packet doesn't let the SDR reply, acknowledge it, or join a connected
packet session. It's for analog FM and supported audio waveforms, not AM,
SSB, or digital voice formats such as DMR.

## FM demodulation in three steps

1. **Move the channel to the middle.** If a signal is 350 kHz above the SDR
   center, a digital oscillator shifts it down by 350 kHz. This doesn't move
   the tuner; another oscillator can shift a different channel at the same time.
2. **Filter and slow it down.** A channel filter rejects neighbors before
   decimation lowers the sample rate. The useful bandwidth depends on the
   deviation (how far the carrier swings) and the highest modulating
   frequencies, not just the spacing between channel assignments.
3. **Turn phase change into audio.** Think of I and Q as the coordinates of an
   arrow. Faster rotation means higher instantaneous frequency; slower rotation
   means lower. Take the angle of `x[n] * conj(x[n - 1])` to measure the rotation
   between adjacent samples. Multiply by the complex sample rate divided by
   `2π` to get frequency deviation in hertz, then scale and filter the result
   for the speaker or decoder.

The same discriminator works across profiles, but the filters and intermediate
rates aren't interchangeable:

| Proposed profile | Example signal | Receive treatment |
| --- | --- | --- |
| Narrow FM (NFM) | Land-mobile-style analog FM, typically around ±2.5 kHz deviation | Narrower channel filter; voice or compatible packet audio. |
| Wide FM (25 kHz channel) | Conventional analog FM, typically around ±5 kHz deviation | Wider than NFM, but still a two-way-radio profile. Start with this and NFM. |
| Broadcast FM (WBFM), follow-up | FM broadcast, often up to ±75 kHz deviation | Much wider front end (on the order of 200 kHz); start with mono and regional de-emphasis. Not a packet profile. |

For ordinary voice, use an audio low-pass filter and the appropriate
de-emphasis. Don't give the modem the speaker signal: volume, voice filtering,
and de-emphasis can change the waveform. Give each modem a PCM path with only
its required conditioning and sample-rate conversion. FM demodulation recovers
the waveform; **the software modem** recovers the bits and checks the frames.

## Design notes and follow-up ideas

The following design describes the broader direction, including possible
level meters and profiles beyond the first release.

### Saved channels and the capture window

Add a channel list to the SDR tab with add, edit, enable/disable, and remove
controls. Seed the frequency field from the waterfall cursor or selected
frequency; saving a channel doesn't retune the hardware. Each entry stores a
stable ID, frequency in integer hertz, a display name, an FM profile, a usage,
a modem choice where applicable, a squelch level, and its enabled state.
Names are labels, not identities. Show channel markers on the spectrum and
distinguish **listening**, **squelched**, **outside capture**, **disabled**,
and **disconnected**. An out-of-range entry can offer an explicit retune
action, warning that other channels may drop out.

Check the **whole demodulator input passband**, including filter transition
room and frequency-error allowance. For applied center frequency `fc`, sample
rate `Fs`, edge guard `G`, and profile half-width including those allowances
`H`, the starting rule is:

```text
abs(channelHz - fc) + H <= Fs / 2 - G
```

The edge guard accounts for tuner and decimation roll-off and should be
measured on supported sources and rates rather than treated as a universal
percentage. At the same offset a narrow channel can fit while a wide one
doesn't. Compute this from the **applied tuner settings**, not the viewport
or a tuning command still in flight. Treat center DC separately: flag a
channel affected by the center spur and offer an offset retune rather than
quietly moving the tuner. Recalculate on tune, sample-rate change, connection
change, or channel edit. No DSP or decoder instance should run for a channel
that is disabled or outside the usable range.

### One IQ reader, separate demodulators

Both transports already feed a worker isolate in
[`SdrReceiver`](../../src/lib/sdr/sdr_receiver.dart). Add a shared ingestion
point there after transport framing, not in the waterfall widget and not on
its row-request timer. Preserve I/Q alignment across partial TCP chunks.
Keep the existing waterfall branch independent; feed continuous samples to
the active FM channels even when the waterfall isn't requesting rows.

Start with a mixer, decimating channel filter, discriminator, and squelch per
active channel. Keep oscillator, filter, discriminator, and modem state
independent for each channel and continuous across normal blocks. For the
default 2.048 MS/s input, prototype at 64 kS/s complex per two-way FM channel
(divide by 32), then demodulate and produce the app's 32 kHz mono signed
16-bit PCM (divide by two after filtering). Tune those rates with
adjacent-channel and decoder tests; handle other supported input rates with
appropriate filtering and resampling. Broadcast FM would need a higher
intermediate rate and should not be offered at a rate where its guarded
passband doesn't fit.

Treat retunes, reconnects, and sample loss as discontinuities. Close any audio
runs, fence output with a session/configuration generation, flush old samples
and decoder state, and reopen eligible channels only on the new stream.
`rtl_tcp` doesn't mark the exact sample at which a retune takes effect;
revision tags alone cannot identify buffered old IQ. Validate the transition
with delayed test data. Start from a fresh capture boundary if a live retune
can't keep old packets from being mislabeled.

### Squelch is per channel, not per tuner

Start with filtered channel power relative to the estimated noise floor, with
hysteresis and a short hang time. Show a per-channel level meter, and let
users set the threshold or turn squelch off. RF gain remains shared across
the capture. The squelch shouldn't look at speaker volume: a quiet carrier
can be a valid transmission, and noise can be loud. With recordings, evaluate
adding discriminator noise squelch for voice if power gating isn't enough.

For voice, squelch opens and closes playback and delimits Comms audio runs.
Keep a bounded pre-roll so opening the gate doesn't clip the first syllable.
Keep packet decoding continuous while a channel is in range in the first
version; frame validation, not the voice gate, decides what gets through.
That way an aggressive squelch setting doesn't silently erase short APRS or
packet bursts. The meter and squelch indicator can still show activity on
data channels. If we later gate modem work to save CPU, require pre-roll and
weak-signal tests that show the packet preamble isn't lost.

### Route by usage, not by the channel name

| SDR tab usage | Destination |
| --- | --- |
| **APRS** | Feed AFSK 1200 (FX.25 support as in Audio Receive Devices) to the normal APRS receive path. Keep the saved name in the SDR UI; use the application's `APRS` routing convention internally. |
| **Comms + Voice** | Offer speaker monitoring and send receive audio runs tagged with the saved name to Comms. Recording and speech-to-text follow the existing settings and engine limits. |
| **Comms + Software Modem** | Offer AFSK 1200 and PSK 2400 first. Send valid frames through the existing packet path, using the saved channel name on Comms entries. |

The [Audio Receive Devices](audio-receive-devices.md) already solve much of
the modem problem. [`SoftwareModem`](../../src/lib/radio/software_modem.dart)
can register and feed an external PCM source, with its own source ID and
channel attribution; no virtual sound card or Bluetooth radio is needed.
Allocate a separate, non-colliding receive-only source per SDR channel, and
unregister it on exit or incompatible edits. Check the Comms routing convention
that reserves `APRS` so a label can't silently send general packet traffic to
the wrong tab. Keep receive-only provenance through the APRS path so the SDR
cannot trigger acknowledgments, RF replies, or automatic IGating in the initial
release. Don't expose SDR channels as radios to send from.

The current [frame deduplicator](../../src/lib/handlers/frame_deduplicator.dart)
is content-based across devices. Keep normal APRS deduplication; for named
SDR Comms channels, ensure copies of the same frame on **different saved
channels** can produce correctly attributed entries while repeats on one
channel still deduplicate. Don't broaden dedup changes to unrelated radios.
The Comms feed should show what its packet parser already knows how to present,
not arbitrary binary modem payloads as chat. Other waveforms need their own
receive adapters and parsers; modems with interactive link protocols aren't
automatically usable as passive chat decoders.

Allow the user to monitor **one selected voice channel** on the speaker at a
time; selection never stops the other active decoders. Mixing two stations
isn't easy to listen to. Independent audio runs still allow parallel voice
demodulation. Don't promise parallel transcripts at launch: the
[`CommsHandler`](../../src/lib/handlers/comms_handler.dart) currently holds
one speech recognition segment at a time, and overlapping recordings also
need validation before claiming they are independent.

### Ownership and performance

Keep the current [window handoff](../../src/lib/sdr/sdr_handoff.dart): one
window owns the SDR, and the channel DSP follows the owner. Store channel
definitions in the main window using the existing
[broker mirror and save-request pattern](../../src/lib/sdr/sdr_connection_preferences.dart).
If the SDR tab is detached, pass only bounded, batched PCM or decoded events
to the window that owns the consumer; never forward full-rate IQ over the
broker. Retain exactly one consumer per source and reject output from the
previous owner. Disconnecting or handing off can create an audible gap, but
must not leave a phantom audio run or a second receiver attached.

Straightforward per-channel downconversion makes it easy to verify each stage,
but its cost grows with the number of active channels. Benchmark before
choosing a first-release limit; if the host can't keep up, show a capacity
warning and skip excess channels deterministically rather than letting latency
grow or silently dropping chunks. On overrun, reset the affected stream
explicitly. If profiling shows the mixers and filters dominate, look at
shared coarse decimation or an FFT/polyphase channelizer. The waterfall's
throttled display FFT isn't a channelizer: it skips samples and emits levels,
not continuous complex data with phase.

## Implementation and validation plan

| Step | Deliverable | What proves it works |
| --- | --- | --- |
| **1. One clean FM channel** | Shared IQ input, two-way NFM and Wide profiles, per-channel squelch and voice monitor. | Replayed IQ and generated FM reproduce a known tone and deviation with correct polarity. Adjacent signals are rejected, chunk boundaries don't cause clicks, and the voice gate handles noise, short bursts, and fades. Cover both source paths and supported sample-rate conversions. |
| **2. Parallel saved channels** | Channel list, waterfall markers, range checks, and multiple running demodulators. | Replay overlapping signals; assert the correct PCM streams are produced at once. Test exact range boundaries for each profile, zoom versus hardware retune, return to range, rate changes, unplug, and detach/reattach. Delayed pre-retune audio never lands on the new channel. |
| **3. APRS and Comms integration** | AFSK 1200 APRS; AFSK 1200 and PSK 2400 Comms; named voice runs. | Replay a two-channel capture and assert APRS renders in APRS while Comms renders a packet with the exact saved name. Test identical Comms packets on two named frequencies, a short packet with squelch set high, an overlapping voice run, and no automatic transmit or forwarding. |
| **4. Profile and capacity follow-up** | Broadcast FM mono, profiling-driven optimizations, additional receive-only decoders as supported. | Use broadcast and weak-packet captures and compare decoded output to known references. Compare waterfall-only against one and multiple active channels for CPU, queue depth, audio latency and drops on Windows, macOS and Linux. Set a documented supported channel count only after sustained real-time runs. |

Start with synthetic IQ and repeatable recordings so that radio conditions don't
hide bugs. Before release, run USB and `rtl_tcp` with actual dongles and compare
the same audio and packet captures against a known receiver. The milestone
that matters: **one tuner, multiple simultaneous channels, correct labels,
and no decoder running outside the usable slice.**

## Further reading

- [RTL-SDR hardware, transports, and first FM design](rtl-sdr-support.md)
- [Audio Receive Devices and how they route decoded packets](audio-receive-devices.md)
- [GNU Radio's FM demodulation and de-emphasis reference](https://www.gnuradio.org/doc/sphinx-3.6/blks2/index.html)
