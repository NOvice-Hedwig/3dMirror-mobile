"""
The user's own profile and onboarding state.

Onboarding is per account: the app saves the profile with PATCH /users/me after the
profile steps, then calls POST /users/me/onboarding once the photo step is done
(uploaded or skipped). GET /users/me says whether the account has finished (`onboarded`).
"""

from typing import Literal, Optional
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

import clock
from api_errors import ApiError
from auth.router import current_user
from database import Database
from profile_rules import (
    DISPLAY_NAME_MAX, HEIGHT_MAX_CM, HEIGHT_MIN_CM, MIN_AGE_YEARS, WEIGHT_GT_KG, WEIGHT_LT_KG,
    birth_year_range, clean_display_name,
)

router = APIRouter()

Gender = Literal["female", "male"]
Goal = Literal["lose_fat", "build_muscle", "recomp", "health"]
# The app's supported languages (flutter_app/lib/core/l10n/app_*.arb).
Locale = Literal["zh", "en"]

# Profile fields onboarding needs. Once set they can be changed but not cleared.
REQUIRED_PROFILE = ("gender", "height_cm", "birth_year", "goal", "start_weight_kg")
# locale is NOT NULL in the database.
NOT_CLEARABLE = (*REQUIRED_PROFILE, "locale")

MSG_BIRTH_YEAR = "出生年份需在 {lo}–{hi} 之间（年满 {min_age} 岁）"
MSG_PROFILE_INCOMPLETE = "请先完善性别、身高、出生年份、目标和体重"
MSG_TERMS = "请先同意用户协议和隐私政策"


class ProfilePatch(BaseModel):
    """Fields left out are unchanged. display_name may be cleared with null or ""."""
    model_config = ConfigDict(extra="forbid")

    display_name:    Optional[str]   = None
    gender:          Optional[Gender] = None
    height_cm:       Optional[float] = Field(None, ge=HEIGHT_MIN_CM, le=HEIGHT_MAX_CM)
    birth_year:      Optional[int]   = None
    goal:            Optional[Goal]  = None
    start_weight_kg: Optional[float] = Field(None, gt=WEIGHT_GT_KG, lt=WEIGHT_LT_KG)
    locale:          Optional[Locale] = None

    @field_validator("display_name")
    @classmethod
    def _name(cls, v: Optional[str]) -> Optional[str]:
        name = clean_display_name(v)
        if name is not None and len(name) > DISPLAY_NAME_MAX:
            raise ValueError(f"display_name is longer than {DISPLAY_NAME_MAX} characters")
        return name

    @model_validator(mode="after")
    def _no_clearing_required(self):
        cleared = [f for f in NOT_CLEARABLE if f in self.model_fields_set and getattr(self, f) is None]
        if cleared:
            raise ValueError(f"cannot clear {', '.join(cleared)}")
        if not self.model_fields_set:
            raise ValueError("no fields to update")
        return self


class OnboardingIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    terms_accepted: bool


def _profile_out(row) -> dict:
    def num(v):
        return None if v is None else float(v)
    return {
        "id":                   str(row["id"]),
        "phone":                row["phone"],
        "email":                row["email"],
        "display_name":         row["display_name"],
        "locale":               row["locale"],
        "gender":               row["gender"],
        "height_cm":            num(row["height_cm"]),
        "birth_year":           row["birth_year"],
        "goal":                 row["goal"],
        "start_weight_kg":      num(row["start_weight_kg"]),
        "onboarded":            row["onboarded_at"] is not None,
        "target_avatar_params": row["target_avatar_params"],
        "created_at":           row["created_at"],
    }


async def _fetch_profile(uid: str):
    row = await Database.pool().fetchrow(
        "SELECT id, phone, email, display_name, locale, gender, height_cm, birth_year, goal,"
        "       start_weight_kg, onboarded_at, target_avatar_params, created_at"
        " FROM users WHERE id=$1", uid)
    if not row:
        raise ApiError(404, "user_not_found", "User not found")
    return row


@router.get("/me")
async def get_me(uid: str = Depends(current_user)):
    return _profile_out(await _fetch_profile(uid))


@router.patch("/me")
async def update_me(body: ProfilePatch,
                    uid: str = Depends(current_user),
                    tz: ZoneInfo = Depends(clock.user_timezone)):
    if body.birth_year is not None:
        lo, hi = birth_year_range(clock.local_today(tz).year)
        if not lo <= body.birth_year <= hi:
            raise ApiError(422, "birth_year_out_of_range",
                           MSG_BIRTH_YEAR.format(lo=lo, hi=hi, min_age=MIN_AGE_YEARS))

    updates = {f: getattr(body, f) for f in body.model_fields_set}
    # Column names come from the model's fields, never from the request.
    cols = ", ".join(f"{k}=${i + 2}" for i, k in enumerate(updates))
    await Database.pool().execute(
        f"UPDATE users SET {cols}, updated_at=$1 WHERE id=${len(updates) + 2}",
        clock.now_utc(), *updates.values(), uid)
    return _profile_out(await _fetch_profile(uid))


@router.post("/me/onboarding")
async def complete_onboarding(body: OnboardingIn, uid: str = Depends(current_user)):
    """Marks onboarding finished. The first completion's timestamps are kept on repeats."""
    if not body.terms_accepted:
        raise ApiError(422, "terms_not_accepted", MSG_TERMS)
    row = await _fetch_profile(uid)
    if any(row[f] is None for f in REQUIRED_PROFILE):
        raise ApiError(400, "profile_incomplete", MSG_PROFILE_INCOMPLETE)
    now = clock.now_utc()
    await Database.pool().execute(
        "UPDATE users SET onboarded_at = COALESCE(onboarded_at, $2),"
        "                 terms_accepted_at = COALESCE(terms_accepted_at, $2),"
        "                 updated_at = $2"
        " WHERE id = $1", uid, now)
    return _profile_out(await _fetch_profile(uid))
