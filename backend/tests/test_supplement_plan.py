"""Supplement plan rules and request models (routers/supplements.py), without a database."""

import os
import sys

import pytest
from pydantic import ValidationError

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from routers.supplements import (  # noqa: E402
    EVERY_DAY, PLAN_ITEMS_MAX, SUPPLEMENT_MAX, PlanItemIn, PlanItemPatch, clean_supplement,
    supplement_key,
)


def test_limits():
    assert PLAN_ITEMS_MAX == 20
    assert SUPPLEMENT_MAX == 50
    assert EVERY_DAY == [1, 2, 3, 4, 5, 6, 7]


@pytest.mark.parametrize("raw, expected", [
    ("肌酸", "肌酸"),
    ("  Glutamine XL ", "Glutamine XL"),
    ("Glutamine\n\t  XL", "Glutamine XL"),
    ("   ", ""),
])
def test_clean_supplement(raw, expected):
    assert clean_supplement(raw) == expected


@pytest.mark.parametrize("a, b", [
    ("Glutamine XL", "glutamine  xl "),
    ("ÖMEGA 3", "ömega 3"),
    ("Straße", "STRASSE"),         # casefold, not lower
    ("肌酸", " 肌酸 "),
])
def test_supplement_key_matches(a, b):
    assert supplement_key(a) == supplement_key(b)


@pytest.mark.parametrize("a, b", [
    ("Creatine", "肌酸"),           # no label mapping at match time
    ("Glutamine XL", "GlutamineXL"),
    ("维生素D", "维生素C"),
])
def test_supplement_key_differs(a, b):
    assert supplement_key(a) != supplement_key(b)


# ── POST body ────────────────────────────────────────────────────────────────

def test_in_defaults_to_every_day():
    assert PlanItemIn(supplement="肌酸").days_of_week == EVERY_DAY


def test_in_cleans_name_and_sorts_days():
    item = PlanItemIn(supplement="  Glutamine   XL ", days_of_week=[7, 1, 3, 1])
    assert item.supplement == "Glutamine XL"
    assert item.days_of_week == [1, 3, 7]


def test_in_name_length_boundary():
    assert PlanItemIn(supplement="a" * SUPPLEMENT_MAX).supplement == "a" * SUPPLEMENT_MAX
    # Surrounding spaces don't count.
    assert PlanItemIn(supplement=f"  {'a' * SUPPLEMENT_MAX}  ").supplement == "a" * SUPPLEMENT_MAX
    with pytest.raises(ValidationError):
        PlanItemIn(supplement="a" * (SUPPLEMENT_MAX + 1))


@pytest.mark.parametrize("body", [
    {"supplement": ""},
    {"supplement": "   "},
    {"supplement": None},
    {"supplement": 5},
    {},
    {"supplement": "肌酸", "days_of_week": []},
    {"supplement": "肌酸", "days_of_week": [0]},
    {"supplement": "肌酸", "days_of_week": [8]},
    {"supplement": "肌酸", "days_of_week": [-1]},
    {"supplement": "肌酸", "days_of_week": ["1"]},
    {"supplement": "肌酸", "days_of_week": [1.0]},
    {"supplement": "肌酸", "days_of_week": [True]},
    {"supplement": "肌酸", "days_of_week": None},
    {"supplement": "肌酸", "time": "08:00"},           # unknown fields are rejected
    {"supplement": "肌酸", "enabled": True},
])
def test_in_rejects(body):
    with pytest.raises(ValidationError):
        PlanItemIn.model_validate(body)


# ── PATCH body ───────────────────────────────────────────────────────────────

def test_patch_only_fields_sent():
    p = PlanItemPatch.model_validate({"days_of_week": [5, 3]})
    assert p.model_fields_set == {"days_of_week"}
    assert p.days_of_week == [3, 5]
    p = PlanItemPatch.model_validate({"supplement": " fish  oil "})
    assert p.model_fields_set == {"supplement"}
    assert p.supplement == "fish oil"


@pytest.mark.parametrize("body", [
    {},
    {"supplement": None},
    {"days_of_week": None},
    {"supplement": "  "},
    {"days_of_week": []},
    {"days_of_week": [0, 1]},
    {"supplement": "a" * (SUPPLEMENT_MAX + 1)},
    {"supplement": "肌酸", "user_id": "someone-else"},
])
def test_patch_rejects(body):
    with pytest.raises(ValidationError):
        PlanItemPatch.model_validate(body)
