# Changelog

All notable changes to `django-query-optimizer` will be documented here.
Follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/) and [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed
- CI: `size-label` job uses the `sizes` input of `pascalgn/size-label-action` (#268, closes #270).
- CI: `develop` red since #267 — mypy on `0001_initial.py` (ClassVar), ruff S603/S607 on `scripts/gen_context_files.py` (#269, closes #271).
- CI: `labeler` workflow declares `pull-requests: write` / `issues: write` (#269).

### Features
- QueryCollector via Django `execute_wrapper`
- QueryAnalyzer with slow query and duplicate query detection
- ORMRecommendation data class with severity ordering
- pytest plugin scaffold (`--query-analysis` flag, `query_collector` fixture)
