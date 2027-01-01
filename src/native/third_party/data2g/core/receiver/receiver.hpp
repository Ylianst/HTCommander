// data2g/receiver.py: the live receive front end. Receiver: feed() audio
// at FS as it arrives, get events back: a burst's header as it is found
// (preamble search over the StreamDetectors' statistics, a CPM early lock,
// or the header copy of a burst whose head faded), BUSY while it arrives,
// then the whole burst's receive. feed_deferred() leaves each receive as a
// DecodeRequest, so arq::Engine can run decode() on its worker. Also the
// offline search (search_span, receive_any). NoiseProfile is
// noise_profile.hpp.
//
// Positions in events are stream sample indices (samples fed since reset).
#pragma once

#include <cstdint>
#include <deque>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string_view>
#include <variant>
#include <vector>

#include "audio/filters.hpp"
#include "cpm/cpm.hpp"
#include "front/front.hpp"
#include "hand/handcall.hpp"
#include "modem/modem.hpp"
#include "waveform/sync.hpp"

namespace data2g::receiver {

inline constexpr double SILENCE_RMS = 1e-4;  // -80 dBFS: digital silence, no search

// Samples holding a whole preamble and header (every copy) of any of these.
std::int64_t search_span(std::span<const std::string_view> bands, std::span<const std::string_view> cpm_grids = {});

// What a burst's receive gives: OFDM up to soft bits, or CPM's soft bits.
using Rx = std::variant<modem::Received, cpm::Received>;

// receiver.receive_any: one burst starting within `lead` samples of y's start,
// OFDM first; nullopt if none. cpm_grids nullopt: every grid. Under the universal front
// (front::enabled()): the fronts found, earliest first; band_search: then a CAP_NOFRONT session's
// OFDM burst without its front (the band's preamble and header search, then the header copy).
std::optional<Rx> receive_any(std::span<const double> y, std::int64_t lead = 0,
                              std::optional<std::vector<std::string_view>> cpm_grids = std::nullopt,
                              bool band_search = false);

// A burst being received: find_burst's / find_copy's lock or a CPM early
// lock. A CPM lock's header_end stays the buffer index it was found at (as
// Python's dict(p, start=..., end=...) leaves it).
struct Pending {
    std::variant<modem::Lock, cpm::Lock> lock;

    bool is_cpm() const { return lock.index() == 1; }
    const modem::Lock& ofdm() const { return std::get<0>(lock); }
    const cpm::Lock& cpm() const { return std::get<1>(lock); }
    std::int64_t start() const;
    std::int64_t end() const;
    double score() const;
    double cfo() const;
    int n_cw() const;  // CPM: slots, control included
    bool dup() const { return is_cpm() && cpm().dup; }  // a CPM burst's control twice
    bool copy() const { return !is_cpm() && ofdm().copy.has_value(); }
    std::optional<int> connect_hash() const { return is_cpm() ? cpm().connect_hash : ofdm().connect_hash; }
    std::optional<int> call() const { return is_cpm() ? cpm().call : std::nullopt; }  // a Hand call: its format
    // a universal front's lock: its transmission's first sample (front.hpp)
    std::optional<std::int64_t> head() const { return is_cpm() ? cpm().head : ofdm().head; }
    void shift(std::int64_t d);  // every position (but a CPM header_end) by d
};

struct HeaderEvent {
    Pending header;
    std::int64_t stream_end = 0;  // the stream index of the audio fed so far (the caller's now)
};
struct BurstEvent {
    Pending header;
    std::optional<Rx> rx;  // nullopt: lost (or a Hand call)
    std::vector<double> audio;  // the segment received
    double receive_ms = 0;      // wall time modem::receive took (sync check, header, channel estimate), for the log
    std::optional<handcall::Received> call{};  // header.call()'s: what it read, nullopt: lost
};
// Decoding while the burst arrives (receiver.Receiver._partial): a pending OFDM burst's frames so far
// (modem::receive's partial), with codeword groups newly complete (modem::ready_slots). Its BurstEvent follows.
struct PartialEvent {
    Pending header;
    modem::Received rx;
};
using Event = std::variant<HeaderEvent, BurstEvent, PartialEvent>;

// A pending OFDM burst's audio so far, a window's frames (config::SPREAD_WINDOW) more of it than the last: what
// the receiver hands a decode step for a PartialEvent (in line from feed(); feed_deferred() hands it back).
struct PartialRequest {
    Pending header;           // stream indices
    std::vector<double> seg;  // the audio from the burst's start
    std::int64_t at = 0;      // seg[0]'s stream index
    std::int64_t head = 0;    // the preamble and header lie in seg[:head]
    int ready_before = 0;     // slots ready at the last look (feed() reports only a gain)
};
// modem::receive's partial on req; nullopt: no whole frame yet, or no sync.
std::optional<modem::Received> receive_partial(const PartialRequest& req, const modem::Accept& accept);

// A complete burst's audio and how to receive it: what the receiver hands
// to a decode step (in line from feed(); feed_deferred() hands it back for
// arq::Engine to decode on its worker). Nothing the receiver does after a
// burst reads its rx (supersede and trim read only the audio), so decode()
// can run elsewhere and its BurstEvent be posted later, ordered by
// header.start().
struct DecodeRequest {
    Pending header;              // stream indices
    std::vector<double> seg;     // the audio
    std::int64_t at = 0;         // seg[0]'s stream index
    std::int64_t head = 0;       // OFDM, no copy: the preamble and header lie in seg[:head]
    std::int64_t audio_lo = 0, audio_hi = 0;  // the event's audio: seg[audio_lo:audio_hi]
    std::shared_ptr<cpm::Stream> stream;      // CPM, streamed: its receive is stream->finish()
};
BurstEvent decode(DecodeRequest req, const modem::Accept& accept);

// A pending CPM lock's audio since the last, for its stream (cpm::Stream): the
// work a decode step does while the burst arrives, in order before the
// burst's DecodeRequest. Empty audio: the stream was just made.
struct StreamFeed {
    std::shared_ptr<cpm::Stream> stream;
    std::vector<double> audio;
};
void run(StreamFeed& f);

// The streaming receiver: feed() audio at FS as it arrives, get events
// back, in order: a HeaderEvent as a burst starts, then its BurstEvent.
// busy(): a burst is arriving (our own replies wait for it);
// channel_busy(): the host's BUSY (the pending burst's pilots or in-band
// energy say it is really there).
class Receiver {
public:
    static constexpr int HOP = config::FS / 4;
    static constexpr int MARGIN = 320;  // audio kept either side of an OFDM burst's span (receiver.Receiver.MARGIN)
    static constexpr double ON_AIR_DB = 3.0;
    // receiver.Receiver.SENSE_GATE_DB / FLOOR_MIN_BLOCKS: under the universal front sense_on_air feeds the band
    // detectors only while the block power over PRESENCE_S stands this far over the floor (sense_gate)
    static constexpr double SENSE_GATE_DB = 0.4;
    static constexpr double GATE_CORE_HZ[2] = {1250.0, 1750.0};  // ... or this band's CORE_GATE_DB over its floor
    static constexpr double CORE_GATE_DB = 0.85;
    static constexpr std::size_t FLOOR_MIN_BLOCKS = 50;
    static constexpr std::size_t FLOOR_BLOCKS = 1200;
    static constexpr int REVISIT = 2 * HOP;
    static constexpr int CPM_TAIL = config::FS / 20;  // kept before a CPM burst's end (receiver.Receiver.CPM_TAIL)
    static constexpr double SUPERSEDE_MARGIN = 0.05;
    static constexpr double SUSPECT_SCORE = 0.36;
    static constexpr double PRESENCE_S = 1.75;
    static constexpr double CPM_PRESENCE_S = 3.0;
    // receiver.Receiver.SENSE_BLIND_S: audio after a reset before a presence reading can say "none"
    // (cpm::PRESENCE_MIN_S, the longest one needs); blind_ holds data2g_on_air until then.
    static constexpr double SENSE_BLIND_S = 1.0;
    // receiver.Receiver.REOPEN_BACK: how far behind the newest audio sense_on_air's detectors may be before they skip
    static constexpr std::int64_t REOPEN_BACK = 2 * HOP;
    // receiver.Receiver.RELEASE_S: a suspect OFDM lock (a header copy under COPY_COMMIT_SCORE) whose pilots have been measurably absent this long in
    // a row (pilot checks, one a HOP) is let go: reported lost, the search goes on past it.
    // 0: never. A member so a study can set it (scripts/false_lock_study.py).
    double release_s = 3.0;
    // PartialRequests (decoding while the burst arrives): config::DECODE_EARLY, with interleaving windows
    // (config::SPREAD_WINDOW). A member so a bench can compare without them.
    bool decode_early = config::DECODE_EARLY;
    // Read data2g_on_air (arq::Engine turns it on; offline searches leave it off).
    bool sense = false;
    bool calls = false;  // lock on Hand calls (hand/handcall.hpp; arq::Engine turns it on)
    // Under the universal front (front::enabled()): the band searches too (a CAP_NOFRONT session; the engine sets it).
    bool band_search = false;

    explicit Receiver(modem::Accept accept, std::vector<std::string_view> cpm_grids = {}, bool blank = true);

    std::vector<Event> feed(std::span<const double> x);
    // feed() with each burst to decode left as its DecodeRequest, in order.
    using Item = std::variant<HeaderEvent, BurstEvent, DecodeRequest, StreamFeed, PartialRequest>;
    std::vector<Item> feed_deferred(std::span<const double> x);
    // Stream CPM locks (cpm::Stream: refine and data slots' passes while the burst arrives); `pass`
    // (arq::cpm_pass's, the engine's) may be empty: refine alone. Off by default (as Python's receiver).
    void stream_cpm(cpm::PassFn pass) {
        stream_on_ = true;
        stream_pass_ = std::move(pass);
    }
    void reset();
    // The expected slot (receiver.Receiver.expect, docs/arq.md §3a): a burst of one of these CPM grids should
    // start between stream indices lo and hi, its CFO near cfo; one grid per search hop, in order, looked at
    // once (cpm::prime_lock) when the audio holds every second header copy of a start there and nothing has
    // locked. The window's audio is kept until the last is looked at.
    void expect(std::vector<std::string_view> grids, std::int64_t lo, std::int64_t hi, double cfo);
    // Heads heard since the last call whose mode or version this one doesn't know (receiver.py take_unknown): `left`
    // samples past the audio fed is how long the hold it states still runs (0: none, or over).
    struct Unknown {
        front::FloorHeader header;
        bool narrow;
        std::int64_t left;
    };
    std::vector<Unknown> take_unknown() { return std::exchange(unknown_, {}); }
    // The latest 200 Hz head read (#508), head a stream index.
    const std::optional<front::NarrowHead>& narrow_head() const { return narrow_head_; }
    std::size_t n_expected() const { return expected_ ? expected_->grids.size() : 0; }  // grids still queued
    // Forget the pending burst: its header was no burst's (a CW ID keyed over its preamble, arq::Engine)
    void drop() {
        last_start_ = pending_->start();
        pending_.reset();
        stream_.reset();
        pilots_ok_ = confirmed_ = false;
        dark_ = 0;
        looked_ = false;
    }

    bool busy() const { return pending_.has_value(); }
    bool channel_busy() const { return hold_to_ > stream_end() || (pending_ ? (pilots_ok_ || on_air()) : present_); }
    bool data2g_on_air() const { return pending_.has_value() || present_ || blind_; }
    void clear_presence() { present_ = blind_ = false; }
    bool on_air() const;
    const std::optional<Pending>& pending() const { return pending_; }
    // The (blanked) audio fed so far: its end's stream index, and n samples from stream index
    // `from` (empty unless all of them are still held).
    std::int64_t stream_end() const { return off_ + len(); }
    std::span<const double> audio(std::int64_t from, std::int64_t n) const {
        if (from < off_ || n < 0 || from + n > stream_end()) return {};
        return std::span<const double>(buf_).subspan(static_cast<std::size_t>(from - off_), static_cast<std::size_t>(n));
    }
    const modem::Accept& accept() const { return accept_; }
    std::int64_t n_blanked() const { return blanker_ ? blanker_->n_blanked : 0; }

private:
    struct Detector {
        std::string_view band;
        waveform::StreamDetector d;
        modem::FoldTrack copy_fold;      // find_copy's, kept running
        modem::FoldTrack presence_fold;  // data2g_on_air's, kept running (non-SC bands)
        // a scattered-pilot copy band's: find_copy's coherent comb outputs kept for the stream, and their folds
        std::optional<modem::CombStream> comb;
        modem::FoldTrack comb_fold;
        modem::FoldTrack comb_presence_fold;
    };
    struct SenseComb {  // sense-only scattered-pilot bands (n10, n4): fed only when sense=true
        std::string_view band;
        modem::CombStream comb;
        modem::FoldTrack presence_fold;
    };
    struct Stats {  // per band, the statistic for buf[w0:]'s starts
        std::vector<Mat<double>> mats;
        std::vector<modem::BandStat> v;
    };

    void check_pilots();
    void sense_on_air();
    bool sense_gate() const;
    void gate_core_push();  // the block just summed: its GATE_CORE_HZ power into gate_core_
    void partial(std::vector<Item>& out, const Pending& p);
    void trim(std::int64_t n);
    Stats stats(std::int64_t w0 = 0);
    void searched();
    bool supersede(std::vector<Item>& out, bool whole = false);
    bool release(std::vector<Item>& out);
    bool unconfirmed(std::vector<Item>& out);
    std::optional<modem::Lock> find_copy();  // (extends the detectors' pair products)
    std::optional<cpm::Lock> find_cpm();
    // under the universal front: a waiting hit's lock, buffer indices; before (stream index): only hits starting
    // before it (supersede: a later burst's stays waiting)
    void find_narrow();
    std::optional<Pending> find_front(std::optional<std::int64_t> before = std::nullopt);
    std::optional<cpm::Lock> primed();  // expect()'s lock in its next grid, buffer indices, once its window is complete
    std::int64_t decided(std::string_view key) const;
    std::int64_t decided_mid(const cpm::Grid& g) const;
    std::int64_t len() const { return static_cast<std::int64_t>(buf_.size()); }

    modem::Accept accept_;
    std::vector<std::string_view> bands_;
    std::vector<const cpm::Grid*> grids_;
    std::int64_t min_search_, min_scan_, keep_, hold_;
    std::vector<Detector> detectors_;
    std::vector<SenseComb> sense_combs_;
    std::optional<audio::Blanker> blanker_;

    std::vector<double> buf_;
    std::int64_t off_ = 0;  // stream index of buf_[0]
    std::optional<Pending> pending_;
    bool stream_on_ = false;
    cpm::PassFn stream_pass_;
    std::shared_ptr<cpm::Stream> stream_;  // the pending CPM lock's
    struct Inc {  // partial(): the pending burst's start, the stream index fed at its last look, slots ready then
        std::int64_t start, fed;
        int ready;
    };
    std::optional<Inc> inc_;
    bool pilots_ok_ = false, confirmed_ = false;
    int dark_ = 0;  // the pending lock's latest pilot checks in a row with its pilots measurably absent
    bool looked_ = false;  // the pending CPM lock's second look is done (unconfirmed)
    std::deque<double> powers_;  // in-band power of 0.1 s blocks
    std::deque<double> gate_powers_;  // the same, kept across resets (sense_gate: the floor before our own burst)
    std::deque<double> gate_core_;    // ... and their GATE_CORE_HZ band's
    std::vector<double> blk_;  // the block being summed's audio (its GATE_CORE_HZ power, gate_core_)
    double ps_ = 0.0;
    int pn_ = 0;
    std::int64_t fresh_ = HOP, last_start_ = -1;
    bool present_ = false;      // data2g_on_air's latest reading with nothing locked
    bool blind_ = false;        // receiver.Receiver._blind: data2g_on_air held after a reset until SENSE_BLIND_S is in
    std::int64_t heard_to_ = 0; // stream index where the last burst handled ended (sense_on_air reads past it)
    std::map<std::string_view, std::int64_t> decided_;
    std::map<std::string_view, std::int64_t> decided_mid_;  // per CPM grid, its mid block's (Python's "<grid>/mid")
    std::map<std::string_view, cpm::CoarseTrack> coarse_;  // per CPM grid, its search rows (find_cpm)
    // CPM fronts whose first header copy fell short (cpm::find's candidates,
    // stream indices): read again with both copies once the second is in
    struct CpmWait {
        const cpm::Grid* g;
        cpm::Lock cand;
        std::int64_t first;  // its earliest tile start: kept until read
    };
    std::vector<CpmWait> cpm_wait_;
    struct Expected {
        std::vector<const cpm::Grid*> grids;
        std::int64_t lo, hi;
        double cfo;
    };
    std::optional<Expected> expected_;
    // the universal front: starts before this stream index have been scanned, and the hits waiting for their
    // header (stream indices)
    std::int64_t front_lo_ = 0;
    std::vector<front::Hit> front_wait_;
    // ... and the 200 Hz head's (front::NARROW), its own scan
    std::int64_t narrow_lo_ = 0;
    std::vector<front::Hit> narrow_wait_;
    std::optional<front::NarrowHead> narrow_head_;
    // a head this version doesn't know (r.head a buffer index): BUSY for the time it states, from its start (#507)
    void hear_unknown(const front::NarrowHead& r, bool narrow);
    std::vector<Unknown> unknown_;
    std::optional<std::int64_t> unknown_at_;  // the latest one's head, a stream index
    std::int64_t hold_to_ = 0;                // the stream index the latest hold ends at
    std::optional<std::array<cpm::CoarseTrack, 2>> front_coarse_;  // OFDM_GRID, floor_grid() search rows (find_front)
};

// receiver.ReplySlot: where my peer's next burst should start (past my burst's end: the median of the last
// GAPS heard) and its CFO (its last burst's).
class ReplySlot {
public:
    static constexpr double TOL_S = 0.15;
    static constexpr std::size_t GAPS = 8;
    static constexpr double MAX_GAP_S = 3.0;
    static constexpr double NOD_HALF_S = 0.6;  // nod_window either side of the median
    void heard(std::optional<double> gap_s, std::optional<double> cfo);
    // (earliest, latest) start of the reply to my burst that ended at tx_end; nullopt before anything was learned
    std::optional<std::pair<double, double>> window(double tx_end) const;
    // window() for a nod (receiver.ReplySlot.nod_window): NOD_HALF_S either side of the median (a
    // station's TX lag can vary by a second; a nod has no blind fallback)
    std::optional<std::pair<double, double>> nod_window(double tx_end) const;
    std::optional<double> cfo;
    // the peer may hold its reply to my last burst this long by design (receiver.ReplySlot.late)
    double late = 0.0;

private:
    double median() const;  // of gaps_, not empty (np.median)
    std::deque<double> gaps_;
};


}  // namespace data2g::receiver
