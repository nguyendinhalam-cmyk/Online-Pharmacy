/**
 * F1 Online Pharmacy – Client-side Event & UTM Tracker (TV3)
 * -------------------------------------------------------------------------
 * Hướng dẫn tích hợp cho TV1 (Frontend) & TV2 (Backend):
 * 1) Nhúng vào templates/base.html trước thẻ </body>:
 *      <script src="{% static 'js/tracker.js' %}" data-endpoint="/analytics/api/track/"></script>
 *
 * 2) Tự động thực hiện:
 *    - Đọc ?utm_source=...&utm_medium=...&utm_campaign=... trên URL,
 *      lưu THEO PHIÊN (sessionStorage + Session Cookie: f1_utm_source, f1_utm_medium, f1_utm_campaign)
 *      theo quy tắc Last-touch trong phiên; tự hủy khi đóng trình duyệt.
 *      Backend TV2 đọc trực tiếp từ request.COOKIES khi tạo đơn hàng (bảng orders).
 *    - Tự bắn sự kiện `page_view` (tự động bỏ qua trang /analytics/ và /django-admin/).
 *    - Tự bắt sự kiện trên các nút có gắn thuộc tính HTML:
 *        <button data-track-event="add_to_cart" data-target-type="product" data-target-id="7" data-track-price="120000">
 *
 * 3) Gọi thủ công bằng JavaScript:
 *    - F1Tracker.productView(7, { price: 120000 })
 *    - F1Tracker.search("vitamin c", 5)
 *    - F1Tracker.addToCart(7, 2, 120000)
 *    - F1Tracker.beginCheckout(240000, 2, "CHAOBAN10")
 *    - F1Tracker.purchase(361, "DH-00361", 216000, "vnpay")
 */
(function (window, document) {
    "use strict";

    const scriptEl = document.currentScript;
    const ENDPOINT = (scriptEl && scriptEl.getAttribute("data-endpoint")) || "/analytics/api/track/";
    const AUTO_PAGEVIEW = !(scriptEl && scriptEl.getAttribute("data-disable-auto-pageview") === "true");

    const STORAGE_SESSION_KEY = "f1_session_id";
    const LEGACY_UTM_STORAGE_KEY = "f1_utm_attribution";

    const VALID_EVENTS = new Set([
        "page_view",
        "product_view",
        "search",
        "add_to_cart",
        "begin_checkout",
        "purchase",
    ]);

    function setSessionCookie(name, value) {
        // Session cookie (no Expires/Max-Age): shared across tabs, cleared when browser closes
        document.cookie = `${encodeURIComponent(name)}=${encodeURIComponent(value || "")}; path=/; SameSite=Lax`;
    }

    function deleteCookie(name) {
        document.cookie = `${encodeURIComponent(name)}=; expires=Thu, 01 Jan 1970 00:00:00 GMT; path=/; SameSite=Lax`;
    }

    function getCookie(name) {
        const prefix = encodeURIComponent(name) + "=";
        const parts = (document.cookie || "").split(";");
        for (let i = 0; i < parts.length; i++) {
            const c = parts[i].trim();
            if (c.indexOf(prefix) === 0) {
                return decodeURIComponent(c.slice(prefix.length)) || null;
            }
        }
        return null;
    }

    function cleanupLegacyStorage() {
        try {
            window.localStorage.removeItem(LEGACY_UTM_STORAGE_KEY);
            window.sessionStorage.removeItem(LEGACY_UTM_STORAGE_KEY);
        } catch (_) {
            // ignore
        }
    }

    function getSessionId() {
        try {
            let sid = window.sessionStorage.getItem(STORAGE_SESSION_KEY);
            if (!sid) {
                const rand = Math.random().toString(36).slice(2, 10);
                sid = `sess-${Date.now().toString(36)}-${rand}`;
                window.sessionStorage.setItem(STORAGE_SESSION_KEY, sid);
            }
            return sid;
        } catch (_) {
            return `sess-${Date.now().toString(36)}`;
        }
    }

    function detectDeviceType() {
        const ua = (navigator.userAgent || "").toLowerCase();
        if (/ipad|tablet|playbook|silk|(android(?!.*mobi))/i.test(ua)) {
            return "tablet";
        }
        if (/mobi|iphone|ipod|android|blackberry|iemobile|opera mini/i.test(ua) || window.innerWidth < 768) {
            return "mobile";
        }
        return "desktop";
    }

    function captureUtmFromUrl() {
        cleanupLegacyStorage();
        const params = new URLSearchParams(window.location.search);
        const hasAnyUtm = params.has("utm_source") || params.has("utm_medium") || params.has("utm_campaign");

        if (hasAnyUtm) {
            const src = (params.get("utm_source") || "").trim().toLowerCase();
            const med = (params.get("utm_medium") || "").trim().toLowerCase();
            const camp = (params.get("utm_campaign") || "").trim();

            // Always overwrite all 3 session cookies together (clear missing ones)
            if (src) setSessionCookie("f1_utm_source", src); else deleteCookie("f1_utm_source");
            if (med) setSessionCookie("f1_utm_medium", med); else deleteCookie("f1_utm_medium");
            if (camp) setSessionCookie("f1_utm_campaign", camp); else deleteCookie("f1_utm_campaign");

            return { utm_source: src || null, utm_medium: med || null, utm_campaign: camp || null };
        }
        return getStoredUtm();
    }

    function getStoredUtm() {
        // Session cookies are the single source of truth across all tabs in the same browser session
        return {
            utm_source: getCookie("f1_utm_source"),
            utm_medium: getCookie("f1_utm_medium"),
            utm_campaign: getCookie("f1_utm_campaign"),
        };
    }

    function sendPayload(payload) {
        const body = JSON.stringify(payload);
        try {
            if (navigator.sendBeacon) {
                const blob = new Blob([body], { type: "application/json" });
                if (navigator.sendBeacon(ENDPOINT, blob)) {
                    return Promise.resolve({ queued: true, transport: "beacon" });
                }
            }
        } catch (_) {
            // fall back to fetch
        }

        return fetch(ENDPOINT, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body,
            keepalive: true,
        })
            .then((res) => res.json().catch(() => ({ status: res.ok ? "ok" : "error" })))
            .catch(() => ({ status: "network_error" }));
    }

    function track(eventType, options = {}) {
        const ev = String(eventType || "").trim().toLowerCase();
        if (!VALID_EVENTS.has(ev)) {
            console.warn("[F1Tracker] Unsupported event_type:", ev);
            return Promise.resolve({ status: "ignored" });
        }

        const utm = getStoredUtm();
        const metadata = Object.assign({}, options.metadata || {});
        if (utm.utm_medium && !metadata.utm_medium) {
            metadata.utm_medium = utm.utm_medium;
        }

        const payload = {
            event_type: ev,
            session_id: getSessionId(),
            target_type: options.target_type || null,
            target_id: typeof options.target_id === "number" ? options.target_id : null,
            utm_source: options.utm_source !== undefined ? options.utm_source : utm.utm_source,
            utm_campaign: options.utm_campaign !== undefined ? options.utm_campaign : utm.utm_campaign,
            device_type: detectDeviceType(),
            page_url: window.location.pathname + window.location.search,
            metadata,
        };

        return sendPayload(payload);
    }

    function isInternalAdminPath() {
        const path = window.location.pathname || "";
        return path.startsWith("/analytics") || path.startsWith("/django-admin");
    }

    function bindDeclarativeClicks() {
        document.addEventListener("click", (e) => {
            const el = e.target && e.target.closest ? e.target.closest("[data-track-event]") : null;
            if (!el) return;

            const ev = el.getAttribute("data-track-event");
            const targetType = el.getAttribute("data-target-type") || null;
            const rawId = parseInt(el.getAttribute("data-target-id") || "", 10);
            const targetId = Number.isFinite(rawId) && rawId > 0 ? rawId : null;

            const meta = {};
            const price = parseFloat(el.getAttribute("data-track-price") || "");
            const qty = parseInt(el.getAttribute("data-track-qty") || "", 10);
            const label = el.getAttribute("data-track-label");
            if (Number.isFinite(price)) meta.unit_price = price;
            if (Number.isFinite(qty)) meta.quantity = qty;
            if (label) meta.label = label;

            track(ev, { target_type: targetType, target_id: targetId, metadata: meta });
        });
    }

    // Initialize immediately on load
    captureUtmFromUrl();

    if (document.readyState === "loading") {
        document.addEventListener("DOMContentLoaded", () => {
            bindDeclarativeClicks();
            if (AUTO_PAGEVIEW && !isInternalAdminPath()) {
                track("page_view", {
                    metadata: { referrer: document.referrer || "direct" },
                });
            }
        });
    } else {
        bindDeclarativeClicks();
        if (AUTO_PAGEVIEW && !isInternalAdminPath()) {
            track("page_view", {
                metadata: { referrer: document.referrer || "direct" },
            });
        }
    }

    // Public API for Frontend & Demo scripts
    window.F1Tracker = {
        track,
        getUtm: getStoredUtm,
        getSessionId,
        getDeviceType: detectDeviceType,
        pageView(meta = {}) {
            return track("page_view", { metadata: Object.assign({ referrer: document.referrer || "direct" }, meta) });
        },
        productView(productId, meta = {}) {
            return track("product_view", { target_type: "product", target_id: Number(productId) || null, metadata: meta });
        },
        search(keyword, resultsCount = null, meta = {}) {
            return track("search", {
                metadata: Object.assign({ keyword: String(keyword || "").trim(), results_count: resultsCount }, meta),
            });
        },
        addToCart(productId, quantity = 1, unitPrice = null, meta = {}) {
            return track("add_to_cart", {
                target_type: "product",
                target_id: Number(productId) || null,
                metadata: Object.assign({ quantity: Number(quantity) || 1, unit_price: unitPrice }, meta),
            });
        },
        beginCheckout(cartTotal = null, itemsCount = null, voucherCode = null, meta = {}) {
            return track("begin_checkout", {
                metadata: Object.assign({ cart_total: cartTotal, items_count: itemsCount, voucher_code: voucherCode }, meta),
            });
        },
        purchase(orderId, orderCode, totalAmount = null, paymentMethod = null, meta = {}) {
            return track("purchase", {
                target_type: "order",
                target_id: Number(orderId) || null,
                metadata: Object.assign({ order_code: orderCode, total_amount: totalAmount, payment_method: paymentMethod }, meta),
            });
        },
    };
})(window, document);
