// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
//
// C ABI over the vendored Data2G FM core (third_party/data2g): one station,
// an arq::Engine driven by a host::Host (VARA command semantics, no sockets),
// in sync mode. Every call is made from one thread (the Dart modem isolate).
// Audio is 16 kHz mono float. No C++ type or exception crosses this boundary.
#ifndef HT_DATA2G_FM_H
#define HT_DATA2G_FM_H

#include <stdint.h>

#if defined(_WIN32)
#define HT_D2G_EXPORT __declspec(dllexport)
#else
#define HT_D2G_EXPORT __attribute__((visibility("default"), used))
#endif

#ifdef __cplusplus
extern "C" {
#endif

typedef struct ht_d2g ht_d2g;

typedef struct ht_d2g_burst {
  double snr_db;       // NaN when not measured (a lost burst)
  int32_t n_cw;        // codewords in the burst
  int32_t decoded;     // codewords decoded (-1: not read yet)
  int32_t failed;      // codewords tried but not decoded (-1: not read yet)
  int32_t lost;        // 1: header heard, burst not
  int32_t n_iq;        // equalized symbols available (ht_d2g_burst_iq)
  int32_t n_points;    // reference constellation points (ht_d2g_burst_points)
  char submode[48];    // e.g. "f55-16qam-r47"
  char constellation[32];
} ht_d2g_burst;

HT_D2G_EXPORT int32_t ht_d2g_sample_rate(void);
HT_D2G_EXPORT int32_t ht_d2g_protocol_version(void);
// "Data2G 1.0.0-beta4": what the VERSION command answers.
HT_D2G_EXPORT const char* ht_d2g_version(void);

// mycall: the station's call. seed < 0: random draws. t_turn_s: the turnaround
// this station advertises in CONNECT / CONNECT_ACK (0.1..6.3 s). NULL on
// failure (ht_d2g_last_global_error).
HT_D2G_EXPORT ht_d2g* ht_d2g_create(const char* mycall, int64_t seed, double ptt_delay_s,
                                    double tx_latency_s, double t_turn_s);
HT_D2G_EXPORT void ht_d2g_destroy(ht_d2g* h);
HT_D2G_EXPORT const char* ht_d2g_last_global_error(void);
HT_D2G_EXPORT const char* ht_d2g_last_error(ht_d2g* h);

// Process-wide (Data2G's modem::set_tx_path): "mic" or "flat". 0 ok, -1 bad value.
HT_D2G_EXPORT int32_t ht_d2g_set_tx_path(const char* path);
// From the next burst / session (t_turn_s).
HT_D2G_EXPORT int32_t ht_d2g_set_timing(ht_d2g* h, double ptt_delay_s, double tx_latency_s, double t_turn_s);

// Feeds n received samples, runs the station for them and writes n samples of
// its output (silence unless keyed). Returns PTT (0/1), -1 on error.
HT_D2G_EXPORT int32_t ht_d2g_step(ht_d2g* h, const float* in, int32_t n, float* out);
// A VARA-style command line without CR ("LISTEN ON", "CONNECT A B", "PING B", ...).
// The reply and notifications come from ht_d2g_poll_line. 0 ok, -1 error.
HT_D2G_EXPORT int32_t ht_d2g_command(ht_d2g* h, const char* line);
// Session bytes to send (VARA's data port). 0 ok, -1 error.
HT_D2G_EXPORT int32_t ht_d2g_data_in(ht_d2g* h, const uint8_t* data, int32_t n);

// The next command-port line, NUL-terminated: its length; 0 when there is
// none; -(length + 1) when cap is too small (the line stays queued).
HT_D2G_EXPORT int32_t ht_d2g_poll_line(ht_d2g* h, char* buf, int32_t cap);
// Received session bytes: count copied (up to cap); 0 when none.
HT_D2G_EXPORT int32_t ht_d2g_poll_data(ht_d2g* h, uint8_t* buf, int32_t cap);
// A transmission started: the samples of the whole keyed burst, PTT-delay
// silence included, so they can be played as one contiguous transmission.
// ht_d2g_tx_pending: samples of the oldest queued one (0: none);
// ht_d2g_take_tx copies it out (cap >= ht_d2g_tx_pending) and drops it.
HT_D2G_EXPORT int32_t ht_d2g_tx_pending(ht_d2g* h);
HT_D2G_EXPORT int32_t ht_d2g_take_tx(ht_d2g* h, float* buf, int32_t cap);

// Signal analysis: enable collection (equalized symbols cost a little CPU).
HT_D2G_EXPORT void ht_d2g_set_analysis(ht_d2g* h, int32_t on);
// 1 when a burst was heard (and read) since the last call, filling *out.
HT_D2G_EXPORT int32_t ht_d2g_take_burst(ht_d2g* h, ht_d2g_burst* out);
// That burst's symbols / reference points as interleaved I,Q floats: count of
// complex values written (at most cap / 2).
HT_D2G_EXPORT int32_t ht_d2g_burst_iq(ht_d2g* h, float* iq, int32_t cap);
HT_D2G_EXPORT int32_t ht_d2g_burst_points(ht_d2g* h, float* iq, int32_t cap);

#ifdef __cplusplus
}
#endif

#endif
