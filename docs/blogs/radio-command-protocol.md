# Every Command a Benshi Radio Understands: A Complete Protocol Reference

*A reference deep-dive on the wire protocol HTCommander speaks to Benshi
handheld radios (BTech UV-Pro, RadioOddity GA-5WB, Vero VR-N76 / VR-N7500, and
friends). This post documents the framing, the command set, the status/response
model, the bit-level layout of every important payload, and the two sub-protocols
that ride on top: TNC data (AX.25 packet) and the VM firmware-update channel.*

*The canonical implementation lives in
[src/lib/radio/gaia_protocol.dart](../../src/lib/radio/gaia_protocol.dart),
[src/lib/radio/radio_models.dart](../../src/lib/radio/radio_models.dart),
[src/lib/radio/tnc_data_fragment.dart](../../src/lib/radio/tnc_data_fragment.dart),
and [src/lib/radio/radio.dart](../../src/lib/radio/radio.dart). This document
describes exactly what that code does.*

---

## The big picture

Everything the app and the radio say to each other is a **command** — a small
binary message with a group, a command id, and an optional payload. The same
message shape is used for requests, replies, and unsolicited notifications. On
top of that single mechanism the radio layers three conceptually different kinds
of traffic:

1. **Control** — read/write settings, channels, volume, GPS, FM radio, buttons,
   trusted devices, and so on. Request/reply.
2. **Notifications** — the radio pushes state changes (status, channel, position,
   incoming packet data) without being polled.
3. **Bulk sub-protocols** — TNC data fragments (carrying AX.25 packets) and the
   GAIA VM protocol (carrying firmware images). These reuse the command envelope
   but define their own internal formats.

```mermaid
flowchart TD
    A["App"] -- "command (request)" --> R["Radio"]
    R -- "command (reply, response bit set)" --> A
    R -- "EVENT_NOTIFICATION (unsolicited)" --> A
    A -- "HT_SEND_DATA (TNC fragments)" --> R
    R -- "RX_DATA / dataRxd (TNC fragments)" --> A
    A -- "VM_CONNECT/CONTROL (group 10)" --> R
    R -- "BT_EVENT_NOTIFICATION (VMU)" --> A
```

---

## Layer 1: framing

Before a command reaches the radio it must be *framed* for the transport. There
are two framings, chosen automatically by transport type.

### GAIA serial framing (Bluetooth Classic / RFCOMM)

Used on **macOS, Windows, and Android**, where the radio is reached over an
RFCOMM serial link. Each command is wrapped in a GAIA-style header:

```
FF 01 CS LEN  <command bytes...>
```

| Byte | Name | Value |
| --- | --- | --- |
| 0 | Start of frame | `0xFF` |
| 1 | Version | `0x01` |
| 2 | Checksum flag | `0x00` (HTCommander never uses a checksum) |
| 3 | Payload length | number of *data* bytes after the 4-byte command header |
| 4.. | Command | `[group_hi, group_lo, cmd_hi, cmd_lo, data...]` |

The encoder is deliberately minimal — see `GaiaProtocol.encode()`:

```dart
bytes[0] = 0xFF;
bytes[1] = 0x01;
bytes[2] = 0x00;          // no checksum
bytes[3] = cmd.length - 4; // payload length (data only)
bytes.setRange(4, 4 + cmd.length, cmd);
```

On receive, `GaiaProtocol.decode()` walks the RX buffer looking for `FF 01`. It
needs at least 8 bytes to decide anything (`4` header + `4` command header),
reads the payload length from byte 3, reads the checksum flag (bit 0 of byte 2),
and computes the total frame length as `payloadLen + 8 + hasChecksum`. If the
whole frame is present it returns the **un-framed** command
(`[group_hi, group_lo, cmd_hi, cmd_lo, data...]`) and how many bytes it consumed;
if the leading bytes are not `FF 01` it returns `-1` so the caller can skip one
byte and resynchronise.

### Raw GATT framing (Bluetooth LE)

Used on **web, iOS, and Linux**, where the radio is a BLE GATT peripheral. Here
there is *no* `FF 01` wrapper at all — the command bytes are written directly to
the characteristic and arrive directly in notifications:

```
<group_hi> <group_lo> <cmd_hi> <cmd_lo> <data...>
```

The selector is a single getter in [radio.dart](../../src/lib/radio/radio.dart):

```dart
bool get _useGattFraming =>
    kIsWeb || _transport?.connectedDevice?.type == BluetoothType.ble;
```

> **Compact BLE variants.** Some UV-PRO web-BLE firmware speaks a *compact*
> dialect where the 16-bit group is collapsed to a single byte and/or the
> command is little-endian. HTCommander auto-detects this (a tell-tale
> `FF 01 80 02 01` error reply) and rotates through six framings
> (`cmd16-be`, `group+cmd8`, `cmd8`, `cmd16-le`, `group+cmd16-be`,
> `group+cmd16-le`) until one answers. This is a compatibility shim; the logical
> command set below is identical.

---

## Layer 2: the command envelope

Once un-framed, every message has the same 4-byte header followed by an optional
payload. All multi-byte integers in the header are **big-endian**.

```
+--------+--------+--------+--------+-----------------+
| group_hi group_lo | cmd_hi  cmd_lo | payload ...    |
+--------+--------+--------+--------+-----------------+
     16-bit group       16-bit command
```

### Groups

| Group | Value | Purpose |
| --- | --- | --- |
| `basic` | `2` | Everything except firmware update |
| `extended` | `10` | GAIA VM firmware-update protocol |

### The response bit

Replies from the radio set **bit 15 (`0x8000`)** in the command field. That is
the *only* structural difference between a request and its reply. The parser
strips it back off:

```dart
final isResponse = (cmdValue & 0x8000) != 0;
final actualCmd  =  cmdValue & 0x7FFF;
```

So a `GET_HT_STATUS` request carries command `0x0014`, and its reply carries
`0x8014`.

### Building a command

`GaiaProtocol.buildRawCommand(group, cmd, data)` lays the header down
big-endian and appends the payload:

```dart
cmdData[0] = (group >> 8) & 0xFF;
cmdData[1] =  group       & 0xFF;
cmdData[2] = (cmd   >> 8) & 0xFF;
cmdData[3] =  cmd         & 0xFF;
// data...
```

Convenience helpers exist for the common payload shapes: `buildCommandByte`
(single byte) and `buildCommandInt` (a big-endian 32-bit int, via
`RadioUtils.setInt`).

### Endianness helpers

Almost every field in this protocol is big-endian, and the codec funnels through
four helpers in [utils.dart](../../src/lib/radio/utils.dart):

| Helper | Reads/writes |
| --- | --- |
| `getByte(d, p)` | one byte, bounds-checked (returns 0 past end) |
| `getShort(d, p)` | big-endian `uint16` = `d[p]<<8 \| d[p+1]` |
| `getInt(d, p)` | big-endian `uint32` |
| `setShort` / `setInt` | big-endian writes |

The notable exception is the **BSS user id**, which is little-endian — a wrinkle
called out explicitly in the code.

### Reply layout and status byte

For basic-group replies, the first payload byte (offset 4 of the whole frame) is
a **status byte**:

| Value | Meaning |
| --- | --- |
| `0` | success |
| `1` | notSupported |
| `2` | notAuthenticated |
| `3` | insufficientResources |
| `4` | authenticating |
| `5` | invalidParameter |
| `6` | incorrectState |
| `7` | inProgress |

Because the header is 4 bytes and the status byte is at offset 4, the model
parsers consistently read their **real payload starting at offset 5** — you will
see `RadioUtils.getByte(msg, 5)` at the top of almost every `fromBytes`.

---

## The complete basic command set (group 2)

These are the `RadioBasicCommand` opcodes. Opcode is the 16-bit command id
(shown in decimal / hex). "R" = HTCommander sends it as a request; "N" = the
radio sends it unsolicited; a reply always mirrors the request opcode with
`0x8000` set.

| Opcode | Name | Dir | Notes |
| ---: | --- | :---: | --- |
| 0 | `UNKNOWN` | — | Sentinel for unrecognised opcodes |
| 1 | `GET_DEV_ID` | R | Device id |
| 2 | `SET_REG_TIMES` | R | |
| 3 | `GET_REG_TIMES` | R | |
| 4 | `GET_DEV_INFO` | R | Capabilities; payload `[3]`. **Parsed** → `RadioDevInfo` |
| 5 | `READ_STATUS` | R | Battery / power status; request `[0, type16]` |
| 6 | `REGISTER_NOTIFICATION` | R | No reply. Payload = list of notification bytes |
| 7 | `CANCEL_NOTIFICATION` | R | |
| 8 | `GET_NOTIFICATION` | R | |
| 9 | `EVENT_NOTIFICATION` | N | Unsolicited; byte 4 = notification type |
| 10 | `READ_SETTINGS` | R | **Parsed** → `RadioSettings` |
| 11 | `WRITE_SETTINGS` | R | No reply on some firmware; app re-reads |
| 12 | `STORE_SETTINGS` | R | |
| 13 | `READ_RF_CH` | R | Channel; request `[channelId]`. **Parsed** → `RadioChannelInfo` |
| 14 | `WRITE_RF_CH` | R | Payload = 25-byte channel struct |
| 15 | `GET_IN_SCAN` | R | |
| 16 | `SET_IN_SCAN` | R | |
| 17 | `SET_REMOTE_DEVICE_ADDR` | R | |
| 18 | `GET_TRUSTED_DEVICE` | R | Read one entry by index; walks list |
| 19 | `DEL_TRUSTED_DEVICE` | R | |
| 20 | `GET_HT_STATUS` | R | **Parsed** → `RadioHtStatus` |
| 21 | `SET_HT_ON_OFF` | R | |
| 22 | `GET_VOLUME` | R | Reply: `[status, level]` |
| 23 | `SET_VOLUME` | R | Payload `[level]` (0–15) |
| 24 | `RADIO_GET_STATUS` | R | FM broadcast receiver → `RadioFmRadioStatus` |
| 25 | `RADIO_SET_MODE` | R | Payload `[2]` on / `[0]` off |
| 26 | `RADIO_SEEK_UP` | R | FM seek |
| 27 | `RADIO_SEEK_DOWN` | R | FM seek |
| 28 | `RADIO_SET_FREQ` | R | Payload = big-endian `uint16`, units of 10 kHz |
| 29 | `READ_ADVANCED_SETTINGS` | R | |
| 30 | `WRITE_ADVANCED_SETTINGS` | R | |
| 31 | `HT_SEND_DATA` | R | **TNC fragment out** (see TNC section) |
| 32 | `SET_POSITION` | R | Payload = 18-byte position |
| 33 | `READ_BSS_SETTINGS` | R | **Parsed** → `RadioBssSettings` |
| 34 | `WRITE_BSS_SETTINGS` | R | Payload = 46-byte BSS struct |
| 35 | `FREQ_MODE_SET_PAR` | R | Tune the VFO to explicit RX/TX freqs + sub-audio; the workhorse of satellite Doppler tracking. **Decoded** below |
| 36 | `FREQ_MODE_GET_STATUS` | R | VFO tuned frequency |
| 37 | `READ_RDA1846S_AGC` | R | RF chip register |
| 38 | `WRITE_RDA1846S_AGC` | R | |
| 39 | `READ_FREQ_RANGE` | R | **Decoded** below → the radio's tunable bands |
| 40 | `WRITE_DE_EMPH_COEFFS` | R | |
| 41 | `STOP_RINGING` | R | |
| 42 | `SET_TX_TIME_LIMIT` | R | |
| 43 | `SET_IS_DIGITAL_SIGNAL` | R | |
| 44 | `SET_HL` | R | |
| 45 | `SET_DID` | R | |
| 46 | `SET_IBA` | R | |
| 47 | `GET_IBA` | R | |
| 48 | `SET_TRUSTED_DEVICE_NAME` | R | |
| 49 | `SET_VOC` | R | |
| 50 | `GET_VOC` | R | |
| 51 | `SET_PHONE_STATUS` | R | |
| 52 | `READ_RF_STATUS` | R | |
| 53 | `PLAY_TONE` | R | |
| 54 | `GET_DID` | R | |
| 55 | `GET_PF` | R | Programmable-function button table |
| 56 | `SET_PF` | R | One effect byte per slot |
| 57 | `RX_DATA` | N | **TNC fragment in** (BLE data path) |
| 58 | `WRITE_REGION_CH` | R | |
| 59 | `WRITE_REGION_NAME` | R | Payload `[index] + UTF-8 name` |
| 60 | `SET_REGION` | R | Payload `[region]` (no reply) |
| 61 | `SET_PP_ID` | R | |
| 62 | `GET_PP_ID` | R | |
| 63 | `READ_ADVANCED_SETTINGS2` | R | |
| 64 | `WRITE_ADVANCED_SETTINGS2` | R | |
| 65 | `UNLOCK` | R | |
| 66 | `DO_PROG_FUNC` | R | Trigger a PF effect remotely. Payload = one effect byte (a `PFEffectType`); e.g. `TOGGLE_AB_CH` (18) switches the selected VFO |
| 67 | `SET_MSG` | R | |
| 68 | `GET_MSG` | R | |
| 69 | `BLE_CONN_PARAM` | R | |
| 70 | `SET_TIME` | R | |
| 71 | `SET_APRS_PATH` | R | Payload = UTF-8 digipeater path |
| 72 | `GET_APRS_PATH` | R | Reply: `[status] + UTF-8 path` |
| 73 | `READ_REGION_NAME` | R | Reply: `[status, index] + UTF-8 name` |
| 74 | `SET_DEV_ID` | R | |
| 75 | `GET_PF_ACTIONS` | R | |
| 76 | `GET_POSITION` | R | **Parsed** → `RadioPosition` |
| 77 | `SET_SATELLITE_INFO` | R | Native satellite mode: bird name + live look-angle metadata for the radio's on-screen tracker. **Decoded** below |

Only a subset of these are actively used by HTCommander today; the rest are
defined for recognition (so an unexpected reply is named rather than shown as raw
hex). The next sections give the bit-level layout for the payloads the app
actually encodes and decodes.

---

## Payload deep-dives

### GET_DEV_INFO (4) → `RadioDevInfo`

The request payload is a single byte `[3]`. The reply is a fixed capability
block; fields are bit-packed starting at offset 5:

| Offset | Bits | Field |
| --- | --- | --- |
| 5 | 8 | `vendorId` |
| 6–7 | 16 (BE) | `productId` |
| 8 | 8 | `hwVer` |
| 9–10 | 16 (BE) | `softVer` |
| 11 | `0x80` | `supportRadio` (has FM broadcast receiver) |
| 11 | `0x40` | `supportMediumPower` |
| 11 | `0x20` | `fixedLocSpeakerVol` |
| 11 | `0x10` | `notSupportSoftPowerCtrl` |
| 11 | `0x08` | `haveNoSpeaker` |
| 11 | `0x04` | `haveHmSpeaker` |
| 11–12 | `0x03` + `0xF0` | `regionCount` (spans two bytes) |
| 12 | `0x08` | `supportNoaa` |
| 12 | `0x04` | `gmrs` |
| 12 | `0x02` | `supportVfo` |
| 12 | `0x01` | `supportDmr` |
| 13 | 8 | `channelCount` |
| 14 | `0xF0` | `freqRangeCount` |

`productId` also drives the friendly name (`0x0001` → VR-N7500, `0x0002` →
VR-N76, `0x0003` → SA-888S, `0x0004` → HG-UV98, `0x0005` → HAM-AIO,
`0x0302` → Zastone D9000-APP, `0x1002` → Benshi AP-2). This reply
is what tells the app how many channels and regions to enumerate.

AP-2 and D9000-APP Bluetooth Classic captures use the same GAIA framing and
vendor service UUID as the existing radios. Both report 16 channels. Their
successful `READ_SETTINGS` replies contain respectively 22 and 12 settings
bytes after the status byte; settings writes preserve that length and all
unmodified bytes rather than expanding older replies to a newer layout.

### READ_FREQ_RANGE (39) → tunable bands

`freqRangeCount` from `GET_DEV_INFO` only says *how many* bands the radio has;
`READ_FREQ_RANGE` returns the bands themselves. The reply payload is undocumented
elsewhere — benlink defines the opcode but never decodes it, and neither did the
original C# app — so the layout below was reverse-engineered from a live capture.

Every `READ_FREQ_RANGE` reply is logged in the Debug tab as
`[Radio <id>] READ_FREQ_RANGE (39) reply: <hex>`, even with **Show Bluetooth
Frames** disabled. The hex includes the command header and reply status, without
the outer GAIA serial framing, and is logged before parsing so failed or short
replies are visible too.

The request is sent with no payload (a single trailing `0x00`). The reply body
starts at offset 5 and is a flat list of big-endian `uint16` **band edges** in
`(low, high)` pairs. In each 16-bit value the low 14 bits are the edge frequency
in **whole MHz** and the low edge's top 2 bits carry a band capability flag
(`FM RX=0`, `AM RX=1`, `FM TX/RX=2`). These are not channel modulation codes:
value 2 indicates FM transmit/receive capability, not DMR. A zero edge terminates the
list; any remaining bytes are padding. Nonzero equal-edge entries (such as
200–200 MHz) are skipped without discarding subsequent bands.

| Offset | Bits | Field |
| --- | --- | --- |
| 4 | 8 | reply status (0 = success) |
| 5 + 4·n | `0xC000` | band *n* capability (FM RX=0, AM RX=1, FM TX/RX=2) |
| 5 + 4·n | `0x3FFF` | band *n* low edge, MHz |
| 7 + 4·n | `0xC000` | (high-edge flag, unused) |
| 7 + 4·n | `0x3FFF` | band *n* high edge, MHz |

Worked example — a real reply body from a dual-band HT:

```
40 6C  40 88  80 88  00 AE  01 2C  02 26  81 90  02 08  40 00  00 00
└─P1──┘└─P1──┘└─P2──┘└─P2──┘└─P3──┘└─P3──┘└─P4──┘└─P4──┘└─term┘
```

| Pair | low (raw → MHz, capability) | high (raw → MHz) | Band |
| --- | --- | --- | --- |
| P1 | `0x406C` → 108, AM RX | `0x4088` → 136 | 108–136 MHz (AM RX, airband) |
| P2 | `0x8088` → 136, FM TX/RX | `0x00AE` → 174 | 136–174 MHz (FM TX/RX, 2 m) |
| P3 | `0x012C` → 300, FM RX | `0x0226` → 550 | 300–550 MHz (FM RX, UHF wide) |
| P4 | `0x8190` → 400, FM TX/RX | `0x0208` → 520 | 400–520 MHz (FM TX/RX, 70 cm) |
| term | `0x4000` → 0 | `0x0000` → 0 | end of list |

HTCommander probes this on every connection, regardless of `freqRangeCount`, and uses
the bands to validate channel-edit frequencies and to grey out RepeaterBook and
Winlink stations the radio cannot tune.
The captured D9000-APP (vendor `4`, product `0x0302`) reports
`freqRangeCount == 0` despite supporting this command; the same discovery
behavior applies to all models without vendor-specific exceptions. Unsupported
or short replies are logged and leave the current bands unchanged, without
blocking initialization. Both supplied AP-2 and D9000-APP captures return
136–174 MHz and 400–480 MHz FM TX/RX bands, with an intervening 200–200 MHz
entry that is skipped.
The Radio Information dialog's **Copy All** includes the reported frequency
ranges and their capability labels, matching the displayed section.

### GET_HT_STATUS (20) → `RadioHtStatus`

A compact live-status block. Note how several fields straddle byte boundaries —
a recurring theme in this protocol.

| Offset | Bits | Field |
| --- | --- | --- |
| 5 | `0x80` | `isPowerOn` |
| 5 | `0x40` | `isInTx` |
| 5 | `0x20` | `isSq` (squelch open) |
| 5 | `0x10` | `isInRx` |
| 5 | `0x0C` | `doubleChannel` (0=off,1=A,2=B,3=C) |
| 5 | `0x02` | `isScan` |
| 5 | `0x01` | `isRadio` (FM broadcast active) |
| 6 | `>>4` | `currChIdLower` (low 4 bits of channel id) |
| 6 | `0x08` | `isGpsLocked` |
| 6 | `0x04` | `isHfpConnected` |
| 6 | `0x02` | `isAocConnected` |
| 7 | `>>4` | `rssi` |
| 7–8 | `0x0F`<<2 + `>>6` | `currRegion` |
| 8 | `0x3C`>>2 | `currChannelIdUpper` (high bits of channel id) |

`currChId` is reassembled as `(upper << 4) | lower`. This status arrives both as
a direct `GET_HT_STATUS` reply and inline inside the `htStatusChanged`
notification.

`doubleChannel` is more than an on/off flag: it reports the **currently selected
VFO** in dual-channel mode — `0` = off (single channel), `1` = VFO A, `2` =
VFO B, `3` = VFO C. It updates live as the radio switches VFOs (a `Toggle A/B`
button press, or the remote `DO_PROG_FUNC`/`TOGGLE_AB_CH` below), so it is the
reliable source for "which VFO is the operator on right now?". `currChId` is a
different thing — the channel id the radio is *receiving* on this instant.

During dual-watch reception, the Radio tab and compact status bar temporarily
move the yellow highlight and red marker to the VFO whose configured channel
matches `currChId`, while `isInRx` and `isSq` are both set. For example,
`01 B4 FB 80 00` reports VFO A selected, squelch open, reception on channel 15,
and RSSI 8; if channel 15 is assigned to VFO B, B is highlighted. The idle frame
`01 84 FB 00 00` restores the highlight to A even though `currChId` is still 15.
Channel taps continue to target the selected VFO, not this temporary receive
highlight. Unknown receiving channels and equal A/B assignments keep the
selected-VFO highlight in dual watch. In scan mode, the Radio tab keeps VFO A
yellow with the red triangle unless there is audible reception on a named scan
channel other than VFO A's channel. Then the yellow highlight and red triangle
move to VFO B until reception ends.

### READ_RF_CH (13) / WRITE_RF_CH (14) → `RadioChannelInfo`

A channel is a 25-byte record (offset 5 onward in a reply; offset 0 onward in a
`WRITE_RF_CH` payload). The frequency fields cleverly pack the **modulation** in
the top 2 bits of a 32-bit big-endian frequency, so the frequency mask is
`& 0x3FFFFFFF`:

| Offset (reply) | Field |
| --- | --- |
| 5 | `channelId` |
| 6 | `txMod` = byte `>> 6`; `txFreq` = `getInt(6) & 0x3FFFFFFF` (Hz) |
| 10 | `rxMod` = byte `>> 6`; `rxFreq` = `getInt(10) & 0x3FFFFFFF` (Hz) |
| 14–15 | `txSubAudio` (BE `uint16`) |
| 16–17 | `rxSubAudio` (BE `uint16`) |
| 18 `0x80..0x01` | `scan`, `txAtMaxPower`, `talkAround`, `bandwidth`(wide=0x10), `preDeEmphBypass`, `sign`, `txAtMedPower`, `txDisable` |
| 19 `0x80..0x10` | `fixedFreq`, `fixedBandwidth`, `fixedTxPower`, `mute` |
| 20–29 | `name` (10 bytes, UTF-8, null-trimmed) |

Writing rebuilds the record from the fields — see `RadioChannelInfo.toByteArray()`
— re-inserting the modulation bits into the high 2 bits of each frequency word
(`r[1] = (r[1] & 0x3F) | ((txMod << 6))`).

### READ_SETTINGS (10) / WRITE_SETTINGS (11) → `RadioSettings`

The densest structure in the protocol: ~40 fields packed into ~20 bytes, many
split across byte boundaries. A few representative examples (see
[radio_models.dart](../../src/lib/radio/radio_models.dart) for the full list):

| Field | Source bits |
| --- | --- |
| `channelA` | `(byte5 & 0xF0)>>4` + `(byte14 & 0xF0)` |
| `channelB` | `(byte5 & 0x0F)` + `((byte14 & 0x0F)<<4)` |
| `scan` | `byte6 & 0x80` |
| `doubleChannel` | `(byte6 & 0x30)>>4` (selected VFO: `0`=off, `1`=A, `2`=B, `3`=C) |
| `squelchLevel` | `byte6 & 0x0F` |
| `autoRelayEn` | `byte7 & 0x40` (manufacturer app's **Audio Relay**) |
| `micGain` | `(byte7 & 0x0E)>>1` |
| `txTimeLimit` | `byte8 & 0x1F` |
| `autoShareLocCh` | `(byte10 & 0x1F)` \| `((byte16 & 0x07)<<5)` |
| `wxMode` | `byte15 >> 6` (NOAA weather-alert mode: `0`=off, `1`=monitor, `2`=alert) |
| `vfo1ModFreqX` | `getInt(17)` (BE `uint32`) |
| `vfo2ModFreqX` | `getInt(21)` (BE `uint32`) |

Because so many fields share bytes, HTCommander never builds a settings block
from scratch. Instead `toByteArray()` **copies the last-read raw block** (minus
the 4-byte header + status byte) and overwrites only the bytes it needs to change
(channel A/B, dual-channel mode, scan, squelch). `toByteArrayWith(...)` is the
copy-on-write wrapper the app calls. This preserves every field the app does not
model. After a write, the radio may or may not push a `htSettingsChanged`
notification, so the app re-reads settings to be safe.

#### Audio Relay (`autoRelayEn`)

A UV-Pro manufacturer-app Bluetooth capture showed five on/off pairs at
09:14:19–09:14:47 on November 6, 2026. Each toggle sent basic group `0x0002`,
`WRITE_SETTINGS` command `0x000B`, with the same 22-byte settings block except
for bit `0x40` in **zero-based write-payload index 2** (byte 7 in a decoded read
reply or settings notification):

```text
On:  5D 43 E7 47 1A 1E 1C 80 A1 01 0C 20 00 00 00 78 00 00 00 00 00 00
Off: 5D 43 A7 47 1A 1E 1C 80 A1 01 0C 20 00 00 00 78 00 00 00 00 00 00
```

The corresponding Classic GAIA prefix is `FF 01 00 16 00 02 00 0B`; BLE uses
`00 02 00 0B` followed by the settings payload, without the GAIA prefix.
Every toggle in those five pairs received a successful `WRITE_SETTINGS` reply
and a `htSettingsChanged` notification confirming the changed bit.

Do **not** replay this example block on another radio: copy its current settings,
then set or clear only this bit. Use `Radio.setAudioRelay(bool)` or dispatch the
per-device `SetAudioRelay` broker event with a boolean. Both use
`toByteArrayWith(autoRelayEn: ...)`, respect the radio lock, and require loaded
settings. The existing `Settings.autoRelayEn` value reflects radio-confirmed
state, not an optimistic local toggle. This changes the radio setting only; it
does not establish an application audio connection.

#### Weather mode (`wxMode`) — a *preference*, not a live state

`wxMode` occupies the top 2 bits of raw byte 15 and selects the radio's NOAA
weather-alert behaviour. It is **mutually exclusive** — only one mode can be on:

| `wxMode` | byte 15 example | Meaning |
| --- | --- | --- |
| `0` | `0x0C` | Off |
| `1` | `0x4C` | Monitor |
| `2` | `0x8C` | Alert |

The critical subtlety: `wxMode` is a **persisted preference**, *not* an
indication that the radio is currently tuned to a weather channel. A radio can
sit on a normal channel with Alert/Monitor enabled, keeping `wxMode` non-zero
indefinitely. Deciding "am I displaying weather right now?" from `wxMode` is
therefore a bug — the VFO display would show a bogus tuned frequency and hide
VFO B. The reliable *live* indicator is the HT status current channel id
(`currChId >= 254`, the NOAA sub-band), or the `freqModeStatusChanged`
notification.

To change the mode, `toByteArrayWith(wxMode: …)` overlays the top 2 bits of the
copied byte 15 (write-buffer index 10), preserving `noaaCh` and VFO1 TX power in
the lower bits. The `htSettingsChanged` notification re-parses cleanly because
its notification-type byte (`0x06`) lands at the same frame offset as a read
reply's status byte, so the settings payload (byte 5 onward) stays aligned.

#### Dual channel (`doubleChannel`) — encodes the *selected VFO*, not on/off

Like the HT status field of the same name, the settings `doubleChannel`
(`(byte6 & 0x30)>>4`) is **not** a plain on/off boolean. It carries the selected
VFO:

| `doubleChannel` | byte 6 example | Meaning |
| --- | --- | --- |
| `0` | `0x04` | Off (single channel) |
| `1` | `0x54` | Dual channel, VFO A selected |
| `2` | `0x64` | Dual channel, VFO B selected |
| `3` | — | Dual channel, VFO C selected |

The critical subtlety: treating `doubleChannel == 1` as "dual channel is on" is a
bug. The moment the operator selects VFO B the field becomes `2`, so an `== 1`
test wrongly reports single-channel and the UI hides VFO B. Test **`!= 0`**
instead. Confirmed from live captures: switching A→B flipped settings byte 6
`0x54`→`0x64` and the HT status flags byte `0x84`→`0x88` in lock-step.

Dual watch takes precedence over scanning. While `doubleChannel` is nonzero,
HTCommander ignores scan flags reported by the radio and clears the scan bit
when writing dual-watch settings.

Because the field is writable, this doubles as a **"select VFO"** control:
writing settings with `doubleChannel` set to `1` (or `2`) selects VFO A (or B)
directly — a deterministic alternative to the `TOGGLE_AB_CH` toggle. HTCommander
uses exactly this for tapping a VFO in the radio panel: `selectVfo(vfoIndex)`
calls `toByteArrayWith(doubleChannel: vfoIndex)`, so the requested VFO is always
the one that ends up selected regardless of the current state. The
`TOGGLE_AB_CH` programmable-function effect (via `DO_PROG_FUNC`, see below)
remains available as a blind A↔B flip.

### GET_POSITION (76) / SET_POSITION (32) → `RadioPosition`

An 18-byte position payload (offset 5 onward in a reply). Latitude and longitude
are **24-bit signed** values in an unusual unit:

```
degrees = raw / 60.0 / 500.0        (i.e. raw = degrees × 60 × 500)
```

The 24-bit two's-complement sign is handled explicitly (subtract `0x01000000`
when bit 23 is set) because Dart ints are 64-bit and naive sign-extension would
produce a huge positive number.

| Offset | Field |
| --- | --- |
| 5–7 | latitude (24-bit signed) |
| 8–10 | longitude (24-bit signed) |
| 11–12 | altitude (BE `uint16`, metres) |
| 13–14 | speed (BE `uint16`) |
| 15–16 | heading (BE `uint16`, degrees) |
| 17–20 | Unix time (BE `uint32`, seconds) |
| 21–22 | accuracy (BE `uint16`) |

`toByteArray()` emits exactly these 18 bytes for `SET_POSITION`. The radio only
transmits APRS position beacons while a `positionChange` notification is
registered — which is why the app (re)registers it on every connect whenever GPS
sharing is on.

### READ_BSS_SETTINGS (33) / WRITE_BSS_SETTINGS (34) → `RadioBssSettings`

Beacon / location-sharing configuration, 46 bytes. The one little-endian field in
the whole protocol lives here (`bssUserIdLower`, a LE `int32` at offset 9):

| Offset | Field |
| --- | --- |
| 5 | `maxFwdTimes` (`>>4`), `timeToLive` (`&0x0F`) |
| 6 | flags: `pttReleaseSendLocation`(0x80), `…SendIdInfo`(0x40), `…SendBssUserId`(0x20), `shouldShareLocation`(0x10), `sendPwrVoltage`(0x08), `packetFormat`(0x04), `allowPositionCheck`(0x02) |
| 7 | `aprsSsid` (`>>4`) |
| 8 | `locationShareInterval` = byte × 10 (seconds) |
| 9–12 | `bssUserIdLower` (**LE** `int32`) |
| 13–24 | `pttReleaseIdInfo` (12 bytes UTF-8) |
| 25–42 | `beaconMessage` (18 bytes UTF-8) |
| 43–44 | `aprsSymbol` (2 bytes UTF-8) |
| 45–50 | `aprsCallsign` (6 bytes UTF-8) |

(`toByteArray()` produces a 46-byte payload — offsets above are shown relative to
the received frame, which is 5 bytes higher because of the header + status byte.)

### FM broadcast: RADIO_* (24–28) → `RadioFmRadioStatus`

The built-in FM broadcast receiver has its own little command family:

- `RADIO_SET_MODE` (25): payload `[2]` = on, `[0]` = off.
- `RADIO_SET_FREQ` (28): big-endian `uint16` in units of 10 kHz, so 91.5 MHz →
  `9150` → `0x23BE`.
- `RADIO_SEEK_UP` / `RADIO_SEEK_DOWN` (26/27): no payload; progress arrives via
  notifications.
- `RADIO_GET_STATUS` (24) reply / `radioStatusChanged` notification share a
  layout at offset 5: `[flags, 0x00, freqHi, freqLo]` where `flags & 0x80` = FM
  on, `flags & 0x10` = seeking, and the frequency is a BE `uint16` in 10 kHz
  units (so `0x290E` = 10510 → 105.10 MHz).

### READ_STATUS (5): battery and power

The request is `[0, type]` where `type` is a `RadioPowerStatus`
(`batteryLevel`=1, `batteryVoltage`=2, `rcBatteryLevel`=3,
`batteryLevelAsPercentage`=4). The reply payload (relative to the status byte)
is `[status, type_hi, type_lo, value...]`; voltage is a BE `uint16` in
hundredths of a volt (`getShort/100.0`), everything else is a single byte.

### Programmable functions: GET_PF (55) / SET_PF (56)

The button table maps physical buttons to effects. The `GET_PF` reply is a
status byte followed by **two bytes per slot**:

```
byte0 = (buttonId << 4) | actionType
byte1 = effectType
```

`actionType` is a `PFActionType` (short/long/double/edge transitions/…) and
`effectType` is a `PFEffectType` (`mainPtt`, `toggleRadioTx`, `nextChannel`,
`sendLocation`, …). `SET_PF` sends one effect byte per slot in the same order.
Because the radio commits the write asynchronously, the app waits ~800 ms before
re-reading so the cached table reflects the settled state.

The same `PFEffectType` codes can be triggered *remotely* — as if the button had
been pressed — with `DO_PROG_FUNC` (66), whose payload is a single effect byte.
`switchVfo()` uses this to blind-toggle the selected VFO with `TOGGLE_AB_CH` (18).
For tapping a specific VFO, though, HTCommander prefers the deterministic path:
`selectVfo(vfoIndex)` writes the settings `doubleChannel` field to the target VFO
(see the dual-channel note above), so the requested VFO is always the one that
ends up selected — no dependence on the app's view of the current selection.

### Region names: READ_REGION_NAME (73) / WRITE_REGION_NAME (59) / SET_REGION (60)

- `READ_REGION_NAME` request `[index]`; reply `[status, index, UTF-8 name…]`.
- `WRITE_REGION_NAME` payload `[index] + UTF-8 name`.
- `SET_REGION` payload `[region]` — this one gets **no reply** (it is in the
  "expected response = none" list alongside `REGISTER_NOTIFICATION` and
  `WRITE_SETTINGS`).

### APRS path: GET_APRS_PATH (72) / SET_APRS_PATH (71)

A simple variable-length UTF-8 string, e.g. `"WIDE1-1,WIDE2-1"`. The reply is
`[status] + UTF-8 path`. The app updates its cache optimistically on write and
re-reads to confirm.

### Satellite tracking: SET_SATELLITE_INFO (77) + FREQ_MODE_SET_PAR (35)

These two commands are how the manufacturer app works an amateur satellite —
telling the radio which bird it is looking at and continuously steering the VFO
to follow the Doppler shift. They were reverse-engineered from a capture of the
original app tracking the **International Space Station** through its FM
cross-band voice repeater (uplink **145.990 MHz** with a **67.0 Hz** CTCSS tone,
downlink **437.800 MHz**). The two commands are always sent **as a pair**, once
per update (roughly once a second), and each gets a one-byte `[0x00]` success
reply.

HTCommander uses a **Satellite** usage lock to put the radio into tracking mode.
The satellite handler computes fresh display metadata and desired frequencies
every second, but the radio layer now limits `FREQ_MODE_SET_PAR` updates to
reduce receive interruptions (see the mitigation below and
`RadioFreqModePar` / `RadioSatelliteInfo` in
[radio_models.dart](../../src/lib/radio/radio_models.dart) and
`Radio._onSatelliteTrackUpdate` in [radio.dart](../../src/lib/radio/radio.dart)).

Both commands are always enabled. The temporary **Debug** tab disable toggles
used for reception diagnostics have been removed, and their previously saved
values are ignored. Frequency updates still respect the Doppler retune
threshold and optional receive-audio hold.

#### Confirmed reception interruption (2026-11-02)

Manual testing with the independent Debug toggles isolated the command that
breaks received Bluetooth audio:

- **`SET_SATELLITE_INFO` (77) is safe in the tested setup:** its periodic
  satellite-display updates do not cause the audio breaks.
- **`FREQ_MODE_SET_PAR` (35) causes the audio breaks.** Sending it every second
  for Doppler correction interrupts an otherwise continuous reception, producing
  many roughly one-second recordings instead of one long clip.

This affects continuous reception such as SSTV as well as voice recording.
HTCommander's receive pipeline treats an audio-end event as the end of a
recording and also finalizes active SSTV decoding. The test identifies the
triggering command, but does not establish whether the radio loses audio samples,
merely splits the stream, or which payload field or firmware operation causes
the interruption. It also does not establish whether an unchanged-frequency
payload behaves differently.

For comparison testing, tune first, then disable `FREQ_MODE_SET_PAR` while
leaving `SET_SATELLITE_INFO` enabled. This holds the last tuned frequencies:
**Doppler correction stops**, so this is a diagnostic workaround, not a fix.
Re-enable the command before leaving satellite mode, as noted above.

#### Mitigation: threshold retuning and an optional RX hold

The **Satellite** tab menu now offers **Doppler settings...**:

- **Retune threshold:** defaults to **1000 Hz**. After the three mode-entry/
  settling frames (`0x0A03`, `0x0A03`, `0x0A00`), a tuning command is sent only
  when the desired RX or TX frequency differs from the last sent frequency by
  at least the threshold. Drift accumulates against the last sent values, not
  the preceding one-second calculation. The choices are any frequency change,
  500 Hz, 1000 Hz, and 2000 Hz; identical frequencies are skipped even with
  "Any frequency change". `SET_SATELLITE_INFO` still updates every second.
- **Hold Doppler updates while receiving:** optional and **off by default**.
  Uses Bluetooth RX audio-run start/end events, not RSSI or recording state.
  While reception is active, periodic tuning is deferred; only the latest
  desired correction is considered when reception ends, still subject to the
  threshold. Initial tuning and explicit target, tone, or RX/TX availability
  changes bypass the hold. Remaining entry/settling frames can wait for RX to
  end.

Both settings persist globally across launches and apply to all radios.
Changes take effect on the next tracking tick. Stopping tracking, disabling
satellite support, unlocking, or disconnecting discards deferred corrections;
switching satellites or usages starts fresh. Stop-tracking commands are not
subject to the mitigation (the separate Debug disable toggle still blocks them).

This reduces the number of disruptive commands; it does not make retuning
seamless. The threshold is an experimental FM compromise, not a verified
receiver tolerance. Holding throughout a long transmission can let Doppler drift
outside the receiver's useful bandwidth, especially on UHF. Actual hardware
reception with these mitigations still needs testing; no alternative
interruption-free tuning command has been established.

#### FREQ_MODE_SET_PAR (35) — the Doppler-steered VFO

This is the important one: it puts the radio into "frequency mode" (a free-tuned
VFO, not a stored channel) and sets the exact receive and transmit frequencies.
Its 16-byte payload uses the **same field layout** as the
[`freqModeStatusChanged` notification](#freqmodestatuschanged-14-layout) — RX
freq, TX freq, sub-audio, flags — which is what let us decode it. All multi-byte
fields are big-endian.

Example (first update of the ISS pass):

```
1a 18 42 d7  08 b3 a4 93  00 00  1a 2c  0a 03  61 a8
└── RX ────┘ └── TX ────┘ └rxSA┘ └txSA┘ └flags┘ └const┘
```

| Offset | Bytes | Field | Value in the example |
| --- | --- | --- | --- |
| 0–3 | `1a 18 42 d7` | **RX (downlink) frequency** — `uint32`; top 2 bits = modulation, low 30 bits (`& 0x3FFFFFFF`) = Hz | mod 0 (FM), 437 797 591 Hz ≈ **437.7976 MHz** |
| 4–7 | `08 b3 a4 93` | **TX (uplink) frequency** — same encoding | mod 0 (FM), 145 990 803 Hz ≈ **145.9908 MHz** |
| 8–9 | `00 00` | **RX sub-audio** — `uint16`, CTCSS in units of 0.01 Hz (`0` = none) | none (nothing to decode on the downlink) |
| 10–11 | `1a 2c` | **TX sub-audio** — same units | `0x1a2c` = 6700 = **67.00 Hz** CTCSS (the ISS repeater access tone) |
| 12–13 | `0a 03` | **status / mode flags** — the **high byte `0x0a` is the satellite-mode switch**: it is what makes the radio jump to its on-screen satellite tracker instead of an ordinary VFO. The low byte carries `0x03` on the first couple of updates then settles to `0x00` (same "is-in-VFO-mode" flag family as `freqModeStatusChanged`) | `0x0a03` → `0x0a00` |
| 14–15 | `61 a8` | **constant** — `0x61a8` (25000) is sent unchanged on every update | |

> **The `0x0a` flag is load-bearing.** This was confirmed against HTCommander's
> own implementation: sending the frame with the flags word left at `0x0000`
> (frequencies, sub-audio and the `0x61a8` constant all correct) *does* drop the
> radio into frequency (VFO) mode and it happily ACKs every update — but it
> **never switches to the satellite tracking screen**. Only once the high byte
> is `0x0a` does the radio show its satellite display. HTCommander therefore
> sends `0x0a03` on the first two updates of a session and `0x0a00` thereafter,
> mirroring the capture. See `Radio._onSatelliteTrackUpdate` in
> [radio.dart](../../src/lib/radio/radio.dart).

The RX and TX frequencies are what carry the Doppler correction. The app runs
the orbit propagator on the phone and, each second, recomputes:

- `RX = downlinkHz × (1 − rangeRate/c)`  (receiver Doppler)
- `TX = uplinkHz × (1 + rangeRate/c)`  (transmit pre-compensation)

with `rangeRate` in km/s (positive = receding) and `c = 299 792.458 km/s` — the
exact formulas already used by
[satellite_models.dart](../../src/lib/satellite/satellite_models.dart). Both
numbers agree: in the sample above the downlink is 2.4 kHz **low** and the uplink
0.8 kHz **high**, each corresponding to the same line-of-sight range-rate of
**+1.65 km/s** (the ISS receding). Over the captured segment the downlink drifts
up (437.797591 → 437.797662 MHz) while the uplink drifts down
(145.990803 → 145.990779 MHz) — the classic mirror-image signature of a single
range-rate shrinking as the pass progresses.

#### SET_SATELLITE_INFO (77) — the bird and its look-angle

Sent immediately before each `FREQ_MODE_SET_PAR`, this names the satellite and
carries the live look-angle the radio shows on its own screen. The 30-byte
payload is a 20-byte name field followed by a 10-byte tracking block (big-endian
fields):

```
49 53 53 20 28 5a 41 52 59 41 29 00 00 00 00 00 00 00 00 00  39 00  b4 00  31 fb  01 b0  0c 12
└──────────────  "ISS (ZARYA)" + NUL padding (20 bytes) ──────────────┘ └az──┘ └el──┘ └dist┘ └alt─┘ └next┘
```

The tracking block was originally guessed from a single capture. It has since
been **pinned down by driving a real radio and reading the values off its
on-screen satellite display** — the radio simply echoes the fields we send, so
comparing sent bytes to shown numbers gave the exact scales:

| Offset | Bytes | Field | Decode | Example |
| --- | --- | --- | --- | --- |
| 20–21 | `39 00` | **Azimuth** | `uint16` = degrees **× 128** | `0x3900`/128 = **114°** |
| 22–23 | `b4 00` | **Elevation** | **signed** `int16` = degrees **× 256** | `0xb400` = −19456 → −19456/256 = **−76°** |
| 24–25 | `31 fb` | **Distance** (slant range) | `uint16`, kilometres | `0x31fb` = **12795 km** |
| 26–27 | `01 b0` | **Altitude** | `uint16`, kilometres | `0x01b0` = **432 km** (ISS ✓) |
| 28–29 | `0c 12` | **Next pass** (seconds to AOS) | `uint16`, seconds → `hh:mm:ss` | `0x0c12` = 3090 s = **00:51:30** |

This capture was of the ISS while it was **below the horizon on the far side of
the Earth** — hence elevation −76°, and a "distance" of ~12795 km (about one
Earth diameter, the straight-line chord to the antipode). The values that were
once thought to be constants (`39 00`, `b4 00`, `01 b0`) were simply the
azimuth, elevation, and altitude holding nearly steady over the short capture.
The last field is the **"Next Pass" countdown** the radio shows: it decremented
by exactly one per second across the capture (3090 → 3089 → 3088 …), which is
what gives it away as a wall-clock seconds counter rather than a physical
quantity. HTCommander encodes exactly these five fields — azimuth, elevation,
distance, altitude, and seconds-to-next-AOS from the orbit propagator; see
`RadioSatelliteInfo.toByteArray()` in
[radio_models.dart](../../src/lib/radio/radio_models.dart).

All five fields are now confirmed against the radio's on-screen read-outs.

#### The tracking session, start to finish

The whole ISS session in the capture unfolds like this:

1. **Housekeeping / setup** — before tracking, the app does its normal connect
   chores: `GET_DEV_INFO`, reads every channel (`READ_RF_CH`), reads settings and
   BSS settings, `GET_APRS_PATH`, `SET_TIME` (a big-endian `uint32` Unix
   timestamp so the radio clock is current), `SET_PHONE_STATUS`, a `READ_STATUS`
   battery poll, and a `READ_REGION_NAME` sweep.
2. **Tracking loop** — once the bird is selected the app enters the steady state:
   every ~1 s it sends `SET_SATELLITE_INFO` (name + look-angle) immediately
   followed by `FREQ_MODE_SET_PAR` (Doppler-corrected RX/TX), and the radio
   ACKs each with `[0x00]`. This repeats for the whole pass — 25+ update pairs in
   the capture.
3. **Teardown** — to stop tracking, the app sends `FREQ_MODE_SET_PAR` with an
   **all-zero 16-byte payload twice**, about 180 ms apart. After the first one
   the radio still reports frequency mode active (`freqModeStatusChanged`
   flags low byte `0x40`); only the second drops it out of frequency (VFO)
   mode. The radio then responds with a burst of `htSettingsChanged`
   (`EVENT_NOTIFICATION` type 6) events and a final `freqModeStatusChanged`
   with flags low byte `0x00` as it restores its normal channel state. Sending
   only one stop leaves the radio stuck in VFO mode. No "stop"
   `SET_SATELLITE_INFO` is sent — clearing the VFO is what ends the session.
   While in satellite/VFO mode the HT status reports channel id **254**, and
   after teardown the radio does **not** push `htStatusChanged` (only
   `htSettingsChanged` as channels change) until it next receives a signal.
   HTCommander therefore substitutes settings channel A for that stale id
   until the radio reports a real channel.

```mermaid
sequenceDiagram
    participant A as App (phone)
    participant R as Radio
    Note over A,R: setup (dev info, channels, settings, SET_TIME, region names)
    loop every ~1 s for the whole pass
        A->>R: SET_SATELLITE_INFO (name + az/el)
        R-->>A: 0x00
        A->>R: FREQ_MODE_SET_PAR (Doppler RX/TX + 67.0 Hz tone)
        R-->>A: 0x00
    end
    A->>R: FREQ_MODE_SET_PAR (16 zero bytes)  %% stop tracking
    R-->>A: 0x00
    R-->>A: EVENT_NOTIFICATION freqModeStatusChanged (still 0x40)
    A->>R: FREQ_MODE_SET_PAR (16 zero bytes, ~180 ms later)
    R-->>A: 0x00
    R-->>A: EVENT_NOTIFICATION htSettingsChanged (×N)
    R-->>A: EVENT_NOTIFICATION freqModeStatusChanged (0x00, channel mode)
```

---

## Notifications (EVENT_NOTIFICATION, opcode 9)

The radio pushes state changes as `EVENT_NOTIFICATION` frames. Byte 4 (the first
payload byte) is the **notification type**; the rest of the frame is that
notification's inline payload.

| Type | Name | Payload / action |
| ---: | --- | --- |
| 1 | `htStatusChanged` | Inline `RadioHtStatus` (offset 5) |
| 2 | `dataRxd` | Inline TNC fragment (hardware AFSK path) |
| 3 | `newInquiryData` | |
| 4 | `restoreFactorySettings` | |
| 5 | `htChChanged` | Inline `RadioChannelInfo`; updates channel cache and re-reads settings |
| 6 | `htSettingsChanged` | Inline `RadioSettings` |
| 7 | `ringingStopped` | |
| 8 | `radioStatusChanged` | Inline `RadioFmRadioStatus` |
| 9 | `userAction` | |
| 10 | `systemEvent` | |
| 11 | `bssSettingsChanged` | App re-reads BSS settings |
| 12 | `dataTxd` | |
| 13 | `positionChange` | Inline `RadioPosition` |
| 14 | `freqModeStatusChanged` | Live VFO frequency while tuning/scanning |

To subscribe, the app sends `REGISTER_NOTIFICATION` (opcode 6) with a payload
that is simply a **list of notification-type bytes** — e.g. on connect it
registers `htStatusChanged` and `freqModeStatusChanged` in one call:

```dart
_sendCommand(RadioCommandGroup.basic, RadioBasicCommand.registerNotification,
  Uint8List.fromList([
    RadioNotification.htStatusChanged.value,      // 1
    RadioNotification.freqModeStatusChanged.value // 14
  ]));
```

`positionChange` is registered with a 4-byte form `[0, 0, 0, 13]`. A radio power
cycle clears all registrations, so the app re-applies them on every connection.

### htChChanged (5) layout

The payload after the notification byte is a complete 25-byte channel record,
with the same offsets as a `READ_RF_CH` reply: channel id at frame offset 5,
TX/RX frequencies at 6/10, sub-audio at 14/16, flags at 18/19, and a
10-byte GBK channel name at 20. Offsets refer to the command frame without
the outer GAIA serial header.

Physical-button transmit-power changes push this event even when the selected
channel id does not change. Bit `0x40` at offset 18 indicates High power,
bit `0x02` indicates Medium, and neither indicates Low. For example, flags
`0x1E`, `0x5C`, and `0x1C` report Medium, High, and Low respectively.
HTCommander updates both the individual channel and the full loaded channel
list immediately, so channel displays refresh without reconnecting. It also
retains the settings re-read, but does not treat the event as a response to an
outstanding channel-read request.

### Keypad "any frequency" (VFO) mode

Holding `*` on the radio enters a free-tune mode where a frequency, AM/FM and
wide/narrow are typed in directly. This is separate from the
`FREQ_MODE_SET_PAR` satellite/VFO mode (channel 254). On entry the radio only
pushes `htSettingsChanged`, with settings channel A set to a hidden slot past
the channel table (observed: **252**, e.g. settings byte `0xCD` + `0xF1`).
Typing a new frequency pushes `htChChanged` for that slot, e.g.
`05 FC 08954400 08954400 ...` = channel 252, 144.000 MHz FM narrow. Leaving the
mode restores the previous channel A in a new `htSettingsChanged`.

HTCommander treats ids from the channel count up to 253 as VFO slots. It keeps
them outside the channel list, publishes them as `VfoChannels`, and requests
`READ_RF_CH [slot]` when settings select a slot. The Radio tab then shows the
typed frequency instead of a blank VFO.

Tapping VFO A opens a Frequency Mode dialog. Tuning sends `WRITE_RF_CH` for
slot 252 (RX = TX frequency, no tones, AM/FM, wide/narrow) and, when not already in the
mode, a settings write with channel A = 252. Exiting writes channel A back to
the last regular channel seen (0 if unknown). Frequencies are only accepted
inside the `READ_FREQ_RANGE` bands for the chosen modulation (AM only in AM RX
bands, FM in FM RX or FM TX/RX bands), using the channel editor's fallback
limits until the radio reports them.

The channel grid also ends with a "VFO" tile. Tapping it while in channel
mode writes settings with channel A = 252, so the radio resumes the frequency
already in the slot (if the slot is known to be empty, it is first tuned to the
current channel A frequency). Tapping it while in frequency mode opens the
Frequency Mode dialog.

Right-click the VFO tile to edit it in the Frequency Mode dialog, select it
with **Set VFO A**, copy its settings under the name **VFO**, or show its
tuned frequency in SDR when a frequency is available. **Set VFO B** and
**Paste** are disabled, and **Show All Channels** works as on other channels.

The keypad frequency mode does not support separate RX/TX frequencies
(repeater shift) or CTCSS/DCS tones. The experimental shift and tone controls
were removed after testing showed they did not work. Tuning clears any stale
shift and tones in the slot and disables mute for normal listening. VFO audio
follows the slot's mute flag. Tuning also clears the VFO slot's fixed-bandwidth
flag so an explicit Wide/Narrow selection is not sent with a bandwidth lock.
Saved frequencies retain their name, frequency,
modulation and bandwidth; shift/tone fields in older saved entries are ignored
and omitted when the list is next saved. Use a programmed channel for repeater
offsets and tones. This limitation does not change the separate
`FREQ_MODE_SET_PAR` satellite mode described above.

### freqModeStatusChanged (14) layout

Worth calling out because it packs several fields and has a subtle "authoritative
bit". Relative to the frame start:

| Offset | Field |
| --- | --- |
| 4 | notification type (14) |
| 5–8 | live RX frequency (BE `uint32`, top 2 bits = modulation, mask `0x3FFFFFFF`) |
| 9–12 | TX frequency |
| 13–16 | sub-audio |
| 17–18 | status flags |

Only the **low** flags byte (offset 18) reliably indicates whether the radio is
in frequency (VFO) mode — the high byte can remain set after leaving VFO mode.

---

## Sub-protocol A: TNC data (AX.25 packet radio)

Packet data does not fit in a single command, so it is **fragmented**. Outgoing
fragments use `HT_SEND_DATA` (31); incoming fragments arrive as either `RX_DATA`
(57, BLE) or the `dataRxd` notification (hardware AFSK path). Both directions use
the same fragment format defined in
[tnc_data_fragment.dart](../../src/lib/radio/tnc_data_fragment.dart).

### Fragment format

The payload begins with a single **control byte**, then the fragment data, then an
optional trailing channel-id byte:

```
+----------+------------------+-----------------+
| control  | data ...         | [channelId]     |
+----------+------------------+-----------------+
```

| Control byte bit | Meaning |
| --- | --- |
| `0x80` | final fragment |
| `0x40` | a channel-id byte is appended at the end |
| `0x3F` | fragment id (0–63) |

Decoding (`fromBytes`) reads the control byte at offset 5, extracts the flags and
fragment id, copies the data, and — if `0x40` is set — reads the last byte as the
channel id. Encoding (`toByteArray`) is the mirror image.

### Reassembly

Fragments are numbered sequentially starting at 0. The accumulator only starts on
fragment id 0, and `append()` merges a fragment only when its id is exactly
`previous + 1` and the previous fragment was not marked final; anything out of
order discards the partial and restarts. When the final fragment
(`0x80`) arrives, the completed frame is dispatched.

```mermaid
sequenceDiagram
    participant App
    participant Radio
    App->>Radio: HT_SEND_DATA frag#0 (0x00 | id, data)
    Radio-->>App: HT_SEND_DATA reply (ack)
    App->>Radio: HT_SEND_DATA frag#1 (0x01, data)
    Radio-->>App: HT_SEND_DATA reply (ack)
    App->>Radio: HT_SEND_DATA frag#2 (0x82, data)  %% 0x80 = final
    Radio-->>App: HT_SEND_DATA reply (ack)
```

Outgoing sending is strictly one-fragment-in-flight: the next fragment is only
sent after the previous `HT_SEND_DATA` is acknowledged, and only when the radio
is not already transmitting (`htStatus.isInTx == false` and `rssi == 0`, i.e. the
channel is clear). Each fragment carries at most `_maxMtu` data bytes.

### What rides inside: AX.25

The reassembled fragment data is an **AX.25 frame**, decoded by
[ax25_packet.dart](../../src/lib/radio/ax25_packet.dart). AX.25 is its own topic,
but the essentials of the encoding:

- **Addresses** (7 bytes each): 6 callsign characters shifted left by 1 bit, plus
  an SSID byte carrying the command/response (C) bits and the "last address"
  marker in bit 0.
- **Control field** (1 byte for modulo-8, 2 bytes for modulo-128): encodes the
  frame type (I / S / U), the send/receive sequence numbers `N(S)`/`N(R)`, and
  the poll/final bit.
- **PID** (1 byte): present on I-frames and UI-frames (`0xF0` = "no layer 3").
- **Info**: the payload (e.g. an APRS message).

The C/R bits are set so that address 0 (destination) carries the command bit and
address 1 (source) carries its complement, per the AX.25 spec — see the
`toByteArray()` address loop. Connected-mode sequencing (SABM/UA/DISC, I/RR/RNR/
REJ/SREJ, retries and windowing) is handled a layer up in
[ax25_session.dart](../../src/lib/radio/ax25_session.dart).

---

## Sub-protocol B: the VM firmware-update channel (group 10)

Firmware update uses the **extended** command group (10) and a different opcode
space, the GAIA VM protocol. Only Bluetooth Classic transports support it.

| Opcode | Name | Direction |
| ---: | --- | --- |
| 769 | `GET_BT_SIGNAL` | R |
| 1600 | `VM_CONNECT` | R |
| 1601 | `VM_DISCONNECT` | R |
| 1602 | `VM_CONTROL` | R |
| 1825 | `DEV_REGISTRATION` | R |
| 16385 | `REGISTER_BT_NOTIFICATION` | R |
| 16386 | `CANCEL_BT_NOTIFICATION` | R |
| 16387 | `BT_EVENT_NOTIFICATION` | N |

The flow is: the app sends `VM_CONNECT` / `VM_CONTROL` (each carrying VMU
protocol packets in the payload), and the radio replies **asynchronously** by
pushing `BT_EVENT_NOTIFICATION` events that carry the VMU responses. The
extended group is routed separately in `_handleCommand` → `_handleExtendedCommand`
precisely because these opcodes fall outside `RadioBasicCommand`. The full
firmware-update state machine — image assembly, chunking, and flashing — is a
story of its own, told in
[How a Benshi Radio Updates Its Firmware, Step by Step](benshi-firmware-update.md)
and [Where Does the Firmware Come From?](benshi-firmware-server.md).

Encoding for extended commands reuses `buildRawCommand` with the 16-bit opcode
laid down big-endian, then wraps in GAIA serial framing (or sends raw for GATT).

---

## Putting it together: connect handshake

The command set makes the most sense in the order the app actually uses it. A
fresh connection runs roughly:

```mermaid
sequenceDiagram
    participant App
    participant Radio
    App->>Radio: GET_DEV_INFO [3]
    Radio-->>App: RadioDevInfo (channel/region counts, capabilities)
    App->>Radio: REGISTER_NOTIFICATION [htStatusChanged, freqModeStatusChanged]
    App->>Radio: READ_SETTINGS
    Radio-->>App: RadioSettings
    App->>Radio: READ_BSS_SETTINGS
    Radio-->>App: RadioBssSettings
    App->>Radio: GET_APRS_PATH
    Radio-->>App: path string
    App->>Radio: READ_STATUS [0, batteryLevelAsPercentage]
    Radio-->>App: battery %
    App->>Radio: GET_HT_STATUS
    Radio-->>App: RadioHtStatus
    loop each channel 0..N
        App->>Radio: READ_RF_CH [i]
        Radio-->>App: RadioChannelInfo
    end
    loop each region 0..M
        App->>Radio: READ_REGION_NAME [i]
        Radio-->>App: region name
    end
```

Channel and region reads are **serialized** through a queue with a
response-timeout watchdog and a couple of retries, because firing them all at
once overruns some radios. Everything after that is event-driven: the app reacts
to notifications and issues writes as the user changes settings.

---

## Quick reference: the rules that never change

- **Two framings.** GAIA `FF 01 CS LEN …` on Bluetooth Classic; raw
  `group/cmd/data` on BLE. Chosen by transport, invisible above the framing
  layer.
- **4-byte header.** `[group16, cmd16]`, big-endian. Group 2 = basic, group 10 =
  firmware.
- **Response bit `0x8000`** distinguishes replies from requests.
- **Status byte at offset 4** of every basic reply; real payload at offset 5.
- **Big-endian everywhere** — except the BSS user id (little-endian) and the
  fragment control byte (bit flags).
- **Frequencies pack modulation** in the top 2 bits; mask with `0x3FFFFFFF`.
- **Notifications are opt-in** via `REGISTER_NOTIFICATION`, and reset on power
  cycle.
- **Bulk data fragments**, one in flight at a time, reassembled by sequential
  fragment id with a final-bit terminator.

That is the whole language a Benshi radio speaks. Everything HTCommander does —
tuning channels, sharing GPS, running packet radio, updating firmware — is one of
these commands, encoded exactly as described above.

---

*Source of truth: [gaia_protocol.dart](../../src/lib/radio/gaia_protocol.dart),
[radio_models.dart](../../src/lib/radio/radio_models.dart),
[tnc_data_fragment.dart](../../src/lib/radio/tnc_data_fragment.dart),
[utils.dart](../../src/lib/radio/utils.dart), and
[radio.dart](../../src/lib/radio/radio.dart). The Flutter web client shares this
same Dart implementation, reaching a desktop-hosted radio over a WebSocket
bridge ([web_server_io.dart](../../src/lib/services/web/web_server_io.dart)).*
