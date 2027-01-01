#include "arq/session.hpp"

#include "arq/modes.hpp"
#include "config/config.hpp"

#include <algorithm>
#include <cmath>
#include <cstddef>

namespace data2g::arq {

namespace {
constexpr const char* LOG = "data2g.session";
constexpr int INFO = 20, WARNING = 30;
constexpr double INF = std::numeric_limits<double>::infinity();

bool live(SessionState s) { return s == SessionState::CONNECTED || s == SessionState::DISCONNECTING; }

std::uint8_t byte(std::int64_t v) {
    if (v < 0 || v > 255) throw std::invalid_argument("bytes must be in range(0, 256)");
    return static_cast<std::uint8_t>(v);
}

std::uint8_t tenths(double t_turn) { return byte(static_cast<std::int64_t>(std::nearbyint(t_turn * 10))); }  // round(): half to even
// What is wrong with a CRC-valid compact CONNECT payload, or nullopt.
std::optional<std::string> check_connect(ByteView body) {
    if (body.size() < Connect::BYTES) return "CONNECT of " + std::to_string(body.size()) + " B";
    try {
        const Connect c = Connect::unpack(body);
        if (c.cap > 2) return "CONNECT: cap code " + std::to_string(c.cap);
    } catch (const std::invalid_argument& e) {
        return std::string("CONNECT: ") + e.what();
    }
    return std::nullopt;
}

// What is wrong with a CRC-valid T_SESS frame body, or nullopt. A bad one
// is dropped as if it had not decoded (the peer retries).
std::optional<std::string> check_frame(ByteView body) {
    const int sub = body[0];
    const std::size_t need = sub == CONNECT_ACK ? ConnectAck::BYTES : sub == CONNECT_NAK ? ConnectNak::BYTES : 1;
    if (body.size() < need) return frame_desc(body.first(1)) + " of " + std::to_string(body.size()) + " B";
    if (sub == CONNECT_ACK) {
        const int cap = ConnectAck::unpack(body).cap;
        if (cap > 2) return "CONNECT_ACK: cap code " + std::to_string(cap);
    }
    return std::nullopt;
}
}  // namespace

const char* state_name(SessionState s) {
    static const char* names[] = {"idle", "listen", "connecting", "connected", "disconnecting", "closed"};
    return names[static_cast<int>(s)];
}

const char* nak_name(int reason) {
    static const char* names[] = {nullptr, "VERSION", "NOT_LISTENING", "BUSY", "REFUSED", "CAPS"};
    return reason >= NAK_VERSION && reason <= NAK_CAPS ? names[reason] : nullptr;
}

std::string nak_close_reason(int reason, int detail) {
    if (reason == NAK_VERSION)
        return detail ? format("VERSION %d-%d", detail >> 4, detail & 15) : std::string("VERSION");
    if (reason == NAK_CAPS)
        return detail ? format("CAPS 0x%02x", detail & 0xFF) : std::string("CAPS");
    const char* why = nak_name(reason);
    return why ? std::string(why) : "REFUSED reason " + std::to_string(reason);
}

int session_key(const std::string& caller, const std::string& callee, std::int64_t nonce) {
    std::uint32_t h = 0x811C9DC5;
    for (unsigned char b : caller + "|" + callee + "|" + std::to_string(nonce)) h = (h ^ b) * 0x01000193u;
    return (h & 0xFFFF) ? static_cast<int>(h & 0xFFFF) : 1;
}

std::string frame_desc(ByteView body, int sub) {
    if (sub == CONNECT) {
        std::string out = "CONNECT";
        if (body.size() >= Connect::BYTES) {
            try {
                const auto [caller, callee] = Connect::calls(body);
                out += " " + caller + ">" + callee;
            } catch (const std::invalid_argument&) {
            }
        }
        return out;
    }
    const int s = sub ? sub : at(body, 0);
    static const char* names[] = {nullptr, "CONNECT", "CONNECT_ACK", "CONNECT_NAK", "DISC", "DISC_ACK"};
    return (s >= CONNECT && s <= DISC_ACK) ? names[s] : "session frame " + std::to_string(s);
}

Session::Session(std::string call_, std::shared_ptr<Policy> policy_, double t_turn_, std::shared_ptr<Rng> rng_,
                 std::vector<std::string> aliases_, double stats_interval_s_)
    : call(std::move(call_)), policy(std::move(policy_)), t_turn(t_turn_),
      rng(rng_ ? std::move(rng_) : std::make_shared<DefaultRng>()), aliases(std::move(aliases_)),
      stats_interval_s(stats_interval_s_) {}

// session._robust_start: the connect frame came in a retry's mode, so the cap's connect mode was not
// answered. One decision, the caller's: if its reading of the CONNECT_ACK says the path is why
// (Policy::weak_path), it starts at the top of the escalation floor (it decays as any does); the callee
// follows the mode of the caller's first burst (on_rx).
void Session::robust_start(const std::string& mode) {
    // any retry's mode: a robust one (Policy::robust) that is not the cap's connect mode. A policy may change
    // mode among its retries, and by more than the try's number, which the callee does not know
    if (mode == policy->connect_mode(cap, 0, false) || !policy->robust(mode)) return;
    if (!station->master) {
        if (peer_req & REQ_TX_CONST_ENV) {
            // a REQ_TX_CONST_ENV caller always connects in CPM regardless of path quality:
            // don't pin a linear callee to the robust floor on a strong path
            if (policy->weak_path()) {
                log_write(LOG, INFO,
                          format("connected to const-env caller in %s on a weak path: starting at the robust floor",
                                 mode.c_str()));
                station->esc_floor = MAX_ESCALATION;
            }
        } else {
            follow_start = true;
        }
    } else if (policy->weak_path()) {
        log_write(LOG, INFO, format("connected in %s on a weak path: starting at the robust floor", mode.c_str()));
        station->esc_floor = MAX_ESCALATION;
        policy->robust_started();
    }
}

std::shared_ptr<Station> Session::make_station(int direction, bool master_, int key) {
    auto st = std::make_shared<Station>(direction, policy, master_, key, std::nullopt, cap, chat);
    st->nod = nods;  // nods (docs/arq.md §3b): a session's station, unless the host turned them off
    st->nod_peer = (peer_caps & CAP_NODS) != 0;
    st->nofront_peer = (peer_caps & CAP_NOFRONT) != 0;
    policy->set_front(!st->nofront_peer);  // (my link's OFDM bursts)
    policy->set_rx_front((local_caps() & CAP_NOFRONT) == 0);  // (the peer's to me)
    policy->set_tx_const_env((local_req() & REQ_TX_CONST_ENV) != 0);
    policy->set_peer_const_env((peer_req & REQ_TX_CONST_ENV) != 0);
    return st;
}

// --- host side ------------------------------------------------------------------------

void Session::set_chat(bool on) {
    chat = on;
    if (station) station->chat = on;
}

void Session::connect(const std::string& peer_, int cap_, double now) {
    peer = peer_;
    for (auto& c : peer)
        if (c >= 'a' && c <= 'z') c = static_cast<char>(c - 'a' + 'A');
    cap = cap_;
    state = SessionState::CONNECTING;
    nonce = rng->randrange(1 << 16);
    tries = 0;
    policy->set_tx_const_env((local_req() & REQ_TX_CONST_ENV) != 0);
    queue(connect_burst(), now);
}

void Session::write(ByteView data) {
    Station* st = station.get();
    if (!st) {
        pending_write.insert(pending_write.end(), data.begin(), data.end());
        return;
    }
    // CHAT OFF: a write to an empty buffer, less than a full burst, holds
    // the idle poll or wake it brings forward COALESCE_S for more (session.py)
    const bool holding = coalesce_until && now_ < *coalesce_until;
    const bool fresh = holding || !st->tx.pending();
    st->write(data);
    const auto cap = policy->next_capacity(*st);
    if (fresh && !chat && cap && st->new_available() < *cap) {
        if (!holding) coalesce_until = now_ + COALESCE_S;
    } else {
        coalesce_until.reset();
    }
    if (build_at) {
        const double at = coalesce_until ? *coalesce_until : -INF;  // an idle poll due: send it now (or at the hold's end), with the data
        build_at = hold ? std::min(at, *build_at) : at;  // a held reply: never later
        idle_wait = 0.0;
    }
}

Bytes Session::read() { return station ? station->read() : Bytes{}; }

// --- clock side ---------------------------------------------------------------------

TxBurstPtr Session::poll(double now) {
    now_ = now;
    if (station) station->now = now;  // the shifter's gap input (Station::est_tx_end)
    if (stats_interval_s && live(state) && now >= stats_since + stats_interval_s) {
        log_stats("stats", now, stats_since, stats_prev);
        stats_since = now;
        stats_prev = stats();
    }
    if (state == SessionState::CLOSED && !out) return nullptr;
    if (live(state)) {
        if (now >= last_heard + tune.link_lost_s) {
            close(state == SessionState::CONNECTED ? "LINK_LOST" : disc_why + " unconfirmed");
            return nullptr;
        }
        if (state == SessionState::CONNECTED && now >= last_data + tune.idle_close_s && !want_disc) {
            want_disc = true;
            disc_why = "IDLE";
        }
    }
    if (deadline && now >= *deadline) {
        deadline.reset();
        on_timeout(now);
    }
    if (build_at && now >= *build_at && state == SessionState::CONNECTED) {
        build_at.reset();
        const bool held = hold;
        hold = false;
        if (!disc(now)) {
            queue(station->build(true, held), now);
            station->answered();
        }
    }
    if (auto w = wake_time(); w && now >= *w) {
        wakes += 1;
        wake_wait = INF;  // until on_tx_end arms the next
        if (disc(now)) {
            log_write(LOG, INFO, "wake: breaking idle with DISC");
        } else if (wakes == 1) {
            log_write(LOG, INFO, format("wake: breaking idle with %lld unacked, %lld B queued",
                                        static_cast<long long>(station->tx.next - station->tx.base),
                                        static_cast<long long>(station->new_available())));
            queue(station->build(), now);
        } else {
            log_write(LOG, INFO, format("wake %d: no answer, repeating", wakes));
            queue(station->last_sent, now);
        }
    }
    if (out && due && now >= *due) {
        TxBurstPtr b = std::move(out);
        out.reset();
        due.reset();
        return b;
    }
    return nullptr;
}

std::optional<double> Session::next_event() {
    std::optional<double> best;
    auto take = [&](std::optional<double> t) {
        if (t && (!best || *t < *best)) best = t;
    };
    take(due);
    take(deadline);
    take(build_at);
    take(wake_time());
    if (live(state)) take(last_heard + tune.link_lost_s);
    return best;
}

std::vector<std::string> Session::expecting() const {
    if (state == SessionState::CONNECTING && !station) return tx_mode.empty() ? std::vector<std::string>{} : std::vector<std::string>{tx_mode};
    if (station && (state == SessionState::CONNECTED || state == SessionState::DISCONNECTING)) return station->expected_modes();
    return {};
}

void Session::on_tx_end(const TxBurstPtr& burst, double now) {
    if (burst && burst == nak) {
        nak = nullptr;
        return;
    }
    if (burst) tx_mode = burst->submode;
    const bool m = master();
    // only the caller retries (§6), and a callee's DISC
    if ((m && (state == SessionState::CONNECTING || state == SessionState::CONNECTED)) || state == SessionState::DISCONNECTING) {
        double wait = tune.reply_start_s;
        if (state == SessionState::DISCONNECTING && burst) {
            const int n_cw = static_cast<int>(burst->slots.size());
            const double ack = airtime_of(burst->submode, n_cw, false, burst->front);
            if (tries == 0) disc_from = now - ack;
            disc_last = !disc_retry_fits(now, ack, *burst);
            // DISC_ACK uses this DISC's mode and slot count. Even if its header is lost, a retry must not
            // key over the whole reply; before no retry, a missed header leaves nothing to decode.
            if (!disc_last) wait += ack;
        }
        // a reply whose header I miss is still on air: don't poll over it
        if (state == SessionState::CONNECTED && station && burst)
            if (auto hold = policy->reply_hold(*station, *burst)) wait = std::max(wait, *hold);
        deadline = now + peer_turn() + wait;
    } else if (!m) {
        quiet_from = now;
        wake_wait = peer_turn() + tune.reply_start_s + tune.wake_guard_s + rng->uniform(0, tune.wake_jitter_s * std::pow(2.0, wakes));
    }
}

// Whether another DISC try follows `burst`, which ended at `end`: tries left, and the retry's reply window
// ends within disc_budget_s of the first try, the reply to this one (`ack` s) waited out first. A retry after
// a robust try stays in its mode; else it takes connect_mode for its try (session.py).
bool Session::disc_retry_fits(double end, double ack, const TxBurst& burst) const {
    if (tries + 1 >= tune.disc_tries) return false;
    const std::string mode = policy->robust(burst.submode) ? burst.submode : policy->connect_mode(cap, tries + 1, false);
    const double next = airtime_of(mode, static_cast<int>(burst.slots.size()), false, true);  // (a session frame)
    const double window = peer_turn() + tune.reply_start_s;
    return end + window + ack + next + window <= disc_from + tune.disc_budget_s;
}

double Session::airtime_of(const std::string& submode, int n_cw, bool dup, bool with_front) const {
    const double t = policy->airtime(submode, n_cw, dup);
    const auto own = policy->front();
    const arq::Mode* md = arq::mode(submode);
    if (!own || *own == with_front || !front::enabled() || !md || md->is_cpm()) return t;  // (no flag: its own lengths)
    return t + (with_front ? 1.0 : -1.0) * static_cast<double>(front::ofdm_samples()) / config::FS;
}

void Session::on_header(const std::string& submode, int n_cw, double now) {
    const double end = now + airtime_of(submode, n_cw, false, true);  // (my peer's: with its front, the safe side)
    if (deadline) {
        // a peer's ID burst (one codeword in the connect mode) runs straight
        // into its reply, whose header must still be found (engine ID_INTERVAL_S)
        const bool is_id = n_cw == 1 && submode == policy->peer_connect_mode(cap);
        deadline = std::max(*deadline, end + peer_turn() + (is_id ? tune.reply_start_s : 0.0));
    }
    if (!master()) quiet_from = std::max(quiet_from, end);
}

void Session::on_cw(double now) {
    if (deadline) deadline = std::max(*deadline, now + tune.reply_start_s);
    if (!master()) quiet_from = std::max(quiet_from, now);
}

void Session::refine_measured(RxBurst& rx) {
    if (const auto m = policy->last_measured())
        if (const auto upd = rx.measure_data(*m)) policy->update_measured(*upd);
}

void Session::on_rx(RxBurst& rx, double now) {
    if (station) station->now = now;
    auto f = session_frame(rx);
    if (!f) f = repeated_frame(rx, now);
    if (f) {
        refine_measured(rx);
        on_session_frame(*f, now);
        return;
    }
    Station* st = station.get();
    if (!st || !live(state)) return;
    const size_t undrained = st->rx.out.size();
    const bool limbo = st->tx.limbo.has_value();
    if (!st->handle(rx)) return;  // not ours, or unreadable: stay silent (§3)
    if (rx.is_nod()) policy->observe_nod(now);  // the engine measures every other burst (Policy::observe)
    rx_mode = rx.submode();
    if (follow_start) {  // the callee, connected in the robust mode: as the caller started (robust_start)
        follow_start = false;
        if (policy->robust(rx.submode())) st->esc_floor = MAX_ESCALATION;
    }
    heard(now);
    if (st->state == LinkState::FAILED) {
        close("LINK_FAILED " + st->fail_reason);
        return;
    }
    st->settle_limbo();
    // CLEANTXBUFFER's limbo just settled: the host's client, told SETTLED, writes what goes next
    const bool settled = limbo && !st->tx.limbo;
    if (!st->rx.out.empty() || st->last_rx_data || st->tx.pending()) last_data = now;
    if (disc(now)) return;
    const bool recovery = st->peer_reply_lost || st->peer_abandon || st->recovering();
    const bool answer_due = st->rx.out.size() > undrained && st->peer_drained() && !st->tx.pending()
                            && pending_write.empty() && !recovery;  // REPLY_HOLD_S
    if (hold && !(answer_due || settled || recovery)) return;  // another burst while I hold a reply: the hold stands
    if (!master()) {
        if (settled || answer_due) {
            build_at = now + REPLY_HOLD_S;  // poll() builds it; write() brings it forward
            hold = true;
        } else {
            build_at.reset();
            hold = false;
            queue(st->build(true, true), now);  // a direct reply: where the peer looks for a nod
            st->answered();
        }
        return;
    }
    // the caller: go on now, or after an idle backoff when neither side has data
    const bool woke = build_at.has_value() && !hold;
    build_at.reset();
    hold = false;
    // the peer's reply was lost: it may hold data I never heard of. An
    // abandon re-sliced data the peer holds, maybe in a control-only
    // (escalated) burst: idling would leave it to wake me ~5 s later. The same in a recovery (link.Station.recovering)
    const bool busy = st->tx.pending() || st->last_rx_data || !pending_write.empty() || woke || recovery;
    if (answer_due || (busy && settled)) {
        idle_wait = 0.0;
        build_at = now + REPLY_HOLD_S;  // poll() builds it; write() brings it forward
        hold = true;
    } else if (busy) {
        idle_wait = 0.0;
        queue(st->build(true, true), now);  // a direct reply: where the peer looks for a nod
        st->answered();
    } else {
        const bool c = st->chat || st->peer_chat;
        const double lo = c ? tune.chat_keepalive_lo_s : tune.keepalive_lo_s, hi = c ? tune.chat_keepalive_hi_s : tune.keepalive_hi_s;
        if (tune.keepalive_doubling)
            idle_wait = idle_wait == 0.0 ? lo : std::min(hi, 2 * idle_wait);
        else
            idle_wait = rng->uniform(lo, hi);
        build_at = now + idle_wait;
    }
}

// --- internals ------------------------------------------------------------------------

bool Session::claims(RxBurst& rx) const {
    return station && live(state) && rx.decode(0, ctl_mask(station->peer(), 0, station->key), 0, nullptr).has_value();
}

bool Session::foreign(RxBurst& rx) { return station && live(state) && !claims(rx) && !session_frame(rx); }

Session::Queued Session::queued_bytes(bool vara) const {
    const auto n = static_cast<std::int64_t>(pending_write.size());
    if (!station) return {n, n};
    const auto [u, a] = station->tx.queued(vara);
    return {n + u, n + a};
}

bool Session::master() const { return station ? station->master : state == SessionState::CONNECTING; }

void Session::queue(TxBurstPtr burst, double when) {
    out = std::move(burst);
    due = when;
}

void Session::heard(double now) {
    last_heard = now;
    deadline.reset();
    quiet_from = now;
    wakes = 0;
}

bool Session::answer_disc(RxBurst& rx, double now) {
    if (!station || state != SessionState::CLOSED) return false;
    const auto f = session_frame(rx);
    if (!f || f->sub != DISC || f->key != station->key) return false;
    on_session_frame(*f, now);
    return true;
}

void Session::disconnect() {
    // Nothing to close: a flag left set here would end the next session at its first burst.
    if (state == SessionState::IDLE || state == SessionState::LISTEN || state == SessionState::CLOSED) return;
    want_disc = true;
    disc_why = "CLIENT";
    if (state == SessionState::CONNECTING && out && out != nak) {
        // a CONNECT not yet on air (the first, or a retry's) is dropped and
        // the dial ends at the next poll; one on air has its answer waited for
        out.reset();
        due.reset();
        deadline = -INF;
    }
    if (build_at) build_at = -INF;  // the caller's idle poll: a DISC now instead
}

bool Session::disc(double now) {
    if (!want_disc || station->tx.pending()) return false;
    tries = 0;
    disc_mode = session_mode();
    queue(disc_burst(), now);
    state = SessionState::DISCONNECTING;
    return true;
}

// The robust control mode this session is running in, if it is: the peer's last burst my link took,
// else my link's last burst (Station::last_sent, never a session frame), whichever is robust
// (policy.robust()); before any link burst either way, at the robust floor, the first connect retry's
// mode; none: connect_mode (session.py _session_mode). The connect frames decide nothing: a robust
// retry answered on a good path starts at the bottom (robust_start) and its first-turn DISC stays in
// the connect mode. A DISC goes in it, every try; the DISC_ACK answers in the DISC's mode.
std::optional<std::string> Session::session_mode() const {
    const std::string sent = station->last_sent ? station->last_sent->submode : std::string();
    for (const std::string* m : {&rx_mode, &sent})
        if (!m->empty() && policy->robust(*m)) return *m;
    if (rx_mode.empty() && sent.empty() && station->esc_floor >= MAX_ESCALATION) {
        const std::string m = policy->connect_mode(cap, 1, false);
        if (policy->robust(m)) return m;
    }
    return std::nullopt;
}

std::optional<double> Session::wake_time() {
    Station* st = station.get();
    if (!st || master() || state != SessionState::CONNECTED || out ||
        wakes >= ((st->chat || st->peer_chat) ? tune.chat_wake_tries : tune.wake_tries) || !st->last_sent)
        return std::nullopt;
    const bool disc = want_disc && !st->tx.pending();
    if (!wakes && !disc && (st->data_in_flight() || !st->tx.pending())) return std::nullopt;
    double wait = wake_wait;
    // a DISC after a caller that said its data ended (all here) and has nothing to answer: the guard
    // alone, not the whole wake wait (LinBPQ ABORTs 3 s after DISCONNECT, #439; session.py _wake_time)
    if (disc && !wakes && st->peer_drained() && !st->recovering()) wait = tune.wake_guard_s;
    return std::max(quiet_from + wait, coalesce_until.value_or(-INF));
}

void Session::close(const std::string& why, TxBurstPtr final_burst, double now) {
    build_at.reset();
    hold = false;
    if (state != SessionState::CLOSED) {
        events.push_back("DISCONNECTED " + why);
        if (station) log_stats("session", std::max(now, now_), connected_at, {});
    }
    state = SessionState::CLOSED;
    policy->set_front(true);  // (session.py _close)
    policy->set_rx_front(true);
    policy->set_peer_const_env(false);
    close_reason = why;
    if (final_burst) {
        out = std::move(final_burst);
        due = now;
    } else {
        out.reset();
        due.reset();
    }
    deadline.reset();
}

// The peer's turnaround my reply timers allow: its advertised t_turn in a session, else mine (session.py).
double Session::peer_turn() const {
    if ((state == SessionState::CONNECTED || state == SessionState::DISCONNECTING) && peer_t_turn) return *peer_t_turn;
    return t_turn;
}

void Session::connected(double now) {
    state = SessionState::CONNECTED;
    rx_mode.clear();
    disc_mode.reset();
    station->now = now;
    heard(now);
    last_data = connected_at = stats_since = now;
    stats_prev.clear();
}

std::map<std::string, std::int64_t> Session::stats() {
    auto d = station->stats;
    d["tx_bytes"] = station->tx.acked;
    d["rx_bytes"] = station->rx.reader.delivered;
    d["tx_plain"] = station->tx.acked_plain;
    d["tx_wire"] = station->tx.acked_wire;
    d["rx_plain"] = station->rx.plain;
    d["rx_wire"] = station->rx.wire;
    return d;
}

void Session::log_stats(const char* label, double now, double since, const std::map<std::string, std::int64_t>& prev) {
    if (!log_enabled(LOG, INFO)) return;
    std::map<std::string, std::int64_t> d;
    for (const auto& [k, v] : stats()) {
        auto p = prev.find(k);
        d[k] = v - (p == prev.end() ? 0 : p->second);
    }
    const double dt = std::max(now - since, 1e-9);
    const std::int64_t cw = d["cw_new"] + d["cw_resend"];
    auto ratio = [&](const std::string& k) {
        const auto wire = d[k + "_wire"];
        return wire ? format("%.2f", static_cast<double>(d[k + "_plain"]) / static_cast<double>(wire)) : std::string("-");
    };
    log_write(LOG, INFO,
              format("%s %.0f s: tx %lld B acked (%.0f bps, compression %s), rx %lld B (%.0f bps, compression %s)"
                     " | data cw sent %lld, %.0f%% resends | bursts heard %lld, %lld control lost | timeouts %lld",
                     label, dt, static_cast<long long>(d["tx_bytes"]), 8.0 * static_cast<double>(d["tx_bytes"]) / dt,
                     ratio("tx").c_str(), static_cast<long long>(d["rx_bytes"]), 8.0 * static_cast<double>(d["rx_bytes"]) / dt,
                     ratio("rx").c_str(), static_cast<long long>(cw),
                     100.0 * static_cast<double>(d["cw_resend"]) / static_cast<double>(std::max<std::int64_t>(cw, 1)),
                     static_cast<long long>(d["rx_ok"] + d["rx_lost"]), static_cast<long long>(d["rx_lost"]),
                     static_cast<long long>(d["timeouts"])));
}

void Session::on_timeout(double now) {
    if (state == SessionState::CONNECTING && want_disc) {
        close("CLIENT unconfirmed");  // the host gave up on the dial: no more tries
    } else if (state == SessionState::CONNECTING) {
        tries += 1;
        log_write(LOG, INFO, format("no answer to CONNECT %s, try %d of %d", peer.c_str(), tries, tune.connect_tries));
        if (tries >= tune.connect_tries) {
            close("NO_ANSWER");
        } else {
            auto b = connect_burst();
            queue(std::move(b), now + rng->uniform(3.0, 5.0));
        }
    } else if (state == SessionState::DISCONNECTING) {
        tries += 1;
        log_write(LOG, INFO, format("no answer to DISC, try %d of %d", tries, tune.disc_tries));
        if (tries >= tune.disc_tries || disc_last) {
            if (tries < tune.disc_tries)
                log_write(LOG, INFO, format("no DISC retry: it would end past %.0f s from the first", tune.disc_budget_s));
            close(disc_why + " unconfirmed");
        }
        else
            queue(disc_burst(), now);
    } else if (state == SessionState::CONNECTED) {
        // the host's DISCONNECT came while this burst (an idle poll) was out:
        // a DISC now, not poll retries until LINK_LOST (#439)
        if (disc(now)) return;
        // an identical repeat only after a short burst
        const auto& last = station->last_sent;
        const bool short_ = !last || airtime_of(last->submode, static_cast<int>(last->slots.size()), dup_ctl(*last), last->front) <= tune.repeat_max_s;
        auto b = station->on_timeout(short_);
        if (!b)
            close("LINK_FAILED " + station->fail_reason);
        else
            queue(std::move(b), now);
    }
}

// session frames: CONNECT uses the unified 20-byte COMPACT_CONNECT format on all modes (key 0);
// CONNECT_ACK, CONNECT_NAK, DISC and DISC_ACK use a control-only burst with T_SESS.

TxBurstPtr Session::session_burst(int direction, int key, const Bytes& body, std::optional<std::string> mode, int sub) {
    const bool is_connect = sub == CONNECT;
    if (mode && !mode->empty() && (local_req() & REQ_TX_CONST_ENV)) {
        if (const Mode* md = arq::mode(*mode); md && !md->is_cpm()) mode = policy->connect_mode(cap, 0, false);
    }
    const std::string m = (mode && !mode->empty()) ? *mode : policy->connect_mode(cap, tries, is_connect && tries == tune.connect_tries - 1);
    const int cpb = policy->ctl_payload_bytes(m);
    auto b = std::make_shared<TxBurst>();
    b->submode = m;
    b->cap = cap;
    if (is_connect) {
        Bytes p = body;
        p.resize(static_cast<std::size_t>(cpb), 0);
        b->slots.push_back({COMPACT_CONNECT, 0, std::move(p)});
        b->connect_callee = peer;
    } else {
        Core core;
        core.ftype = SESSION;
        Control control{core, {{T_SESS, body}}};
        const auto ctl = control.pack(cpb);
        for (std::size_t i = 0; i < ctl.size(); ++i) b->slots.push_back({ctl_mask(direction, static_cast<int>(i), key), 0, ctl[i]});
    }
    const std::string retry = (is_connect || body[0] == DISC) ? " try " + std::to_string(tries + 1) : "";
    const std::string desc = frame_desc(body, sub);
    log_write(LOG, INFO, format("TX %s %s x%d%s", desc.c_str(), m.c_str(), static_cast<int>(b->slots.size()), retry.c_str()));
    return b;
}

TxBurstPtr Session::connect_burst() {
    return session_burst(0, 0, Connect{VERSION, call, peer, nonce, cap, tenths(t_turn), local_caps(), local_req()}.pack(),
                         std::nullopt, CONNECT);
}

TxBurstPtr Session::disc_burst() { return session_burst(station->direction, station->key, Bytes{DISC}, disc_mode); }

TxBurstPtr Session::accept_burst() {
    return session_burst(1, 0, ConnectAck{nonce, cap, tenths(t_turn), local_caps(), local_req()}.pack(), answer_mode);
}

// A CONNECT_NAK for this CONNECT, unless a burst of the session's own is
// queued (that goes; the caller's next try is refused instead).
void Session::refuse(const Connect& c, const std::string& mode, int reason, double now, int detail) {
    log_write(LOG, INFO, "refusing CONNECT from " + c.caller + ": " + nak_close_reason(reason, detail));
    if (out) return;
    nak = session_burst(1, 0, ConnectNak{c.nonce, reason, detail}.pack(), mode);
    queue(nak, now);
}

std::optional<Session::Frame> Session::session_frame(RxBurst& rx) {
    std::vector<std::pair<int, int>> keys;  // (direction, key)
    if (station) keys.emplace_back(station->peer(), station->key);
    else if (state == SessionState::CONNECTING) keys.emplace_back(1, 0);
    if (policy->ctl_payload_bytes(rx.submode()) >= COMPACT_BYTES) {
        if (auto p = rx.decode(0, COMPACT_CONNECT, 0, nullptr)) {
            Bytes body(p->begin(), p->begin() + COMPACT_BYTES);
            if (auto why = check_connect(body)) {
                log_write(LOG, WARNING, "RX malformed " + *why + ": dropped");
                return std::nullopt;
            }
            return Frame{0, CONNECT, std::move(body), rx.submode()};
        }
    }
    for (auto [direction, key] : keys) {
        auto first = rx.decode(0, ctl_mask(direction, 0, key), 0, nullptr);
        if (!first) continue;
        const Core core = Core::unpack(*first);
        if (core.ftype != SESSION) return std::nullopt;
        if (core.n_ctl > rx.n_cw()) {
            log_write(LOG, WARNING, format("RX malformed session frame (%d control codewords in a burst of %d): dropped",
                                           core.n_ctl, rx.n_cw()));
            return std::nullopt;
        }
        std::vector<Bytes> payloads{*first};
        for (int i = 1; i < core.n_ctl; ++i) {
            auto p = rx.decode(i, ctl_mask(direction, i, key), 0, nullptr);
            if (!p) return std::nullopt;
            payloads.push_back(std::move(*p));
        }
        Bytes body;
        try {
            const auto c = Control::unpack(payloads);
            if (auto it = c.ext.find(T_SESS); it != c.ext.end()) body = it->second;
        } catch (const std::invalid_argument& e) {
            log_write(LOG, WARNING, std::string("RX malformed session frame (") + e.what() + "): dropped");
            return std::nullopt;
        }
        if (body.empty()) return std::nullopt;
        if (auto why = check_frame(body)) {
            log_write(LOG, WARNING, "RX malformed " + *why + ": dropped");
            return std::nullopt;
        }
        return Frame{key, body[0], std::move(body), rx.submode()};
    }
    return primed_frame(rx);
}

std::optional<Session::Frame> Session::primed_frame(RxBurst& rx) {
    if (!prime_default() || !rx.can_prime()) return std::nullopt;
    const int cpb = policy->ctl_payload_bytes(rx.submode());
    const int t10 = tenths(t_turn);
    if (state == SessionState::CONNECTING && !station) {
        Control c{Core{}, {{T_SESS, ConnectAck{nonce, cap, t10, DEFAULT_CAPS, 0}.pack()}}};
        c.core.ftype = SESSION;
        const auto t = c.pack(cpb);
        if (t.size() != 1) return std::nullopt;
        // Core (4) + T_SESS hdr (2) + subtype (1) + nonce (2) = 9 B known;
        // cap (1) + t_turn10 (1) + caps (2) + req (1) = 5 B unknown on hyp 2; trailing zero pad known
        Bytes known(static_cast<std::size_t>(cpb), 0xFF);
        for (std::size_t j = 9; j < 14; ++j) known[j] = 0;
        for (const Bytes& m : {Bytes(static_cast<std::size_t>(cpb), 0xFF), known})
            if (auto p = rx.decode_known(0, ctl_mask(1, 0, 0), t[0], m, false)) {
                Bytes body;
                try {
                    const auto ext = Control::unpack({*p}).ext;
                    if (auto it = ext.find(T_SESS); it != ext.end()) body = it->second;
                } catch (const std::invalid_argument&) {
                }
                return primed_body(std::move(body), rx);
            }
        return std::nullopt;
    }
    if (state == SessionState::LISTEN && cpb >= COMPACT_BYTES) {
        Bytes t = Connect{VERSION, "", call, 0, cap, t10, DEFAULT_CAPS, 0}.pack();
        t.resize(static_cast<std::size_t>(cpb), 0);
        constexpr unsigned hyp1 = Connect::F_VERSION | Connect::F_CALLEE | Connect::F_CAP | Connect::F_TTURN |
                                  Connect::F_CAPS | Connect::F_REQ;
        constexpr unsigned hyp2 = Connect::F_VERSION | Connect::F_CALLEE;
        for (unsigned fields : {hyp1, hyp2}) {
            Bytes m = Connect::mask(fields);
            m.resize(static_cast<std::size_t>(cpb), 0xFF);
            if (auto p = rx.decode_known(0, COMPACT_CONNECT, t, m, false))
                return primed_body(Bytes(p->begin(), p->begin() + COMPACT_BYTES), rx, "primed", CONNECT);
        }
    }
    return std::nullopt;
}

// session.py _repeated_frame: a CONNECT's retries are the same compact codeword, and so are their CONNECT_ACKs.
std::optional<Session::Frame> Session::repeated_frame(RxBurst& rx, double now) {
    if (!repeat_default() || !rx.can_repeat() || rx.n_cw() != 1 || station) return std::nullopt;
    const bool ack = state == SessionState::CONNECTING;
    if (!ack && !(state == SessionState::LISTEN && policy->ctl_payload_bytes(rx.submode()) >= COMPACT_BYTES)) return std::nullopt;
    if (now - repeat_at > REPEAT_GAP_S) rx.forget(REPEAT_SESSION_KEY);
    repeat_at = now;
    auto p = rx.decode_repeat(0, ack ? ctl_mask(1, 0, 0) : COMPACT_CONNECT, REPEAT_SESSION_KEY);
    if (!p) return std::nullopt;
    rx.forget(REPEAT_SESSION_KEY);
    if (!ack) return primed_body(Bytes(p->begin(), p->begin() + COMPACT_BYTES), rx, "repeated", CONNECT);
    Bytes body;
    try {
        const auto ext = Control::unpack({*p}).ext;
        if (auto it = ext.find(T_SESS); it != ext.end()) body = it->second;
    } catch (const std::invalid_argument&) {
    }
    return primed_body(std::move(body), rx, "repeated");
}

std::optional<Session::Frame> Session::primed_body(Bytes body, RxBurst& rx, const char* how, int sub) {
    if (sub == CONNECT) {
        if (auto why = check_connect(body)) {
            log_write(LOG, INFO, std::string("RX ") + how + " session frame malformed (" + *why + "): dropped");
            return std::nullopt;
        }
        log_write(LOG, INFO, std::string("RX ") + how + " " + frame_desc(body, CONNECT));
        return Frame{0, CONNECT, std::move(body), rx.submode()};
    }
    std::optional<std::string> why;
    if (body.empty() || (why = check_frame(body))) {
        log_write(LOG, INFO, std::string("RX ") + how + " session frame malformed (" + (body.empty() ? std::string("empty") : *why) + "): dropped");
        return std::nullopt;
    }
    log_write(LOG, INFO, std::string("RX ") + how + " " + frame_desc(body));
    return Frame{0, body[0], std::move(body), rx.submode()};
}

void Session::on_session_frame(const Frame& f, double now) {
    const Bytes& body = f.body;
    const int sub = f.sub;
    log_write(LOG, INFO, "RX " + frame_desc(body, sub) + " " + f.mode);
    if (sub == CONNECT && body.size() >= Connect::BYTES && f.key == 0) {
        const Connect c = Connect::unpack(body);
        const std::string &caller = c.caller, &callee = c.callee;
        const std::int64_t n = c.nonce;
        std::string me = call;
        for (auto& ch : me)
            if (ch >= 'a' && ch <= 'z') ch = static_cast<char>(ch - 'a' + 'A');
        if (callee != me && std::find(aliases.begin(), aliases.end(), callee) == aliases.end()) return;
        if (station && !master() && n == nonce) {
            answer_mode = f.mode;
            if (!station->peer_burst) robust_start(f.mode);  // no burst heard yet: I follow the caller's first (session.py)
            queue(accept_burst(), now);  // our ACK was lost: say it again
            return;
        }
        if (station && !master() && caller == peer && live(state)) {
            // my caller dialed again: it gave up on our session, so take the new one (session.py)
            close("PEER_RECONNECTED", nullptr, now);
            state = SessionState::LISTEN;
            want_disc = sent_disc_ack = false;
            tries = 0;
        }
        if (state != SessionState::LISTEN) {
            const bool busy = state == SessionState::CONNECTING || live(state);
            return refuse(c, f.mode, busy ? NAK_BUSY : NAK_NOT_LISTENING, now);
        }
        if (c.version < MIN_VERSION || c.version > MAX_VERSION)
            return refuse(c, f.mode, NAK_VERSION, now, (MIN_VERSION << 4) | MAX_VERSION);
        if (const int bad_req = c.req & ~SUPPORTED_REQ; bad_req != 0)
            return refuse(c, f.mode, NAK_CAPS, now, bad_req);
        if (accept_connect && !accept_connect(caller, callee)) return refuse(c, f.mode, NAK_REFUSED, now);
        call = callee;  // the call it dialed (the session key derives from it)
        peer = caller;
        nonce = n;
        cap = std::min(c.cap, cap);
        peer_t_turn = c.t_turn10 / 10.0;
        peer_caps = c.caps;
        peer_req = c.req;
        station = make_station(1, false, session_key(caller, call, n));
        follow_start = false;
        robust_start(f.mode);
        flush_writes();
        connected(now);
        events.push_back("CONNECTED " + caller);
        answer_mode = f.mode;
        queue(accept_burst(), now);
    } else if (sub == CONNECT_ACK && state == SessionState::CONNECTING && f.key == 0) {
        const ConnectAck a = ConnectAck::unpack(body);
        if (a.nonce != nonce) return;
        if (const int bad_req = a.req & ~SUPPORTED_REQ; bad_req != 0) {
            close(nak_close_reason(NAK_CAPS, bad_req));
            return;
        }
        cap = std::min(a.cap, cap);
        peer_t_turn = a.t_turn10 / 10.0;
        peer_caps = a.caps;
        peer_req = a.req;
        station = make_station(0, true, session_key(call, peer, nonce));
        follow_start = false;
        robust_start(f.mode);
        flush_writes();
        connected(now);
        events.push_back("CONNECTED " + peer);
        if (!disc(now)) queue(station->build(), now);  // a dial the host gave up on, answered: DISC first
    } else if (sub == CONNECT_NAK && state == SessionState::CONNECTING && f.key == 0) {
        if (const ConnectNak k = ConnectNak::unpack(body); k.nonce == nonce) {
            close(nak_close_reason(k.reason, k.detail));
        }
    } else if (sub == DISC && station && f.key == station->key) {
        // also when already closed: our DISC_ACK may have been lost
        heard(now);
        auto final_burst = session_burst(station->direction, f.key, Bytes{DISC_ACK}, f.mode);
        close("PEER", std::move(final_burst), now);
    } else if (sub == DISC_ACK && state == SessionState::DISCONNECTING && f.key == station->key) {
        close(disc_why);
    }
}

void Session::flush_writes() {
    if (!pending_write.empty()) {
        station->write(pending_write);
        pending_write.clear();
    }
}

}  // namespace data2g::arq
