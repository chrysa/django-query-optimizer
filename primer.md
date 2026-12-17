# primer — django-query-optimizer

> Read this before `CLAUDE.md`. Current state + what to do now.

## State (2026-12-17)

- Core lib phases **1a–3 complete**: collector, analyzer (slow + duplicate),
  detectors (N+1, select_related, DRF), scoring, regression, SARIF, pytest plugin.
- Version **0.1.0**, pre-alpha, unreleased on PyPI.
- Phase 4 (VS Code extension) lives in `chrysa/django-query-optimizer-vscode`;
  the SARIF prerequisite (PR #22) is merged here.

## Recent

- `develop` @ #267 (native uv). CI red since #267 — fixed by #269 (open, green), #268 (size-label, open, depends on #269 to go green).
- Issues: #270 (size-label), #271 (develop red). Both referenced via `Closes`.
- Draft, not to merge without owner review: #248 (graphify hook), #227 (generated corpus, 47 files, conflicts with develop).
- Troubleshooting: `docs/reference/ci-troubleshooting.md`.

## Do now / open threads

- Merge #269 into `develop` (owner decision), then rebase/re-run #268.
- Decide #227 (split into small PRs, recommended) and #248 (add issue ref or fix described hook).
- #247: `install()` doc claims middleware activation — fix doc.
- ADR-0001 benchmark gate: no `execute_stack` overhead benchmark yet.
- Known functional gaps: N+1/duplicate double-flagging, score not normalised to query count.

## Commands

`make docker-test` (gate), `make lint-all`, `make ci`. Never run pytest on host.
