/* libusb configuration for HTCommander's macOS build (macOS 12+). */

#define DEFAULT_VISIBILITY /**/
#define ENABLE_LOGGING 1
#define PLATFORM_POSIX 1
#define PRINTF_FORMAT(a, b) __attribute__((__format__(__printf__, a, b)))

#define HAVE_CLOCK_GETTIME 1
#define HAVE_IOKIT_USB_IOUSBHOSTFAMILYDEFINITIONS_H 1
#define HAVE_NFDS_T 1
#define HAVE_PTHREAD_THREADID_NP 1
#define HAVE_SYS_TIME_H 1
