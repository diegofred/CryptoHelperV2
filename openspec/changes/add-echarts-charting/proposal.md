# Proposal

## Why

The dashboard's historical profitability chart is a hand-rolled server-side SVG polyline (`ChartHelper#profitability_chart_svg`): no axes, no tooltips, no hover values, no responsive resizing. As the PoC grows (more chart surfaces are likely for simulations and market data), maintaining bespoke SVG rendering per chart does not scale and cannot offer interactive exploration of profitability history. Apache ECharts is a mature, dependency-free-via-importmap charting library that fits the existing Hotwire/importmap frontend (no bundler) and provides axes, tooltips, and theming out of the box.

## What Changes

- Add Apache ECharts as the project's charting library, pinned through the existing importmap setup (`bin/importmap pin echarts`, vendored under `vendor/javascript` — no npm/bundler pipeline introduced).
- Add a reusable Stimulus controller (`chart`) that initializes an ECharts instance on Turbo connect, disposes it on disconnect, resizes with the container, and reads its data from a server-rendered JSON payload.
- Replace the dashboard's SVG profitability chart with an ECharts line chart: time axis, ROI value axis with a zero baseline, hover tooltip, and the existing dark design tokens.
- Keep the server as the single source of truth for chart data: `Dashboard::StatsBuilder#profitability_series` stays; the view serializes the series to JSON (BigDecimal rendered as strings, parsed client-side) instead of rendering SVG points.
- Retire `ChartHelper#profitability_chart_svg` and its spec once the ECharts chart renders the same series.
- Assumption (recorded): "integrate ECharts for charts" means library integration + migrating the one existing chart (dashboard historical profitability); it does not add new chart surfaces. The Stimulus controller + JSON payload pattern is the reusable foundation for future charts.

## Capabilities

### New Capabilities

- `charting`: How the web UI renders data charts — the ECharts library integration, the reusable Stimulus chart controller lifecycle (connect/dispose/resize under Turbo), the server-to-client JSON data contract for financial series, empty-state handling when a series has too few points, and theming with the shared dark design tokens.

### Modified Capabilities

- (none — no existing spec names chart behavior; `web-ui`'s general presentation requirements continue to apply unchanged)

## Impact

- **Layers**: presentation only (views, helper, JavaScript/Stimulus). No domain, infrastructure, job, or `bin/market_data` changes; no consumer outside the web UI is affected, so API-equivalent endpoints are not applicable.
- **Affected code**: `app/views/dashboard/show.html.erb`, `app/helpers/chart_helper.rb`, `app/javascript/controllers/` (new `chart_controller.js`), `config/importmap.rb`, `vendor/javascript/` (vendored echarts), `spec/helpers/chart_helper_spec.rb` (replaced by controller/serialization specs).
- **Dependencies**: new vendored `echarts` asset (~1 MB minified, served locally; no CDN call at runtime, no outbound HTTP from Ruby).
- **Financial-data rule**: BigDecimal values are serialized as strings in the JSON payload and parsed client-side for display only; no Float arithmetic is introduced in Ruby (the no-floats lint spec stays green).
- **MCP actions**: not applicable — chart rendering is a browser-only visual concern with no operation suitable for agent/tool integration beyond the existing evidence-evaluator skill, which already covers visual verification.
- **Rollback plan**: the change is additive and self-contained. Rollback = `git revert` the change commits; this restores `ChartHelper#profitability_chart_svg`, the SVG spec, the dashboard view, and removes the importmap pin, vendored asset, and Stimulus controller. No schema, data, or external-system state is touched, so rollback is complete and lossless.
- **Slices touched**: slice 7 (Dashboard) only — the historical profitability chart surface; no other slice's behavior changes.
