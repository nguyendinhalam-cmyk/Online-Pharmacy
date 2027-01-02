/* F1 Online Pharmacy – Interactive Analytics Dashboard (Apache ECharts + Cross-filter + Drill-down) */
(function () {
    "use strict";

    const fmtVnd = (n) => new Intl.NumberFormat("vi-VN").format(Math.round(Number(n || 0))) + " đ";
    const fmtNum = (n) => new Intl.NumberFormat("vi-VN").format(Number(n || 0));

    const STATUS_LABELS = {
        completed: "Hoàn tất",
        cancelled: "Đã hủy",
        refunded: "Hoàn tiền",
        expired: "Hết hạn giữ",
        ready_for_pickup: "Chờ lấy tại quầy",
        approved: "Đã duyệt đơn",
        awaiting_pharmacist: "Chờ dược sĩ duyệt",
        awaiting_prescription: "Chờ đơn thuốc",
        pending: "Chờ xử lý",
    };

    const charts = {};
    const getChart = (id) => {
        if (!charts[id]) {
            const el = document.getElementById(id);
            if (!el) return null;
            charts[id] = echarts.init(el);
        }
        return charts[id];
    };

    const state = {
        from_date: document.getElementById("filterFrom")?.value || "",
        to_date: document.getElementById("filterTo")?.value || "",
        category_id: "",
        category_label: "",
        utm_source: "",
        order_channel: "",
    };

    let drillModal = null;
    document.addEventListener("DOMContentLoaded", () => {
        const modalEl = document.getElementById("drilldownModal");
        if (modalEl && window.bootstrap) {
            drillModal = new bootstrap.Modal(modalEl);
        }
        bindFilterControls();
        loadDashboard();
        window.addEventListener("resize", () => {
            Object.values(charts).forEach((c) => c && c.resize());
        });
    });

    function buildQueryParams(extra = {}) {
        const params = new URLSearchParams();
        if (state.from_date) params.set("from_date", state.from_date);
        if (state.to_date) params.set("to_date", state.to_date);
        if (state.category_id) params.set("category_id", state.category_id);
        if (state.utm_source) params.set("utm_source", state.utm_source);
        if (state.order_channel) params.set("order_channel", state.order_channel);
        Object.entries(extra).forEach(([k, v]) => {
            if (v !== undefined && v !== null && v !== "") params.set(k, v);
        });
        return params.toString();
    }

    function syncFilterInputs() {
        document.getElementById("filterFrom").value = state.from_date;
        document.getElementById("filterTo").value = state.to_date;
        document.getElementById("filterCategory").value = state.category_id;
        document.getElementById("filterUtm").value = state.utm_source;
        document.getElementById("filterChannel").value = state.order_channel;
        renderCrossFilterChips();
    }

    function renderCrossFilterChips() {
        const box = document.getElementById("activeCrossFilters");
        if (!box) return;
        const chips = [];
        if (state.category_id) {
            const label = state.category_label || `Danh mục #${state.category_id}`;
            chips.push(`<span class="crossfilter-chip">Danh mục: ${label}<button data-clear="category_id" title="Bỏ lọc">&times;</button></span>`);
        }
        if (state.utm_source) {
            chips.push(`<span class="crossfilter-chip">UTM: ${state.utm_source}<button data-clear="utm_source" title="Bỏ lọc">&times;</button></span>`);
        }
        if (state.order_channel) {
            chips.push(`<span class="crossfilter-chip">Kênh: ${state.order_channel}<button data-clear="order_channel" title="Bỏ lọc">&times;</button></span>`);
        }
        box.innerHTML = chips.join("");
        box.querySelectorAll("button[data-clear]").forEach((btn) => {
            btn.addEventListener("click", () => {
                const key = btn.getAttribute("data-clear");
                state[key] = "";
                if (key === "category_id") state.category_label = "";
                syncFilterInputs();
                loadDashboard();
            });
        });
    }

    function bindFilterControls() {
        document.getElementById("btnApplyFilter")?.addEventListener("click", () => {
            state.from_date = document.getElementById("filterFrom").value;
            state.to_date = document.getElementById("filterTo").value;
            const catSel = document.getElementById("filterCategory");
            state.category_id = catSel.value;
            state.category_label = catSel.value ? catSel.options[catSel.selectedIndex].text : "";
            state.utm_source = document.getElementById("filterUtm").value;
            state.order_channel = document.getElementById("filterChannel").value;
            renderCrossFilterChips();
            loadDashboard();
        });

        document.getElementById("btnResetFilter")?.addEventListener("click", () => {
            const today = new Date();
            const from = new Date(today);
            from.setDate(today.getDate() - 180);
            state.from_date = from.toISOString().slice(0, 10);
            state.to_date = today.toISOString().slice(0, 10);
            state.category_id = "";
            state.category_label = "";
            state.utm_source = "";
            state.order_channel = "";
            syncFilterInputs();
            loadDashboard();
        });

        document.querySelectorAll(".preset-range").forEach((btn) => {
            btn.addEventListener("click", () => {
                document.querySelectorAll(".preset-range").forEach((b) => b.classList.remove("active"));
                btn.classList.add("active");
                const days = parseInt(btn.getAttribute("data-days"), 10) || 180;
                const today = new Date();
                const from = new Date(today);
                from.setDate(today.getDate() - days);
                state.from_date = from.toISOString().slice(0, 10);
                state.to_date = today.toISOString().slice(0, 10);
                syncFilterInputs();
                loadDashboard();
            });
        });
    }

    async function loadDashboard() {
        const badge = document.getElementById("latencyBadge");
        if (badge) badge.textContent = "Đang truy vấn...";
        try {
            const url = `${window.ANALYTICS_ENDPOINTS.overview}?${buildQueryParams()}`;
            const res = await fetch(url, { headers: { Accept: "application/json" } });
            if (!res.ok) throw new Error(`HTTP ${res.status}`);
            const data = await res.json();

            if (badge) badge.textContent = `Truy vấn: ${data.meta?.query_time_ms ?? 0} ms`;
            renderKpis(data);
            renderRevenueTimeChart(data.revenue);
            renderOrderStatusChart(data.revenue);
            renderCategoryRevenueChart(data.revenue);
            renderFunnelChart(data.marketing);
            renderUtmChart(data.marketing);
            renderDeviceAndVouchers(data.marketing);
            renderInventoryCharts(data.inventory);
            renderPharmacistSlaChart(data.pharmacist_sla);
            renderSecuritySection(data.security);
        } catch (err) {
            console.error("Analytics load error:", err);
            if (badge) badge.textContent = "Lỗi tải dữ liệu";
        }
    }

    function renderKpis(data) {
        const rev = data.revenue.kpi;
        const mkt = data.marketing.kpi;
        const inv = data.inventory.kpi;
        const sec = data.security.kpi;

        document.getElementById("kpiRevenue").textContent = fmtVnd(rev.net_revenue);
        const growthText = rev.growth_pct === null
            ? "Chưa đủ dữ liệu so sánh"
            : `${rev.growth_pct >= 0 ? "▲" : "▼"} ${Math.abs(rev.growth_pct)}% so với kỳ trước`;
        document.getElementById("kpiGrowth").textContent = growthText;

        document.getElementById("kpiOrders").textContent = `${fmtNum(rev.completed_orders)} / ${fmtNum(rev.total_orders)}`;
        document.getElementById("kpiAov").textContent = `AOV: ${fmtVnd(rev.avg_order_value)}`;

        document.getElementById("kpiConversion").textContent = `${mkt.overall_conversion_rate}%`;
        document.getElementById("kpiSessions").textContent = `${fmtNum(mkt.purchase_sessions)} mua / ${fmtNum(mkt.total_sessions)} phiên`;

        document.getElementById("kpiExpiryAlerts").textContent = `${inv.near_expiry_batches} cận date · ${inv.expired_batches} hết hạn`;
        document.getElementById("kpiStockValue").textContent = `Vốn tồn: ${fmtVnd(inv.total_stock_value)} (${inv.blocked_batches} lô khóa)`;

        document.getElementById("kpiSecurity").textContent = `${sec.login_failed_count} login sai · ${sec.suspicious_payment_count} nghi vấn`;
        document.getElementById("kpiPayFail").textContent = `Lỗi thanh toán: ${sec.payment_fail_rate}% · Hủy/Hoàn: ${sec.cancel_refund_rate}%`;
    }

    function renderRevenueTimeChart(rev) {
        const chart = getChart("chartRevenueTime");
        if (!chart) return;
        const rows = rev.time_series || [];
        chart.setOption({
            tooltip: {
                trigger: "axis",
                axisPointer: { type: "cross" },
                formatter: (items) => {
                    const p = items[0]?.axisValue || "";
                    const r = items.find((i) => i.seriesName === "Doanh thu")?.value || 0;
                    const o = items.find((i) => i.seriesName === "Đơn hoàn tất")?.value || 0;
                    return `<strong>Kỳ ${p}</strong><br/>Doanh thu: <b>${fmtVnd(r)}</b><br/>Đơn hoàn tất: <b>${fmtNum(o)}</b><br/><small>Click để xem chi tiết đơn hàng</small>`;
                },
            },
            legend: { bottom: 0 },
            grid: { left: 65, right: 50, top: 20, bottom: 45 },
            xAxis: { type: "category", data: rows.map((r) => r.period) },
            yAxis: [
                { type: "value", name: "VNĐ", axisLabel: { formatter: (v) => (v >= 1e6 ? (v / 1e6).toFixed(1) + "M" : v) } },
                { type: "value", name: "Đơn", splitLine: { show: false } },
            ],
            series: [
                { name: "Doanh thu", type: "bar", data: rows.map((r) => r.revenue), itemStyle: { color: "#0f4c81", borderRadius: [6, 6, 0, 0] } },
                { name: "Đơn hoàn tất", type: "line", yAxisIndex: 1, smooth: true, data: rows.map((r) => r.completed_orders), itemStyle: { color: "#0ea5a4" } },
            ],
        }, true);

        chart.off("click");
        chart.on("click", (params) => {
            if (params.name) openDrilldown("orders", { period: params.name }, `Danh sách đơn hàng kỳ ${params.name}`);
        });
    }

    function renderOrderStatusChart(rev) {
        const chart = getChart("chartOrderStatus");
        if (!chart) return;
        const rows = rev.by_status || [];
        chart.setOption({
            tooltip: {
                trigger: "item",
                formatter: (p) => `<strong>${p.name}</strong><br/>Số đơn: <b>${fmtNum(p.value)}</b> (${p.percent}%)<br/>Giá trị: ${fmtVnd(p.data.total_value)}`,
            },
            legend: { bottom: 0, type: "scroll" },
            series: [{
                type: "pie",
                radius: ["42%", "70%"],
                center: ["50%", "44%"],
                data: rows.map((r) => ({
                    name: STATUS_LABELS[r.status] || r.status,
                    value: r.order_count,
                    raw_status: r.status,
                    total_value: r.total_value,
                })),
            }],
        }, true);

        chart.off("click");
        chart.on("click", (params) => {
            const st = params.data?.raw_status;
            if (st) openDrilldown("orders", { status: st }, `Đơn hàng trạng thái: ${params.name}`);
        });
    }

    function renderCategoryRevenueChart(rev) {
        const chart = getChart("chartCategoryRevenue");
        if (!chart) return;
        const rows = rev.by_category || [];
        chart.setOption({
            tooltip: {
                trigger: "axis",
                axisPointer: { type: "shadow" },
                formatter: (items) => {
                    const d = items[0]?.data;
                    return `<strong>${items[0].name}</strong><br/>Doanh thu: <b>${fmtVnd(d.value)}</b><br/>Số đơn: ${fmtNum(d.order_count)} · SL bán: ${fmtNum(d.units_sold)}<br/><small>Click để Cross-filter toàn Dashboard</small>`;
                },
            },
            grid: { left: 155, right: 30, top: 10, bottom: 25 },
            xAxis: { type: "value", axisLabel: { formatter: (v) => (v >= 1e6 ? (v / 1e6).toFixed(0) + "M" : v) } },
            yAxis: { type: "category", data: rows.map((r) => r.category_name), inverse: true },
            series: [{
                type: "bar",
                data: rows.map((r) => ({
                    value: r.revenue,
                    category_id: r.category_id,
                    order_count: r.order_count,
                    units_sold: r.units_sold,
                    itemStyle: { color: String(r.category_id) === String(state.category_id) ? "#ea580c" : "#0284c7", borderRadius: [0, 6, 6, 0] },
                })),
            }],
        }, true);

        chart.off("click");
        chart.on("click", (params) => {
            const cid = String(params.data?.category_id || "");
            if (!cid) return;
            // Toggle cross-filter
            if (state.category_id === cid) {
                state.category_id = "";
                state.category_label = "";
            } else {
                state.category_id = cid;
                state.category_label = params.name;
            }
            syncFilterInputs();
            loadDashboard();
        });
    }

    function renderFunnelChart(mkt) {
        const chart = getChart("chartFunnel");
        if (!chart) return;
        const rows = mkt.funnel || [];
        chart.setOption({
            tooltip: {
                trigger: "item",
                formatter: (p) => {
                    const d = p.data;
                    return `<strong>${d.name}</strong><br/>Số phiên: <b>${fmtNum(d.value)}</b><br/>So với đầu phễu: <b>${d.conversion_from_top_pct}%</b><br/>Rơi rớt bước này: <b>${d.drop_off_pct}%</b>`;
                },
            },
            series: [{
                type: "funnel",
                left: "6%",
                top: 12,
                bottom: 12,
                width: "88%",
                sort: "none",
                gap: 4,
                label: { show: true, position: "inside", formatter: (p) => `${p.name}: ${fmtNum(p.value)} (${p.data.conversion_from_top_pct}%)`, color: "#fff", fontSize: 11 },
                data: rows.map((r) => ({
                    name: r.label,
                    value: r.sessions,
                    conversion_from_top_pct: r.conversion_from_top_pct,
                    drop_off_pct: r.drop_off_pct,
                })),
            }],
        }, true);
    }

    function renderUtmChart(mkt) {
        const chart = getChart("chartUtm");
        if (!chart) return;
        const rows = mkt.utm_performance || [];
        chart.setOption({
            tooltip: {
                trigger: "axis",
                axisPointer: { type: "shadow" },
                formatter: (items) => {
                    const idx = items[0]?.dataIndex ?? 0;
                    const row = rows[idx];
                    return `<strong>Nguồn: ${row.utm_source}</strong><br/>Phiên truy cập: <b>${fmtNum(row.sessions)}</b><br/>Số đơn: <b>${fmtNum(row.orders)}</b> (CR: ${row.conversion_rate}%)<br/>Doanh thu: <b>${fmtVnd(row.revenue)}</b><br/><small>Click để Cross-filter theo nguồn này</small>`;
                },
            },
            legend: { bottom: 0 },
            grid: { left: 65, right: 55, top: 20, bottom: 45 },
            xAxis: { type: "category", data: rows.map((r) => r.utm_source) },
            yAxis: [
                { type: "value", name: "Doanh thu", axisLabel: { formatter: (v) => (v >= 1e6 ? (v / 1e6).toFixed(1) + "M" : v) } },
                { type: "value", name: "Phiên", splitLine: { show: false } },
            ],
            series: [
                {
                    name: "Doanh thu",
                    type: "bar",
                    data: rows.map((r) => ({
                        value: r.revenue,
                        itemStyle: { color: r.utm_source === state.utm_source ? "#ea580c" : "#0ea5a4", borderRadius: [6, 6, 0, 0] },
                    })),
                },
                { name: "Phiên truy cập", type: "line", yAxisIndex: 1, smooth: true, data: rows.map((r) => r.sessions), itemStyle: { color: "#6366f1" } },
            ],
        }, true);

        chart.off("click");
        chart.on("click", (params) => {
            const src = params.name;
            if (!src || src === "counter") return;
            state.utm_source = state.utm_source === src ? "" : src;
            syncFilterInputs();
            loadDashboard();
        });
    }

    function renderDeviceAndVouchers(mkt) {
        const chart = getChart("chartDevice");
        if (chart) {
            chart.setOption({
                tooltip: { trigger: "item", formatter: "{b}: {c} phiên ({d}%)" },
                legend: { bottom: 0 },
                series: [{
                    type: "pie",
                    radius: ["40%", "68%"],
                    center: ["50%", "44%"],
                    data: (mkt.by_device || []).map((d) => ({ name: d.device_type, value: d.sessions })),
                }],
            }, true);
        }

        const tbody = document.getElementById("tblVouchers");
        if (tbody) {
            tbody.innerHTML = (mkt.vouchers || []).map((v) => `
                <tr>
                    <td><code>${v.code}</code></td>
                    <td>${v.is_flash_sale ? '<span class="badge bg-warning text-dark">Flash Sale</span>' : '<span class="badge bg-secondary">Voucher</span>'}</td>
                    <td class="text-end">${fmtNum(v.redemptions)}</td>
                    <td class="text-end">${fmtVnd(v.total_discount)}</td>
                </tr>
            `).join("") || '<tr><td colspan="4" class="text-center text-muted">Chưa có dữ liệu</td></tr>';
        }
    }

    function renderInventoryCharts(inv) {
        const catChart = getChart("chartInventoryCat");
        if (catChart) {
            const rows = inv.by_category || [];
            catChart.setOption({
                tooltip: { trigger: "axis", axisPointer: { type: "shadow" } },
                legend: { bottom: 0 },
                grid: { left: 45, right: 15, top: 20, bottom: 55 },
                xAxis: { type: "category", data: rows.map((r) => r.category_name), axisLabel: { interval: 0, rotate: 15, fontSize: 10 } },
                yAxis: { type: "value" },
                series: [
                    { name: "Khả dụng", type: "bar", stack: "stock", data: rows.map((r) => r.available), itemStyle: { color: "#10b981" } },
                    { name: "Đang giữ", type: "bar", stack: "stock", data: rows.map((r) => r.reserved), itemStyle: { color: "#f59e0b" } },
                ],
            }, true);
        }

        const agingChart = getChart("chartAging");
        if (agingChart) {
            const rows = inv.aging_cohorts || [];
            const colors = { expired: "#dc2626", "1_30": "#f97316", "31_90": "#eab308", "91_180": "#3b82f6", gt_180: "#10b981" };
            agingChart.setOption({
                tooltip: {
                    trigger: "axis",
                    axisPointer: { type: "shadow" },
                    formatter: (items) => {
                        const d = items[0]?.data;
                        return `<strong>${items[0].name}</strong><br/>Số lô: <b>${fmtNum(d.value)}</b><br/>Tổng đơn vị: ${fmtNum(d.total_units)}<br/>Giá trị vốn: ${fmtVnd(d.stock_value)}<br/><small>Click để xem chi tiết từng lô</small>`;
                    },
                },
                grid: { left: 40, right: 15, top: 20, bottom: 60 },
                xAxis: { type: "category", data: rows.map((r) => r.label), axisLabel: { interval: 0, rotate: 18, fontSize: 10 } },
                yAxis: { type: "value", name: "Số lô" },
                series: [{
                    type: "bar",
                    data: rows.map((r) => ({
                        value: r.batch_count,
                        bucket_key: r.bucket_key,
                        total_units: r.total_units,
                        stock_value: r.stock_value,
                        itemStyle: { color: colors[r.bucket_key] || "#64748b", borderRadius: [6, 6, 0, 0] },
                    })),
                }],
            }, true);

            agingChart.off("click");
            agingChart.on("click", (params) => {
                const bk = params.data?.bucket_key;
                if (bk) openDrilldown("batches", { bucket_key: bk }, `Danh sách lô thuốc nhóm: ${params.name}`);
            });
        }
    }

    function renderPharmacistSlaChart(sla) {
        const chart = getChart("chartPharmacistSla");
        if (!chart) return;
        const rows = sla.pharmacists || [];
        chart.setOption({
            tooltip: {
                trigger: "axis",
                axisPointer: { type: "shadow" },
                formatter: (items) => {
                    const idx = items[0]?.dataIndex ?? 0;
                    const p = rows[idx];
                    return `<strong>${p.pharmacist_name}</strong><br/>Duyệt đơn TB: <b>${p.avg_review_minutes} phút</b> (${p.total_reviews} đơn, duyệt ${p.approval_rate}%)<br/>Phản hồi chat TB: <b>${p.avg_chat_response_minutes} phút</b> (${p.total_chats} phiên)<br/><small>Click để xem các đơn duyệt chậm nhất</small>`;
                },
            },
            legend: { bottom: 0 },
            grid: { left: 45, right: 15, top: 20, bottom: 55 },
            xAxis: { type: "category", data: rows.map((r) => r.pharmacist_name), axisLabel: { interval: 0, rotate: 12, fontSize: 10 } },
            yAxis: { type: "value", name: "Phút" },
            series: [
                { name: "Duyệt đơn thuốc", type: "bar", data: rows.map((r) => r.avg_review_minutes), itemStyle: { color: "#0f4c81", borderRadius: [5, 5, 0, 0] } },
                { name: "Phản hồi chat", type: "bar", data: rows.map((r) => r.avg_chat_response_minutes), itemStyle: { color: "#14b8a6", borderRadius: [5, 5, 0, 0] } },
            ],
        }, true);

        chart.off("click");
        chart.on("click", (params) => {
            const p = rows[params.dataIndex];
            if (p) openDrilldown("pharmacist", { pharmacist_id: p.pharmacist_id }, `Chi tiết thời gian duyệt đơn — ${p.pharmacist_name}`);
        });
    }

    function renderSecuritySection(sec) {
        const chart = getChart("chartSecurityTrend");
        if (chart) {
            const rows = sec.security_trend || [];
            chart.setOption({
                tooltip: { trigger: "axis" },
                legend: { bottom: 0 },
                grid: { left: 40, right: 20, top: 20, bottom: 45 },
                xAxis: { type: "category", data: rows.map((r) => r.period) },
                yAxis: { type: "value" },
                series: [
                    { name: "Login sai", type: "bar", data: rows.map((r) => r.login_failed), itemStyle: { color: "#f97316" } },
                    { name: "Khóa TK", type: "bar", data: rows.map((r) => r.account_locked), itemStyle: { color: "#dc2626" } },
                    { name: "Thanh toán nghi vấn", type: "line", smooth: true, data: rows.map((r) => r.suspicious_payment), itemStyle: { color: "#7c3aed" } },
                ],
            }, true);
        }

        const ipBody = document.getElementById("tblSuspectIps");
        if (ipBody) {
            ipBody.innerHTML = (sec.suspect_ips || []).map((ip) => `
                <tr>
                    <td><code>${ip.ip_address}</code></td>
                    <td class="text-end fw-bold text-danger">${fmtNum(ip.max_attempts_15m)} / ${fmtNum(ip.failed_attempts)}</td>
                    <td class="text-end">${fmtNum(ip.affected_users)}</td>
                    <td>${String(ip.last_seen || "").replace("T", " ").slice(0, 16)}</td>
                </tr>
            `).join("") || '<tr><td colspan="4" class="text-center text-muted">Không phát hiện IP brute-force (&ge; 5 lần/15 phút)</td></tr>';
        }

        const alertBody = document.getElementById("tblRecentAlerts");
        if (alertBody) {
            const badgeMap = {
                account_locked: "bg-danger",
                suspicious_payment: "bg-warning text-dark",
                login_failed: "bg-secondary",
            };
            alertBody.innerHTML = (sec.recent_alerts || []).map((a) => `
                <tr>
                    <td>${String(a.created_at || "").replace("T", " ").slice(0, 16)}</td>
                    <td><span class="badge ${badgeMap[a.action] || "bg-info"}">${a.action}</span></td>
                    <td>${a.user_email}</td>
                    <td><code>${a.ip_address || "-"}</code></td>
                </tr>
            `).join("") || '<tr><td colspan="4" class="text-center text-muted">Không có cảnh báo gần đây</td></tr>';
        }
    }

    async function openDrilldown(type, extraParams, title) {
        document.getElementById("drilldownTitle").textContent = title;
        const thead = document.getElementById("drilldownThead");
        const tbody = document.getElementById("drilldownTbody");
        thead.innerHTML = "";
        tbody.innerHTML = '<tr><td class="text-center py-3">Đang tải dữ liệu chi tiết...</td></tr>';
        if (drillModal) drillModal.show();

        try {
            const url = `${window.ANALYTICS_ENDPOINTS.drilldown}?${buildQueryParams({ type, ...extraParams })}`;
            const res = await fetch(url);
            const data = await res.json();
            const rows = data.rows || [];

            if (!rows.length) {
                tbody.innerHTML = '<tr><td class="text-center text-muted py-3">Không có bản ghi phù hợp.</td></tr>';
                return;
            }

            if (type === "orders") {
                thead.innerHTML = "<tr><th>Mã đơn</th><th>Khách hàng</th><th>Kênh</th><th>UTM</th><th>Trạng thái</th><th class='text-end'>Tổng tiền</th><th>Ngày tạo</th></tr>";
                tbody.innerHTML = rows.map((r) => `
                    <tr>
                        <td><code>${r.order_code}</code></td>
                        <td>${r.customer_name}</td>
                        <td>${r.order_channel}</td>
                        <td>${r.utm_source}</td>
                        <td><span class="badge bg-light text-dark border">${STATUS_LABELS[r.status] || r.status}</span></td>
                        <td class="text-end fw-semibold">${fmtVnd(r.total_amount)}</td>
                        <td>${String(r.created_at || "").replace("T", " ").slice(0, 16)}</td>
                    </tr>
                `).join("");
            } else if (type === "batches") {
                thead.innerHTML = "<tr><th>Mã lô</th><th>Sản phẩm</th><th>Danh mục</th><th>Hạn dùng</th><th class='text-end'>Còn (ngày)</th><th class='text-end'>Tồn kho</th><th class='text-end'>Giá trị vốn</th><th>Trạng thái</th></tr>";
                tbody.innerHTML = rows.map((r) => `
                    <tr>
                        <td><code>${r.batch_number}</code></td>
                        <td>${r.product_name}</td>
                        <td>${r.category_name}</td>
                        <td>${r.expiry_date}</td>
                        <td class="text-end fw-bold ${r.days_remaining <= 30 ? "text-danger" : ""}">${r.days_remaining}</td>
                        <td class="text-end">${fmtNum(r.quantity_on_hand)} (giữ ${fmtNum(r.reserved_quantity)})</td>
                        <td class="text-end">${fmtVnd(r.stock_value)}</td>
                        <td>${r.is_blocked ? '<span class="badge bg-danger">Đã khóa</span>' : '<span class="badge bg-success">Bình thường</span>'}</td>
                    </tr>
                `).join("");
            } else if (type === "pharmacist") {
                thead.innerHTML = "<tr><th>Mã đơn thuốc</th><th>Khách hàng</th><th>Quyết định</th><th>Thời điểm gửi</th><th>Thời điểm duyệt</th><th class='text-end'>SLA (phút)</th><th>Ghi chú</th></tr>";
                tbody.innerHTML = rows.map((r) => `
                    <tr>
                        <td><code>${r.prescription_code}</code></td>
                        <td>${r.customer_name}</td>
                        <td><span class="badge ${r.decision === "approved" ? "bg-success" : "bg-danger"}">${r.decision}</span></td>
                        <td>${String(r.uploaded_at || "").replace("T", " ").slice(0, 16)}</td>
                        <td>${String(r.reviewed_at || "").replace("T", " ").slice(0, 16)}</td>
                        <td class="text-end fw-bold">${r.review_minutes}</td>
                        <td>${r.review_note || ""}</td>
                    </tr>
                `).join("");
            }
        } catch (err) {
            console.error("Drilldown error:", err);
            tbody.innerHTML = '<tr><td class="text-center text-danger py-3">Lỗi tải dữ liệu chi tiết.</td></tr>';
        }
    }
})();
