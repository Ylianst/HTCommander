# Vendored libusb

Library sources from
[libusb 1.0.30](https://github.com/libusb/libusb/releases/tag/v1.0.30)
(`libusb-1.0.30.tar.bz2`), used by HTCommander's direct RTL-SDR USB support.

Archive SHA256:
`fea36f34f9156400209595e300840767ab1a385ede1dc7ee893015aea9c6dbaf`.

libusb is licensed under the GNU Lesser General Public License 2.1 or later
(see [COPYING](COPYING) and [AUTHORS](AUTHORS)). It is compiled together with
[../../sdr_usb.c](../../sdr_usb.c) into the `ht_sdr_usb` shared library that
ships next to the app, which a user can replace with one built from modified
libusb sources (all HTCommander sources are public), as the LGPL requires.
libusb's own symbols are not exported; only the `ht_sdr_usb_*` API is.

Only the files needed for the Windows (WinUSB/UsbDK), Linux (usbfs + netlink
hotplug, no libudev) and macOS (IOKit) backends are kept, in the upstream
`libusb/` and `libusb/os/` layout. `windows_hotplug.h` is included by
`windows_common.c` but Windows hotplug is not enabled.

The upstream autotools/MSVC `config.h` is replaced by hand-written per-OS files
in [config/](config) (selected by `hook/sdr_usb.dart`). No library sources are
modified.
