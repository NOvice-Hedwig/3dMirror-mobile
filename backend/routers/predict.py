"""
GET /predict: a linear trend of the user's body data, projected N weeks ahead.

How it works (ONBOARDING.md §6 "Prediction"):
- Sessions are grouped by the user's local date (X-Timezone). Each day is one point per
  metric: the mean of that day's values. Several sessions on one day never make a trend.
- Only days in the last WINDOW_DAYS count. A metric needs at least MIN_DAYS distinct days
  spanning at least MIN_SPAN_DAYS; weight is required, body fat and waist are null without it.
- The trend is a least-squares line through the daily points, capped at a realistic
  weekly rate (MAX_WEEKLY_CHANGE).
- Baseline: the mean of the latest logged day (what the user actually recorded), not the
  fitted line. The delta is then exactly "rate x time", so the weekly cap bounds it.
- Horizon: N weeks from *today* in the user's timezone. Days already elapsed since the latest
  logged day are part of the projection.
"""

from dataclasses import dataclass
from datetime import date, timedelta
from typing import Optional
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Header, HTTPException, Query
from pydantic import BaseModel

import clock
from api_errors import ApiError
from auth.service import decode_jwt
from database import Database

router = APIRouter()

# ── Tunable limits ─────────────────────────────────────────────────────────────
WINDOW_DAYS   = 90   # only local days within the last 90 days (today included) count
MIN_DAYS      = 2    # a metric needs at least 2 distinct local days...
MIN_SPAN_DAYS = 7    # ...with the first and last at least 7 days apart
MIN_WEEKS     = 1    # allowed range of ?weeks= (422 outside it)
MAX_WEEKS     = 26
# Largest believable change per week; a steeper trend is capped and flagged trend_capped.
MAX_WEEKLY_CHANGE = {
    "weight_kg":    1.0,   # kg/week: the top of usual safe-loss guidance, generous for gain
    "body_fat_pct": 1.0,   # percentage points/week
    "waist_cm":     1.5,   # cm/week
}
# Predictions stay inside what POST /sessions accepts (schemas.BodyData).
OUTPUT_RANGE = {
    "weight_kg":    (20.0, 300.0),
    "body_fat_pct": (3.0, 70.0),
    "waist_cm":     (40.0, 200.0),
}
# Confidence = CONF_MAX x (half from the number of weight days, saturating at
# CONF_FULL_DAYS; half from their span, saturating at CONF_FULL_SPAN_DAYS),
# multiplied by CONF_CAPPED_FACTOR when any trend was capped or clamped.
CONF_MAX            = 0.95
CONF_FULL_DAYS      = 10
CONF_FULL_SPAN_DAYS = 90
CONF_CAPPED_FACTOR  = 0.5

NOT_ENOUGH_DETAIL = "数据不足，请在相隔至少 7 天的两天记录身体数据"


class PredictedMetrics(BaseModel):
    weeks: int
    predicted_weight_kg: float
    weight_delta_kg: float
    predicted_body_fat_pct: Optional[float]   # null: not enough body-fat data
    body_fat_delta_pct: Optional[float]
    predicted_waist_cm: Optional[float]       # null: not enough waist data
    waist_delta_cm: Optional[float]
    confidence: float
    data_points: int                          # sessions with a weight in the window
    trend_capped: bool                        # a trend hit the weekly cap or output range


class NotEnoughData(Exception):
    pass


@dataclass
class _Trend:
    predicted: float
    delta: float
    capped: bool
    days: int
    span_days: int


def _daily_means(rows, tz: ZoneInfo, key: str, first_day: date, today: date) -> dict[date, float]:
    values: dict[date, list[float]] = {}
    for r in rows:
        v = (r["body_data"] or {}).get(key)
        if v is None:
            continue
        day = r["created_at"].astimezone(tz).date()
        if first_day <= day <= today:
            values.setdefault(day, []).append(float(v))
    return {d: sum(vs) / len(vs) for d, vs in values.items()}


def _trend(daily: dict[date, float], key: str, today: date, weeks: int) -> Optional[_Trend]:
    if len(daily) < MIN_DAYS:
        return None
    days = sorted(daily)
    first, last = days[0], days[-1]
    span = (last - first).days
    if span < MIN_SPAN_DAYS:
        return None

    # Least-squares slope (per day) through the daily means.
    xs = [(d - first).days for d in days]
    ys = [daily[d] for d in days]
    mx, my = sum(xs) / len(xs), sum(ys) / len(ys)
    slope = (sum((x - mx) * (y - my) for x, y in zip(xs, ys))
             / sum((x - mx) ** 2 for x in xs))

    cap = MAX_WEEKLY_CHANGE[key] / 7
    capped = abs(slope) > cap
    slope = max(-cap, min(cap, slope))

    baseline = daily[last]
    horizon = (today - last).days + weeks * 7
    lo, hi = OUTPUT_RANGE[key]
    raw = baseline + slope * horizon
    predicted = max(lo, min(hi, raw))
    capped = capped or predicted != raw
    predicted = round(predicted, 1)
    return _Trend(predicted, round(predicted - baseline, 1), capped, len(days), span)


def predict_metrics(rows, tz: ZoneInfo, weeks: int, today: date) -> PredictedMetrics:
    """Pure core of GET /predict. rows: {created_at (aware), body_data} in any order.
    Raises NotEnoughData when weight has no usable trend."""
    first_day = today - timedelta(days=WINDOW_DAYS - 1)
    trends = {key: _trend(_daily_means(rows, tz, key, first_day, today), key, today, weeks)
              for key in MAX_WEEKLY_CHANGE}
    weight, fat, waist = trends["weight_kg"], trends["body_fat_pct"], trends["waist_cm"]
    if weight is None:
        raise NotEnoughData

    capped = any(t is not None and t.capped for t in trends.values())
    confidence = CONF_MAX * (0.5 * min(weight.days / CONF_FULL_DAYS, 1)
                             + 0.5 * min(weight.span_days / CONF_FULL_SPAN_DAYS, 1))
    if capped:
        confidence *= CONF_CAPPED_FACTOR

    data_points = sum(
        1 for r in rows
        if (r["body_data"] or {}).get("weight_kg") is not None
        and first_day <= r["created_at"].astimezone(tz).date() <= today)

    return PredictedMetrics(
        weeks=weeks,
        predicted_weight_kg=weight.predicted,
        weight_delta_kg=weight.delta,
        predicted_body_fat_pct=fat.predicted if fat else None,
        body_fat_delta_pct=fat.delta if fat else None,
        predicted_waist_cm=waist.predicted if waist else None,
        waist_delta_cm=waist.delta if waist else None,
        confidence=round(confidence, 2),
        data_points=data_points,
        trend_capped=capped,
    )


def _uid(authorization: str) -> str:
    try:
        return decode_jwt(authorization.removeprefix("Bearer "))["sub"]
    except Exception:
        raise HTTPException(401, "Invalid token")


@router.get("", response_model=PredictedMetrics)
async def get_predict(weeks: int = Query(4, ge=MIN_WEEKS, le=MAX_WEEKS),
                      authorization: str = Header(...),
                      tz: ZoneInfo = Depends(clock.user_timezone)):
    uid = _uid(authorization)
    # One extra day covers every timezone offset; predict_metrics filters by local date.
    rows = await Database.pool().fetch(
        """SELECT body_data, created_at FROM sessions
           WHERE user_id = $1 AND created_at >= $2""",
        uid, clock.now_utc() - timedelta(days=WINDOW_DAYS + 1),
    )
    try:
        return predict_metrics(rows, tz, weeks, clock.local_today(tz))
    except NotEnoughData:
        raise ApiError(400, "predict_not_enough_data", NOT_ENOUGH_DETAIL)
