# Voice

![image](https://github.com/Ylianst/HTCommander/blob/main/docs/images/ht-voice.png?raw=true)

HTCommander transcribes received radio speech locally on Windows, macOS, Linux,
and supported Android devices. **Web and iOS do not support radio audio streams
and have no local speech-to-text engine or model controls.** Hosted web clients
can still display transcripts produced by the desktop host.

Desktop recognition and audio preprocessing run in a background isolate. In **Settings >
Voice**, choose and download SenseVoice (English, Chinese, Japanese, Korean and
Cantonese), Parakeet TDT 0.6B v3, Moonshine Tiny/Base English, or streaming Zipformer
English. Zipformer shows live partial text; batch models update after speech
pauses. Audio is processed in memory, independently of the optional WAV
recording feature.

The desktop recognizer automatically uses about one thread per physical CPU
core (half the logical processors), between 1 and 4. This leaves headroom for
the user interface and other radio processing, and short radio transmissions
gain little from more threads. HTCommander releases the native recognizer and VAD after
five idle minutes between transmissions, then reloads them on the next
received audio. The first
transmission after a reload may take longer to transcribe. This does
not affect Android's on-device recognizer.

[Moonshine Tiny and Base](https://k2-fsa.github.io/sherpa/onnx/moonshine/models.html)
are English-only and process the actual length of each speech chunk without
padding it to a fixed duration. They replace Whisper Tiny and Base, respectively.
If you previously selected Whisper, click **Download** to install the
corresponding Moonshine model (~110 MB for Tiny or ~250 MB for Base).
HTCommander removes the retired Whisper cache files at desktop startup.
Other models and recordings are left untouched.

The optional Parakeet download (~490 MB) includes the encoder's external
weights. An older installation missing those weights is downloaded again the
next time Parakeet is used. Parakeet automatically recognizes Bulgarian,
Croatian, Czech, Danish, Dutch, English, Estonian, Finnish, French, German,
Greek, Hungarian, Italian, Latvian, Lithuanian, Maltese, Polish, Portuguese,
Romanian, Russian, Slovak, Slovenian, Spanish, Swedish and Ukrainian. The
[NVIDIA model](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) is licensed
under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) and downloaded
as an int8 ONNX export from sherpa-onnx.

WAV recordings are saved in the application-support `recordings` folder as
`Recording_<timestamp>_<channel>_<frequency>MHz.wav`. The channel name is made
filename-safe; unnamed channels use just the frequency. Each received clip keeps
the channel and receive frequency captured with its audio, including while
scanning. Metadata that is unavailable is omitted (or `Unknown` if neither is
known). Transmitted recordings retain their channel-name filenames.

Set **Settings > Limits > Audio recordings** to cap the total disk space used by
saved WAV clips. The default is **Unlimited**. HTCommander checks the cap at
startup, when you change it, and after each clip is saved. It permanently deletes
the oldest saved clips and removes them from Comms history until the remaining
clips fit. A recording in progress does not count until it is saved. Use
**Save As** to keep a copy outside the recordings folder.

### Speech detection and transmission boundaries

Desktop model downloads include a shared Silero VAD model (about 629 KiB). If an
existing recognition model is installed without VAD, click **Download** again:
only the missing VAD is fetched, not the full recognition archive. Initialization
never downloads models automatically or silently falls back to ungated audio.

Desktop audio is anti-aliased while resampling to 16 kHz, band-limited to
250–3400 Hz, and passed through capped automatic gain control before VAD.
Silero uses a conservative 0.35 threshold and 64 ms minimum speech. Silence
endpointing is 400 ms for Moonshine, 500 ms for streaming Zipformer, 550 ms for
SenseVoice, and 700 ms for Parakeet, with approximately 320 ms pre-roll. These
are starting values, not guarantees for weak or noisy radio signals.
Speech-free stretches do not reach the recognizer. Internal chunks are capped at
approximately 26 seconds; forced splits retain audio overlap and reconcile
matching boundary words. Radio audio start/end events define each transmission;
VAD segments speech within continuous audio runs. All utterances remain in
**one bubble per radio transmission**.

Each transmission has its own ID, radio, channel and start time. Delayed final
results update that transmission's bubble without overwriting a newer one.
Provisional history entries are persisted only after finalization; disabling
recognition and shutdown allow up to ten seconds for pending finals, then log a
timeout and preserve available partial text.

Android 13+ uses the OS on-device recognizer with a PCM pipe and OS-managed
language models. It retains the OS's segmented-session speech endpointing and
requires no sherpa/VAD download. Each transmission owns a separate recognizer
and listener so delayed results keep their original ID. Actual support for PCM
input, segmented sessions and vocabulary hints depends on the device's speech
recognition service.

### Radio vocabulary and diagnostics

Zipformer uses modified beam search with modest contextual biasing for common
radio terms (CQ, QSO, QSY, QTH, QRM, QRN, QRP, QRZ, RST, VHF/UHF and related
vocabulary) and the operator's configured callsign spoken in NATO phonetics.
The original model's 500-piece SentencePiece vocabulary (about 9 KiB) is bundled
so native hotword tokenization matches the trained model rather than guessing
from token IDs.
Android receives the same phrases as optional OS biasing strings. HTCommander
does not pass hotwords to the batch models (SenseVoice, Moonshine or Parakeet).

Complete NATO-phonetic runs shaped like callsigns are normalized, for example
"kilo six alpha bravo charlie" becomes `K6ABC`.

In **Settings > Comms > Speech-to-Text > Advanced**, turn on **Suggest known
callsigns in final transcripts** to correct split callsigns and certain phonetic mishearings
when there is a unique match. For example, `K6 ABC` can become `K6ABC` if it is
known. It's off by default and applies only to final transcripts. The app uses
your configured callsign, saved contacts, BBS station history, and up to 128
stations heard directly over APRS radio in the past day during this session.
Ambiguous matches and different valid callsigns are left alone. No online
callsign lookup is performed.

Spoken digit runs are normalized in displayed transcripts: for example,
"frequency one four six point five two" becomes `146.520` and "five nine"
becomes `59`.
Times introduced by "time" or "at" become `HH:MM` when the spoken digits form a
valid 24-hour time. A spoken Maidenhead locator after "grid square", "locator"
or "Maidenhead locator" is written as its compact grid code. Isolated number
words are left alone, and the recognizer's original text remains available in
message details.

In the same dialog, use **Transcript replacements** to correct recurring phrases
regardless of the selected recognizer or the known-callsign switch. Enter one `phrase =>
replacement` rule per line (for example, `cue ess ell => QSL`). Matching ignores
case and extra spaces, and works only on whole phrases. A user rule takes
precedence over automatic correction of that phrase. The original recognizer
text is retained and shown in message details when it differs from the display.

Enable **Speech alerts** to receive an operating-system notification when your
configured callsign or a watched callsign/keyword appears in a final transcript
while the app is in the background. Add one watched term per line. Alerts are
off by default, contain the matching transcript text, and also obey the global
**Message Notifications** setting. Close the Advanced dialog and select **OK**
in Settings to save your changes. SenseVoice can be locked to a supported
language in its model settings; Parakeet currently only supports automatic
language detection through the sherpa-onnx configuration used here.

Hover the Comms status indicator for queued audio duration and the last decode
time. An orange indicator and a logged error report overload or recognition
failure. More than ten seconds of queued audio interrupts the affected
transmission rather than silently dropping words; reception resumes below the
five-second low-water mark. Existing partial text is retained, but an interrupted
transcript is not complete. Playback and other audio decoders are unaffected.

For native integration testing, `src/test/sherpa_speech_test.dart` accepts local
Zipformer and Parakeet int8 archive contents via `STT_MODEL_FIXTURE` and
`STT_PARAKEET_FIXTURE`, respectively. Set `STT_MOONSHINE_FIXTURES` to the parent
directory containing both extracted `sherpa-onnx-moonshine-*-en-int8` folders,
and set `STT_VAD_FIXTURE` to the Silero model. On Windows also set
`STT_NATIVE_LIBRARY_DIRECTORY` to the
matching sherpa Windows DLL directory; the test preloads its ONNX runtime to
avoid the older Windows system DLL. No model files are committed or downloaded
by the test.

The bundled `assets/stt/zipformer-en-20m.vocab` is derived with SentencePiece
from the Apache-2.0-licensed [original model's bpe.model](https://huggingface.co/desh2608/icefall-asr-librispeech-pruned-transducer-stateless7-streaming-small/blob/be162ecc09bade73063a671fad9d18220149d25b/data/lang_bpe_500/bpe.model),
revision `be162ecc09bade73063a671fad9d18220149d25b`.
Source SHA-256: `c53433de083c4a6ad12d034550ef22de68cec62c4f58932a7b6b8b2f1e743fa5`.
Export each piece with `id_to_piece(i)` and its original `get_score(i)`,
tab-separated, using nine significant digits. No inference weights are bundled.

Text-to-speech is provided by the platform TTS service, so a typed message can
be synthesized and transmitted on supported radio-audio platforms.
Windows synthesis workers and pending replies are retained through completion
and drained on teardown. Bundled TTS callbacks are lifetime-gated; malformed
arguments and out-of-range numeric values return errors rather than throwing
across the native method-channel boundary.

## Morse beacon

On a connected physical radio with its audio channel enabled, open the Comms
menu and choose **Morse Beacon…**. Enter the callsign, send interval, Morse speed,
and how long the channel must stay clear before transmitting. **Listen** plays
the same Morse tones locally without keying the radio. The beacon sends the
callsign as audio over FM; it does not send over EchoLink or AllStarLink.

The Comms banner counts down to the next send and shows when the beacon is
waiting for a clear channel or transmitting. **Send now** skips the countdown,
not the clear-channel requirement. Each completed send starts a new interval.
**Cancel** stops the beacon. Changing the selected radio or channel, losing
the radio or its audio connection, or disabling transmit also stops it.
Settings are remembered, but the beacon must be started again after restarting
HTCommander.

## Live Window and Stored History

Saved Comms history is restored automatically at startup. The live Comms window
initially keeps at most 1,000 messages, including any
current partial decode. Older persisted entries are not deleted when the live
window advances. Scroll to the top of the conversation and select **Show more**
to load older entries in 200-entry pages directly into the same tab. Your scroll
position is preserved, and newly received messages still appear below. Once
you start browsing older history, loaded messages stay in the conversation until
it is cleared or the tab is closed. No separate history dialog is needed.

Archive browsing is available in the main app, detached windows, and hosted
web clients when the host database is available. Stand-alone web builds retain
only the bounded in-memory live window. Settings' history-retention limits
continue to control how much older data remains on disk.

## Searching Stored History

Open the **Comms** tab menu and select **Search History...** to search everything
saved on disk, not just the messages currently in the tab. The search box matches
literal text, case-insensitively, against the displayed text, the raw recognizer
text kept before callsign and number corrections, source and destination
callsigns, and channel names. You can narrow the results by type (speech, text
messages, Morse, recordings, pictures, or other), by direction (received or
sent), and by date range. Results update as you type. They are shown newest
first, 200 per page. Use the arrows to move between pages. A count of all
matches is shown when the search runs inside the database. Text containing
non-ASCII characters is filtered after loading so case-insensitive matching
works for every language, and no total is shown for that search. Double-click a
result to see its details, or right-click it for the usual message actions.

Use the save button in the search window to save **every** matching record,
across all pages, as CSV or TXT in the format described below. A single export
stores at most the 20,000 newest matches, so narrow the date range to export
more. For example, search for a channel's name and pick a date range to export
one channel's log for one day. Search is available in the main app, detached
windows, and hosted web clients when the host database is available. It is not
available in stand-alone web builds.

## Exporting Comms Conversations

Open the **Comms** tab menu and select **Save as CSV...** or **Save as TXT...**.
Both formats save a snapshot of all messages currently in the tab, in chronological
order, using UTF-8 and ISO 8601 UTC timestamps. Export is disabled when the tab is
empty. Messages hidden from Comms (such as dedicated APRS channel traffic) are not
included. Live, partially decoded text is saved as it appears at export time.

CSV is the recommended format for importing into other software. It has a header
row and the following columns:

`timestamp_utc`, `direction`, `type`, `channel`, `source`, `destination`, `text`,
`latitude`, `longitude`, `duration_seconds`, `filename`, `image_path`, `wpm`,
`key_type`, `authentication`, `id`, `route`.

Direction is `sent` or `received`; unavailable fields are empty. All fields are
quoted, embedded quotes are doubled, and records use CRLF line endings. Text
containing commas, quotes or line breaks is preserved inside its quoted field;
importers must use a CSV parser rather than split the file into lines. Coordinates
are decimal degrees, and authentication is `unknown`, `none`, `success` or `failed`.
Message IDs are identifiers for the displayed entries, not globally unique IDs.
Message text is preserved exactly, including formula-like text; when importing
untrusted conversations into a spreadsheet, import text columns as text rather
than evaluating formulas.

TXT provides a readable transcript with each message's timestamp, direction,
available metadata and text. Both formats include media captions and local file
references, but do not embed images or audio. Exported files can contain callsigns,
locations, message contents and local paths; review them before sharing.
