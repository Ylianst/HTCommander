#include <cmath>
#include <limits>

constexpr int64_t c_msPerSecond = 1000;

template <typename SecondsT>
inline int64_t ConvertSecondsToMs(SecondsT seconds) {
  const long double milliseconds = static_cast<long double>(seconds) * c_msPerSecond;
  if (!std::isfinite(milliseconds) ||
      milliseconds >= static_cast<long double>((std::numeric_limits<int64_t>::max)()) ||
      milliseconds < static_cast<long double>((std::numeric_limits<int64_t>::min)()))
    return 0;
  return static_cast<int64_t>(milliseconds);
}

template <typename MsT>
inline double ConvertMsToSeconds(MsT ms) {
  return static_cast<double>(ms) / c_msPerSecond;
}
