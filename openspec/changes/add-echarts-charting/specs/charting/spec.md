# Spec Delta

## Purpose

Defines how the CryptoHelperV2 web UI renders data charts: Apache ECharts as the charting library, a reusable client-side chart lifecycle that survives Turbo navigation, a server-to-client JSON contract for financial series, and dark-theme consistency with the shared design tokens.

## ADDED Requirements

### Requirement: Dashboard profitability chart is interactive
The dashboard SHALL render the historical profitability series as an interactive line chart with a time axis, a value axis including a visible zero baseline, and a hover tooltip showing the timestamp and ROI value of the hovered point.

#### Scenario: Chart renders the series
- **GIVEN** the dashboard has a profitability series of at least two points
- **WHEN** a user views the dashboard
- **THEN** an interactive chart is displayed with the series plotted against time, a zero baseline visible, and hovering a point reveals its timestamp and ROI value

#### Scenario: Chart survives Turbo navigation
- **WHEN** a user navigates away from the dashboard and back via Turbo
- **THEN** the chart renders again without stale or duplicated chart canvases left behind

### Requirement: Chart data comes from the server as JSON
The server SHALL provide chart data to the client as a JSON payload embedded in the page, with financial values (ROI) serialized as decimal strings and timestamps serialized as ISO 8601 strings; the client SHALL NOT receive Ruby float representations of financial values.

#### Scenario: Series payload is present and decimal-safe
- **GIVEN** the dashboard has a profitability series
- **WHEN** the dashboard page is rendered
- **THEN** the page contains a JSON payload with the series points as `{ timestamp, roi }` entries, where each `roi` is a decimal string (e.g. `"1.5"`) and each `timestamp` is ISO 8601

#### Scenario: No chart data is fetched over the network
- **WHEN** the dashboard page loads its chart
- **THEN** no additional HTTP request is made to obtain the chart data beyond the page load itself

### Requirement: Chart library is locally available
The charting library SHALL be served from the application itself (vendored asset loaded via the existing importmap), with no runtime dependency on an external CDN.

#### Scenario: Chart renders without external network access
- **WHEN** the dashboard is loaded in an environment with no outbound internet access
- **THEN** the chart still renders because the library asset is served locally by the application

### Requirement: Chart empty state
When the profitability series has fewer than two points, the dashboard SHALL render a dedicated empty-state message explaining that no profitability history is available yet, instead of a blank chart area.

#### Scenario: No history yet
- **GIVEN** the profitability series has zero or one point
- **WHEN** a user views the dashboard
- **THEN** an empty-state message is shown in place of the chart and no chart error occurs

### Requirement: Charts follow the shared dark theme
Charts SHALL use the shared dark design tokens (surface, border, text, muted text, positive, negative) for their colors, with no page-specific hardcoded palette.

#### Scenario: Chart colors match the design system
- **WHEN** the dashboard chart is rendered
- **THEN** its axes, text, and series colors derive from the shared design tokens used by the rest of the UI
