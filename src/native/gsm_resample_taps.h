// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
// Generated: 96-tap Kaiser (beta 7) windowed-sinc low-pass, fc 3.6 kHz at
// 32 kHz, Q15. Keep in sync with lib/gsm/gsm_resample_taps.dart.
#ifndef HT_GSM_RESAMPLE_TAPS_H
#define HT_GSM_RESAMPLE_TAPS_H
#include <stdint.h>

#define HT_RS_DOWN_TAPS 96
#define HT_RS_UP_TAPS 24

// 32 kHz -> 8 kHz decimator (symmetric; DC gain exactly 32768).
static const int16_t ht_rs_down[HT_RS_DOWN_TAPS] = {
  1, 2, 2, 0, -4, -8, -9, -4, 6, 17, 24, 18,
  -1, -28, -48, -47, -18, 32, 80, 98, 64, -16, -110, -169,
  -150, -42, 118, 254, 284, 165, -74, -332, -472, -388, -70, 369,
  720, 769, 403, -300, -1066, -1499, -1232, -88, 1813, 4055, 6047, 7218,
  7218, 6047, 4055, 1813, -88, -1232, -1499, -1066, -300, 403, 769, 720,
  369, -70, -388, -472, -332, -74, 165, 284, 254, 118, -42, -150,
  -169, -110, -16, 64, 98, 80, 32, -18, -47, -48, -28, -1,
  18, 24, 17, 6, -4, -9, -8, -4, 0, 2, 2, 1,
};

// 8 kHz -> 32 kHz polyphase interpolator, oldest-to-newest tap order per
// output phase (each phase has DC gain exactly 32768).
static const int16_t ht_rs_up[4][HT_RS_UP_TAPS] = {
  {
    1, -18, 72, -189, 391, -677, 1015, -1328, 1476, -1200, -354, 28871,
    7251, -4264, 2880, -1888, 1137, -600, 258, -72, -5, 22, -15, 4,
  },
  {
    8, -35, 95, -193, 321, -440, 472, -295, -278, 1613, -4930, 24188,
    16221, -5997, 3075, -1552, 662, -168, -62, 129, -112, 69, -31, 8,
  },
  {
    8, -31, 69, -112, 129, -62, -168, 662, -1552, 3075, -5997, 16221,
    24188, -4930, 1613, -278, -295, 472, -440, 321, -193, 95, -35, 8,
  },
  {
    4, -15, 22, -5, -72, 258, -600, 1137, -1888, 2880, -4264, 7251,
    28871, -354, -1200, 1476, -1328, 1015, -677, 391, -189, 72, -18, 1,
  },
};

#endif
