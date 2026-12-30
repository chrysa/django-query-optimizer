"""The dashboard as Django really renders it."""

from __future__ import annotations

from datetime import UTC, datetime
from typing import Any

import pytest

from django_query_optimizer.recommendations.base import ORMRecommendation, Severity
from django_query_optimizer.store import QueryStore, RequestRecord

URL = "/admin/django_query_optimizer/querylog/"

pytestmark = pytest.mark.django_db


@pytest.fixture(autouse=True)
def _admin_site(settings: Any) -> None:
    settings.ROOT_URLCONF = "tests.urls"
    settings.STATIC_URL = "/static/"
    settings.USE_TZ = True
    settings.TIME_ZONE = "Asia/Tokyo"
    settings.MIDDLEWARE = [
        "django.contrib.sessions.middleware.SessionMiddleware",
        "django.contrib.auth.middleware.AuthenticationMiddleware",
        "django.contrib.messages.middleware.MessageMiddleware",
    ]


def _push(**changes: Any) -> None:
    issue = ORMRecommendation(
        issue_type="n_plus_1",
        severity=Severity.HIGH,
        message="Query pattern executed 12 times",
        suggestion="Use select_related('author')",
        python_file="shop/views.py",
        python_line=1047,
    )
    values = {
        "endpoint": "/orders/",
        "query_count": 13,
        "total_duration_ms": 80.0,
        "recommendations": (issue,),
        "timestamp": datetime(2026, 1, 2, 3, 4, 5, tzinfo=UTC),
        **changes,
    }
    QueryStore.get().push(RequestRecord(**values))


def _html(client: Any) -> str:
    return client.get(URL).content.decode()


def test_high_severity_is_marked(admin_client: Any) -> None:
    _push()
    assert '<span class="dqo-mark">high</span>' in _html(admin_client)


def test_each_issue_shows_its_message_fix_and_location(admin_client: Any) -> None:
    _push()
    html = _html(admin_client)
    assert "Query pattern executed 12 times" in html
    assert "Use select_related(&#x27;author&#x27;)" in html
    assert "shop/views.py:1047" in html


def test_time_is_utc_whatever_the_project_time_zone(admin_client: Any) -> None:
    _push()
    assert "<td>03:04:05</td>" in _html(admin_client)


@pytest.mark.parametrize(("duration", "marked"), [(499.9, False), (500.0, True)])
def test_slow_sql_is_said_in_words(admin_client: Any, duration: float, marked: bool) -> None:
    _push(total_duration_ms=duration, recommendations=())
    assert ('<span class="dqo-mark">slow</span>' in _html(admin_client)) is marked


def test_limits_of_the_figures_are_stated(admin_client: Any) -> None:
    assert "at most the last 500 requests handled by this server process" in _html(admin_client)


def test_staff_without_the_view_permission_is_refused(client: Any, django_user_model: Any) -> None:
    client.force_login(django_user_model.objects.create_user("staff", is_staff=True))
    assert client.get(URL).status_code == 403
