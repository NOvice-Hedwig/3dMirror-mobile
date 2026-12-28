"""
Profile and onboarding endpoints (GET/PATCH /users/me, POST /users/me/onboarding) and the
Apple sign-in name rule, against a real Postgres database.

The app runs in-process (FastAPI TestClient) so the clock can be frozen (the birth-year
range follows the user's local year) and Apple's token check can be replaced.

Skipped unless INTEGRATION_DATABASE_URL points at the disposable 3dmirror_test database:
  INTEGRATION_DATABASE_URL=postgresql://mirror:mirror@localhost:5432/3dmirror_test \
  pytest tests/integration/test_user_profile.py -v
"""

import asyncio
import os
import sys
import uuid
from datetime import datetime, timezone
from zoneinfo import ZoneInfo

import asyncpg
import pytest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

DB_URL = os.getenv("INTEGRATION_DATABASE_URL")
EXPECTED_DB = "3dmirror_test"

pytestmark = pytest.mark.skipif(
    not DB_URL, reason="INTEGRATION_DATABASE_URL not set; needs a disposable Postgres database")

NY = ZoneInfo("America/New_York")
TZ = {"X-Timezone": "America/New_York"}
# 2026-12-31 23:30 in New York is already 2027 in UTC: the local year (2026) must win.
NY_NEW_YEARS_EVE = datetime(2026, 12, 31, 23, 30, tzinfo=NY).astimezone(timezone.utc)

PROFILE = {"gender": "female", "height_cm": 165.5, "birth_year": 1995,
           "goal": "recomp", "start_weight_kg": 60.5}


def db(sql: str, *args):
    async def run():
        conn = await asyncpg.connect(DB_URL)
        try:
            return await conn.fetch(sql, *args)
        finally:
            await conn.close()
    return asyncio.run(run())


@pytest.fixture(scope="module")
def client():
    from fastapi.testclient import TestClient

    assert db("SELECT current_database() AS d")[0]["d"] == EXPECTED_DB, \
        f"refusing to run: INTEGRATION_DATABASE_URL must point at {EXPECTED_DB}"

    with pytest.MonkeyPatch.context() as mp:
        mp.setenv("DATABASE_URL", DB_URL)
        import main
        import auth.service
        mp.setattr(auth.service, "DEV_MODE", True)   # fixed OTP 123456, no SMS/email
        with TestClient(main.app) as c:
            yield c


@pytest.fixture(autouse=True)
def fresh_send_limits(monkeypatch):
    from auth import rate_limit
    rate_limit.reset()
    monkeypatch.setattr(rate_limit, "IP_RULES", [(rate_limit.MINUTE, 1000), (rate_limit.HOUR, 1000)])
    yield
    rate_limit.reset()


@pytest.fixture
def freeze(monkeypatch):
    import clock

    def _freeze(instant: datetime):
        monkeypatch.setattr(clock, "now_utc", lambda: instant)
    return _freeze


@pytest.fixture
def user(client):
    """A new email user per test. Returns (headers, user_id)."""
    email = f"profile-{uuid.uuid4().hex[:12]}@example.com"
    assert client.post("/auth/email/send", json={"email": email}, headers=TZ).status_code == 200
    r = client.post("/auth/email/verify", json={"email": email, "code": "123456"}, headers=TZ)
    assert r.status_code == 200, r.text
    body = r.json()
    return {"Authorization": f"Bearer {body['token']}", **TZ}, body["user_id"]


def row(uid: str):
    return db("SELECT display_name, gender, height_cm, birth_year, goal, start_weight_kg,"
              "       locale, onboarded_at, terms_accepted_at FROM users WHERE id = $1", uuid.UUID(uid))[0]


# ── GET /users/me ─────────────────────────────────────────────────────────────

def test_new_user_profile_is_empty_and_not_onboarded(client, user):
    headers, uid = user
    r = client.get("/users/me", headers=headers)
    assert r.status_code == 200, r.text
    me = r.json()
    assert me["id"] == uid
    for f in ("display_name", "gender", "height_cm", "birth_year", "goal", "start_weight_kg"):
        assert me[f] is None, f
    assert me["onboarded"] is False


def test_get_me_requires_token(client):
    assert client.get("/users/me", headers=TZ).status_code == 422          # header missing
    assert client.get("/users/me", headers={"Authorization": "Bearer x", **TZ}).status_code == 401


# ── PATCH /users/me ───────────────────────────────────────────────────────────

def test_patch_saves_profile_and_returns_it(client, user):
    headers, uid = user
    r = client.patch("/users/me", json={**PROFILE, "display_name": "  Ada  "}, headers=headers)
    assert r.status_code == 200, r.text
    me = r.json()
    assert {k: me[k] for k in PROFILE} == PROFILE
    assert me["display_name"] == "Ada"
    assert me["onboarded"] is False                     # saving the profile doesn't finish onboarding
    stored = row(uid)
    assert float(stored["height_cm"]) == 165.5 and float(stored["start_weight_kg"]) == 60.5
    assert stored["onboarded_at"] is None


def test_patch_changes_only_fields_sent(client, user):
    headers, _ = user
    client.patch("/users/me", json={**PROFILE, "display_name": "Ada"}, headers=headers)
    r = client.patch("/users/me", json={"height_cm": 170}, headers=headers)
    assert r.status_code == 200, r.text
    me = r.json()
    assert me["height_cm"] == 170 and me["gender"] == "female" and me["display_name"] == "Ada"


@pytest.mark.parametrize("value", [None, "", "   "])
def test_patch_clears_display_name(client, user, value):
    headers, uid = user
    client.patch("/users/me", json={"display_name": "Ada"}, headers=headers)
    r = client.patch("/users/me", json={"display_name": value}, headers=headers)
    assert r.status_code == 200, r.text
    assert r.json()["display_name"] is None
    assert row(uid)["display_name"] is None


@pytest.mark.parametrize("body", [
    {},
    {"locale": "fr"}, {"locale": "EN"}, {"locale": "zh_CN"}, {"locale": None},
    {"target_avatar_params": {}},                       # set via PUT /coach/target
    {"gender": "other"},
    {"gender": None},
    {"height_cm": 99.9}, {"height_cm": 250.1},
    {"start_weight_kg": 20}, {"start_weight_kg": 300},
    {"goal": "bulk"},
    {"display_name": "x" * 31},
])
def test_patch_rejects_invalid(client, user, body):
    headers, uid = user
    r = client.patch("/users/me", json=body, headers=headers)
    assert r.status_code == 422, r.text
    assert row(uid)["gender"] is None


@pytest.mark.parametrize("locale", ["en", "zh"])
def test_patch_saves_locale(client, user, locale):
    headers, uid = user
    r = client.patch("/users/me", json={"locale": locale}, headers=headers)
    assert r.status_code == 200, r.text
    assert r.json()["locale"] == locale
    assert row(uid)["locale"] == locale
    assert client.get("/users/me", headers=headers).json()["locale"] == locale


def test_patch_rejects_invalid_locale_without_saving(client, user):
    headers, uid = user
    client.patch("/users/me", json={"locale": "en"}, headers=headers)
    r = client.patch("/users/me", json={"locale": "fr", "gender": "male"}, headers=headers)
    assert r.status_code == 422, r.text
    assert row(uid)["locale"] == "en" and row(uid)["gender"] is None


def test_patch_requires_timezone(client, user):
    headers, _ = user
    no_tz = {k: v for k, v in headers.items() if k != "X-Timezone"}
    assert client.patch("/users/me", json={"gender": "male"}, headers=no_tz).status_code == 422


def test_birth_year_range_uses_local_year(client, user, freeze):
    """At 23:30 on 31 Dec in New York it is 2027 in UTC; the range is still 1926–2008."""
    headers, uid = user
    freeze(NY_NEW_YEARS_EVE)
    for year in (1926, 2008):
        r = client.patch("/users/me", json={"birth_year": year}, headers=headers)
        assert r.status_code == 200, r.text
    for year in (1925, 2009):
        r = client.patch("/users/me", json={"birth_year": year}, headers=headers)
        assert r.status_code == 422, r.text
        assert r.json() == {"code": "birth_year_out_of_range",
                            "detail": "出生年份需在 1926–2008 之间（年满 18 岁）"}
    assert row(uid)["birth_year"] == 2008


# ── POST /users/me/onboarding ─────────────────────────────────────────────────

def test_onboarding_needs_complete_profile(client, user):
    headers, uid = user
    r = client.post("/users/me/onboarding", json={"terms_accepted": True}, headers=headers)
    assert r.status_code == 400, r.text
    assert r.json()["code"] == "profile_incomplete"
    partial = {k: v for k, v in PROFILE.items() if k != "start_weight_kg"}
    client.patch("/users/me", json=partial, headers=headers)
    r = client.post("/users/me/onboarding", json={"terms_accepted": True}, headers=headers)
    assert r.status_code == 400, r.text
    assert row(uid)["onboarded_at"] is None


def test_onboarding_needs_terms(client, user):
    headers, uid = user
    client.patch("/users/me", json=PROFILE, headers=headers)
    r = client.post("/users/me/onboarding", json={"terms_accepted": False}, headers=headers)
    assert r.status_code == 422, r.text
    assert r.json()["code"] == "terms_not_accepted"
    assert client.post("/users/me/onboarding", json={}, headers=headers).status_code == 422
    assert row(uid)["onboarded_at"] is None


def test_onboarding_completes_once_and_keeps_first_timestamps(client, user, freeze):
    headers, uid = user
    client.patch("/users/me", json=PROFILE, headers=headers)
    first = datetime(2026, 12, 6, 15, 0, tzinfo=timezone.utc)
    freeze(first)
    r = client.post("/users/me/onboarding", json={"terms_accepted": True}, headers=headers)
    assert r.status_code == 200, r.text
    assert r.json()["onboarded"] is True
    freeze(datetime(2026, 12, 7, 15, 0, tzinfo=timezone.utc))
    r = client.post("/users/me/onboarding", json={"terms_accepted": True}, headers=headers)
    assert r.status_code == 200, r.text
    stored = row(uid)
    assert stored["onboarded_at"] == first and stored["terms_accepted_at"] == first
    assert client.get("/users/me", headers=headers).json()["onboarded"] is True


def test_onboarding_is_per_account(client, user):
    """Another account (e.g. on the same device) is not onboarded by the first one."""
    headers, _ = user
    client.patch("/users/me", json=PROFILE, headers=headers)
    client.post("/users/me/onboarding", json={"terms_accepted": True}, headers=headers)
    email = f"profile-{uuid.uuid4().hex[:12]}@example.com"
    client.post("/auth/email/send", json={"email": email}, headers=TZ)
    other = client.post("/auth/email/verify", json={"email": email, "code": "123456"}, headers=TZ).json()
    r = client.get("/users/me", headers={"Authorization": f"Bearer {other['token']}", **TZ})
    assert r.json()["onboarded"] is False


# ── Apple sign-in name ────────────────────────────────────────────────────────

@pytest.fixture
def apple(client, monkeypatch):
    """Signs in with a fake Apple token for `sub`. Returns the response JSON."""
    import auth.router

    async def fake_verify(token: str) -> dict:
        return {"sub": token}
    monkeypatch.setattr(auth.router, "verify_apple_token", fake_verify)

    def _sign_in(sub: str, full_name=None):
        body = {"identity_token": sub}
        if full_name is not None:
            body["full_name"] = full_name
        r = client.post("/auth/apple", json=body, headers=TZ)
        assert r.status_code == 200, r.text
        return r.json()
    return _sign_in


def test_apple_new_account_gets_name(apple):
    res = apple(f"apple-{uuid.uuid4().hex}", "  Ada   Lovelace ")
    assert res["is_new_user"] is True
    assert row(res["user_id"])["display_name"] == "Ada Lovelace"


def test_apple_existing_account_without_name_gets_it(apple):
    sub = f"apple-{uuid.uuid4().hex}"
    first = apple(sub)                      # e.g. the name was not shared the first time
    assert row(first["user_id"])["display_name"] is None
    again = apple(sub, "Ada")
    assert again["is_new_user"] is False and again["user_id"] == first["user_id"]
    assert row(first["user_id"])["display_name"] == "Ada"


def test_apple_never_overwrites_a_name(client, apple):
    sub = f"apple-{uuid.uuid4().hex}"
    res = apple(sub, "Ada")
    headers = {"Authorization": f"Bearer {res['token']}", **TZ}
    client.patch("/users/me", json={"display_name": "Mirror fan"}, headers=headers)
    apple(sub, "Ada Lovelace")
    assert row(res["user_id"])["display_name"] == "Mirror fan"


@pytest.mark.parametrize("name", [None, "", "   "])
def test_apple_empty_name_leaves_it_empty(apple, name):
    res = apple(f"apple-{uuid.uuid4().hex}", name)
    assert row(res["user_id"])["display_name"] is None


def test_apple_long_name_is_cut_not_refused(apple):
    res = apple(f"apple-{uuid.uuid4().hex}", "A" * 40)
    assert row(res["user_id"])["display_name"] == "A" * 30


# ── Apple sign-in email (2026-12-27) ──────────────────────────────────────────

def email_of(uid: str):
    return db("SELECT email FROM users WHERE id = $1", uuid.UUID(uid))[0]["email"]


@pytest.fixture
def apple_with_email(client, monkeypatch):
    """Signs in with a fake Apple token whose payload carries `email`."""
    import auth.router

    async def fake_verify(token: str) -> dict:
        sub, _, email = token.partition("|")
        return {"sub": sub, "email": email or None}
    monkeypatch.setattr(auth.router, "verify_apple_token", fake_verify)

    def _sign_in(sub: str, email: str | None):
        r = client.post("/auth/apple", json={"identity_token": f"{sub}|{email or ''}"}, headers=TZ)
        return r
    return _sign_in


def test_apple_email_used_by_another_account_is_not_stored_or_linked(client, apple_with_email, caplog):
    email = f"taken-{uuid.uuid4().hex[:8]}@example.com"
    client.post("/auth/email/send", json={"email": email}, headers=TZ)
    owner = client.post("/auth/email/verify", json={"email": email, "code": "123456"},
                        headers=TZ).json()

    with caplog.at_level("WARNING", logger="auth"):
        r = apple_with_email(f"apple-{uuid.uuid4().hex}", email.upper())
    assert r.status_code == 200, r.text
    res = r.json()
    assert res["is_new_user"] is True and res["user_id"] != owner["user_id"]   # not linked
    assert email_of(res["user_id"]) is None
    assert email_of(owner["user_id"]) == email
    assert any("already belongs to another account" in m and "ta***@example.com" in m
               for m in caplog.messages)
    assert email not in caplog.text and email.upper() not in caplog.text


def test_apple_free_email_is_stored(apple_with_email):
    email = f"free-{uuid.uuid4().hex[:8]}@example.com"
    r = apple_with_email(f"apple-{uuid.uuid4().hex}", email)
    assert r.status_code == 200
    assert email_of(r.json()["user_id"]) == email
