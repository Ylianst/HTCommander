#include "receiver/receiver.hpp"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdlib>
#include <stdexcept>
#include <string>
#include <string_view>

#include "dsp/dsp.hpp"
#include "dsp/fft.hpp"
#include "front/front.hpp"
#include "util/pool.hpp"
#include "waveform/dsp.hpp"

namespace data2g::receiver {

using std::int64_t;

namespace {

const cpm::Grid& grid_named(std::string_view name) {
    const auto* g = cpm::grid(name);
    if (!g) throw std::out_of_range("no CPM grid " + std::string(name));
    return *g;
}

int64_t grid_span(const cpm::Grid& g) {
    const auto lay = cpm::layout(g, cpm::stream_symbols(g, 0, false));
    return static_cast<int64_t>(lay.hdr_rows[0].back() + 2) * g.T;
}

double mean(std::span<const double> v) { return dsp::pairwise_sum(v) / static_cast<double>(v.size()); }

}  // namespace

int64_t search_span(std::span<const std::string_view> bands, std::span<const std::string_view> cpm_grids) {
    int64_t n = 0;
    for (const auto b : bands) n = std::max<int64_t>(n, modem::head_samples(b));
    if (front::enabled())  // a front and what reads it: the band's head, or the floor head
        return std::max<int64_t>(n + front::ofdm_samples() + config::LEADIN_SAMPLES,
                                 cpm_grids.empty() ? 0 : front::floor_head_samples() + front::front_tail());
    for (const auto g : cpm_grids) n = std::max(n, grid_span(grid_named(g)));
    return n;
}

namespace {

// receiver._ofdm_search: receive_any's OFDM paths alone over `bands` (empty: all; as their sync bands), starts
// within `lead`: the preamble and header search over the head, then the header copy (a suspect header stands).
std::optional<Rx> ofdm_search(std::span<const double> y, int64_t lead, std::vector<std::string_view> bands = {}) {
    if (bands.empty())
        for (const auto& b : config::BANDS) bands.push_back(b.name);
    std::vector<std::string_view> sync;
    for (const auto b : bands) {
        const auto sb = config::band(b).sync_band;
        if (std::find(sync.begin(), sync.end(), sb) == sync.end()) sync.push_back(sb);
    }
    const auto len = static_cast<int64_t>(y.size());
    int64_t hs = 0;
    for (const auto b : sync) hs = std::max<int64_t>(hs, modem::head_samples(b));
    std::optional<modem::Received> r;
    try {
        r = modem::receive(y, sync, nullptr, std::min(lead + hs, len));
        if (r->score >= Receiver::SUSPECT_SCORE) return Rx(std::move(*r));
    } catch (const modem::SyncError&) {
        r.reset();
    }
    if (!r) {
        std::optional<modem::Lock> best;
        for (const auto b : sync) {
            if (std::find(config::HEADER_COPY_BANDS.begin(), config::HEADER_COPY_BANDS.end(), b) ==
                config::HEADER_COPY_BANDS.end())
                continue;
            const auto c = modem::find_copy(y, b);
            if (c && c->start <= lead && c->end <= len && (!best || c->score > best->score)) best = c;
        }
        if (best) {
            try {
                return Rx(modem::receive(y, {}, nullptr, std::nullopt, &*best));
            } catch (const modem::SyncError&) {
            }
        }
    }
    if (r) return Rx(std::move(*r));
    return std::nullopt;
}

bool in(std::span<const std::string_view> v, std::string_view s) { return std::find(v.begin(), v.end(), s) != v.end(); }

// receiver._receive_any_front: the fronts starting within `lead` (a mid front within lead + FLOOR_MID_AT),
// earliest first; the first whose burst reads wins.
std::optional<Rx> receive_any_front(std::span<const double> y, int64_t lead, std::span<const std::string_view> grids) {
    const auto len = static_cast<int64_t>(y.size());
    for (const auto& hit : front::scan(y, 0, std::min<int64_t>(len, lead + front::FLOOR_MID_AT + 1))) {
        try {
            if (!hit.light().empty() && hit.start <= lead) {
                auto lock = front::light_lock(y, hit, 1);
                if (!lock) lock = front::light_lock(y, hit, 2);
                if (lock && in(grids, lock->spec->grid)) return Rx(cpm::receive(y, *lock));
                continue;
            }
            if (!hit.band().empty() && hit.start <= lead) {
                try {
                    return Rx(modem::receive_front(y, front::ofdm_end(hit), hit.cfo, hit.band()));
                } catch (const modem::SyncError&) {  // its own header read failed: the band's search and copy
                    if (auto r = ofdm_search(y, front::ofdm_end(hit) + config::LEADIN_SAMPLES + 2 * config::NSYM,
                                             {hit.band()}))
                        return r;
                    continue;
                }
            }
            if ((hit.kind == front::Kind::floor && hit.start <= lead) || hit.kind == front::Kind::mid) {
                const auto lock = front::floor_lock(y, hit);
                if (lock && in(grids, lock->spec->grid) && lock->start <= lead + front::floor_head_samples())
                    return Rx(cpm::receive(y, *lock));
            }
        } catch (const modem::SyncError&) {
            continue;
        }
    }
    return std::nullopt;
}

}  // namespace

std::optional<Rx> receive_any(std::span<const double> y, int64_t lead,
                              std::optional<std::vector<std::string_view>> cpm_grids, bool band_search) {
    std::vector<std::string_view> grids;
    if (cpm_grids) grids = *cpm_grids;
    else
        for (const auto* g : cpm::grids()) grids.push_back(g->name);
    if (front::enabled()) {
        auto r = receive_any_front(y, lead, grids);
        // band_search: a CAP_NOFRONT session's OFDM burst without its front
        return r || !band_search ? std::move(r) : ofdm_search(y, lead);
    }
    std::vector<std::string_view> all_bands;
    for (const auto& b : config::BANDS) all_bands.push_back(b.name);
    const int64_t head = lead + search_span(all_bands, grids);
    const auto len = static_cast<int64_t>(y.size());
    std::optional<modem::Received> r;
    try {
        r = modem::receive(y, {}, nullptr, std::min(head, len));
        if (r->score >= Receiver::SUSPECT_SCORE) return Rx(std::move(*r));
    } catch (const modem::SyncError&) {
        r.reset();
    }
    for (const auto g : grids) {
        const auto& gr = grid_named(g);
        auto lock = cpm::find(gr, y.first(static_cast<std::size_t>(std::clamp<int64_t>(head, 0, len))), std::nullopt,
                              150.0, true, 0, std::nullopt, true);
        if (lock && lock->wait)  // its first header copy faded: both, as Receiver waits for
            lock = lock->header_end <= len ? cpm::late_lock(gr, y, *lock) : std::nullopt;
        if (lock) return Rx(cpm::receive(y, *lock));  // a CPM lock beats a suspect OFDM header
    }
    for (const auto g : grids) {  // the front missed: the mid block and both header copies (as Receiver's find_cpm)
        const auto& gr = grid_named(g);
        const int64_t n = std::clamp<int64_t>(lead + cpm::hdr_span(gr, 2) + gr.T, 0, len);
        const auto lock = cpm::find_mid(gr, y.first(static_cast<std::size_t>(n)));
        if (lock && lock->start <= lead) return Rx(cpm::receive(y, *lock));
    }
    if (!r) {
        // no preamble: the header copy of a burst whose head faded (as Receiver's find_copy)
        std::optional<modem::Lock> best;
        for (const auto b : config::HEADER_COPY_BANDS) {
            const auto c = modem::find_copy(y, b);
            if (c && c->start <= lead && c->end <= len && (!best || c->score > best->score)) best = c;
        }
        if (best) {
            try {
                return Rx(modem::receive(y, {}, nullptr, std::nullopt, &*best));
            } catch (const modem::SyncError&) {
            }
        }
    }
    if (r) return Rx(std::move(*r));
    return std::nullopt;
}

int64_t Pending::start() const { return is_cpm() ? cpm().start : ofdm().start; }
int64_t Pending::end() const { return is_cpm() ? cpm().end : ofdm().end; }
double Pending::score() const { return is_cpm() ? cpm().score : ofdm().score; }
double Pending::cfo() const { return is_cpm() ? cpm().cfo : ofdm().cfo; }
int Pending::n_cw() const { return is_cpm() ? 1 + cpm().dup + cpm().n_data : ofdm().n_cw; }

void Pending::shift(int64_t d) {
    if (is_cpm()) {
        auto& l = std::get<1>(lock);
        l.start += d;
        l.end += d;
        if (l.head) *l.head += d;
    } else {
        auto& l = std::get<0>(lock);
        l.start += d;
        l.end += d;
        l.p0 += d;
        if (l.copy) l.copy->pc += d;
        if (l.head) *l.head += d;
    }
}

BurstEvent decode(DecodeRequest req, const modem::Accept& accept) {
    BurstEvent ev{req.header, std::nullopt, {}};
    Pending p = req.header;
    p.shift(-req.at);
    const auto t0 = std::chrono::steady_clock::now();
    if (p.call()) {
        ev.call = handcall::receive(req.seg, p.cpm());
    } else if (p.is_cpm()) {
        ev.rx = req.stream ? req.stream->finish() : cpm::receive(req.seg, p.cpm());
    } else {
        try {
            if (p.copy()) {
                ev.rx = modem::receive(req.seg, {}, &accept, std::nullopt, &p.ofdm());
            } else {
                const std::string_view band[] = {p.ofdm().band};
                ev.rx = modem::receive(req.seg, band, &accept, std::min<int64_t>(req.head, static_cast<int64_t>(req.seg.size())));
            }
        } catch (const modem::SyncError&) {
            // the burst is lost: rx stays empty
        }
    }
    ev.receive_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
    if (req.audio_lo == 0 && req.audio_hi == static_cast<int64_t>(req.seg.size())) ev.audio = std::move(req.seg);
    else ev.audio.assign(req.seg.begin() + req.audio_lo, req.seg.begin() + req.audio_hi);
    return ev;
}

void run(StreamFeed& f) {
    if (f.stream) f.stream->feed(f.audio);
}

std::optional<modem::Received> receive_partial(const PartialRequest& req, const modem::Accept& accept) {
    const std::string_view band[] = {req.header.ofdm().band};
    try {
        return modem::receive(req.seg, band, &accept, std::min<int64_t>(req.head, static_cast<int64_t>(req.seg.size())),
                              nullptr, true);
    } catch (const modem::SyncError&) {
        return std::nullopt;
    }
}

// receiver.Receiver._partial: with a window's frames more of a pending OFDM burst in since the last look, its
// audio so far. Copy locks (preamble lost) wait for the end.
void Receiver::partial(std::vector<Item>& out, const Pending& p) {
    if (!decode_early || !config::SPREAD_WINDOW || p.is_cpm() || p.copy()) return;
    const int64_t now = off_ + len();
    if (!inc_ || inc_->start != p.start()) {
        inc_ = Inc{p.start(), now, 0};
        return;
    }
    if (now - inc_->fed < int64_t{config::SPREAD_WINDOW} * config::FRAME_SAMPLES) return;
    inc_->fed = now;
    const int64_t s0 = std::max<int64_t>(0, p.start() - MARGIN - off_);
    out.push_back(PartialRequest{p, std::vector<double>(buf_.begin() + s0, buf_.end()), off_ + s0,
                                 p.start() - off_ - s0 + modem::receive_head(p.ofdm().band), inc_->ready});
}

Receiver::Receiver(modem::Accept accept, std::vector<std::string_view> cpm_grids, bool blank)
    : accept_(std::move(accept)), bands_(accept_.bands()) {
    for (const auto g : cpm_grids) grids_.push_back(&grid_named(g));
    // the least audio worth searching (a whole preamble and header), and
    // what a trim keeps (so one still arriving survives it)
    min_search_ = search_span(bands_, cpm_grids);
    keep_ = min_search_ + config::FS;
    // the least audio a search hop starts on: under the universal front a front scan's tail (receiver.py)
    min_scan_ = front::enabled() ? front::front_tail() : min_search_;
    // what a trim with nothing found holds: a CPM burst's start until its
    // mid block and second header copy are in (find_mid)
    hold_ = keep_;
    if (front::enabled())  // a dup floor burst's head until its second copy is in (front::floor_lock's mid path)
        hold_ = std::max<int64_t>(keep_, front::FLOOR_MID_AT + front::floor_head_samples() + config::FS);
    else
        for (const auto* g : grids_) hold_ = std::max(hold_, cpm::hdr_span(*g, 2) + config::FS);
    detectors_.reserve(bands_.size());
    bool has_n10 = false;
    for (const auto b : bands_) {
        const bool sc = config::sc_band(b);
        const bool copy = std::find(config::HEADER_COPY_BANDS.begin(), config::HEADER_COPY_BANDS.end(), b) !=
                          config::HEADER_COPY_BANDS.end();
        const bool comb = copy && sc;
        std::optional<modem::CombStream> cs;
        if (comb) cs.emplace(b);
        bool keep_c = !sc || (comb && cs->can_use_full());
        if (sc && !comb) {
            sense_combs_.push_back({b, modem::CombStream(b), {}});
            if (sense_combs_.back().comb.can_use_full()) keep_c = true;
        }
        detectors_.push_back({b, waveform::StreamDetector(waveform::band(b), config::ACQUIRE_REACH_HZ, keep_c), {}, {},
                              std::move(cs), {}, {}});
        if (b == "n10") has_n10 = true;
    }
    if (has_n10 && config::sc_band("n4") &&
        std::any_of(config::BANDS.begin(), config::BANDS.end(), [](const auto& b) { return b.name == "n4"; })) {
        const bool already = std::any_of(sense_combs_.begin(), sense_combs_.end(),
                                         [](const auto& s) { return s.band == "n4"; });
        if (!already) sense_combs_.push_back({"n4", modem::CombStream("n4"), {}});
    }
    if (blank) blanker_.emplace();
    reset();
}

void Receiver::reset() {
    buf_.clear();
    off_ = 0;
    pending_.reset();
    stream_.reset();
    inc_.reset();
    pilots_ok_ = confirmed_ = false;
    dark_ = 0;
    looked_ = false;
    powers_.clear();
    ps_ = 0.0;
    blk_.clear();
    pn_ = 0;
    fresh_ = HOP;  // search at once
    last_start_ = -1;
    present_ = false;
    blind_ = sense;  // receiver.Receiver._blind
    heard_to_ = 0;
    decided_.clear();
    decided_mid_.clear();
    coarse_.clear();
    // each grid's search rows; a wide grid's from the on-air grid of its tones
    for (std::size_t i = 0; i < grids_.size(); ++i) {
        cpm::CoarseTrack* src = nullptr;
        for (std::size_t j = 0; j < i && !src; ++j)
            if (cpm::shares_rows(*grids_[i], *grids_[j])) src = &coarse_.at(grids_[j]->name);
        coarse_.emplace(grids_[i]->name, cpm::CoarseTrack(*grids_[i], 150.0, src));
    }
    cpm_wait_.clear();
    expected_.reset();
    front_lo_ = 0;
    front_wait_.clear();
    narrow_lo_ = 0;
    narrow_wait_.clear();
    narrow_head_.reset();
    unknown_.clear();
    unknown_at_.reset();
    hold_to_ = 0;
    front_coarse_.reset();
    if (front::enabled())
        front_coarse_.emplace(std::array<cpm::CoarseTrack, 2>{
            cpm::CoarseTrack(front::OFDM_GRID, front::REACH_HZ),
            cpm::CoarseTrack(front::floor_grid(), front::REACH_HZ),
        });
    for (auto& d : detectors_) {
        d.d.reset();
        d.copy_fold.reset();
        d.presence_fold.reset();
        if (d.comb) d.comb->reset();
        d.comb_fold.reset();
        d.comb_presence_fold.reset();
    }
    for (auto& sc : sense_combs_) {
        sc.comb.reset();
        sc.presence_fold.reset();
    }
}

void Receiver::expect(std::vector<std::string_view> grids, std::int64_t lo, std::int64_t hi, double cfo) {
    expected_.reset();
    if (grids.empty()) return;
    Expected e{{}, lo, hi, cfo};
    for (auto g : grids) e.grids.push_back(cpm::grid(g));
    expected_ = std::move(e);
}

std::optional<cpm::Lock> Receiver::primed() {
    Expected& e = *expected_;
    if (front::enabled()) {  // every grid opens with the same head: one primed read for all of them
        std::vector<std::string_view> names;
        for (const auto* g : e.grids) names.push_back(g->name);
        if (off_ + len() < e.hi + front::prime_need(names)) return std::nullopt;
        const std::int64_t lo = e.lo, hi = e.hi;
        const double cfo = e.cfo;
        expected_.reset();
        if (hi < off_) return std::nullopt;
        return front::prime_any(buf_, std::max<std::int64_t>(0, lo - off_), hi - off_, cfo, names);
    }
    const cpm::Grid& g = *e.grids.front();
    if (off_ + len() < e.hi + cpm::hdr_span(g, 2) + g.T) return std::nullopt;
    const std::int64_t lo = e.lo, hi = e.hi;
    const double cfo = e.cfo;
    e.grids.erase(e.grids.begin());
    if (e.grids.empty()) expected_.reset();
    if (hi < off_) return std::nullopt;  // trimmed away (an expect() later than its window)
    return cpm::prime_lock(g, buf_, std::max<std::int64_t>(0, lo - off_), hi - off_, cfo);  // (receiver.py logs it)
}

void ReplySlot::heard(std::optional<double> gap_s, std::optional<double> c) {
    if (gap_s && *gap_s >= 0.0 && *gap_s < MAX_GAP_S) {
        const bool held = late > 0.0 && !gaps_.empty() && *gap_s - median() > late / 2;
        gaps_.push_back(held ? *gap_s - late : *gap_s);
        if (gaps_.size() > GAPS) gaps_.pop_front();
    }
    if (c) cfo = c;
}

double ReplySlot::median() const {
    std::vector<double> v(gaps_.begin(), gaps_.end());
    std::sort(v.begin(), v.end());
    const std::size_t n = v.size();
    return n % 2 ? v[n / 2] : (v[n / 2 - 1] + v[n / 2]) / 2;  // np.median
}

std::optional<std::pair<double, double>> ReplySlot::window(double tx_end) const {
    if (gaps_.empty() || !cfo) return std::nullopt;
    const double g = median();
    return std::make_pair(tx_end + g - TOL_S, tx_end + g + TOL_S + late);
}

std::optional<std::pair<double, double>> ReplySlot::nod_window(double tx_end) const {
    if (gaps_.empty() || !cfo) return std::nullopt;
    const double g = median();
    return std::make_pair(tx_end + g - NOD_HALF_S, tx_end + g + NOD_HALF_S + late);
}

void Receiver::gate_core_push() {
    std::vector<std::complex<double>> z(blk_.begin(), blk_.end());
    const auto Z = dsp::fft(z, true);
    std::vector<double> e;
    for (int k = static_cast<int>(std::ceil(GATE_CORE_HZ[0] / 10)); k <= static_cast<int>(GATE_CORE_HZ[1] / 10); ++k)
        e.push_back(Z[static_cast<std::size_t>(k)].real() * Z[static_cast<std::size_t>(k)].real() +
                    Z[static_cast<std::size_t>(k)].imag() * Z[static_cast<std::size_t>(k)].imag());
    gate_core_.push_back(dsp::pairwise_sum(e));
    if (gate_core_.size() > FLOOR_BLOCKS) gate_core_.pop_front();
    blk_.clear();
}

bool Receiver::sense_gate() const {
    if (!front::enabled()) return true;
    if (gate_powers_.size() < FLOOR_MIN_BLOCKS || gate_core_.size() < FLOOR_MIN_BLOCKS) return true;
    const auto over = [](const std::deque<double>& p, double db) {  // the newest window's mean against the
        // 5th percentile of every window's (receiver.py)
        // (a prefix sum, as Python's np.cumsum: one pass, no per-window allocation; sense_gate runs every hop)
        const auto n = static_cast<std::size_t>(PRESENCE_S * 10);
        std::vector<double> c(p.size() + 1, 0.0);
        for (std::size_t i = 0; i < p.size(); ++i) c[i + 1] = c[i] + p[i];
        std::vector<double> w(p.size() + 1 - n);
        for (std::size_t i = 0; i < w.size(); ++i) w[i] = (c[i + n] - c[i]) / static_cast<double>(n);
        return w.back() > dsp::quantile(w, 0.05) * std::pow(10.0, db / 10);
    };
    return over(gate_powers_, SENSE_GATE_DB) || over(gate_core_, CORE_GATE_DB);
}

bool Receiver::on_air() const {
    if (powers_.size() < FLOOR_MIN_BLOCKS) return false;
    const double floor = dsp::quantile(std::vector<double>(powers_.begin(), powers_.end()), 0.05);
    const double last[] = {powers_[powers_.size() - 3], powers_[powers_.size() - 2], powers_.back()};
    return mean(last) > floor * std::pow(10.0, ON_AIR_DB / 10);
}

void Receiver::sense_on_air() {
    const int64_t start = std::max(off_, heard_to_);
    const int64_t end = off_ + len();
    if (end >= static_cast<int64_t>(SENSE_BLIND_S * config::FS)) blind_ = false;  // (stream indices count from the reset)
    // under the universal front: read only while energy stands over the floor or a burst reads present
    // (receiver.py); the band detectors fed here then, the band search not having fed them
    if (!present_ && !sense_gate()) return;
    // ponytail: fed through stats(), its statistic built and dropped; a feed-only split if the gate's open time costs
    // Under the front the gate may have been shut since the last feed. Reopened, the detectors and combs skip to
    // the newest audio (REOPEN_BACK), their noise levels kept, and are fed in real time from there, as Python's (#384)
    const int64_t back = end - REOPEN_BACK;
    if (front::enabled() && !band_search) {
        for (auto& det : detectors_) {
            const int64_t to = std::max(off_, back - 2 * det.d.span);  // (not before the buffer: restart_at drops the levels)
            if (det.d.fed < to) det.d.skip_to(to);
            if (det.comb && det.comb->fed < to) det.comb->skip_to(to);
        }
        (void)stats();
    }
    constexpr int64_t FR = config::FRAME_SAMPLES;
    constexpr int64_t PF = static_cast<int64_t>(modem::COPY_PAIRS) * FR;
    for (auto& det : detectors_) {
        if (config::sc_band(det.band)) continue;
        const auto level = det.d.level();
        if (!level) continue;
        const auto c = det.d.products_from(start, FR, modem::COPY_PAIRS);
        const auto cols = static_cast<std::size_t>(
            std::max<int64_t>(0, std::min<int64_t>(static_cast<int64_t>(c.cols), end - c.start - config::M + 1 - PF)));
        const auto [t0, m] = modem::presence_window(cols, static_cast<int64_t>(PRESENCE_S * config::FS));
        if (m < modem::PRESENCE_MIN_M) continue;
        const auto k = det.d.kept_products(FR, modem::COPY_PAIRS);
        const int64_t lo_f = c.start + t0;
        const auto& fold = det.presence_fold.fold(k.rows, k.cols, k.start, lo_f, lo_f + m * FR);
        const auto [pk, ct] = modem::fold_presence(fold, *level, m);
        if (modem::presence_verdict(pk, ct, m, det.band) &&
            modem::fold_verify(std::span<const double>(buf_).subspan(static_cast<std::size_t>(lo_f - off_)), det.band,
                               fold, lo_f)) {
            present_ = true;
            return;
        }
    }
    auto check_comb = [&](std::string_view band, modem::CombStream& c, modem::FoldTrack& pfold) -> bool {
        const auto level = c.level();
        if (!level) return false;
        const int D = c.decim();
        const int64_t FR_d = FR / D;
        const auto intra = modem::sc_intra_spec(config::band(band).nc);
        const int pad_fr = intra ? (modem::COPY_PAIRS - 1) : modem::COPY_PAIRS;
        const auto p = c.products_from(start);
        const auto cols = static_cast<std::size_t>(std::max<int64_t>(
            0, std::min<int64_t>(static_cast<int64_t>(p.cols),
                                 (end - p.start - config::M + 1 - c.lag - static_cast<int64_t>(pad_fr) * FR) / D)));
        const auto [t0_d, m] = modem::presence_window(cols, static_cast<int64_t>(PRESENCE_S * config::FS), D, pad_fr);
        if (m < modem::PRESENCE_MIN_M) return false;
        const auto k = c.kept_products();
        const int64_t lo_d = p.start / D + t0_d;
        const int64_t lo_f = lo_d * D;
        const auto& raw_fold = pfold.fold(k.rows, k.cols, k.start / D, lo_d, lo_d + m * FR_d,
                                          static_cast<std::size_t>(FR_d));
        std::vector<double> rw;
        if (intra) rw = modem::copy_row_weights(c.row_levels(), intra->n_combs);
        const auto [pk, ct] = modem::fold_presence(raw_fold, *level, m, rw, true);
        if (!modem::presence_verdict(pk, ct, m, band)) return false;
        // Materialize the demeaned fold only on the rare Stage 1 hit that proceeds to Stage 2 fold_verify.
        Mat<std::complex<double>> fold = raw_fold;
        for (std::size_t r = 0; r < fold.rows; ++r) {
            std::complex<double> mu{0, 0};
            for (std::size_t col = 0; col < fold.cols; ++col) mu += fold[r][col];
            mu /= static_cast<double>(fold.cols);
            for (std::size_t col = 0; col < fold.cols; ++col) fold[r][col] -= mu;
        }
        return modem::fold_verify(std::span<const double>(buf_).subspan(static_cast<std::size_t>(lo_f - off_)), band,
                                  fold, lo_f, D, rw);
    };
    for (auto& det : detectors_)
        if (det.comb && check_comb(det.band, *det.comb, det.comb_presence_fold)) {
            present_ = true;
            return;
        }
    if (!sense_combs_.empty()) {
        std::vector<std::size_t> sc_from(sense_combs_.size());
        std::vector<Detector*> sc_det(sense_combs_.size(), nullptr);
        std::size_t min_from = buf_.size();
        for (std::size_t i = 0; i < sense_combs_.size(); ++i) {
            auto& sc = sense_combs_[i];
            if (sc.comb.fed < off_) sc.comb.restart_at(off_);
            if (const int64_t to = std::max(off_, back - sc.comb.lag - sc.comb.decim()); front::enabled() && sc.comb.fed < to)
                sc.comb.skip_to(to);  // (as the detectors above)
            sc_from[i] = static_cast<std::size_t>(sc.comb.fed - off_);
            min_from = std::min(min_from, sc_from[i]);
            if (sc.comb.can_use_full()) {
                for (auto& det : detectors_)
                    if (det.band == sc.band) {
                        sc_det[i] = &det;
                        break;
                    }
            }
        }
        const auto z_all = min_from < buf_.size()
                               ? waveform::to_baseband(std::span<const double>(buf_).subspan(min_from),
                                                       off_ + static_cast<int64_t>(min_from))
                               : std::vector<std::complex<double>>{};
        pool::parallel_for(sense_combs_.size(), [&](std::size_t i) {
            auto& sc = sense_combs_[i];
            if (sc.comb.fed < end)
                sc.comb.feed(std::span<const std::complex<double>>(z_all).subspan(sc_from[i] - min_from),
                             sc_det[i] ? &sc_det[i]->d : nullptr);
            if (sc_det[i]) sc_det[i]->d.trim_outputs(sc.comb.fed - sc.comb.tail_size());
            sc.comb.trim(end - static_cast<int64_t>(PRESENCE_S * config::FS) - sc.comb.lag - config::M -
                         sc.comb.decim());
        });
        for (auto& sc : sense_combs_)
            if (check_comb(sc.band, sc.comb, sc.presence_fold)) {
                present_ = true;
                return;
            }
    }
    const int64_t lo = std::max(start, end - static_cast<int64_t>(CPM_PRESENCE_S * config::FS));
    if (!grids_.empty()) {
        std::vector<cpm::CoarseTrack*> tracks;
        tracks.reserve(grids_.size());
        std::vector<std::size_t> indep, sourced;
        for (std::size_t i = 0; i < grids_.size(); ++i) {
            auto* tr = &coarse_.at(grids_[i]->name);
            tracks.push_back(tr);
            (tr->has_source() ? sourced : indep).push_back(i);
        }
        pool::parallel_for(indep.size(), [&](std::size_t k) { tracks[indep[k]]->feed(buf_, off_); });
        for (std::size_t idx : sourced) tracks[idx]->feed(buf_, off_);
        std::vector<char> hit(grids_.size(), 0);
        pool::parallel_for(grids_.size(), [&](std::size_t i) { hit[i] = tracks[i]->present(lo, end) ? 1 : 0; });
        for (char h : hit)
            if (h) {
                present_ = true;
                return;
            }
    }
    present_ = false;
}

int64_t Receiver::decided(std::string_view key) const {
    const auto it = decided_.find(key);
    return it == decided_.end() ? 0 : it->second;
}

void Receiver::check_pilots() {
    const Pending& p = *pending_;
    if (p.is_cpm()) return;
    modem::Lock l = p.ofdm();
    l.p0 -= off_;  // only p0, as Python's dict(p, p0=...)
    double pat = 0.0;
    const auto c = modem::pilot_coherence(buf_, l, modem::PILOT_PAIRS, true, &pat);
    if (static_cast<int>(c.size()) >= modem::PILOT_PAIRS) {
        const bool ok = mean(c) > modem::pilot_noise(l.spec->band) && pat > modem::pilot_pattern(l.spec->band);
        dark_ = ok ? 0 : dark_ + 1;
        // a copy lock is one header copy: confirmed (no further search) at
        // the single-copy commit score
        confirmed_ = ok && p.score() >= (p.copy() ? modem::COPY_COMMIT_SCORE : SUSPECT_SCORE);
        pilots_ok_ = ok;
    }
}

// Python's buf = buf[-n:] if n < len(buf), off advanced by len(buf) - n.
void Receiver::trim(int64_t n) {
    const int64_t L = len();
    if (n < L) {
        off_ += L - n;
        const int64_t a = n > 0 ? L - n : n == 0 ? 0 : std::min(-n, L);  // buf[-n:]
        buf_.erase(buf_.begin(), buf_.begin() + a);
    }
    for (auto& d : detectors_) {
        d.d.trim(off_);
        if (d.comb) d.comb->trim(off_);
    }
    for (auto& sc : sense_combs_) sc.comb.trim(off_);
}

Receiver::Stats Receiver::stats(int64_t w0) {
    Stats out;
    out.mats.reserve(detectors_.size());
    const std::size_t nd = detectors_.size();
    std::vector<std::size_t> d_from(nd), c_from(nd);
    std::size_t min_from = buf_.size();
    for (std::size_t i = 0; i < nd; ++i) {
        auto& det = detectors_[i];
        auto& d = det.d;
        if (d.fed < off_) d.restart_at(off_);  // its audio was trimmed away: start over
        auto from = static_cast<std::size_t>(d.fed - off_);
        // A confirmed burst isn't searched, so its audio goes unfed until a search is wanted again (a late
        // flip to unconfirmed): the catch-up is the burst's whole length in one step, and the trim just below
        // throws all but the last keep_ away. Start that far back instead (a span more, for the rows' overlap).
        const auto want = static_cast<std::size_t>(std::max<int64_t>(0, len() - keep_ - 2 * d.span));
        if (from < want) {
            d.skip_to(d.fed + static_cast<int64_t>(want - from));
            from = want;
        }
        d_from[i] = from;
        min_from = std::min(min_from, from);
        if (det.comb) {  // the same audio through the combs (modem::CombStream), skipped over the same way
            auto& c = *det.comb;
            if (c.fed < off_) c.restart_at(off_);
            auto cf = static_cast<std::size_t>(c.fed - off_);
            if (cf < want) {
                c.skip_to(c.fed + static_cast<int64_t>(want - cf));
                cf = want;
            }
            c_from[i] = cf;
            min_from = std::min(min_from, cf);
        }
    }
    const auto z_all = min_from < buf_.size()
                           ? waveform::to_baseband(std::span<const double>(buf_).subspan(min_from),
                                                   off_ + static_cast<int64_t>(min_from))
                           : std::vector<std::complex<double>>{};
    struct PerDet {
        bool valid = false;
        bool quiet = false;
        int64_t masked = 0;
        Mat<double> mat;
    };
    std::vector<PerDet> per(nd);
    std::vector<int64_t> dec(nd);
    for (std::size_t i = 0; i < nd; ++i) dec[i] = decided(detectors_[i].band);
    pool::parallel_for(nd, [&](std::size_t i) {
        auto& det = detectors_[i];
        auto& d = det.d;
        d.feed(std::span<const std::complex<double>>(z_all).subspan(d_from[i] - min_from));
        // no search looks further back than keep_ (the statistic grew with a long burst in the buffer)
        d.trim(off_ + len() - keep_ - d.span);
        if (det.comb) {
            auto& c = *det.comb;
            c.feed(std::span<const std::complex<double>>(z_all).subspan(c_from[i] - min_from), &d);
            if (c.can_use_full()) d.trim_outputs(c.fed - c.tail_size());
            c.trim(off_ + len() - keep_ - d.span);
        } else if (config::sc_band(det.band) && !sense) {
            d.trim_outputs(d.fed);
        }
        const int64_t n = len() - w0 - d.span + 1;
        if (n <= 0) return;
        const int64_t lo = off_ + w0;
        // only the starts not yet decided: the rest of the window (most of it) would be all -1
        const int64_t masked = std::clamp<int64_t>(dec[i] - lo, 0, n);
        per[i].valid = true;
        per[i].masked = masked;
        if (d.peak(lo + masked, lo + n) < waveform::band(det.band).preamble_threshold()) {
            per[i].quiet = true;  // acquire would find nothing: no matrix built
            return;
        }
        per[i].mat = d.stat(lo + masked, lo + n);
    });
    for (std::size_t i = 0; i < nd; ++i) {
        if (!per[i].valid) continue;
        if (per[i].quiet) {
            out.v.push_back({detectors_[i].band, nullptr, per[i].masked, true});
        } else {
            out.mats.push_back(std::move(per[i].mat));
            out.v.push_back({detectors_[i].band, &out.mats.back(), per[i].masked});
        }
    }
    return out;
}

void Receiver::searched() {
    const int64_t end = off_ + len();
    for (const auto& det : detectors_) {
        const auto& b = config::band(det.band);
        decided_[det.band] = std::max(decided(det.band),
                                      end - modem::head_samples(det.band) - config::preamble_samples(b) - REVISIT);
    }
    for (const auto* g : grids_) {
        const std::string_view one[] = {g->name};  // search_span((), (g,)): under the front, the floor head's
        decided_[g->name] = std::max(decided(g->name), end - search_span({}, one) - g->T);
        // a mid block is decided once its second header copy is in
        decided_mid_[g->name] = std::max(
            decided_mid(*g), end - (static_cast<int64_t>(g->mid_block.size()) + g->hdr_len) * g->T - g->T);
        coarse_.at(g->name).prune_memos(decided(g->name), decided_mid(*g));
    }
}

std::optional<modem::Lock> Receiver::find_copy() {
    std::optional<modem::Lock> best;
    int64_t best_k = 0;
    constexpr int64_t PF = static_cast<int64_t>(modem::COPY_PAIRS) * config::FRAME_SAMPLES;
    for (const auto band : config::HEADER_COPY_BANDS) {
        const auto it = std::find_if(detectors_.begin(), detectors_.end(), [&](const Detector& d) { return d.band == band; });
        if (it == detectors_.end()) continue;
        if (it->comb) {  // the coherent combs' products, kept for the stream
            auto& c = *it->comb;
            const auto level = c.level();
            if (!level) continue;
            const auto p = c.products_from(off_);
            const int64_t a = p.start;
            const auto x = std::span<const double>(buf_).subspan(static_cast<std::size_t>(a - off_));
            const int D = c.decim();
            const int64_t FR_d = config::FRAME_SAMPLES / D;
            const auto cols = static_cast<std::size_t>(std::max<int64_t>(
                0, std::min(static_cast<int64_t>(p.cols),
                            (static_cast<int64_t>(x.size()) - config::M + 1 - c.lag - PF) / D)));
            const int64_t m = static_cast<int64_t>(cols) / FR_d;
            const Mat<std::complex<double>>* fold_ptr = nullptr;
            std::size_t fold_shift = 0;
            if (m >= 1) {
                const auto k = c.kept_products();
                fold_ptr = &it->comb_fold.fold(k.rows, k.cols, k.start / D, a / D, a / D + m * FR_d,
                                               static_cast<std::size_t>(FR_d));
                fold_shift = static_cast<std::size_t>((a / D) % FR_d);
            }
            const auto row_level = c.row_levels();
            const auto lock = modem::find_copy_comb_stream(x, band, &accept_, p.rows, cols, *level, nullptr,
                                                           fold_ptr, fold_shift, D, row_level);
            if (lock && (!best || lock->score > best->score)) {
                best = lock;
                best_k = a - off_;
            }
            continue;
        }
        auto& d = it->d;
        const auto level = d.level();
        if (!level) continue;
        // from the stream index both the buffer and the products cover
        const auto c = d.products_from(off_, config::FRAME_SAMPLES, modem::COPY_PAIRS);
        const int64_t a = c.start;
        const auto x = std::span<const double>(buf_).subspan(static_cast<std::size_t>(a - off_));
        const auto cols = static_cast<std::size_t>(std::max<int64_t>(
            0, std::min(static_cast<int64_t>(c.cols), static_cast<int64_t>(x.size()) - config::M + 1 - PF)));
        const int64_t FR = config::FRAME_SAMPLES, m = static_cast<int64_t>(cols) / FR;
        const Mat<std::complex<double>>* fold_ptr = nullptr;
        std::size_t fold_shift = 0;
        if (m >= 1) {  // the running fold, scanned in-place with shift a % FR
            const auto k = d.kept_products(config::FRAME_SAMPLES, modem::COPY_PAIRS);
            fold_ptr = &it->copy_fold.fold(k.rows, k.cols, k.start, a, a + m * FR);
            fold_shift = static_cast<std::size_t>(a % FR);
        }
        const auto lock = modem::find_copy(x, band, &accept_, c.rows, cols, level, nullptr, fold_ptr, fold_shift);
        if (lock && (!best || lock->score > best->score)) {
            best = lock;
            best_k = a - off_;
        }
    }
    if (best) {
        Pending p{*best};
        p.shift(best_k);
        return p.ofdm();
    }
    return best;
}

std::optional<cpm::Lock> Receiver::find_cpm() {
    // a waiting candidate's lock (both header copies) once its second copy is in
    std::erase_if(cpm_wait_, [&](const CpmWait& w) { return w.first < off_; });  // trimmed with a burst handled
    for (std::size_t i = 0; i < cpm_wait_.size();) {
        if (cpm_wait_[i].cand.header_end > off_ + len()) {
            ++i;
            continue;
        }
        const CpmWait w = cpm_wait_[i];
        cpm_wait_.erase(cpm_wait_.begin() + static_cast<std::ptrdiff_t>(i));
        cpm::Lock c = w.cand;
        c.start -= off_;
        c.header_end -= off_;
        c.end -= off_;
        if (auto lock = cpm::late_lock(*w.g, buf_, c)) return lock;
    }
    if (grids_.empty()) return std::nullopt;
    const std::size_t ng = grids_.size();
    std::vector<cpm::CoarseTrack*> tracks(ng);
    std::vector<int64_t> dec(ng), dec_mid(ng);
    std::vector<std::size_t> indep, sourced;
    for (std::size_t i = 0; i < ng; ++i) {
        tracks[i] = &coarse_.at(grids_[i]->name);
        dec[i] = decided(grids_[i]->name);
        dec_mid[i] = decided_mid(*grids_[i]);
        (tracks[i]->has_source() ? sourced : indep).push_back(i);
    }
    // Feed independent tracks in parallel, then any sourced track (c8w50 reads c8r50's raw rows).
    pool::parallel_for(indep.size(), [&](std::size_t k) { tracks[indep[k]]->feed(buf_, off_); });
    for (std::size_t idx : sourced) tracks[idx]->feed(buf_, off_);
    std::vector<std::optional<cpm::Lock>> locks(ng);
    pool::parallel_for(ng, [&](std::size_t i) {
        const auto* g = grids_[i];
        locks[i] = cpm::find(*g, buf_, std::nullopt, 150.0, true, std::max<int64_t>(0, dec[i] - off_),
                             len() - grid_span(*g) + 2 * g->T, true, tracks[i], off_);
    });
    for (std::size_t i = 0; i < ng; ++i) {
        auto& lock = locks[i];
        if (!lock) continue;
        if (!lock->wait) return lock;
        const auto* g = grids_[i];
        lock->start += off_;
        lock->header_end += off_;
        lock->end += off_;
        // the next search may meet the same front again before it is decided
        const bool known = std::any_of(cpm_wait_.begin(), cpm_wait_.end(), [&](const CpmWait& w) {
            return w.g == g && std::abs(w.cand.start - lock->start) < cpm::hdr_span(*g, 1);
        });
        if (!known) cpm_wait_.push_back({g, *lock, lock->header_end - cpm::hdr_span(*g, 2)});
    }
    std::vector<std::optional<cpm::Lock>> mid_locks(ng);
    pool::parallel_for(ng, [&](std::size_t i) {
        const auto* g = grids_[i];
        mid_locks[i] = cpm::find_mid(*g, buf_, std::max<int64_t>(0, dec_mid[i] - off_),
                                     len() - (static_cast<int64_t>(g->mid_block.size()) + g->hdr_len - 1) * g->T,
                                     tracks[i], off_);
    });
    for (std::size_t i = 0; i < ng; ++i)
        if (mid_locks[i]) return mid_locks[i];
    return std::nullopt;
}

int64_t Receiver::decided_mid(const cpm::Grid& g) const {
    const auto it = decided_mid_.find(g.name);
    return it == decided_mid_.end() ? 0 : it->second;
}

void Receiver::find_narrow() {
    const int64_t end = off_ + len(), T = front::floor_grid().T;
    const int64_t lo = std::max(narrow_lo_, off_), hi = end - front::narrow_tail();
    if (hi > lo) {
        std::array<const cpm::CoarseTrack*, 2> tracks{};
        if (front_coarse_ && std::max(off_, lo - T) % (T / 4) == 0) {  // the floor fronts' rows
            (*front_coarse_)[1].feed(buf_, off_);
            tracks[1] = &(*front_coarse_)[1];
        }
        for (auto h : front::scan(buf_, lo - off_, hi - off_, &tracks, off_, true)) {
            h.start += off_;
            narrow_wait_.push_back(h);
        }
        narrow_lo_ = hi;
    }
    std::erase_if(narrow_wait_, [&](front::Hit h) {
        if (end < h.start + front::narrow_head_samples()) return false;
        h.start -= off_;
        if (auto r = front::narrow_head(buf_, h)) {
            hear_unknown(*r, true);
            r->head += off_;
            narrow_head_ = *r;
        }
        return true;
    });
}

void Receiver::hear_unknown(const front::NarrowHead& r, bool narrow) {
    const int64_t at = off_ + r.head;
    if (unknown_at_ && std::llabs(at - *unknown_at_) < front::floor_grid().T) return;  // the same head, in two scans' windows
    unknown_at_ = at;
    const auto s = front::hold_s(r.header, narrow);
    const int64_t to = at + (s ? static_cast<int64_t>(std::nearbyint(*s * config::FS)) : 0);
    hold_to_ = std::max(hold_to_, to);
    unknown_.push_back({r.header, narrow, std::max<int64_t>(0, to - stream_end())});
}

std::optional<Pending> Receiver::find_front(std::optional<int64_t> before) {
    const int64_t end = off_ + len();
    const int64_t lo = std::max(front_lo_, off_), hi = end - front::front_tail();
    if (hi > lo) {
        const std::array<const cpm::CoarseTrack*, 2>* ftracks = nullptr;
        std::array<const cpm::CoarseTrack*, 2> fptrs{};
        if (front_coarse_) {
            const int64_t a0 = std::max(off_, lo - front::OFDM_GRID.T);
            const int64_t a1 = std::max(off_, lo - front::floor_grid().T);
            if (a0 % (front::OFDM_GRID.T / 4) == 0) {
                (*front_coarse_)[0].feed(buf_, off_);
                fptrs[0] = &(*front_coarse_)[0];
            }
            if (a1 % (front::floor_grid().T / 4) == 0) {
                (*front_coarse_)[1].feed(buf_, off_);
                fptrs[1] = &(*front_coarse_)[1];
            }
            if (fptrs[0] || fptrs[1]) ftracks = &fptrs;
        }
        for (auto h : front::scan(buf_, lo - off_, hi - off_, ftracks, off_)) {
            h.start += off_;
            front_wait_.push_back(h);
        }
        front_lo_ = hi;
    }
    find_narrow();
    std::erase_if(front_wait_, [&](const front::Hit& h) { return h.start < off_; });
    std::stable_sort(front_wait_.begin(), front_wait_.end(),
                     [](const front::Hit& a, const front::Hit& b) { return a.start < b.start; });
    const auto listened = [&](const cpm::Lock& l) {
        return std::any_of(grids_.begin(), grids_.end(), [&](const cpm::Grid* g) { return g->name == l.spec->grid; });
    };
    for (std::size_t i = 0; i < front_wait_.size();) {
        const front::Hit h = front_wait_[i];
        if (before && h.start >= *before) {  // (supersede's: a burst after the pending one's span keeps its hit)
            ++i;
            continue;
        }
        front::Hit loc = h;
        loc.start -= off_;
        const auto take = [&] { front_wait_.erase(front_wait_.begin() + static_cast<std::ptrdiff_t>(i)); };
        if (h.kind == front::Kind::ofdm && !h.light().empty()) {  // a LIGHT_GRIDS burst: its own header copies
            const cpm::Grid& g = grid_named(h.light());
            if (end < front::ofdm_end(h) + cpm::hdr_span(g, 1)) { ++i; continue; }
            auto lock = front::light_lock(buf_, loc, 1);
            if (!lock && end < front::ofdm_end(h) + cpm::hdr_span(g, 2)) { ++i; continue; }  // its second copy
            if (!lock) lock = front::light_lock(buf_, loc, 2);
            take();
            if (lock && listened(*lock)) return Pending{*lock};
            continue;
        }
        if (h.kind == front::Kind::ofdm) {
            if (h.band().empty()) {  // a reserved pattern: an unknown waveform (receiver.py logs it)
                take();
                continue;
            }
            const auto band = h.band();
            const int64_t at = front::ofdm_end(loc);
            if (end < front::ofdm_end(h) + config::LEADIN_SAMPLES + modem::head_samples(band) + config::NSYM) {
                ++i;
                continue;
            }
            take();
            try {
                auto l = modem::find_front(buf_, at, h.cfo, band, &accept_);
                l.head = loc.start;  // (its transmission's start: the engine's span)
                return Pending{l};
            } catch (const modem::SyncError&) {
            }
            // its own header read failed: the band's search and copy in its window (_ofdm_search's rescue)
            const int64_t w0 = std::max<int64_t>(0, at - MARGIN);
            const int64_t w1 = std::min(len(), at + config::LEADIN_SAMPLES + modem::head_samples(band) + 4 * config::M);
            const std::vector<std::string_view> one{band};
            try {  // (a suspect header stands: pilots and release judge it)
                Pending p{modem::find_burst(std::span<const double>(buf_).subspan(static_cast<std::size_t>(w0),
                                                                                    static_cast<std::size_t>(w1 - w0)),
                                            one, &accept_)};
                p.shift(w0);
                std::get<0>(p.lock).head = loc.start;
                return p;
            } catch (const modem::SyncError&) {
            }
            if (std::find(config::HEADER_COPY_BANDS.begin(), config::HEADER_COPY_BANDS.end(), band) !=
                config::HEADER_COPY_BANDS.end()) {
                const auto c = modem::find_copy(std::span<const double>(buf_).subspan(static_cast<std::size_t>(w0)),
                                                band, &accept_);
                if (c && c->start < at - w0 + 2 * config::NSYM + config::LEADIN_SAMPLES) {
                    Pending p{*c};
                    p.shift(w0);
                    std::get<0>(p.lock).head = loc.start;
                    return p;
                }
            }
            continue;
        }
        const int64_t last = h.start + front::floor_head_samples();  // its header (a mid hit's: the second copy's)
        if (end < last + (h.tried ? front::FLOOR_MID_AT : 0)) { ++i; continue; }
        const auto lock = front::floor_lock(buf_, loc, front::FLOOR_LLR, front::FLOOR_MARGIN, calls);
        if (!lock && h.kind == front::Kind::floor && !h.tried)
            if (const auto u = front::unknown_head(buf_, loc))
                hear_unknown(*u, false);  // (and its second copy still gets its read: a known one misread)
        if (!lock && h.kind == front::Kind::floor && end < last + front::FLOOR_MID_AT) {
            front_wait_[i++].tried = true;  // its dup copy still arriving: read again only with it
            continue;
        }
        take();
        if (lock && listened(*lock)) return Pending{*lock};
    }
    return std::nullopt;
}

bool Receiver::supersede(std::vector<Item>& out, bool whole) {
    fresh_ %= HOP;  // searches on the stream's HOP grid (receiver.py's fresh)
    const Pending p = *pending_;
    if (p.is_cpm()) return false;  // scores aren't comparable across families
    std::optional<Pending> q;
    const bool suspect = p.copy() || p.score() < SUSPECT_SCORE;
    if (front::enabled()) {
        // under the universal front: a front's lock past the pending one's start (a burst's own data raises no
        // front) replaces it if it is CPM or the pending one suspect, or scores SUPERSEDE_MARGIN better; else,
        // in a CAP_NOFRONT session, the band search below as today (receiver.py)
        q = find_front(p.end());
        if (q) {
            q->shift(off_);
            if (q->start() <= p.start() || !(q->is_cpm() || suspect || q->score() >= p.score() + SUPERSEDE_MARGIN))
                q.reset();
        }
        if (!q && !band_search) return false;
    }
    // under a suspect header, any CPM lock replaces it (a false n4 header
    // claiming 52 s hid three FSK bursts: recordings/20261024-190009)
    if (!q && !front::enabled() && !p.copy() && p.score() < SUSPECT_SCORE) {
        if (auto c = find_cpm()) {  // (else the OFDM search below marks both searched)
            searched();
            q = Pending{*c};
            q->shift(off_);
        }
    }
    if (!q) {
        const auto band = p.ofdm().band;
        const int64_t hdr_end = p.start() + config::preamble_samples(config::band(band)) + modem::header_samples(band) - off_;
        const int64_t w0 = whole ? hdr_end : std::max(hdr_end, len() - keep_);
        if (len() - w0 < keep_ / 2) return false;
        try {
            const auto st = stats(w0);
            auto l = modem::find_burst(std::span<const double>(buf_).subspan(static_cast<std::size_t>(w0)), bands_, &accept_, st.v);
            q = Pending{l};
            q->shift(w0 + off_);
        } catch (const modem::SyncError&) {
        }
        searched();
        if (p.copy() && (!q || q->score() < p.score() + SUPERSEDE_MARGIN)) {
            // a copy lock can be a copy read off the wrong frame, taken before
            // the burst's own copy arrived: the true one, later, replaces it
            if (auto c = find_copy()) {
                q = Pending{*c};
                q->shift(off_);
            }
        }
        if (!q || q->score() < p.score() + SUPERSEDE_MARGIN || q->start() == p.start()) return false;
    }
    if (!whole) {  // completing: the caller has already handled p
        const auto a = static_cast<std::size_t>(std::max<int64_t>(0, p.start() - off_));
        const auto b = static_cast<std::size_t>(std::clamp<int64_t>(q->start() - off_, 0, len()));
        out.push_back(BurstEvent{p, std::nullopt, std::vector<double>(buf_.begin() + a, buf_.begin() + std::max(a, b))});
    }
    pending_ = q;
    present_ = false;
    pilots_ok_ = q->is_cpm() || q->copy() || q->score() >= SUSPECT_SCORE;
    confirmed_ = false;
    dark_ = 0;
    looked_ = false;
    out.push_back(HeaderEvent{*pending_, off_ + len()});
    return true;
}

bool Receiver::release(std::vector<Item>& out) {
    const Pending& p = *pending_;
    if (release_s <= 0 || p.is_cpm() || p.score() >= (p.copy() ? modem::COPY_COMMIT_SCORE : SUSPECT_SCORE) ||
        static_cast<double>(dark_) * HOP < release_s * config::FS)
        return false;
    const auto a = static_cast<std::size_t>(std::clamp<int64_t>(p.start() - off_, 0, len()));
    out.push_back(BurstEvent{p, std::nullopt, std::vector<double>(buf_.begin() + a, buf_.end())});
    drop();
    // as a suspect burst's end: keep the last search window and every CPM front waiting
    int64_t keep = keep_;
    for (const auto& w : cpm_wait_) keep = std::max(keep, len() - (w.first - off_));
    trim(keep);
    return true;
}

// A CPM early lock (front + header copy 1), once its mid block and second
// header copy are in: under cpm::CONFIRM_LLR there the burst is not there,
// and it is let go as release lets an OFDM one (receiver.Receiver._unconfirmed).
bool Receiver::unconfirmed(std::vector<Item>& out) {
    const Pending& p = *pending_;
    if (!p.is_cpm() || looked_ || front::enabled()) return false;
    const cpm::Lock& l = p.cpm();
    const cpm::Grid& g = *cpm::grid(l.spec->grid);
    if (l.copies >= tables::CPM.hdr_copies) {  // (a late, mid or primed lock)
        looked_ = true;
        return false;
    }
    if (off_ + len() < cpm::confirm_end(g, l) + g.T) return false;
    looked_ = true;
    cpm::Lock here = l;
    here.start -= off_;
    if (cpm::confirm(g, buf_, here) >= cpm::CONFIRM_LLR) return false;
    const auto a = static_cast<std::size_t>(std::clamp<int64_t>(p.start() - off_, 0, len()));
    out.push_back(BurstEvent{p, std::nullopt, std::vector<double>(buf_.begin() + a, buf_.end())});
    drop();
    int64_t keep = keep_;
    for (const auto& w : cpm_wait_) keep = std::max(keep, len() - (w.first - off_));
    trim(keep);
    return true;
}

std::vector<Event> Receiver::feed(std::span<const double> x) {
    std::vector<Event> out;
    for (auto& it : feed_deferred(x)) {
        if (auto* r = std::get_if<DecodeRequest>(&it)) out.emplace_back(decode(std::move(*r), accept_));
        else if (auto* h = std::get_if<HeaderEvent>(&it)) out.emplace_back(std::move(*h));
        else if (auto* f = std::get_if<StreamFeed>(&it)) run(*f);
        else if (auto* q = std::get_if<PartialRequest>(&it)) {
            auto r = receive_partial(*q, accept_);
            if (!r) continue;
            const int ready = static_cast<int>(modem::ready_slots(*r).size());
            if (inc_ && inc_->start == q->header.start()) inc_->ready = std::max(inc_->ready, ready);
            if (ready > q->ready_before) out.emplace_back(PartialEvent{q->header, std::move(*r)});  // groups newly complete
        } else out.emplace_back(std::move(std::get<BurstEvent>(it)));
    }
    return out;
}

std::vector<Receiver::Item> Receiver::feed_deferred(std::span<const double> x_in) {
    std::vector<double> blanked;
    std::span<const double> x = x_in;
    if (blanker_) {
        blanked = (*blanker_)(x_in);
        x = blanked;
    }
    // 0.1 s block powers for the noise floor (feeds may be any size)
    {
        std::vector<double> sq(x.size());
        for (std::size_t i = 0; i < x.size(); ++i) sq[i] = x[i] * x[i];
        std::span<const double> rest = sq;
        while (!rest.empty()) {
            const auto take = std::min<std::size_t>(rest.size(), static_cast<std::size_t>(config::FS / 10 - pn_));
            if (front::enabled()) {  // the block's audio, for its GATE_CORE_HZ power (sense_gate)
                const auto from = x.size() - rest.size();
                blk_.insert(blk_.end(), x.begin() + static_cast<std::ptrdiff_t>(from),
                            x.begin() + static_cast<std::ptrdiff_t>(from + take));
            }
            ps_ += dsp::pairwise_sum(rest.first(take));
            pn_ += static_cast<int>(take);
            rest = rest.subspan(take);
            if (pn_ == config::FS / 10) {
                powers_.push_back(ps_ / pn_);
                gate_powers_.push_back(powers_.back());
                if (gate_powers_.size() > FLOOR_BLOCKS) gate_powers_.pop_front();
                if (front::enabled()) gate_core_push();
                if (powers_.size() > FLOOR_BLOCKS) powers_.pop_front();
                ps_ = 0.0;
                pn_ = 0;
            }
        }
    }
    buf_.insert(buf_.end(), x.begin(), x.end());
    fresh_ += static_cast<int64_t>(x.size());
    std::vector<Item> out;
    if (stream_) out.push_back(StreamFeed{stream_, std::vector<double>(x.begin(), x.end())});
    while (true) {
        if (!pending_) {
            // a burst's end is checked on every call; new preambles only every HOP samples
            if (len() < min_scan_ || fresh_ < HOP) break;
            fresh_ %= HOP;
            // digital silence has no noise to normalize by, and filter
            // ringing then reads as preambles
            {
                const auto tail = std::span<const double>(buf_).last(static_cast<std::size_t>(min_scan_));
                std::vector<double> sq(tail.size());
                for (std::size_t i = 0; i < tail.size(); ++i) sq[i] = tail[i] * tail[i];
                if (std::sqrt(mean(sq)) < SILENCE_RMS) {
                    present_ = blind_ = false;
                    trim(keep_);
                    for (auto& d : detectors_) d.d.restart_at(off_ + len());  // no noise level in silence: skip it
                    break;
                }
            }
            std::optional<Pending> p;
            if (front::enabled()) {
                p = find_front();
                if (!p && band_search) {  // a session peer's OFDM bursts without their fronts
                    try {
                        const auto st = stats();
                        p = Pending{modem::find_burst(buf_, bands_, &accept_, st.v)};
                    } catch (const modem::SyncError&) {
                    }
                    searched();
                    if (!p)
                        if (auto c = find_copy()) p = Pending{*c};  // the preamble faded: pilots and header copy
                }
            } else {
                try {
                    const auto st = stats();
                    p = Pending{modem::find_burst(buf_, bands_, &accept_, st.v)};
                    if (p->score() < SUSPECT_SCORE)
                        if (auto c = find_cpm()) p = Pending{*c};  // a strong CPM burst read as a weak OFDM header
                } catch (const modem::SyncError&) {
                    if (auto c = find_cpm()) p = Pending{*c};
                }
                searched();
                if (!p)
                    if (auto c = find_copy()) p = Pending{*c};  // the preamble faded: the frame pilots and header copy
            }
            if (!p && expected_)
                if (auto c = primed()) p = Pending{*c};
            if (p && p->start() + off_ <= last_start_) p.reset();  // the suspect burst just handled, still in the kept window
            if (!p) {
                if (sense) sense_on_air();
                else present_ = false;
                // (a waiting candidate's start is within it; and the expected window, while queued)
                trim(expected_ ? std::max(hold_, off_ + len() - expected_->lo) : hold_);
                break;
            }
            expected_.reset();
            p->shift(off_);
            pending_ = p;
            present_ = false;
            // BUSY at once on a clear header (or a copy lock: its pilots
            // passed already); a suspect one waits for its pilots
            pilots_ok_ = p->is_cpm() || p->copy() || p->score() >= SUSPECT_SCORE;
            confirmed_ = false;
            dark_ = 0;
            looked_ = false;
            out.push_back(HeaderEvent{*p, off_ + len()});
            if (stream_on_ && p->is_cpm() && !p->call()) {  // the buffer as decode() will read it (origin off_, untrimmed till then)
                Pending q = *p;
                q.shift(-off_);
                stream_ = std::make_shared<cpm::Stream>(buf_, q.cpm(), stream_pass_);
                out.push_back(StreamFeed{stream_, {}});
            }
        }
        const Pending p = *pending_;
        if (off_ + len() < p.end() + MARGIN) {
            partial(out, p);
            if (fresh_ >= HOP) {
                check_pilots();
                // the later-header search is for false locks: a confirmed burst skips it
                if (confirmed_) fresh_ %= HOP;
                else if (supersede(out)) continue;
                else if (release(out) || unconfirmed(out)) continue;
            }
            break;
        }
        DecodeRequest req;
        req.header = p;
        if (p.is_cpm()) {
            req.seg = buf_;
            req.at = off_;
            req.audio_lo = std::max<int64_t>(0, p.start() - off_);
            req.audio_hi = std::max(req.audio_lo, std::min(p.end() - off_, len()));
            req.stream = std::move(stream_);
            out.push_back(std::move(req));
            last_start_ = p.start();
            heard_to_ = p.end();
            // a CPM burst has no lead-out silence: with the sender's clock fast,
            // the next back-to-back burst's front begins before this one's
            // computed end (receiver.Receiver.feed)
            trim(len() - (p.end() - CPM_TAIL - off_));
            pending_.reset();
            continue;
        }
        const int64_t s0 = std::max<int64_t>(0, p.start() - MARGIN - off_);
        const int64_t s1 = std::clamp<int64_t>(p.end() + MARGIN - off_, s0, len());
        req.seg.assign(buf_.begin() + s0, buf_.begin() + s1);
        req.at = off_ + s0;
        req.head = p.start() - off_ - s0 + modem::receive_head(p.ofdm().band);
        req.audio_hi = s1 - s0;
        out.push_back(std::move(req));
        last_start_ = p.start();
        heard_to_ = p.end();
        // a better header inside this burst's span (it was a false lock, and
        // the real one began before it ended) is next, not trimmed away
        if (!confirmed_ && supersede(out, true)) {
            trim(len() - std::max<int64_t>(0, pending_->start() - MARGIN - off_));
            continue;
        }
        // a suspect burst may have claimed an end past a real preamble that
        // began inside it: keep the last search window (a confident one
        // keeps nothing of itself), and every CPM front waiting inside it
        int64_t cut = p.end() - off_;
        if (p.score() < SUSPECT_SCORE) {
            cut = std::min(cut, len() - keep_);
            for (const auto& w : cpm_wait_) cut = std::min(cut, w.first - off_);
        }
        trim(len() - std::max<int64_t>(0, cut));
        pending_.reset();
    }
    return out;
}

}  // namespace data2g::receiver
