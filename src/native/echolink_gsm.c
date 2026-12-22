// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#include "echolink_gsm.h"
#include "gsm_resample_taps.h"
#include "gsm_simd.h"
#include "gsm.h"
#include "private.h"

#include <stdlib.h>
#include <string.h>

#define HT_RS_DOWN_HIST (HT_RS_DOWN_TAPS - 1)
#define HT_RS_UP_HIST (HT_RS_UP_TAPS - 1)

struct ht_gsm_codec {
  struct gsm_state state;
  int32_t encoder;
  int16_t pcm[640];
  uint8_t frames[132];
  int16_t pcm32[2560];
  // Resampler history (32 kHz input for the encoder, 8 kHz for the decoder)
  // followed by scratch space for one call's input.
  int16_t rs_work[HT_RS_DOWN_HIST + 2560];
};

static int32_t rs_dot(int simd, const int16_t* a, const int16_t* b, int n) {
  int i;
  int32_t sum = 0;
  if (simd) return ht_gsm_dot(a, b, n);
  for (i = 0; i < n; ++i) sum += (int32_t)a[i] * b[i];
  return sum;
}

// Taps are scaled so |acc| < 2^31 - 2^14 for any input; rounding cannot wrap.
static int16_t rs_round(int32_t acc) {
  const int32_t v = (acc + 16384) >> 15;
  return (int16_t)(v > 32767 ? 32767 : v < -32768 ? -32768 : v);
}

static void rs_decimate(ht_gsm_codec* c, int samples) {
  int16_t* w = c->rs_work;
  const int simd = c->state.ht_simd;
  int m;
  memcpy(w + HT_RS_DOWN_HIST, c->pcm32, sizeof(int16_t) * samples);
  for (m = 0; m < samples / 4; ++m) {
    c->pcm[m] = rs_round(rs_dot(simd, w + 4 * m + 3, ht_rs_down,
                                HT_RS_DOWN_TAPS));
  }
  memmove(w, w + samples, sizeof(int16_t) * HT_RS_DOWN_HIST);
}

static void rs_interpolate(ht_gsm_codec* c, int samples) {
  int16_t* v = c->rs_work;
  const int simd = c->state.ht_simd;
  int n, p;
  memcpy(v + HT_RS_UP_HIST, c->pcm, sizeof(int16_t) * samples);
  for (n = 0; n < samples; ++n) {
    for (p = 0; p < 4; ++p) {
      c->pcm32[4 * n + p] =
          rs_round(rs_dot(simd, v + n, ht_rs_up[p], HT_RS_UP_TAPS));
    }
  }
  memmove(v, v + samples, sizeof(int16_t) * HT_RS_UP_HIST);
}

int32_t ht_gsm_simd_width(void) { return HT_GSM_SIMD_WIDTH; }
int32_t ht_gsm_storage_bytes(void) { return (int32_t)sizeof(ht_gsm_codec); }

const char* ht_gsm_license(void) {
  return
    "Copyright 1992, 1993, 1994 by Jutta Degener and Carsten Bormann,\n"
    "Technische Universitaet Berlin\n\n"
    "Any use of this software is permitted provided that this notice is not\n"
    "removed and that neither the authors nor the Technische Universitaet Berlin\n"
    "are deemed to have made any representations as to the suitability of this\n"
    "software for any purpose nor are held responsible for any defects of\n"
    "this software.  THERE IS ABSOLUTELY NO WARRANTY FOR THIS SOFTWARE.\n\n"
    "As a matter of courtesy, the authors request to be informed about uses\n"
    "this software has found, about bugs in this software, and about any\n"
    "improvements that may be of general interest.\n\n"
    "Berlin, 28.11.1994\nJutta Degener\nCarsten Bormann\n\n"
    "                                 oOo\n\n"
    "Since the original terms of 15 years ago maybe do not make our\n"
    "intentions completely clear given today's refined usage of the legal\n"
    "terms, we append this additional permission:\n\n"
    "      Permission to use, copy, modify, and distribute this software\n"
    "      for any purpose with or without fee is hereby granted,\n"
    "      provided that this notice is not removed and that neither\n"
    "      the authors nor the Technische Universitaet Berlin are\n"
    "      deemed to have made any representations as to the suitability\n"
    "      of this software for any purpose nor are held responsible\n"
    "      for any defects of this software.  THERE IS ABSOLUTELY NO\n"
    "      WARRANTY FOR THIS SOFTWARE.\n\n"
    "Berkeley/Bremen, 05.04.2009\nJutta Degener\nCarsten Bormann\n";
}

ht_gsm_codec* ht_gsm_create(int32_t encoder, int32_t simd) {
  ht_gsm_codec* codec;
  if ((encoder != 0 && encoder != 1) || (simd != 0 && simd != 1)) return NULL;
  codec = (ht_gsm_codec*)calloc(1, sizeof(*codec));
  if (!codec) return NULL;
  codec->encoder = encoder;
  codec->state.nrp = 40;
  codec->state.ht_simd = simd;
  return codec;
}

void ht_gsm_destroy(ht_gsm_codec* codec) { free(codec); }

void ht_gsm_reset(ht_gsm_codec* codec) {
  if (codec) {
    const int simd = codec->state.ht_simd;
    memset(&codec->state, 0, sizeof(codec->state));
    memset(codec->rs_work, 0, sizeof(codec->rs_work));
    codec->state.nrp = 40;
    codec->state.ht_simd = simd;
  }
}

int16_t* ht_gsm_pcm(ht_gsm_codec* codec) {
  return codec ? codec->pcm : NULL;
}

uint8_t* ht_gsm_frames(ht_gsm_codec* codec) {
  return codec ? codec->frames : NULL;
}

int32_t ht_gsm_encode_frames(ht_gsm_codec* codec, int32_t frames) {
  int i;
  if (!codec || !codec->encoder || frames < 1 || frames > 4) return -1;
  for (i = 0; i < frames; ++i) {
    gsm_encode(&codec->state, codec->pcm + 160 * i, codec->frames + 33 * i);
  }
  return 0;
}

int32_t ht_gsm_decode_frames(ht_gsm_codec* codec, int32_t frames) {
  int i;
  if (!codec || codec->encoder || frames < 1 || frames > 4) return -1;
  for (i = 0; i < frames; ++i) {
    if (gsm_decode(&codec->state, codec->frames + 33 * i,
                   codec->pcm + 160 * i) != 0) return i + 1;
  }
  return 0;
}

int32_t ht_gsm_encode(ht_gsm_codec* codec) {
  return ht_gsm_encode_frames(codec, 4);
}

int16_t* ht_gsm_pcm32(ht_gsm_codec* codec) {
  return codec ? codec->pcm32 : NULL;
}

int32_t ht_gsm_encode_frames_32k(ht_gsm_codec* codec, int32_t frames) {
  if (!codec || !codec->encoder || frames < 1 || frames > 4) return -1;
  rs_decimate(codec, frames * 640);
  return ht_gsm_encode_frames(codec, frames);
}

int32_t ht_gsm_decode_frames_32k(ht_gsm_codec* codec, int32_t frames) {
  const int32_t status = ht_gsm_decode_frames(codec, frames);
  if (status == 0) rs_interpolate(codec, frames * 160);
  return status;
}

int32_t ht_gsm_decode(ht_gsm_codec* codec) {
  return ht_gsm_decode_frames(codec, 4);
}
