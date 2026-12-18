# Buda Arbitrage Monitor
## Functional & Technical Specification

**Version:** 1.0  
**Status:** PoC — Initial Development  
**Backend:** Ruby on Rails 8  
**Database:** PostgreSQL  
**Exchange:** Buda.com  
**Execution Mode:** Simulation Only

---

## 1. Product Overview

Build a Ruby on Rails application that monitors cryptocurrency markets and identifies potential arbitrage opportunities.

The initial integration will use Buda.com, but the architecture must support additional exchanges without modifying the core arbitrage engine.

The application will provide:

- Real-time market monitoring.
- Triangular arbitrage detection.
- Cross-market arbitrage detection.
- Profitability calculations.
- Order book depth simulation.
- Historical opportunity tracking.
- Trading simulations.

No real trading orders will be submitted during this PoC.

## 2. Functional Scope

### 2.1 Market Intelligence

Responsibilities:

- Synchronize all available markets from Buda.
- Retrieve ticker information.
- Retrieve order books.
- Maintain real-time order book state.
- Track bid, ask and spread.
- Store historical market snapshots.
- Monitor market data freshness.
- Detect disconnected or stale markets.

Market information:

- Exchange.
- Market ID.
- Base currency.
- Quote currency.
- Minimum order amount.
- Maker fee.
- Taker fee.
- Active status.

### 2.2 Arbitrage Detection

Support two strategies.

**A. Triangular Arbitrage**

Find cycles containing three currency conversion operations.

Example:

A → B → C → A

Calculate the final amount after all fees and estimated execution costs.

**B. Cross-Market Arbitrage**

Compare alternative conversion paths between the same currencies.

Examples:

- Direct conversion versus indirect conversion.
- Different routes involving the same asset.
- Cycles involving different market combinations.

Both strategies should use a shared graph-based calculation engine.

For the initial implementation, limit cycle detection to two and three conversion legs, with triangular opportunities explicitly identified as three-leg cycles.

Only routes that can be evaluated with available market data should be considered.

### 2.3 Profitability Calculator

Inputs:

- Initial currency.
- Initial capital.
- Conversion route.
- Order book data.
- Trading fees.
- Market constraints.

Outputs:

- Amount exchanged per leg.
- Effective execution price.
- Fees per leg.
- Slippage.
- Final amount.
- Gross profit.
- Net profit.
- Net ROI.

All financial calculations must use Ruby BigDecimal.

Never use Float for financial calculations.

### 2.4 Trading Simulation

Allow users to simulate hypothetical opportunities.

Simulation parameters:

- Initial capital.
- Starting currency.
- Selected opportunity.
- Execution assumptions.
- Fee configuration.

Simulation results:

- Initial amount.
- Expected amount after each operation.
- Estimated fees.
- Estimated slippage.
- Final amount.
- Net profit/loss.
- Net ROI.

A simulation must retain the market data timestamp used for its calculations.

### 2.5 Opportunity History

Persist detected opportunities, including unprofitable candidates when useful for analysis.

Track:

- Detection timestamp.
- Expiration timestamp.
- Strategy.
- Currency route.
- Estimated profitability.
- Maximum estimated executable capital.
- Opportunity status.
- Market data freshness.

### 2.6 Dashboard

Provide:

- Total markets monitored.
- Active opportunities.
- Best current net ROI.
- Potential net profit.
- Market data connection status.
- Latest market update.
- Recent opportunities.
- Historical profitability chart.

## 3. Technical Architecture

Use a modular Rails monolith.

Core components:

- Presentation Layer.
- Domain Layer.
- Infrastructure Layer.

The arbitrage engine must not depend on Buda-specific API responses.

Exchange integrations must implement a common adapter interface.

### Exchange Adapter Interface

Expected operations:

- fetch_markets
- fetch_tickers
- fetch_order_book
- subscribe_order_books
- normalize_market
- normalize_order_book

Initial implementation:

BudaAdapter.

Future implementations:

- BinanceAdapter.
- KrakenAdapter.
- Other exchange adapters.

## 4. Market Data Ingestion

Use a hybrid REST + WebSocket architecture.

### REST

Use REST for:

- Initial market synchronization.
- Initial ticker collection.
- Initial order book snapshots.
- Recovery after disconnection.
- Periodic consistency checks.

### WebSocket

Use public Buda order book channels.

Handle:

- book-sync.
- book-changed.
- Connection errors.
- Reconnection.
- Market subscription management.
- Book synchronization state.

Maintain an in-memory working order book in the dedicated market_data process.

Persist normalized current book state in PostgreSQL.

Periodically persist historical snapshots.

Never analyze an unsynchronized order book.

### Data Freshness

Every market data object must contain:

- captured_at.
- received_at.
- exchange_timestamp, when available.
- synchronization_status.

Configurable maximum data age.

Initial default: 3 seconds for real-time opportunity calculations.

This is an application safety threshold, not a guarantee of execution latency.

## 5. Arbitrage Engine

### Graph Model

Represent currencies as graph nodes.

Represent each market as two directed conversion edges:

- Base → Quote.
- Quote → Base.

Each edge must contain the corresponding execution logic.

For Base → Quote, simulate selling the base currency against bids.

For Quote → Base, simulate buying the base currency using asks.

### Cycle Detection

Implement:

- GraphBuilder.
- CycleFinder.
- OpportunityDetector.

Initially limit the search to two- and three-leg cycles.

Avoid duplicate cycles caused by different starting nodes or reversed traversal.

### Profitability Calculation

For each conversion:

1. Identify the correct order book side.
2. Consume available price levels.
3. Calculate executed amount.
4. Apply trading fees.
5. Respect minimum trade requirements.
6. Calculate remaining capital.

Calculate:

net_profit = final_amount - initial_amount

net_roi = (net_profit / initial_amount) * 100

All values must be expressed in the same starting currency.

### Liquidity

An opportunity must include the maximum capital that can be processed through the complete route.

Do not assume that the best bid or ask is available for the entire order.

### Opportunity Classification

Possible statuses:

- profitable.
- unprofitable.
- expired.
- stale_data.
- insufficient_liquidity.
- invalid_route.

## 6. Database Design

### Exchange

- name: string
- slug: string
- active: boolean

### Market

- exchange_id: bigint
- market_id: string
- base_currency: string
- quote_currency: string
- maker_fee: decimal
- taker_fee: decimal
- minimum_order_amount: decimal
- active: boolean

Unique index:

exchange_id + market_id

### MarketSnapshot

- market_id: bigint
- best_bid: decimal
- best_ask: decimal
- last_price: decimal
- volume: decimal
- captured_at: datetime

### OrderBookSnapshot

- market_id: bigint
- bids: jsonb
- asks: jsonb
- captured_at: datetime
- synchronized: boolean

### ArbitrageOpportunity

- exchange_id: bigint
- strategy: string
- cycle: jsonb
- initial_currency: string
- initial_amount: decimal
- final_amount: decimal
- gross_profit: decimal
- total_fees: decimal
- estimated_slippage: decimal
- net_profit: decimal
- net_roi: decimal
- max_executable_amount: decimal
- status: string
- detected_at: datetime
- expired_at: datetime

### ArbitrageSimulation

- arbitrage_opportunity_id: bigint
- initial_currency: string
- initial_amount: decimal
- final_amount: decimal
- net_profit: decimal
- net_roi: decimal
- execution_details: jsonb
- market_data_timestamp: datetime
- status: string
- created_at: datetime

Use PostgreSQL decimal columns with explicit precision and scale.

Use JSONB for structured order book and simulation details.

Use indexes on market IDs, currencies, statuses and timestamps.

## 7. Application Services

### Exchange Integration

app/services/exchanges/buda/

- client.rb
- markets.rb
- tickers.rb
- order_book.rb
- websocket_client.rb
- normalizer.rb

### Market Data

app/services/market_data/

- collector.rb
- synchronizer.rb
- normalizer.rb
- order_book_manager.rb
- freshness_validator.rb

### Arbitrage

app/services/arbitrage/

- graph_builder.rb
- cycle_finder.rb
- opportunity_detector.rb
- profitability_calculator.rb
- order_book_simulator.rb
- opportunity_lifecycle.rb

### Simulation

app/services/simulations/

- create.rb
- runner.rb
- report_builder.rb

Keep each service focused on one responsibility.

## 8. Background Processing

Use Solid Queue.

Initial jobs:

- SyncMarketsJob
- CollectTickersJob
- CollectOrderBooksJob
- PersistMarketSnapshotJob
- DetectArbitrageOpportunitiesJob
- ExpireOpportunitiesJob

The WebSocket consumer runs as a separate long-lived process.

Avoid running long-lived socket connections inside ordinary Active Job workers.

## 9. User Interface

Use Rails views, Hotwire and Stimulus.

Navigation:

- Overview.
- Markets.
- Arbitrage Opportunities.
- Opportunity History.
- Simulations.
- Settings.

### Overview

Display:

- Markets monitored.
- Active opportunities.
- Best net ROI.
- Potential profit.
- Market data status.
- Recent opportunities.

### Markets

Display:

- Market.
- Base currency.
- Quote currency.
- Best bid.
- Best ask.
- Spread.
- Volume.
- Data freshness.

### Opportunity Details

Display:

- Conversion route.
- Each market involved.
- Order book side.
- Effective price.
- Amount exchanged.
- Fees.
- Slippage.
- Initial capital.
- Final capital.
- Net profit.
- Net ROI.

### Simulations

Allow the user to select an opportunity and simulate different initial capital amounts.

## 10. Configuration

Use environment variables for credentials and operational settings.

Initial configuration:

- BUDA_API_BASE_URL
- BUDA_API_KEY
- BUDA_API_SECRET
- MARKET_DATA_MAX_AGE_SECONDS
- MARKET_SNAPSHOT_INTERVAL
- ARBITRAGE_MIN_NET_ROI
- ARBITRAGE_MAX_CYCLE_LENGTH
- DEFAULT_SIMULATION_CURRENCY
- DEFAULT_SIMULATION_CAPITAL

Public market data should work without API credentials.

Private API credentials must remain optional.

Do not enable order creation or withdrawal permissions.

## 11. Security

- Encrypt sensitive credentials.
- Never log API secrets.
- Do not expose credentials to frontend code.
- Keep exchange access server-side.
- Do not implement real trading orders.
- Do not implement withdrawals.
- Validate all exchange responses.
- Implement API timeouts and error handling.

## 12. Testing Strategy

### Unit Tests

- Graph construction.
- Cycle detection.
- Conversion calculations.
- Order book consumption.
- Trading fee calculations.
- Slippage calculations.
- Profitability.
- Currency precision.
- Opportunity expiration.

### Integration Tests

- Buda REST client.
- Market synchronization.
- Ticker normalization.
- Order book normalization.
- WebSocket event handling.
- Reconnection and recovery.

### End-to-End Tests

- Dashboard loading.
- Market listing.
- Opportunity detection.
- Opportunity detail.
- Simulation creation.
- Historical results.

Use deterministic fixtures for all financial calculations.

## 13. Non-Functional Requirements

- Reliable WebSocket reconnection.
- No analysis on stale or unsynchronized data.
- Financial precision using BigDecimal.
- Structured application logs.
- Clear separation between exchange adapters and domain services.
- Idempotent background jobs.
- No duplicate opportunity records for repeated market updates.
- Configurable processing intervals.
- Database indexes for historical queries.

## 14. Implementation Roadmap

### Phase 1 — Foundation

- Create Rails application.
- Configure PostgreSQL.
- Configure Solid Queue.
- Create database models.
- Implement Buda REST client.
- Synchronize all available markets.
- Display market list.

### Phase 2 — Market Data

- Implement ticker collection.
- Implement REST order book snapshots.
- Implement WebSocket consumer.
- Implement book synchronization.
- Implement freshness validation.
- Persist market snapshots.

### Phase 3 — Arbitrage Engine

- Implement graph builder.
- Implement cycle detection.
- Implement triangular arbitrage.
- Implement cross-market route comparison.
- Implement order book simulator.
- Implement profitability calculator.

### Phase 4 — Dashboard

- Overview.
- Market monitor.
- Opportunities table.
- Opportunity detail.
- Historical opportunities.

### Phase 5 — Simulation

- Simulation configuration.
- Capital scenarios.
- Fee calculation.
- Slippage calculation.
- Simulation reports.
- Historical simulation analysis.

## 15. Definition of Done

The PoC is considered functional when:

1. It synchronizes all available Buda markets.
2. It retrieves and maintains current order books.
3. It recovers correctly after WebSocket disconnections.
4. It identifies valid two- and three-leg conversion cycles.
5. It identifies triangular arbitrage opportunities.
6. It evaluates alternative cross-market conversion routes.
7. It calculates net profitability after fees.
8. It accounts for order book depth.
9. It rejects stale or unsynchronized market data.
10. It allows simulations with configurable capital.
11. It persists opportunity history.
12. It displays the results in a Rails dashboard.
13. It never submits real trading orders.

---

**Final architectural principle:** The exchange provides market data, the domain engine identifies opportunities, and the simulation engine evaluates whether those opportunities could be profitable. These responsibilities must remain independent.



relevant info 

https://api.buda.com/#la-api-de-buda-com