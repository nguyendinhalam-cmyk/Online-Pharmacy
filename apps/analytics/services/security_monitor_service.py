from __future__ import annotations

from typing import Any

from .filters import AnalyticsFilter, build_order_where, fetch_all_dicts, fetch_one_dict


class SecurityMonitorService:
    """Giám sát an toàn vận hành: lỗi thanh toán, đăng nhập bất thường, đơn hủy bất thường."""

    def get_summary(self, f: AnalyticsFilter) -> dict[str, Any]:
        # 1. Payment error rate overall & by gateway
        pay_overall = fetch_one_dict(
            """
            SELECT
                COUNT(*) AS total_attempts,
                SUM(CASE WHEN status = 'failed' THEN 1 ELSE 0 END) AS failed_attempts,
                SUM(CASE WHEN status = 'successful' THEN 1 ELSE 0 END) AS success_attempts
            FROM payments
            WHERE created_at BETWEEN %s AND %s
            """,
            [f.from_ts, f.to_ts],
        )
        total_pay = int(pay_overall.get("total_attempts") or 0)
        failed_pay = int(pay_overall.get("failed_attempts") or 0)
        pay_fail_rate = round((failed_pay / total_pay) * 100, 2) if total_pay else 0.0

        pay_by_method = fetch_all_dicts(
            """
            SELECT
                payment_method,
                COUNT(*) AS total_attempts,
                SUM(CASE WHEN status = 'failed' THEN 1 ELSE 0 END) AS failed_attempts
            FROM payments
            WHERE created_at BETWEEN %s AND %s
            GROUP BY payment_method
            ORDER BY total_attempts DESC
            """,
            [f.from_ts, f.to_ts],
        )

        # 2. Security audit_logs summary & monthly trend
        audit_summary = fetch_all_dicts(
            """
            SELECT action, COUNT(*) AS event_count
            FROM audit_logs
            WHERE created_at BETWEEN %s AND %s
              AND action IN ('login_success','login_failed','account_locked','suspicious_payment')
            GROUP BY action
            """,
            [f.from_ts, f.to_ts],
        )
        a_map = {r["action"]: int(r["event_count"]) for r in audit_summary}

        security_trend = fetch_all_dicts(
            """
            SELECT
                DATE_FORMAT(created_at, %s) AS period,
                SUM(CASE WHEN action = 'login_failed' THEN 1 ELSE 0 END) AS login_failed,
                SUM(CASE WHEN action = 'account_locked' THEN 1 ELSE 0 END) AS account_locked,
                SUM(CASE WHEN action = 'suspicious_payment' THEN 1 ELSE 0 END) AS suspicious_payment
            FROM audit_logs
            WHERE created_at BETWEEN %s AND %s
              AND action IN ('login_failed','account_locked','suspicious_payment')
            GROUP BY period
            ORDER BY period ASC
            """,
            ["%Y-%m", f.from_ts, f.to_ts],
        )

        # 3. Brute-force suspect IPs (>= 5 login_failed within any 15-minute sliding window)
        suspect_ips = fetch_all_dicts(
            """
            WITH windowed AS (
                SELECT
                    ip_address,
                    user_id,
                    created_at,
                    COUNT(*) OVER (
                        PARTITION BY ip_address
                        ORDER BY created_at
                        RANGE BETWEEN INTERVAL 15 MINUTE PRECEDING AND CURRENT ROW
                    ) AS attempts_in_15m
                FROM audit_logs
                WHERE created_at BETWEEN %s AND %s
                  AND action = 'login_failed'
                  AND ip_address IS NOT NULL
            )
            SELECT
                ip_address,
                MAX(attempts_in_15m) AS max_attempts_15m,
                COUNT(*) AS failed_attempts,
                COUNT(DISTINCT user_id) AS affected_users,
                MAX(created_at) AS last_seen
            FROM windowed
            GROUP BY ip_address
            HAVING MAX(attempts_in_15m) >= 5
            ORDER BY max_attempts_15m DESC, failed_attempts DESC
            LIMIT 10
            """,
            [f.from_ts, f.to_ts],
        )

        # 4. Cancellation / Refund rate & top cancel reasons
        ord_where, ord_params = build_order_where(f, "o")
        cancel_kpi = fetch_one_dict(
            f"""
            SELECT
                COUNT(*) AS total_orders,
                SUM(CASE WHEN o.status IN ('cancelled','refunded') THEN 1 ELSE 0 END) AS abnormal_orders
            FROM orders o
            WHERE {ord_where}
            """,
            ord_params,
        )
        t_ord = int(cancel_kpi.get("total_orders") or 0)
        ab_ord = int(cancel_kpi.get("abnormal_orders") or 0)
        cancel_rate = round((ab_ord / t_ord) * 100, 2) if t_ord else 0.0

        cancel_reasons = fetch_all_dicts(
            f"""
            SELECT
                COALESCE(o.cancel_reason, 'Không ghi nhận lý do') AS reason,
                COUNT(*) AS order_count
            FROM orders o
            WHERE {ord_where}
              AND o.status IN ('cancelled','expired')
            GROUP BY reason
            ORDER BY order_count DESC
            LIMIT 6
            """,
            ord_params,
        )

        # 5. Recent high-priority security alert feed
        recent_alerts = fetch_all_dicts(
            """
            SELECT
                al.id,
                al.action,
                al.entity_type,
                al.entity_id,
                COALESCE(u.email, 'system') AS user_email,
                al.ip_address,
                al.user_agent,
                al.created_at
            FROM audit_logs al
            LEFT JOIN users u ON u.id = al.user_id
            WHERE al.created_at BETWEEN %s AND %s
              AND al.action IN ('login_failed','account_locked','suspicious_payment')
            ORDER BY al.created_at DESC
            LIMIT 15
            """,
            [f.from_ts, f.to_ts],
        )

        return {
            "kpi": {
                "payment_fail_rate": pay_fail_rate,
                "failed_payments": failed_pay,
                "login_failed_count": a_map.get("login_failed", 0),
                "account_locked_count": a_map.get("account_locked", 0),
                "suspicious_payment_count": a_map.get("suspicious_payment", 0),
                "cancel_refund_rate": cancel_rate,
            },
            "pay_by_method": pay_by_method,
            "security_trend": security_trend,
            "suspect_ips": suspect_ips,
            "cancel_reasons": cancel_reasons,
            "recent_alerts": recent_alerts,
        }
