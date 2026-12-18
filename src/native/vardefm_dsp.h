// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#ifndef HT_VARDEFM_DSP_H
#define HT_VARDEFM_DSP_H

#include <stdint.h>

#if defined(_WIN32)
#define HT_VFM_EXPORT __declspec(dllexport)
#else
#define HT_VFM_EXPORT __attribute__((visibility("default"), used))
#endif

#ifdef __cplusplus
extern "C" {
#endif

// k=96 selects the (400,96) header; k=1200/1600/1800/2000 selects a
// 2400-bit payload code. Buffers belong to the caller and must not overlap.
// Status is 0 on success, -1 on invalid arguments, -2 on internal failure.
HT_VFM_EXPORT int32_t ht_vfm_simd_width(void);
HT_VFM_EXPORT int32_t ht_vfm_code_hash(int32_t k, uint64_t* hash);
HT_VFM_EXPORT int32_t ht_vfm_ldpc_encode(
    int32_t k, const uint8_t* info, int32_t info_len, uint8_t* out, int32_t out_len);

// LLRs and output are word-major. Payload batches hold 1 to 24 words; a
// header batch holds one word. llr_len must
// equal words*n. Positive LLR means 0. Infinities are clipped; NaN is invalid.
// Output needs words*k bytes and iterations needs words entries. A positive
// iteration count means parity passed; 0 means no convergence (output zeroed).
// max_iter is 1..50. simd=0 forces scalar; simd=1 uses SIMD where supported.
HT_VFM_EXPORT int32_t ht_vfm_ldpc_decode(
    int32_t k, const float* llrs, int32_t llr_len, int32_t words,
    int32_t max_iter, int32_t simd, uint8_t* out, int32_t out_len,
    uint8_t* iterations, int32_t iterations_len);

// Wire framing uses the same k values as raw LDPC. A header is one 12-byte
// word, already including its CRC-16. Payload words hold k/8-4 bytes each;
// this layer adds/checks their CRC-32. Slots are interleaved across the burst.
// lengths are in elements. Decode zeros words that fail LDPC or CRC and reports
// a 0/1 validity byte per word. Unknown header kinds retain valid level/count.
HT_VFM_EXPORT int32_t ht_vfm_encode_slots(
    int32_t k, const uint8_t* data, int32_t data_len, int32_t words,
    uint8_t* slots, int32_t slots_len);
HT_VFM_EXPORT int32_t ht_vfm_decode_slots(
    int32_t k, const float* slots, int32_t slots_len, int32_t words,
    int32_t simd, uint8_t* data, int32_t data_len, uint8_t* ok, int32_t ok_len);

// Produce the complete real-valued 48 kHz burst. mode=0 narrow, 1 wide.
// Header must be a CRC-valid 12-byte VardeFM header; payload holds ncw *
// (k/8-4) bytes, where k is selected by header level. txdelay_s is 0..2.
// out_len is capacity in samples; returns samples written, or a negative status.
HT_VFM_EXPORT int32_t ht_vfm_modulate(
    int32_t mode, float txdelay_s, const uint8_t* header,
    const uint8_t* payload, int32_t payload_len,
    float* out, int32_t out_len);
HT_VFM_EXPORT int32_t ht_vfm_burst_samples(
    int32_t mode, float txdelay_s, const uint8_t* header);

// Decode one burst with a caller-provided preamble-B body index (the output of
// the burst detector). samples must contain the complete burst. On success,
// header_out has 12 bytes; payload_out is word-major and payload_len reports
// the bytes written; ok_out has one entry per codeword. snr_db may be null.
// Returns -3 when audio is incomplete or the header cannot be decoded.
HT_VFM_EXPORT int32_t ht_vfm_rx_decode_at(
    int32_t mode, const float* samples, int32_t sample_count, int32_t b_start,
    int32_t simd, uint8_t* header_out, uint8_t* payload_out,
    int32_t payload_capacity, int32_t* payload_len,
    uint8_t* ok_out, int32_t ok_capacity, float* snr_db);

#define HT_VFM_RX_MAX_WORDS 24
#define HT_VFM_RX_MAX_PAYLOAD (HT_VFM_RX_MAX_WORDS * 246)
#define HT_VFM_RX_CHUNK_SAMPLES 4096
#define HT_VFM_RX_MAX_POINTS 512

typedef struct ht_vfm_receiver ht_vfm_receiver;

typedef struct ht_vfm_rx_burst {
  uint64_t end_sample;
  int32_t payload_len;
  float snr_db;
  uint8_t header[12];
  uint8_t payload[HT_VFM_RX_MAX_PAYLOAD];
  uint8_t ok[HT_VFM_RX_MAX_WORDS];
  int32_t point_count;
  float iq[2 * HT_VFM_RX_MAX_POINTS];
} ht_vfm_rx_burst;

// Single-owner streaming detector and decoder. Reset drops buffered audio after
// a discontinuity without rewinding the 48 kHz sample clock.
HT_VFM_EXPORT ht_vfm_receiver* ht_vfm_rx_create(int32_t mode, int32_t simd);
HT_VFM_EXPORT void ht_vfm_rx_destroy(ht_vfm_receiver* receiver);
HT_VFM_EXPORT void ht_vfm_rx_reset(ht_vfm_receiver* receiver);

// Returns 1 for an occupied channel, 0 for clear, or -1 for a null receiver.
HT_VFM_EXPORT int32_t ht_vfm_rx_busy(const ht_vfm_receiver* receiver);

// Append up to HT_VFM_RX_CHUNK_SAMPLES new samples and return 1 for a burst
// (end_sample is exclusive), 0 if more audio is needed, or a negative status.
// After a burst, call with zero samples until drained. Only status 1 writes out.
// Optional analysis captures equalized payload points, or header BPSK for
// header-only bursts. Each point is stored as consecutive I and Q values.
HT_VFM_EXPORT int32_t ht_vfm_rx_push(
    ht_vfm_receiver* receiver, const float* samples, int32_t sample_count,
    int32_t capture_constellation, ht_vfm_rx_burst* out);

#ifdef __cplusplus
}
#endif
#endif
