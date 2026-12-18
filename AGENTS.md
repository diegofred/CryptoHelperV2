# CryptoHelperV2 — Buda Arbitrage Monitor

Rails 8.1 app monitoring Buda.com markets for arbitrage opportunities (simulation only, never submits real orders). Full specification: `poc.md`.

## Commands

```bash
source ~/.asdf/asdf.sh          # Ruby 3.4.3 via asdf (.tool-versions)
bundle exec rspec               # test suite (live-API specs excluded by default)
bundle exec rspec -t live_api   # specs hitting the real Buda API
bundle exec rubocop             # lint
bin/jobs                        # Solid Queue supervisor (dispatcher + worker)
bin/rails server                # web server
rails db:prepare                # create/migrate databases
```

Run the web server, `bin/jobs`, and `bin/market_data` (WebSocket consumer) as separate processes. Long-lived processes must never run inside ordinary request processes.

## Architecture

- Modular monolith, three layers: presentation / domain / infrastructure (poc.md §3).
- `app/lib` — autoloadable domain/support code (e.g. `AppSettings` reads ENV at call time, stub with `ENV.replace` in tests).
- `app/services/exchanges/buda/` — Buda adapter; `app/services/market_data/`, `app/services/arbitrage/`, `app/services/simulations/` — domain services, one responsibility each.
- The arbitrage engine must not depend on Buda-specific API responses; adapters implement a common interface.
- Solid Queue is the job adapter for all environments (`config/application.rb`); queue tables live in the primary database (migration `20261218120000_create_solid_queue_tables`).

## Conventions

- **BigDecimal only for financial calculations — never Float.** Enforced by `spec/lint/no_floats_spec.rb` (scans `app/{models,services,lib,jobs}` for float literals and `to_f`; string literals are exempt). Build decimals from strings: `BigDecimal("0.8")` / `d("0.8")` in specs.
- Operational settings come from environment variables with defaults — see `.env.example` and `app/lib/app_settings.rb` (poc.md §10). `BUDA_API_KEY`/`BUDA_API_SECRET` are optional, never logged, never exposed to the frontend.
- No real trading orders or withdrawals, ever (poc.md §11).
- RSpec + FactoryBot; deterministic fixtures for all financial math; outbound HTTP blocked by WebMock except in `live_api: true` specs.
- Structured JSON logging in production (`lib/logging/json_formatter.rb`); readable default in development.

## Implementation slices

Tracked in `docs/slices.md` (scope, acceptance criteria, completion status per slice).

0. Foundation — Rails 8 + PostgreSQL + Solid Queue + RSpec + env config + BigDecimal guard. **Done.**
1. Exchange adapter interface + Buda REST client + `SyncMarketsJob` + Exchange/Market models. **Done.**
2. Market data via REST: snapshot models, ticker/order-book collection jobs, freshness validator, Markets page. **Done.**
3. Arbitrage engine (pure domain, no I/O): GraphBuilder, CycleFinder (2–3 legs), OrderBookSimulator, ProfitabilityCalculator. **Done.**
4. Detection pipeline + opportunity history: detector job polling DB, fingerprint dedup, expiration, opportunities UI. **Done.**
5. WebSocket consumer: separate market_data process, book-sync/book-changed handling, REST recovery, market allowlist. **Done.**
6. Simulations: create/runner/report + `ArbitrageSimulation` + capital-scenario UI. **Done.**
7. Dashboard: overview metrics, historical profitability chart, settings. **Done.**

All slices complete — PoC Definition of Done (poc.md §15) verified; see docs/slices.md for the walkthrough.
