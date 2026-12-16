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
- For remotely using the radio already connected to a Windows PC, see the [Chinese IPv6/HTTPS setup guide](docs/remote-access-windows-zh.md).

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
Desktop **View > Radio** saves the radio panel's visibility across app restarts.
The Radio tab is available in compact layouts.

Right-click a tab and choose **Customize...**, or open **View > Customize
Tabs...**, to show or hide tabs and drag them into a different order. The dialog
shows the same icons as the tab strip. Select
**OK** to save the layout across restarts, or **Restore Defaults** followed by
**OK** to reset it. Tabs still depend on their feature and layout settings.

With a mouse, click the message feed in **MeshCore**, **Comms**, or **APRS**
and start typing to enter text in the composer, when it is available.
On desktop, the composer also takes focus when you enter **Comms**, open
**All APRS Messages**, or open a message thread in **APRS** or **MeshCore**.
On mobile, opening these views does not bring up the keyboard.
Both shortcuts place the cursor at the end of any existing draft.

In single-column layouts, Android's system Back button or back gesture returns
from an APRS or MeshCore conversation, or a satellite's details, to its list
instead of leaving the app. Back from the list keeps the normal system behavior.
Back also returns from the Mail reader or composer to the mailbox, saving
changed compositions as drafts, and exits the full-tab satellite globe. On the
Map, Back cancels offline-area selection first, then distance measurement, then
closes an open station or gateway card before leaving the app.

**APRS** and **MeshCore** have separate tabs and conversation lists. Enable
**MeshCore support** in Application settings to show the MeshCore tab, with its
connection controls, direct messages, and group channels. Map messaging actions
and message notifications open the matching network's tab. MeshCore messages
appear only in individual contact or channel conversations, not a combined feed.
Messages from peers outside the address book remain accessible in their own
conversations.

Right-click a MeshCore conversation (or long-press on touch screens) to **Hide
chat**. Contacts and message history are kept. Hidden chats return when a new
incoming message arrives, or when reopened through **Contacts and channels**.
Channel menus also offer **Remove Group from Radio**, which removes the channel
from the companion and hides its chat without deleting history. Adding the same
channel again restores the chat. Hidden-chat state is scoped to each radio and
saved with native radio snapshots; without native storage it lasts for the
current session only.

MeshCore message history is isolated by the companion's full public key, even
when switching between Bluetooth, USB serial, and TCP connections. After
upgrading, existing unassigned history is assigned to the first MeshCore radio
connected. Clearing messages affects only the selected radio.

Direct messages queue in order per contact, with at most four awaiting delivery
globally. They retry up to three times, with the final attempt using flood
routing. Message details include retry attempts, acknowledgment round-trip time,
available outgoing route bytes, and delivery errors. Firmware capabilities are
reported through the broker; this does not mean all corresponding tools are
implemented yet.

Outgoing direct-message bubbles show **Retries**, excluding the initial send.
Outgoing channel bubbles show **Heard repeats**: matching relayed copies received
by this companion, not distinct repeaters or delivery acknowledgments. These
counts update live and are saved with native message history. Counting works
without opening Radio tools or enabling packet capture; it matches the exact
encrypted payload of sends made during the current connection, retaining up to
2,000 packet fingerprints. Zero-hop copies, unrelated packets, and ambiguous
identical sends are not counted. Channel manual resends also show their retry
count; the existing transmission and automatic retry policies are unchanged.

All valid `@[name]` mentions are highlighted anywhere in sent and received
MeshCore message bubbles. The original text and clickable links are preserved.
Right-click an incoming channel message and choose **Replay** to prepare `@[sender] ` in
the composer. An existing leading mention is replaced; the rest of the draft is
kept. The composer is focused with the cursor at the end, ready for typing.
This does not send a message.

**Contacts and channels → Blocked** manages a persistent block list shared by all
MeshCore radios. Use **Block station** on an incoming message or in a contact's
menu; unblock from the Blocked section, even offline. Incoming messages from
blocked stations are hidden from chats, previews, and history searches, and do
not contribute unread counts or notifications. History is kept and becomes
visible again after unblocking; your outgoing messages remain visible. Direct
stations are identified by the protocol's six-byte public-key prefix. Channel
blocking matches the exact sender name across all channels; these names are
unverified, so it also affects other stations using the same name.

The composer retains drafts until the host accepts them and reports rejections
without silently truncating text. Direct messages are limited to 156 UTF-8 bytes;
group messages reserve space for the radio's name within the 160-byte text
budget. Group names, including an automatically added `#`, must fit in 31
UTF-8 bytes.

**Contacts and channels** in the MeshCore menu manages radio contacts, discovered
nodes, and groups. Contacts can be added, renamed, saved from discovery, imported
from MeshCore links, or broadcast over the radio. Removing a contact affects
only the current companion: the shared address book and message history remain,
and automatic address-book synchronization will not re-add it on that radio.
Explicitly saving or importing the contact restores it.

Groups can be edited and shared using MeshCore-compatible channel links. Private
channel links contain the encryption secret; share them privately. Secrets are
not included in public broker channel lists or offline snapshots.

**Scan nearby** performs a 12-second discovery scan on supported firmware
(firmware code 8 or newer). It requests repeater, room, and sensor responses;
only full-public-key responses are retained. Results depend on nearby firmware
and radio conditions, and not all node types currently respond.

Unread counts appear as red numbered badges on MeshCore contact and channel
avatars, hidden when the count is zero. Counts are scoped to each radio and
conversation. Existing history starts
as read after upgrading; new incoming messages are marked read when their
conversation is open in the visible, foreground tab.
Notifications retain the radio identity and will not open another radio's chat.
**Search history** searches message text and sender names, with **Load older**
paging through locally stored history beyond the live-message cache. Searching
does not mark messages read.

On desktop, the last radio's public information, contacts, groups, discoveries,
history, and read state remain available after restarting without a connection.
Radio mutations and transmission still require a connection. Without native
storage, only public radio snapshots survive radio switches within the current
session; message history and read state are not persisted.

**Radio tools** in the MeshCore menu edits the companion's name, frequency,
bandwidth, SF/CR, TX power, manual position, telemetry permissions, and advertised
location policy. Auto-add filters require firmware code 8+; path-hash width
requires code 10+. GPS enable/disable appears only when the companion reports
its `gps` variable. GPS-enabled radios supply their own position instead of
applying the manual coordinates. Existing client-repeat settings are preserved.
Changes are validated before writing and verified by reading back the radio.
Firmware settings are not atomic: a failed command can leave earlier changes
applied. Refresh before retrying, and use only locally permitted frequencies
and transmit powers. Pending transmissions block settings and routing changes.
Clock synchronization only advances a clock that is behind; reboot requests
accept the firmware's expected disconnect rather than requiring an absent ACK.

The **Statistics** tab refreshes battery voltage, storage, uptime, noise,
RSSI/SNR, airtime, and packet counters on demand. Statistics require firmware
code 8+. **Telemetry** reads the local companion's Cayenne LPP sensor values,
including voltage, temperature, and GPS when present; unsupported or malformed
fields report an error. Battery is reported as voltage only; chemistry-specific
percentages and low-battery alerts remain later work.

In a direct conversation, **Routing** offers Auto, Flood, Direct (zero hops),
and Manual. Explicit overrides apply to every retry, even if the radio learns
a different path between attempts. Auto keeps the existing learned-route/final
flood behavior; returning to Auto restores the route saved before the override.
Manual paths accept complete 1-3 byte hop hashes within the 64-byte path limit.
Overrides and up to 20 recent learned, selected, or attempted paths per contact
are radio-scoped and stored in desktop snapshots. Prefixes are not verified
repeater identities. Route rotation and live tracing remain later work.

The **Packets** tab optionally keeps the latest 100 received packets, with raw
hex, signal metrics, header types, and decoded hop metadata. It does not decrypt
payloads or capture outgoing configuration commands. Captures can contain public
names and locations; they remain in memory, stop when the dialog closes or the
radio disconnects, and clear when switching radios.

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
  The **Layers** tool below the distance measuring tool opens quick toggles for
  tracks, weather radar, internet traffic, APRS symbols, Winlink gateways, and
  aircraft, satellites and MeshCore stations when those features are configured.
  The panel stays open while toggling multiple layers and uses the same saved
  settings as the Map menu. Tap the Layers button again or outside to close it.

  The Map menu also offers **Weather radar (US)**, off by default. It overlays
  NWS NEXRAD base reflectivity from the Iowa Environmental Mesonet, with an
  opacity slider, color legend and UTC observation time. Tap the legend panel
  or its right chevron to dock it as a small button on the right edge; tap that
  button to reopen the controls. Docking keeps radar and its opacity unchanged.
  It covers the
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

Repeater directory search is powered by [RepeaterBook](https://www.repeaterbook.com). Data courtesy of RepeaterBook.com. RepeaterBook access requires each user to generate their own personal API token for HTCommander. Search and token-test errors use the app language, with any error details from RepeaterBook shown as returned.
