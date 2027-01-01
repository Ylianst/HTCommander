# AGWPE Protocol

Handi-Talky Commander provides a local AGW Packet Engine (AGWPE) TCP server
for packet-radio applications.

To enable it, open **File → Settings → Services**, enable **AGWPE Server**, and
set the listening port (8000 by default). The server is available on desktop
platforms and binds only to `127.0.0.1`; it is intended for applications
running on the same computer and does not provide client authentication.

The server exposes one logical AGWPE port, reported as `Port1`. Transmissions
are sent through the first connected radio. The AGWPE port number is not an RF
channel selector.

Compatible applications include the packet-radio programs listed
[here](https://uz7.ho.ua/packetradio.htm), such as
[chess10](http://uz7.ho.ua/apps/chess10.zip),
[checkers6](http://uz7.ho.ua/apps/checkers6.zip), and
[easyterm49](http://uz7.ho.ua/apps/easyterm49.zip).

## TCP frame format

The TCP stream contains zero or more AGWPE frames. Each frame consists of a
fixed 36-byte header followed by the number of payload bytes declared in
`dataLen`. A header or payload can be split across TCP reads; clients should
parse the stream using `dataLen`, not assume one read equals one frame.

| Offset | Size | Field | Encoding |
| ---: | ---: | --- | --- |
| 0 | 1 | Port | Port number; this server exposes port 0 (`Port1`). |
| 1 | 3 | Reserved | Set to zero. |
| 4 | 1 | Data kind | ASCII command/response character; case-sensitive. |
| 5 | 1 | Reserved | Set to zero. |
| 6 | 1 | PID | AX.25 PID for UI transmit/monitor frames. |
| 7 | 1 | Reserved | Set to zero. |
| 8 | 10 | CallFrom | ASCII callsign, NUL padded. |
| 18 | 10 | CallTo | ASCII callsign, NUL padded. |
| 28 | 4 | Data length | Unsigned 32-bit little-endian payload length. |
| 32 | 4 | User | Unsigned 32-bit little-endian value; currently unused. |
| 36 | variable | Data | Payload of `dataLen` bytes. |

Calls in the header are limited to 10 bytes. The server accepts payloads up to
1 MiB; an oversized length closes that client connection.

## Commands and responses

Unless noted otherwise, requests use port 0. The server exposes one logical
port, so requests for other port numbers are not routed to a different radio.
Malformed transmission and connection requests are rejected and logged.

| Data kind | Direction | Behavior |
| --- | --- | --- |
| `P` | Client to server | Ignored. The server is loopback-only and does not use AGWPE login credentials. |
| `R` | Both | The client requests version information; the server replies with major 1, minor 0 in the standard 8-byte payload. |
| `G` | Both | The client requests port information; the server replies with `1;Port1 Handi-Talky Commander;`. |
| `g` | Both | Replies with 12 bytes of port capabilities. Traffic level is `0xFF` (not auto-updated); unavailable hardware settings are zero. |
| `H` | Both | Returns 20 heard-station records. The station cache is populated from received AX.25 frames since server startup; unused records are empty. |
| `y` | Both | Returns the first connected radio's queued TNC-fragment count as a little-endian 32-bit value. The radio queue counts transport fragments, not AGWPE frames. |
| `Y` | Both | Returns the selected connection's outstanding AX.25 send-buffer count as a little-endian 32-bit value. |
| `X` | Both | Registers the callsign in `CallFrom`; the reply contains one byte (`1` success, `0` failure). Callsigns are unique across connected clients. |
| `x` | Client to server | Unregisters `CallFrom`. No reply is sent. Existing links are allowed to finish. |
| `m` | Client to server | Toggles decoded monitor delivery (`U`, `I`, `S`, and `T`) for this client. No acknowledgement is sent. |
| `k` | Client to server | Toggles raw monitor delivery (`K`) for this client. No acknowledgement is sent. |
| `M` | Client to server | Sends a UI frame with `Data` as the information field. `CallFrom`, `CallTo`, and PID specify the source, destination, and PID. PID zero is treated as `0xF0`. |
| `V` | Client to server | Sends a UI frame via digipeaters. `Data` is a count byte (0–8), followed by that many 10-byte NUL-padded callsigns and the information field. Source, destination, and PID are in the header. |
| `K` | Both | Client transmit data starts with a port byte (`0`), followed by any valid raw AX.25 frame without FCS or KISS wrapping. Monitor data starts with the port byte, followed by the raw frame. |
| `C` | Both | Starts a standard connected session. The source callsign must be registered. `C` reports a successful connection; `d` reports failure or disconnection. |
| `v` | Client to server | Starts a connected session via one to seven digipeaters, encoded like the path portion of `V`. |
| `c` | Client to server | Starts a connected session using the PID in the header (PID zero defaults to `0xF0`). |
| `D` | Both | Sends or receives connected data. The header PID is preserved, including for non-standard-PID (`c`) connections. |
| `d` | Both | Requests disconnect for the connection identified by `CallFrom`/`CallTo`; the response is sent when the link disconnects. |

`C`, `v`, and `c` connections are tracked by callsign pair, allowing multiple
connections per client. Registered callsigns also accept incoming AX.25
connections. `Y` and `D` use the callsign pair in the request header to select
the link.

## Monitoring details

Decoded monitor frames are sent in the standard monitor-text-plus-data format:
an ASCII header ending in CR, followed by the original information bytes and a
trailing CR. `U` reports UI frames, `I` reports connected information frames,
`S` reports supervisory and other unnumbered frames, and `T` reports outgoing
UI frames observed by the radio. `T` is an outgoing-frame echo, not confirmation
that the frame was successfully delivered over the air.

Raw `K` monitoring includes the leading port byte (`0` for `Port1`) and
preserves the AX.25 bytes. The bidirectional `K` command transmits raw AX.25
frames of any supported AX.25 type, not just UI frames.

The AGWPE API includes richer hardware-specific port capabilities, actual RF
queue counts, remote login, and persistent heard-station history. HTCommander
does not expose hardware settings that are unavailable from its radio API;
queue counts are transport-fragment counts, and heard records are retained
only for the lifetime of the server. Consequently, the server implements the
common AGWPE TCP/IP commands but is not a complete substitute for AGWPE.
