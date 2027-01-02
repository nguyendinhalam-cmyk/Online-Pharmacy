from __future__ import annotations

from typing import Any

from .filters import AnalyticsFilter, build_order_where, fetch_all_dicts


class MarketingFunnelService:
    """Phễu chuyển đổi, hiệu quả nguồn Traffic UTM, thiết bị, từ khóa & Voucher."""

    FUNNEL_ORDER = [
        ("page_view", "Truy cập trang"),
        ("product_view", "Xem sản phẩm"),
        ("add_to_cart", "Thêm giỏ hàng"),
        ("begin_checkout", "Bắt đầu thanh toán"),
        ("purchase", "Hoàn tất đặt hàng"),
    ]

    def get_summary(self, f: AnalyticsFilter) -> dict[str, Any]:
        act_clauses = ["a.created_at BETWEEN %s AND %s"]
        act_params: list[Any] = [f.from_ts, f.to_ts]

        if f.utm_source == "direct":
            act_clauses.append("a.utm_source IS NULL")
        elif f.utm_source:
            act_clauses.append("a.utm_source = %s")
            act_params.append(f.utm_source)

        act_where = " AND ".join(act_clauses)

        # 1. Conversion funnel (distinct sessions per step)
        funnel_raw = fetch_all_dicts(
            f"""
            SELECT
                a.event_type,
                COUNT(DISTINCT a.session_id) AS session_count,
                COUNT(*) AS event_count
            FROM activity_logs a
            WHERE {act_where}
              AND a.event_type IN ('page_view','product_view','add_to_cart','begin_checkout','purchase')
            GROUP BY a.event_type
            """,
            act_params,
        )
        f_map = {r["event_type"]: r for r in funnel_raw}
        funnel = []
        top_sessions = int(f_map.get("page_view", {}).get("session_count", 0))
        prev_sessions = top_sessions
        for idx, (ev_key, ev_label) in enumerate(self.FUNNEL_ORDER):
            sc = int(f_map.get(ev_key, {}).get("session_count", 0))
            ec = int(f_map.get(ev_key, {}).get("event_count", 0))
            conv_from_top = round((sc / top_sessions) * 100, 1) if top_sessions else 0.0
            step_rate = round((sc / prev_sessions) * 100, 1) if (idx > 0 and prev_sessions) else 100.0
            drop_off = round(100.0 - step_rate, 1) if idx > 0 else 0.0
            funnel.append({
                "event_type": ev_key,
                "label": ev_label,
                "sessions": sc,
                "events": ec,
                "conversion_from_top_pct": conv_from_top,
                "step_conversion_pct": step_rate,
                "drop_off_pct": drop_off,
            })
            prev_sessions = sc if sc > 0 else prev_sessions

        purchase_sessions = int(f_map.get("purchase", {}).get("session_count", 0))
        overall_cr = round((purchase_sessions / top_sessions) * 100, 2) if top_sessions else 0.0

        # 2. Traffic & Revenue by UTM Source (activity_logs visits + orders revenue)
        traffic_by_utm = fetch_all_dicts(
            f"""
            SELECT
                COALESCE(a.utm_source, 'direct') AS utm_source,
                COUNT(DISTINCT a.session_id) AS sessions,
                COUNT(*) AS total_events
            FROM activity_logs a
            WHERE {act_where}
            GROUP BY COALESCE(a.utm_source, 'direct')
            """,
            act_params,
        )
        ord_where, ord_params = build_order_where(f, "o")
        orders_by_utm = fetch_all_dicts(
            f"""
            SELECT
                CASE
                    WHEN o.order_channel = 'counter' THEN 'counter'
                    ELSE COALESCE(o.utm_source, 'direct')
                END AS utm_source,
                COUNT(*) AS order_count,
                SUM(CASE WHEN o.status = 'completed' THEN 1 ELSE 0 END) AS completed_orders,
                COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 0) AS revenue
            FROM orders o
            WHERE {ord_where}
            GROUP BY 1
            """,
            ord_params,
        )
        t_map = {r["utm_source"]: r for r in traffic_by_utm}
        o_map = {r["utm_source"]: r for r in orders_by_utm}
        all_sources = sorted(set(t_map.keys()) | set(o_map.keys()))
        utm_performance = []
        for src in all_sources:
            sess = int(t_map.get(src, {}).get("sessions", 0))
            ords = int(o_map.get(src, {}).get("order_count", 0))
            comp = int(o_map.get(src, {}).get("completed_orders", 0))
            rev = round(float(o_map.get(src, {}).get("revenue", 0)), 2)
            utm_performance.append({
                "utm_source": src,
                "sessions": sess,
                "orders": ords,
                "completed_orders": comp,
                "revenue": rev,
                "conversion_rate": round((ords / sess) * 100, 2) if sess else 0.0,
            })
        utm_performance.sort(key=lambda x: x["revenue"], reverse=True)

        # 3. Device breakdown
        by_device = fetch_all_dicts(
            f"""
            SELECT
                COALESCE(a.device_type, 'other') AS device_type,
                COUNT(DISTINCT a.session_id) AS sessions
            FROM activity_logs a
            WHERE {act_where}
            GROUP BY COALESCE(a.device_type, 'other')
            ORDER BY sessions DESC
            """,
            act_params,
        )

        # 4. Top search keywords (from JSON metadata)
        top_keywords = fetch_all_dicts(
            f"""
            SELECT
                JSON_UNQUOTE(JSON_EXTRACT(a.metadata, '$.keyword')) AS keyword,
                COUNT(*) AS search_count
            FROM activity_logs a
            WHERE {act_where}
              AND a.event_type = 'search'
              AND JSON_EXTRACT(a.metadata, '$.keyword') IS NOT NULL
            GROUP BY keyword
            ORDER BY search_count DESC
            LIMIT 8
            """,
            act_params,
        )

        # 5. Voucher & Flash Sale performance (only count applied redemptions in selected period)
        vouchers = fetch_all_dicts(
            """
            SELECT
                v.code,
                v.name,
                v.is_flash_sale,
                v.status,
                COUNT(CASE WHEN vr.status = 'applied' THEN vr.id END) AS redemptions,
                COALESCE(SUM(CASE WHEN vr.status = 'applied' THEN vr.discount_amount ELSE 0 END), 0) AS total_discount
            FROM vouchers v
            LEFT JOIN voucher_redemptions vr
                ON vr.voucher_id = v.id
                AND vr.redeemed_at BETWEEN %s AND %s
            GROUP BY v.id, v.code, v.name, v.is_flash_sale, v.status
            ORDER BY redemptions DESC
            LIMIT 8
            """,
            [f.from_ts, f.to_ts],
        )

        return {
            "kpi": {
                "total_sessions": top_sessions,
                "purchase_sessions": purchase_sessions,
                "overall_conversion_rate": overall_cr,
            },
            "funnel": funnel,
            "utm_performance": utm_performance,
            "by_device": by_device,
            "top_keywords": top_keywords,
            "vouchers": vouchers,
        }
