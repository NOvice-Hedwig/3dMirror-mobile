"""Profile value rules and the PATCH /users/me request model, without a database."""

import os
import sys

import pytest
from pydantic import ValidationError

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from profile_rules import (  # noqa: E402
    DISPLAY_NAME_MAX, MAX_AGE_YEARS, MIN_AGE_YEARS, birth_year_range, clean_display_name,
)
from routers.users import ProfilePatch  # noqa: E402


# ── constants and helpers ─────────────────────────────────────────────────────

def test_min_age_is_adult():
    assert MIN_AGE_YEARS == 18


def test_birth_year_range_is_inclusive_from_local_year():
    assert birth_year_range(2026) == (2026 - MAX_AGE_YEARS, 2026 - MIN_AGE_YEARS) == (1926, 2008)


@pytest.mark.parametrize("raw, expected", [
    (None, None),
    ("", None),
    ("   ", None),
    ("\n\t", None),
    ("  Ada  ", "Ada"),
    ("Ada\nLovelace", "Ada Lovelace"),
    ("Ada    Lovelace", "Ada Lovelace"),
    ("小  明", "小 明"),
])
def test_clean_display_name(raw, expected):
    assert clean_display_name(raw) == expected


# ── ProfilePatch ──────────────────────────────────────────────────────────────

def test_patch_keeps_only_fields_sent():
    p = ProfilePatch(gender="male")
    assert p.model_fields_set == {"gender"}


def test_patch_empty_body_is_rejected():
    with pytest.raises(ValidationError, match="no fields to update"):
        ProfilePatch()


@pytest.mark.parametrize("field", ["target_avatar_params", "onboarded_at", "phone"])
def test_patch_unknown_field_is_rejected(field):
    with pytest.raises(ValidationError):
        ProfilePatch(gender="male", **{field: {}})


@pytest.mark.parametrize("locale", ["zh", "en"])
def test_patch_accepts_supported_locales(locale):
    assert ProfilePatch(locale=locale).locale == locale


@pytest.mark.parametrize("locale", ["fr", "EN", "zh_CN", "zh-Hans", "", 1])
def test_patch_rejects_other_locales(locale):
    with pytest.raises(ValidationError):
        ProfilePatch(locale=locale)


def test_patch_cannot_clear_locale():
    with pytest.raises(ValidationError, match="cannot clear locale"):
        ProfilePatch(locale=None)


@pytest.mark.parametrize("field", ["gender", "height_cm", "birth_year", "goal", "start_weight_kg"])
def test_patch_cannot_clear_required_profile_fields(field):
    with pytest.raises(ValidationError, match=f"cannot clear {field}"):
        ProfilePatch(**{field: None})


@pytest.mark.parametrize("raw", [None, "", "   "])
def test_patch_display_name_can_be_cleared(raw):
    p = ProfilePatch(display_name=raw)
    assert p.display_name is None
    assert "display_name" in p.model_fields_set


def test_patch_display_name_is_trimmed_and_limited():
    assert ProfilePatch(display_name="  Ada  ").display_name == "Ada"
    assert ProfilePatch(display_name="x" * DISPLAY_NAME_MAX).display_name == "x" * DISPLAY_NAME_MAX
    with pytest.raises(ValidationError):
        ProfilePatch(display_name="x" * (DISPLAY_NAME_MAX + 1))
    # the limit applies after trimming
    assert ProfilePatch(display_name=" " + "x" * DISPLAY_NAME_MAX + " ").display_name \
        == "x" * DISPLAY_NAME_MAX


@pytest.mark.parametrize("value, ok", [(99.9, False), (100, True), (250, True), (250.1, False)])
def test_patch_height_range(value, ok):
    if ok:
        assert ProfilePatch(height_cm=value).height_cm == value
    else:
        with pytest.raises(ValidationError):
            ProfilePatch(height_cm=value)


@pytest.mark.parametrize("value, ok", [(20, False), (20.1, True), (299.9, True), (300, False)])
def test_patch_start_weight_matches_session_range(value, ok):
    if ok:
        assert ProfilePatch(start_weight_kg=value).start_weight_kg == value
    else:
        with pytest.raises(ValidationError):
            ProfilePatch(start_weight_kg=value)


@pytest.mark.parametrize("field, bad", [("gender", "other"), ("gender", "Male"),
                                        ("goal", "bulk"), ("goal", "")])
def test_patch_enums(field, bad):
    with pytest.raises(ValidationError):
        ProfilePatch(**{field: bad})


def test_patch_all_goals_and_genders_accepted():
    for g in ("lose_fat", "build_muscle", "recomp", "health"):
        assert ProfilePatch(goal=g).goal == g
    for g in ("female", "male"):
        assert ProfilePatch(gender=g).gender == g
