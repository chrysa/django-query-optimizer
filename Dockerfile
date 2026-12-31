# ── Stage 1: deps — install production dependencies ───────────────────────────
# Overridable for the local compatibility matrix (`make docker-test-matrix`);
# defaults keep CI parity (latest Python, latest Django).
# uv native: every install comes from the committed uv.lock (UV-STANDARD).
ARG PYTHON_VERSION=3.14
FROM ghcr.io/astral-sh/uv:0.13.15-python${PYTHON_VERSION}-trixie-slim AS deps

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    UV_LINK_MODE=copy \
    UV_NO_CACHE=1 \
    UV_PYTHON_DOWNLOADS=never

WORKDIR /app

COPY pyproject.toml uv.lock README.md ./
COPY src/ ./src/

RUN uv lock --check && uv sync --locked --no-dev --no-build

# ── Stage 2: test — run the full test suite ───────────────────────────────────
FROM deps AS test

# Runtime UID/GID — must match the compose `user:` so the container process owns
# /app and can (re)write the setuptools egg-info the wheel-build test regenerates.
ARG APP_UID=1000
ARG APP_GID=1000

# Regenerable tool caches live OUTSIDE the /app tree (chrysa: caches never touch
# the project tree), under a world-writable location that any runtime UID can use.
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONPYCACHEPREFIX=/tmp/pycache \
    COVERAGE_FILE=/tmp/.coverage \
    PYTEST_ADDOPTS="-p no:cacheprovider"

WORKDIR /app

RUN uv sync --locked --extra dev --extra postgres --extra drf --no-build

# Compatibility matrix only (`make docker-test-matrix`): when DJANGO_VERSION is set,
# that Django minor is layered over the locked environment at run time (uv --with).
# Default CI runs (DJANGO_VERSION empty) use the lock as is.
ARG DJANGO_VERSION=
ENV DJANGO_PIN=${DJANGO_VERSION:+django==${DJANGO_VERSION}.*} \
    PATH="/app/.venv/bin:${PATH}"

COPY tests/ ./tests/

# Hand /app to the runtime UID so the egg-info created at build time (root) can be
# updated at test time by the non-root process compose runs us as.
RUN chown -R "${APP_UID}:${APP_GID}" /app

CMD ["sh", "-c", "uv run --locked --no-sync ${DJANGO_PIN:+--with \"$DJANGO_PIN\"} sh -c 'coverage run -m pytest && coverage xml && coverage report --fail-under=85'"]

# ── Stage 3: lint — ruff + mypy quality checks ────────────────────────────────
FROM test AS lint

CMD ["sh", "-c", "uv run --locked --no-sync ruff check src/django_query_optimizer && uv run --locked --no-sync mypy src/django_query_optimizer"]

# ── Stage 4: production — minimal library image ───────────────────────────────
# The locked, non-editable runtime environment is built with uv, then copied into
# a plain Python image (no uv, no build tooling at runtime).
FROM ghcr.io/astral-sh/uv:0.13.15-python3.14-trixie-slim AS production-build
ENV UV_LINK_MODE=copy \
    UV_NO_CACHE=1 \
    UV_PYTHON_DOWNLOADS=never
WORKDIR /app
COPY pyproject.toml uv.lock README.md ./
COPY src/ ./src/
RUN uv sync --locked --no-dev --no-editable --no-build

FROM python:3.14-slim AS production

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

RUN groupadd -r appuser && useradd -r -g appuser appuser

COPY --from=production-build /app/.venv /app/.venv
ENV PATH="/app/.venv/bin:${PATH}"

USER appuser

# No HEALTHCHECK (CT-004): pure library image, not a running service (CMD prints the version and exits);
# the former `python -c "import ..."` probe called the language runtime and checked nothing live.

CMD ["python", "-c", "import django_query_optimizer; print(django_query_optimizer.__version__)"]

# ── Stage 5: dev — locked dev environment + test/lint/debug tooling ────────────
FROM deps AS dev

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

COPY tests/ ./tests/

# Editable install with the full dev/test/lint toolchain, from uv.lock.
RUN uv sync --locked --extra dev --extra postgres --extra drf --no-build

# Run as non-root user.
RUN useradd --create-home appuser && chown -R appuser:appuser /app
USER appuser

CMD ["uv", "run", "--locked", "--no-sync", "pytest", "tests/", "-v"]
