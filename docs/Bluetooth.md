# Bluetooth Audio

![image](https://github.com/Ylianst/HTCommander/blob/main/docs/images/ht-bluetooth.png?raw=true)

Handi-Talky Commander support for two-way Bluetooth audio. You can transmit and receive using your computers audio devices and/or headset and record radio audio to a WAV file.

There is also a audio visualization and plenty of audio device selection and volume controls, so you can adjust everything to sound just right. To transmit, press and hold the transmit button.

## Native crash safeguards

Windows Bluetooth calls reject malformed method-channel argument types.
Text-to-speech synthesis workers are owned and joined during teardown, and
pending replies are guarded against plugin destruction. On Linux, Bluetooth
socket writes suppress `SIGPIPE` so a disconnected radio cannot terminate the
process; PCM playback stops when its view is destroyed and queued notifications
retain their own callback state.

Apple speech callbacks are serialized and reject stale sessions. PCM input
validates sample rates, sizes and alignment, while Bluetooth and AudioQueue
resources are explicitly retired during macOS teardown.
Bundled audio, TTS, drag/drop and recorder plugins also guard argument types,
numeric narrowing and buffer lengths. Windows media source workers and callbacks
are drained before destruction, drag/drop registration is revoked on teardown,
and MTA execution reports exceptions without leaving waiting callers blocked.

These safeguards do not guarantee crash-free operation. Windows regression
tests and builds are locally validated; Linux, Android, macOS and iOS still
require their platform builds and device-level disconnect/teardown testing.
The Android build attempt was blocked by the installed Java 25 runtime being
incompatible with Gradle 8.14, not by a source compilation error. The Darwin
recorder's existing three-second callback-retention workaround still needs
device-level stress testing; this review does not establish that delay as a
safe upper bound for every driver.