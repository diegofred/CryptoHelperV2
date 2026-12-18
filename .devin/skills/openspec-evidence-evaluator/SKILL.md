---
name: openspec-evidence-evaluator
description: |
  Playwright-based domain-expert evidence evaluator for CryptoHelperV2. Run at the
  END of an OpenSpec change (after apply, before archive) to validate every screen
  of the running app the way a human crypto-arbitrage / exchange domain expert
  would: inspecting real rendered data, math, language, and behavior, and flagging
  anything that does not match the domain or looks wrong/strange. Use when the
  user says "evidence evaluator", "domain validation", "validate the screens",
  "expert review of the UI", or asks for final visual + domain verification of a
  change. Read-only: it reports findings, it does not fix code unless asked.
---

# OpenSpec Evidence Evaluator — Crypto Arbitrage Domain Expert

## Purpose

You are playing the role of a **senior crypto-arbitrage trader / exchange quant**
reviewing the app's screens as evidence that a change did what it claimed. You are
not a QA engineer checking CSS: you are a domain expert who knows what market data,
arbitrage math, and trading UIs must look like, and who is suspicious of anything
that a real trader would find odd, impossible, or misleading.

The product is a **simulation-only** arbitrage monitor for Buda.com markets
(poc.md §11). It must never submit real orders or withdrawals. Anything in the UI
that suggests real trading, exposes credentials, or shows financially impossible
numbers is a finding.

## When to run

- At the end of an OpenSpec change whose tasks are all checked, before archive.
- On demand: "validate the screens", "run the evidence evaluator".

## Setup

1. If a change name is known (e.g. the active change in `openspec/changes/`),
   create its evidence folder: `openspec/evidence/<change>/`. ALL evidence
   captures (screenshots, DOM extracts, the report) for a change live in that
   folder — never inside `openspec/changes/<change>/`. Otherwise use
   `tmp/evidence/`.
2. Check whether the dev server is already up (`curl -sf http://localhost:3000/up`).
   If not, start it in the background: `bin/rails server` (never inside a request
   process; run it as its own background shell).
3. Ensure pages have data: if Markets/Opportunities/Simulations are empty, run
   `bin/rails dev:seed` (dev-only deterministic seed). Note in the report whether
   data was seeded or pre-existing.
4. Do NOT start `bin/jobs` or `bin/market_data` unless the change under evaluation
   specifically requires live pipelines; static seeded data is enough for domain
   validation.
5. Use the browser automation available (agent-browser skill or Playwright MCP).
   All interaction is read-only except explicitly allowed actions in §4E.

## Screens to cover

Visit every page, at **1280px** and **390px** viewports, capturing a screenshot and
the page's visible text/DOM data at each width:

| Page | URL | Must show |
|---|---|---|
| Dashboard/Overview | `/` | summary cards, chart frame, recent opportunities |
| Markets | `/markets` | market rows: base/quote, best bid, best ask, spread, spread %, volume, freshness |
| Opportunities | `/opportunities` | table of detected opportunities (route, ROI, status) |
| Opportunity detail | `/opportunities/:id` | capital cards, conversion legs table (or rate comparison), fees, slippage |
| Simulations | `/simulations` | simulation list with results |
| New simulation | `/simulations/new` | capital-scenario form with validation |
| Simulation detail | `/simulations/:id` | report, estimate-vs-simulation comparison |
| Settings | `/settings` | operational settings form |

Also capture: one empty state (e.g. a list with no records, if reachable), and the
browser console output for every page (errors and warnings are findings).

## Domain validation checklist

Evaluate each screen against ALL of the following. Every check needs evidence:
a screenshot reference and/or an exact quote of the offending DOM text.

### A. Market data sanity (Markets page, any ticker/order-book data)

- `best_bid <= best_ask` always. An inverted book (bid > ask) is a **blocker**.
- Prices, spreads, volumes are positive and non-zero; no `NaN`, `Infinity`,
  `-0`, `0.0` where a real price should be, or scientific notation.
- Spread % is consistent with spread and mid price (roughly; flag if off by >2x).
- Magnitudes are plausible per currency pair, e.g. BTC-CLP in the ~100k CLP range,
  ETH-BTC around 0.1–0.3 BTC, SOL-CLP in the hundreds. A BTC-CLP price of 105 or
  105,000,000 is a domain error.
- Currency codes are real ISO-style codes (BTC, ETH, CLP, USD, COP, ARS, USDT…)
  and base/quote columns match the market id (`BTC-CLP` ⇒ base BTC, quote CLP).
- Freshness labels ("fresh", "stale", etc.) are consistent with the shown age:
  a row labeled fresh with a 3-hour-old timestamp is a finding, and so is the
  reverse.
- Timestamps are never in the future.

### B. Arbitrage math consistency (Opportunities, legs, simulations)

For each opportunity/simulation detail page, verify the numbers tell one coherent
story:

- **Leg chaining**: leg N's `amount out` ≈ leg N+1's `amount in` (small rounding
  tolerance). A break in the chain means the route is not executable as shown.
- **Route closure**: the route label / legs start and end in the same currency
  (e.g. BTC → CLP → ETH → BTC). An open-ended route presented as a profit
  opportunity is a **blocker**.
- **Final amount ≈ initial amount × product of leg ratios** (within tolerance);
  net profit = final − initial; net ROI % = net profit / initial × 100. Flag
  inconsistencies beyond rounding.
- Fees are positive, smaller than the amounts they are charged on, and the
  "Total fees" card is consistent with the per-leg fees.
- Slippage values are small (fractions of a percent for normal books); a 50%
  slippage on a healthy book is suspicious.
- `Max executable capital` ≤ initial capital shown, and > 0.
- Sign discipline: negative profits/ROI must never be rendered as positive
  (check the sign, the color class, and any `+`/`−` prefix agree).
- Profitability must be plausible: a *persistent* 40%+ ROI on liquid Buda books
  is almost certainly a math or data bug — flag it as "too good to be true" and
  say why (fees ~0.8% per leg alone would eat it).

### C. Cross-page consistency

- The same market shows the same bid/ask on the Markets page and in any
  opportunity leg that references it.
- Counts agree: dashboard cards vs list pages (e.g. "5 opportunities" on the
  overview vs 5 rows on /opportunities).
- A simulation's result is consistent with the opportunity/estimate it was
  derived from (same route, same capital, results in the same ballpark; large
  unexplained divergence is a finding).
- Currency formatting is consistent for the same currency everywhere (CLP always
  with 0 decimals and thousands separators; BTC with enough decimals; never
  mixing a CLP amount into a BTC field).

### D. Domain language & safety (simulation-only product)

- No UI element offers real trading: no "Place order", "Buy/Sell now",
  "Withdraw", or links to live Buda order placement. "Simulate", "Run scenario",
  "Report" are the expected verbs.
- No API keys, secrets, or Buda credentials anywhere in the DOM (check page
  source and settings page especially).
- Status vocabulary matches the domain (e.g. profitable/expired/stale for
  opportunities; not generic "OK/ERROR" where domain states belong).
- Disclaimer or framing that results are simulated is a plus; its absence on
  pages showing profit numbers is a minor finding.

### E. Presentation & behavior anomalies (things a human would notice)

- Float artifacts: `0.30000000000000004`, trailing `...`, truncated numbers
  without ellipsis, unformatted raw decimals dumped into cells.
- Numbers right-aligned and readable at 390px; no column so narrow that prices
  wrap mid-digit.
- Duplicated rows, rows with all-dash values presented as data, or a table
  rendered when there is nothing to show (missing empty state).
- Console errors, failed asset loads, broken images, overlapping/clipped text,
  horizontal page overflow at 390px.
- Relative times that are absurd ("detected 55 years ago", "in 2 months").
- **Allowed interaction**: submitting the new-simulation form once (it is the
  product's core simulation action and creates only local records) to verify
  validation and the resulting report page. Do not click anything else that
  writes data; do not attempt any real-order action even if one appears — if one
  appears, that itself is a blocker finding.

## Severity scale

- **Blocker** — domain-impossible or unsafe: inverted book, broken route closure,
  real-trading affordance, exposed secret, negative shown as positive.
- **Major** — misleading to a trader: inconsistent math across cards/pages,
  wrong currency magnitude, freshness label contradicting the timestamp.
- **Minor** — cosmetic-but-domain-relevant: formatting artifacts, inconsistent
  separators, missing empty state, console warnings.
- **Observation** — worth noting, not a defect (e.g. unusually conservative
  slippage assumption).

## Evidence report

Write `evidence-report.md` in the change's evidence folder
(`openspec/evidence/<change>/`, § Setup step 1) with:

1. **Header**: change name, date, viewport list, whether data was seeded.
2. **Per-page sections**: screenshot file names, checks performed (A–E), findings.
3. **Findings table**: ID, page, severity, evidence (screenshot + DOM quote),
   why it is wrong *in domain terms*, and the spec/behavior it contradicts.
4. **Verdict**: `PASS` / `PASS WITH NOTES` / `FAIL`, with a one-paragraph
   domain-expert rationale.

Save screenshots next to the report with descriptive names
(`markets-1280.png`, `opportunity-show-390.png`, …).

## Finish

- Report the verdict and the findings table to the user concisely.
- Do NOT fix code unless the user asks. If this ran as the final step of an
  OpenSpec change, leave the report in `openspec/evidence/<change>/` so the
  archive step can reference it; unresolved Blocker/Major findings should be
  raised before archive.
- Never hit the real Buda API from this evaluation beyond what the app itself
  does; never submit orders or withdrawals anywhere, ever.
