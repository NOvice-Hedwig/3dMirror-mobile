"""Provider failures (auth/service.py, auth/router.py): the client gets only the error code
and a generic detail; the log gets the masked destination and the provider's status and
error code, never the provider's error text (which can repeat the number or address)."""

import logging
import sys
from pathlib import Path

import httpx
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import main  # noqa: E402,F401
from auth import rate_limit, router, service  # noqa: E402
from auth.identity import normalize_phone  # noqa: E402

PHONE_CN = "+8613800138000"
PHONE_US = "+12015550123"
EMAIL = "jane.doe@example.com"


class FakeAsyncClient:
    """Stands in for httpx.AsyncClient: every request gets `response`."""
    response: httpx.Response

    def __init__(self, *a, **kw): pass
    async def __aenter__(self): return self
    async def __aexit__(self, *a): return False
    async def get(self, url, **kw): return self._reply(url)
    async def post(self, url, **kw): return self._reply(url)

    def _reply(self, url):
        r = self.response
        r.request = httpx.Request("POST", url)
        return r


@pytest.fixture
def provider(monkeypatch):
    monkeypatch.setattr(service, "DEV_MODE", False)
    monkeypatch.setattr(service.httpx, "AsyncClient", FakeAsyncClient)

    def reply(status, body):
        FakeAsyncClient.response = httpx.Response(status, json=body)
    return reply


@pytest.fixture
def client(monkeypatch):
    from fastapi.testclient import TestClient
    monkeypatch.setattr(rate_limit, "check_and_record", lambda *a, **kw: None)
    return TestClient(main.app)          # no lifespan: no database needed


# ── The provider calls raise ProviderError without the provider's text ─────────

def test_aliyun_error_keeps_only_status_and_code(provider):
    import asyncio
    provider(200, {"Code": "isv.MOBILE_NUMBER_ILLEGAL", "Message": f"invalid {PHONE_CN[3:]}",
                   "RequestId": "r1"})
    with pytest.raises(service.ProviderError) as e:
        asyncio.run(service.send_sms_otp(normalize_phone(PHONE_CN)))
    assert str(e.value) == "Aliyun SendSms HTTP 200 code isv.MOBILE_NUMBER_ILLEGAL"


def test_twilio_error_keeps_only_status_and_code(provider):
    import asyncio
    provider(400, {"code": 21211, "message": f"The 'To' number {PHONE_US} is not valid"})
    with pytest.raises(service.ProviderError) as e:
        asyncio.run(service.send_sms_otp(normalize_phone(PHONE_US)))
    assert str(e.value) == "Twilio HTTP 400 code 21211"


def test_sendgrid_error_keeps_only_status(provider):
    import asyncio
    provider(400, {"errors": [{"message": f"{EMAIL} bounced", "field": "personalizations"}]})
    with pytest.raises(service.ProviderError) as e:
        asyncio.run(service.send_email_otp(EMAIL))
    assert str(e.value) == "SendGrid HTTP 400"


def test_a_non_json_error_body_still_gives_a_provider_error(provider):
    import asyncio
    FakeAsyncClient.response = httpx.Response(502, text=f"<html>{PHONE_US}</html>")
    with pytest.raises(service.ProviderError) as e:
        asyncio.run(service.send_sms_otp(normalize_phone(PHONE_US)))
    assert str(e.value) == "Twilio HTTP 502 code None"


# ── The endpoints ─────────────────────────────────────────────────────────────

def no_personal_data(text: str):
    for value in (PHONE_CN, PHONE_CN[3:], PHONE_US, PHONE_US[2:], EMAIL, "jane.doe"):
        assert value not in text, value


@pytest.mark.parametrize("phone, body, logged", [
    (PHONE_CN, {"Code": "isv.BUSINESS_LIMIT_CONTROL", "Message": f"limit {PHONE_CN[3:]}"},
     "Aliyun SendSms HTTP 200 code isv.BUSINESS_LIMIT_CONTROL"),
    (PHONE_US, {"code": 21211, "message": f"The 'To' number {PHONE_US} is not valid"},
     "Twilio HTTP 400 code 21211"),
])
def test_sms_failure(client, provider, caplog, phone, body, logged):
    provider(200 if "Code" in body else 400, body)
    with caplog.at_level(logging.ERROR, logger="auth"):
        r = client.post("/auth/phone/send", json={"phone": phone})
    assert r.status_code == 500
    assert r.json() == {"detail": "SMS could not be sent", "code": "sms_send_failed"}
    assert caplog.messages == [f"SMS to {router._mask(phone)} failed: {logged}"]
    no_personal_data(r.text + caplog.text)


def test_email_failure(client, provider, caplog):
    provider(400, {"errors": [{"message": f"{EMAIL} bounced"}]})
    with caplog.at_level(logging.ERROR, logger="auth"):
        r = client.post("/auth/email/send", json={"email": EMAIL})
    assert r.status_code == 500
    assert r.json() == {"detail": "Email could not be sent", "code": "email_send_failed"}
    assert caplog.messages == ["email to ja***@example.com failed: SendGrid HTTP 400"]
    no_personal_data(r.text + caplog.text)


def test_a_network_error_logs_only_its_type(client, monkeypatch, caplog):
    async def boom(phone):
        raise httpx.ConnectError(f"cannot reach provider for {PHONE_US}")
    monkeypatch.setattr(router, "send_sms_otp", boom)
    with caplog.at_level(logging.ERROR, logger="auth"):
        r = client.post("/auth/phone/send", json={"phone": PHONE_US})
    assert r.json()["code"] == "sms_send_failed"
    assert caplog.messages == [f"SMS to {router._mask(PHONE_US)} failed: ConnectError"]
    no_personal_data(r.text + caplog.text)


def test_apple_failure_hides_the_reason(client, monkeypatch, caplog):
    async def reject(token):
        raise ValueError(f"token for {EMAIL} expired")
    monkeypatch.setattr(router, "verify_apple_token", reject)
    with caplog.at_level(logging.WARNING, logger="auth"):
        r = client.post("/auth/apple", json={"identity_token": "x"})
    assert (r.status_code, r.json()) == (
        400, {"detail": "Apple sign-in failed", "code": "apple_token_invalid"})
    assert caplog.messages == ["Apple sign-in token rejected: ValueError"]
    no_personal_data(r.text + caplog.text)
