from __future__ import annotations

from datetime import timedelta
from typing import Any

from .filters import AnalyticsFilter, build_order_where, fetch_all_dicts, fetch_one_dict


class RevenueAnalyticsService:
    """Doanh thu theo thời gian, danh mục, kênh bán & trạng thái đơn hàng."""

    def get_summary(self, f: AnalyticsFilter) -> dict[str, Any]:
        where_sql, params = build_order_where(f, "o")

        kpi = fetch_one_dict(
            f"""
            SELECT
                COUNT(*) AS total_orders,
                SUM(CASE WHEN o.status = 'completed' THEN 1 ELSE 0 END) AS completed_orders,
                COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 0) AS net_revenue,
                COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.discount_amount ELSE 0 END), 0) AS total_discount,
                COALESCE(AVG(CASE WHEN o.status = 'completed' THEN o.total_amount END), 0) AS avg_order_value
            FROM orders o
            WHERE {where_sql}
            """,
            params,
        )

        # Previous period comparison for growth %
        span_days = max(1, (f.to_date - f.from_date).days + 1)
        prev_filter = AnalyticsFilter(
            from_date=f.from_date - timedelta(days=span_days),
            to_date=f.from_date - timedelta(days=1),
            category_id=f.category_id,
            utm_source=f.utm_source,
            order_channel=f.order_channel,
        )
        prev_where, prev_params = build_order_where(prev_filter, "o")
        prev_kpi = fetch_one_dict(
            f"""
            SELECT
                SUM(CASE WHEN o.status = 'completed' THEN 1 ELSE 0 END) AS prev_completed_orders,
                COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 0) AS prev_revenue
            FROM orders o
            WHERE {prev_where}
            """,
            prev_params,
        )
        net_rev = float(kpi.get("net_revenue") or 0)
        prev_rev = float(prev_kpi.get("prev_revenue") or 0)
        prev_completed = int(prev_kpi.get("prev_completed_orders") or 0)
        growth_pct = round(((net_rev - prev_rev) / prev_rev) * 100, 1) if (prev_completed >= 5 and prev_rev > 0) else None

        # Time-series: group by day if <= 45 days, else by YYYY-MM
        date_fmt = "%Y-%m-%d" if span_days <= 45 else "%Y-%m"
        time_series = fetch_all_dicts(
            f"""
            SELECT
                DATE_FORMAT(o.created_at, %s) AS period,
                COUNT(*) AS total_orders,
                SUM(CASE WHEN o.status = 'completed' THEN 1 ELSE 0 END) AS completed_orders,
                COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 0) AS revenue
            FROM orders o
            WHERE {where_sql}
            GROUP BY period
            ORDER BY period ASC
            """,
            [date_fmt, *params],
        )

        # Revenue by category (line_total of completed orders)
        cat_clauses = ["o.status = 'completed'", "o.created_at BETWEEN %s AND %s"]
        cat_params: list[Any] = [f.from_ts, f.to_ts]
        if f.order_channel:
            cat_clauses.append("o.order_channel = %s")
            cat_params.append(f.order_channel)
        if f.utm_source == "direct":
            cat_clauses.append("o.utm_source IS NULL AND o.order_channel = 'online'")
        elif f.utm_source:
            cat_clauses.append("o.utm_source = %s")
            cat_params.append(f.utm_source)
        if f.category_id:
            cat_clauses.append("c.id = %s")
            cat_params.append(f.category_id)

        by_category = fetch_all_dicts(
            f"""
            SELECT
                c.id AS category_id,
                c.name AS category_name,
                COUNT(DISTINCT o.id) AS order_count,
                COALESCE(SUM(oi.quantity), 0) AS units_sold,
                COALESCE(SUM(oi.line_total), 0) AS revenue
            FROM order_items oi
            JOIN orders o ON o.id = oi.order_id
            JOIN products p ON p.id = oi.product_id
            JOIN categories c ON c.id = p.category_id
            WHERE {' AND '.join(cat_clauses)}
            GROUP BY c.id, c.name
            ORDER BY revenue DESC
            """,
            cat_params,
        )

        # Order status breakdown
        by_status = fetch_all_dicts(
            f"""
            SELECT
                o.status,
                COUNT(*) AS order_count,
                COALESCE(SUM(o.total_amount), 0) AS total_value
            FROM orders o
            WHERE {where_sql}
            GROUP BY o.status
            ORDER BY order_count DESC
            """,
            params,
        )

        # Channel split (online vs counter)
        by_channel = fetch_all_dicts(
            f"""
            SELECT
                o.order_channel,
                COUNT(*) AS order_count,
                COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 0) AS revenue
            FROM orders o
            WHERE {where_sql}
            GROUP BY o.order_channel
            """,
            params,
        )

        return {
            "kpi": {
                "total_orders": int(kpi.get("total_orders") or 0),
                "completed_orders": int(kpi.get("completed_orders") or 0),
                "net_revenue": round(net_rev, 2),
                "total_discount": round(float(kpi.get("total_discount") or 0), 2),
                "avg_order_value": round(float(kpi.get("avg_order_value") or 0), 2),
                "growth_pct": growth_pct,
            },
            "granularity": "day" if span_days <= 45 else "month",
            "time_series": time_series,
            "by_category": by_category,
            "by_status": by_status,
            "by_channel": by_channel,
        }

    def drilldown_orders(
        self,
        f: AnalyticsFilter,
        period: str | None = None,
        status: str | None = None,
        limit: int = 50,
    ) -> list[dict[str, Any]]:
        where_sql, params = build_order_where(f, "o")
        extra = []
        if period:
            fmt = "%Y-%m-%d" if len(period) == 10 else "%Y-%m"
            extra.append("DATE_FORMAT(o.created_at, %s) = %s")
            params.extend([fmt, period])
        if status:
            extra.append("o.status = %s")
            params.append(status)

        full_where = where_sql + (" AND " + " AND ".join(extra) if extra else "")
        params.append(limit)
        return fetch_all_dicts(
            f"""
            SELECT
                o.id,
                o.order_code,
                COALESCE(u.full_name, 'Khách vãng lai (Quầy)') AS customer_name,
                o.order_channel,
                COALESCE(o.utm_source, 'direct') AS utm_source,
                o.status,
                o.payment_status,
                o.total_amount,
                o.created_at
            FROM orders o
            LEFT JOIN users u ON u.id = o.user_id
            WHERE {full_where}
            ORDER BY o.created_at DESC
            LIMIT %s
            """,
            params,
        )

