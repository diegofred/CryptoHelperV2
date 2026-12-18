# Proposal

## Why

The web UI works but looks unfinished: a single 130-line stylesheet with hardcoded colors, no navigation state, no component vocabulary (badges, cards, buttons, empty states), bare forms, and no responsive behavior. The app is feature-complete (all slices done), so now is the time to bring the presentation layer up to a polished, Linear-style dark aesthetic — and to verify it visually with an automated browser loop instead of by eye alone.

## What Changes

- Add Tailwind CSS v4 via the `tailwindcss-rails` gem (standalone CLI, no Node toolchain); design tokens defined CSS-first in `@theme` (Linear-style dark palette, Inter typography, spacing/density scale).
- Restructure the application shell: fixed sidebar navigation (collapses to a top bar on mobile) with active-page highlighting, replacing the current flat top nav.
- Introduce a component vocabulary in the views: status/freshness badges, summary cards, buttons, styled forms with focus states, data tables with sticky headers and row hover, empty states.
- Restyle all pages (Overview, Markets, Opportunities index/show, Simulations index/new/show, Settings) to the new system; remove the legacy `application.css` rules and the unused `hello_controller.js` stub.
- Add a dev-only seed task (FactoryBot-based, deterministic financial fixtures) so pages render with realistic data.
- Add a visual verification phase: run the dev server and inspect every page at desktop (1280px) and mobile (390px) widths via the Playwright MCP, iterating on styling until each page passes.

## Capabilities

### New Capabilities

- `web-ui`: Visual presentation behavior of the web UI — application shell and navigation, component vocabulary (badges, cards, tables, forms, empty states), responsive behavior, and the seeded-data visual verification loop.

### Modified Capabilities

<!-- None: no existing specs yet (openspec/specs is empty); all other slices'
     behavior is unchanged. This change is presentation-only. -->

## Impact

- **Layers**: presentation only (`app/views/**`, `app/assets/stylesheets`, `app/javascript`, layout/helpers markup). Domain (`app/services`, `app/lib`) and infrastructure (jobs, `bin/market_data`, adapters) are untouched.
- **Slices** (docs/slices.md): touches the presentation surface of slices 2 (Markets page), 4 (opportunities UI), 6 (capital-scenario UI), 7 (dashboard + settings); no slice's behavior changes.
- **Consumers outside the web UI**: none affected. `SyncMarketsJob`, ticker/order-book jobs, the detection pipeline, and the `bin/market_data` WebSocket process do not read views or stylesheets; their contracts are unchanged, so API-equivalent endpoints are not applicable.
- **Agent/tool integration**: the visual verification loop is agent-driven — Playwright MCP actions (navigate, screenshot at 1280px/390px, inspect overflow/contrast) against the dev server with seeded data. No product-level MCP endpoints are proposed: the app's consumers are human operators and the agent's own verification, which the Playwright loop covers.
- **Dependencies**: adds `tailwindcss-rails` (bundles the Tailwind standalone executable); adds `foreman`-style `bin/dev` via the gem's Procfile. No JavaScript framework additions; Hotwire stays as-is.
- **Rollback plan**: the change is additive and reversible — revert the views/layout/CSS commits and remove the gem from the Gemfile (`bundle install`) to restore the current UI byte-for-byte. No database migrations are involved; the seed task is dev-only and writes no schema. If the Tailwind build misbehaves in CI, the fallback is the pre-change stylesheet, preserved in git history.
