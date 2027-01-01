#include "hand/handcall.hpp"

#include <algorithm>
#include <array>
#include <cctype>
#include <cmath>
#include <limits>
#include <stdexcept>

#include "codes/codes.hpp"
#include "front/front.hpp"
#include "hand/hand.hpp"
#include "polar/polar.hpp"
#include "tables/hand.hpp"
#include "util/sha256.hpp"
#include "waveform/dsp.hpp"

namespace data2g::handcall {
namespace {

constexpr std::array<int, 2> CODED = {324, 162};
constexpr unsigned CRC_SEED = 0xCA11;
constexpr std::uint32_t STANDARD_CALLS = 37u * 36 * 10 * 27 * 27 * 27;
constexpr int HASH_BITS = 22;
constexpr std::uint32_t HASH_BASE = (1u << 28) - (1u << HASH_BITS);
constexpr std::string_view FIRST = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ", SUFFIX = " ABCDEFGHIJKLMNOPQRSTUVWXYZ";

bool digit(char c) { return c >= '0' && c <= '9'; }
bool letter(char c) { return c >= 'A' && c <= 'Z'; }

// handcall.py's pattern for a standard call: one or two letters or digits, a digit, one to three letters.
std::optional<std::uint32_t> standard(const std::string& call) {
    if (call.size() < 3 || call.size() > 6) return std::nullopt;
    const std::size_t at = digit(call[2]) ? 2 : digit(call[1]) ? 1 : 0;  // the digit's place
    const std::string_view tail = std::string_view(call).substr(at + 1);
    if (!at || tail.empty() || tail.size() > 3 || !std::all_of(tail.begin(), tail.end(), letter)) return std::nullopt;
    for (std::size_t i = 0; i < at; ++i)
        if (!digit(call[i]) && !letter(call[i])) return std::nullopt;
    std::string s = at == 2 ? call : " " + call;
    s.resize(6, ' ');
    auto n = static_cast<std::uint32_t>(FIRST.find(s[0]) * 36 + FIRST.find(s[1]) - 1);
    n = n * 10 + static_cast<std::uint32_t>(s[2] - '0');
    for (int i = 3; i < 6; ++i) n = n * 27 + static_cast<std::uint32_t>(SUFFIX.find(s[static_cast<std::size_t>(i)]));
    return n;
}

const polar::SCLDecoder& decoder(int fmt) {
    static const std::array<polar::SCLDecoder, 2> d = {
        polar::SCLDecoder(polar::PolarCode(hand::K, CODED[0], polar::ga_info_pos(hand::K, CODED[0])), codes::POLAR_LIST),
        polar::SCLDecoder(polar::PolarCode(hand::K, CODED[1], polar::ga_info_pos(hand::K, CODED[1])), codes::POLAR_LIST)};
    return d.at(static_cast<std::size_t>(fmt));
}

// Coded bit sent at place j (handcall.interleaver; format 1: the Hand's).
std::size_t sent_bit(int fmt, int j) {
    const auto i = static_cast<std::size_t>(j);
    return fmt == 0 ? tables::HAND_CALL_INTERLEAVER[i] : tables::HAND_INTERLEAVER[i];
}

struct Rows {
    std::vector<int> tone;  // per row of the burst: its known tone, -1 the payload's
    std::vector<int> data;  // the payload's rows
};
Rows rows(int fmt, bool dup) {
    const front::FloorHeader h{front::MODE_CALL, fmt, dup};
    Rows r;
    const auto known = [&](const std::vector<std::uint8_t>& t) { r.tone.insert(r.tone.end(), t.begin(), t.end()); };
    const int n = front::CALL_SYMS.at(static_cast<std::size_t>(fmt));
    known(front::floor_head_symbols(h));
    const int first = dup ? front::floor_copy_rows(front::floor_grid()).first : n;
    r.tone.insert(r.tone.end(), static_cast<std::size_t>(first), -1);
    if (dup) {
        known(front::floor_copy_symbols(h));
        r.tone.insert(r.tone.end(), static_cast<std::size_t>(n - first), -1);
    }
    for (std::size_t i = 0; i < r.tone.size(); ++i)
        if (r.tone[i] < 0) r.data.push_back(static_cast<int>(i));
    return r;
}
}  // namespace

const cpm::Spec& spec() {
    static const cpm::Spec s{NAME, "c16r25", "polar", -1, hand::K, CODED[0], CODED[0] / 4, {}, {}};
    return s;
}

std::optional<Form> form(std::string_view name) {
    if (name == "FAST") return Form{1, false};
    if (name == "NORMAL") return Form{0, false};
    if (name == "DUP") return Form{0, true};
    return std::nullopt;
}

std::uint32_t pack_call(std::string_view in) {
    const auto a = in.find_first_not_of(" \t\r\n");
    std::string call(a == std::string_view::npos ? std::string_view{} : in.substr(a, in.find_last_not_of(" \t\r\n") - a + 1));
    for (char& c : call) c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
    if (call.empty() || !std::all_of(call.begin(), call.end(), [](char c) { return digit(c) || letter(c) || c == '/' || c == '-'; }))
        throw std::invalid_argument("callsign '" + call + "'");
    if (const auto n = standard(call)) return *n;
    return HASH_BASE + (sha256(call)[0] >> (32 - HASH_BITS));
}

std::optional<std::string> unpack_call(std::uint32_t n) {
    if (n >= HASH_BASE) {
        static constexpr char HEX[] = "0123456789abcdef";
        std::string s = "#";
        for (int i = 20; i >= 0; i -= 4) s += HEX[((n - HASH_BASE) >> i) & 15];
        return s;
    }
    if (n >= STANDARD_CALLS) return std::nullopt;
    std::string s(6, ' ');
    std::uint32_t v = n;
    for (std::size_t i = 5; i > 2; --i, v /= 27) s[i] = SUFFIX[v % 27];
    s[2] = static_cast<char>('0' + v % 10);
    v /= 10;
    s[1] = FIRST[v % 36 + 1];
    s[0] = FIRST[v / 36];
    s.erase(s.find_last_not_of(' ') + 1);
    if (s.front() == ' ') s.erase(0, 1);
    if (standard(s) != n) return std::nullopt;  // (the one way of writing each call)
    return s;
}

std::uint64_t pack(std::string_view call, int tag, double delay_s, int channels, int client, bool wide) {
    if (tag < 0 || tag > 255 || channels < 1 || channels > (wide ? MAX_WIDE : MAX_CHANNELS) || client < 0 || client > CLIENT_MAX)
        throw std::invalid_argument("bad tag, channels or client bits");
    if (!(delay_s >= DELAY_MIN_S && delay_s <= DELAY_MAX_S)) throw std::invalid_argument("bad delay");
    return std::uint64_t{pack_call(call)} << 35 | static_cast<std::uint64_t>(tag) << 27 |
           static_cast<std::uint64_t>(std::nearbyint(delay_s / DELAY_STEP_S)) << 22 |
           static_cast<std::uint64_t>(channels + (wide ? MAX_CHANNELS : 0)) << 16 | static_cast<std::uint64_t>(client);
}

std::optional<Call> unpack(std::uint64_t p) {
    const auto call = unpack_call(static_cast<std::uint32_t>(p >> 35 & ((1u << 28) - 1)));
    const double delay = static_cast<double>(p >> 22 & 31) * DELAY_STEP_S;
    const int channels = static_cast<int>(p >> 16 & 63);
    if (!call || delay < DELAY_MIN_S || channels < 1 || channels > MAX_CHANNELS + MAX_WIDE) return std::nullopt;
    const bool wide = channels > MAX_CHANNELS;
    return Call{*call, static_cast<int>(p >> 27 & 255), delay, channels - (wide ? MAX_CHANNELS : 0), static_cast<int>(p & 0xFFFF), wide};
}

std::vector<double> tx_audio(std::uint64_t payload, const Form& f, int cap) {
    const cpm::Grid& g = front::floor_grid();
    const auto bits = hand::payload_bits(payload);
    const auto crc = hand::crc16(bits, CRC_SEED);
    Mat<std::uint8_t> u(1, hand::K);
    std::copy(crc.begin(), crc.end(), std::copy(bits.begin(), bits.end(), u[0]));
    const auto coded = decoder(f.format).code().encode(u);
    auto r = rows(f.format, f.dup);
    std::vector<std::uint8_t> sent(r.data.size() * static_cast<std::size_t>(g.bits), 0);
    for (int j = 0; j < CODED[static_cast<std::size_t>(f.format)]; ++j) sent[static_cast<std::size_t>(j)] = coded[0][sent_bit(f.format, j)];
    const auto t = cpm::to_tones(g, sent);
    for (std::size_t i = 0; i < r.data.size(); ++i) r.tone[static_cast<std::size_t>(r.data[i])] = t[i];
    auto x = cpm::bandpass(g, cpm::tones(g, r.tone, cpm::tx_filter(g, cap).glide), cap, true);
    const double peak = waveform::envelope_peak(x);
    for (double& v : x) v /= peak;
    return x;
}

std::optional<Received> receive(std::span<const double> x, const cpm::Lock& lock) {
    const cpm::Grid& g = front::floor_grid();
    const int fmt = lock.call.value(), E_bits = CODED.at(static_cast<std::size_t>(fmt));
    const auto r = rows(fmt, lock.dup);
    const int n = static_cast<int>(r.tone.size());
    const std::int64_t s0 = lock.start - front::floor_head_samples();
    const auto E = cpm::energies(g, x, s0, n, lock.cfo);
    // the payload's tones as the square law reads them, the known ones certain
    const auto M = cpm::tone_metric(g, E, cpm::Use::ctl);
    const auto m = static_cast<std::size_t>(g.m);
    Mat<double> P(E.rows, m);
    for (std::size_t i = 0; i < E.rows; ++i) {
        if (r.tone[i] >= 0) {
            P[i][r.tone[i]] = 1.0;
            continue;
        }
        const double mx = *std::max_element(M[i], M[i] + m);
        double s = 0.0;
        for (std::size_t k = 0; k < m; ++k) s += P[i][k] = std::exp(M[i][k] - mx);
        for (std::size_t k = 0; k < m; ++k) P[i][k] /= s;
    }
    const auto C = cpm::coh_metric(cpm::bins(g, x, s0, n, lock.cfo), P, cpm::COH_W, cpm::noise_n0(E));
    Mat<double> D(r.data.size(), m), Ed(r.data.size(), m);
    for (std::size_t i = 0; i < r.data.size(); ++i) {
        const auto at = static_cast<std::size_t>(r.data[i]);
        std::copy(C[at], C[at] + m, D[i]);
        std::copy(E[at], E[at] + m, Ed[i]);
    }
    const auto L = cpm::bit_llrs(g, D);
    Mat<float> llr(1, static_cast<std::size_t>(E_bits));
    for (int j = 0; j < E_bits; ++j) llr[0][sent_bit(fmt, j)] = static_cast<float>(L[static_cast<std::size_t>(j)]);
    const auto& dec = decoder(fmt);
    const auto res = dec.decode(llr);
    for (int li = 0; li < dec.list_size(); ++li) {
        const std::span<const std::uint8_t> u(res.paths[0] + static_cast<std::size_t>(li) * hand::K, hand::K);
        const auto crc = hand::crc16(u.first(hand::PAYLOAD), CRC_SEED);
        if (std::equal(crc.begin(), crc.end(), u.begin() + hand::PAYLOAD))
            return Received{hand::payload_int(u.first(hand::PAYLOAD)), cpm::measure(g, Ed, static_cast<int>(Ed.rows)).snr_est};
    }
    return std::nullopt;
}

}  // namespace data2g::handcall
