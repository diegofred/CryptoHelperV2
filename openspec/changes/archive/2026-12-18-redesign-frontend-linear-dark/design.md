# Design

## Context

See proposal.md — Why. Current frontend: one `application.css` (~130 lines, hardcoded hex), flat top nav in `layouts/application.html.erb`, seven ERB page templates, Propshaft + importmap, Hotwire present but unused (only a `hello_controller.js` stub). No existing specs constrain presentation behavior.

## Goals / Non-Goals

**Goals:**
- Linear-style dark aesthetic: near-black canvas, subtle 1px borders, indigo accent, Inter, compact density, tinted badges.
- A token-driven system (CSS custom properties surfaced as Tailwind theme tokens) so no view hardcodes colors.
- Responsive shell: fixed sidebar ≥640px, top bar below.
- Agent-verifiable: every page checkable at 1280px/390px via Playwright MCP against seeded dev data.

**Non-Goals:**
- Live-updating data (Turbo Streams / Stimulus polling for freshness or opportunity status) — separate future change.
- Light theme, theming toggle, or user preferences.
- Card-per-row mobile tables (sticky-first-column horizontal scroll instead).
- Any change to domain services, jobs, or the `bin/market_data` process.

## Decisions

1. **Tailwind v4 via `tailwindcss-rails`** (gem wrapping the Tailwind standalone CLI) over hand-rolled CSS or CDN Tailwind. Rationale: no Node toolchain (fits the project's minimal-dependency ethos), Propshaft-compatible, CSS-first `@theme` config keeps the whole design system in one stylesheet. Alternative considered: design-token vanilla CSS — viable but slower to iterate and the user chose Tailwind.
2. **Dark-only, tokens in `application.tailwind.css` `@theme`** over a toggleable theme. Rationale: Linear-style is inherently dark; a second theme doubles the verification surface for zero current value.
3. **Component classes for repeated patterns, utilities for one-offs** (`@apply`-free where possible; small `components` layer for `.badge`, `.btn`, `.card`, `.data-table`). Rationale: seven templates share badges/tables/cards; pure utilities would repeat long class strings and drift.
4. **Sidebar shell with `current_page?` active state** in the layout, not per-view partials. Rationale: one place owns navigation; History remains a query param of Opportunities (highlighted as Opportunities).
5. **Seed task as `lib/tasks/dev_seed.rake` (dev environment only, guarded)** using FactoryBot with deterministic financial fixtures (decimals from strings, per project convention). Rationale: reuses existing factories; deterministic values make screenshot comparisons stable across runs. Alternative considered: pointing dev at the live Buda API — rejected (nondeterministic, network-dependent, violates the mocked-HTTP spirit).
6. **Visual verification as an explicit phase in tasks.md**, sanctioned to run `bin/rails server` in dev — an exception to the config's "no servers during apply" guidance, which stays in force for everything else. Playwright MCP drives navigation + screenshots; the loop iterates CSS until each page passes both widths.
7. **Delete `hello_controller.js`** and the legacy `application.css` body (replaced by the Tailwind entry). Rationale: dead code; importmap keeps Stimulus registered for future use.

## Risks / Trade-offs

- [Tailwind CLI download/fetch issues in restricted environments] → the gem vendors the standalone binary; if installation fails, fall back to the pre-change stylesheet from git history (rollback plan in proposal).
- [9–10 column tables still dense on mobile even with sticky first column] → accepted trade-off for a monitoring tool; horizontal scroll inside a card keeps page-level overflow at zero (spec scenario covers this).
- [Seeded data drifting from real Buda shapes] → factories already model the real adapters; seed task reuses them rather than inventing new shapes.
- [Visual verification is judgment-based, not assertable in CI] → screenshots reviewed per page per width; the spec's "no overflow/overlap/unreadable text" checklist is the pass bar. Automated system specs (e.g. width-based overflow assertions) can be added later if wanted.
- [Inter font adds an asset dependency] → self-host via the Tailwind entry's `@font-face` from a vendored file; system-ui fallback if the asset is dropped.

## Migration Plan

1. Add gem + `bin/dev` Procfile; build Tailwind entry with `@theme` tokens.
2. Rebuild layout shell (sidebar, top bar, Turbo progress bar).
3. Restyle pages one at a time (each page keeps its helpers and data flow; markup/classes only).
4. Add seed task; seed dev DB.
5. Run the Playwright verification loop; iterate.
6. Remove legacy CSS/stub; full `bundle exec rspec` + `rubocop` + `brakeman` green.

Rollback: revert commits; no migrations, no data changes.

## Open Questions

None — aesthetic direction (Linear dark), Tailwind, full restructure, seeding, and the verification loop were all confirmed during exploration.
