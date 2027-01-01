// data2g/front.py: the universal front (#375, docs/universal-front.md). A short
// FSK pattern ahead of every HF burst that names its start, CFO and kind, so
// idle listening scores a few templates instead of every band's preamble and
// every CPM grid. Constants and patterns: generated/front.hpp.
//
// Here: detection (scan's two stages and refine), the floor head's read (front
// and header together, ML over the headers' 2^12 words) and the primed score. The locks a hit leads to
// (floor_lock, light_lock, prime_any) need the front layouts in cpm.
#pragma once

#include <array>
#include <cstdint>
#include <optional>
#include <span>
#include <string_view>
#include <utility>
#include <vector>

#include "cpm/cpm.hpp"
#include "generated/front.hpp"

namespace data2g::front {

enum class Kind { ofdm, floor, mid, narrow };

struct Hit {
    Kind kind;
    int index;           // FAMILY index (ofdm), else 0
    std::int64_t start;  // the front's first sample
    double cfo, score, lam;
    bool tried = false;  // a floor hit whose own copy didn't read: a stream waits for the second
    // The OFDM sync band / LIGHT_GRIDS grid it names, empty if none.
    std::string_view band() const;
    std::string_view light() const;
};
// The sample after an OFDM front: where its burst (lead-in first) starts.
std::int64_t ofdm_end(const Hit& h);

// front.ENABLED: every HF burst has a front; FM's keep their own sync.
bool enabled();
bool is_light(std::string_view grid);  // a LIGHT_GRIDS grid

const cpm::Grid& floor_grid();
// (first row, rows) of a dup burst's second copy in the burst's own rows on `g` (after the head).
std::pair<int, int> floor_copy_rows(const cpm::Grid& g);
// FAMILY index of an OFDM sync band's front (n4 opens with n10's).
int band_front(std::string_view sync_band);
int ofdm_samples();
// Constant-envelope tones (cpm::tones) scaled to `peak`: the burst's own peak, so the front is PEP-equal.
std::vector<double> tones_audio(const cpm::Grid& g, std::span<const std::uint8_t> sym, double peak);
std::span<const std::uint8_t> light_front(std::string_view grid);
// front.tones_ahead: a front to go ahead of a burst, its envelope peak `peak`: a typical burst's peak
// (modem::front_level, cpm::front_level), known before the burst is built (streaming TX, #412).
std::vector<double> tones_ahead(const cpm::Grid& g, std::span<const std::uint8_t> sym, double peak);
int floor_head_samples();
// A stream scans starts this far behind its newest sample.
int front_tail();

// The second stage: the pattern's tone LLRs summed over its rows at a placement.
double lam(const cpm::Grid& g, std::span<const std::uint8_t> pat, std::span<const double> x, std::int64_t s0,
           double cfo);
// cpm.detect's fine stage for known tones `pat`: T / 32, R / 16.
std::pair<std::int64_t, double> refine(const cpm::Grid& g, std::span<const std::uint8_t> pat,
                                       std::span<const double> x, std::int64_t s0, double cfo);
// Every front starting in [lo, hi) (hi < 0: len(x)) over both stages; per template the best within each front's
// length. An OFDM front is refined, a floor one at the coarse placement. x must hold each front whole.
// tracks: optional per-grid CoarseTracks for {&OFDM_GRID, &floor_grid()} (x the stream from sample x0).
// narrow: the 200 Hz head's front instead of the others (a stream scans it narrow_tail() behind its newest sample).
std::vector<Hit> scan(std::span<const double> x, std::int64_t lo = 0, std::int64_t hi = -1,
                      const std::array<const cpm::CoarseTrack*, 2>* tracks = nullptr, std::int64_t x0 = 0,
                      bool narrow = false);

struct FloorHeader {
    int mode = 0;    // FLOOR_MODES index, MODE_CALL or MODE_CONNECT
    int n_data = 0;  // 0..15; the callee hash under MODE_CONNECT, the format under MODE_CALL
    bool dup = false;
    int version = VERSION, reserved = 0;
    int value() const;  // the 12 info bits, MSB first
    static FloorHeader of(int v);
    bool operator==(const FloorHeader&) const = default;
};
// CRC-8 (CRC8_POLY, CRC8_INIT) of `n` bits of v, MSB first.
int crc8(int v, int n = HDR_K);
// The header's FLOOR_HDR_SYMS tones on the floor grid.
std::array<std::uint8_t, FLOOR_HDR_SYMS> floor_header_tones(const FloorHeader& h);
bool known(const FloorHeader& h);  // a header this version sends: not a newer one's version, mode or length
// front.hold_s: how long a head this version doesn't know asks for, seconds from its start (#507); narrow: a 200 Hz one.
std::optional<double> hold_s(const FloorHeader& h, bool narrow = false);
struct HeadRead {
    std::optional<FloorHeader> header;  // the best word's; nullopt if it isn't known()
    double score;                       // its tone LLRs, front and header, summed over the copies
    double margin = 0.0;                // the score less the next word's
    FloorHeader best{};                 // ... known() or not
};
// A floor head at s1, a dup burst's second copy at s2 (then only words that say dup), or both. The caller gates the
// score (FLOOR_LLR, PRIME_THR).
HeadRead read_floor_head(std::span<const double> x, std::optional<std::int64_t> s1, std::optional<std::int64_t> s2,
                         double cfo);

// The 200 Hz head (#508): NARROW, then FloorHeader's word on NARROW_HDR_SYMS symbols of the same NARROW_M tones
// (the sum of the word's set bits' NARROW_GEN rows, mod NARROW_M), sent NARROW_OFFSET_HZ above the grid's tones.
// Every mode under it is reserved.
std::array<std::uint8_t, NARROW_HDR_SYMS> narrow_header_tones(const FloorHeader& h);
std::vector<std::uint8_t> narrow_head_symbols(const FloorHeader& h);
int narrow_head_samples();
int narrow_tail();
struct NarrowRead {
    FloorHeader header;    // the best word's, known() or not
    double score, margin;  // its tone LLRs, front and header; and less the next word's
};
// read_floor_head for a 200 Hz head at s (cfo floor_grid()'s).
NarrowRead read_narrow_head(std::span<const double> x, std::int64_t s, double cfo);
struct NarrowHead {
    FloorHeader header;
    std::int64_t head;  // its first sample
    double cfo;         // the sender's: for a 200 Hz head the hit's, on floor_grid(), less NARROW_OFFSET_HZ
    double score;       // the front's and the header's tone LLRs
};
// front.unknown_head: a FLOOR hit whose head names a mode, length or version this one doesn't know, read by its own copy
// as floor_lock reads a known one, and HOLD_MARGIN ahead of the next word; else nullopt.
std::optional<NarrowHead> unknown_head(std::span<const double> x, const Hit& hit);
// A NARROW hit's head, or nullopt: x doesn't hold it whole, or it reads under NARROW_LLR or NARROW_MARGIN.
// Read as fit_floor_head.
std::optional<NarrowHead> narrow_head(std::span<const double> x, const Hit& hit);

// spec: a FLOOR_MODES name (or connect_hash's CONNECT_GRIDS grid's spec).
FloorHeader floor_header_for(const cpm::Spec& spec, int n_data, bool dup, std::optional<int> connect_hash = {});
// FLOOR then the header (the head); FLOOR_MID then the header (a dup burst's second copy).
std::vector<std::uint8_t> floor_head_symbols(const FloorHeader& h);
std::vector<std::uint8_t> floor_copy_symbols(const FloorHeader& h);

// The best primed score for a floor head starting in [lo, hi] near `cfo` and its FLOOR hit;
// (-inf, nullopt) if no candidate's header is known() and a reply's (a Hand call is none).
std::pair<double, std::optional<Hit>> prime_score(std::span<const double> x, std::int64_t lo, std::int64_t hi,
                                                  double cfo);

// front.fit_floor_head: a floor head near s0 read by its own copy and / or (`both`) the second, at the placement
// given, then, over COARSE_LLR, again where the word's 40 symbols fit best (on the copy that was hit: `own`, the first).
struct HeadFit {
    std::optional<FloorHeader> header;
    double score, margin;
    std::int64_t start;
    double cfo;
};
HeadFit fit_floor_head(std::span<const double> x, std::int64_t s0, double cfo, bool own, bool both);

// A FLOOR or FLOOR_MID hit -> the lock of the burst it heads (cpm::receive reads it), or nullopt (fit_floor_head
// scores under `gate`, leads the next word by less than `margin`, or knows no such header). A FLOOR hit reads copy 1,
// else (x holding copy 2) both as a dup burst's; a mid hit both, or copy 2 alone if the head starts before x. `calls`:
// a Hand call locks too (Lock::call; handcall::receive reads it), else it locks nothing.
std::optional<cpm::Lock> floor_lock(std::span<const double> x, const Hit& hit, double gate = FLOOR_LLR,
                                    double margin = FLOOR_MARGIN, bool calls = false);
// A LIGHT_GRIDS front's burst (it starts after the front): cpm's lock from its first header copy, or with
// copies=2 (x holding the second) from both; nullopt if the header doesn't read.
std::optional<cpm::Lock> light_lock(std::span<const double> x, const Hit& hit, int copies = 1);
// floor_lock's lock for a floor burst whose head starts in [lo, hi] near `cfo`, or nullopt (under PRIME_THR).
std::optional<cpm::Lock> prime_lock(std::span<const double> x, std::int64_t lo, std::int64_t hi, double cfo);
// Samples past an expected window's last start that prime_any reads.
std::int64_t prime_need(std::span<const std::string_view> grids);
// The expected reply's primed lock over [lo, hi] (transmission starts) in any of `grids`: the floor head
// (prime_lock) for the floor grids, cpm::prime_lock over a LIGHT_GRIDS grid's own copies after its front.
std::optional<cpm::Lock> prime_any(std::span<const double> x, std::int64_t lo, std::int64_t hi, double cfo,
                                   std::span<const std::string_view> grids);

}  // namespace data2g::front
