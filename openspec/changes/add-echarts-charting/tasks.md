# Tasks

## 1. Vendor ECharts via importmap

- [x] 1.1 Run `./bin/importmap pin echarts` and verify `vendor/javascript/echarts.js` (or equivalent ESM entry) exists and `config/importmap.rb` gains the `pin "echarts"` line; verify `bundle exec rails runner 'puts Rails.application.config.importmap.to_json(resolver: ActionController::Base.helpers)'` includes echarts (spec: Chart library is locally available)

## 2. Server-side chart data contract

- [x] 2.1 TDD: rewrite `spec/helpers/chart_helper_spec.rb` with failing tests for `ChartHelper#profitability_chart_data` — series points serialize as `{ timestamp: ISO 8601 string, roi: decimal string }` using `d("1.5")`-style fixtures, valid JSON, and no `Float` values (spec: Chart data comes from the server as JSON)
- [x] 2.2 Implement `ChartHelper#profitability_chart_data(series)` (BigDecimal `#to_s` for ROI, `iso8601` for timestamps) and verify the new helper spec passes plus `bundle exec rspec spec/lint/no_floats_spec.rb` stays green (spec: Chart data comes from the server as JSON)

## 3. Stimulus chart controller

- [x] 3.1 Create `app/javascript/controllers/chart_controller.js`: parse embedded JSON payload on `connect()`, dynamic `import("echarts")`, `init`/`setOption` with time axis, zero baseline, hover tooltip, and colors read from the `--color-*` design tokens; verify the file is registered by `pin_all_from` (importmap JSON includes `controllers/chart`) (spec: Dashboard profitability chart is interactive; Charts follow the shared dark theme)
- [x] 3.2 Implement Turbo-safe lifecycle: `dispose()` the ECharts instance and disconnect the `ResizeObserver` in `disconnect()`; verify by code review that connect/disconnect are symmetric (spec: Chart survives Turbo navigation)

## 4. Dashboard view migration

- [x] 4.1 TDD: add a failing request/view-level spec asserting the dashboard embeds the JSON payload (`<script type="application/json">` with `{ timestamp, roi }` entries) when the series has ≥ 2 points (spec: Chart data comes from the server as JSON)
- [x] 4.2 TDD: add a failing spec asserting the dashboard renders the empty-state message and no chart payload when the series has < 2 points (spec: Chart empty state)
- [x] 4.3 Update `app/views/dashboard/show.html.erb` to render `<div data-controller="chart">` with the embedded payload from `profitability_chart_data`, and the empty-state markup otherwise; verify both new specs pass (spec: Dashboard profitability chart is interactive; Chart empty state)

## 5. Remove the SVG chart path

- [x] 5.1 Grep for `profitability_chart_svg` usages and confirm only `dashboard/show.html.erb` and `spec/helpers/chart_helper_spec.rb` referenced it; then delete `ChartHelper#profitability_chart_svg`/`empty_chart` and any remaining SVG-chart spec examples — verify `bundle exec rspec spec/helpers/chart_helper_spec.rb` passes with no dangling references (spec: Dashboard profitability chart is interactive)

## 6. Integration verification

- [x] 6.1 Run the full suite and quality gates: `bundle exec rspec`, `bundle exec rubocop`, `bundle exec brakeman` — all green (verifies no regression across slices)
- [x] 6.2 Run the agent-driven visual verification pass over the dashboard at desktop (1280px) and mobile (390px): chart renders with axes/tooltip/zero baseline, tokens match the dark theme, navigating away and back via Turbo re-renders cleanly, and no external CDN requests appear in the network log (spec: all charting scenarios)

## Workflow follow-up

- Run the `openspec-evidence-evaluator` skill after the last task (per `openspec/config.yaml` verify guidance) and leave its report in `openspec/evidence/add-echarts-charting/`; resolve Blocker/Major findings before archiving.
- Archive the change after the project's review requirements are satisfied.
