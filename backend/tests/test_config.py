"""Startup configuration checks (config.py) and the CORS setting (main.install_cors)."""

import sys
from pathlib import Path

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import config  # noqa: E402
from config import ConfigError, load_settings  # noqa: E402

STRONG = "s" * 64


def dev(**extra):
    return {"APP_ENV": "development", "JWT_SECRET": "short-dev-secret", **extra}


def prod(**extra):
    return {"APP_ENV": "production", "JWT_SECRET": STRONG, "STORAGE_BACKEND": "oss",
            "OSS_REGION": "cn-hangzhou", "OSS_BUCKET": "mirror-photos", **extra}


def test_development_settings():
    s = load_settings(dev(DEV_MODE="true"))
    assert (s.app_env, s.dev_mode, s.jwt_secret, s.cors_origins, s.production) == \
        ("development", True, "short-dev-secret", (), False)


def test_production_settings():
    s = load_settings(prod(CORS_ORIGINS=" https://a.example , https://b.example ,"))
    assert s.production and not s.dev_mode
    assert s.cors_origins == ("https://a.example", "https://b.example")


@pytest.mark.parametrize("value", [None, "", "  ", "dev", "Production", "staging"])
def test_app_env_is_required_with_no_default(value):
    env = dev()
    if value is None:
        del env["APP_ENV"]
    else:
        env["APP_ENV"] = value
    with pytest.raises(ConfigError, match="APP_ENV must be one of development, production"):
        load_settings(env)


@pytest.mark.parametrize("env", [dev(), prod()])
@pytest.mark.parametrize("secret", [None, "", "   "])
def test_jwt_secret_is_required_everywhere(env, secret):
    if secret is None:
        del env["JWT_SECRET"]
    else:
        env["JWT_SECRET"] = secret
    with pytest.raises(ConfigError, match="JWT_SECRET is not set"):
        load_settings(env)


@pytest.mark.parametrize("secret", [
    "s" * 31, "dev-secret-change-in-prod", "REPLACE_WITH_LONG_RANDOM_STRING",
])
def test_weak_jwt_secret_is_refused_in_production_only(secret):
    with pytest.raises(ConfigError, match="too weak for production"):
        load_settings(prod(JWT_SECRET=secret))
    assert load_settings(dev(JWT_SECRET=secret)).jwt_secret == secret


def test_a_32_character_secret_is_enough_in_production():
    assert load_settings(prod(JWT_SECRET="s" * 32)).jwt_secret == "s" * 32


@pytest.mark.parametrize("value", ["1", "true", "TRUE", "yes", " Yes "])
def test_dev_mode_is_refused_in_production(value):
    with pytest.raises(ConfigError, match="DEV_MODE must be off in production"):
        load_settings(prod(DEV_MODE=value))


@pytest.mark.parametrize("value", [None, "", "0", "false", "no", "off"])
def test_dev_mode_off_values(value):
    env = prod() if value is None else prod(DEV_MODE=value)
    assert load_settings(env).dev_mode is False


def test_wildcard_cors_is_refused_in_production_but_allowed_in_development():
    with pytest.raises(ConfigError, match="CORS_ORIGINS must list origins"):
        load_settings(prod(CORS_ORIGINS="https://a.example,*"))
    assert load_settings(dev(CORS_ORIGINS="*")).cors_origins == ("*",)


def test_every_problem_is_reported_at_once():
    with pytest.raises(ConfigError) as e:
        load_settings({"APP_ENV": "production", "DEV_MODE": "1", "JWT_SECRET": "x",
                       "CORS_ORIGINS": "*"})
    msg = str(e.value)
    for part in ("DEV_MODE", "JWT_SECRET", "CORS_ORIGINS", "STORAGE_BACKEND must be oss"):
        assert part in msg


@pytest.mark.parametrize("value", [None, "", "  "])
def test_photo_analysis_is_disabled_unless_a_provider_is_chosen(value):
    extra = {} if value is None else {"PHOTO_ANALYSIS_PROVIDER": value}
    assert load_settings(dev(**extra)).photo_analysis_provider == "disabled"
    assert load_settings(prod(**extra)).photo_analysis_provider == "disabled"


@pytest.mark.parametrize("value", ["disabled", "anthropic", " anthropic "])
def test_photo_analysis_providers(value):
    assert load_settings(dev(PHOTO_ANALYSIS_PROVIDER=value)).photo_analysis_provider == \
        value.strip()
    assert load_settings(prod(PHOTO_ANALYSIS_PROVIDER=value)).photo_analysis_provider == \
        value.strip()


@pytest.mark.parametrize("value", ["Anthropic", "openai", "none", "off", "false"])
def test_an_unknown_photo_analysis_provider_is_refused(value):
    with pytest.raises(ConfigError, match="PHOTO_ANALYSIS_PROVIDER must be one of "
                                          "disabled, anthropic"):
        load_settings(dev(PHOTO_ANALYSIS_PROVIDER=value))


@pytest.mark.parametrize("value", [None, "", "  ", "local"])
def test_photos_are_stored_locally_unless_oss_is_chosen(value):
    extra = {} if value is None else {"STORAGE_BACKEND": value}
    s = load_settings(dev(**extra))
    assert (s.storage_backend, s.upload_dir, s.oss_bucket) == ("local", "uploads", None)
    assert load_settings(dev(UPLOAD_DIR=" /data/photos ")).upload_dir == "/data/photos"


def test_oss_storage_settings():
    s = load_settings(prod(STORAGE_BACKEND="oss", OSS_REGION="cn-hangzhou",
                           OSS_BUCKET="mirror-photos",
                           OSS_ENDPOINT="oss-cn-hangzhou-internal.aliyuncs.com",
                           OSS_RAM_ROLE_NAME="mirror-api"))
    assert (s.storage_backend, s.oss_region, s.oss_bucket, s.oss_endpoint,
            s.oss_ram_role_name) == ("oss", "cn-hangzhou", "mirror-photos",
                                     "oss-cn-hangzhou-internal.aliyuncs.com", "mirror-api")
    s = load_settings(dev(STORAGE_BACKEND="oss", OSS_REGION="cn-hangzhou", OSS_BUCKET="b",
                          OSS_ENDPOINT=" ", OSS_RAM_ROLE_NAME=""))
    assert (s.oss_endpoint, s.oss_ram_role_name) == (None, None)


def test_oss_storage_needs_a_region_and_a_bucket():
    with pytest.raises(ConfigError) as e:
        load_settings(dev(STORAGE_BACKEND="oss", OSS_BUCKET="  "))
    assert "OSS_REGION is required with STORAGE_BACKEND=oss" in str(e.value)
    assert "OSS_BUCKET is required with STORAGE_BACKEND=oss" in str(e.value)
    # Not needed (and not checked) for local storage.
    assert load_settings(dev(OSS_REGION="")).storage_backend == "local"


@pytest.mark.parametrize("value", [None, "", "  ", "local", " local "])
def test_production_refuses_local_storage(value):
    env = prod()
    del env["STORAGE_BACKEND"]
    if value is not None:
        env["STORAGE_BACKEND"] = value
    with pytest.raises(ConfigError, match="STORAGE_BACKEND must be oss in production"):
        load_settings(env)


def test_an_unknown_storage_backend_in_production_gets_one_message():
    with pytest.raises(ConfigError) as e:
        load_settings(prod(STORAGE_BACKEND="s3"))
    assert "STORAGE_BACKEND must be one of local, oss" in str(e.value)
    assert "must be oss in production" not in str(e.value)


@pytest.mark.parametrize("value", ["OSS", "s3", "disk", "none"])
def test_an_unknown_storage_backend_is_refused(value):
    with pytest.raises(ConfigError, match="STORAGE_BACKEND must be one of local, oss"):
        load_settings(dev(STORAGE_BACKEND=value))


def test_settings_read_the_process_environment(monkeypatch):
    config.settings.cache_clear()
    try:
        monkeypatch.setenv("APP_ENV", "production")
        monkeypatch.setenv("JWT_SECRET", STRONG)
        monkeypatch.setenv("DEV_MODE", "false")
        monkeypatch.delenv("CORS_ORIGINS", raising=False)
        monkeypatch.setenv("STORAGE_BACKEND", "oss")
        monkeypatch.setenv("OSS_REGION", "cn-hangzhou")
        monkeypatch.setenv("OSS_BUCKET", "mirror-photos")
        assert config.settings().production
    finally:
        config.settings.cache_clear()


# ── CORS ──────────────────────────────────────────────────────────────────────

def preflight(app: FastAPI, origin: str):
    client = TestClient(app)
    return client.options("/x", headers={
        "Origin": origin, "Access-Control-Request-Method": "GET"})


def small_app(origins):
    import main
    app = FastAPI()
    app.get("/x")(lambda: {"ok": True})
    main.install_cors(app, origins)
    return app


def test_no_origins_means_no_cors_headers():
    r = preflight(small_app(()), "https://a.example")
    assert "access-control-allow-origin" not in r.headers


def test_listed_origins_only():
    app = small_app(("https://a.example",))
    assert preflight(app, "https://a.example").headers["access-control-allow-origin"] == \
        "https://a.example"
    assert "access-control-allow-origin" not in preflight(app, "https://evil.example").headers


def test_the_app_has_no_cors_by_default():
    import main
    client = TestClient(main.app)
    r = client.get("/openapi.json", headers={"Origin": "https://a.example"})
    assert "access-control-allow-origin" not in r.headers
