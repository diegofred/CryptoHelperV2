# web-ui Specification

## Purpose

Defines the visual presentation behavior of the CryptoHelperV2 web UI: a consistent dark, Linear-style interface with a navigable application shell, reusable component vocabulary, responsive data-dense pages, and an agent-driven visual verification loop backed by seeded development data.

## Requirements


### Requirement: Application shell navigation
The web UI SHALL present navigation as a fixed sidebar listing Overview, Markets, Opportunities, History, Simulations, and Settings, and SHALL visually highlight the entry matching the current page.

#### Scenario: Current page is highlighted
- **WHEN** the user is on the Markets page
- **THEN** the Markets sidebar entry is rendered in the active visual state and the other entries are not

#### Scenario: Sidebar collapses on mobile
- **WHEN** the viewport is 640px wide or narrower
- **THEN** navigation renders as a compact top bar instead of the fixed sidebar, with all six destinations reachable

### Requirement: Consistent dark visual system
Every web UI page SHALL render the same dark theme defined by shared design tokens (background, surface, border, text, muted text, accent, positive, negative, warning), with no page-specific hardcoded colors.

#### Scenario: Theme consistency across pages
- **WHEN** the user navigates between Overview, Markets, Opportunities, Simulations, and Settings
- **THEN** all pages use the same background, surface, border, and text token values with no visual discontinuity

### Requirement: Status and freshness badges
State values (opportunity status, data freshness, simulation status) SHALL be rendered as tinted badges whose color communicates the state (positive, negative, or warning), not as plain text.

#### Scenario: Expired opportunity is visually distinct
- **WHEN** the opportunities list contains an opportunity with status `expired`
- **THEN** its status renders as a negative-tinted badge rather than plain text

#### Scenario: Fresh market data is visually distinct
- **WHEN** the Markets page shows a snapshot captured within the fresh threshold
- **THEN** its freshness renders as a positive-tinted badge

### Requirement: Data table presentation
Data tables SHALL present numeric columns right-aligned with tabular numerals, highlight rows on hover, and remain readable on narrow viewports by scrolling horizontally within their container while keeping the identifying first column visible.

#### Scenario: Opportunities table on mobile
- **WHEN** the opportunities table is viewed at a 390px-wide viewport
- **THEN** the table scrolls horizontally inside its container and the route column stays visible while scrolling

### Requirement: Form presentation
Forms SHALL present labeled fields with visible focus states, styled submit buttons, and inline error feedback for validation failures.

#### Scenario: Simulation form focus and errors
- **WHEN** the user tabs into the initial-capital field on the new simulation form and submits it empty
- **THEN** the focused field shows a visible focus ring and the validation error renders inline near the form

### Requirement: Empty states
When a page has no data to show (no markets, no opportunities, no simulations), the UI SHALL render a dedicated empty state explaining what will appear there, instead of a bare table row or blank area.

#### Scenario: No opportunities yet
- **WHEN** no opportunities have been detected
- **THEN** the opportunities page shows an empty-state panel explaining that detections will appear here

### Requirement: Seeded development data
The project SHALL provide a dev-only task that seeds the development database with markets, snapshots, opportunities, and simulations built from deterministic financial fixtures, so every page renders with realistic data.

#### Scenario: Seeding then browsing
- **WHEN** a developer runs the seed task against the development database and opens the Overview page
- **THEN** summary cards, the profitability chart, and the recent-opportunities table all render with seeded values

### Requirement: Visual verification loop
The change SHALL be verified by an agent-driven browser pass that visits every web UI page at desktop (1280px) and mobile (390px) widths, captures screenshots, and confirms no layout defects (overflow, overlap, unreadable contrast) before completion.

#### Scenario: Desktop and mobile pass
- **WHEN** the verification loop runs against the dev server with seeded data
- **THEN** every page is captured at both widths and each capture shows no horizontal page-level overflow, overlapping elements, or unreadable text
