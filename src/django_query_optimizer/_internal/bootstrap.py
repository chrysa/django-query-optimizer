"""Bootstrap — reserved for start-up hooks (idempotent, enables nothing yet)."""

from __future__ import annotations

_BOOTSTRAPPED: bool = False


def bootstrap() -> None:
    """Mark the package as installed; no hook is attached to Django yet.

    Safe to call multiple times; subsequent calls are no-ops.
    """
    global _BOOTSTRAPPED
    if _BOOTSTRAPPED:
        return

    from django_query_optimizer.collectors.query_collector import QueryCollector

    QueryCollector.register()
    _BOOTSTRAPPED = True
