# Tasks

## 1. Tailwind v4 setup

- [x] 1.1 Add `tailwindcss-rails` to the Gemfile, run `bundle install`, run the gem's install generator (creates `application.tailwind.css`, `Procfile.dev`, `bin/dev`), and verify `bin/dev` builds the CSS without errors
- [x] 1.2 Define the Linear-style dark token set in `@theme` (canvas/surface/hover backgrounds, border, text/muted, accent, positive/negative/warning) plus Inter `@font-face` with system-ui fallback, and verify the built CSS contains the custom properties
- [x] 1.3 Verify the existing test suite still passes with the new asset pipeline wiring (`bundle exec rspec`)

## 2. Seed task

- [x] 2.1 Write a failing spec for the dev seed task asserting it creates markets, snapshots, opportunities, and simulations from deterministic fixtures, then implement `lib/tasks/dev_seed.rake` (dev-environment guarded, FactoryBot, decimals from strings) and verify the spec passes
- [x] 2.2 Run the seed task against the development database and verify each page (Overview, Markets, Opportunities, Simulations, Settings) renders with seeded data

## 3. Application shell

- [x] 3.1 Write a failing request/system spec asserting the layout renders sidebar navigation with the current page highlighted (Overview, Markets, Opportunities, History, Simulations, Settings), then rebuild `layouts/application.html.erb` with the fixed sidebar and verify the spec passes
- [x] 3.2 Add the mobile top-bar variant (≤640px) and verify at a 640px viewport that all six destinations are reachable without the sidebar
- [x] 3.3 Add Turbo progress bar and verify it appears during a slow navigation

## 4. Component vocabulary

- [x] 4.1 Implement badge styles (positive/negative/warning/neutral tints) and verify status and freshness values render as badges instead of plain text on Markets, Opportunities, and Simulations pages
- [x] 4.2 Implement card, button, and form styles (labels, focus rings, inline errors, styled submit) and verify the new-simulation form shows a focus ring on tab-in and an inline error on empty submit
- [x] 4.3 Implement data-table styles (tabular right-aligned numerics, row hover, sticky header, container horizontal scroll with sticky first column) and verify the opportunities table at 390px keeps the route column visible while scrolling
- [x] 4.4 Implement empty-state panels and verify the opportunities page with no records shows the empty state instead of a bare table

## 5. Page restyling

- [x] 5.1 Restyle Overview (summary cards, chart frame, recent-opportunities table) and verify the page matches the token system with no hardcoded colors in the view
- [x] 5.2 Restyle Markets index and verify freshness badges and numeric alignment
- [x] 5.3 Restyle Opportunities index and show (legs table, rate comparison, action links) and verify badges, tables, and links use the component vocabulary
- [x] 5.4 Restyle Simulations index, new, and show (report tables, estimate-vs-simulation comparison, quotation validation) and verify consistent presentation
- [x] 5.5 Restyle Settings and verify form presentation matches 4.2

## 6. Visual verification loop

- [x] 6.1 Start the dev server with seeded data and run the Playwright MCP pass over every page at 1280px, capturing screenshots, and fix any overflow, overlap, or contrast defects found
- [x] 6.2 Repeat the pass at 390px, capturing screenshots, and fix any defects (page-level horizontal overflow, unreachable navigation, collapsed tables)
- [x] 6.3 Re-run both passes clean and record the final captures as the verification evidence for the web-ui spec scenarios

## 7. Cleanup and integration

- [x] 7.1 Remove the legacy `application.css` rules replaced by the Tailwind entry and delete the unused `hello_controller.js` stub, and verify no dangling references (`grep` for removed classes/imports, `bin/dev` build clean)
- [x] 7.2 Run the full verification suite: `bundle exec rspec`, `bundle exec rubocop`, `bundle exec brakeman`, and verify all green

## Workflow follow-up

- Archive the change after review: `openspec archive "redesign-frontend-linear-dark"` (syncs the web-ui delta into main specs).
- Live-updating data (Turbo Streams / Stimulus) is intentionally out of scope; capture it as a separate future change if wanted.
