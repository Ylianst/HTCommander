// data2g/handcall.py: the Hand call, the burst that opens a show of hands (#504, docs/arq.md §9). A floor head
// naming front::MODE_CALL, then 63 payload bits + CRC-16 (polar K = 79) on c16r25's tones; front::floor_lock finds
// it. The payload's layout, the forms and their reach: handcall.py. Python is normative; tests/test_handcall.py
// checks parity.
#pragma once

#include <cstdint>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>

#include "cpm/cpm.hpp"

namespace data2g::handcall {

inline constexpr std::string_view NAME = "hand-call";  // its lock's spec, its burst's submode
inline constexpr double DELAY_STEP_S = 0.5, DELAY_MIN_S = 1.0, DELAY_MAX_S = 15.5;
inline constexpr int MAX_CHANNELS = 40, MAX_WIDE = 20, CLIENT_MAX = 0xFFFF;

const cpm::Spec& spec();  // handcall.SPEC: what a lock names

struct Form {
    int format;  // front::CALL_SYMS' index, the header's n_data
    bool dup;    // the second head
};
std::optional<Form> form(std::string_view name);  // FAST, NORMAL, DUP (handcall.FORMS)

std::uint32_t pack_call(std::string_view call);          // throws std::invalid_argument
std::optional<std::string> unpack_call(std::uint32_t n);  // "#" and the hash in hex for a call that isn't standard

struct Call {
    std::string call;
    int tag;
    double delay_s;
    int channels, client;
    bool wide = false;  // `channels` are WIDE ones (sent as MAX_CHANNELS + n)
};
// The delay to the nearest DELAY_STEP_S. Throws std::invalid_argument for anything out of range.
std::uint64_t pack(std::string_view call, int tag, double delay_s, int channels, int client, bool wide = false);
std::optional<Call> unpack(std::uint64_t p);  // nullopt: no sender packs them

// The burst for the sound card, filtered for bandwidth cap code `cap`; envelope peak 1.
std::vector<double> tx_audio(std::uint64_t payload, const Form& f, int cap = 0);

struct Received {
    std::uint64_t payload;
    double snr_est;
};
// front::floor_lock's lock on a call, the burst whole in x; nullopt: no list path passes the CRC.
std::optional<Received> receive(std::span<const double> x, const cpm::Lock& lock);

}  // namespace data2g::handcall
