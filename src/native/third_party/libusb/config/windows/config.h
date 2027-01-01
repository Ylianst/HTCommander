/* libusb configuration for HTCommander's MSVC build (based on msvc/config.h). */

#ifndef _MSC_VER
#error "This config.h is for MSVC builds only."
#endif

#define _TIMESPEC_DEFINED 1

#pragma warning(disable:4127)
#pragma warning(disable:4200)
#pragma warning(disable:4201)
#pragma warning(disable:4324)
#pragma warning(disable:4996)
#pragma warning(disable:5287)

/* libusb symbols stay internal to ht_sdr_usb; only sdr_usb.c exports. */
#define DEFAULT_VISIBILITY /**/
#define ENABLE_LOGGING 1
#define PLATFORM_WINDOWS 1
#define PRINTF_FORMAT(a, b) /**/
