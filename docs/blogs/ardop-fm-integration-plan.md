# ARDOP FM Burst in HTCommander: What Winlink's New Modem Is, and How We Would Speak It

*Research notes and design proposal, December 26, 2026. Based on the
Winlink Development Team's
[ARDOP Burst Mode Technical Description][tech] (ARDOP_Win 1.9.0, tester
build 594 and later, dated December 10, 2026), the
[beta release announcement][announce] of December 14, 2026, the
[RMS Packet ARDOP FM guide][rmspkt], the [white-noise][wgn] and
[fading][fading] bench reports, and HTCommander's current tree. Nothing in
this article has been built yet.*

On December 14, 2026, Winlink released **ARDOP-Burst** as a public beta in
Winlink Express 1.8.6.7, RMS Relay 3.3.6.2, RMS Trimode 1.4.4.7 and RMS
Packet 2.2.4.1 ([announcement][announce]). It is a new data link inside the
ARDOP virtual TNC, written mainly by Phil Sherrod, W4PHS, and Jeremy Jones,
VA3ZTF. It keeps the familiar ARDOP name and host interface, but almost
everything under that interface is new: OFDM with up to 101 carriers, QPSK to
256-QAM, long LDPC codes with soft decoding, word-by-word retries and a
statistical rate controller.

The same TNC also has an **FM mode**, *ARDOP FM*, in Narrow and Wide
versions, for VHF/UHF FM radios. That is the part HTCommander cares about.
It would be a fourth connected-mode FM software modem beside
[XARA](xara-modem-integration-plan.md),
[VardeFM](vardefm-integration-plan.md) and
[Data2G FM](data2g-fm-integration-plan.md). More importantly, it is the one
that Winlink's own gateway software ships: RMS Packet already offers ARDOP FM
as a channel type next to packet and VARA FM.

This article covers everything we could find about the modem, then how we
would bring the FM variant into HTCommander. The short version is that the
design is very well suited to our Bluetooth handhelds, but **there is no
source code to integrate yet**, so the plan has two stages.

Before anything else, the compatibility note:

> **ARDOP FM is its own waveform, and it is all Burst.** Every ARDOP FM
> session starts with a `BURSTCALL`, which a legacy ARDOP station does not
> answer ([tech §3, §20][tech]). ARDOP FM does not interoperate with VARA FM
> (and so not with XARA), VardeFM or Data2G FM. It does not interoperate with
> legacy ARDOP's old 600-baud FM frames either. Both ends need a current
> ARDOP 1.9 build.

## Contents

1. [Status and availability](#status-and-availability)
2. [How Burst Mode works](#how-burst-mode-works)
3. [ARDOP FM](#ardop-fm)
4. [The host interface](#the-host-interface)
5. [Bringing ARDOP FM into HTCommander](#bringing-ardop-fm-into-htcommander)
6. [Radio-path decisions](#radio-path-decisions)
7. [Winlink integration](#winlink-integration)
8. [Licensing](#licensing)
9. [Questions for the Winlink team](#questions-for-the-winlink-team)
10. [Validation plan](#validation-plan)
11. [Summary](#summary)

## Status and availability

This is the section that shapes everything else.

| Implementation | Burst Mode | ARDOP FM | Platforms | Source and license |
|---|---|---|---|---|
| **ARDOP_Win 1.9.0** (build 594+) | Yes | Yes, in testing | Windows | **Not published.** Ships inside the Winlink programs. Open source is planned once field testing ends ([K3JSJ summary][k3jsj]). |
| **ARDOP_CPP 1.0.0-beta.6** ([ARSFI/ARDOP_CPP][cpp]) | No | No | Windows, macOS, Linux, 64-bit Arm | Published. **PolyForm Noncommercial 1.0.0** since beta.6, with an LGPL exception. Earlier betas were MIT. |
| **ardopcf** ([pflarue/ardop][ardopcf]) | No | No | Linux, Windows | MIT |
| **ardopc** (G8BPQ) | No | No | Linux, Windows | Open |

Some details matter for us:

- **The source isn't out.** The Burst code exists only inside ARDOP_Win, a
  closed Windows program. ARDOP_CPP is ARSFI's open C++ port, but it is a
  frame-for-frame match of *legacy* ARDOP_Win 1.0.2.9. Its README says
  "OFDM/LDPC/Burst waits until upstream freezes them", and version 2.0.0 is
  kept for "ARDOP 2, once Phil's new work is in" ([ARDOP_CPP README][cpp]).
- **FM is newer than HF Burst.** The technical description (December 10)
  says FM "is in testing and not yet released". The announcement four days
  later already includes "ARDOP FM TNC Setup" steps, and the RMS Packet guide
  walks sysops through enabling an ARDOP FM channel. So FM is available in the
  public beta, but it is the least mature part. The open items include: FM Wide
  still needs its own CMS channel type, and digipeating still needs on-air
  testing ([tech §21][tech]).
- **The protocol is still moving.** "Expect additional automatic beta updates
  as we refine the implementation" ([announcement][announce]). Early Burst
  test builds are already treated as legacy by current ones ([tech §2][tech]).
  FM "needs no compatibility with earlier FM test builds" ([tech §20][tech]).
- **The license is moving too.** ARDOP_CPP changed from MIT to PolyForm
  Noncommercial on December 13, 2026 ([CHANGELOG][cpp-changelog]). We don't
  know what license ARDOP 2 will have. See [Licensing](#licensing).

## How Burst Mode works

ARDOP FM runs the Burst link over FM radios, so we start with Burst itself.
All facts in this section come from the [technical description][tech] unless
another source is linked.

### Legacy ARDOP and Burst Mode side by side

| | Legacy ARDOP | Burst Mode |
|---|---|---|
| Waveforms | 4/8/16FSK, 4/8PSK, 16QAM (600-baud 4FSK for FM) | OFDM with QPSK, 16/64/256-QAM; 32/16/8/4-tone FSK; synced tone frames |
| Bandwidths | 200, 500, 1000, 2000 Hz | 500, 1000, 2000, 2400 Hz (all centered on 1500 Hz) |
| Carriers | One to a few | 19 to 101, 23.44 Hz apart |
| FEC | Reed-Solomon, short blocks, hard decisions | Irregular repeat-accumulate LDPC, 6,480-bit words, soft decisions, rates 1/4 to 0.85 plus 2/4/8/16× repetition |
| Frame length | About 1 to a few seconds, ACK after every frame | 10-30 s of words on HF, up to 25 s per frame on FM, one reply for all of them |
| Retries | The whole frame | Only the words that failed, combined with earlier copies |
| Rate control | Step one frame type up or down | Probability model of the path's effective S/N |
| Weakest format | 4FSK, 200 Hz | QPSK rate 1/4 sent 16 times: about −14 dB S/N in 3 kHz |
| Strongest format | 16QAM, 2000 Hz | 256-QAM rate 0.85, about 13 kbit/s before framing (rate 0.92 on FM) |

### The OFDM waveform

- **Numerology.** 12 kHz sample rate, a 512-point FFT (42.7 ms) and a
  60-sample guard interval (5 ms), so each symbol lasts 47.7 ms. Carriers are
  12000 / 512 = 23.4375 Hz apart at every width.

  | `ARQBW` | Carriers | Occupied width | Tone formats |
  |---|---:|---|---|
  | `2400MAX` | 101 | about 2,370 Hz | 32 and 16 tones |
  | `2000MAX` | 85 | about 1,990 Hz | 32 and 16 tones |
  | `1000MAX` | 41 | about 960 Hz | 16 and 8 tones |
  | `500MAX` | 19 | about 450 Hz | 8 and 4 tones |

- **Pilots.** One cell in twelve is a pilot. Pilots step across the
  carriers, so every fourth carrier is refreshed every 0.14 s.
- **Frame layout.** Two training symbols (detection and timing), then two
  signal symbols carrying 18 bits that describe the frame (format, word
  count and so on), then data symbols. Data is arranged in groups of up to
  about 5 s, and each group's words are interleaved over the whole group in
  time and frequency, so a fade or click damages all words a little instead
  of one word completely.
- **One peak power.** All formats are sent at the same peak power, so their
  decoding thresholds can be compared directly. The weakest formats are
  driven harder into the transmit limiter for about 0.5 dB more average
  power.
- **Tone formats.** For paths that fade too fast to track carrier phase
  (auroral and polar paths), there are tone formats where the receiver only
  measures energy per tone. A 6 ms guard per tone absorbs late echoes.

### Long transmissions and one reply

Every turnaround costs time: the sender stops, the radios switch, the reply
is sent and decoded, and the radios switch back. Legacy ARDOP pays that cost
for every short frame. Burst sends many coded words in one transmission and
gets back one **control word**: 18 bytes plus a checksum in about half a
second. It reports which words arrived, the measured S/N, and flow
information. On weak paths the control word is repeated, and repeated copies
are combined like data words.

According to the description, this is where most of Burst's speed gain on
good paths comes from. On weak paths, most of the gain comes from the coding
and the word-by-word retries.

### FEC, combining and retries

- **LDPC.** A few data bits take part in many parity checks and the rest in
  three. The strongly connected bits are resolved first and then help the
  others. The code graph comes from a fixed seed, so both stations build the
  same one without sending it. Code rates are 1/4, 1/3, 0.4, 1/2, 0.55, 0.6,
  2/3, 0.65, 0.7, 0.75 and 0.85. Each word has its own checksum.
- **Iterative channel estimation.** When a word fails, the decoder's improved
  guess of the data is used as extra pilots, the channel is estimated again,
  and the word is decoded again. The OFDM estimator first tries a
  slow-fading model, then a fast-fading one, and remembers which one worked.
- **Soft combining.** A failed word's soft values are kept. When the word is
  repeated, the new copy's values are added and the sum is decoded. The rate
  controller counts a repeated word as about 3 dB stronger.
- **Selective retries.** Only failed words are sent again, ahead of new data,
  and possibly in a sturdier format. A lost word costs only its share of the
  next transmission.

### Statistical speed selection

Each format has one number: the S/N (peak power, in 3 kHz) at which it
decodes most words in white noise, measured through the real encoder,
limiter and decoder. The rate controller keeps a probability for every
effective S/N of the path from −20 to +40 dB, in 0.5 dB steps. Every word that
arrives or fails updates it. Every S/N measurement, including the far
station's report, is a weaker hint. The whole picture blurs a little after
every exchange, because paths change. The controller then sends the format
with the highest expected delivered bytes per second, counting the reply, the
turnaround and any repeats.

Two rules on top of that matter for us. A transmission that is lost entirely,
while the far station reports a level far below what the format needs, makes
the higher levels unlikely at once. And **on FM, a format that loses most of a
transmission is not used again until slower formats have arrived whole.**

### Starting a session

- **`ARQCALL`** is always a legacy ARDOP call. After the legacy connection is
  up, a current station offers Burst with a probe frame. If the peer is
  current, both agree on the bandwidth and switch to the Burst stream, and the
  host gets `STATUS BURST-STREAM CONNECTED`. If not, the session stays legacy.
  Winlink Express uses this to call HF gateways, because most still run legacy
  ARDOP.
- **`BURSTCALL`** uses Burst call frames from the first frame. It is used for
  peer-to-peer sessions with the "start in Burst Mode" option, and for **every
  ARDOP FM session**. A legacy station does not answer it, and it does not fall
  back to legacy ([K3JSJ][k3jsj]).

### Ending a session

When the host disconnects and everything it sent has been acknowledged, the
other side gets at least 60 seconds to finish (longer while data is still
arriving). After that, an abort word closes the link. An idle link ends after
the host's `ARQTIMEOUT`, and a link that makes no progress for 300 s ends on
its own.

### Measured performance

The numbers below are from the developers and their test group, including
VA3ZTF's measurements on a separate [HF modem bench][bench].

- **Burst vs legacy ARDOP** (same build, simulator): 2.5-5.7× faster from 10
  to 30 dB in white noise, about 10.7× on the ITU disturbed channel at 20 dB.
  Burst completed transfers at 0 dB where legacy did not.
- **Burst vs Data2G** (simulator, equal peak power, 6 runs per point):
  1.2-2.2× faster from −5 to +30 dB on white noise and ITU "good".
- **Separate bench** (VA3ZTF, IONOS hardware simulator): ARDOP reached 8.8
  kbit/s at its top format and 7.4 kbit/s over a 250 KB session, against 6.6
  and 5.7 for Data2G 0.5.1. An earlier comparison by another tester found the
  two about level at moderate S/N; the developers attribute that to a noise
  floor in that bench and a receive backlog fixed in later builds
  ([tech §12, §21][tech]).
- **Floor.** No complete transfers below about −5 dB S/N on the standard
  channels.

These are all HF results. FM numbers follow below.

### Why might ARDOP-Burst beat Data2G on HF?

The comparison is **ARDOP-Burst versus Data2G HF**, not classic ARDOP versus
Data2G. Both Burst and Data2G already use OFDM, LDPC, selective retries with
soft combining, and adaptive mode selection. The interesting differences
are in how much airtime they spend on each job.

- **More room for data in the OFDM grid.** ARDOP's 42.7 ms useful symbol and
  5 ms guard leave about 90% of each symbol for the useful signal. Its pilots
  take one cell in twelve, leaving about **82%** of the grid for data.
  [Data2G HF's OFDM grid][d2g-grid] uses a 20 ms useful symbol, a 4 ms guard,
  and about one pilot cell in six, leaving about **69%**. At equal bandwidth,
  modulation and code rate, that is roughly **18% more room for data**
  before headers and replies, not an 18% measured speed gain. The tradeoff
  is that longer symbols and closer carriers are more sensitive to
  rapid channel changes and residual frequency offset.
- **Less time waiting for the radio to turn around.** ARDOP can send many
  codewords over 10-30 seconds on HF and acknowledge them with one short
  reply. That spreads the cost of keying, switching direction and replying
  over more data. This is a clear advantage over classic ARDOP, but
  [Data2G also groups codewords into bursts][d2g-arq]. How much either saves
  depends on the burst sizes and reply airtime actually used in the test.
- **Different ways to recover from errors.** ARDOP interleaves its
  6,480-bit LDPC codewords across time and frequency, can refine its channel
  estimate after a failed decode, and combines repeated copies. Data2G
  uses incremental redundancy: it can send new parity for a failed
  codeword rather than repeating the same bits. Both adapt their modes to
  the link. The benchmark did not isolate how much any of these choices
  contributed to the measured gap.

**What carries over to FM?** The HF result does not tell us which is faster
on a handheld. [Data2G FM](data2g-fm-integration-plan.md) uses a shorter
2 ms guard, discounts symbols hit by FM clicks, and lets each station
advertise its turnaround time. ARDOP's long bursts could help on Bluetooth,
but SBC compression and the radio's voice filtering may keep both modems
below their fastest formats. We don't have a matched FM comparison on that
audio path.

### CPU and slow computers

- A port of Takuya Ooura's real-input FFT, cached per thread and per size.
- LDPC words are decoded in parallel on all available cores, as are tone
  decoding and the long-heading search.
- Listening for calls costs about 30 ms of CPU per second of audio (3% of one
  core).
- The refinement passes after the first decode may use only a share of the
  audio's duration, so a slow computer keeps up.
- A **receive load guard** limits the most expensive decodes when decoding
  falls about a second behind, and lifts the limit after 10 s of keeping up.
- Reply deadlines include margins for slow radios and slow PCs, and a late
  reply that is still arriving is waited for. In the developers' words, the
  design "favors a link that works reliably on modest equipment over the last
  few percent of speed on the best equipment."

That last point is very good news for a modem whose audio travels over
Bluetooth.

## ARDOP FM

ARDOP FM runs the Burst link over FM voice radios: through the radio's data
port or its speaker and microphone connections. PTT can come from CAT, a COM
port, a CM108-type sound interface, or VOX.

### Narrow and Wide

- **FM Narrow** uses the Burst OFDM waveform in the audio passband, with
  formats and decoding points adjusted for FM. An FM channel has no
  multipath, so carrier formats decode about 3 dB below their HF points. A
  faster top format, 256-QAM rate 0.92, is added. Data frames last up to 25 s.
  RMS channel lists already use **channel type 44** for ARDOP FM Narrow.
- **FM Wide** runs the modem at a virtual 24 kHz sample rate. That doubles
  the carrier spacing (to 46.875 Hz) and the signal bandwidth. It is meant for
  radios and links that pass wide audio, such as 9600-baud data ports. It
  still needs its own CMS channel type.

The description doesn't say which of the four Burst widths FM Narrow uses.
If it is the 2400 Hz grid, the carriers span about 315-2685 Hz, which fits a
radio's 300-3000 Hz voice path. Wide would then span about 4.7 kHz and need a
flat audio path. We should confirm this with the authors.

### Speed

| | FM Narrow | FM Wide |
|---|---:|---:|
| Simulator, 40 dB (100 KB transfers) | ~74,600 B/min | ~143,000 B/min |
| Simulator, 12 dB | ~46,000 B/min | ~43,000 B/min |
| VARA FM, simulator, 40 dB (same benchmark) | 71,600 B/min | 121,800 B/min |
| On air, remote station to RMS Packet | 65 KB in ~1.5 min (43,560 B/min) | — |
| VARA FM, on air (same benchmark) | 24,598 B/min | — |

74,600 bytes per minute is about 9.9 kbit/s of delivered data. These are
the developers' numbers, measured on real radio interfaces, not on
handhelds over Bluetooth.

### Digipeating

ARDOP FM can relay through one or two digipeaters. A digipeater repeats every
frame unchanged right after hearing it. Acknowledgments run end to end, with
no per-hop ACKs, so the whole path runs at one speed. A failed word is
replaced by a stand-in so later words keep their positions. Hosts call with
`BURSTCALL <target> VIA <d1> [<d2>]`, and the connection reports its path.

Every ARDOP FM station can digipeat. "Enable digipeating" is **on by
default**, and a digipeater sends its CW ID before a repeat at least every 9
minutes. In the simulator at 40 dB, one hop carries 23,700 B/min (46% of a
direct link) and two hops 17,500 B/min.

### Automatic signal-level check

FM radios are very sensitive to audio drive. With too little, the signal is
weak; with too much, the deviation limiter distorts it. The **FM level test**
(`FMLEVELTEST <call> [AUTO]`) sends a continuous three-tone signal in short
transmissions. The other station measures level and distortion and reports
back. With `AUTO`, ARDOP adjusts its drive level over up to four rounds and
reports `DRIVELEVEL AUTO n`, which the host saves. A run takes about 40 s and
ends with one CW ID. The RMS Packet guide also uses it to decide between Wide
and Narrow. It needs another station on frequency running ARDOP FM.

### FM busy detector

A separate busy detector works on the **48 kHz** FM audio before
resampling. It learns the channel's quiet profile (saved between sessions)
and looks for the quieting, rise and shape of a carrier coming up, so it
recognizes FM traffic of any kind. When the channel is busy, Winlink Express
offers Connect, Wait for clear (with a random 3-10 s wait after the channel
clears), or Cancel.

### The session-in-progress marker

On FM, a station that hears only one side of a session (a hidden terminal)
might call into it. Every FM session transmission carries a short marker in
its lead-in: "in session" from the caller and "ending" from the answering
station as the session closes. A station that hears the marker while calling
stops after about 10 s and tells its host `REJECTEDBUSY`. An idle station
treats the channel as busy for 35 s after "in session" and 12 s after
"ending".

### TX delay and VOX

FM transmissions start with a lead-in, **TX Delay, 500 ms by default on FM**.
With VOX keying, the lead-in is a three-tone signal at the frame's peak
level, because silence does not key a VOX interface such as a SignaLink.

### Encryption

AES-256 transmission encryption is available for non-amateur operation where
permitted (SHARES, MARS and similar). It is not permitted with amateur
callsigns, and Morse ID is for amateur operation only ([RMS Packet
guide][rmspkt]). HTCommander would not expose encryption.

## The host interface

ARDOP 1.9 keeps the classic ARDOP host interface: a text **command port** and
a binary **data port** over TCP. HF uses ports 8515/8516. **FM uses its own
pair, 8517/8518**, and its own settings file, so one `ARDOP_Win.exe` serves
both.

The classic protocol, as implemented by ardopcf ([host
commands][ardopcf-host]) and Pat:

- Commands and replies are text lines terminated with `\r`.
- Data to the TNC is framed as a 2-byte big-endian length followed by the
  bytes. Data from the TNC is a 2-byte length, a 3-character tag (`ARQ`,
  `FEC` or `IDF`) and the bytes.
- Core commands are `INITIALIZE`, `MYCALL`, `LISTEN`, `ARQBW`, `ARQTIMEOUT`,
  `DRIVELEVEL`, `BUSYDET`, `ARQCALL`, `DISCONNECT`, `ABORT` and `BUFFER`.
  Asynchronous reports include `NEWSTATE`, `CONNECTED`, `DISCONNECTED`,
  `BUFFER`, `BUSY`, `PENDING` and `CANCELPENDING`.
- When the TNC is not configured to key the radio itself, it sends `PTT
  TRUE` and `PTT FALSE` to the host, and the host keys the radio. ardopcf
  documents that the radio should be keyed within 50 ms of `PTT TRUE`.

ARDOP 1.9 adds the following ([tech §18][tech]). All of it is optional, and
a host that doesn't use it sees legacy behavior:

| Command or report | Meaning |
|---|---|
| `VERSION` reply | Now lists capabilities, e.g. `BURSTCALL=1 BURSTCALLMAX=n DIGI=1 WINLINK=1 CALLREADY=1 NEWCHANNEL=1`. Hosts use a feature only if it is listed. |
| `BURSTCALL <call> [VIA d1 [d2]]` | Place a Burst call; on FM, through up to two digipeaters. |
| `ARQBW 500MAX` … `2400MAX` | Burst follows the chosen width. |
| `STATUS BURST-SELECTION ...`, `STATUS BURST-STREAM CONNECTED <id>` | Progress of the Burst agreement, and the moment the link enters Burst. |
| `SPEEDREPORT TRUE` / `SPEED ...` | A report per data frame: Burst or legacy, modulation, width, payload and FEC repairs. |
| `BUFFER n` | Bytes still queued. In Burst, it falls only when data is **acknowledged**, so the host can count delivered bytes. |
| `CONNECTED <call> <bw> [VIA d1 [d2]]` | A digipeated FM connection reports its path. |
| `WINLINK-HF` / `WINLINK-FM` | Tells ARDOP which Winlink program started it, so host-controlled settings are grayed out. |
| `FMBANDWIDTH`, `DIGIPEATER` | FM Narrow/Wide, and this station's digipeater setting. |
| `FMLEVELTEST <call> [AUTO]` | Run the FM level check; with `AUTO`, report `DRIVELEVEL AUTO n`. |
| `REJECTEDBUSY` | An FM call was stopped because another session holds the channel. |

This vocabulary is what we would code against, whatever runs the modem.

## Bringing ARDOP FM into HTCommander

### What HTCommander already provides

Most of what a new FM modem needs already exists from the
[XARA](xara-modem-integration-plan.md),
[VardeFM](vardefm-native-port-plan.md) and
[Data2G FM](data2g-fm-integration-plan.md) work:

- [software_modem.dart](../../src/lib/radio/software_modem.dart) holds
  `SoftwareModemMode { none, afsk1200, psk2400, xara, vardefm, data2gfm }`.
  It creates one modem instance per radio, forwards receive PCM and the
  radio's receiving state, and sends generated audio out through
  `TransmitVoicePCM` with `IsDataFrame: true`.
- [data2g_fm_modem.dart](../../src/lib/radio/data2g_fm_modem.dart) runs a
  native modem in its own isolate behind a text, VARA-style command
  interface, with connect/send/disconnect/abort broker commands and link
  events. Terminal uses them for contacts, and the BBS answers incoming
  calls.
- [winlink_client.dart](../../src/lib/winlink/winlink_client.dart) has
  `WinlinkTransportType { x25, tcp, xara }`, so B2F already runs over a
  connected byte stream that is not AX.25.
- The [Winlink gateway directory](winlink-gateway-directory.md) knows each
  RMS channel's modes, currently packet and VARA FM.
- [Audio Receive Devices](audio-receive-devices.md) already connect
  computer sound-card inputs to the software modems.
- Signal Analysis shows per-burst details for XARA, VardeFM and Data2G FM.

### Three ways to bring it in

| | A. External TNC | B. Embed the source | C. Reimplement from the description |
|---|---|---|---|
| Possible today | **Yes** (Windows) | No: not published | No: not enough detail |
| HTCommander's role | ARDOP host, like Pat | Host and modem | Host and modem |
| Audio | The TNC's sound card | Our Bluetooth path | Our Bluetooth path |
| Platforms | Windows today | Windows, Linux, macOS, Android | All native platforms |
| Tracks upstream changes | Automatically | Re-vendor a pinned revision | By hand |

**C is out.** The technical description is very good, but it is not a
protocol specification. It doesn't give the LDPC seed or graph construction,
the format table, the 18-bit signal field, the control-word layout, the Burst
offer and call frames, or the session marker. Reconstructing those from a
closed binary isn't something we want to do, and it would mean following a
beta protocol that changes with each update.

**B is where we want to end up,** as with Data2G FM: compile the upstream
core as a native asset with a small C ABI shim, and run it in an isolate
behind our Bluetooth audio. That depends on ARSFI publishing ARDOP 2 under
terms we can ship (see [Licensing](#licensing)).

**A is what we can do now,** and it isn't wasted work, because of the
following design choice.

### One host layer for both stages

Data2G FM showed that a modem with a **text command interface** fits
HTCommander well: our shim passes command lines into the native core and
reads status lines and session bytes back. ARDOP's host interface is already
that kind of interface. So we would write the ARDOP host side once, in Dart,
against an abstract link:

```text
          Terminal / Winlink B2F / BBS (unchanged)
                          |
   per-radio connected-stream commands and events (data broker)
   ArdopFmConnect / Send / Disconnect / Abort / LevelTest
   ArdopFmLinkState / Event / DataReceived / Buffer / Speed
                          |
 --------------- Dart: ArdopHost (protocol logic) ----------------
   VERSION capability check (require BURSTCALL=1),
   MYCALL / FMBANDWIDTH / DIGIPEATER / ARQTIMEOUT / DRIVELEVEL,
   BURSTCALL [VIA], CONNECTED [VIA] parsing, BUFFER accounting,
   SPEED reports, REJECTEDBUSY, PTT TRUE/FALSE, data framing
                          |
            abstract ArdopTncLink (lines + data blocks)
               /                                  \
   Stage A: TcpArdopTncLink              Stage B: FfiArdopTncLink
   127.0.0.1:8517 / 8518                 in-process native core
   external ARDOP_Win 1.9 (FM)           in an isolate, fed with our
   using its own sound card              32 kHz Bluetooth audio
```

The broker commands and events mirror `Data2gFm*`, so Terminal, Winlink and
the BBS see one more connected-stream modem with the same shape.

### Stage A: HTCommander as an ARDOP FM host

**A1: a radio on a sound card (the useful case).** Many desktop users have a
mobile or base rig on a SignaLink or Digirig, which is exactly how RMS Packet
sysops run ARDOP FM. In this mode, `ARDOP_Win.exe` owns the audio and PTT, and
HTCommander only connects to ports 8517/8518. HTCommander then becomes an
ARDOP FM client like Pat: it can use Winlink (including the gateway
directory, see below), a Terminal contact, and the BBS for incoming calls.
HTCommander doesn't touch the audio, so it doesn't add Bluetooth problems.

Details:

- **Launching.** Like Winlink Express, we can start `ARDOP_Win.exe` with the
  FM ports, or connect to one that is already running. The path, host and
  ports are settings, and we connect to localhost by default.
- **Capability check.** Before calling, send `VERSION` and require
  `BURSTCALL=1`. Without it, the TNC can't do ARDOP FM, and we tell the user
  to update.
- **Settings we own.** `MYCALL`, `FMBANDWIDTH NARROW|WIDE`, `DIGIPEATER`,
  `ARQTIMEOUT`, `DRIVELEVEL` and `LISTEN`. As with Data2G FM, we only
  `LISTEN TRUE` while a BBS is enabled. We don't send `WINLINK-FM`: we are not
  a Winlink program, and we don't want ARDOP to gray out its own settings.
- **Progress.** We turn on `SPEEDREPORT TRUE` and show the `SPEED` line
  (modulation, width, payload, FEC repairs) in the Winlink and Terminal
  status, and count progress from `BUFFER`, which in Burst falls only on
  acknowledgment.
- **Level test.** We add a button that runs `FMLEVELTEST <call> AUTO` and
  saves the reported drive level.
- **Busy.** `REJECTEDBUSY` and `BUSY` are shown with the same choices
  Express offers: connect anyway, wait for clear, or cancel.

**A2: a Benshi handheld through an audio bridge (lab only).** To use ARDOP_Win
with a Bluetooth handheld, HTCommander would play the radio's received audio
into a virtual audio device that ARDOP captures from, and capture ARDOP's
transmit audio from another one. The TNC's `PTT TRUE/FALSE` reports (if ARDOP
1.9 still sends them with no PTT configured), or its VOX three-tone lead-in,
would tell us when to key the radio and stream that audio through
`TransmitVoicePCM`. This works, but it requires a third-party virtual cable
driver, two programs, two sets of levels, and Windows-only resampling between
32, 12 and 48 kHz that we don't control. We reached the same conclusion for
Data2G's option 1: fine for measuring the Bluetooth path against a real ARDOP
FM station, but not a product.

**Platform.** Stage A is Windows-only today, because ARDOP_Win is. It would
be gated like other desktop-only features, and it would follow a future
cross-platform ARDOP 2 (ARDOP_CPP 2.0.0) to macOS and Linux with only path
and launch changes.

### Stage B: the embedded modem

When ARDOP 2 source is published under terms we can ship, we follow the
Data2G FM pattern:

- **Vendoring.** Copy the modem and protocol core, pinned and unmodified,
  into `src/native/third_party/ardop2/`, with an `UPSTREAM.md` recording the
  revision. ARDOP_CPP's layout suggests that the TNC core can be built
  without its Qt GUI (`ardop-tnc` is headless) and without miniaudio. We
  would leave out the GUI, the sound card layer and CAT control.
- **Toolchain.** ARDOP_CPP requires C++23, with MSVC 17.10+, GCC 14+, Clang
  19+ or Apple clang 16+ ([README][cpp]). Our Linux build currently installs
  clang-18 from apt.llvm.org for Data2G's C++20 ([build-linux.yaml](../../.github/workflows/build-linux.yaml)),
  and the Android NDK's clang version would need checking. If ARDOP 2 keeps
  that requirement, the hook (`hook/ardop.dart`, beside `hook/data2g.dart`)
  needs a toolchain bump on those platforms.
- **The shim.** It is shaped like the Data2G one, and deliberately keeps the
  ARDOP host vocabulary so the Dart `ArdopHost` doesn't change:

  ```c
  typedef struct ht_ardop ht_ardop;

  ht_ardop* ht_ardop_create(int fm_wide, uint64_t seed);
  // Feed n samples at the modem's rate; get n out and the PTT state.
  int  ht_ardop_step(ht_ardop*, const float* in, int n, float* out, int* ptt);
  int  ht_ardop_command(ht_ardop*, const char* line);   // "MYCALL ...", "BURSTCALL ..."
  int  ht_ardop_data_in(ht_ardop*, const uint8_t* p, int n);
  int  ht_ardop_poll_line(ht_ardop*, char* buf, int cap);   // NEWSTATE, CONNECTED, BUFFER, SPEED, ...
  int  ht_ardop_poll_data(ht_ardop*, uint8_t* buf, int cap);
  const char* ht_ardop_last_error(ht_ardop*);
  void ht_ardop_destroy(ht_ardop*);
  ```

- **Sample rates.** Bluetooth gives us 32 kHz PCM16. The Burst modem runs at
  12 kHz, which is a rational 8:3 resample (Data2G's 16 kHz was an easy 2:1).
  FM Wide's virtual 24 kHz would be 4:3, but we wouldn't offer Wide over
  Bluetooth (see below). The FM busy detector expects 48 kHz, 3:2 from ours.
  We should ask whether it can take our rate directly; otherwise
  HTCommander's own carrier state stays in charge of listen-before-talk, as
  for the other modems.
- **Threads.** The core decodes LDPC words in parallel across cores. That is
  fine inside our isolate, as Data2G's worker pool is, but we should cap the
  thread count on phones.
- **A sample clock.** The modem's timers run on its sample count, and our
  radio stops sending audio when squelch closes. The isolate fills those gaps
  with silence in real time, using the same rules as Data2G FM (fill to wall
  clock minus 200 ms while idle, and only after a stall of 1 s or more while
  receiving).
- **Platforms.** Windows, Linux, macOS and Android, like the other software
  modems (not web, not iOS).

## Radio-path decisions

These apply to both stages whenever a Benshi handheld carries the audio.

**Narrow only.** FM Wide is for 9600-baud data ports and flat audio paths. A
Benshi handheld's Bluetooth audio goes through the voice path, with
pre-emphasis, a limiter and the radio's audio filters. We would offer Narrow,
and keep Wide hidden unless a sound-card radio in stage A1 is being used,
where the user and the level test can choose.

**Let the rate controller find our ceiling.** Our receive path adds SBC at
the radio's default bitpool. As with Data2G's `f55` ladder, we don't expect
the 256-QAM rate 0.92 top format to survive it. The good news is that Burst's
rate controller is designed for this: it learns from each word that arrives
or fails, and on FM it won't go back to a format that lost most of a
transmission until slower formats have arrived whole. We don't need to
hard-code a cap, but Signal Analysis should show which formats are used,
so we can see where the ceiling is.

**Use the level test for calibration.** Burst sends every format at one
peak power, and the FM level test sets the drive. HTCommander's transmit
chain must not normalize or compress modem audio, as we already require for
Data2G FM. The level test is the one place where our gain is calibrated, and
it gives the user the same tool RMS Packet sysops use.

**Bluetooth latency is the open question.** Burst should handle Bluetooth
latency better than per-frame-ACK protocols: up to 25 s of data per
transmission and one 0.5 s control word reply means a few hundred
milliseconds of Bluetooth delay costs far less goodput than in a protocol
that turns around every second. The 500 ms default TX Delay and the margins
for "slow radios and slow PCs" point the same way. But unlike Data2G FM,
ARDOP doesn't (as far as we know) let a station **advertise** its turnaround
time to the peer. If our transmit queue plus SBC encoding plus Bluetooth
buffering pushes a control word past the far station's reply deadline, we
will see retries or dropped links. This is the first thing to measure in stage
A2, and the first question for the developers.

**Squelch and the FM busy detector.** The FM busy detector learns the
channel's *quiet profile* and looks for the quieting when a carrier comes up.
That is what open-squelch FM audio looks like on a sound-card radio. Our
Bluetooth feed is squelched, so between signals the detector would see our
silence fill instead of hiss. For the embedded modem we should test the
detector on squelched input, or run the radio with squelch open while
ARDOP FM is active. Until we know, HTCommander's carrier detect is the busy
authority.

**Duty cycle.** A Burst FM data frame can last 25 seconds. On a handheld,
that is a long transmission: battery and heat both matter. We should default
to low power for ARDOP FM on handhelds, and say so in the UI.

**Digipeating off by default.** ARDOP enables digipeating by default, which
makes sense for fixed stations. A handheld that suddenly retransmits
other stations' 25-second frames is not what a user expects. HTCommander would
send `DIGIPEATER` off by default and leave it as an opt-in. *Calling* through
digipeaters (`BURSTCALL ... VIA`) would be available from the start, with the
path shown in the session window.

**The session marker is a feature for us.** A handheld in a car is the
typical hidden terminal. `REJECTEDBUSY` should be clearly shown in the UI
("another ARDOP FM session is using this channel"), not reported as a generic
connection failure.

## Winlink integration

- **Transport.** Add `WinlinkTransportType.ardop` to
  [winlink_client.dart](../../src/lib/winlink/winlink_client.dart). B2F
  runs over the ARDOP byte stream the same way it runs over XARA. Every FM
  call is a `BURSTCALL`, with an optional `VIA` path.
- **Gateway directory.** CMS lists ARDOP FM Narrow channels as **type 44**.
  Our directory format stores per-channel modes as a bitmask, currently
  packet (1) and VARA FM (2), in
  [winlink_gateway.dart](../../src/lib/winlink/winlink_gateway.dart). We
  would add an ARDOP FM bit (4) to `WinlinkGatewayChannel`, collect those
  channels in [build_winlink_db.py](../../src/tools/build_winlink_db.py),
  and show "ARDOP FM" next to "Packet 1200" and "XARA-FM". One catch: the
  current parser in
  [winlink_gateway_database.dart](../../src/lib/winlink/winlink_gateway_database.dart)
  throws on any unknown mode bit, so older builds would reject such a file.
  The new bit therefore needs a format version bump, and the old format
  should keep being published until older builds are gone. When CMS adds a
  type for FM Wide, it gets its own bit.
- **Gateway choice.** When a gateway offers several FM modes on a frequency,
  [winlink_gateway_options.dart](../../src/lib/winlink/winlink_gateway_options.dart)
  would include ARDOP FM only when an ARDOP TNC is configured (stage A) or the
  native modem is available (stage B), the same way XARA is offered only when
  it is available.
- **Many small messages.** The developers note that each batch of message
  proposals costs several turnarounds, and proposals now go up to five
  messages per batch. HTCommander's B2F code should batch proposals the same
  way so a session with several short messages doesn't spend most of its
  time on handshakes.
- **CMS idle limit.** On a very slow path, a batch that takes more than 15
  minutes can hit the CMS idle limit for the gateway connection. That is
  unlikely on FM, but the Winlink UI should show delivered bytes from
  `BUFFER` so a slow session is visibly still making progress.

## Licensing

HTCommander is Apache 2.0.

- **Stage A involves no ARDOP code.** We speak a documented TCP protocol to a
  separate program the user installs with the Winlink software. That is how
  Pat, MacWinlink and Winlink Express itself use ARDOP. We would not
  redistribute `ARDOP_Win.exe`.
- **Stage B depends on ARDOP 2's license.** If ARDOP 2 follows ARDOP_CPP's
  **PolyForm Noncommercial 1.0.0**, it allows use, change and redistribution
  for noncommercial purposes. It explicitly covers charitable, public-safety
  and government organizations. But vendoring it into HTCommander would put a
  noncommercial condition on every build that includes it, and Apache 2.0
  doesn't have that condition. Our options would be to:
  - build the ARDOP modem as a separate, optional component with its own
    license, outside the Apache-2.0 tree;
  - ask ARSFI for a written exception, similar to Data2G's interface
    exception, that allows embedding in a free, open-source station program;
    or
  - stay with stage A.

  This is our reading, not legal advice. ARDOP_CPP's own license already
  includes one added permission (for LGPL libraries), so asking for another
  is a reasonable request.

## Questions for the Winlink team

Before we write code beyond stage A, we would like to know:

1. **Source and license.** When will ARDOP 2 (Burst and FM) be published,
   where (ARDOP_CPP 2.0.0?), and under what license? Would ARSFI grant an
   embedding exception for free, open-source station software?
2. **FM Narrow's carrier plan.** Which Burst width does FM Narrow use, and
   what audio range does it occupy?
3. **Turnaround tolerance.** What reply deadline does ARDOP FM allow, and can
   a station with extra transmit latency (Bluetooth audio, about 0.3-0.5 s)
   advertise it, as Data2G's `t_turn` does?
4. **Host PTT.** Does ARDOP_Win 1.9 still send `PTT TRUE/FALSE` to the host
   when no PTT method is configured?
5. **Busy detector input.** Does the FM busy detector work with squelched
   audio and gaps, or does it need open squelch? Can it take a sample rate
   other than 48 kHz?
6. **A written FM protocol description.** Even a short frame-level
   description would let us build a capture decoder for Signal Analysis and
   the packet capture before stage B.
7. **FM Wide's channel type**, once CMS assigns one.

## Validation plan

Each step has an exit test, as in the earlier modem plans:

1. **Host layer, no radio.** `ArdopHost` against a scripted fake TNC (a
   local TCP server replaying recorded ARDOP 1.9 command/data exchanges):
   capability parsing, `BURSTCALL ... VIA`, `CONNECTED ... VIA`, data
   framing in both directions, `BUFFER` accounting, `REJECTEDBUSY`,
   disconnect, abort. No real TNC needed, so this runs in CI.
2. **Host layer, real legacy TNC.** The same code drives ardopcf or ARDOP_CPP
   on the HF ports with `ARQCALL` between two instances through a loopback
   audio path. This doesn't test Burst, but it tests our plumbing against
   independent implementations.
3. **Two ARDOP_Win 1.9 FM instances on one PC**, through virtual audio
   cables: HTCommander on one side, Winlink Express on the other. FM Narrow
   `BURSTCALL`, a Winlink P2P session both ways, and the level test.
4. **On the air, stage A1.** A sound-card mobile rig: HTCommander connects
   to an RMS Packet gateway that offers ARDOP FM (channel type 44) and
   exchanges Winlink mail. Then one session through a digipeater.
5. **Bluetooth measurements, stage A2.** A Benshi handheld through the
   audio bridge against a sound-card ARDOP FM station: level test result,
   measured transmit latency, highest format reached, retries per session,
   and whether control words miss their deadline. Repeat with Data2G FM
   using the same radios, channel conditions and payloads, with each modem's
   levels calibrated. Compare delivered bytes per second from connect
   through disconnect and the fraction of transfers that complete. These
   numbers decide whether stage B is worth building for handhelds.
6. **Stage B**, once the source is available: the embedded modem must make
   the same frames as ARDOP_Win for the same input (the developers' simulator
   is sample-clocked and byte-reproducible, which makes this practical), and
   then repeat steps 3-5 with the radio's Bluetooth audio feeding the
   embedded modem directly.

## Summary

- **ARDOP-Burst is a new modem under the old ARDOP name.** It uses OFDM
  with 19-101 carriers 23.44 Hz apart in 500-2400 Hz of audio (sampled at
  12 kHz), QPSK to 256-QAM, 6,480-bit
  IRA-LDPC words with soft decoding and iterative channel estimation, long
  transmissions with a single control-word reply, word-level retries with soft
  combining, and a probabilistic rate controller. On the developers'
  simulator it is 2.5-11× faster than legacy ARDOP and 1.2-2.2× faster than
  Data2G on HF. That result doesn't establish an advantage over Data2G FM
  on a Bluetooth handheld.
- **ARDOP FM is Burst over FM radios.** Narrow uses the voice passband and
  Wide a virtual 24 kHz rate for 9600-baud ports. Every FM session is a
  `BURSTCALL`. It adds one- and two-hop digipeating, an automatic level test,
  an FM busy detector and a hidden-terminal session marker. In the
  simulator, Narrow moves about 74,600 B/min at 40 dB, and RMS Packet
  gateways can already offer it (channel type 44).
- **Its design suits a Bluetooth handheld:** long frames make our latency
  cheaper, the rate controller finds the SBC ceiling on its own, and the level
  test calibrates our drive.
- **But it is Windows-only and closed for now.** The source is promised after
  field testing, and the cross-platform port's current license
  is noncommercial.
- **So we would integrate it in two stages around one Dart ARDOP host
  layer.** Stage A drives an external ARDOP_Win over TCP ports 8517/8518.
  That is useful now with sound-card radios, and a measurement bench for
  handhelds. Stage B embeds ARDOP 2's core behind a C ABI shim when it is
  published under terms we can ship, and replaces the TCP link with FFI
  without changing anything above it.

[announce]: https://winlink.org/content/ardop_burst_now_available_winlink_beta_updates
[tech]: https://winlink.org/sites/default/files/ardop-burst-mode-description_0.pdf
[rmspkt]: https://winlink.org/sites/default/files/guide_to_adding_ardop_fm_to_rms_packet_dec_2026_v1.pdf
[wgn]: https://winlink.org/sites/default/files/wgn-report.pdf
[fading]: https://winlink.org/sites/default/files/fading-report.pdf
[bench]: https://github.com/jjones9527/hf-modem-bench
[d2g-grid]: https://github.com/arodland/Data2G/blob/d1f9ff8a/data2g/config.py
[d2g-arq]: https://github.com/arodland/Data2G/blob/d1f9ff8a/docs/arq.md
[k3jsj]: https://k3jsj.net/modems/ardop-burst/
[cpp]: https://github.com/ARSFI/ARDOP_CPP
[cpp-changelog]: https://github.com/ARSFI/ARDOP_CPP/blob/main/CHANGELOG.md
[ardopcf]: https://github.com/pflarue/ardop
[ardopcf-host]: https://github.com/pflarue/ardop/blob/master/docs/Host_Interface_Commands.md
