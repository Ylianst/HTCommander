# Network and Chinese localization rebuild

Audit baseline: official `Ylianst/HTCommander` `main` at `7a3863bfc453985a4e8eccf36d3451444de6241f` (2026-12-12).

This plan is based on a fresh checkout of the upstream tree. It covers network paths, reliability, remote-access boundaries, diagnostics, and Chinese user-facing network copy. Protocol wire text and server-defined field names must remain unchanged.

## Initial findings

- The desktop hosted web server binds to `0.0.0.0` and accepts `/websocket.aspx` clients without a normal-user authentication check. The bridge sends settings, APRS state, Winlink mail, audio, and radio responses, and accepts raw radio command frames and control operations. This is the highest-priority issue before Internet exposure.
- `WebSocketRadioTransport` waits for the WebSocket handshake without a timeout and retries at a fixed three-second interval. A stalled TLS, DNS, VPN, or upstream route can therefore leave the browser waiting or retrying too aggressively.
- The hosted web server binds only to IPv4. The desktop gateway may terminate public IPv6 and proxy to loopback, but direct IPv6 access is not supported by this listener.
- Network transports are split across HTTP clients, TCP streams, UDP services, and WebSocket bridges. Their timeout, retry, address-family, and error-reporting behavior needs per-transport review; one global timeout or retry policy would be unsafe for live radio protocols.
- Network-facing UI and diagnostic strings remain partly English, including map tile failures, APRS service errors, hosted WebSocket failures, and local web-server start failures.

## Work checklist

- [x] Add authenticated hosted-web sessions before serving application data or accepting WebSocket control traffic; do not transmit the password over an unencrypted remote connection.
- [x] Bound WebSocket handshake time and use capped exponential reconnect backoff with stale-socket isolation.
- [x] Improve server bind/listener diagnostics for port conflicts without changing radio protocol routing. The web-server port failure now reports Chinese hints for in-use/reserved ports. Direct IPv6 access is still unsupported by the current IPv4-only listener, so public IPv6 must pass through the HTTPS proxy; verify whether an explicit bind-address option is warranted before treating listener coverage as complete.
- [ ] Audit APRS-IS, Winlink, EchoLink, AllStar, MQTT, maps, weather, callsign/repeater lookup, firmware and cloud HTTP for timeouts, retry rules, cancellation, and user-visible errors. Map tiles use a cancellable 12-second deadline; callsign and Winlink catalog HTTP responses time out after 20 seconds and abort stalled response streams after 30 seconds idle; Winlink TCP/TLS handshake and RepeaterBook response are bounded at 20/15 seconds; firmware downloads have a 30-second response deadline and 60-second idle limit; speech-model downloads have 30-second connection/header and 60-second idle limits. APRS-IS TCP connect already had a 15-second timeout and bounded reconnect backoff. Remaining transports and platform-specific paths still need review.
- [ ] Translate the audited network-facing status and error strings to Chinese, preserving protocol payloads and third-party response bodies where they are needed for diagnosis. APRS-IS, map tile, RepeaterBook, and Winlink TCP connection/reconnect/error labels have been translated; other transports remain under review.
- [x] Add focused tests for authentication, reconnect behavior, and network error presentation. Address-family coverage remains open. Local stalled-tile, stalled Winlink TLS, and stalled RepeaterBook request/response tests verify bounded waits, cancellation, and Chinese diagnostics.
- [x] Add a fresh Windows/Caddy IPv6 HTTPS reverse-proxy example and Chinese setup/troubleshooting guide. Caddy 2.11.4 `validate` and `adapt` pass; adapted JSON has no `:80` listener after disabling both automatic redirects and ACME HTTP-01. TLS-ALPN-01 still requires inbound TCP 443. Public IPv6 certificate issuance and phone access still require validation from an external IPv6 network.
- [ ] Run localization checks, Flutter analysis/tests, Windows build/package checks, and verify the resulting PR and test release. `flutter analyze`, `flutter gen-l10n`, and `git diff --check` passed; the complete Flutter test suite passed 2,090 tests, skipped 1 model-dependent test, and had 0 failures. The five stale migration tests now pass after idempotent column/table upgrades and schema-version fixture updates; the stale OTA callback assertion was corrected and passes. Windows x64 Release was rebuilt after these changes, and a refreshed local ZIP includes the binary, hosted web assets, Caddy configuration, and IPv6 guide. PR and automated GitHub test Release are still open.
- [ ] Keep actual RF transmit, PTT, beacon, and hardware testing disabled; complete public-network and phone-session verification separately when those clients are available.
