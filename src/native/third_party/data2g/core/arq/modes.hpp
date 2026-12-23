// data2g/arq/modes.py: every mode the ARQ can use, the frozen OFDM ladder
// (config::SUBMODES) then the CPM data modes (tables::CPM_SPECS), with what
// differs by family.
#pragma once

#include <span>
#include <string>
#include <string_view>
#include <vector>

#include "generated/config.hpp"
#include "tables/tables.hpp"

namespace data2g::arq {

struct Mode {
    std::string_view name, band;  // band: an OFDM band or a CPM grid
    const config::Submode* ofdm = nullptr;
    const tables::CpmSpec* cpm = nullptr;
    bool is_cpm() const { return cpm != nullptr; }
};

std::span<const Mode> modes();  // MODES' order
const Mode* mode(std::string_view name);  // nullptr: no such mode
const Mode& mode_at(std::string_view name);  // throws std::out_of_range

// front: an OFDM burst carries the universal front (front.hpp), as it does but in a CAP_NOFRONT session.
double burst_seconds(const Mode& m, int n_cw, bool dup = false, bool front = true);
int payload_bytes(const Mode& m);
int ctl_payload_bytes(const Mode& m);  // its control codeword's (CPM: the grid's short one)
int max_ctl(const Mode& m);
int min_cw(const Mode& m, bool data);
int rv_cycle(const Mode& m);
double mother_blocks(const Mode& m);  // buffer_len / soft_len, for HARQ slice MI

// Bandwidth: a cap code (a session's, KISS's) and what each mode occupies.
int cap_hz(int cap);  // CAP_HZ; throws for an unknown cap
std::string bw_name(int cap);  // BW_NAME, VARA's name for it (500, 1200, 2300); throws for an unknown cap
double width_hz(const Mode& m);
bool selectable(const Mode& m);  // modes.py SELECTABLE: the ARQ may choose it and name it on air
std::vector<const Mode*> allowed(int cap);  // within the cap, MODES' order (policy.py allowed)

// The recommendation code (the core word's 6-bit recommend): flat table 0..62
// (modes.py RECOMMEND_TABLE), ordered on HF to maximize nods' +-2 step.
inline constexpr int REC_EXT = 63;  // sentinel: read extended mode code from T_REC_EXT TLV
int encode(std::string_view submode);  // throws for an unknown mode
const Mode* decode(int rec);           // nullptr: no such mode

}  // namespace data2g::arq
