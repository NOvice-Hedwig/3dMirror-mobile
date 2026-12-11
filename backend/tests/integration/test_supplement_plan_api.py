"""
Supplement plan endpoints (/supplements/plan, /supplements/today) and the supplement_logs
schema change, against a real Postgres database.

The app runs in-process (FastAPI TestClient) so clock.now_utc() can be frozen: at 23:30 in
New York the UTC date is already tomorrow, and "today" (the weekday and which logs count)
must follow the local date.

Skipped unless INTEGRATION_DATABASE_URL points at the disposable 3dmirror_test database:
  INTEGRATION_DATABASE_URL=postgresql://mirror:mirror@localhost:5432/3dmirror_test \
  pytest tests/integration/test_supplement_plan_api.py -v
"""

import asyncio
import os
import sys
import uuid
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlsplit, urlunsplit
from zoneinfo import ZoneInfo

import asyncpg
import pytest

BACKEND = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(BACKEND))

DB_URL = os.getenv("INTEGRATION_DATABASE_URL")
EXPECTED_DB = "3dmirror_test"

pytestmark = pytest.mark.skipif(
    not DB_URL, reason="INTEGRATION_DATABASE_URL not set; needs a disposable Postgres database")

NY = ZoneInfo("America/New_York")
TZ = {"X-Timezone": "America/New_York"}
UTC = timezone.utc

# Monday 2026-10-12 23:30 in New York == Tuesday 2026-10-13 03:30 UTC.
MON_LATE_NIGHT = datetime(2026, 10, 12, 23, 30, tzinfo=NY).astimezone(UTC)
# Sunday 2026-10-11 23:30 in New York == Monday 2026-10-12 03:30 UTC: the UTC date is
# Monday, but for the user it was still Sunday.
SUN_LATE_NIGHT = datetime(2026, 10, 11, 23, 30, tzinfo=NY).astimezone(UTC)
# Monday 2026-10-12 00:10 in New York == 04:10 UTC.
MON_EARLY = datetime(2026, 10, 12, 0, 10, tzinfo=NY).astimezone(UTC)


def db(sql: str, *args, url: str | None = None):
    async def run():
        conn = await asyncpg.connect(url or DB_URL)
        try:
            return await conn.fetch(sql, *args)
        finally:
            await conn.close()
    return asyncio.run(run())


def db_exec(sql: str, url: str):
    async def run():
        conn = await asyncpg.connect(url)
        try:
            await conn.execute(sql)
        finally:
            await conn.close()
    asyncio.run(run())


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
        assert instant.tzinfo is not None
        monkeypatch.setattr(clock, "now_utc", lambda: instant)
    return _freeze


def _login(client) -> dict:
    email = f"sp-{uuid.uuid4().hex[:12]}@example.com"
    assert client.post("/auth/email/send", json={"email": email}, headers=TZ).status_code == 200
    r = client.post("/auth/email/verify", json={"email": email, "code": "123456"}, headers=TZ)
    assert r.status_code == 200, r.text
    return {"Authorization": f"Bearer {r.json()['token']}", **TZ}


@pytest.fixture
def user(client):
    return _login(client)


@pytest.fixture
def other_user(client):
    return _login(client)


def add(client, headers, supplement, days=None):
    body = {"supplement": supplement}
    if days is not None:
        body["days_of_week"] = days
    return client.post("/supplements/plan", json=body, headers=headers)


def log(client, headers, *names):
    r = client.post("/logs/supplements", json=[{"name": n} for n in names], headers=headers)
    assert r.status_code == 201, r.text


def today(client, headers):
    r = client.get("/supplements/today", headers=headers)
    assert r.status_code == 200, r.text
    return r.json()


def done_by_name(client, headers) -> dict[str, bool]:
    """Items added under one frozen instant share created_at, so compare by name, not order."""
    return {i["supplement"]: i["done"] for i in today(client, headers)["items"]}


# ── plan CRUD ────────────────────────────────────────────────────────────────

def test_empty_plan(client, user):
    r = client.get("/supplements/plan", headers=user)
    assert r.status_code == 200
    assert r.json() == []


def test_add_defaults_to_every_day_and_cleans_name(client, user):
    r = add(client, user, "  Glutamine   XL ")
    assert r.status_code == 201, r.text
    item = r.json()
    assert item["supplement"] == "Glutamine XL"
    assert item["days_of_week"] == [1, 2, 3, 4, 5, 6, 7]
    assert set(item) == {"id", "supplement", "days_of_week", "created_at"}
    assert client.get("/supplements/plan", headers=user).json() == [item]


def test_plan_is_listed_in_order_added(client, user, freeze):
    freeze(MON_EARLY)
    add(client, user, "鱼油")
    freeze(MON_LATE_NIGHT)
    add(client, user, "肌酸", [7, 1, 1])
    plan = client.get("/supplements/plan", headers=user).json()
    assert [(p["supplement"], p["days_of_week"]) for p in plan] == [
        ("鱼油", [1, 2, 3, 4, 5, 6, 7]), ("肌酸", [1, 7])]
    # created_at comes from the frozen clock, not the database's now().
    assert datetime.fromisoformat(plan[1]["created_at"]) == MON_LATE_NIGHT


@pytest.mark.parametrize("existing, again", [
    ("肌酸", "肌酸"),
    ("Glutamine XL", "glutamine xl"),
    ("Glutamine XL", "  GLUTAMINE   XL "),
])
def test_duplicate_is_409(client, user, existing, again):
    assert add(client, user, existing).status_code == 201
    r = add(client, user, again)
    assert r.status_code == 409, r.text
    assert r.json()["code"] == "supplement_plan_duplicate"
    assert len(client.get("/supplements/plan", headers=user).json()) == 1


def test_same_supplement_for_two_users(client, user, other_user):
    assert add(client, user, "肌酸").status_code == 201
    assert add(client, other_user, "肌酸").status_code == 201


def test_limit_is_20(client, user):
    for i in range(20):
        assert add(client, user, f"S{i}").status_code == 201
    r = add(client, user, "one too many")
    assert r.status_code == 409, r.text
    assert r.json()["code"] == "supplement_plan_limit"
    assert len(client.get("/supplements/plan", headers=user).json()) == 20
    # Deleting one makes room again.
    first = client.get("/supplements/plan", headers=user).json()[0]["id"]
    assert client.delete(f"/supplements/plan/{first}", headers=user).status_code == 204
    assert add(client, user, "one too many").status_code == 201


@pytest.mark.parametrize("body", [
    {"supplement": ""},
    {"supplement": "   "},
    {"supplement": "a" * 51},
    {"supplement": "肌酸", "days_of_week": []},
    {"supplement": "肌酸", "days_of_week": [0]},
    {"supplement": "肌酸", "days_of_week": [8]},
    {"supplement": "肌酸", "reminder_time": "08:00"},
])
def test_add_invalid_is_422_and_saves_nothing(client, user, body):
    r = client.post("/supplements/plan", json=body, headers=user)
    assert r.status_code == 422, r.text
    assert client.get("/supplements/plan", headers=user).json() == []


def test_patch_days_and_name(client, user):
    item = add(client, user, "鱼油").json()
    r = client.patch(f"/supplements/plan/{item['id']}", json={"days_of_week": [6, 2]},
                     headers=user)
    assert r.status_code == 200, r.text
    assert r.json()["days_of_week"] == [2, 6]
    assert r.json()["supplement"] == "鱼油"
    r = client.patch(f"/supplements/plan/{item['id']}", json={"supplement": " Fish  oil "},
                     headers=user)
    assert r.status_code == 200, r.text
    assert r.json()["supplement"] == "Fish oil"
    assert r.json()["days_of_week"] == [2, 6]
    assert r.json()["created_at"] == item["created_at"]


def test_patch_to_existing_name_is_409(client, user):
    add(client, user, "Glutamine XL")
    other = add(client, user, "鱼油").json()
    r = client.patch(f"/supplements/plan/{other['id']}", json={"supplement": "glutamine xl"},
                     headers=user)
    assert r.status_code == 409
    assert r.json()["code"] == "supplement_plan_duplicate"
    # Renaming an item to itself in another case is allowed.
    first = client.get("/supplements/plan", headers=user).json()[0]
    r = client.patch(f"/supplements/plan/{first['id']}", json={"supplement": "GLUTAMINE XL"},
                     headers=user)
    assert r.status_code == 200, r.text


@pytest.mark.parametrize("body", [{}, {"supplement": None}, {"days_of_week": []},
                                  {"days_of_week": None}])
def test_patch_invalid_is_422(client, user, body):
    item = add(client, user, "鱼油").json()
    r = client.patch(f"/supplements/plan/{item['id']}", json=body, headers=user)
    assert r.status_code == 422, r.text


def test_other_users_item_is_404_and_unchanged(client, user, other_user):
    item = add(client, user, "肌酸").json()
    url = f"/supplements/plan/{item['id']}"
    r = client.patch(url, json={"days_of_week": [1]}, headers=other_user)
    assert r.status_code == 404
    assert r.json()["code"] == "supplement_plan_not_found"
    r = client.delete(url, headers=other_user)
    assert r.status_code == 404
    assert r.json()["code"] == "supplement_plan_not_found"
    assert client.get("/supplements/plan", headers=user).json() == [item]
    assert client.get("/supplements/plan", headers=other_user).json() == []


def test_unknown_id_is_404_and_malformed_is_422(client, user):
    r = client.delete(f"/supplements/plan/{uuid.uuid4()}", headers=user)
    assert r.status_code == 404
    r = client.delete("/supplements/plan/not-a-uuid", headers=user)
    assert r.status_code == 422


def test_delete(client, user):
    item = add(client, user, "肌酸").json()
    r = client.delete(f"/supplements/plan/{item['id']}", headers=user)
    assert r.status_code == 204
    assert r.content == b""
    assert client.get("/supplements/plan", headers=user).json() == []
    assert client.delete(f"/supplements/plan/{item['id']}", headers=user).status_code == 404


@pytest.mark.parametrize("method, path", [
    ("GET", "/supplements/plan"),
    ("POST", "/supplements/plan"),
    ("PATCH", f"/supplements/plan/{uuid.uuid4()}"),
    ("DELETE", f"/supplements/plan/{uuid.uuid4()}"),
    ("GET", "/supplements/today"),
])
def test_needs_a_valid_token(client, method, path):
    for headers in ({**TZ}, {"Authorization": "Bearer bad", **TZ}):
        r = client.request(method, path, json={"supplement": "肌酸"}, headers=headers)
        assert r.status_code in (401, 422), r.text
        if "Authorization" in headers:
            assert r.status_code == 401


def test_deleting_the_user_deletes_the_plan(client, user):
    item = add(client, user, "肌酸").json()
    uid = db("SELECT user_id FROM supplement_plan_items WHERE id=$1", uuid.UUID(item["id"]))[0][0]
    db("DELETE FROM users WHERE id=$1", uid)
    assert db("SELECT count(*) FROM supplement_plan_items WHERE user_id=$1", uid)[0][0] == 0


# ── today ────────────────────────────────────────────────────────────────────

def test_today_needs_x_timezone(client, user):
    r = client.get("/supplements/today", headers={"Authorization": user["Authorization"]})
    assert r.status_code == 422


def test_today_empty_plan(client, user, freeze):
    freeze(MON_LATE_NIGHT)
    assert today(client, user) == {"date": "2026-10-12", "items": []}


def test_today_uses_local_weekday(client, user, freeze):
    """23:30 Monday in New York is Tuesday in UTC: Monday's items, not Tuesday's."""
    freeze(MON_LATE_NIGHT)
    add(client, user, "肌酸")                    # every day
    add(client, user, "鱼油", [1])               # Monday only
    add(client, user, "维生素D", [2])            # Tuesday only
    assert today(client, user)["date"] == "2026-10-12"
    assert done_by_name(client, user) == {"肌酸": False, "鱼油": False}


def test_today_done_follows_local_date(client, user, freeze):
    # Logged on Sunday 23:30 local time: the UTC date is Monday, but it is not Monday's log.
    freeze(SUN_LATE_NIGHT)
    add(client, user, "肌酸")
    add(client, user, "鱼油")
    log(client, user, "肌酸")
    # Monday 00:10 local: the Sunday log doesn't count.
    freeze(MON_EARLY)
    assert done_by_name(client, user) == {"肌酸": False, "鱼油": False}
    log(client, user, "鱼油")
    # Monday 23:30 local, already Tuesday in UTC: the 00:10 log still counts as today.
    freeze(MON_LATE_NIGHT)
    assert done_by_name(client, user) == {"肌酸": False, "鱼油": True}


@pytest.mark.parametrize("planned, logged, done", [
    ("Glutamine XL", "glutamine  xl ", True),
    ("Glutamine XL", "GLUTAMINE XL", True),
    ("Glutamine XL", "Glutamine", False),
    ("肌酸", "肌酸", True),
    ("肌酸", "Creatine", False),         # presets are matched by their stored Chinese value
    ("维生素D", "维生素C", False),
])
def test_today_name_matching(client, user, freeze, planned, logged, done):
    freeze(MON_LATE_NIGHT)
    add(client, user, planned)
    log(client, user, logged)
    assert today(client, user)["items"][0]["done"] is done


def test_today_ignores_other_users_logs(client, user, other_user, freeze):
    freeze(MON_LATE_NIGHT)
    add(client, user, "肌酸")
    log(client, other_user, "肌酸")
    assert today(client, user)["items"][0]["done"] is False
    assert today(client, other_user)["items"] == []


def test_one_log_marks_one_item_and_batches_mark_several(client, user, freeze):
    freeze(MON_LATE_NIGHT)
    for s in ("肌酸", "鱼油", "镁"):
        add(client, user, s)
    log(client, user, "肌酸", "镁")
    assert done_by_name(client, user) == {"肌酸": True, "鱼油": False, "镁": True}


# ── schema ───────────────────────────────────────────────────────────────────

def _columns(table: str, url: str | None = None) -> set[str]:
    rows = db("SELECT column_name FROM information_schema.columns"
              " WHERE table_schema='public' AND table_name=$1", table, url=url)
    return {r[0] for r in rows}


def test_supplement_logs_has_no_reminder_columns(client):
    assert _columns("supplement_logs") == {"id", "user_id", "logged_at", "name", "dosage"}


def test_log_payload_with_old_reminder_fields_is_still_accepted(client, user):
    """Older app builds send reminder_time / reminder_enabled; extra fields are ignored."""
    r = client.post("/logs/supplements",
                    json=[{"name": "维生素C", "reminder_time": "08:00", "reminder_enabled": True}],
                    headers=user)
    assert r.status_code == 201, r.text


def test_migration_on_a_fresh_database_and_from_the_old_schema():
    """migration.sql builds the schema from scratch, upgrades the old supplement_logs and
    can be run again. Uses a throwaway database next to 3dmirror_test, dropped afterwards."""
    name = f"3dmirror_migtest_{uuid.uuid4().hex[:8]}"
    parts = urlsplit(DB_URL)
    fresh_url = urlunsplit(parts._replace(path=f"/{name}"))
    sql = (BACKEND / "migration.sql").read_text(encoding="utf-8")
    db_exec(f'CREATE DATABASE "{name}"', DB_URL)
    try:
        db_exec(sql, fresh_url)
        assert _columns("supplement_logs", fresh_url) == {
            "id", "user_id", "logged_at", "name", "dosage"}
        # Back to the old supplement_logs, with a row that has a reminder set.
        db_exec("""
            ALTER TABLE supplement_logs ADD COLUMN reminder_time TIME,
                                        ADD COLUMN reminder_enabled BOOLEAN NOT NULL DEFAULT FALSE;
            INSERT INTO users (id, phone) VALUES ('00000000-0000-0000-0000-000000000001', '+1');
            INSERT INTO supplement_logs (user_id, name, dosage, reminder_time, reminder_enabled)
                VALUES ('00000000-0000-0000-0000-000000000001', '肌酸', '5g', '08:00', TRUE);
        """, fresh_url)
        db_exec(sql, fresh_url)
        db_exec(sql, fresh_url)      # re-runnable
        assert _columns("supplement_logs", fresh_url) == {
            "id", "user_id", "logged_at", "name", "dosage"}
        rows = db("SELECT name, dosage FROM supplement_logs", url=fresh_url)
        assert [tuple(r) for r in rows] == [("肌酸", "5g")]
        assert _columns("supplement_plan_items", fresh_url) == {
            "id", "user_id", "supplement", "days_of_week", "created_at"}

        uid = "00000000-0000-0000-0000-000000000001"
        ins = "INSERT INTO supplement_plan_items (user_id, supplement, days_of_week) VALUES ($1,$2,$3)"
        db(ins, uuid.UUID(uid), "Fish oil", [1, 3], url=fresh_url)
        with pytest.raises(asyncpg.UniqueViolationError):
            db(ins, uuid.UUID(uid), "FISH OIL", [2], url=fresh_url)
        for bad_days in ([], [0], [8], [1, 2, 3, 4, 5, 6, 7, 1]):
            with pytest.raises(asyncpg.CheckViolationError):
                db(ins, uuid.UUID(uid), f"x{bad_days}", bad_days, url=fresh_url)
        for bad_name in ("", "a" * 51):
            with pytest.raises(asyncpg.CheckViolationError):
                db(ins, uuid.UUID(uid), bad_name, [1], url=fresh_url)
        # Default: every day.
        db("INSERT INTO supplement_plan_items (user_id, supplement) VALUES ($1, '镁')",
           uuid.UUID(uid), url=fresh_url)
        row = db("SELECT days_of_week FROM supplement_plan_items WHERE supplement='镁'",
                 url=fresh_url)[0]
        assert list(row[0]) == [1, 2, 3, 4, 5, 6, 7]
    finally:
        db_exec(f'DROP DATABASE IF EXISTS "{name}"', DB_URL)
