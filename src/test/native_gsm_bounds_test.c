#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "..\native\echolink_gsm.h"

static uint32_t seed = 1234567;
static uint32_t random_value(void) {
  seed ^= seed << 13;
  seed ^= seed >> 17;
  seed ^= seed << 5;
  return seed;
}

int main(void) {
  ht_gsm_codec* scalar = ht_gsm_create(1, 0);
  ht_gsm_codec* simd = ht_gsm_create(1, 1);
  ht_gsm_codec* decoder = ht_gsm_create(0, 0);
  int packet, sample, frame;
  assert(scalar && simd && decoder);
  assert(!ht_gsm_create(2, 0));
  assert(!ht_gsm_create(0, 2));
  assert(ht_gsm_encode(NULL) == -1);
  assert(ht_gsm_decode(NULL) == -1);
  assert(ht_gsm_encode(decoder) == -1);
  assert(ht_gsm_decode(scalar) == -1);
  assert(ht_gsm_encode_frames(scalar, 0) == -1);
  assert(ht_gsm_encode_frames(scalar, 5) == -1);
  assert(ht_gsm_decode_frames(decoder, 0) == -1);
  assert(ht_gsm_decode_frames(decoder, 5) == -1);
  assert(ht_gsm_encode_frames(decoder, 1) == -1);
  assert(ht_gsm_decode_frames(scalar, 1) == -1);
  for (packet = 0; packet < 2000; ++packet) {
    for (sample = 0; sample < 640; ++sample) {
      int16_t value = (int16_t)random_value();
      if (packet % 8 == 0) value = 0;
      if (packet % 8 == 1) value = INT16_MIN;
      if (packet % 8 == 2) value = INT16_MAX;
      ht_gsm_pcm(scalar)[sample] = ht_gsm_pcm(simd)[sample] = value;
    }
    assert(ht_gsm_encode(scalar) == 0);
    assert(ht_gsm_encode(simd) == 0);
    assert(memcmp(ht_gsm_frames(scalar), ht_gsm_frames(simd), 132) == 0);
    for (sample = 0; sample < 132; ++sample)
      ht_gsm_frames(decoder)[sample] = (uint8_t)random_value();
    for (frame = 0; frame < 4; ++frame)
      ht_gsm_frames(decoder)[33 * frame] =
          (ht_gsm_frames(decoder)[33 * frame] & 15) | 0xd0;
    assert(ht_gsm_decode(decoder) == 0);
    if (packet % 97 == 0) {
      ht_gsm_reset(scalar);
      ht_gsm_reset(simd);
      ht_gsm_reset(decoder);
    }
  }
  for (frame = 0; frame < 4; ++frame) {
    memcpy(ht_gsm_frames(decoder), ht_gsm_frames(scalar), 132);
    ht_gsm_frames(decoder)[frame * 33] = 0;
    assert(ht_gsm_decode(decoder) == frame + 1);
  }

  /* Fused 32 kHz FIR paths: argument checks and scalar/SIMD equality on
     worst-case (alternating full-scale) and random input. */
  {
    ht_gsm_codec* dec_simd = ht_gsm_create(0, 1);
    int packet, i;
    assert(ht_gsm_pcm32(NULL) == NULL);
    assert(ht_gsm_encode_frames_32k(NULL, 1) == -1);
    assert(ht_gsm_encode_frames_32k(scalar, 0) == -1);
    assert(ht_gsm_encode_frames_32k(scalar, 5) == -1);
    assert(ht_gsm_encode_frames_32k(decoder, 1) == -1);
    assert(ht_gsm_decode_frames_32k(decoder, 5) == -1);
    assert(ht_gsm_decode_frames_32k(scalar, 1) == -1);
    ht_gsm_reset(scalar);
    ht_gsm_reset(simd);
    ht_gsm_reset(decoder);
    for (packet = 0; packet < 32; ++packet) {
      for (i = 0; i < 2560; ++i) {
        int16_t value;
        switch (packet % 4) {
          case 0: value = (i & 1) ? 32767 : -32768; break;
          case 1: value = ((i >> 1) & 1) ? 32767 : -32768; break;
          case 2: value = (int16_t)random_value(); break;
          default: value = (i % 7 < 3) ? -32768 : 32767; break;
        }
        ht_gsm_pcm32(scalar)[i] = ht_gsm_pcm32(simd)[i] = value;
      }
      assert(ht_gsm_encode_frames_32k(scalar, 4) == 0);
      assert(ht_gsm_encode_frames_32k(simd, 4) == 0);
      assert(memcmp(ht_gsm_frames(scalar), ht_gsm_frames(simd), 132) == 0);
      for (i = 0; i < 132; ++i) {
        ht_gsm_frames(decoder)[i] = ht_gsm_frames(dec_simd)[i] =
            (packet & 1) ? ht_gsm_frames(scalar)[i] : (uint8_t)random_value();
      }
      for (frame = 0; frame < 4; ++frame) {
        ht_gsm_frames(decoder)[33 * frame] = ht_gsm_frames(dec_simd)[33 * frame] =
            (ht_gsm_frames(decoder)[33 * frame] & 15) | 0xd0;
      }
      assert(ht_gsm_decode_frames_32k(decoder, 4) == 0);
      assert(ht_gsm_decode_frames_32k(dec_simd, 4) == 0);
      assert(memcmp(ht_gsm_pcm32(decoder), ht_gsm_pcm32(dec_simd),
                    2560 * sizeof(int16_t)) == 0);
    }
    ht_gsm_frames(decoder)[0] = 0;
    assert(ht_gsm_decode_frames_32k(decoder, 1) == 1);
    ht_gsm_destroy(dec_simd);
  }
  ht_gsm_destroy(scalar);
  ht_gsm_destroy(simd);
  ht_gsm_destroy(decoder);
  puts("GSM malformed packets and scalar/SIMD extremes passed");
  return 0;
}
