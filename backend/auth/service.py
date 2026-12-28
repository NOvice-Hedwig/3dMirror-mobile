"""
auth/service.py
Handles: Aliyun SMS (CN), Twilio SMS (intl), Email OTP, Apple JWT, JWT tokens
"""

import os, secrets, string, time, hashlib, hmac, base64
import urllib.parse
from datetime import datetime, timedelta, timezone
from typing import Optional

import httpx
import jwt

import config
from auth.identity import Phone

# ── Config ────────────────────────────────────────────────────────────────────

# The signing secret comes from config.settings() (required, no fallback).
JWT_ALGORITHM   = "HS256"
JWT_EXPIRE_DAYS = 90

ALIYUN_KEY_ID   = os.getenv("ALIYUN_ACCESS_KEY_ID",  "")
ALIYUN_KEY_SEC  = os.getenv("ALIYUN_ACCESS_KEY_SEC",  "")
ALIYUN_SIGN     = os.getenv("ALIYUN_SMS_SIGN",        "3D Mirror")
ALIYUN_TEMPLATE = os.getenv("ALIYUN_SMS_TEMPLATE",    "SMS_000000")

TWILIO_SID      = os.getenv("TWILIO_ACCOUNT_SID",  "")
TWILIO_TOKEN    = os.getenv("TWILIO_AUTH_TOKEN",    "")
TWILIO_FROM     = os.getenv("TWILIO_FROM_NUMBER",   "+10000000000")

SENDGRID_KEY    = os.getenv("SENDGRID_API_KEY", "")
EMAIL_FROM      = os.getenv("EMAIL_FROM", "noreply@3dmirror.app")

APPLE_BUNDLE_ID = os.getenv("APPLE_BUNDLE_ID", "com.yourcompany.3dmirror")

DEV_MODE    = config.env_flag(os.getenv("DEV_MODE"))   # refused in production (config.py)
DEV_OTP     = "123456"   # 开发环境固定验证码

OTP_TTL = 300   # 5 minutes
OTP_MAX_ATTEMPTS = 5   # wrong tries per code; the last one voids it

# In-memory store, so the backend runs as a single instance: key -> [code, expires, wrong tries]
_otps: dict[str, list] = {}


class ProviderError(Exception):
    """An SMS or email provider refused a send. The message holds only the provider, the
    HTTP status and the provider's error code: never its error text, which can repeat the
    phone number or email address. Safe to log; never sent to the client."""


class TooManyAttempts(Exception):
    """The code was voided by its OTP_MAX_ATTEMPTS-th wrong try; a new one must be sent."""


# ── OTP ───────────────────────────────────────────────────────────────────────

def _gen_otp() -> str:
    return "".join(secrets.choice(string.digits) for _ in range(6))

def _save_otp(key: str, otp: str):
    """A new code replaces the previous one and starts with no wrong tries."""
    _otps[key] = [otp, time.time() + OTP_TTL, 0]

def verify_code(key: str, code: str) -> bool:
    """True once for the right code. A wrong code returns False, except the
    OTP_MAX_ATTEMPTS-th wrong try, which voids the code and raises TooManyAttempts."""
    entry = _otps.get(key)
    if not entry:
        return False
    stored, expires, wrong = entry
    if time.time() > expires:
        del _otps[key]
        return False
    if not hmac.compare_digest(stored.encode(), code.encode()):
        entry[2] = wrong + 1
        if entry[2] >= OTP_MAX_ATTEMPTS:
            del _otps[key]
            raise TooManyAttempts()
        return False
    del _otps[key]
    return True


# ── SMS ───────────────────────────────────────────────────────────────────────

async def send_sms_otp(phone: Phone) -> str:
    """OTP keyed by E.164. China → Aliyun with the national number; elsewhere → Twilio (E.164)."""
    if DEV_MODE:
        _save_otp(phone.e164, DEV_OTP)
        return DEV_OTP
    otp = _gen_otp()
    _save_otp(phone.e164, otp)
    if phone.region == "CN":
        await _aliyun(phone.national, otp)
    else:
        await _twilio(phone.e164, otp)
    return otp


async def _aliyun(number: str, otp: str):
    nonce = secrets.token_hex(8)
    ts    = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    params = {
        "AccessKeyId":     ALIYUN_KEY_ID,
        "Action":          "SendSms",
        "Format":          "JSON",
        "PhoneNumbers":    number,
        "SignName":        ALIYUN_SIGN,
        "SignatureMethod": "HMAC-SHA1",
        "SignatureNonce":  nonce,
        "SignatureVersion":"1.0",
        "TemplateCode":    ALIYUN_TEMPLATE,
        "TemplateParam":   f'{{"code":"{otp}"}}',
        "Timestamp":       ts,
        "Version":         "2017-05-25",
    }
    qs = "&".join(f"{urllib.parse.quote(k,'~')}={urllib.parse.quote(str(v),'~')}"
                  for k, v in sorted(params.items()))
    sts = f"GET&%2F&{urllib.parse.quote(qs,'~')}"
    sig = base64.b64encode(
        hmac.new((ALIYUN_KEY_SEC + "&").encode(), sts.encode(), hashlib.sha1).digest()
    ).decode()
    params["Signature"] = sig
    async with httpx.AsyncClient() as c:
        r = await c.get("https://dysmsapi.aliyuncs.com", params=params, timeout=8)
        code = _json_field(r, "Code")
        if code != "OK":
            raise ProviderError(f"Aliyun SendSms HTTP {r.status_code} code {code}")


async def _twilio(phone: str, otp: str):
    url = f"https://api.twilio.com/2010-04-01/Accounts/{TWILIO_SID}/Messages.json"
    async with httpx.AsyncClient() as c:
        r = await c.post(url,
            auth=(TWILIO_SID, TWILIO_TOKEN),
            data={"From": TWILIO_FROM, "To": phone,
                  "Body": f"【3D Mirror】Your code: {otp}. Valid 5 min."},
            timeout=8)
        if r.status_code not in (200, 201):
            raise ProviderError(f"Twilio HTTP {r.status_code} code {_json_field(r, 'code')}")


def _json_field(r: httpx.Response, name: str):
    """One field of a JSON error response, or None."""
    try:
        body = r.json()
    except ValueError:
        return None
    return body.get(name) if isinstance(body, dict) else None


# ── Email ─────────────────────────────────────────────────────────────────────

async def send_email_otp(email: str) -> str:
    if DEV_MODE:
        _save_otp(email, DEV_OTP)
        return DEV_OTP
    otp = _gen_otp()
    _save_otp(email, otp)
    async with httpx.AsyncClient() as c:
        r = await c.post(
            "https://api.sendgrid.com/v3/mail/send",
            headers={"Authorization": f"Bearer {SENDGRID_KEY}"},
            json={
                "personalizations": [{"to": [{"email": email}]}],
                "from": {"email": EMAIL_FROM, "name": "3D Mirror"},
                "subject": "Your 3D Mirror verification code",
                "content": [{"type": "text/plain",
                              "value": f"Your code is {otp}. Valid for 5 minutes.\n\n— 3D Mirror"}],
            },
            timeout=8)
        if r.status_code not in (200, 202):
            raise ProviderError(f"SendGrid HTTP {r.status_code}")
    return otp


# ── Apple ─────────────────────────────────────────────────────────────────────

async def verify_apple_token(identity_token: str) -> dict:
    async with httpx.AsyncClient() as c:
        r = await c.get("https://appleid.apple.com/auth/keys", timeout=8)
        keys = r.json()["keys"]

    from jwt.algorithms import RSAAlgorithm
    kid = jwt.get_unverified_header(identity_token)["kid"]
    matching = next((k for k in keys if k["kid"] == kid), None)
    if not matching:
        raise ValueError("Apple public key not found")
    public_key = RSAAlgorithm.from_jwk(matching)
    return jwt.decode(
        identity_token, public_key,
        algorithms=["RS256"], audience=APPLE_BUNDLE_ID,
    )


# ── JWT ───────────────────────────────────────────────────────────────────────

def create_jwt(user_id: str) -> str:
    return jwt.encode(
        {"sub": user_id,
         "iat": datetime.now(timezone.utc),
         "exp": datetime.now(timezone.utc) + timedelta(days=JWT_EXPIRE_DAYS)},
        config.settings().jwt_secret, algorithm=JWT_ALGORITHM,
    )

def decode_jwt(token: str) -> dict:
    return jwt.decode(token, config.settings().jwt_secret, algorithms=[JWT_ALGORITHM])
