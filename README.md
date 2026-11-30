> [!NOTE]
> Official web site at: [https://ylianst.github.io/HTCommanderSite/](https://ylianst.github.io/HTCommanderSite/).

# Handi-Talky Commander

This is a Amateur Radio (HAM Radio) multiplatform tool for the EchoLink and UV-Pro, UV-50Pro, GA-5WB, VR-N75, VR-N76, VR-N7500, VR-N7600 radios that works on Windows, macOS, Linux, iOS, Android and web as long as you have Bluetooth support. It allows for easy control over the radio with range of feature including channel programming, APRS, WinLink, terminal, torrent file transfer, BBS and more. On some platforms you also have audio support along with speech-to-text and text-to-speech.

![image](https://github.com/Ylianst/HTCommanderEx/blob/main/docs/images/htcommander.png?raw=true)
An Amateur radio license is required to transmit using this software. You can get [information on a license here](https://www.arrl.org/getting-licensed).

### Radio Support

EchoLink and the following radios should work with this application:

- BTech UV-Pro, UV-50Pro
- Radioddity GA-5WB, DB50-B Mini
- Vero VR-N75, VR-N76, VR-N7500, VR-N7600
- Radtel RT-660

Experimental, capture-based support is also included for **Benshi AP-2** and
**Zastone D9000-APP** (Bluetooth names `AP-2` and `ZASTONE`). Their control
protocol uses the existing vendor service UUID. Regression tests cover model
recognition, frequency-band discovery, status notifications, and settings
writes at each radio's original payload length. Physical-radio testing is still
needed for channel programming, Bluetooth audio, packet radio, and firmware
updates. The D9000-APP capture reports programmable-button discovery (`GET_PF`)
as unsupported. Hongkaide HK-7000APP is not yet verified or explicitly supported.

### Installation

- [Windows Installer (.msi)](https://github.com/Ylianst/HTCommander/releases/latest/download/HTCommander-x64.msi). Only runs on 64bit Windows 10 and 11.
- [Apple App Store](https://apps.apple.com/us/app/handi-talky-commander/id6786154035). Available for iOS and macOS.
- [macOS Installer (.dmg)](https://github.com/Ylianst/HTCommander/releases/latest/download/HTCommander.dmg). Universal binary.
- [Linux x64 (.tar.gz)](https://github.com/Ylianst/HTCommander/releases/latest/download/htcommander-linux-x64.tar.gz) | [.deb](https://github.com/Ylianst/HTCommander/releases/latest/download/htcommander-linux-x64.deb) | [.rpm](https://github.com/Ylianst/HTCommander/releases/latest/download/htcommander-linux-x64.rpm) | [.AppImage](https://github.com/Ylianst/HTCommander/releases/latest/download/htcommander-linux-x64.AppImage). Should work, please test and report.
- [Linux ARM64 (.tar.gz)](https://github.com/Ylianst/HTCommander/releases/latest/download/htcommander-linux-arm64.tar.gz) | [.deb](https://github.com/Ylianst/HTCommander/releases/latest/download/htcommander-linux-arm64.deb) | [.rpm](https://github.com/Ylianst/HTCommander/releases/latest/download/htcommander-linux-arm64.rpm) | [.AppImage](https://github.com/Ylianst/HTCommander/releases/latest/download/htcommander-linux-arm64.AppImage). Should work, please test and report.
- [Google Play](https://play.google.com/store/apps/details?id=com.meshcentral.htcommander) | Android APK: [ARM64](https://github.com/Ylianst/HTCommander/releases/latest/download/HTCommander-arm64-v8a.apk) | [ARMv7](https://github.com/Ylianst/HTCommander/releases/latest/download/HTCommander-armeabi-v7a.apk) | [x86-64](https://github.com/Ylianst/HTCommander/releases/latest/download/HTCommander-x86_64.apk). Android 5.0 or higher.
- [Web Version](https://ylianst.github.io/HTCommanderWeb/). Browsers with Bluetooth support (Chrome & Edge).

Choose the ARM64 APK for most modern Android phones, ARMv7 for 32-bit ARM devices,
or x86-64 for compatible emulators/devices. Each APK contains only its target
architecture; Google Play selects the appropriate architecture automatically.

### Features

In compact layouts (less than 800 logical pixels wide), tabs appear along the
bottom. The rightmost **More** button opens any tabs that do not fit. Bottom
tabs hide while the on-screen keyboard is open. **View > Tabs on Right** is
available only in compact mode and saves an override to restore the right-side
tabs; desktop layouts keep tabs on the right. **View > Tabs** still toggles
compact tab navigation, and **View > Tab Names** controls icon labels.

The **Tips** dialog opens on startup and is also available from **Help > Tips**.
It starts with license setup on a fresh install and advances through helpful
feature tips on later launches. Use **Previous** and **Next** to browse, or
disable **Show on start** to stop automatic display. Settings links open the
relevant page directly. The header shows the tip number and a compact green
**Done** indicator for configured features; hands-on tips offer a saved
**Todo / Done** checkbox in the header that can be checked or unchecked.
**Show on start** sits alongside the navigation buttons, moving above them
when space is limited so button labels remain on one line.
The first Winlink email tip is automatically done when the **Sent** mailbox
contains an email.

Handi-Talky Commander has a lot of features. There are the features available on all platforms:

- [Channel Programming](https://ylianst.github.io/HTCommanderSite/features/channels.html). Configure, import, export and drag & drop channels to create the perfect configuration for your usages.
- [APRS support](https://ylianst.github.io/HTCommanderSite/features/aprs.html). You can receive and sent APRS messages, set APRS routes, send [SMS message](https://ylianst.github.io/HTCommanderSite/features/aprs.html#sms) to normal phones, request [weather reports](https://ylianst.github.io/HTCommanderSite/features/aprs.html#weather), send [authenticated messages](https://ylianst.github.io/HTCommanderSite/features/aprs.html#authentication), get details on each APRS message.
  The APRS outbox uses Settings-style panels with colored status icons beside
  each message: amber for queued, blue for submitted, teal for digipeated, green
  for acknowledged, red for rejected or failed, orange for paused, and gray for
  stopped. Text labels, per-part delivery details, and retry/stop controls remain
  available.
  In the WLNK-0 conversation (also displayed as WLNK), incoming `Login [734]:`
  challenges offer **Prepare login response**. Using the locally saved Winlink
  password, this prepares the [APRSLink six-character response](https://winlink.org/APRSLink):
  three requested password characters plus three cryptographically random
  decoys, all shuffled with secure randomness. Clicking the link immediately
  replaces the outgoing draft without a dialog. Review it and press Send;
  nothing is sent automatically. APRSLink still discloses part of
  the password over unencrypted APRS, and callsigns can be spoofed. Only respond
  to a login you initiated. Hosted-browser users must prepare it in the host
  app, where the password remains private.
  The round **APRSLink commands** button beside the WLNK-0 avatar prepares
  drafts for listing pending mail (`L`), reading a message from the latest list
  (`R1` to `R5`), finding three nearby gateways (`G3`), listing email aliases
  (`AL`), help (`H`), service information (`I`), and logout (`BYE`).
  Existing drafts require confirmation before replacement. Sending remains
  manual. APRSLink requires a Winlink account and a previously sent position
  beacon; multi-line email composition uses WLNK-1 and is not included here.
  OTA position-report prompts also offer **Send Beacon** when the software
  beacon is in manual or periodic mode (not Off). It triggers the same
  one-time software beacon as **Send Beacon Now** in the APRS header, using
  the existing beacon configuration and routing.
- [BSS support](https://ylianst.github.io/HTCommanderSite/features/bss.html). Support for the propriatary short message binary protocol from Baofeng / BTech.
- [APRS map](https://ylianst.github.io/HTCommanderSite/features/map.html). With Open Street Map support, you can see all the APRS stations at a glance.
  Settings > Map also offers an optional custom raster XYZ tile source. Enable
  "Use custom map source", enter an HTTP/HTTPS Web Mercator tile URL such as
  `https://example.com/{z}/{x}/{y}.png` (query-form placeholders also work), and
  optionally enter the provider's attribution. The default remains OpenStreetMap;
  custom tiles retain their original colors in dark mode. Native offline viewing
  and area downloads use separate caches per source, preserving existing
  OpenStreetMap downloads. Follow the provider's attribution and usage terms,
  including permission for offline downloads. Browser settings are independent
  of the host, use browser-managed caching only, and require a CORS-enabled tile
  server (HTTPS tiles on HTTPS pages). URLs containing API keys are not shared
  with connected browsers or agents.
  The Map menu also offers **Weather radar (US)**, off by default. It overlays
  NWS NEXRAD base reflectivity from the Iowa Environmental Mesonet, with an
  opacity slider, color legend and UTC observation time. It covers the
  contiguous US, uses internet data, and refreshes every five minutes only while
  the map and app are visible. Offline mode hides radar and stops requests;
  imagery at least 15 minutes old is marked stale and hidden. Radar is separate
  from APRS weather-station reports and the offline basemap cache. Host and
  browser radar preferences are independent. This community service is
  best-effort, not a source of emergency warnings; IEM advises against thousands
  of simultaneous users. See [IEM documentation](https://mesonet.agron.iastate.edu/docs/nexrad_mosaic/)
  and [usage terms](https://mesonet.agron.iastate.edu/disclaimer.php).
- [Winlink mail support](https://ylianst.github.io/HTCommanderSite/features/winlink.html). Send and receive email on the [Winlink network](https://winlink.org/), this includes support to attachments.
- [Address book](https://ylianst.github.io/HTCommanderSite/features/address-book.html). Store your APRS, Winlink and Terminal contacts in the address book to quick access.
- [Terminal support](https://ylianst.github.io/HTCommanderSite/features/terminal.html). Communicate in packet mode with other stations, users or BBS'es.
- [BBS support](https://ylianst.github.io/HTCommanderSite/features/bbs.html). Built-in very basic BBS and acts as a Winlink gateway.
  BBS games include Micro Trader (`G TRADER`): buy and sell Food, Parts, and
  Meds between four space stations. Manage a 20-unit cargo hold and fuel over
  10 flights. Use `HELP` for commands, `MARKET` for prices and routes, and
  `FINISH` to cash out early. Remaining cargo sells at local prices when the
  run ends; profit is the final credits minus the starting 500 credits.
  Packet Adventure (`G ADVENTURE`) is a text adventure about restoring a remote
  repeater. Explore with `N/S/E/W`, collect and use tools with `TAKE` and `USE`,
  and `READ NOTE` for clues. `HELP` lists commands and `HINT` suggests the next
  objective. There is no move or time limit.
  Games last for the current connection; sysops can disable them individually
  in BBS customization.
- [Packet Capture](https://ylianst.github.io/HTCommanderSite/features/capture.html). Use this application to capture and decode packets with the built-in packet capture feature.
- [GPS Support](https://ylianst.github.io/HTCommanderSite/features/gps.html). Support for the radio's built in GPS if you have radio firmware that supports it.
- [Torrent file exchange](https://ylianst.github.io/HTCommanderSite/features/torrent.html). Many-to-many file exchange with a torrent file transfer system over 1200 Baud FM-AFSK.

While a radio is locked to a usage, its virtual display replaces VFO B with a
small status area. It starts blank and shows the latest Winlink, BBS, Torrent,
or Terminal activity for that specific radio, not activity on other radios or non-radio
connections. BBS messages identify the active station. Unlocking restores VFO B;
disconnecting or acquiring a new lock clears the previous message.

Usage handlers publish status with the per-radio `SetLockStatus` broker command:
`SetLockStatusData(usage: ..., lockId: ..., text: ...)`, with `store: false`.
Capture `lockId` from that radio's `LockState` when the operation starts.
Only the matching active owner and lock session can update it; empty text clears
it. The radio publishes the latest text on `LockStatus`, stored in broker memory
for panel recreation and detached windows, but not persisted across restarts.

The following features are available on Windows, Linux, macOS, Android.

- [Bluetooth Audio](https://ylianst.github.io/HTCommanderSite/features/bluetooth-audio.html). Uses audio connectivity to listen and transmit with your computer speakers, microphone or headset.
- [SSTV](https://ylianst.github.io/HTCommanderSite/features/sstv.html) send and receive images. Reception is auto-detected, drag & drop to sent.
- [Speech-to-Text](https://ylianst.github.io/HTCommanderSite/features/voice.html). Converts speech-to-text and text-to-speech.

The following are for desktop platforms only: Windows, Linux, macOS.

- [AGWPE Protocol](https://ylianst.github.io/HTCommanderSite/features/agwpe.html). Supports routing other application's traffic over the radio using the AGWPE protocol.

### Technology Blog

Field notes and deep dives on the technology behind HTCommander — real-world findings, protocol reverse-engineering and DSP experiments. See the [HTCommander Technology Blog](https://github.com/Ylianst/HTCommander/blob/main/docs/blogs/README.md).

### Demonstration Video

This is a demonstration of the older Windows-only version of HTCommander.

[![HTCommander - Introduction](https://img.youtube.com/vi/JJ6E7fRQD7o/mqdefault.jpg)](https://www.youtube.com/watch?v=JJ6E7fRQD7o)

### Credits

This tool is based on the decoding work done by Kyle Husmann, KC3SLD and this [BenLink](https://github.com/khusmann/benlink) project which decoded the Bluetooth commands for these radios. Also [APRS-Parser](https://github.com/k0qed/aprs-parser) by Lee, K0QED.

Map data provided by [openstreetmap.org](https://openstreetmap.org), the project that creates and distributes free geographic data for the world.

APRS message backfill uses the [aprs.fi](https://aprs.fi) API, courtesy of Heikki Hannikainen, OH7LZB, to retrieve messages received while HTCommander was offline.

Repeater directory search is powered by [RepeaterBook](https://www.repeaterbook.com). Data courtesy of RepeaterBook.com. RepeaterBook access requires each user to generate their own personal API token for HTCommander.
