// data2g/arq/policy.py: the gear shifter (docs/arq.md §8), one per station.
// GearShifter is the model; GearPolicy (below) is its link.Policy, the
// methods policy.py's GearShifter has for the link and the session.
// policy.py's study toggles are Python only: here their defaults (no
// dropped modes, BIAS_MAX 6; noise_rule and cpm_floor_on are fields).
#pragma once

#include <array>
#include <functional>
#include <map>
#include <optional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "arq/link.hpp"
#include "generated/config.hpp"
#include "arq/modes.hpp"
#include "arq/predictor.hpp"
#include "arq/session.hpp"  // LINK_LOST_S

namespace data2g::arq {

inline constexpr std::array<double, 4> SIZE_S = {1.0, 3.0, 6.0, 12.05};
inline constexpr double TURN_S = 1.3;
inline constexpr double TIMEOUT_S = 1.0 + 1.0 + 1.5;
inline constexpr double PREV_MAX_S = 30.0;
inline constexpr double BIAS_STEP = 1.0, BIAS_MAX = 6.0;
inline constexpr double DUP_BELOW = 0.9;
inline constexpr double CPM_SIZE_SCALE = 4.0;
inline constexpr double CPM_MAX_S = 24.0;  // ... but at most this long
inline constexpr double T_RECOVER_S = TIMEOUT_S + 2 * 5.0;  // a timeout, a robust poll and its reply
inline constexpr double LOST_LINK_COST_S = 300.0;
inline constexpr double REPLY_HOLD_MARGIN_S = 0.5;
// nods since the last measured burst before my reply asks for a non-CPM one (policy.py NOD_PROBE_AFTER, issue #460)
inline constexpr int NOD_PROBE_AFTER = 3;
inline constexpr double NOISE_RULE = 1.0;  // the noise rule's tail weight (policy.py NOISE_RULE)
// the data ladder (policy.py): after LADDER_AFTER data bursts lost in a row,
// data only in modes LADDER_STEP_DB more robust on every channel
inline constexpr int LADDER_AFTER = 2;
inline constexpr double LADDER_STEP_DB = 3.0;
inline constexpr std::size_t ENERGY_HIST = 4;  // the energy inputs' window: the peer's last bursts
// The CPM floor (policy.py CPM_FLOOR; off by default, cpm_floor_on): data in CPM modes only
// while the median snr_est of the peer's last CPM_FLOOR_HIST bursts is under
// CPM_FLOOR_SNR_DB and their median spread_est at least CPM_FLOOR_SPREAD_HZ.
inline constexpr std::size_t CPM_FLOOR_HIST = 3;
inline constexpr double CPM_FLOOR_SNR_DB = -4.0;
inline constexpr double CPM_FLOOR_SPREAD_HZ = 1.0;
inline constexpr double FLOOR_CPM_SPREAD_HZ = 3.0;  // policy.py: a CPM burst in the floor's spread condition
inline constexpr double UNMEASURED_SPREAD_HZ = config::DEFAULT_SPREAD_HZ;  // what the equalizer reports unmeasured (policy.py)
// per mode, its 10% codeword failure SNR on awgn, mpg, mpp, mpd; throws for an unknown mode
const std::array<double, 4>& mode_thresholds(std::string_view submode);
inline constexpr int CTL_BYTES = 12;
// FM has no n4 and no CPM (plan Q2): its 500 Hz rungs stand in (policy.py)
inline constexpr std::string_view ALT_POLL = config::PROFILE == "fm" ? "n10-ack-4f" : "n4-ack-8f";  // escalation 2's mode
inline constexpr int ROBUST_ESCALATION = 4;  // from here on ROBUST_CONNECT
inline constexpr std::string_view ROBUST_CONNECT = config::PROFILE == "fm" ? "n10-qpsk-r1/5" : "fsk16r25-r1/2";
// policy.py: in a session on fast fading; FM has no CPM modes, so its robust mode stays ROBUST_CONNECT
inline constexpr std::string_view ROBUST_FAST = config::PROFILE == "fm" ? ROBUST_CONNECT : "fsk8r50-r1/3";
inline constexpr std::string_view ROBUST_WIDE = config::PROFILE == "fm" ? ROBUST_CONNECT : "fsk8w50-r1/2";
inline constexpr int ROBUST_CONNECT_TRIES = 3;  // connect retries in ROBUST_CONNECT before ROBUST_WIDE ("RRRWW")
inline constexpr double ROBUST_FAST_SPREAD_HZ = 6.0;
// policy.py FAST_OFDM_*: OFDM data (LDPC) modes' P(usable) logit shifted while the
// peer's median spread_est is at least FAST_OFDM_SPREAD_HZ (#368)
inline constexpr double FAST_OFDM_SPREAD_HZ = 20.0;
inline constexpr double FAST_OFDM_LOGIT = -4.0;
struct Robust {
    std::string_view connect, fast;  // policy.py's ROBUST_CONNECT and ROBUST_FAST
    std::vector<std::string_view> connects;  // ROBUST_CONNECTS: the retries' modes ("RRRWW")
    std::vector<std::string_view> modes;     // ROBUST_MODES: connect, fast and wide, each once
};
const Robust& robust();
bool is_robust(std::string_view submode);  // in ROBUST_MODES
// policy.py: a session connected by a robust retry starts at the robust floor only if the caller's
// CONNECT_ACK read under this SNR or at least this spread (GearShifter::weak_path)
inline constexpr double ROBUST_START_SNR_DB = -6.0;
inline constexpr double ROBUST_START_SPREAD_HZ = 6.0;
// policy.py: such a session's caller asks for its first data only in modes whose steady-channel threshold
// is at most the measured snr_est plus this, and for its control twice (GearShifter::start_bound)
inline constexpr double ROBUST_START_DATA_MARGIN_DB = 2.0;
// policy.py HARQ_BOOST_STEP_DB: quantization step (dB) for harq_boost_db in recommend() (<= 32 levels over 0..8 dB)
inline constexpr double HARQ_BOOST_STEP_DB = 0.25;

std::string_view fallback(int cap);
std::string_view connect_mode(int cap, int tries = 0, bool last = false, bool const_env = false);
int ctl_slots(const Mode& m);
int slots_for(const Mode& m, double seconds, bool data = true, bool dup = false, bool front = true);

// What the shifter reads from its link.Station (policy.py StationView, which
// also carries the timeouts its Python-only link history reads).
struct StationView {
    int cap = 2;
    bool pending = true;  // tx.pending()
    std::optional<int> peer_recommend, peer_reply_recommend;
    int peer_size_hint = 1;
    bool peer_wants_dup = false;
    bool chat = false;     // station.chat or station.peer_chat
    std::int64_t peer_queued = 0;
    std::int64_t held = 0;         // codewords held beyond the cumulative ACK: len(rx.buf)
    int misses = 0;
    int esc_floor = 0;
    bool last_rx_data = true;  // the peer's last burst carried data (expected_reply)
    std::optional<double> tx_end;  // when my burst being built should end (Station::tx_end; nullopt: gap_s)
    std::optional<std::string> rx_mode;  // submode of buffered / HARQ codewords (rx.submode)
    std::vector<std::vector<RxSide::HarqTx>> harq;  // per missing seq above rx.cum, its stored receptions
};

struct GearRecommendation {  // link.hpp has Recommendation (the Policy's)
    int data, hint, reply;
};

class GearShifter {
public:
    struct Heard {
        Measured m;
        std::string band;
        double at = 0.0;
    };
    struct LogEntry {
        std::string data;
        int hint;
        std::string reply;
    };
    using Map = std::map<std::string, double, std::less<>>;

    std::optional<double> noise_rule = NOISE_RULE;  // nullopt: off (DATA2G_NOISE_RULE=off)
    double gap_s = 2.5;  // the gap input without a clock (StationView::tx_end nullopt: KISS, tests)
    bool use_cpm = true;
    // this station can only transmit constant-envelope (CPM/FSK) modes (issue #211, HF only)
    bool tx_const_env = false;
    // the connected peer advertised REQ_TX_CONST_ENV: recommend only CPM/FSK modes to it (HF only)
    bool peer_const_env = false;
    // my link's OFDM bursts carry the universal front (front.hpp): false once my peer advertised CAP_NOFRONT
    // (the session sets it, Policy::set_front)
    bool front = true;
    // the peer's OFDM bursts to me carry it: false once I advertised CAP_NOFRONT (Policy::set_rx_front;
    // recommend() sizes and predicts the peer's bursts by it, my reply by `front`), as policy.py's
    bool rx_front = true;
    double min_success = 0.0;
    std::optional<Measured> measured;  // the peer's last burst
    std::string measured_band = "w";
    double measured_at = 0.0;
    int nod_run = 0;  // nods heard since the last measured burst
    int probe_next = NOD_PROBE_AFTER;  // nod_run at which my reply asks for a measured (non-CPM) one
    std::optional<std::string> heard;  // the submode of the peer's last burst
    // policy.py robust_mode: in a session, the robust control mode: robust().fast if the peer's last measured
    // spread_est says fast fading, else robust().connect
    std::string_view robust_mode() const {
        const bool fast = last_spread && *last_spread >= ROBUST_FAST_SPREAD_HZ;
        return fast ? arq::robust().fast : arq::robust().connect;
    }
    int data_lost = 0;  // bursts lost in a row in the data mode I recommended (LADDER_AFTER)
    std::optional<std::array<double, 4>> ceiling;  // the data ladder: per channel, the highest threshold data may have
    std::optional<std::array<double, 4>> ladder_top;  // the thresholds of the mode whose losses started it
    bool ladder_left = false;  // just climbed off the ladder: one data burst lost puts it back
    std::optional<Heard> prev;  // the peer burst before the last
    Map bias, bias_burst;
    bool want_dup = false;
    std::map<std::string, std::pair<double, double>, std::less<>> predicted;
    bool peer_had_data = true;
    // started at the robust floor and no data burst of the peer's usable yet (policy.py start_bound)
    bool start_bound = false;
    std::vector<LogEntry> log;
    std::vector<double> spreads;  // the peer's last bursts' spread_est (tables::OUTCOME_GATE_HIST)
    std::vector<double> n0_spreads;  // the peer's last bursts' n0_spread_db (FM's regime input)
    std::vector<double> floor_spreads;  // as spreads, a CPM burst's FLOOR_CPM_SPREAD_HZ (cpm_floor; CPM_FLOOR_HIST)
    // the peer's last measured (not defaulted) spread_est: a defaulted reading
    // takes it instead (policy.py SPREAD_CARRY)
    std::optional<double> last_spread;
    std::optional<double> heard_spread;  // the last burst's own spread_est; nullopt: unmeasured (weak_path)
    std::vector<double> energies;  // the peer's last ENERGY_HIST bursts' energy SNR, dB (policy.py)
    std::vector<double> snrs;  // the peer's last CPM_FLOOR_HIST bursts' snr_est (the CPM floor)
    bool cpm_floor_on = false;  // policy.py CPM_FLOOR_DEFAULT None; on: DATA2G_CPM_FLOOR=snr:-4:1 (Python, studies)

    std::pair<std::string_view, int> choose(const StationView& st, int escalation) const;
    int next_capacity(const StationView& st) const;
    void observe(const Measured& m, std::string_view submode, double now);
    void update_measured(const Measured& m);
    // usable: nullopt (KISS: no control) = any codeword decoded.
    void outcome(std::string_view submode, int decoded, int sent, std::optional<bool> usable = std::nullopt);
    GearRecommendation recommend(const StationView& st);
    // the outcome model's gap input (policy.py GearShifter.gap)
    double gap(const StationView& st) const {
        return st.tx_end ? *st.tx_end + REPLY_HOLD_MARGIN_S - measured_at : gap_s;
    }
    // a nod of the peer's heard (policy.py GearShifter.observe_nod)
    void observe_nod(double now);
    // the gate's model applies (policy.py GearShifter.gate)
    // 0 the installed model, 1 the gate's, 2 the fast region's
    int gate() const;
    // the CPM floor holds (policy.py GearShifter.cpm_floor)
    bool cpm_floor() const;
    // the peer's last burst read as a weak or fast path, or none measured (policy.py GearShifter.weak_path)
    bool weak_path() const {
        const bool fast = heard_spread && *heard_spread >= ROBUST_START_SPREAD_HZ;  // its own, not the carried one
        return !(measured && measured->snr_est >= ROBUST_START_SNR_DB && !fast);
    }
    void observe_energy(double snr_db, double now);
    // the energy inputs (mean dB in power, fill, 1); nullopt before any
    std::optional<std::array<double, 3>> energy_features() const;
    // the burst I asked the peer for last: its mode and seconds on air
    std::optional<std::pair<std::string, double>> expected_reply() const;
    // seconds past t_turn to wait for a reply to a burst in `submode`
    double reply_hold(const StationView& st, std::string_view submode) const;
};

StationView view(const Station& st);

// The engine's default policy: a GearShifter as link.Policy, the methods
// policy.py's GearShifter has for the link and the session.
class GearPolicy : public Policy {
public:
    GearShifter shifter;

    std::pair<std::string, int> choose(Station& st, int escalation) override;
    int payload_bytes(const std::string& submode) override;
    int ctl_payload_bytes(const std::string& submode) override;
    int max_ctl(const std::string& submode) override;
    std::optional<Recommendation> recommend(Station& st) override;
    bool want_dup() override { return shifter.want_dup; }
    int rv_cycle(const std::string& submode) override;
    bool has_outcome() override { return true; }
    void outcome(const std::string& submode, int decoded, int sent, std::optional<bool> usable) override {
        shifter.outcome(submode, decoded, sent, usable);
    }
    std::string mode_name(int rec) override;
    bool has_airtime() override { return true; }
    std::optional<double> snr_est() override;
    std::string measured_extra() override;
    double airtime(const std::string& submode, int n_cw, bool dup) override;
    void set_front(bool on) override { shifter.front = on; }
    void set_rx_front(bool on) override { shifter.rx_front = on; }
    std::optional<bool> front() const override { return shifter.front; }
    void set_tx_const_env(bool on) override { shifter.tx_const_env = on; }
    void set_peer_const_env(bool on) override { shifter.peer_const_env = on; }
    std::string connect_mode(int cap, int tries, bool last) override;
    std::string peer_connect_mode(int cap) override;
    bool weak_path() override { return shifter.weak_path(); }
    void robust_started() override { shifter.start_bound = true; }
    bool robust(const std::string& submode) override { return is_robust(submode); }
    std::optional<double> reply_hold(Station& st, const TxBurst& burst) override {
        return shifter.reply_hold(view(st), burst.submode);
    }
    void observe(const Measured& m, const std::string& submode, double now) override { shifter.observe(m, submode, now); }
    std::optional<Measured> last_measured() const override { return shifter.measured; }
    void update_measured(const Measured& m) override { shifter.update_measured(m); }
    void observe_energy(double snr_db, double now) override { shifter.observe_energy(snr_db, now); }
    void observe_nod(double now) override { shifter.observe_nod(now); }
    std::optional<std::pair<std::string, double>> expected_reply() const override { return shifter.expected_reply(); }
    std::optional<int> next_capacity(const Station& st) const override { return shifter.next_capacity(view(st)); }
};

}  // namespace data2g::arq
