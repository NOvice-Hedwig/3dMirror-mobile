"""
Basic smoke tests for auth endpoints.
Run: pytest tests/ -v
Requires: pip install pytest httpx
"""

import asyncio

import pytest
from httpx import AsyncClient, ASGITransport
from unittest.mock import patch, AsyncMock

# Patch DB before importing app
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))


@pytest.fixture
def mock_db(monkeypatch):
    """Replace asyncpg pool with a simple mock."""
    class FakeRow(dict):
        def __getitem__(self, k): return super().__getitem__(k)

    class FakePool:
        async def fetchrow(self, *a): return None   # simulate new user
        async def execute(self, *a):  return None
        async def fetch(self, *a):    return []
        async def fetchval(self, *a): return 1

    from database import Database
    monkeypatch.setattr(Database, '_pool', FakePool())
    monkeypatch.setattr(Database, 'pool', lambda: FakePool())


@pytest.mark.asyncio
async def test_health(mock_db):
    from main import app
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
        r = await c.get("/health")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"


class _BrokenPool:
    def __init__(self, fail): self.fail = fail
    async def fetchval(self, *a): await self.fail()


async def _refused():
    raise OSError("connection refused")


async def _hangs():
    await asyncio.sleep(60)


@pytest.mark.asyncio
@pytest.mark.parametrize("pool", [
    "not connected",
    _BrokenPool(_refused),
    _BrokenPool(_hangs),
])
async def test_health_is_503_without_the_database(monkeypatch, caplog, pool):
    import main
    from database import Database
    if pool == "not connected":
        monkeypatch.setattr(Database, "_pool", None)
    else:
        monkeypatch.setattr(Database, "pool", lambda: pool)
    monkeypatch.setattr(main, "HEALTH_DB_TIMEOUT_S", 0.05)
    with caplog.at_level("WARNING", logger="mirror.health"):
        async with AsyncClient(transport=ASGITransport(app=main.app), base_url="http://test") as c:
            r = await c.get("/health")
    assert (r.status_code, r.json()) == (503, {"status": "unavailable"})
    assert len(caplog.messages) == 1 and "database unavailable" in caplog.messages[0]


# The router imports send_*_otp by name, so patch them in auth.router, where they are called.
@pytest.mark.asyncio
async def test_phone_send_called(mock_db):
    from main import app
    with patch("auth.router.send_sms_otp", new=AsyncMock(return_value="123456")) as send:
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
            r = await c.post("/auth/phone/send", json={"phone": "+8613800138000"})
    assert r.status_code == 200
    send.assert_awaited_once()
    assert send.await_args.args[0].e164 == "+8613800138000"


@pytest.mark.asyncio
async def test_email_send_called(mock_db):
    from main import app
    with patch("auth.router.send_email_otp", new=AsyncMock(return_value="654321")) as send:
        async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
            r = await c.post("/auth/email/send", json={"email": "test@example.com"})
    assert r.status_code == 200
    send.assert_awaited_once_with("test@example.com")


@pytest.mark.asyncio
async def test_invalid_code_returns_400(mock_db):
    from main import app
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
        r = await c.post("/auth/phone/verify",
                         json={"phone": "+8613800138000", "code": "000000"})
    assert r.status_code == 400
    assert r.json() == {"detail": "Invalid or expired code", "code": "code_invalid"}


@pytest.mark.asyncio
async def test_create_session_requires_auth(mock_db):
    from main import app
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
        r = await c.post("/sessions", json={}, headers={"Authorization": "Bearer bad"})
    assert r.status_code == 401
