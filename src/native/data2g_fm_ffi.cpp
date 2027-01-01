// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
#include "data2g_fm_ffi.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstring>
#include <deque>
#include <exception>
#include <limits>
#include <memory>
#include <optional>
#include <string>
#include <vector>

#include "arq/engine.hpp"
#include "arq/session.hpp"
#include "constellation/constellation.hpp"
#include "generated/config.hpp"
#include "host/host.hpp"
#include "modem/modem.hpp"

namespace {

using namespace data2g;

constexpr std::size_t MAX_IQ = 2048;  // symbols kept for the analysis plot
constexpr double MIN_T_TURN = 0.1, MAX_T_TURN = 6.3;  // CONNECT carries tenths in 6 bits

thread_local std::string g_error;

double clamp_turn(double t) {
  if (!std::isfinite(t)) return 1.0;
  return std::clamp(t, MIN_T_TURN, MAX_T_TURN);
}

double non_negative(double s) { return std::isfinite(s) && s > 0 ? s : 0.0; }

void copy_str(char* dst, std::size_t cap, std::string_view s) {
  const std::size_t n = std::min(cap - 1, s.size());
  std::memcpy(dst, s.data(), n);
  dst[n] = '\0';
}

}  // namespace

struct ht_d2g {
  std::unique_ptr<arq::Engine> engine;
  std::unique_ptr<host::Host> host;
  double t_turn = 1.0;
  std::string error;
  std::deque<std::string> lines;
  std::deque<std::uint8_t> data;
  std::deque<std::vector<float>> tx;
  std::vector<double> in;

  bool analysis = false;
  // the burst being read (set by on_burst, completed by on_decoded) and the last complete one
  std::optional<ht_d2g_burst> reading, ready;
  std::vector<float> reading_iq, reading_points, ready_iq, ready_points;

  void drain() {
    for (auto& l : host->out_cmd) lines.push_back(std::move(l));
    host->out_cmd.clear();
    host->out_kiss_refs.clear();
    data.insert(data.end(), host->out_data.begin(), host->out_data.end());
    host->out_data.clear();
  }

  void finish_burst() {
    if (!reading) return;
    ready = reading;
    ready_iq = std::move(reading_iq);
    ready_points = std::move(reading_points);
    reading.reset();
    reading_iq.clear();
    reading_points.clear();
  }

  void on_burst(const arq::BurstHeard& b) {
    finish_burst();  // one never read: keep what we have of it
    ht_d2g_burst info{};
    info.snr_db = b.snr_db ? *b.snr_db : std::numeric_limits<double>::quiet_NaN();
    info.n_cw = b.n_cw;
    info.decoded = -1;
    info.failed = -1;
    info.lost = b.lost ? 1 : 0;
    copy_str(info.submode, sizeof info.submode, b.submode);
    if (b.heard.ofdm && b.heard.ofdm->spec) {
      const auto& spec = *b.heard.ofdm->spec;
      copy_str(info.constellation, sizeof info.constellation, spec.constellation);
      if (analysis) {
        const auto y = modem::equalized(*b.heard.ofdm);
        const std::size_t step = y.size() / MAX_IQ + 1;
        for (std::size_t i = 0; i < y.size(); i += step) {
          reading_iq.push_back(static_cast<float>(y[i].real()));
          reading_iq.push_back(static_cast<float>(y[i].imag()));
        }
        if (const auto* c = constellation::find(spec.constellation))
          for (const auto& p : c->points) {
            reading_points.push_back(static_cast<float>(p.real()));
            reading_points.push_back(static_cast<float>(p.imag()));
          }
      }
    }
    info.n_iq = static_cast<int32_t>(reading_iq.size() / 2);
    info.n_points = static_cast<int32_t>(reading_points.size() / 2);
    reading = info;
    if (b.lost) finish_burst();  // no on_decoded follows a lost one
  }

  void on_decoded(int decoded, int failed) {
    if (!reading) return;
    reading->decoded = decoded;
    reading->failed = failed;
    finish_burst();
  }
};

extern "C" {

int32_t ht_d2g_sample_rate(void) { return config::FS; }

int32_t ht_d2g_protocol_version(void) { return config::PROTOCOL_VERSION; }

const char* ht_d2g_version(void) {
  static const std::string v(host::VERSION);
  return v.c_str();
}

const char* ht_d2g_last_global_error(void) { return g_error.c_str(); }

const char* ht_d2g_last_error(ht_d2g* h) { return h ? h->error.c_str() : g_error.c_str(); }

ht_d2g* ht_d2g_create(const char* mycall, int64_t seed, double ptt_delay_s, double tx_latency_s,
                      double t_turn_s) {
  try {
    auto h = std::make_unique<ht_d2g>();
    h->t_turn = clamp_turn(t_turn_s);
    arq::EngineConfig cfg;
    cfg.ptt_delay_s = non_negative(ptt_delay_s);
    if (seed >= 0) cfg.seed = static_cast<std::uint64_t>(seed);
    cfg.worker = false;
    arq::EngineHooks hooks;
    ht_d2g* raw = h.get();
    // Every session advertises our turnaround (the engine's own default is 1.0 s).
    hooks.session = [raw](const std::string& call, std::shared_ptr<arq::Policy> policy,
                          std::shared_ptr<arq::Rng> rng, const std::vector<std::string>& aliases,
                          double stats_interval_s) {
      return std::make_shared<arq::Session>(call, std::move(policy), raw->t_turn, std::move(rng), aliases,
                                            stats_interval_s);
    };
    h->engine = std::make_unique<arq::Engine>(mycall && *mycall ? mycall : "NOCALL", cfg, std::move(hooks));
    h->engine->set_tx_latency(non_negative(tx_latency_s));
    h->host = std::make_unique<host::Host>(*h->engine);
    h->host->data2g = true;  // Data2G-aware client: DISCONNECTED carries its reason
    h->engine->set_after_block([raw](bool ptt) { raw->host->after_step(ptt); });
    h->engine->set_on_burst([raw](const arq::BurstHeard& b) { raw->on_burst(b); });
    h->engine->set_on_decoded([raw](int decoded, int failed) { raw->on_decoded(decoded, failed); });
    return h.release();
  } catch (const std::exception& e) {
    g_error = e.what();
  } catch (...) {
    g_error = "unknown error";
  }
  return nullptr;
}

void ht_d2g_destroy(ht_d2g* h) {
  if (!h) return;
  try {
    h->host.reset();
    if (h->engine) h->engine->stop();
    h->engine.reset();
  } catch (...) {
  }
  delete h;
}

int32_t ht_d2g_set_tx_path(const char* path) {
  try {
    modem::set_tx_path(path ? path : "");
    return 0;
  } catch (const std::exception& e) {
    g_error = e.what();
    return -1;
  }
}

int32_t ht_d2g_set_timing(ht_d2g* h, double ptt_delay_s, double tx_latency_s, double t_turn_s) {
  if (!h) return -1;
  h->engine->set_ptt_delay(non_negative(ptt_delay_s));
  h->engine->set_tx_latency(non_negative(tx_latency_s));
  h->t_turn = clamp_turn(t_turn_s);
  return 0;
}

int32_t ht_d2g_step(ht_d2g* h, const float* in, int32_t n, float* out) {
  if (!h || n < 0 || (n > 0 && (!in || !out))) return -1;
  try {
    h->in.assign(in, in + n);
    auto o = h->engine->step(h->in);
    const std::size_t m = std::min(o.audio.size(), static_cast<std::size_t>(n));
    for (std::size_t i = 0; i < m; ++i) out[i] = static_cast<float>(o.audio[i]);
    std::fill(out + m, out + n, 0.0f);
    if (o.tx_burst) {
      const auto& b = *o.tx_burst;
      const std::size_t to = std::min(o.tx_to, b.size());
      const std::size_t from = std::min(o.tx_from, to);
      // tx_prebuffer is 0, so the burst is built before it is keyed; the wait is a safety net.
      b.wait(to, std::chrono::milliseconds(5000));
      const auto v = b.view();
      std::vector<float> burst(to - from);
      for (std::size_t i = from; i < to; ++i) burst[i - from] = static_cast<float>(i < b.ready() ? v[i] : 0.0);
      h->tx.push_back(std::move(burst));
    }
    h->drain();
    return o.ptt ? 1 : 0;
  } catch (const std::exception& e) {
    h->error = e.what();
  } catch (...) {
    h->error = "unknown error";
  }
  return -1;
}

int32_t ht_d2g_command(ht_d2g* h, const char* line) {
  if (!h || !line) return -1;
  try {
    h->host->command(line);
    h->drain();
    return 0;
  } catch (const std::exception& e) {
    h->error = e.what();
  } catch (...) {
    h->error = "unknown error";
  }
  return -1;
}

int32_t ht_d2g_data_in(ht_d2g* h, const uint8_t* data, int32_t n) {
  if (!h || n < 0 || (n > 0 && !data)) return -1;
  try {
    h->host->data_in(arq::ByteView(data, static_cast<std::size_t>(n)));
    h->drain();
    return 0;
  } catch (const std::exception& e) {
    h->error = e.what();
  } catch (...) {
    h->error = "unknown error";
  }
  return -1;
}

int32_t ht_d2g_poll_line(ht_d2g* h, char* buf, int32_t cap) {
  if (!h || h->lines.empty()) return 0;
  const auto& l = h->lines.front();
  const auto len = static_cast<int32_t>(l.size());
  if (!buf || cap < len + 1) return -(len + 1);
  std::memcpy(buf, l.data(), l.size());
  buf[len] = '\0';
  h->lines.pop_front();
  return len;
}

int32_t ht_d2g_poll_data(ht_d2g* h, uint8_t* buf, int32_t cap) {
  if (!h || !buf || cap <= 0) return 0;
  const auto n = static_cast<int32_t>(std::min<std::size_t>(h->data.size(), static_cast<std::size_t>(cap)));
  std::copy_n(h->data.begin(), n, buf);
  h->data.erase(h->data.begin(), h->data.begin() + n);
  return n;
}

int32_t ht_d2g_tx_pending(ht_d2g* h) {
  if (!h || h->tx.empty()) return 0;
  return static_cast<int32_t>(h->tx.front().size());
}

int32_t ht_d2g_take_tx(ht_d2g* h, float* buf, int32_t cap) {
  if (!h || h->tx.empty() || !buf) return 0;
  const auto& b = h->tx.front();
  if (cap < static_cast<int32_t>(b.size())) return -1;
  std::copy(b.begin(), b.end(), buf);
  const auto n = static_cast<int32_t>(b.size());
  h->tx.pop_front();
  return n;
}

void ht_d2g_set_analysis(ht_d2g* h, int32_t on) {
  if (h) h->analysis = on != 0;
}

int32_t ht_d2g_take_burst(ht_d2g* h, ht_d2g_burst* out) {
  if (!h || !h->ready || !out) return 0;
  *out = *h->ready;
  h->ready.reset();
  return 1;
}

int32_t ht_d2g_burst_iq(ht_d2g* h, float* iq, int32_t cap) {
  if (!h || !iq || cap <= 0) return 0;
  const auto n = std::min<std::size_t>(h->ready_iq.size(), static_cast<std::size_t>(cap) & ~std::size_t{1});
  std::copy_n(h->ready_iq.begin(), n, iq);
  return static_cast<int32_t>(n / 2);
}

int32_t ht_d2g_burst_points(ht_d2g* h, float* iq, int32_t cap) {
  if (!h || !iq || cap <= 0) return 0;
  const auto n = std::min<std::size_t>(h->ready_points.size(), static_cast<std::size_t>(cap) & ~std::size_t{1});
  std::copy_n(h->ready_points.begin(), n, iq);
  return static_cast<int32_t>(n / 2);
}

}  // extern "C"
