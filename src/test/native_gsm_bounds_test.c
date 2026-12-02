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
  ht_gsm_destroy(scalar);
  ht_gsm_destroy(simd);
  ht_gsm_destroy(decoder);
  puts("GSM malformed packets and scalar/SIMD extremes passed");
  return 0;
}
