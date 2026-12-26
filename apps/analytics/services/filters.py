from __future__ import annotations

from dataclasses import dataclass
from datetime import date, timedelta
from decimal import Decimal
from typing import Any

from django.db import connection


@dataclass(frozen=True)
class AnalyticsFilter:
    from_date: date
    to_date: date
    category_id: int | None = None
    utm_source: str | None = None
    order_channel: str | None = None

    @classmethod
    def from_request(cls, params: dict[str, Any]) -> "AnalyticsFilter":
        today = date.today()
        default_from = today - timedelta(days=180)

        from_date = _parse_date(params.get("from_date"), default_from)
        to_date = _parse_date(params.get("to_date"), today)
        if from_date > to_date:
            from_date, to_date = to_date, from_date

        category_id = _parse_int(params.get("category_id"))

        raw_utm = (params.get("utm_source") or "").strip().lower()
        utm_source = raw_utm if raw_utm and raw_utm != "all" else None

        raw_channel = (params.get("order_channel") or "").strip().lower()
        order_channel = raw_channel if raw_channel in ("online", "counter") else None

        return cls(
            from_date=from_date,
            to_date=to_date,
            category_id=category_id,
            utm_source=utm_source,
            order_channel=order_channel,
        )

    @property
    def from_ts(self) -> str:
        return f"{self.from_date.isoformat()} 00:00:00"

    @property
    def to_ts(self) -> str:
        return f"{self.to_date.isoformat()} 23:59:59"

    def to_dict(self) -> dict[str, Any]:
        return {
            "from_date": self.from_date.isoformat(),
            "to_date": self.to_date.isoformat(),
            "category_id": self.category_id,
            "utm_source": self.utm_source,
            "order_channel": self.order_channel,
        }


def _parse_date(raw: Any, fallback: date) -> date:
    if not raw:
        return fallback
    try:
        return date.fromisoformat(str(raw).strip()[:10])
    except ValueError:
        return fallback


def _parse_int(raw: Any) -> int | None:
    if raw in (None, "", "all"):
        return None
    try:
        val = int(raw)
        return val if val > 0 else None
    except (TypeError, ValueError):
        return None


def _normalize_value(val: Any) -> Any:
    if isinstance(val, Decimal):
        return float(val)
    if hasattr(val, "isoformat"):
        return val.isoformat()
    return val


def fetch_all_dicts(sql: str, params: list[Any] | tuple[Any, ...] = ()) -> list[dict[str, Any]]:
    with connection.cursor() as cursor:
        cursor.execute(sql, params)
        cols = [col[0] for col in cursor.description]
        return [
            {col: _normalize_value(val) for col, val in zip(cols, row)}
            for row in cursor.fetchall()
        ]


def fetch_one_dict(sql: str, params: list[Any] | tuple[Any, ...] = ()) -> dict[str, Any]:
    rows = fetch_all_dicts(sql, params)
    return rows[0] if rows else {}


def build_order_where(f: AnalyticsFilter, alias: str = "o") -> tuple[str, list[Any]]:
    clauses = [f"{alias}.created_at BETWEEN %s AND %s"]
    params: list[Any] = [f.from_ts, f.to_ts]

    if f.order_channel:
        clauses.append(f"{alias}.order_channel = %s")
        params.append(f.order_channel)

    if f.utm_source == "direct":
        clauses.append(f"{alias}.utm_source IS NULL AND {alias}.order_channel = 'online'")
    elif f.utm_source:
        clauses.append(f"{alias}.utm_source = %s")
        params.append(f.utm_source)

    if f.category_id:
        clauses.append(
            f"EXISTS (SELECT 1 FROM order_items oi_f "
            f"JOIN products p_f ON p_f.id = oi_f.product_id "
            f"WHERE oi_f.order_id = {alias}.id AND p_f.category_id = %s)"
        )
        params.append(f.category_id)

    return " AND ".join(clauses), params
