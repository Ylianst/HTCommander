# AGWPE Protocol

![image](https://github.com/Ylianst/HTCommander/blob/main/docs/images/ht-agwpe.png?raw=true)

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

## Client-to-server commands

The following commands are implemented. Unless noted otherwise, an invalid
request is ignored and logged by the server.

| Data kind | Command | Behavior and payload |
| --- | --- | --- |
| `G` | Get port information | Replies with a `G` frame whose ASCII data is `1;Port1 Handi-Talky Commander;`. |
| `X` | Register callsign | Uses `CallFrom` as the callsign. Replies with an `X` frame containing one byte: `1` for success or `0` if empty or already registered. A callsign can be registered by only one connected client at a time. |
| `x` | Unregister callsign | Removes the callsign in `CallFrom` from this client's registrations. No reply is sent. |
| `m` | Toggle decoded monitoring | Toggles delivery of decoded UI monitor frames to this client. No acknowledgement is sent. |
| `k` | Toggle raw monitoring | Toggles delivery of raw monitor frames to this client. No acknowledgement is sent. |
| `M` | Send unproto UI frame | Sends `Data` as the UI information field. `CallFrom` is the source, `CallTo` the destination, and the header PID is used as the AX.25 PID. Replies with a `T` transmit echo. |
| `V` | Send unproto UI frame via digipeaters | `Data` is one byte with the digipeater count (0–8), followed by that many 10-byte ASCII callsign fields, then the information field. Callsign fields are NUL padded. Source, destination, and PID are in the header. Replies with a `T` transmit echo containing the `Via` path. |
| `K` | Send raw UI frame | `Data` starts with a port byte (`0`), followed by a complete AX.25 UI frame without FCS or a KISS wrapper. Only valid UI frames with at least destination and source addresses are transmitted; other frame types and malformed frames are rejected. No transmit echo is sent. |
| `C` | Connect | Starts an AX.25 connected-mode session from `CallFrom` to `CallTo`. A `C` frame is sent when connected; a `d` frame is sent if the request is rejected or the session disconnects. Digipeater paths for connect requests are not implemented. |
| `d` | Disconnect | Requests disconnection of this client's session and replies with a `d` frame. A further `d` may be sent when the session's disconnected state is reported. |
| `D` | Connected-mode data | Sends `Data` over this client's active connected session. Data is ignored unless the session is connected. |

`M`, `V`, and `K` all transmit UI frames, but use different payload layouts.
Use `V` when the client wants to provide a digipeater path without constructing
raw AX.25 addresses.

## Server-to-client frames

| Data kind | Meaning | Delivery |
| --- | --- | --- |
| `G` | Port information response | Sent only in reply to `G`. |
| `X` | Callsign registration response | Sent only in reply to `X`; data is one success byte. |
| `T` | UNPROTO transmit echo | Sent to the client that sent `M` or `V`. Its data is an ASCII monitor-style line and information text; for `V`, the line includes `Via digi1,digi2,...`. |
| `U` | Decoded monitor frame | Broadcast to clients with decoded monitoring enabled. Includes source, destination, PID, information length, timestamp, and the digipeater path. A digipeater with its AX.25 H bit set is marked with `*`. Only received UI frames are sent as `U`. |
| `K` | Raw monitor frame | Broadcast to clients with raw monitoring enabled. Data contains the received frame bytes without a KISS wrapper, FCS, or leading port byte. It can include received AX.25 frame types other than UI. |
| `C` | Connected | Sent when a requested AX.25 session becomes connected. |
| `d` | Disconnected | Sent when the session disconnects (and as the response to a client `d`). |
| `D` | Connected-mode data | Carries data received on the connected session. |

The data kind `K` is intentionally bidirectional: client-to-server `K` means
raw UI transmit, while server-to-client `K` means raw monitoring. Raw monitoring
is sent before UI decoding, so it is not restricted to frames that can be
displayed as decoded monitor text.

Decoded monitor text and `T` echoes are ASCII; non-ASCII bytes are replaced
with `?`. Raw `K` monitor data preserves the received bytes.

## Scope and unsupported commands

Monitoring settings and connected sessions are maintained independently for
each TCP client. `C` creates one connected-mode session per client; `D` data is
passed to the AX.25 session only after it reaches the connected state.

This is the subset of AGWPE implemented by Handi-Talky Commander, not a complete
AGWPE server. Commands not listed above (including port-capability queries,
version queries, and callsign-heard queries) are not implemented.
