import hashlib
import hmac
import os
from datetime import datetime, timedelta, timezone
from urllib.parse import urlencode

VN_TZ = timezone(timedelta(hours=7))  


def _query(params):
    return urlencode(sorted(params.items()))

def sign(params, secret):
    return hmac.new(secret.encode(), _query(params).encode(), hashlib.sha512).hexdigest()

def verify(data, secret):
    params = {k: v for k, v in data.items() if k.startswith("vnp_") and k not in ("vnp_SecureHash", "vnp_SecureHashType")}
    received = data.get("vnp_SecureHash", "").lower()
    return bool(secret) and hmac.compare_digest(sign(params, secret).encode(), received.encode())

def build_url(txn_ref, amount, ip, return_url):
    now = datetime.now(VN_TZ)
    params = {
        "vnp_Version": "2.1.0", "vnp_Command": "pay", "vnp_TmnCode": os.environ["VNPAY_TMN_CODE"],
        "vnp_Amount": str(int(amount * 100)), "vnp_CurrCode": "VND", "vnp_TxnRef": txn_ref,
        "vnp_OrderInfo": f"Thanh toan {txn_ref}", "vnp_OrderType": "other", "vnp_Locale": "vn",
        "vnp_ReturnUrl": return_url, "vnp_IpAddr": ip,
        "vnp_CreateDate": now.strftime("%Y%m%d%H%M%S"),
        "vnp_ExpireDate": (now + timedelta(minutes=15)).strftime("%Y%m%d%H%M%S"),
    }
    secret = os.environ["VNPAY_HASH_SECRET"]
    base = os.getenv("VNPAY_URL", "https://sandbox.vnpayment.vn/paymentv2/vpcpay.html")
    return f"{base}?{_query(params)}&vnp_SecureHash={sign(params, secret)}"
