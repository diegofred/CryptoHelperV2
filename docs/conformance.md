# Conformance Report — implementation vs. docs/raw.md

Reference: `docs/raw.md` (advisory design document) vs. the implemented PoC.
The normative functional spec is `poc.md` (raw.md §6 designates it as the base document);
its conformance is tracked in `docs/slices.md` (Definition of Done §15: all 13 items verified).
This report covers what raw.md adds or states differently.

Legend: ✅ implemented as stated · ⚠️ partial/deviation · ❌ not implemented

## Core architecture — fully conformant

| raw.md requirement | Status | Notes |
|---|---|---|
| §1 Engine independent of data provider; Buda as first adapter | ✅ | `Exchanges::Adapter` contract; engine consumes `MarketBook` value objects only |
| §3.1 Triangular: ask on buy, bid on sell, taker fee per leg, book depth, min amount, capital per leg | ✅ | `OrderBookSimulator` + `ProfitabilityCalculator`; all BigDecimal |
| §3.2 Cross-market as graph routes, executable routes only (same funds environment) | ✅ | Single exchange ⇒ structurally same-funds; path comparison implemented |
| §4.1 REST bootstrap: markets, tickers, per-market ticker, order book | ✅ | All four GET endpoints |
| §4.2 WebSocket: book-sync / book-changed, 5-min snapshots, rebuild + recovery | ✅ | Slice 5, kill/restart verified live |
| §4.3 Hybrid strategy steps 1–6 (REST bootstrap → WS updates → periodic snapshots → invalidation on disconnect → only synchronized+fresh analysis) | ✅ | Verified end-to-end |
| §5 Two processes: `web` + `market_data`; Solid Queue for periodic tasks; state published to PostgreSQL (no Redis) | ✅ | `bin/market_data`; `CurrentOrderBook` table |
| §7 Three-level book storage: current state / historical snapshots | ✅ | `CurrentOrderBook` + `OrderBookSnapshot` |
| §12.A Detected ≠ executable opportunities kept separate | ✅ | `max_executable_amount` stored; evaluation at a fraction of bottleneck |
| §12.B Full order book consumption with effective average price | ✅ | Level-by-level simulator |
| §13 Capital currencies discovered dynamically, not hardcoded | ✅ | Every cycle evaluated in its own starting currency; simulations take capital in the route's currency |

## Differences — decide whether to apply

### 1. `POST /markets/:id/quotations` — simulator validation (§4.1) ✅ APPLIED
Implemented in the simulation flow: every executed leg is re-quoted by Buda's own
pricing engine (`ask_given_size` for sell legs, `bid_given_value` for buy legs) and the
net received amounts are compared. Results persist in `execution_details["quotation_validation"]`
and render on the simulation page ("Simulator vs. Buda quotation").
**Live validation (2026-12-18):** simulated vs. Buda delta within 0.012% on a real
USDC-CLP spread simulation — residual attributable to book movement between calls.

### 2. "Comparación estimado vs. simulado" (§2 Trading Simulation) ✅ APPLIED
The simulation page shows a side-by-side of the detection estimate (opportunity's
original final amount / net profit / net ROI) vs. the simulation result.

### 3. Configurable alerts / notifications (§2 Monitoring) ❌
**Recommendation: defer.** New concern (delivery channel, preferences); PoC goal is
analysis, not alerting. Revisit after the quotations validation.

### 4. Event log for disconnection diagnostics (§7, third storage level) ❌
We log to Rails' logger only; no persisted connection-event records.
**Recommendation: defer.** The dashboard's connection status + logs cover PoC needs.
Apply if/when running the market_data process unattended for days.

### 5. Analysis frequency decoupling — "analyze only affected markets" (§12.C) ⚠️
We decoupled frequencies (WS updates continuously; detection every 30s) but detection
recomputes **all** cycles from the full graph rather than only markets affected by changes.
**Recommendation: defer.** Current cost is trivial (~100 candidates/30s). Apply as an
optimization if market count or frequency grows (e.g. dirty-market set from the WS manager).

### 6. Amount precision / tick size (§3.1 "precisión permitida") ⚠️
Minimum order amounts are enforced; per-market price/amount precision (rounding to the
exchange's tick) is not modeled.
**Recommendation: defer.** Simulation-only PoC; rounding matters when orders become real.
Note it in the adapter interface when adding real execution.

### 7. Liquidity indicators on the Markets page (§2 Market Intelligence) ⚠️
Spread and volume are shown; depth-based liquidity (total bid/ask depth) is computed by
the engine but not surfaced per market.
**Recommendation: optional.** Trivial to add (sum of top-N levels) if useful for monitoring.

### 8. Multi-exchange readiness details ⚠️
Adapter interface and `Exchange` model exist, but `SyncMarketsJob` and detection hardcode
the `buda` slug.
**Recommendation: defer** until a second adapter exists (raw.md §10 also defers this).

## Deliberate deviations (already decided, no action)

| Item | raw.md suggestion | Implemented | Reason |
|---|---|---|---|
| Test framework | Minitest | RSpec + FactoryBot | User decision at Slice 0 |
| HTTP client | faraday | Net::HTTP stdlib | No extra dependency needed |
| JS/CSS | esbuild + Tailwind | importmap + plain CSS | Rails 8 defaults; sufficient for server-rendered UI |
| Stimulus controllers (`market_chart`, `simulation`) | custom controllers | Server-rendered SVG chart, standard forms | No live interactivity required yet; Hotwire/Turbo wired and available |
| `market_data/normalizer.rb` | separate normalizer | Normalization lives in the exchange adapter | Single normalization point per exchange; documented in slices.md |
| `PersistMarketSnapshotJob` | separate job | Inline persistence in collectors | Simpler, equally idempotent |
| `docs/` set (ARCHITECTURE, ARBITRAGE_ALGORITHMS, BUDA_API_INTEGRATION) | four docs | `poc.md` + `docs/slices.md` + `AGENTS.md` | Same content distributed; can split later |

## Exclusions respected (§10)

Trading automation, deposits/withdrawals, multi-exchange integration, ML price
prediction, market making, advanced backtesting — none implemented, as prescribed.

## Suggested order if you apply changes

1. ~~Quotations endpoint validation (#1) + estimated-vs-simulated comparison (#2)~~ — applied.
2. Liquidity indicators on Markets page (#7) — trivial, optional.
3. Everything else: defer until the PoC graduates to a longer-running/production tool.
