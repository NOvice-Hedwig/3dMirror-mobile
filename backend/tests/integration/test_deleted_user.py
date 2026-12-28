"""Every authenticated route refuses a token whose account no longer exists (401, which the
app treats as "session ended": it signs out and shows login), against a real Postgres
database. Also: a token for a non-UUID subject and a token without "Bearer " get 401.

Skipped unless INTEGRATION_DATABASE_URL points at the disposable 3dmirror_test database:
  INTEGRATION_DATABASE_URL=postgresql://mirror:mirror@localhost:5432/3dmirror_test \
  pytest tests/integration/test_deleted_user.py -v
"""

import asyncio
import os
import sys
import uuid

import asyncpg
import pytest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

DB_URL = os.getenv("INTEGRATION_DATABASE_URL")
EXPECTED_DB = "3dmirror_test"

pytestmark = pytest.mark.skipif(
    not DB_URL, reason="INTEGRATION_DATABASE_URL not set; needs a disposable Postgres database")

TZ = {"X-Timezone": "Asia/Shanghai"}
SOME_ID = "00000000-0000-4000-8000-000000000000"

# Every route that needs a signed-in user. Bodies are left empty: the token is checked
# before the body, so these get 401 even where the body would be refused.
ROUTES = [
    ("GET", "/auth/me"),
    ("GET", "/users/me"), ("PATCH", "/users/me"), ("POST", "/users/me/onboarding"),
    ("GET", "/sessions"), ("POST", "/sessions"), ("GET", f"/sessions/{SOME_ID}"),
    ("POST", "/photos/upload"), ("POST", "/photos/analyze"),
    ("GET", "/photos/analysis/latest"), ("GET", "/photos"),
    ("POST", "/logs/workout"), ("POST", "/logs/diet"), ("POST", "/logs/sleep"),
    ("POST", "/logs/period"), ("POST", "/logs/supplements"), ("PUT", "/logs/measurements"),
    ("GET", "/logs/today-stats"),
    ("GET", "/predict"),
    ("GET", "/coach/suggestions"), ("PUT", "/coach/target"),
    ("POST", "/challenge/goal"), ("GET", "/challenge/progress"), ("DELETE", "/challenge/goal"),
    ("GET", "/supplements/plan"), ("POST", "/supplements/plan"),
    ("PATCH", f"/supplements/plan/{SOME_ID}"), ("DELETE", f"/supplements/plan/{SOME_ID}"),
    ("GET", "/supplements/today"),
]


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


@pytest.fixture(scope="module")
def deleted_user_token(client):
    """Signs up a new email user, then deletes that user (only this row and its cascade)."""
    from auth import rate_limit
    rate_limit.reset()
    email = f"deleted-{uuid.uuid4().hex[:12]}@example.com"
    assert client.post("/auth/email/send", json={"email": email}, headers=TZ).status_code == 200
    body = client.post("/auth/email/verify", json={"email": email, "code": "123456"},
                       headers=TZ).json()
    headers = {"Authorization": f"Bearer {body['token']}", **TZ}
    assert client.get("/users/me", headers=headers).status_code == 200   # works while it exists
    db("DELETE FROM users WHERE id = $1", uuid.UUID(body["user_id"]))
    rate_limit.reset()
    return headers


@pytest.mark.parametrize("method, path", ROUTES)
def test_deleted_account_gets_401(client, deleted_user_token, method, path):
    r = client.request(method, path, headers=deleted_user_token)
    assert r.status_code == 401, (method, path, r.status_code, r.text)


def test_every_authenticated_route_is_listed():
    import main
    open_routes = {"/health", "/auth/phone/send", "/auth/phone/verify",
                   "/auth/email/send", "/auth/email/verify", "/auth/apple"}
    listed = {(m, p.replace(SOME_ID, "{sid}" if p.startswith("/sessions") else "{item_id}"))
              for m, p in ROUTES}
    for route in main.app.routes:
        if not hasattr(route, "methods") or route.path in open_routes \
                or route.path.startswith(("/docs", "/redoc", "/openapi")):
            continue
        for m in route.methods - {"HEAD", "OPTIONS"}:
            assert (m, route.path) in listed, (m, route.path)


def test_token_for_a_non_uuid_subject_gets_401(client):
    from auth.service import create_jwt
    r = client.get("/logs/today-stats",
                   headers={"Authorization": f"Bearer {create_jwt('not-a-uuid')}", **TZ})
    assert r.status_code == 401


def test_token_without_bearer_prefix_gets_401(client):
    from auth.service import create_jwt
    r = client.get("/logs/today-stats",
                   headers={"Authorization": create_jwt(str(uuid.uuid4())), **TZ})
    assert r.status_code == 401
