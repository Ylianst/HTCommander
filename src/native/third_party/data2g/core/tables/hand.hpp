// The Hand burst's frozen random bits, compiled in: generated/hand.cpp.
#pragma once

#include <cstdint>
#include <span>

namespace data2g::tables {

extern const std::span<const std::uint8_t> HAND_INTERLEAVER;  // hand.interleaver(): sent[j] = coded[perm[j]]; rx inverts it, llr[perm[j]] = l[j]
extern const std::span<const std::uint8_t> HAND_SYNC;         // hand.SYNC, the Costas order-6 tones
extern const std::span<const std::uint16_t> HAND_CALL_INTERLEAVER;  // handcall.interleaver(0), as HAND_INTERLEAVER

}  // namespace data2g::tables
