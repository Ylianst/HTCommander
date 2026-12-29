// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#include "sdr_usb.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "libusb.h"

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
typedef SRWLOCK ht_mutex;
typedef CONDITION_VARIABLE ht_cond;
typedef HANDLE ht_thread;
static void mutex_init(ht_mutex *m) { InitializeSRWLock(m); }
static void mutex_destroy(ht_mutex *m) { (void)m; }
static void mutex_lock(ht_mutex *m) { AcquireSRWLockExclusive(m); }
static void mutex_unlock(ht_mutex *m) { ReleaseSRWLockExclusive(m); }
static void cond_init(ht_cond *c) { InitializeConditionVariable(c); }
static void cond_destroy(ht_cond *c) { (void)c; }
static void cond_broadcast(ht_cond *c) { WakeAllConditionVariable(c); }
static void cond_wait_ms(ht_cond *c, ht_mutex *m, int ms) {
  SleepConditionVariableSRW(c, m, (DWORD)ms, 0);
}
#else
#include <errno.h>
#include <pthread.h>
#include <sys/time.h>
#include <time.h>
typedef pthread_mutex_t ht_mutex;
typedef pthread_cond_t ht_cond;
typedef pthread_t ht_thread;
static void mutex_init(ht_mutex *m) { pthread_mutex_init(m, NULL); }
static void mutex_destroy(ht_mutex *m) { pthread_mutex_destroy(m); }
static void mutex_lock(ht_mutex *m) { pthread_mutex_lock(m); }
static void mutex_unlock(ht_mutex *m) { pthread_mutex_unlock(m); }
static void cond_init(ht_cond *c) { pthread_cond_init(c, NULL); }
static void cond_destroy(ht_cond *c) { pthread_cond_destroy(c); }
static void cond_broadcast(ht_cond *c) { pthread_cond_broadcast(c); }
static void cond_wait_ms(ht_cond *c, ht_mutex *m, int ms) {
  struct timeval now;
  struct timespec until;
  gettimeofday(&now, NULL);
  long long ns = (long long)now.tv_usec * 1000 + (long long)ms * 1000000;
  until.tv_sec = now.tv_sec + (time_t)(ns / 1000000000);
  until.tv_nsec = (long)(ns % 1000000000);
  pthread_cond_timedwait(c, m, &until);
}
#endif

#define STRING_LEN 128
#define PATH_LEN 64
#define BULK_ENDPOINT 0x81

struct ht_sdr_usb {
  libusb_context *ctx;
  libusb_device_handle *handle;
  char manufacturer[STRING_LEN];
  char product[STRING_LEN];
  char serial[STRING_LEN];
  char path[PATH_LEN];

  ht_mutex lock;
  ht_cond changed;
  uint8_t *ring;
  size_t ring_size;
  size_t ring_head;
  size_t ring_count;
  int64_t dropped;
  int error;
  int streaming;
  int active;
  int transfer_count;
  struct libusb_transfer **transfers;
  uint8_t **buffers;

  ht_thread events;
  int events_running;
  volatile int stop_events;
};

static int is_supported(const struct libusb_device_descriptor *d) {
  return d->idVendor == 0x0bda &&
         (d->idProduct == 0x2832 || d->idProduct == 0x2838);
}

static void device_path(libusb_device *device, char *out, size_t size) {
  uint8_t ports[8];
  int count = libusb_get_port_numbers(device, ports, (int)sizeof(ports));
  int n = snprintf(out, size, "%u", (unsigned)libusb_get_bus_number(device));
  for (int i = 0; i < count && n > 0 && (size_t)n < size; ++i) {
    n += snprintf(out + n, size - (size_t)n, i == 0 ? "-%u" : ".%u",
                  (unsigned)ports[i]);
  }
}

static void read_string(libusb_device_handle *handle, uint8_t index,
                        char *out, size_t size) {
  out[0] = 0;
  if (index == 0) return;
  int n = libusb_get_string_descriptor_ascii(handle, index,
                                             (unsigned char *)out, (int)size);
  if (n < 0) {
    out[0] = 0;
    return;
  }
  if ((size_t)n >= size) n = (int)size - 1;
  out[n] = 0;
  for (int i = 0; i < n; ++i) {
    if (out[i] == '\t' || out[i] == '\n' || out[i] == '\r') out[i] = ' ';
  }
}

static int append(char *out, int capacity, int length, const char *text) {
  int n = (int)strlen(text);
  if (out != NULL && length < capacity) {
    int room = capacity - 1 - length;
    memcpy(out + length, text, (size_t)(n < room ? n : room));
    out[length + (n < room ? n : room)] = 0;
  }
  return length + n;
}

int32_t ht_sdr_usb_list(char *out, int32_t capacity) {
  if (out != NULL && capacity > 0) out[0] = 0;
  libusb_context *ctx = NULL;
  int r = libusb_init_context(&ctx, NULL, 0);
  if (r < 0) return r;
  libusb_device **devices = NULL;
  ssize_t count = libusb_get_device_list(ctx, &devices);
  if (count < 0) {
    libusb_exit(ctx);
    return (int32_t)count;
  }
  int length = 0;
  for (ssize_t i = 0; i < count; ++i) {
    struct libusb_device_descriptor desc;
    if (libusb_get_device_descriptor(devices[i], &desc) != 0) continue;
    if (!is_supported(&desc)) continue;
    char path[PATH_LEN];
    char manufacturer[STRING_LEN] = "";
    char product[STRING_LEN] = "";
    char serial[STRING_LEN] = "";
    device_path(devices[i], path, sizeof(path));
    libusb_device_handle *handle = NULL;
    int status = libusb_open(devices[i], &handle);
    if (status == 0) {
      read_string(handle, desc.iManufacturer, manufacturer,
                  sizeof(manufacturer));
      read_string(handle, desc.iProduct, product, sizeof(product));
      read_string(handle, desc.iSerialNumber, serial, sizeof(serial));
      libusb_close(handle);
    }
    char line[PATH_LEN + 3 * STRING_LEN + 48];
    snprintf(line, sizeof(line), "%s\t%04x\t%04x\t%d\t%s\t%s\t%s\n", path,
             desc.idVendor, desc.idProduct, status, manufacturer, product,
             serial);
    length = append(out, capacity, length, line);
  }
  libusb_free_device_list(devices, 1);
  libusb_exit(ctx);
  return length;
}

int32_t ht_sdr_usb_open(const char *path, const char *serial,
                        ht_sdr_usb **out) {
  *out = NULL;
  if (path == NULL) path = "";
  if (serial == NULL) serial = "";
  ht_sdr_usb *dev = (ht_sdr_usb *)calloc(1, sizeof(ht_sdr_usb));
  if (dev == NULL) return LIBUSB_ERROR_NO_MEM;
  int r = libusb_init_context(&dev->ctx, NULL, 0);
  if (r < 0) {
    free(dev);
    return r;
  }
  libusb_device **devices = NULL;
  ssize_t count = libusb_get_device_list(dev->ctx, &devices);
  if (count < 0) {
    libusb_exit(dev->ctx);
    free(dev);
    return (int32_t)count;
  }

  // Preference: exact path (and serial), then serial, then any device.
  libusb_device *chosen = NULL;
  int chosen_rank = 0;
  int last_error = HT_SDR_USB_ERROR_NOT_FOUND;
  for (ssize_t i = 0; i < count; ++i) {
    struct libusb_device_descriptor desc;
    if (libusb_get_device_descriptor(devices[i], &desc) != 0) continue;
    if (!is_supported(&desc)) continue;
    char this_path[PATH_LEN];
    device_path(devices[i], this_path, sizeof(this_path));
    char this_serial[STRING_LEN] = "";
    if (serial[0] != 0) {
      libusb_device_handle *probe = NULL;
      if (libusb_open(devices[i], &probe) == 0) {
        read_string(probe, desc.iSerialNumber, this_serial,
                    sizeof(this_serial));
        libusb_close(probe);
      }
    }
    int path_match = path[0] != 0 && strcmp(path, this_path) == 0;
    int serial_match = serial[0] != 0 && strcmp(serial, this_serial) == 0;
    int rank = 1;
    if (serial_match) rank = 2;
    if (path_match && (serial[0] == 0 || serial_match)) rank = 3;
    if (rank > chosen_rank) {
      chosen = devices[i];
      chosen_rank = rank;
    }
  }
  if (chosen != NULL) {
    struct libusb_device_descriptor desc;
    libusb_get_device_descriptor(chosen, &desc);
    r = libusb_open(chosen, &dev->handle);
    if (r == 0) {
      device_path(chosen, dev->path, sizeof(dev->path));
      read_string(dev->handle, desc.iManufacturer, dev->manufacturer,
                  sizeof(dev->manufacturer));
      read_string(dev->handle, desc.iProduct, dev->product,
                  sizeof(dev->product));
      read_string(dev->handle, desc.iSerialNumber, dev->serial,
                  sizeof(dev->serial));
      // Lets Linux unbind the dvb_usb_rtl28xxu TV driver while we own it.
      libusb_set_auto_detach_kernel_driver(dev->handle, 1);
      r = libusb_claim_interface(dev->handle, 0);
      if (r < 0) {
        libusb_close(dev->handle);
        dev->handle = NULL;
      }
    }
    last_error = r;
  }
  libusb_free_device_list(devices, 1);
  if (dev->handle == NULL) {
    libusb_exit(dev->ctx);
    free(dev);
    return last_error < 0 ? last_error : HT_SDR_USB_ERROR_NOT_FOUND;
  }
  mutex_init(&dev->lock);
  cond_init(&dev->changed);
  *out = dev;
  return 0;
}

int32_t ht_sdr_usb_info(ht_sdr_usb *dev, char *out, int32_t capacity) {
  char text[3 * STRING_LEN + PATH_LEN + 8];
  snprintf(text, sizeof(text), "%s\t%s\t%s\t%s", dev->manufacturer,
           dev->product, dev->serial, dev->path);
  if (out != NULL && capacity > 0) out[0] = 0;
  return append(out, capacity, 0, text);
}

int32_t ht_sdr_usb_control(ht_sdr_usb *dev, int32_t request_type,
                           int32_t value, int32_t index, uint8_t *data,
                           int32_t length, int32_t timeout_ms) {
  return libusb_control_transfer(dev->handle, (uint8_t)request_type, 0,
                                 (uint16_t)value, (uint16_t)index, data,
                                 (uint16_t)length, (unsigned)timeout_ms);
}

static void LIBUSB_CALL on_transfer(struct libusb_transfer *transfer) {
  ht_sdr_usb *dev = (ht_sdr_usb *)transfer->user_data;
  int resubmit = 0;
  mutex_lock(&dev->lock);
  switch (transfer->status) {
    case LIBUSB_TRANSFER_COMPLETED: {
      size_t n = (size_t)transfer->actual_length;
      if (dev->ring_count + n > dev->ring_size) {
        dev->dropped += (int64_t)n;
      } else {
        size_t tail = (dev->ring_head + dev->ring_count) % dev->ring_size;
        size_t first = dev->ring_size - tail;
        if (first > n) first = n;
        memcpy(dev->ring + tail, transfer->buffer, first);
        memcpy(dev->ring, transfer->buffer + first, n - first);
        dev->ring_count += n;
      }
      resubmit = dev->streaming;
      break;
    }
    case LIBUSB_TRANSFER_TIMED_OUT:
      resubmit = dev->streaming;
      break;
    case LIBUSB_TRANSFER_CANCELLED:
      break;
    case LIBUSB_TRANSFER_NO_DEVICE:
      if (dev->error == 0) dev->error = LIBUSB_ERROR_NO_DEVICE;
      break;
    default:
      if (dev->error == 0 && dev->streaming) dev->error = LIBUSB_ERROR_IO;
      break;
  }
  if (resubmit && dev->error == 0) {
    int r = libusb_submit_transfer(transfer);
    if (r < 0) {
      if (dev->error == 0) dev->error = r;
      dev->active--;
    }
  } else {
    dev->active--;
  }
  cond_broadcast(&dev->changed);
  mutex_unlock(&dev->lock);
}

#if defined(_WIN32)
static DWORD WINAPI event_loop(LPVOID arg) {
#else
static void *event_loop(void *arg) {
#endif
  ht_sdr_usb *dev = (ht_sdr_usb *)arg;
  while (!dev->stop_events) {
    struct timeval tv = {0, 100000};
    libusb_handle_events_timeout_completed(dev->ctx, &tv, NULL);
  }
  return 0;
}

static void free_stream(ht_sdr_usb *dev) {
  for (int i = 0; i < dev->transfer_count; ++i) {
    if (dev->transfers != NULL && dev->transfers[i] != NULL) {
      libusb_free_transfer(dev->transfers[i]);
    }
    if (dev->buffers != NULL) free(dev->buffers[i]);
  }
  free(dev->transfers);
  free(dev->buffers);
  free(dev->ring);
  dev->transfers = NULL;
  dev->buffers = NULL;
  dev->ring = NULL;
  dev->transfer_count = 0;
}

static void stop_events(ht_sdr_usb *dev) {
  if (!dev->events_running) return;
  dev->stop_events = 1;
#if defined(_WIN32)
  WaitForSingleObject(dev->events, INFINITE);
  CloseHandle(dev->events);
#else
  pthread_join(dev->events, NULL);
#endif
  dev->events_running = 0;
}

int32_t ht_sdr_usb_start(ht_sdr_usb *dev, int32_t transfer_bytes,
                         int32_t transfers, int32_t ring_bytes) {
  if (dev->transfer_count != 0) return LIBUSB_ERROR_BUSY;
  if (transfer_bytes <= 0 || transfers <= 0 || ring_bytes < transfer_bytes) {
    return LIBUSB_ERROR_INVALID_PARAM;
  }
  dev->transfer_count = transfers;
  dev->transfers = (struct libusb_transfer **)calloc((size_t)transfers,
                                                     sizeof(void *));
  dev->buffers = (uint8_t **)calloc((size_t)transfers, sizeof(void *));
  dev->ring = (uint8_t *)malloc((size_t)ring_bytes);
  if (dev->transfers == NULL || dev->buffers == NULL || dev->ring == NULL) {
    free_stream(dev);
    return LIBUSB_ERROR_NO_MEM;
  }
  for (int i = 0; i < transfers; ++i) {
    dev->buffers[i] = (uint8_t *)malloc((size_t)transfer_bytes);
    dev->transfers[i] = libusb_alloc_transfer(0);
    if (dev->buffers[i] == NULL || dev->transfers[i] == NULL) {
      free_stream(dev);
      return LIBUSB_ERROR_NO_MEM;
    }
    libusb_fill_bulk_transfer(dev->transfers[i], dev->handle, BULK_ENDPOINT,
                              dev->buffers[i], transfer_bytes, on_transfer,
                              dev, 0);
  }
  mutex_lock(&dev->lock);
  dev->ring_size = (size_t)ring_bytes;
  dev->ring_head = 0;
  dev->ring_count = 0;
  dev->dropped = 0;
  dev->error = 0;
  dev->active = 0;
  dev->streaming = 1;
  mutex_unlock(&dev->lock);

  dev->stop_events = 0;
#if defined(_WIN32)
  dev->events = CreateThread(NULL, 0, event_loop, dev, 0, NULL);
  dev->events_running = dev->events != NULL;
#else
  dev->events_running = pthread_create(&dev->events, NULL, event_loop, dev) == 0;
#endif
  if (!dev->events_running) {
    free_stream(dev);
    return LIBUSB_ERROR_OTHER;
  }
  int r = 0;
  for (int i = 0; i < transfers; ++i) {
    mutex_lock(&dev->lock);
    r = libusb_submit_transfer(dev->transfers[i]);
    if (r == 0) dev->active++;
    mutex_unlock(&dev->lock);
    if (r < 0) break;
  }
  if (r < 0) {
    ht_sdr_usb_stop(dev);
    return r;
  }
  return 0;
}

int32_t ht_sdr_usb_read(ht_sdr_usb *dev, uint8_t *out, int32_t capacity,
                        int32_t timeout_ms) {
  mutex_lock(&dev->lock);
  if (dev->ring_count == 0 && dev->error == 0 && dev->streaming &&
      timeout_ms > 0) {
    cond_wait_ms(&dev->changed, &dev->lock, timeout_ms);
  }
  int32_t result;
  if (dev->ring_count == 0) {
    result = dev->error != 0 ? dev->error
                             : (dev->streaming ? 0 : LIBUSB_ERROR_OTHER);
  } else {
    size_t n = dev->ring_count < (size_t)capacity ? dev->ring_count
                                                  : (size_t)capacity;
    size_t first = dev->ring_size - dev->ring_head;
    if (first > n) first = n;
    memcpy(out, dev->ring + dev->ring_head, first);
    memcpy(out + first, dev->ring, n - first);
    dev->ring_head = (dev->ring_head + n) % dev->ring_size;
    dev->ring_count -= n;
    result = (int32_t)n;
  }
  mutex_unlock(&dev->lock);
  return result;
}

int64_t ht_sdr_usb_dropped(ht_sdr_usb *dev) {
  mutex_lock(&dev->lock);
  int64_t dropped = dev->dropped;
  mutex_unlock(&dev->lock);
  return dropped;
}

void ht_sdr_usb_stop(ht_sdr_usb *dev) {
  if (dev->transfer_count == 0) return;
  mutex_lock(&dev->lock);
  dev->streaming = 0;
  mutex_unlock(&dev->lock);
  for (int i = 0; i < dev->transfer_count; ++i) {
    libusb_cancel_transfer(dev->transfers[i]);
  }
  // The event thread delivers the cancellations; give up after ~2 s (for
  // example when the device vanished and the OS never completes them).
  mutex_lock(&dev->lock);
  for (int waited = 0; dev->active > 0 && waited < 2000; waited += 50) {
    cond_wait_ms(&dev->changed, &dev->lock, 50);
  }
  int pending = dev->active;
  mutex_unlock(&dev->lock);
  stop_events(dev);
  if (pending > 0) {
    // Leaking beats freeing transfers libusb may still reference.
    dev->transfers = NULL;
    dev->buffers = NULL;
  }
  free_stream(dev);
}

void ht_sdr_usb_close(ht_sdr_usb *dev) {
  if (dev == NULL) return;
  ht_sdr_usb_stop(dev);
  libusb_release_interface(dev->handle, 0);
  libusb_close(dev->handle);
  libusb_exit(dev->ctx);
  cond_destroy(&dev->changed);
  mutex_destroy(&dev->lock);
  free(dev);
}
