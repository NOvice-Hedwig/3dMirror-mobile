"""predict_metrics: local-day grouping, data requirements, weekly caps, baseline and horizon
(ONBOARDING §6 "Prediction", §8.2 #18)."""

from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

import pytest

# main first: see test_coach_cards.py (DEV_MODE import order, ONBOARDING §8.2 #5).
import main  # noqa: F401
from routers.predict import (MAX_WEEKLY_CHANGE, MIN_SPAN_DAYS, OUTPUT_RANGE, WINDOW_DAYS,
                             NotEnoughData, PredictedMetrics, predict_metrics)

NY = ZoneInfo("America/New_York")
TODAY = date(2026, 11, 16)


def at(day: date, hour: int = 8, minute: int = 0) -> datetime:
    """A New York wall-clock time as an aware UTC instant, like sessions.created_at."""
    return datetime.combine(day, time(hour, minute), NY).astimezone(timezone.utc)


def row(days_ago: int, weight=None, fat=None, waist=None, hour: int = 8, minute: int = 0):
    body = {k: v for k, v in (("weight_kg", weight), ("body_fat_pct", fat),
                              ("waist_cm", waist)) if v is not None}
    return {"created_at": at(TODAY - timedelta(days=days_ago), hour, minute), "body_data": body}


def predict(rows, weeks=4, today=TODAY):
    return predict_metrics(rows, NY, weeks, today)


# ── Not enough data ──────────────────────────────────────────────────────────

def test_same_day_example_from_the_emulator_is_not_enough_data():
    # §8.2 #18: 65.3 → 63.5 kg on one day used to predict 13.1 kg in 4 weeks.
    with pytest.raises(NotEnoughData):
        predict([row(0, 63.5, hour=20), row(0, 65.3, hour=8)])


@pytest.mark.parametrize("rows", [
    [],
    [row(0, 60.0)],
    [row(0, 60.0), row(0, 61.0), row(0, 59.0)],              # many sessions, one day
    [row(0, 60.0), row(MIN_SPAN_DAYS - 1, 61.0)],            # span 6 days
    [row(0, 60.0), row(3, 60.5), row(6, 61.0)],              # 3 days, still under 7
    [row(0, fat=22.0), row(10, fat=23.0)],                   # no weight at all
    [row(WINDOW_DAYS, 60.0), row(WINDOW_DAYS + 10, 61.0)],   # all older than the window
    [row(0, 60.0), row(WINDOW_DAYS + 5, 70.0)],              # one day in the window
])
def test_not_enough_data(rows):
    with pytest.raises(NotEnoughData):
        predict(rows)


def test_exactly_min_span_is_enough():
    m = predict([row(0, 60.0), row(MIN_SPAN_DAYS, 60.5)])
    assert m.predicted_weight_kg == 58.0      # -0.5 kg/week x 4 weeks


def test_window_edge():
    # The oldest day in the window is today - (WINDOW_DAYS - 1).
    assert predict([row(0, 60.0), row(WINDOW_DAYS - 1, 60.0)]).weight_delta_kg == 0.0
    with pytest.raises(NotEnoughData):
        predict([row(0, 60.0), row(WINDOW_DAYS, 60.0)])


# ── Local days ───────────────────────────────────────────────────────────────

def test_sessions_on_one_local_day_across_utc_midnight_are_one_day():
    # 19:00 and 23:30 New York are 23:00 and 03:30 (next day) UTC: one local day.
    with pytest.raises(NotEnoughData):
        predict([row(0, 60.0, hour=19), row(0, 61.0, hour=23, minute=30)])


def test_same_day_sessions_are_averaged_into_one_point():
    # Day -7: 61 and 63 average to 62; day 0: 61. That's -1 kg/week.
    m = predict([row(0, 61.0), row(7, 61.0, hour=7), row(7, 63.0, hour=21)], weeks=1)
    assert (m.predicted_weight_kg, m.weight_delta_kg) == (60.0, -1.0)
    assert m.data_points == 3


def test_utc_day_boundary_uses_the_user_timezone():
    # 23:30 NY on day -7 is already day -6 in UTC: 6 UTC days, but 7 local days.
    m = predict([row(0, 60.0, hour=8), row(7, 60.7, hour=23, minute=30)])
    assert m.weight_delta_kg == -2.8


# ── Model, baseline, horizon ─────────────────────────────────────────────────

def test_least_squares_dampens_an_outlier_at_either_end():
    # Weekly 70.0 for 4 weeks plus one outlier; weeks=1 makes the delta the weekly rate.
    # Oldest 73.0: endpoints alone give -0.75 kg/week, the fit -0.6.
    oldest = [row(28, 73.0)] + [row(d, 70.0) for d in (21, 14, 7, 0)]
    assert predict(oldest, weeks=1).weight_delta_kg == -0.6
    # Newest 68.0: endpoints -0.5 kg/week, the fit -0.4. (The baseline is still 68.0.)
    newest = [row(d, 70.0) for d in (28, 21, 14, 7)] + [row(0, 68.0)]
    m = predict(newest, weeks=1)
    assert (m.weight_delta_kg, m.predicted_weight_kg) == (-0.4, 67.6)


def test_baseline_is_the_latest_day_mean_and_horizon_counts_from_today():
    # Latest data is 20 days old: 60.0 on day -20, 60.5 on day -27 (-0.5 kg/week).
    # Horizon = 20 elapsed days + 4 weeks = 48 days → 60.0 - 0.5/7 x 48 = 56.57.
    m = predict([row(20, 60.0), row(27, 60.5)])
    assert m.predicted_weight_kg == 56.6
    assert m.weight_delta_kg == -3.4      # against 60.0, the latest logged day


def test_flat_trend_predicts_the_latest_value():
    m = predict([row(0, 60.0, 22.0, 70.0), row(10, 60.0, 22.0, 70.0)])
    assert (m.weight_delta_kg, m.body_fat_delta_pct, m.waist_delta_cm) == (0.0, 0.0, 0.0)
    assert m.trend_capped is False


# ── Caps and output ranges ───────────────────────────────────────────────────

@pytest.mark.parametrize("key,old,new", [
    ("weight_kg", 70.0, 60.0), ("body_fat_pct", 30.0, 20.0), ("waist_cm", 90.0, 70.0)])
def test_weekly_cap(key, old, new):
    base = {"weight_kg": 60.0}
    rows = [{"created_at": at(TODAY - timedelta(days=7)), "body_data": {**base, key: old}},
            {"created_at": at(TODAY), "body_data": {**base, key: new}}]
    m = predict(rows, weeks=4).model_dump()
    delta = {"weight_kg": "weight_delta_kg", "body_fat_pct": "body_fat_delta_pct",
             "waist_cm": "waist_delta_cm"}[key]
    assert m[delta] == -MAX_WEEKLY_CHANGE[key] * 4
    assert m["trend_capped"] is True


def test_gain_is_capped_too():
    m = predict([row(0, 66.0), row(7, 60.0)], weeks=2)
    assert (m.weight_delta_kg, m.trend_capped) == (2.0, True)


def test_cap_lowers_confidence():
    uncapped = predict([row(0, 60.0), row(7, 60.5)])
    capped = predict([row(0, 60.0), row(7, 65.0)])
    assert capped.trend_capped and not uncapped.trend_capped
    assert uncapped.confidence == round(0.95 * (0.5 * 2 / 10 + 0.5 * 7 / 90), 2)
    assert capped.confidence == round(0.95 * (0.5 * 2 / 10 + 0.5 * 7 / 90) * 0.5, 2)


def test_output_is_clamped_to_the_input_range():
    lo = OUTPUT_RANGE["body_fat_pct"][0]
    m = predict([row(0, 60.0, fat=3.5), row(7, 60.0, fat=4.0)], weeks=26)
    assert m.predicted_body_fat_pct == lo
    assert m.trend_capped is True


def test_never_negative_at_any_horizon():
    rows = [row(0, 21.0), row(7, 22.0)]
    for weeks in (1, 4, 12, 26):
        assert predict(rows, weeks=weeks).predicted_weight_kg >= OUTPUT_RANGE["weight_kg"][0]


# ── Missing metrics ──────────────────────────────────────────────────────────

def test_missing_body_fat_and_waist_are_null_not_defaults():
    # Body fat only on one day, waist never: no made-up 20 % / 75 cm.
    m = predict([row(0, 60.0), row(10, 60.5, fat=25.0)])
    assert m.predicted_body_fat_pct is None and m.body_fat_delta_pct is None
    assert m.predicted_waist_cm is None and m.waist_delta_cm is None
    assert m.predicted_weight_kg is not None


def test_metrics_use_their_own_days():
    # Waist on days -14 and 0, weight on days -7 and 0: both have a trend.
    m = predict([row(0, 60.0, waist=70.0), row(7, 60.5), row(14, waist=71.0)])
    assert m.waist_delta_cm == -2.0      # -0.5 cm/week x 4
    assert m.weight_delta_kg == -2.0


# ── Confidence ───────────────────────────────────────────────────────────────

def test_confidence_grows_with_days_and_span():
    few = predict([row(0, 60.0), row(7, 60.2)]).confidence
    many = predict([row(d, 60.0 + d * 0.01) for d in range(0, 90, 9)]).confidence
    assert 0 < few < many <= 0.95
    assert few == round(0.95 * (0.5 * 2 / 10 + 0.5 * 7 / 90), 2)


def test_response_shape():
    j = predict([row(0, 60.0), row(7, 60.2)]).model_dump(mode="json")
    assert set(j) == {"weeks", "predicted_weight_kg", "weight_delta_kg",
                      "predicted_body_fat_pct", "body_fat_delta_pct", "predicted_waist_cm",
                      "waist_delta_cm", "confidence", "data_points", "trend_capped"}
    assert PredictedMetrics.model_fields["predicted_weight_kg"].annotation is float
