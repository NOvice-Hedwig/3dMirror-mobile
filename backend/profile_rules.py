"""
Profile value rules, shared by PATCH /users/me (routers/users.py) and Apple sign-in.
"""

from typing import Optional

# Product/legal decision: the app collects body photos and health data, so users must be
# adults. Change it here and in the app's onboarding age picker
# (flutter_app/lib/core/constants/profile_rules.dart, kMinAgeYears).
MIN_AGE_YEARS = 18
MAX_AGE_YEARS = 100

HEIGHT_MIN_CM = 100
HEIGHT_MAX_CM = 250
# Same range as a session's weight (schemas.BodyDataIn).
WEIGHT_GT_KG = 20
WEIGHT_LT_KG = 300
DISPLAY_NAME_MAX = 30


def clean_display_name(raw: Optional[str]) -> Optional[str]:
    """Trimmed name with whitespace runs (incl. newlines) folded to one space; None if empty."""
    if raw is None:
        return None
    return " ".join(raw.split()) or None


def birth_year_range(today_year: int) -> tuple[int, int]:
    """Inclusive (oldest, youngest) birth year allowed in the user's current local year."""
    return today_year - MAX_AGE_YEARS, today_year - MIN_AGE_YEARS
