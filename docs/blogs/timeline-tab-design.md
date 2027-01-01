# Rewinding the Radio: The HTCommander Timeline

*The SDR tab answers "What's happening on this band right now?" The new
**Timeline** tab answers a different question: "What happened while I was
away?"*

Open HTCommander after a weekend away and switch to the Timeline. A bright
patch on Saturday shows activity on the repeater, and another shows MeshCore
messages at about the same time. Click the Saturday hotspot and the ruler
switches from days to hours. Click again to pick out individual messages,
then press **Play** on the recording that overlaps them. The Timeline doesn't
replace the Comms, APRS or MeshCore tabs. It shows what happened together,
without searching each history separately.

## One clock, three tracks

The Timeline borrows the look of the [SDR tab](rtl-sdr-support.md): a shared
ruler above colored blocks, with more labels as space opens up. The
horizontal axis is time instead of frequency. A fixed gutter on the left
names each row and shows its event count, and every row uses the same time
scale.

| Track | Rows | What appears there |
| --- | --- | --- |
| **Comms** (blue) | One per recorded channel; **Unknown channel** for older entries without one | Decoded text and pictures as diamonds; recordings as bars with a ▶ |
| **APRS** (amber) | **Conversations**, **Bulletins** and **Telemetry** | Messages, bulletins and announcements, and telemetry samples and definitions |
| **MeshCore** (violet) | One per group channel on each companion; **Direct messages** | Channel and direct messages |

Each track has a header row summarizing all of its rows. Click it to collapse
or expand the track. The tab's menu has independent checkboxes for
**Comms**, **APRS** and **MeshCore**, plus **Expand all**, **Collapse all**,
**Show all history**, **Refresh** and, on desktop, **Detach**. Hiding a
track removes it from the view without changing the time range or deleting
anything, and HTCommander remembers the choice. Every row has its own shade
of its track's color. Rows also keep their labels, and point events,
recordings and clusters have distinct shapes, so color isn't the only cue.
Sent events are drawn as hollow diamonds.

## From hotspots to play buttons

Zoomed out, each row becomes a strip of colored cells. Each cell is a time
bucket about nine pixels wide. Busier buckets are brighter, on a logarithmic
scale capped so one huge burst doesn't wash out the rest. Hover a cell to see
its exact count and time range. Click it to zoom to that range while the
other tracks stay visible for comparison. A recording adds the time it
covers to each bucket it overlaps, so a long clip shows as a band, not as a
new event in every bucket.

As you zoom in, the ruler moves from years and months to days, hours,
minutes and finally seconds. A sticky label at the top always shows the
larger period you're in, such as **Mon, Dec 28, 2026**. Once a row's events
fit, cells turn into individual marks:

- **Diamonds** for point events such as an APRS message or a MeshCore post.
- **Bars** for recordings, from the saved start time for the saved
  duration, with a ▶ when there's room. Short clips keep a comfortable hit
  target without looking longer than they are.
- **Count pills** for marks that still overlap. A pill grows to hold its
  number and never overlaps its neighbor, and clicking one zooms in until
  its events separate.

A single mark shows its title next to it when there's room. Selecting a mark
opens a details panel with the exact time, duration, direction, channel or
sender, and the message text. Recordings play right in that panel: the
event's icon becomes a
[play/pause button, with a seek bar](../../src/lib/widgets/timeline_recording_player.dart)
under the details, in the recording's color, with the current and total
time. Double-click a recording on the timeline to play, pause, or resume it.
On completion, the Timeline selects and immediately plays the next recording
on the same known channel if it starts less than 30 seconds after the clip
ends. Audio is loaded only when playback is requested. Closing the panel or
selecting another event stops playback.

Right-click an event for **Details...** or to zoom to it. Recordings and SSTV
pictures can be saved with **Save as...**; SSTV pictures also offer
**View picture...**. Right-clicking a cluster lets you pick an event first. Files
are checked when you use them: a pruned recording reports why it can't play instead of
failing silently, and a missing picture simply has no button. The focus
button next to the panel's close button frames whatever is selected.

Navigation is designed to be fast and predictable:

- **Drag** to pan, and **scroll** or **pinch** to zoom around the pointer.
  Shift+scroll and horizontal trackpad scrolling pan.
- A thin **overview strip** under the title shows all of your history with
  the current view highlighted. Click or drag it to jump.
- The **legend** chips show each track's total. Click one to frame all of
  that track's events, from its oldest to its newest.
- **+**, **−**, **Show all history** and **Now** buttons are in the header.
- The keyboard works too. **←/→** pan, **↑/↓** scroll rows, **+/−** zoom,
  **Home/End** return to now and **Esc** clears the selection.

New traffic appears as it's archived, but never pulls you out of Saturday's
history; **Now** is the explicit way back to the present, marked by a red
line.

## Built on the archives we already have

The Timeline is a read-only view over the history HTCommander already keeps.
It isn't a new recorder. Its code is in [`src/lib/timeline`](../../src/lib/timeline):

- [`timeline_sources.dart`](../../src/lib/timeline/timeline_sources.dart)
  reads each archive in chunks of 500 rows into one common event shape:
  track, row, start time, optional end time, kind, direction and detail.
  - **Comms:** [Comms history](../../src/lib/services/db/comms_dao.dart),
    using the saved channel name, recording start time and duration. This
    includes speech, text-to-speech, Morse, SSTV pictures and other decoded
    modes. The APRS messages stored alongside them have their own retention
    cap, so busy APRS-IS traffic can't trim the other Comms events. SSTV
    pictures still on disk whose history entry was trimmed come back from
    the file name onto the **Unknown channel** row.
  - **APRS:** The retained
    [RF packet](../../src/lib/services/db/packets_dao.dart) and
    [APRS-IS](../../src/lib/services/db/aprsis_dao.dart) histories,
    classified with the APRS tab's own conversation rules. Acks aren't
    counted. A message heard on RF and APRS-IS within five minutes counts
    once.
  - **MeshCore:** [MeshCore history](../../src/lib/services/db/meshcore_dao.dart),
    keyed by companion so similarly named channels on different radios
    stay separate.
- [`timeline_index.dart`](../../src/lib/timeline/timeline_index.dart) keeps
  a compact, sorted index of those events in memory. A viewport query
  returns either bucket counts or a bounded page of lightweight marks for
  each row. It uses half-open intervals and includes recordings that
  started before the left edge.
- [`timeline_service.dart`](../../src/lib/timeline/timeline_service.dart)
  runs in the main window and answers `RequestTimeline` over the data
  broker. Detached Timeline windows, which have no database of their own,
  work the same way. It loads the archive the first time the tab is opened,
  then reads only rows added since the last check. It coalesces bursts of
  new traffic into one `TimelineChanged` notice and rebuilds when a source
  tab clears its history.
- [`timeline_scale.dart`](../../src/lib/timeline/timeline_scale.dart) picks
  ruler steps on local calendar boundaries, so 23- and 25-hour days and
  month lengths land where you expect.

Retention and clearing stay with the source tabs. No marks means **no saved
events in this range**, not necessarily radio silence. The standalone web
build [doesn't have the SQLite archive](../../src/lib/services/db/app_database_stub.dart),
so the tab isn't offered there.

## Keeping it fast

The [SDR spectrum](../../src/lib/widgets/sdr_spectrum.dart) paints in
layers, and [the Timeline](../../src/lib/widgets/timeline_tab.dart) does the
same. The ruler, cells and marks are drawn by custom painters, with no
widget per archived packet. The tab only asks for what's on screen plus a
buffer on either side. While a request is in flight, the cached picture pans
immediately. Responses for viewports you've already left are discarded, and
at most one request is outstanding at a time. Row labels, header controls
and the details panel are ordinary widgets, so screen readers and keyboard
focus still work.

The test that matters: open a busy week, spot a burst, zoom down to the
right minute and play the clip, all without leaving the Timeline.
