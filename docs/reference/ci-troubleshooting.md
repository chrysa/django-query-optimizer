# CI troubleshooting — django-query-optimizer

**Role.** Causes and fixes of recurring CI failures seen on this repo (2026-12). Read it before debugging a red check.

## Known failures and fixes

| Check | Symptom | Cause | Fix |
|---|---|---|---|
| `size-label` | every PR fails | action only accepts `sizes`; `*_max_size`, `fail_if_xl`, `GITHUB_TOKEN` in `with:` ignored | `sizes: '{"0":"XS","21":"S","51":"M","201":"L","801":"XL"}'` (#268) |
| `Apply labels on pull request` | `Resource not accessible by integration` | default `GITHUB_TOKEN` is read-only | `permissions: pull-requests: write, issues: write` in `labeler.yml` (#269) |
| `call / shortcut-link` | policy fail | no GitHub issue or Shortcut story referenced in branch / title / body | reference `#N` (or `Closes #N`) in the PR body, or label `no-story` |
| `Ruff + Mypy` | mypy `Cannot override instance variable ... with class variable` on `Migration` | `ClassVar` annotation on Django migration attributes | plain tuple attributes; `RUF012` is ruff's rule for mutable defaults |
| `Pre-commit checks` | ruff S603/S607 on `scripts/` | subprocess call without inline waiver | `# noqa: S603 - <reason>` / `# noqa: S607 - <reason>` on the matching line |

## Local gotchas

- **Stale lint image.** `make lint` runs in the `lint` container; edits to `src/` or `pyproject.toml` may not be seen. Rebuild: `docker compose build --no-cache lint`.
- **`scripts/` is not in the lint image.** Check it with a bind mount:
  `docker compose run --rm --no-deps -v "$PWD/scripts:/app/scripts" lint sh -c "uv run --locked --no-sync ruff check scripts/"`.
- **`pre-commit run` on the host fails** if the host Python is 3.13: `pre-commit-hooks-tools` requires `>=3.14`. Validate hooks in CI or in a 3.14 environment.
- **`gh pr edit` fails** with a Projects (classic) GraphQL deprecation error. Use `gh api -X PATCH repos/<owner>/<repo>/pulls/<n> -f body=...`.
- **`pull_request_target` workflows** (`pull-request-size.yml`) run the version on the base branch. A fix to them only takes effect after merge.

## Rules

- Never disable a check to get green (see `CLAUDE.md`: security controls need explicit, traced approval).
- Fix the cause in the workflow or the code; waive a lint rule inline only with a reason.
