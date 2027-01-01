// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
//
// Thin libusb wrapper for RTL2832U SDR dongles. The RTL2832U/R82xx driver
// logic lives in Dart (lib/sdr/usb); this layer only enumerates devices,
// performs vendor control transfers and streams bulk IQ samples into a ring
// buffer from a native event thread so no samples are lost between reads.
#ifndef HT_SDR_USB_H
#define HT_SDR_USB_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32)
#define HT_SDR_USB_EXPORT __declspec(dllexport)
#else
#define HT_SDR_USB_EXPORT __attribute__((visibility("default")))
#endif

// Returned when no supported RTL2832U device is attached. Other errors are
// libusb error codes (LIBUSB_ERROR_*).
#define HT_SDR_USB_ERROR_NOT_FOUND (-1000)

typedef struct ht_sdr_usb ht_sdr_usb;

// Writes one line per supported device into out (NUL terminated):
//   path \t vid \t pid \t status \t manufacturer \t product \t serial \n
// status is 0 if the device can be opened, otherwise a libusb error code.
// Returns the full text length (which may exceed capacity - 1) or an error.
HT_SDR_USB_EXPORT int32_t ht_sdr_usb_list(char *out, int32_t capacity);

// Opens and claims a device. Prefers the device at path ("bus-port.port")
// with a matching serial, then any device with that serial, then the first
// supported device, so a dongle moved to another port is still found.
HT_SDR_USB_EXPORT int32_t ht_sdr_usb_open(const char *path, const char *serial,
                                          ht_sdr_usb **out);

// "manufacturer \t product \t serial \t path" of an open device.
HT_SDR_USB_EXPORT int32_t ht_sdr_usb_info(ht_sdr_usb *dev, char *out,
                                          int32_t capacity);

// Vendor control transfer on endpoint 0 (request 0). Returns the number of
// bytes transferred or a libusb error.
HT_SDR_USB_EXPORT int32_t ht_sdr_usb_control(ht_sdr_usb *dev,
                                             int32_t request_type,
                                             int32_t value, int32_t index,
                                             uint8_t *data, int32_t length,
                                             int32_t timeout_ms);

// Starts streaming from bulk endpoint 0x81 with transfers x transfer_bytes
// in flight and a ring of ring_bytes. Data arriving while the ring is full is
// dropped in whole transfers, so I/Q pairs stay aligned.
HT_SDR_USB_EXPORT int32_t ht_sdr_usb_start(ht_sdr_usb *dev,
                                           int32_t transfer_bytes,
                                           int32_t transfers,
                                           int32_t ring_bytes);

// Copies up to capacity buffered bytes, waiting up to timeout_ms for data.
// Returns 0 on timeout, or a libusb error once the stream has failed (for
// example LIBUSB_ERROR_NO_DEVICE after the dongle is unplugged).
HT_SDR_USB_EXPORT int32_t ht_sdr_usb_read(ht_sdr_usb *dev, uint8_t *out,
                                          int32_t capacity,
                                          int32_t timeout_ms);

// Bytes dropped because the reader fell behind.
HT_SDR_USB_EXPORT int64_t ht_sdr_usb_dropped(ht_sdr_usb *dev);

HT_SDR_USB_EXPORT void ht_sdr_usb_stop(ht_sdr_usb *dev);

// Stops streaming, releases the interface and frees dev.
HT_SDR_USB_EXPORT void ht_sdr_usb_close(ht_sdr_usb *dev);

#ifdef __cplusplus
}
#endif

#endif
