# Implementation Slices — Tracking

Source of truth for scope: `poc.md`. Working conventions: `AGENTS.md`.

**Status legend:** ⬜ not started · 🔄 in progress · ✅ done

## Confirmed decisions

| Decision | Choice |
|---|---|
| Build order | Arbitrage engine (pure domain) before WebSocket consumer |
| Cross-market arbitrage | Path comparison (direct vs 2-leg indirect routes) **plus** intra-market spread as a separate strategy |
| Detection trigger | Recurring Solid Queue job polling persisted current book state |
| Test framework | RSpec + FactoryBot, deterministic fixtures, WebMock with `live_api` tagged specs |
| WS market scope | `MARKET_SUBSCRIPTION_ALLOWLIST` env var; empty = top markets by volume capped at `MARKET_SUBSCRIPTION_CAP` (20) |
| Snapshot retention | Prune snapshots older than `SNAPSHOT_RETENTION_DAYS` (30) |
| Opportunity dedup | Fingerprint = sorted currency route + strategy + exchange; upsert while active, new record only after `expired_at` |
| UI authentication | None for the PoC (single-user local tool) |

---

## Slice 0 — Foundation ✅

**Goal:** runnable skeleton with conventions enforced.

**Scope**
- Rails 8.1 + PostgreSQL 18, Ruby 3.4.3 (asdf, `.tool-versions`)
- Solid Queue as job adapter for all environments; queue tables in primary DB (migration `20261218120000_create_solid_queue_tables`)
- RSpec + FactoryBot + WebMock (`live_api: true` specs excluded by default)
- BigDecimal conventions: `d()` spec helper + `spec/lint/no_floats_spec.rb` guard (no float literals / `to_f` in `app/{models,services,lib,jobs}`)
- Env-driven settings: `app/lib/app_settings.rb` (poc.md §10) + `.env.example`
- Structured JSON logging in production (`lib/logging/json_formatter.rb`)
- `AGENTS.md` with commands, architecture and conventions

**Done when:** app boots, `db:prepare` works, `bin/jobs` runs jobs end-to-end, specs + rubocop green. ✅ (verified: enqueue → worker execution)

---

## Slice 1 — Exchange adapter + Buda REST client ✅

**Goal:** exchange-agnostic adapter interface with a working Buda implementation; markets synchronized.

**Scope**
- `ExchangeAdapter` interface: `fetch_markets`, `fetch_tickers`, `fetch_order_book`, `subscribe_order_books`, `normalize_market`, `normalize_order_book`
- `app/services/exchanges/buda/`: `client.rb`, `markets.rb`, `tickers.rb`, `order_book.rb`, `normalizer.rb` (Buda `[amount, currency]` string pairs → BigDecimal)
- HTTP timeouts, response validation, error handling (poc.md §11)
- `Exchange` + `Market` models (unique index `exchange_id + market_id`), `SyncMarketsJob` (idempotent upsert)
- Tests: fixtures-based unit tests + `live_api` integration tests

**Out of scope:** WebSocket (`subscribe_order_books` raises `NotImplementedError` until Slice 5), private/authenticated endpoints.

**Done when:** `SyncMarketsJob` populates all Buda markets idempotently; adapter unit tests pass against recorded fixtures. ✅ (verified: 26 markets synced live, rerun idempotent, 33 unit specs + 3 live specs green)

---

## Slice 2 — Market data via REST (fallback mode) ✅

**Goal:** end-to-end market data flow without WebSocket.

**Scope**
- `MarketSnapshot` + `OrderBookSnapshot` models (JSONB bids/asks, `synchronized` flag, explicit decimal precision)
- `CollectTickersJob`, `CollectOrderBooksJob` (REST polling, rate-limit aware)
- `FreshnessValidator` (`MARKET_DATA_MAX_AGE_SECONDS`, default 3s) — stale/unsynchronized data flagged
- Snapshot persistence at `MARKET_SNAPSHOT_INTERVAL`; retention pruning job
- Markets page UI: market, base/quote, best bid/ask, spread, volume, freshness

**Out of scope:** WebSocket live updates, arbitrage detection.

**Done when:** REST polling keeps fresh snapshots for all active markets; Markets page shows live bid/ask/spread/freshness. ✅ (verified live: 20 markets collected per cycle, full-depth books persisted, page renders bid/ask/spread/age)

**Notes / deviations**
- Buda's all-tickers endpoint (`GET /tickers`) only returns `last_price`, so ticker collection uses one throttled request per market (`fetch_ticker`), same as order books. `fetch_tickers` remains available on the adapter.
- Snapshots are persisted inline by the collector instead of a separate `PersistMarketSnapshotJob` — simpler and equally idempotent; revisit if persistence grows heavier.
- Recurring schedules live in `config/recurring.yml` (30s collect cycles in dev and prod; retention prune daily). UI freshness display uses display thresholds (fresh/aging/stale at 30s/120s); the 3s `MARKET_DATA_MAX_AGE_SECONDS` gate applies to opportunity detection in Slice 4.

---

## Slice 3 — Arbitrage engine (pure domain) ✅

**Goal:** the core calculation engine, fully unit-tested, zero I/O.

**Scope**
- `GraphBuilder`: currencies as nodes, each market as two directed edges (Base→Quote sells into bids; Quote→Base buys from asks)
- `CycleFinder`: 2- and 3-leg cycles (`ARBITRAGE_MAX_CYCLE_LENGTH`), dedup of rotations/reversals
- `OrderBookSimulator`: level-by-level consumption, effective execution price, min-order checks, remaining capital per leg
- `ProfitabilityCalculator`: fees per leg, slippage, `net_profit`, `net_roi`, max executable capital (route bottleneck liquidity)
- Strategy outputs: triangular (3-leg closed cycles), cross-market path comparison (direct vs 2-leg indirect), intra-market spread (2-leg same market)

**Out of scope:** persistence, jobs, UI, live data — pure value objects in, results out.

**Done when:** full §12 unit suite passes on deterministic fixtures (graph, cycles, conversion, book consumption, fees, slippage, profitability, precision). ✅ (31 engine specs; smoke-tested against 20 real Buda books → 40 cycles evaluated)

**Design decisions**
- Engine input is `Arbitrage::MarketBook` (pure data) — zero I/O, no ActiveRecord; Slice 4 wires DB snapshots into it.
- Fees are fractions applied to the received amount (`taker_fee / 100`); per-leg fees are compounded back to the starting currency through the remaining legs' simulated rates.
- Cycle dedup: rotations emitted once (canonical start = lexicographically smallest currency); 2-leg cycles are reversal-deduped (same trade set); 3-leg opposite directions are kept (different book sides = different trades).
- Cross-market comparison uses fee-adjusted top-of-book marginal rates; the actionable closed-cycle version is covered by triangular detection.
- `max_executable_amount` = min over legs of fill capacity converted back to the starting currency via preceding legs' rates.
- Minimum order: sell checks input vs `minimum_order_amount`; buy checks the gross base received.

---

## Slice 4 — Detection pipeline + opportunity history ✅

**Goal:** opportunities detected, deduplicated, persisted and browsable.

**Scope**
- `OpportunityDetector`: engine + freshness gate (rejects stale/unsynchronized data)
- `DetectArbitrageOpportunitiesJob`: recurring, polls persisted current book state
- `ArbitrageOpportunity` model + fingerprint dedup (no duplicates on repeated updates)
- Status lifecycle: `profitable`, `unprofitable`, `expired`, `stale_data`, `insufficient_liquidity`, `invalid_route`; `ExpireOpportunitiesJob`
- Opportunities list + detail UI (route, per-leg breakdown, order book side, effective price, fees, slippage, capital)

**Out of scope:** WebSocket-driven detection (Slice 5 switches the data source), simulations.

**Done when:** detection runs on REST data without duplicate records; stale data rejected; history queryable. ✅ (verified live: 100 candidates upserted from 20 markets, 18 profitable, UI list/detail render)

**Design decisions**
- Persisted strategies: `triangular`, `intra_market_spread`, `cross_market`. Cross-market candidates store the rate comparison (direct/indirect rates, advantage %) in the `cycle` JSONB with `net_profit`/`net_roi` nil — the actionable closed-cycle version is already covered by triangular detection.
- Dedup: partial unique index on `(exchange_id, fingerprint) WHERE expired_at IS NULL`; re-detections update metrics in place (`detected_at` = first seen, `last_seen_at` = most recent — `last_seen_at` added beyond spec §6 for TTL expiry).
- Expiry: `ExpireOpportunitiesJob` marks opportunities not re-detected within `OPPORTUNITY_TTL_SECONDS` (90s) as `expired`.
- Freshness: detector gates books with `DETECTION_MAX_AGE_SECONDS` (90s, REST-polling mode); the strict 3s `MARKET_DATA_MAX_AGE_SECONDS` gate applies to real-time WebSocket data in Slice 5.
- Capital: two-pass evaluation — nominal pass finds the liquidity bottleneck, final pass evaluates at `DETECTION_CAPITAL_FRACTION` (10%) of it; full bottleneck stored as `max_executable_amount`.
- `insufficient_liquidity` / `invalid_route` / `stale_data` statuses exist on the model but are not persisted by detection (invalid evaluations are skipped, stale books excluded).

---

## Slice 5 — WebSocket consumer (market_data process) ✅

**Goal:** real-time order books in a dedicated long-lived process.

**Scope**
- `websocket_client.rb`: `wss://realtime.buda.com/sub?channel=book%40<market_id>`, allowlist/cap-based subscription
- `book-sync` (full snapshot) / `book-changed` (delta: side, price level, amount change — handle level upsert/delete)
- In-memory `order_book_manager.rb` + `synchronizer.rb`; REST recovery on gap/disconnect; reconnection handling
- Persist normalized current state to PostgreSQL; periodic historical snapshots
- Switch detection data source to fresh state; `collector.rb` for REST fallback/recovery

**Out of scope:** private channels, trades channel.

**Done when:** kill/restart recovery test passes; detection consumes fresh in-memory-synced state; no analysis on unsynchronized books. ✅ (verified live: 20 markets streamed, seeded from REST, killed + restarted with full recovery; 131 specs green)

**Design decisions**
- New `CurrentOrderBook` table (one row per market, upserted every 2s) holds the WS-managed current state; historical `OrderBookSnapshot` rows append at `MARKET_SNAPSHOT_INTERVAL`.
- Detection reads `CurrentOrderBook.latest_per_market`, which picks whichever source (WS current state vs REST snapshot) has the newer `captured_at` — automatic failover when the market_data process dies.
- REST seed on connect (after 1s) marks books synchronized immediately; deltas older than the seed are discarded via event `ts`. Full `book-sync` snapshots (every 5 min) also re-sync.
- `book-changed` deltas adjust `{price => amount}` maps (negative change removes the level); out-of-order deltas dropped; books marked unsynchronized on disconnect and never served for analysis.
- Reconnect with exponential backoff (2s → 30s cap); run with `bin/market_data` alongside web server and `bin/jobs`.
- `websocket-client-simple` gem; its event blocks are instance_exec'd on its own client, so handlers are captured bound methods.

---

## Slice 6 — Simulations ✅

**Goal:** replay opportunities with configurable capital.

**Scope**
- `Simulations::Create`, `Runner`, `ReportBuilder`
- `ArbitrageSimulation` model with retained `market_data_timestamp` and JSONB `execution_details`
- UI: select opportunity, capital scenarios (`DEFAULT_SIMULATION_CURRENCY`/`CAPITAL`), fee/slippage assumptions
- Simulation history

**Done when:** a simulation with the opportunity's original inputs reproduces its math; history queryable. ✅ (verified live: triangular opportunity simulated against fresh WS books; UI form/report/history render)

**Design decisions**
- A simulation re-evaluates the opportunity's route against the **freshest** books at simulation time (WS current state preferred); `market_data_timestamp` = oldest book `captured_at` used.
- Route reconstruction: cycle legs (market/side) for triangular/spread; open path + indirect market ids for cross-market, with side derived from each market's base/quote orientation.
- Optional fee override (% per leg) in the form; otherwise market taker fees apply. Assumptions (fees, book timestamps) stored in `execution_details` JSONB.
- Cross-market simulations report the final amount in the destination currency; `net_profit`/`net_roi` stay nil (open path has no closed-loop profit).
- Statuses: `completed` / `failed` (with `invalid_reason` in details, e.g. `missing_market_data`).
- "Simulate this opportunity" deep-link from the detail page preselects it and defaults capital to the detection amount.

---

## Slice 7 — Dashboard + polish ✅

**Goal:** overview and Definition of Done.

**Scope**
- Overview: markets monitored, active opportunities, best net ROI, potential profit, data connection status, latest update, recent opportunities
- Historical profitability chart; settings page
- Housekeeping: retention job, log review, rubocop/brakeman clean

**Done when:** every item of poc.md §15 (Definition of Done, items 1–13) verified end-to-end. ✅

**Delivered**
- Overview (`/`): markets monitored, active opportunities, best net ROI + potential profit, market data connection status (live / REST fallback / disconnected), latest update, recent opportunities, dependency-free SVG historical profitability chart.
- Settings (`/settings`): read-only operational configuration + system status (queue, books, records).
- Housekeeping: snapshot retention job (daily), finished-queue cleanup, rubocop + brakeman clean.
- Ruby upgraded 3.4.3 → 3.4.13 (brakeman flagged critical RCE CVE-2026-132825).

**Definition of Done walkthrough (poc.md §15, verified live 2026-12-18)**

| # | Requirement | Status |
|---|---|---|
| 1 | Synchronizes all available Buda markets | ✅ 26 markets |
| 2 | Retrieves and maintains current order books | ✅ 20 books via WebSocket, freshest 6s old |
| 3 | Recovers correctly after WebSocket disconnections | ✅ kill/restart test + full process restart on Ruby upgrade |
| 4 | Identifies valid two- and three-leg conversion cycles | ✅ 40 cycles (20 three-leg) |
| 5 | Identifies triangular arbitrage opportunities | ✅ 20 triangular candidates per run |
| 6 | Evaluates alternative cross-market conversion routes | ✅ 60 cross-market comparisons |
| 7 | Calculates net profitability after fees | ✅ fees compounded to starting currency |
| 8 | Accounts for order book depth | ✅ level-by-level consumption + bottleneck capital |
| 9 | Rejects stale or unsynchronized market data | ✅ freshness gate in detection |
| 10 | Allows simulations with configurable capital | ✅ form + fee override |
| 11 | Persists opportunity history | ✅ 200 records (100 active + 100 expired) |
| 12 | Displays the results in a Rails dashboard | ✅ overview, markets, opportunities, simulations, settings |
| 13 | Never submits real trading orders | ✅ no order code exists; brakeman clean |
