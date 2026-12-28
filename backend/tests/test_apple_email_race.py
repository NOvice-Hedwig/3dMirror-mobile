"""Apple sign-in (auth/router.py): an email taken between the check and the insert still
gives an account without the email; other unique violations are not swallowed."""

import asyncio
import sys
from pathlib import Path

import asyncpg
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from auth import router  # noqa: E402


def violation(constraint: str) -> asyncpg.UniqueViolationError:
    e = asyncpg.UniqueViolationError("duplicate key")
    e.constraint_name = constraint
    return e


class RacePool:
    """No existing user and no taken email at check time; the first insert fails."""
    def __init__(self, first_error):
        self.first_error = first_error
        self.inserts = []

    async def fetchrow(self, *a): return None
    async def fetchval(self, *a): return None

    async def execute(self, sql, *args):
        self.inserts.append(args)
        if len(self.inserts) == 1:
            raise self.first_error


@pytest.fixture
def sign_in(monkeypatch):
    async def fake_verify(token):
        return {"sub": "apple-race", "email": "Jane.Doe@Example.com"}
    monkeypatch.setattr(router, "verify_apple_token", fake_verify)

    def _run(pool):
        monkeypatch.setattr(router.Database, "pool", staticmethod(lambda: pool))
        return asyncio.run(router.apple_sign_in(router.AppleReq(identity_token="t")))
    return _run


def test_email_taken_during_insert_retries_without_it(sign_in, caplog):
    pool = RacePool(violation("users_email_key"))
    with caplog.at_level("WARNING", logger="auth"):
        out = sign_in(pool)
    assert out.is_new_user is True
    assert [args[2] for args in pool.inserts] == ["jane.doe@example.com", None]
    assert pool.inserts[0][0] == pool.inserts[1][0] == out.user_id
    assert any("ja***@example.com" in m for m in caplog.messages)
    assert "jane.doe@example.com" not in caplog.text


def test_other_unique_violation_is_raised(sign_in):
    pool = RacePool(violation("users_apple_id_key"))
    with pytest.raises(asyncpg.UniqueViolationError):
        sign_in(pool)
    assert len(pool.inserts) == 1
