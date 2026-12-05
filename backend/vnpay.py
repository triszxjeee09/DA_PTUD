"""VNPay Payment Gateway v2.1.0 helpers (HMAC-SHA512)."""
from __future__ import annotations

import hashlib
import hmac
import os
import re
import secrets
from datetime import datetime, timedelta, timezone
from pathlib import Path
from urllib.parse import urlencode


SANDBOX_PAY_URL = "https://sandbox.vnpayment.vn/paymentv2/vpcpay.html"
_LOCAL_SETTING = re.compile(r"^\s*\$env:(PHARMA_VNPAY_[A-Z0-9_]+)\s*=\s*(['\"])(.*?)\2\s*(?:#.*)?$")


class VnPayError(ValueError):
    """Invalid or incomplete VNPay configuration/request."""


def _setting(name: str, default: str = "") -> str:
    value = os.environ.get(name, "").strip()
    if value:
        return value

    # run.ps1 normally imports this file; support direct `python app.py` too.
    local_file = Path(__file__).with_name("local.settings.ps1")
    try:
        for line in local_file.read_text(encoding="utf-8-sig").splitlines():
            match = _LOCAL_SETTING.match(line)
            if match and match.group(1) == name:
                return match.group(3).strip()
    except OSError:
        pass
    return default


def config() -> dict[str, str | bool]:
    port = os.environ.get("PORT", "8082")
    public_url = os.environ.get("PHARMA_PUBLIC_URL", "").strip().rstrip("/")
    return_url = _setting("PHARMA_VNPAY_RETURN_URL")
    if not return_url:
        # 10.0.2.2 is the host machine as seen by the Android Studio emulator.
        return_url = (
            f"{public_url}/api/v1/payments/vnpay-return"
            if public_url
            else f"http://10.0.2.2:{port}/api/v1/payments/vnpay-return"
        )

    pay_url = _setting("PHARMA_VNPAY_PAY_URL", SANDBOX_PAY_URL)
    tmn_code = _setting("PHARMA_VNPAY_TMN_CODE")
    hash_secret = _setting("PHARMA_VNPAY_HASH_SECRET")
    return {
        "tmnCode": tmn_code,
        "hashSecret": hash_secret,
        "payUrl": pay_url,
        "returnUrl": return_url,
        "enabled": bool(tmn_code and hash_secret and pay_url and return_url),
        "isSandbox": pay_url.startswith("https://sandbox.vnpayment.vn/"),
    }


def _canonical_query(params: dict[str, object]) -> str:
    values = [
        (key, str(value))
        for key, value in sorted(params.items())
        if value is not None and key not in {"vnp_SecureHash", "vnp_SecureHashType"}
    ]
    return urlencode(values)


def sign(params: dict[str, object], secret: str) -> str:
    payload = _canonical_query(params).encode("utf-8")
    return hmac.new(secret.encode("utf-8"), payload, hashlib.sha512).hexdigest()


def verify(params: dict[str, object], settings: dict | None = None) -> bool:
    settings = settings or config()
    secret = str(settings.get("hashSecret", ""))
    secure_hash = str(params.get("vnp_SecureHash", ""))
    if not secret or not secure_hash:
        return False
    expected = sign(params, secret)
    return hmac.compare_digest(expected.lower(), secure_hash.lower())


def create_payment_url(
    *,
    order_code: str,
    amount_vnd: int,
    client_ip: str,
    settings: dict | None = None,
) -> tuple[str, str, dict[str, str]]:
    settings = settings or config()
    if not settings.get("enabled"):
        raise VnPayError(
            "VNPay chưa cấu hình PHARMA_VNPAY_TMN_CODE và "
            "PHARMA_VNPAY_HASH_SECRET trong backend/run.ps1"
        )
    if amount_vnd < 5_000:
        raise VnPayError("VNPay hỗ trợ thanh toán từ 5.000đ")
    if amount_vnd > 9_999_999_900:
        raise VnPayError("Số tiền vượt giới hạn VNPay")

    now = datetime.now(timezone(timedelta(hours=7)))
    txn_ref = f"{order_code}{now:%y%m%d%H%M%S}{secrets.token_hex(3)}"
    params: dict[str, str] = {
        "vnp_Version": "2.1.0",
        "vnp_Command": "pay",
        "vnp_TmnCode": str(settings["tmnCode"]),
        "vnp_Amount": str(amount_vnd * 100),
        "vnp_CurrCode": "VND",
        "vnp_TxnRef": txn_ref,
        "vnp_OrderInfo": f"Thanh toan don hang {order_code}",
        "vnp_OrderType": "other",
        "vnp_Locale": "vn",
        "vnp_ReturnUrl": str(settings["returnUrl"]),
        "vnp_IpAddr": client_ip or "127.0.0.1",
        "vnp_CreateDate": now.strftime("%Y%m%d%H%M%S"),
        "vnp_ExpireDate": (now + timedelta(minutes=15)).strftime("%Y%m%d%H%M%S"),
    }
    query = _canonical_query(params)
    secure_hash = sign(params, str(settings["hashSecret"]))
    payment_url = f"{settings['payUrl']}?{query}&vnp_SecureHash={secure_hash}"
    return payment_url, txn_ref, params
