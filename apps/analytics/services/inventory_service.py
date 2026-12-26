from __future__ import annotations

import json
from typing import Any

from .filters import AnalyticsFilter, fetch_all_dicts, fetch_one_dict


class InventoryAnalyticsService:
    """Tồn kho theo danh mục & phân nhóm Aging hạn sử dụng theo system_settings."""

    def _get_settings(self) -> tuple[list[int], int]:
        rows = fetch_all_dicts(
            "SELECT setting_key, setting_value FROM system_settings "
            "WHERE setting_key IN ('aging_buckets', 'expiry_warning_days')"
        )
        cfg = {r["setting_key"]: r["setting_value"] for r in rows}
        try:
            buckets = json.loads(cfg.get("aging_buckets", "[0, 30, 90, 180]"))
            buckets = sorted(int(x) for x in buckets)
        except (ValueError, TypeError):
            buckets = [0, 30, 90, 180]
        try:
            warn_days = int(cfg.get("expiry_warning_days", 90))
        except (ValueError, TypeError):
            warn_days = 90
        return buckets, warn_days

    def get_summary(self, f: AnalyticsFilter) -> dict[str, Any]:
        buckets, warn_days = self._get_settings()
        b0, b1, b2, b3 = (buckets + [0, 30, 90, 180])[:4]

        where_cat = "AND p.category_id = %s" if f.category_id else ""
        cat_params: list[Any] = [f.category_id] if f.category_id else []

        # Stock overview by category
        by_category = fetch_all_dicts(
            f"""
            SELECT
                c.id AS category_id,
                c.name AS category_name,
                COUNT(DISTINCT p.id) AS product_count,
                COUNT(pb.id) AS batch_count,
                COALESCE(SUM(pb.quantity_on_hand), 0) AS on_hand,
                COALESCE(SUM(pb.reserved_quantity), 0) AS reserved,
                COALESCE(SUM(pb.quantity_on_hand - pb.reserved_quantity), 0) AS available,
                COALESCE(SUM(pb.quantity_on_hand * pb.unit_cost), 0) AS stock_value
            FROM product_batches pb
            JOIN products p ON p.id = pb.product_id
            JOIN categories c ON c.id = p.category_id
            WHERE pb.quantity_on_hand > 0 {where_cat}
            GROUP BY c.id, c.name
            ORDER BY on_hand DESC
            """,
            cat_params,
        )

        # Aging cohorts using dynamic DATEDIFF(expiry_date, CURDATE())
        aging_rows = fetch_all_dicts(
            f"""
            SELECT
                CASE
                    WHEN DATEDIFF(pb.expiry_date, CURDATE()) <= %s THEN 'expired'
                    WHEN DATEDIFF(pb.expiry_date, CURDATE()) <= %s THEN '1_30'
                    WHEN DATEDIFF(pb.expiry_date, CURDATE()) <= %s THEN '31_90'
                    WHEN DATEDIFF(pb.expiry_date, CURDATE()) <= %s THEN '91_180'
                    ELSE 'gt_180'
                END AS bucket_key,
                COUNT(pb.id) AS batch_count,
                COALESCE(SUM(pb.quantity_on_hand), 0) AS total_units,
                COALESCE(SUM(pb.quantity_on_hand * pb.unit_cost), 0) AS stock_value
            FROM product_batches pb
            JOIN products p ON p.id = pb.product_id
            WHERE pb.quantity_on_hand > 0 {where_cat}
            GROUP BY bucket_key
            """,
            [b0, b1, b2, b3, *cat_params],
        )

        bucket_meta = [
            ("expired", f"Hết hạn (≤ {b0} ngày)"),
            ("1_30", f"Cận date khẩn ({b0 + 1}–{b1} ngày)"),
            ("31_90", f"Cảnh báo ({b1 + 1}–{b2} ngày)"),
            ("91_180", f"Trung bình ({b2 + 1}–{b3} ngày)"),
            ("gt_180", f"An toàn (> {b3} ngày)"),
        ]
        aging_map = {r["bucket_key"]: r for r in aging_rows}
        aging_cohorts = [
            {
                "bucket_key": key,
                "label": label,
                "batch_count": int(aging_map.get(key, {}).get("batch_count", 0)),
                "total_units": int(aging_map.get(key, {}).get("total_units", 0)),
                "stock_value": round(float(aging_map.get(key, {}).get("stock_value", 0)), 2),
            }
            for key, label in bucket_meta
        ]

        alerts = fetch_one_dict(
            f"""
            SELECT
                SUM(CASE WHEN DATEDIFF(pb.expiry_date, CURDATE()) <= 0 THEN 1 ELSE 0 END) AS expired_batches,
                SUM(CASE WHEN DATEDIFF(pb.expiry_date, CURDATE()) BETWEEN 1 AND %s THEN 1 ELSE 0 END) AS near_expiry_batches,
                SUM(CASE WHEN pb.is_blocked = TRUE THEN 1 ELSE 0 END) AS blocked_batches,
                COALESCE(SUM(pb.quantity_on_hand), 0) AS total_units_on_hand,
                COALESCE(SUM(pb.quantity_on_hand * pb.unit_cost), 0) AS total_stock_value
            FROM product_batches pb
            JOIN products p ON p.id = pb.product_id
            WHERE pb.quantity_on_hand > 0 {where_cat}
            """,
            [warn_days, *cat_params],
        )

        return {
            "warning_days": warn_days,
            "aging_buckets": buckets,
            "kpi": {
                "expired_batches": int(alerts.get("expired_batches") or 0),
                "near_expiry_batches": int(alerts.get("near_expiry_batches") or 0),
                "blocked_batches": int(alerts.get("blocked_batches") or 0),
                "total_units_on_hand": int(alerts.get("total_units_on_hand") or 0),
                "total_stock_value": round(float(alerts.get("total_stock_value") or 0), 2),
            },
            "by_category": by_category,
            "aging_cohorts": aging_cohorts,
        }

    def drilldown_batches(
        self,
        f: AnalyticsFilter,
        bucket_key: str | None = None,
        limit: int = 50,
    ) -> list[dict[str, Any]]:
        buckets, _ = self._get_settings()
        b0, b1, b2, b3 = (buckets + [0, 30, 90, 180])[:4]

        clauses = ["pb.quantity_on_hand > 0"]
        params: list[Any] = []
        if f.category_id:
            clauses.append("p.category_id = %s")
            params.append(f.category_id)

        if bucket_key == "expired":
            clauses.append("DATEDIFF(pb.expiry_date, CURDATE()) <= %s")
            params.append(b0)
        elif bucket_key == "1_30":
            clauses.append("DATEDIFF(pb.expiry_date, CURDATE()) > %s AND DATEDIFF(pb.expiry_date, CURDATE()) <= %s")
            params.extend([b0, b1])
        elif bucket_key == "31_90":
            clauses.append("DATEDIFF(pb.expiry_date, CURDATE()) > %s AND DATEDIFF(pb.expiry_date, CURDATE()) <= %s")
            params.extend([b1, b2])
        elif bucket_key == "91_180":
            clauses.append("DATEDIFF(pb.expiry_date, CURDATE()) > %s AND DATEDIFF(pb.expiry_date, CURDATE()) <= %s")
            params.extend([b2, b3])
        elif bucket_key == "gt_180":
            clauses.append("DATEDIFF(pb.expiry_date, CURDATE()) > %s")
            params.append(b3)

        params.append(limit)
        return fetch_all_dicts(
            f"""
            SELECT
                pb.id,
                pb.batch_number,
                p.name AS product_name,
                c.name AS category_name,
                pb.expiry_date,
                DATEDIFF(pb.expiry_date, CURDATE()) AS days_remaining,
                pb.quantity_on_hand,
                pb.reserved_quantity,
                (pb.quantity_on_hand * pb.unit_cost) AS stock_value,
                pb.is_blocked,
                pb.block_reason
            FROM product_batches pb
            JOIN products p ON p.id = pb.product_id
            JOIN categories c ON c.id = p.category_id
            WHERE {' AND '.join(clauses)}
            ORDER BY pb.expiry_date ASC
            LIMIT %s
            """,
            params,
        )
