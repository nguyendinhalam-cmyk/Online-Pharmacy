from __future__ import annotations

from typing import Any

from .filters import AnalyticsFilter, fetch_all_dicts


class PharmacistSlaService:
    """Hiệu suất dược sĩ: thời gian duyệt đơn thuốc & thời gian phản hồi tư vấn."""

    def get_summary(self, f: AnalyticsFilter) -> dict[str, Any]:
        rx_rows = fetch_all_dicts(
            """
            SELECT
                u.id AS pharmacist_id,
                u.full_name AS pharmacist_name,
                COUNT(pr.id) AS total_reviews,
                SUM(CASE WHEN pr.decision = 'approved' THEN 1 ELSE 0 END) AS approved_count,
                SUM(CASE WHEN pr.decision = 'rejected' THEN 1 ELSE 0 END) AS rejected_count,
                ROUND(AVG(TIMESTAMPDIFF(MINUTE, p.uploaded_at, pr.reviewed_at)), 1) AS avg_review_minutes
            FROM pharmacist_profiles pp
            JOIN users u ON u.id = pp.user_id
            LEFT JOIN prescription_reviews pr
                ON pr.pharmacist_id = u.id
                AND pr.reviewed_at BETWEEN %s AND %s
            LEFT JOIN prescriptions p ON p.id = pr.prescription_id
            GROUP BY u.id, u.full_name
            ORDER BY avg_review_minutes ASC
            """,
            [f.from_ts, f.to_ts],
        )

        chat_rows = fetch_all_dicts(
            """
            SELECT
                u.id AS pharmacist_id,
                COUNT(cc.id) AS total_chats,
                ROUND(AVG(TIMESTAMPDIFF(MINUTE, cc.started_at, cc.first_response_at)), 1) AS avg_chat_response_minutes
            FROM pharmacist_profiles pp
            JOIN users u ON u.id = pp.user_id
            LEFT JOIN chat_conversations cc
                ON cc.pharmacist_id = u.id
                AND cc.first_response_at IS NOT NULL
                AND cc.started_at BETWEEN %s AND %s
            GROUP BY u.id
            """,
            [f.from_ts, f.to_ts],
        )
        chat_map = {r["pharmacist_id"]: r for r in chat_rows}

        pharmacists = []
        total_rx = 0
        total_chats = 0
        weighted_rx_sum = 0.0
        weighted_chat_sum = 0.0

        for r in rx_rows:
            pid = r["pharmacist_id"]
            c = chat_map.get(pid, {})
            rx_cnt = int(r["total_reviews"] or 0)
            rx_avg = float(r["avg_review_minutes"] or 0)
            ch_cnt = int(c.get("total_chats") or 0)
            ch_avg = float(c.get("avg_chat_response_minutes") or 0)
            appr = int(r["approved_count"] or 0)

            total_rx += rx_cnt
            total_chats += ch_cnt
            weighted_rx_sum += rx_avg * rx_cnt
            weighted_chat_sum += ch_avg * ch_cnt

            pharmacists.append({
                "pharmacist_id": pid,
                "pharmacist_name": r["pharmacist_name"],
                "total_reviews": rx_cnt,
                "approved_count": appr,
                "rejected_count": int(r["rejected_count"] or 0),
                "approval_rate": round((appr / rx_cnt) * 100, 1) if rx_cnt else 0.0,
                "avg_review_minutes": rx_avg,
                "total_chats": ch_cnt,
                "avg_chat_response_minutes": ch_avg,
            })

        return {
            "kpi": {
                "total_reviews": total_rx,
                "total_chats": total_chats,
                "overall_avg_review_minutes": round(weighted_rx_sum / total_rx, 1) if total_rx else 0.0,
                "overall_avg_chat_minutes": round(weighted_chat_sum / total_chats, 1) if total_chats else 0.0,
            },
            "pharmacists": pharmacists,
        }

    def drilldown_pharmacist(
        self,
        f: AnalyticsFilter,
        pharmacist_id: int,
        limit: int = 30,
    ) -> list[dict[str, Any]]:
        return fetch_all_dicts(
            """
            SELECT
                p.prescription_code,
                u.full_name AS customer_name,
                pr.decision,
                p.uploaded_at,
                pr.reviewed_at,
                TIMESTAMPDIFF(MINUTE, p.uploaded_at, pr.reviewed_at) AS review_minutes,
                pr.review_note
            FROM prescription_reviews pr
            JOIN prescriptions p ON p.id = pr.prescription_id
            JOIN users u ON u.id = p.user_id
            WHERE pr.pharmacist_id = %s
              AND pr.reviewed_at BETWEEN %s AND %s
            ORDER BY review_minutes DESC
            LIMIT %s
            """,
            [pharmacist_id, f.from_ts, f.to_ts, limit],
        )
