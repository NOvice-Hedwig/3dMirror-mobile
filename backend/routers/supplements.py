"""
The user's supplement plan ("my supplements") and today's checklist.

A plan item is a supplement (a preset's stored Chinese value, e.g. 肌酸, or a custom name)
and the ISO weekdays it is planned on (1 = Monday … 7 = Sunday). There is no time of day:
the app shows today's planned items that have not been logged yet, when the user opens it.

An item is done today when supplement_logs has a row for the user on their local date
(X-Timezone) whose name matches the item's supplement: trimmed, whitespace runs folded,
case ignored (supplement_key). Presets have no case, so they match exactly.
"""

import uuid
from typing import Annotated, Optional
from zoneinfo import ZoneInfo

import asyncpg
from fastapi import APIRouter, Depends, Response
from pydantic import (
    BaseModel, ConfigDict, Field, StrictInt, field_validator, model_validator,
)

import clock
from api_errors import ApiError
from auth.router import current_user
from database import Database

router = APIRouter()

SUPPLEMENT_MAX = 50       # characters, after trimming (also a CHECK in the database, migrations/)
PLAN_ITEMS_MAX = 20       # per user
EVERY_DAY = [1, 2, 3, 4, 5, 6, 7]

MSG_NOT_FOUND = "补剂计划项不存在"
MSG_DUPLICATE = "该补剂已在计划中"
MSG_LIMIT = f"补剂计划最多 {PLAN_ITEMS_MAX} 项"


def clean_supplement(raw: str) -> str:
    """Trimmed, with whitespace runs (incl. newlines) folded to one space."""
    return " ".join(raw.split())


def supplement_key(name: str) -> str:
    """What two names are compared by: cleaned and case-folded."""
    return clean_supplement(name).casefold()


def _check_supplement(v: Optional[str]) -> Optional[str]:
    if v is None:
        return None
    name = clean_supplement(v)
    if not name:
        raise ValueError("supplement is empty")
    if len(name) > SUPPLEMENT_MAX:
        raise ValueError(f"supplement is longer than {SUPPLEMENT_MAX} characters")
    return name


def _check_days(v: Optional[list[int]]) -> Optional[list[int]]:
    """Sorted and de-duplicated; at least one day."""
    if v is None:
        return None
    if not v:
        raise ValueError("days_of_week needs at least one day")
    return sorted(set(v))


Weekday = Annotated[StrictInt, Field(ge=1, le=7)]


class PlanItemIn(BaseModel):
    model_config = ConfigDict(extra="forbid")

    supplement: str
    days_of_week: list[Weekday] = Field(default_factory=lambda: list(EVERY_DAY))

    @field_validator("supplement")
    @classmethod
    def _supplement(cls, v: str) -> str:
        return _check_supplement(v)

    @field_validator("days_of_week")
    @classmethod
    def _days(cls, v: list[int]) -> list[int]:
        return _check_days(v)


class PlanItemPatch(BaseModel):
    """Fields left out are unchanged; neither can be cleared."""
    model_config = ConfigDict(extra="forbid")

    supplement: Optional[str] = None
    days_of_week: Optional[list[Weekday]] = None

    @field_validator("supplement")
    @classmethod
    def _supplement(cls, v: Optional[str]) -> Optional[str]:
        return _check_supplement(v)

    @field_validator("days_of_week")
    @classmethod
    def _days(cls, v: Optional[list[int]]) -> Optional[list[int]]:
        return _check_days(v)

    @model_validator(mode="after")
    def _not_empty(self):
        if not self.model_fields_set:
            raise ValueError("no fields to update")
        cleared = sorted(f for f in self.model_fields_set if getattr(self, f) is None)
        if cleared:
            raise ValueError(f"cannot clear {', '.join(cleared)}")
        return self


def _item_out(row) -> dict:
    return {
        "id":           str(row["id"]),
        "supplement":   row["supplement"],
        "days_of_week": list(row["days_of_week"]),
        "created_at":   row["created_at"],
    }


_COLS = "id, supplement, days_of_week, created_at"


@router.get("/plan")
async def get_plan(uid: str = Depends(current_user)):
    rows = await Database.pool().fetch(
        f"SELECT {_COLS} FROM supplement_plan_items WHERE user_id=$1 ORDER BY created_at, id",
        uid)
    return [_item_out(r) for r in rows]


@router.post("/plan", status_code=201)
async def add_plan_item(body: PlanItemIn, uid: str = Depends(current_user)):
    pool = Database.pool()
    count = await pool.fetchval(
        "SELECT count(*) FROM supplement_plan_items WHERE user_id=$1", uid)
    if count >= PLAN_ITEMS_MAX:
        raise ApiError(409, "supplement_plan_limit", MSG_LIMIT)
    try:
        row = await pool.fetchrow(
            "INSERT INTO supplement_plan_items (id, user_id, supplement, days_of_week, created_at)"
            f" VALUES ($1,$2,$3,$4,$5) RETURNING {_COLS}",
            str(uuid.uuid4()), uid, body.supplement, body.days_of_week, clock.now_utc())
    except asyncpg.UniqueViolationError:
        raise ApiError(409, "supplement_plan_duplicate", MSG_DUPLICATE)
    return _item_out(row)


@router.patch("/plan/{item_id}")
async def update_plan_item(item_id: uuid.UUID, body: PlanItemPatch,
                           uid: str = Depends(current_user)):
    updates = {f: getattr(body, f) for f in body.model_fields_set}
    # Column names come from the model's fields, never from the request.
    cols = ", ".join(f"{k}=${i + 3}" for i, k in enumerate(updates))
    try:
        row = await Database.pool().fetchrow(
            f"UPDATE supplement_plan_items SET {cols} WHERE id=$1 AND user_id=$2"
            f" RETURNING {_COLS}",
            item_id, uid, *updates.values())
    except asyncpg.UniqueViolationError:
        raise ApiError(409, "supplement_plan_duplicate", MSG_DUPLICATE)
    if row is None:
        raise ApiError(404, "supplement_plan_not_found", MSG_NOT_FOUND)
    return _item_out(row)


@router.delete("/plan/{item_id}", status_code=204)
async def delete_plan_item(item_id: uuid.UUID, uid: str = Depends(current_user)):
    deleted = await Database.pool().fetchval(
        "DELETE FROM supplement_plan_items WHERE id=$1 AND user_id=$2 RETURNING id",
        item_id, uid)
    if deleted is None:
        raise ApiError(404, "supplement_plan_not_found", MSG_NOT_FOUND)
    return Response(status_code=204)


@router.get("/today")
async def today(uid: str = Depends(current_user),
                tz: ZoneInfo = Depends(clock.user_timezone)):
    """Today's planned items (by the user's local weekday), each with whether it is logged."""
    pool = Database.pool()
    day = clock.local_today(tz)
    items = await pool.fetch(
        "SELECT id, supplement FROM supplement_plan_items"
        " WHERE user_id=$1 AND $2::SMALLINT = ANY(days_of_week) ORDER BY created_at, id",
        uid, day.isoweekday())
    # logged_at is a UTC instant; convert it to the user's local date before comparing.
    logs = await pool.fetch(
        "SELECT name FROM supplement_logs"
        " WHERE user_id=$1 AND (logged_at AT TIME ZONE $2)::date = $3",
        uid, tz.key, day)
    logged = {supplement_key(r["name"]) for r in logs}
    return {
        "date": day.isoformat(),
        "items": [{"id": str(r["id"]), "supplement": r["supplement"],
                   "done": supplement_key(r["supplement"]) in logged}
                  for r in items],
    }
