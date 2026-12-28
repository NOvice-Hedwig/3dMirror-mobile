"""Verification codes (auth/service.py): generated with `secrets`, at most
OTP_MAX_ATTEMPTS (5) wrong tries per code, and the verify endpoints' error codes."""

import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import main  # noqa: E402,F401  (as at startup: .env loaded before auth.service)
from auth import service  # noqa: E402
from auth.service import OTP_MAX_ATTEMPTS, TooManyAttempts, verify_code  # noqa: E402

KEY = "+8613800138000"


@pytest.fixture(autouse=True)
def empty_store():
    service._otps.clear()
    yield
    service._otps.clear()


def test_the_limit_is_five():
    assert OTP_MAX_ATTEMPTS == 5


def test_codes_are_six_digits_from_secrets(monkeypatch):
    picks = []

    def choice(seq):
        picks.append(seq)
        return "7"
    monkeypatch.setattr(service.secrets, "choice", choice)
    assert service._gen_otp() == "777777"
    assert len(picks) == 6 and all(p == "0123456789" for p in picks)


def test_generated_codes_vary():
    codes = {service._gen_otp() for _ in range(200)}
    assert len(codes) > 150
    assert all(len(c) == 6 and c.isdigit() for c in codes)


def test_four_wrong_tries_then_the_right_code_works():
    service._save_otp(KEY, "123456")
    for _ in range(OTP_MAX_ATTEMPTS - 1):
        assert verify_code(KEY, "000000") is False
    assert verify_code(KEY, "123456") is True
    assert verify_code(KEY, "123456") is False        # used once only


def test_the_fifth_wrong_try_voids_the_code():
    service._save_otp(KEY, "123456")
    for _ in range(OTP_MAX_ATTEMPTS - 1):
        assert verify_code(KEY, "000000") is False
    with pytest.raises(TooManyAttempts):
        verify_code(KEY, "000000")
    assert verify_code(KEY, "123456") is False         # void: the right code no longer works


def test_a_new_code_starts_with_no_wrong_tries():
    service._save_otp(KEY, "123456")
    for _ in range(OTP_MAX_ATTEMPTS - 1):
        verify_code(KEY, "000000")
    service._save_otp(KEY, "654321")
    for _ in range(OTP_MAX_ATTEMPTS - 1):
        assert verify_code(KEY, "000000") is False
    assert verify_code(KEY, "654321") is True


def test_tries_are_counted_per_destination():
    service._save_otp(KEY, "123456")
    service._save_otp("a@example.com", "123456")
    for _ in range(OTP_MAX_ATTEMPTS - 1):
        verify_code(KEY, "000000")
    assert verify_code("a@example.com", "123456") is True
    assert verify_code(KEY, "123456") is True


def test_an_expired_code_is_invalid_and_does_not_count(monkeypatch):
    service._save_otp(KEY, "123456")
    service._otps[KEY][1] = 0           # expired
    assert verify_code(KEY, "000000") is False
    assert KEY not in service._otps


def test_no_code_is_simply_invalid():
    for _ in range(OTP_MAX_ATTEMPTS + 2):
        assert verify_code(KEY, "000000") is False


# ── Endpoints ─────────────────────────────────────────────────────────────────

@pytest.fixture
def client(monkeypatch):
    from fastapi.testclient import TestClient
    monkeypatch.setattr(service, "DEV_MODE", True)
    return TestClient(main.app)          # no lifespan: these requests never reach the DB


@pytest.mark.parametrize("path, body", [
    ("/auth/phone/verify", {"phone": "+86 138 0013 8000"}),
    ("/auth/email/verify", {"email": "a@example.com"}),
])
def test_endpoints_return_code_invalid_then_code_attempts_exceeded(client, path, body):
    key = KEY if "phone" in body else "a@example.com"
    service._save_otp(key, "123456")
    for _ in range(OTP_MAX_ATTEMPTS - 1):
        r = client.post(path, json={**body, "code": "000000"})
        assert (r.status_code, r.json()["code"]) == (400, "code_invalid")
    r = client.post(path, json={**body, "code": "000000"})
    assert (r.status_code, r.json()["code"]) == (429, "code_attempts_exceeded")
    assert r.json()["detail"] == "验证码错误次数过多，请重新获取"
    r = client.post(path, json={**body, "code": "123456"})
    assert (r.status_code, r.json()["code"]) == (400, "code_invalid")
