#include "arq/sounding.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <stdexcept>
#include <string>
#include <tuple>
#include <utility>

#include "arq/modes.hpp"
#include "arq/phy.hpp"
#include "config/config.hpp"
#include "cwid/cwid.hpp"
#include "tables/cpm.hpp"
#include "tables/predictor.hpp"

namespace data2g::arq::sounding {

namespace {

constexpr std::array<std::string_view, 5> NARROW = {"n4", "n10", "c8r50", "c16r25", "c8w50"};
constexpr std::array<std::string_view, 3> WIDE = {"w", "w48", "c32r62"};
constexpr std::size_t GAP = static_cast<std::size_t>(GAP_S * config::FS), LEAD = static_cast<std::size_t>(PTT_S * config::FS);

// numpy's SeedSequence and PCG64 (XSL-RR 128/64): the payloads must be the script's. 128-bit arithmetic by
// halves: MSVC has no __int128.
struct U128 {
    std::uint64_t hi = 0, lo = 0;
};
U128 add(U128 a, U128 b) {
    const std::uint64_t lo = a.lo + b.lo;
    return {a.hi + b.hi + (lo < a.lo), lo};
}
U128 mul(U128 a, U128 b) {  // mod 2^128
    const std::uint64_t a0 = a.lo & 0xFFFFFFFFu, a1 = a.lo >> 32, b0 = b.lo & 0xFFFFFFFFu, b1 = b.lo >> 32;
    const std::uint64_t p00 = a0 * b0, p01 = a0 * b1, p10 = a1 * b0;
    const std::uint64_t mid = (p00 >> 32) + (p01 & 0xFFFFFFFFu) + (p10 & 0xFFFFFFFFu);
    const std::uint64_t carry = a1 * b1 + (p01 >> 32) + (p10 >> 32) + (mid >> 32);
    return {carry + a.hi * b.lo + a.lo * b.hi, a.lo * b.lo};
}

class Pcg64 {
public:
    explicit Pcg64(const std::array<std::uint32_t, 3>& entropy) {
        std::array<std::uint32_t, 4> pool{};
        std::uint32_t h = 0x43b0d7e5u;
        const auto hashmix = [&h](std::uint32_t v) {
            v ^= h;
            h *= 0x931e8875u;
            v *= h;
            return v ^ (v >> 16);
        };
        for (std::size_t i = 0; i < pool.size(); ++i) pool[i] = hashmix(i < entropy.size() ? entropy[i] : 0u);
        for (std::size_t src = 0; src < pool.size(); ++src)
            for (std::size_t dst = 0; dst < pool.size(); ++dst)
                if (src != dst) {
                    const std::uint32_t r = 0xca01f9ddu * pool[dst] - 0x4973f715u * hashmix(pool[src]);
                    pool[dst] = r ^ (r >> 16);
                }
        std::array<std::uint64_t, 4> s{};  // generate_state(4, uint64)
        h = 0x8b51f9ddu;
        for (std::size_t i = 0; i < 8; ++i) {
            std::uint32_t v = pool[i % 4] ^ h;
            h *= 0x58f38dedu;
            v *= h;
            v ^= v >> 16;
            s[i / 2] |= static_cast<std::uint64_t>(v) << (i % 2 ? 32 : 0);
        }
        inc_ = {s[2] << 1 | s[3] >> 63, s[3] << 1 | 1};
        step();
        state_ = add(state_, {s[0], s[1]});
        step();
    }
    std::uint64_t next() {
        step();
        const std::uint64_t x = state_.hi ^ state_.lo;
        const int r = static_cast<int>(state_.hi >> 58);
        return x >> r | x << (-r & 63);
    }

private:
    void step() { state_ = add(mul(state_, {2549297995355413924u, 4865540595714422341u}), inc_); }
    U128 state_, inc_;
};

double awgn_threshold(std::string_view name) {
    for (const auto& t : tables::MODE_THRESHOLDS)
        if (t.name == name) return t.db[0];
    return NAN;  // no row: not a mode the ARQ may name
}

// One round: each band's modes floor first (the CPM grids are one family), the families interleaved by their
// modes' fractional position.
std::vector<const Mode*> order(std::string_view set) {
    static constexpr std::array<std::string_view, 5> FAMILIES = {"n10", "w", "cpm", "w48", "n4"};
    const auto on = bands(set);
    std::vector<std::tuple<double, std::size_t, const Mode*>> key;
    for (std::size_t f = 0; f < FAMILIES.size(); ++f) {
        std::vector<std::pair<double, const Mode*>> v;
        for (const Mode& m : modes())
            if (const double thr = awgn_threshold(m.name); (m.is_cpm() ? "cpm" : m.band) == FAMILIES[f] && !std::isnan(thr) &&
                                                           std::find(on.begin(), on.end(), m.band) != on.end())
                v.emplace_back(thr, &m);
        std::stable_sort(v.begin(), v.end(), [](const auto& a, const auto& b) { return a.first < b.first; });
        for (std::size_t i = 0; i < v.size(); ++i)
            key.emplace_back((static_cast<double>(i) + 0.5) / static_cast<double>(v.size()), f, v[i].second);
    }
    std::stable_sort(key.begin(), key.end(), [](const auto& a, const auto& b) {
        return std::tie(std::get<0>(a), std::get<1>(a)) < std::tie(std::get<0>(b), std::get<1>(b));
    });
    std::vector<const Mode*> out;
    for (const auto& k : key) out.push_back(std::get<2>(k));
    return out;
}

int n_codewords(const Mode& m) {
    if (m.is_cpm()) return 2;  // its control and one data codeword
    const double cw_s = static_cast<double>(m.ofdm->frames_per_cw * config::SYMS_PER_FRAME * config::NSYM) / config::FS;
    return std::min(config::max_codewords(m.ofdm->sync_band), std::max(1, static_cast<int>(std::nearbyint(DATA_S / cw_s))));
}

int cap_of(const Mode& m) {  // the narrowest cap the mode fits (its TX filter, for CPM)
    if (m.is_cpm()) return m.band == "c32r62" ? 2 : 0;
    for (int c = 0; c < 2; ++c)
        if (width_hz(m) <= cap_hz(c)) return c;
    return 2;
}

// tx_audio's length. cpm::burst_seconds allows for the keying ramps at each end, which lie inside the audio.
std::size_t burst_samples(const Mode& m) {
    const double s = burst_seconds(m, n_codewords(m)) - (m.is_cpm() ? 2 * tables::CPM.ramp_s : 0.0);
    return static_cast<std::size_t>(std::llround(s * config::FS));
}

struct Item {
    std::size_t first, last;  // samples
    std::string id;           // a CW ID's text; empty: the next burst
};
std::vector<Item> layout(const std::string& call, std::string_view set, int rounds) {
    if (rounds < 1 || rounds > MAX_ROUNDS) throw std::invalid_argument("sounding: 1 to " + std::to_string(MAX_ROUNDS) + " repeats");
    std::vector<std::size_t> lens;
    std::size_t round = 0;
    for (const Mode* m : order(set)) round += LEAD + lens.emplace_back(burst_samples(*m)) + GAP;
    const std::string id = cwid::id_text(call);
    const std::size_t id_n = cwid::audio(id).size(), closing = cwid::audio(id + " SK").size();
    std::vector<Item> out = {{0, id_n, id}};
    std::size_t t = id_n + GAP, id_t = 0;
    for (int r = 0; r < rounds; ++r) {
        if (r && t + round + closing > id_t + static_cast<std::size_t>(ID_EVERY_S * config::FS)) {  // the next chance is too late
            id_t = t;
            out.push_back({t, t + id_n, id});
            t += id_n + GAP;
        }
        for (const std::size_t n : lens) {
            out.push_back({t + LEAD, t + LEAD + n, {}});
            t += LEAD + n + GAP;
        }
    }
    out.push_back({t, t + closing, id + " SK"});
    return out;
}

}  // namespace

std::vector<std::string_view> bands(std::string_view set) {
    std::vector<std::string_view> out;
    if (set == "narrow" || set == "all") out.insert(out.end(), NARROW.begin(), NARROW.end());
    if (set == "wide" || set == "all") out.insert(out.end(), WIDE.begin(), WIDE.end());
    if (out.empty()) throw std::invalid_argument("no sounding \"" + std::string(set) + "\"");
    return out;
}

Bytes random_bytes(std::uint32_t seed, std::uint32_t n, std::uint32_t slot, std::size_t count) {
    Pcg64 g({seed, n, slot});
    Bytes out(count);
    std::uint64_t w = 0;
    for (std::size_t i = 0; i < count; ++i, w >>= 8) {
        if (i % 8 == 0) w = g.next();
        out[i] = static_cast<std::uint8_t>(w);
    }
    return out;
}

std::vector<TxBurst> bursts(std::string_view set, int rounds) {
    std::vector<TxBurst> out;
    const auto round = order(set);
    for (int r = 0; r < rounds; ++r)
        for (const Mode* m : round) {
            const auto n = static_cast<std::uint32_t>(out.size());
            TxBurst b;
            b.submode = m->name;
            b.burst_seq = n;
            b.cap = cap_of(*m);
            for (int i = 0; i < n_codewords(*m); ++i) {
                const bool ctl = m->is_cpm() && i == 0;
                const auto bytes = static_cast<std::size_t>(ctl ? ctl_payload_bytes(*m) : payload_bytes(*m));
                Bytes p = {MAGIC, static_cast<std::uint8_t>(n >> 8), static_cast<std::uint8_t>(n), static_cast<std::uint8_t>(i)};
                const Bytes rest = random_bytes(0, n, static_cast<std::uint32_t>(i), bytes > p.size() ? bytes - p.size() : 0);
                p.insert(p.end(), rest.begin(), rest.end());
                p.resize(bytes);
                b.slots.push_back({ctl ? ctl_mask(0, 0, KEY) : data_mask(0, i, KEY), 0, std::move(p)});
            }
            out.push_back(std::move(b));
        }
    return out;
}

std::size_t samples(const std::string& call, std::string_view set, int rounds) { return layout(call, set, rounds).back().last; }

std::vector<std::pair<std::size_t, std::size_t>> sounds(const std::string& call, std::string_view set, int rounds) {
    std::vector<std::pair<std::size_t, std::size_t>> out;
    for (const Item& i : layout(call, set, rounds)) out.emplace_back(i.first, i.last);
    return out;
}

std::shared_ptr<TxBuffer> audio(const std::string& call, std::string_view set, int rounds, std::size_t lead) {
    const auto items = layout(call, set, rounds);
    std::vector<double> head(lead, 0.0);
    const auto id = cwid::audio(items.front().id);
    head.insert(head.end(), id.begin(), id.end());
    head.resize(head.size() + GAP, 0.0);
    return std::make_shared<TxBuffer>(std::move(head), lead + items.back().last,
                                      [lead, items, seq = bursts(set, rounds)](TxBuffer& buf) {
        const auto out = buf.fill();
        auto b = seq.begin();
        for (auto i = items.begin() + 1; i != items.end(); ++i) {
            if (buf.cancelled()) return;
            const auto x = i->id.empty() ? full_scale(tx_audio(*b++)) : cwid::audio(i->id);  // a burst at its own peak, as the script's
            if (x.size() != i->last - i->first) throw std::logic_error("sounding: not the length planned");
            std::copy(x.begin(), x.end(), out.begin() + static_cast<std::ptrdiff_t>(lead + i->first));
            buf.publish(lead + i->last);
        }
    });
}

}  // namespace data2g::arq::sounding
