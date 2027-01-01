// data2g/modem.py: the burst modem (header codes and ML decode, burst
// modulation, preamble/header search, the header-copy search, receive up
// to soft bits, decode). Timing arithmetic is in modem/timing.hpp.
//
// Results are structs where Python has dicts, typed there by TypedDicts of
// the same names (Lock, HeaderRead, Received, DataEstimate);
// bindings/bind_modem.cpp converts these to those keys. Positions are
// sample indices into the caller's buffer. Every function is reentrant:
// the only shared state is const tables built once (thread-safe statics).
#pragma once

#include <algorithm>
#include <array>
#include <complex>
#include <cstdint>
#include <memory>
#include <optional>
#include <span>
#include <string_view>
#include <utility>
#include <vector>

#include "equalizer/equalizer.hpp"
#include "generated/config.hpp"
#include "generated/modem.hpp"
#include "modem/timing.hpp"
#include "tables/predictor.hpp"
#include "util/mat.hpp"
#include "waveform/tx_stream.hpp"
#include "waveform/ofdm.hpp"
#include "waveform/sync.hpp"

namespace data2g::modem {

using cd = std::complex<double>;
using waveform::SyncError;
using Spec = config::Submode;

// Codewords per interleaving window (codes.spread_group): config::SPREAD_WINDOW frames, 0 the whole burst.
inline int spread_group(const Spec& s) {
    return config::SPREAD_WINDOW && s.frames_per_cw ? std::max(1, config::SPREAD_WINDOW / s.frames_per_cw) : 0;
}
// codes.spread_cells: the band's data cells per symbol, spread's rotation (config::CELL_ROTATE, #474).
inline int spread_cells(const Spec& s) { return config::CELL_ROTATE ? waveform::band(s.band).nc() : 0; }

double header_min_score(std::string_view band);  // HEADER_MIN_SCORE[band]; throws std::out_of_range
double pilot_noise(std::string_view band);       // PILOT_NOISE[band]
double pilot_pattern(std::string_view band);     // PILOT_PATTERN[band]

// Which headers a receiver takes beyond validity (modem.Accept). nullptr
// where a function takes `const Accept*` is Python's None.
struct Accept {
    std::vector<std::pair<const Spec*, int>> max_cw;  // (submode, most codewords per burst)
    double min_score = 0.0;

    // names empty: every submode. A submode that can't fit one codeword in max_secs is left out.
    static Accept of(std::span<const std::string_view> names = {}, std::optional<double> max_secs = {},
                     double min_score = 0.0);
    std::vector<std::string_view> bands() const;  // sorted
};

// --- header ---------------------------------------------------------------

int crc6(int v);  // CRC-6 over 10 bits, seeded with PROTOCOL_VERSION ^ PROFILE_TAG
std::span<const std::uint16_t> header_cols(std::string_view band);  // the code's column masks
std::vector<std::uint8_t> codeword(int word, std::string_view band);  // 16-bit word -> coded header bits
// Throws std::invalid_argument unless 1 <= n_cw <= config::max_codewords(band) and the index fits.
std::vector<std::uint8_t> header_bits(int submode, int n_cw, std::string_view band = "w");
std::vector<int> valid_words(std::string_view band, const Accept* accept = nullptr);
// The ML correlation with each valid word, float32 as in Python: summed in
// double (a Walsh-Hadamard transform, the CRC being affine), then rounded.
// numpy's BLAS sums in float32 in its own order, so values differ by a few
// ulps. Reentrant; the cost no longer grows with the number of valid words.
std::vector<float> header_corr(std::span<const double> soft, std::string_view band, const Accept* accept = nullptr);

// Dedicated CONNECT header words (modem.CONNECT_HEADER, docs/pending-header.md): spare
// pseudo-submode indices whose n_cw field carries a hash of the destination call.
struct ConnectHeader {
    std::string_view band;
    int index = 0;
    std::string_view mode;
    int bits = 0;
};
std::optional<ConnectHeader> connect_header_for(std::string_view mode);
std::optional<int> connect_hash_of(int word, std::string_view band);

struct Header {
    int word = 0;
    const Spec* spec = nullptr;
    int n_cw = 0;
    double score = 0.0;
};
// ML over the valid words; the first of equal correlations wins (np.argmax).
Header decode_header(std::span<const double> soft, std::string_view band = "w", const Accept* accept = nullptr);

// --- transmit -------------------------------------------------------------

// The station's radio path on the FM profile (modem.py TX_PATH; config FM_*): "mic"
// (the default) or "flat". What the transmitter sends; the receiver never needs it.
// HF ignores it. An empty tx_path argument below means this setting.
std::string_view tx_path();
void set_tx_path(std::string_view path);  // throws std::invalid_argument unless "mic" or "flat"

// Codeword payloads -> unit-RMS audio (FM mic path: the top modes quieter,
// config::FM_MIC_GAIN). rvs empty: all 0.
std::vector<double> modulate(std::span<const std::vector<std::uint8_t>> payloads, const Spec& spec,
                             std::span<const int> rvs = {}, std::string_view tx_path = {},
                             std::optional<int> connect_hash = std::nullopt);
// modem.with_front: under the universal front (front::enabled(), HF) the sync band's front ahead of the lead-in,
// at a typical burst's peak (front_level). modulate adds it; modulate_bits stays front-free (_sc_cal reads it at fixed offsets).
std::vector<double> with_front(std::vector<double> y, const Spec& spec);
// modem.full_level: HF, the envelope level of a burst's audio (modulate_bits) sent at full scale
// (arq::full_scale): its clip threshold plus the mode's TX regrowth.
double full_level(const Spec& spec);
// config.ace_gain: the mode's measured ACE clip gains at its clip setting, nullptr if none (the projector then
// estimates them from the burst, which can't stream).
const tables::AceGain* ace_gain(const Spec& spec);
// modem.front_level: a front's envelope peak in the same units, a typical burst's peak.
double front_level(const Spec& spec);
// The sound card's audio of modulate_bits (HF, mic path) with its front, scaled by `gain` (arq::full_scale's)
// and built a piece at a time (waveform::TxStream, streaming TX #412); nullptr where it can't stream (FM,
// ACE without a measured gain (ace_gain), a short burst): build it whole.
std::unique_ptr<waveform::TxStream> tx_stream(std::span<const std::uint8_t> bits, const Spec& spec,
                                              std::optional<int> connect_hash, bool front, double gain);
// Coded bits in burst order (codes::spread) -> unit-RMS audio.
std::vector<double> modulate_bits(std::span<const std::uint8_t> bits, const Spec& spec,
                                  std::string_view tx_path = {}, std::optional<int> connect_hash = std::nullopt);
// (n_f * 5, nc) data symbols -> the unclipped burst waveform.
std::vector<double> burst_waveform(const Mat<cd>& data, const Spec& spec,
                                   std::optional<int> connect_hash = std::nullopt);
// First sample of each data symbol of a burst of n_f data frames (ace_cells' `full`[:, 0]).
std::vector<std::int64_t> ace_cells(const Spec& spec, int n_f);

// --- receive --------------------------------------------------------------

double bin_phase_step(std::span<const cd> h);

// --- scattered pilots (config.SC_BANDS: HF 6-symbol OFDM bands w, w48, n10, n4) --------------------------------
//
// Wide bands (w, w48, nc >= 24) carry frame-staggered intra-frame combs (fk3d2: K=3, symbols 0/2/4, comb fa % 3)
// estimated by the Slepian-mode separable 2-D LMMSE; narrow bands (n10, n4) carry one pilot per carrier per frame
// (gold). The header closes with a pilot of its own (timing.hpp's hosts) and a header-copy frame opens and closes
// on conj(pilot) (copy_open).
inline constexpr int SC_COPY_DECIM = 2;  // CombStream decimation (2 is Nyquist-exact on w/w48)
// Whether a burst of n_f data frames of `spec` carries scattered pilots (modem.sc_spec).
bool sc_spec(const Spec& spec, int n_f);
// Intra-frame comb spec (k2d3, fk2d3, fk3d2 on wide bands nc >= 24): carrier stride K, pilot symbols in a frame,
// frame period in combs (modem._sc_intra_spec).
struct ScIntra {
    int K = 0;
    std::array<int, 3> syms{};
    int n_syms = 0;
    int n_combs = 0;
};
std::optional<ScIntra> sc_intra_spec(int nc);
int sc_period(int nc);
// A frame's (6, nc) cells, flat (modem.sc_cells / sc_frame_cells): the pilots' (ascending), their carriers, the data
// cells' in sending order, per carrier its pilot's cell (own empty for intra-frame comb layouts).
struct ScCells {
    std::vector<int> P, PK, Dc, own;
};
const ScCells& sc_cells(int nc);
const ScCells& sc_frame_cells(int nc, int f = 0);
bool sc_combs(int nc);  // the pilots are k3d2's three combs (modem._sc_combs)
// The symbol opening and closing a scattered-pilot band's header-copy frame (modem.copy_open, copy_close).
std::vector<cd> copy_open(const waveform::Band& b);
// Per on-air frame (and the closing pilot) and carrier, the symbol its pilot is in (modem._sc_pil); empty off a
// scattered-pilot band. For intra-frame comb layouts, sc_pil_intra returns both (sym, carrier) matrices.
Mat<int> sc_pil(std::string_view band, int n_air, std::optional<int> kc);
std::pair<Mat<int>, Mat<int>> sc_pil_intra(std::string_view band, int n_air, std::optional<int> kc);
// n bytes of splitmix64, state its counter (modem._cal_payload): payloads both languages make the same, for
// _sc_cal's calibration and arq/phy.peak_db's burst on a scattered-pilot band.
std::vector<std::uint8_t> sc_payload(int n, std::uint64_t& state);
// What a decision-directed pass needs of a scattered-pilot burst (receive()'s "sc"), in the pilots' units.
struct ScInfo {
    std::vector<int> norm;  // the data frames' on-air indices
    Mat<cd> h;              // (n_f * 5, nc): the joint estimate at the data cells, sending order
    Mat<double> mse;
    Mat<cd> full, ls;       // the whole pilot symbols (_sc_full), the scattered pilots' LS (n_f, nc)
    double n0_y = 0.0;
    int n_air = 0;
};

struct Frames {
    Mat<cd> raw;  // (n_f * 6, nc): frame f, symbol s at row f * 6 + s
    Mat<cd> hp;   // (n_f + 1, nc) pilots, the closing one last
    std::vector<double> steps;  // (n_f + 1,)
    std::vector<std::int64_t> slips;  // (n_f + 1,): each frame's timing jump (modem._find_slip), samples
};
// steps_in / slips_in: replay a previous run's steps / slips (searched for
// only when neither is given). Throws SyncError past the buffer. pil (sc_pil):
// scattered pilots, each carrier's own read for hp and the drift (no slip
// search); close_at: a scattered-pilot band's copy frame (opens on copy_open).
Frames demod_frames(std::span<const cd> z, std::int64_t p, int n_f, int shift, double phi_ref,
                    std::span<const double> steps_in = {}, std::string_view band = "w",
                    std::span<const std::int64_t> slips_in = {}, const Mat<int>* pil = nullptr,
                    std::optional<int> close_at = {}, const Mat<int>* pil_k = nullptr, bool pilots_only = false,
                    bool need_copy_close = false);

struct HeaderRead {
    Header hdr;
    bool valid = false;  // false: under the floor (Python's hdr None)
    bool pending_copy = false;
    Mat<cd> y, y_all;   // header data symbols; every header symbol
    std::vector<cd> h_pre, h_first;
    std::int64_t p0 = 0, start = 0;
    std::string_view band;
    double n0_pre = 0.0;
    std::vector<double> n0_pre_k;
};
HeaderRead read_header(std::span<const cd> z, std::int64_t start, std::string_view band = "w",
                       const Accept* accept = nullptr);
// nullopt: the copy frame is not yet in z.
std::optional<std::vector<double>> copy_llr(std::span<const cd> z, std::int64_t p, std::string_view band, int n_hdr);

// A band's precomputed detection statistic (sync::StreamDetector) for the buffer's starts.
struct BandStat {
    std::string_view band;
    const Mat<double>* S;
    std::int64_t col0 = 0;  // S's first column is this start (the earlier ones: already searched)
    // nothing in it reaches the band's preamble threshold (StreamDetector::peak): skipped, S not built
    bool quiet = false;
};

struct BestHeader {
    HeaderRead hd;
    waveform::Acquisition acq;
    std::shared_ptr<const std::vector<cd>> z;  // z0 corrected by acq.freq_offset (shared: find_burst never copies it)
};
// bands empty: accept's (sorted) or SYNC_BANDS. Throws SyncError. final (with
// complete false): z0 is the head of a burst that has wholly arrived, so
// nothing waits (modem.py _best_header).
BestHeader best_header(std::span<const cd> z0, std::span<const std::string_view> bands = {}, bool complete = true,
                       const Accept* accept = nullptr, std::span<const BandStat> stats = {}, bool final = false);

struct CopyRef {
    int word = 0;
    std::int64_t pc = 0;  // the copy frame's first sample
};
// find_burst's / find_copy's dict: where a burst is.
struct Lock {
    const Spec* spec = nullptr;
    int n_cw = 0;
    std::int64_t start = 0, end = 0, p0 = 0;
    double score = 0.0;
    std::string_view band;
    double cfo = 0.0;
    std::optional<CopyRef> copy;      // set by find_copy
    std::optional<int> connect_hash;  // set for CONNECT_HEADER words (docs/pending-header.md)
    // a universal front's lock (front.hpp): its transmission's first sample, the front's (receiver::Receiver)
    std::optional<std::int64_t> head;
};
Lock find_burst(std::span<const double> x, std::span<const std::string_view> bands = {},
                const Accept* accept = nullptr, std::span<const BandStat> stats = {});
// `pattern`: also the pilot pattern over those frames (modem.pilot_coherence's pattern=True)
std::vector<double> pilot_coherence(std::span<const double> x, const Lock& lock, int n_max = 8, bool latest = false,
                                    double* pattern = nullptr);
// C and level both given (StreamDetector.C rows for x's starts, its level) or
// neither. peak: the normalized pilot peak, if one was computed (find_copy.peak).
std::optional<Lock> find_copy(std::span<const double> x, std::string_view band, const Accept* accept = nullptr,
                              const Mat<cd>* C = nullptr, std::optional<double> level = {}, double* peak = nullptr);
// The same from C's pair products (modem.find_copy's D: StreamDetector::products_from rows, each `dcols` long, used
// in place; empty: compute them, as C == nullptr).
// `fold`: step 1's fold of D's whole frames, if kept running (FoldTrack; `fold_shift` is its column shift a % FRAME_SAMPLES).
std::optional<Lock> find_copy(std::span<const double> x, std::string_view band, const Accept* accept,
                              std::span<const cd* const> D_rows, std::size_t dcols, std::optional<double> level,
                              double* peak = nullptr, const Mat<cd>* fold = nullptr, std::size_t fold_shift = 0);
// modem.CombStream: find_copy's coherent comb outputs (scattered pilots) kept for a stream, each start's computed
// once as audio is fed; per fed chunk each bin's noise level, the median of the last CHUNKS; pair products extended
// as asked and kept KEEP_BEHIND past a trim.
class CombStream {
public:
    static constexpr int CHUNKS = 8;
    static constexpr std::int64_t KEEP_BEHIND = 4000;
    explicit CombStream(std::string_view band);
    void reset();
    void restart_at(std::int64_t pos);
    void skip_to(std::int64_t pos);  // as StreamDetector::skip_to (modem.py CombStream.skip_to)
    // `full`: optional StreamDetector on the same band whose kept full-band correlation C_full lets us derive
    // the last comb via C_{K-1} = sqrt(K) * C_full - sum_{c < K-1} C_c (saving 1/K of the comb IFFTs).
    void feed(std::span<const cd> z, const waveform::StreamDetector* full = nullptr);
    bool can_use_full() const { return can_use_full_; }
    int decim() const { return decim_; }
    std::int64_t tail_size() const { return static_cast<std::int64_t>(tail_.size()); }
    void trim(std::int64_t start);
    std::optional<double> level() const;
    std::vector<double> row_levels() const;  // per CFO bin, level()'s before its min (find_copy's row_level)
    struct Products {
        std::int64_t start;
        std::vector<const cd*> rows;
        std::size_t cols;
    };
    Products products_from(std::int64_t start);  // pair products for stream starts from max(start, c0)
    Products kept_products();                    // every pair product kept, from d0
    std::int64_t fed = 0, c0 = 0, d0 = 0;
    std::int64_t lag = 0;  // a start's output needs this and M samples after it

private:
    void extend();
    std::string_view band_;
    std::optional<ScIntra> intra_;
    bool can_use_full_ = false;
    std::vector<double> full_weights_;
    int decim_ = 1;
    std::vector<double> freqs_;
    std::vector<int> js_;
    std::vector<std::vector<cd>> filters_;
    std::vector<cd> tail_;
    std::vector<std::vector<cd>> C_, D_;
    std::size_t c_off_ = 0, d_off_ = 0;
    std::int64_t c_head_ = 0;  // stream index of C_[i][c_off_] (advances past c0 as extend() drains consumed cols)
    std::vector<std::vector<double>> levels_;
};
// find_copy(comb=True) from a CombStream's pair products (x from their first start), its level and running fold.
std::optional<Lock> find_copy_comb_stream(std::span<const double> x, std::string_view band, const Accept* accept,
                                          std::span<const cd* const> D_rows, std::size_t dcols, double level,
                                          double* peak = nullptr, const Mat<cd>* fold = nullptr,
                                          std::size_t fold_shift = 0, int decim = 1,
                                          std::span<const double> row_level = {});
// modem.FoldTrack: the pilot fold kept running over a window of a stream's pair products that slides forward, per
// CFO bin and absolute frame phase; entering products added and leaving ones subtracted in stream order, a frame
// phase's run at a time, summed afresh every RENEW folds or when the window moves any other way.
class FoldTrack {
public:
    static constexpr int RENEW = 64;
    void reset() {
        have_ = false;
        lo_ = hi_ = 0;
        n_ = 0;
    }
    // the window [lo, hi) of stream starts (D: pair products from stream start a, dcols of them, covering it;
    // period: columns per frame, FRAME_SAMPLES / decim)
    const Mat<cd>& fold(std::span<const cd* const> D_rows, std::size_t dcols, std::int64_t a, std::int64_t lo,
                        std::int64_t hi, std::size_t period = config::FRAME_SAMPLES);

private:
    void acc(std::span<const cd* const> D_rows, std::int64_t a, std::int64_t u0, std::int64_t u1, bool add,
             std::size_t period);
    Mat<cd> R_;
    bool have_ = false;
    std::int64_t lo_ = 0, hi_ = 0;
    int n_ = 0;
};
// modem.presence_window / fold_presence / presence_verdict / pilot_presence / fold_verify / pilot_present:
// Receiver.data2g_on_air's OFDM reading (Stage 1 running fold + Stage 2 known-pilot verification).
inline constexpr double PRESENCE_CONTRAST_N4_SCALE = 0.75;
std::vector<double> copy_row_weights(std::span<const double> row_level, int n_combs);
std::pair<std::int64_t, int> presence_window(std::size_t dcols, std::int64_t window, int decim = 1,
                                             int pad_frames = COPY_PAIRS);
std::pair<double, double> fold_presence(const Mat<cd>& fold, double level, int m,
                                        std::span<const double> row_w = {}, bool demean = false);
bool presence_verdict(double peak, double contrast, int m, std::string_view band = {});
std::pair<double, double> pilot_presence(std::span<const cd* const> D_rows, std::size_t dcols, double level,
                                         std::int64_t window);
bool fold_verify(std::span<const double> x, std::string_view band, const Mat<cd>& fold, std::int64_t fold_phase0 = 0,
                 int decim = 1, std::span<const double> row_w = {});
bool pilot_present(std::span<const cd* const> D_rows, std::size_t dcols, double level, std::int64_t window,
                   std::span<const double> x = {}, std::string_view band = {}, int decim = 1,
                   std::int64_t stream_lo = 0, std::span<const double> row_w = {});
std::vector<double> cfo_aliases(cd d, double centre, int lag = config::FRAME_SAMPLES);
HeaderRead copy_header(std::span<const cd> z, const Lock& lock);

// equalizer::Estimate scaled to the data's channel (data_channel's dict).
struct DataEstimate : equalizer::Estimate {
    double clip_ratio = 0.0, gain = 1.0;
    std::string_view band;
};
// config.clip_consts: gain by frame count, the default, the clip-noise ratio.
struct ClipConsts {
    std::vector<std::pair<int, double>> gains;
    double gain = 1.0, ratio = 0.0;

    double gain_for(int n_frames) const {  // the data's gain in a burst of n_frames
        double g = gain;
        for (const auto& [k, v] : gains)
            if (k == n_frames) g = v;
        return g;
    }
};
ClipConsts clip_consts(const Spec& spec);       // receive()'s
ClipConsts clip_consts(std::string_view band);  // config.CLIP[band]
// clip nullptr: config.CLIP[band]. n_frames < 0: len(h_pilot) - 1.
DataEstimate data_channel(const Mat<cd>& h_pilot, equalizer::Support support, std::string_view band = "w",
                          double n0_pre = equalizer::INF, const ClipConsts* clip = nullptr,
                          std::span<const double> n0_pre_k = {}, int n_frames = -1);

struct Received {
    const Spec* spec = nullptr;
    int n_cw = 0;
    Mat<cd> raw;  // (n_f * 6, nc) data frames (the header copy's dropped), row f * 6 + s
    DataEstimate est;
    waveform::Acquisition acq;
    std::string_view band;  // the data band
    Mat<cd> hp;             // (frames on air + 1, nc), the copy frame's pilot included
    std::optional<int> kc;
    double cfo = 0.0;
    std::int64_t p0 = 0;
    int shift = 0;
    std::vector<double> steps;
    std::vector<std::int64_t> slips;  // Frames::slips
    double phi_ref = 0.0;
    equalizer::Support support;  // the estimate's (noise-gated), after the shift
    equalizer::Support seen_support;  // ungated: the window shift's, the reported delay's
    std::int64_t preamble_start = 0;
    double score = 0.0;
    int frames_in = -1;  // data frames received (receive's partial: fewer than the burst's); -1: all
    std::shared_ptr<const ScInfo> sc;  // scattered pilots (sc_spec): raw's row 0 is then each frame's own pilots'
                                       // LS times the pilot, rows 1..5 its data cells in sending order
    int n_frames() const { return n_cw * spec->frames_per_cw; }
    bool partial() const { return frames_in >= 0 && frames_in < n_frames(); }
};
// head: the preamble and header lie in x[:head]. copy: find_copy's lock. Throws SyncError.
// partial: x holds the burst only so far (decoding while it arrives): the air frames whose closing pilot is in,
// frames_in data frames of them; ready_slots names the slots to decode. Throws SyncError before a whole frame.
Received receive(std::span<const double> x, std::span<const std::string_view> bands = {},
                 const Accept* accept = nullptr, std::optional<std::int64_t> head = {}, const Lock* copy = nullptr,
                 bool partial = false);
double resolve_alias(double fine, double coarse);
// modem.sc_refine: the decision-directed re-estimate of a scattered-pilot burst (r.sc): data cells z with inverse
// variances w ((n_f * 5, nc) as est.h, the pilots' units) -> h, mse, the pilots' units.
std::pair<Mat<cd>, Mat<double>> sc_refine(const Received& r, const Mat<cd>& z, const Mat<double>& w);
// Empties the joint estimate's weights cache (modem._SC_WEIGHTS.clear()): benchmarks' cold start.
void sc_clear_weights();
// modem.find_front: the Lock of the burst behind a universal front whose audio starts at `start`
// (front::ofdm_end): the preamble refines timing and CFO from the front's, then its own header is read.
// x must hold head_samples(band) from the preamble. Throws SyncError if the header fails.
Lock find_front(std::span<const double> x, std::int64_t start, double cfo, std::string_view band,
                const Accept* accept = nullptr);
// receive(known=...): a burst whose start, CFO, submode and length the receiver knows (data2g.bulk, _sc_cal): no
// search, the header not read for its word. Throws SyncError past the buffer.
Received receive_known(std::span<const double> x, std::int64_t start, double cfo, const Spec& spec, int n_cw);
Received receive_front(std::span<const double> x, std::int64_t start, double cfo, std::string_view band,
                       const Accept* accept = nullptr);

// var (rows, nc): n0_k (n0 if empty) per carrier + clip_ratio |h|^2.
Mat<double> noise_var(const Mat<cd>& h, const DataEstimate& est);
// Per data symbol (h's rows), factors >= 1 for var: data2g.modem.symbol_noise_scale (config::SYMBOL_NOISE).
std::vector<double> symbol_noise_scale(const Received& r, const Mat<cd>& h, const Mat<double>& var);
// noise_var plus the estimate's MSE, times symbol_noise_scale when config::SYMBOL_NOISE (Python's _data_var).
Mat<double> data_var(const Received& r, const DataEstimate& est);
// LLRs of raw's data symbols (rows f * 6 + 1..5) given h, var (n_f * 5, nc).
std::vector<double> soft_bits(const Mat<cd>& raw, const Mat<cd>& h, const Mat<double>& var, const Spec& spec);
// raw's symbols for est.h's row `row` (frame * 5 + data symbol): past each frame's pilot.
inline const cd* data_row(const Mat<cd>& raw, std::size_t row) {
    return raw[row / config::DATA_SYMS_PER_FRAME * config::SYMS_PER_FRAME + 1 + row % config::DATA_SYMS_PER_FRAME];
}
// (n_cw, coded_bits) soft bits in mapping order on est (r.est, or arq/phy's DD re-estimate): noise_var plus the
// estimate's mse, soft_bits, codes::despread.
Mat<double> burst_soft(const Received& r, const DataEstimate& est);
inline Mat<double> burst_soft(const Received& r) { return burst_soft(r, r.est); }
// The data cells (flat index over the whole burst's (frames, 5, nc)) holding `slot`'s symbols, in its order.
std::vector<std::size_t> slot_cells(const Received& r, int slot);
// The slots whose every symbol is in the frames received (r.frames_in), `margin` frames short of the last so each
// has a pilot after it; a complete burst's are all.
std::vector<int> ready_slots(const Received& r, int margin = 1);
// symbol_noise_scale on est (data_var's factors), empty without config::SYMBOL_NOISE: slot_soft's, made once per estimate.
std::vector<double> soft_scale(const Received& r, const DataEstimate& est);
// burst_soft(r, est)'s row `slot` alone: codes::spread deals codeword symbols round-robin, so the slot's are every
// n_cw-th of the burst's (of its window's). On a partial burst, a ready_slots one. scale: soft_scale(r, est).
std::vector<double> slot_soft(const Received& r, const DataEstimate& est, int slot, std::span<const double> scale);
inline std::vector<double> slot_soft(const Received& r, const DataEstimate& est, int slot) {
    const auto s = soft_scale(r, est);
    return slot_soft(r, est, slot, s);
}
// Pilot SNR (dB) on `band`'s carriers, in the SNR_REF_BW_HZ convention.
double snr_db(const equalizer::Estimate& est, std::string_view band);
// On-air seconds from the first frame pilot, the header copy's frame accounted for.
struct SymbolTimes {
    Mat<double> rows;             // (n_f, 5): each data symbol, as est.h's rows
    std::vector<double> pilots;   // each of hp's pilots
};
SymbolTimes symbol_times(const Received& r);
// raw's data symbols divided by r.est.h (0 where h is): what soft_bits holds against the
// constellation, for a display. Frame by frame, carrier fastest.
std::vector<cd> equalized(const Received& r);
// A live view of a burst still arriving: one on-air frame's data symbols, each divided by the
// channel read off the frame's own pilot and the next one's, linear between them, and by spec's
// clip gain for a burst of n_f frames. x: the frame's FRAME_SAMPLES and the next pilot's NSYM,
// from the frame's start; cfo: the lock's. No residual CFO, timing tracking, delay window or
// smoothing across frames, so rougher than equalized(receive()).
inline constexpr int PREVIEW_SAMPLES = config::FRAME_SAMPLES + config::NSYM;
std::vector<cd> preview_frame(std::span<const double> x, double cfo, const Spec& spec, int n_f, int air_frame = 0);

struct Burst {
    const Spec* spec = nullptr;
    std::vector<std::vector<std::uint8_t>> payloads;
    std::vector<bool> crc_ok;
    double freq_offset = 0.0;
    std::int64_t preamble_start = 0;
    double snr_db = 0.0;
    Mat<double> soft;  // (n_cw, coded_bits), mapping order
};
Burst decode_received(const Received& r);
Burst demodulate(std::span<const double> x, std::span<const std::string_view> bands = {},
                 const Accept* accept = nullptr);

}  // namespace data2g::modem
