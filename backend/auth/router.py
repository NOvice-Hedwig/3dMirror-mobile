import logging
import uuid
from typing import Optional

import asyncpg
from fastapi import APIRouter, HTTPException, Depends, Header, Request
from pydantic import BaseModel, Field

import clock
from api_errors import ApiError
from database import Database
from profile_rules import DISPLAY_NAME_MAX, clean_display_name
from auth import rate_limit
from auth.identity import (
    IdentityError, Phone, legacy_phone_digits, normalize_email, normalize_phone,
)
from auth.service import (
    ProviderError, TooManyAttempts, send_sms_otp, send_email_otp, verify_apple_token,
    verify_code, create_jwt, decode_jwt,
)

router = APIRouter()
log = logging.getLogger("auth")

MSG_TOO_MANY = "请求过于频繁，请稍后再试"
MSG_ATTEMPTS = "验证码错误次数过多，请重新获取"


# ── Schemas ───────────────────────────────────────────────────────────────────
# phone/email are plain strings here and normalized in the handlers, so a bad value
# returns 422 with one readable Chinese message instead of Pydantic's error list.

class PhoneSendReq(BaseModel):
    phone: str

class PhoneVerifyReq(BaseModel):
    phone: str
    code:  str = Field(..., min_length=6, max_length=6)

class EmailSendReq(BaseModel):
    email: str

class EmailVerifyReq(BaseModel):
    email: str
    code:  str = Field(..., min_length=6, max_length=6)

class AppleReq(BaseModel):
    identity_token: str
    full_name:      Optional[str] = None

class AuthOut(BaseModel):
    user_id:      str
    token:        str
    is_new_user:  bool


# ── Dependency ────────────────────────────────────────────────────────────────

async def current_user(authorization: str = Header(...)) -> str:
    """The signed-in user's id, for every authenticated route. 401 (the app then signs
    out) when the token is missing, invalid or expired, or its account no longer exists."""
    if not authorization.startswith("Bearer "):
        raise HTTPException(401, "Missing Bearer token")
    try:
        uid = uuid.UUID(decode_jwt(authorization.removeprefix("Bearer "))["sub"])
    except Exception:
        raise HTTPException(401, "Invalid or expired token")
    if not await Database.pool().fetchval("SELECT 1 FROM users WHERE id = $1", uid):
        raise HTTPException(401, "Account no longer exists")
    return str(uid)


# ── Helpers ───────────────────────────────────────────────────────────────────

def _phone(raw: str) -> Phone:
    try:
        return normalize_phone(raw)
    except IdentityError as e:
        raise ApiError(422, e.code, str(e))


def _email(raw: str) -> str:
    try:
        return normalize_email(raw)
    except IdentityError as e:
        raise ApiError(422, e.code, str(e))


def _limit(destination: str, request: Request) -> None:
    try:
        rate_limit.check_and_record(destination, request.client.host if request.client else None)
    except rate_limit.RateLimited as e:
        raise ApiError(429, "rate_limited", MSG_TOO_MANY, headers={"Retry-After": str(e.retry_after_s)})


def _check_code(key: str, code: str) -> None:
    """400 code_invalid for a wrong, expired or missing code; 429 code_attempts_exceeded
    when this wrong try voided the code (auth.service.OTP_MAX_ATTEMPTS)."""
    try:
        ok = verify_code(key, code)
    except TooManyAttempts:
        raise ApiError(429, "code_attempts_exceeded", MSG_ATTEMPTS)
    if not ok:
        raise ApiError(400, "code_invalid", "Invalid or expired code")


def _mask(e164: str) -> str:
    return e164[:4] + "*" * max(0, len(e164) - 6) + e164[-2:]


def _mask_email(email: str) -> str:
    local, _, domain = email.partition("@")
    return f"{local[:2]}***@{domain}"


def _failure(e: Exception) -> str:
    """What to log about a failed provider call: a ProviderError's own message (no
    personal data by construction), otherwise only the exception type."""
    return str(e) if isinstance(e, ProviderError) else type(e).__name__


async def _find_phone_user(pool, phone: Phone) -> Optional[str]:
    """User id for this number, matching E.164 rows and rows stored by older builds.

    A legacy row ("13800138000", "+86 138 0013 8000", …) is rewritten to E.164 on login,
    unless another row already holds the E.164 value: then nothing is rewritten or merged,
    the collision is logged, and the E.164 row wins.
    """
    rows = await pool.fetch(
        "SELECT id, phone FROM users"
        " WHERE phone = $1 OR regexp_replace(phone, '[^0-9]', '', 'g') = ANY($2::text[])"
        " ORDER BY created_at",
        phone.e164, legacy_phone_digits(phone))
    if not rows:
        return None
    exact = [r for r in rows if r["phone"] == phone.e164]
    legacy = [r for r in rows if r["phone"] != phone.e164]
    if exact:
        if legacy:
            log.warning("phone collision %s: E.164 row %s also matches legacy rows %s; not merged",
                        _mask(phone.e164), exact[0]["id"], [str(r["id"]) for r in legacy])
        return str(exact[0]["id"])
    if len(legacy) > 1:
        log.warning("phone collision %s: several legacy rows %s; using the oldest, not rewritten",
                    _mask(phone.e164), [str(r["id"]) for r in legacy])
        return str(legacy[0]["id"])
    uid = str(legacy[0]["id"])
    try:
        await pool.execute(
            "UPDATE users SET phone = $2, updated_at = NOW() WHERE id = $1", uid, phone.e164)
    except asyncpg.UniqueViolationError:   # another row took the E.164 value meanwhile
        log.warning("phone collision %s: could not rewrite legacy row %s to E.164; kept as is",
                    _mask(phone.e164), uid)
    return uid


# ── Phone ─────────────────────────────────────────────────────────────────────

@router.post("/phone/send")
async def phone_send(req: PhoneSendReq, request: Request):
    phone = _phone(req.phone)
    _limit(f"phone:{phone.e164}", request)
    try:
        await send_sms_otp(phone)
    except Exception as e:
        log.error("SMS to %s failed: %s", _mask(phone.e164), _failure(e))
        raise ApiError(500, "sms_send_failed", "SMS could not be sent")
    return {"message": "OTP sent"}


@router.post("/phone/verify", response_model=AuthOut)
async def phone_verify(req: PhoneVerifyReq):
    phone = _phone(req.phone)
    _check_code(phone.e164, req.code)
    pool = Database.pool()
    uid = await _find_phone_user(pool, phone)
    is_new = uid is None
    if is_new:
        uid = str(uuid.uuid4())
        await pool.execute(
            "INSERT INTO users (id, phone, created_at) VALUES ($1,$2,NOW())",
            uid, phone.e164)
    return AuthOut(user_id=uid, token=create_jwt(uid), is_new_user=is_new)


# ── Email ─────────────────────────────────────────────────────────────────────

@router.post("/email/send")
async def email_send(req: EmailSendReq, request: Request):
    email = _email(req.email)
    _limit(f"email:{email}", request)
    try:
        await send_email_otp(email)
    except Exception as e:
        log.error("email to %s failed: %s", _mask_email(email), _failure(e))
        raise ApiError(500, "email_send_failed", "Email could not be sent")
    return {"message": "OTP sent"}


@router.post("/email/verify", response_model=AuthOut)
async def email_verify(req: EmailVerifyReq):
    email = _email(req.email)
    _check_code(email, req.code)
    pool = Database.pool()
    # users.email is CITEXT, so rows stored with uppercase letters by older builds still match.
    row  = await pool.fetchrow("SELECT id FROM users WHERE email=$1", email)
    is_new = row is None
    if is_new:
        uid = str(uuid.uuid4())
        await pool.execute(
            "INSERT INTO users (id, email, created_at) VALUES ($1,$2,NOW())",
            uid, email)
    else:
        uid = str(row["id"])
    return AuthOut(user_id=uid, token=create_jwt(uid), is_new_user=is_new)


# ── Apple ─────────────────────────────────────────────────────────────────────

def _log_apple_email_taken(email: str) -> None:
    log.warning("Apple sign-in: email %s already belongs to another account; "
                "new Apple account created without an email", _mask_email(email))


@router.post("/apple", response_model=AuthOut)
async def apple_sign_in(req: AppleReq):
    try:
        payload = await verify_apple_token(req.identity_token)
    except Exception as e:
        log.warning("Apple sign-in token rejected: %s", type(e).__name__)
        raise ApiError(400, "apple_token_invalid", "Apple sign-in failed")
    apple_id = payload["sub"]
    email    = (payload.get("email") or "").strip().lower() or None
    # Apple sends the name only on the first authorization: use it whenever the account
    # has no name yet (new or existing), never overwrite one. Long names are cut, not refused.
    name = (clean_display_name(req.full_name) or "")[:DISPLAY_NAME_MAX] or None
    pool = Database.pool()
    row  = await pool.fetchrow("SELECT id FROM users WHERE apple_id=$1", apple_id)
    is_new = row is None
    if is_new:
        uid = str(uuid.uuid4())
        # An email that already belongs to another account is not stored and not linked:
        # the Apple account is created without one (decision 2026-12-27).
        if email is not None and await pool.fetchval(
                "SELECT 1 FROM users WHERE email = $1", email):
            _log_apple_email_taken(email)
            email = None
        insert = ("INSERT INTO users (id, apple_id, email, display_name, created_at)"
                  " VALUES ($1,$2,$3,$4,NOW())")
        try:
            await pool.execute(insert, uid, apple_id, email, name)
        except asyncpg.UniqueViolationError as e:
            # The email was taken between the check and the insert.
            if email is None or e.constraint_name != "users_email_key":
                raise
            _log_apple_email_taken(email)
            email = None
            await pool.execute(insert, uid, apple_id, email, name)
    else:
        uid = str(row["id"])
        if name is not None:
            await pool.execute(
                "UPDATE users SET display_name = $2, updated_at = $3"
                " WHERE id = $1 AND display_name IS NULL", uid, name, clock.now_utc())
    return AuthOut(user_id=uid, token=create_jwt(uid), is_new_user=is_new)


# ── Me ────────────────────────────────────────────────────────────────────────

@router.get("/me")
async def me(uid: str = Depends(current_user)):
    pool = Database.pool()
    row  = await pool.fetchrow(
        "SELECT id, phone, email, display_name, created_at FROM users WHERE id=$1", uid)
    if not row:
        raise ApiError(404, "user_not_found", "User not found")
    return dict(row)
