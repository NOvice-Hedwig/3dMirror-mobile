"""
Startup configuration checks. main.py calls settings() when it is imported, so a backend
with a missing or unsafe setting refuses to start instead of running with a fallback.

  APP_ENV       required: development | production. No default, so a deployment can't run
                as development by accident.
  JWT_SECRET    required everywhere (no fallback). In production at least 32 characters and
                not a known placeholder.
  DEV_MODE      fixed code 123456 and no SMS/email (auth/service.py); refused in production.
  CORS_ORIGINS  comma-separated browser origins allowed to call the API. Empty or unset:
                no CORS at all (the app is not a browser). "*" is refused in production.
  PHOTO_ANALYSIS_PROVIDER
                where body photos are sent for analysis: disabled (nowhere; the default,
                so photos leave the server only when a provider is chosen) | anthropic.
                Any other value is refused.
  STORAGE_BACKEND
                where body photos are stored: local (files under UPLOAD_DIR, default
                "uploads"; the default) | oss (Aliyun OSS: OSS_REGION and OSS_BUCKET
                required, OSS_ENDPOINT and OSS_RAM_ROLE_NAME optional). Any other value is
                refused, and production refuses local (photos on the server's disk have no
                encryption at rest and no backup).
"""

import os
from dataclasses import dataclass
from functools import lru_cache
from typing import Mapping

APP_ENVS = ("development", "production")
PHOTO_ANALYSIS_PROVIDERS = ("disabled", "anthropic")
STORAGE_BACKENDS = ("local", "oss")
JWT_SECRET_MIN_PRODUCTION = 32
# Values that must never sign production tokens: the old code fallback and the
# .env.example placeholder.
KNOWN_PLACEHOLDER_SECRETS = {"dev-secret-change-in-prod", "REPLACE_WITH_LONG_RANDOM_STRING"}


class ConfigError(Exception):
    """A setting is missing or unsafe; the message lists every problem found."""


def env_flag(value: str | None) -> bool:
    """A boolean environment value: true for 1 / true / yes (any case)."""
    return (value or "").strip().lower() in ("1", "true", "yes")


@dataclass(frozen=True)
class Settings:
    app_env: str
    dev_mode: bool
    jwt_secret: str
    cors_origins: tuple[str, ...]
    photo_analysis_provider: str
    storage_backend: str
    upload_dir: str
    oss_region: str | None
    oss_bucket: str | None
    oss_endpoint: str | None
    oss_ram_role_name: str | None

    @property
    def production(self) -> bool:
        return self.app_env == "production"


def load_settings(environ: Mapping[str, str]) -> Settings:
    """Read and check the settings; raises ConfigError listing every problem."""
    problems = []
    app_env = (environ.get("APP_ENV") or "").strip()
    if app_env not in APP_ENVS:
        problems.append(f"APP_ENV must be one of {', '.join(APP_ENVS)} "
                        f"(got {app_env!r}); it has no default")
    production = app_env == "production"

    dev_mode = env_flag(environ.get("DEV_MODE"))
    if production and dev_mode:
        problems.append("DEV_MODE must be off in production: it makes every login code 123456")

    jwt_secret = environ.get("JWT_SECRET") or ""
    if not jwt_secret.strip():
        problems.append("JWT_SECRET is not set; generate one with "
                        "python -c \"import secrets; print(secrets.token_hex(64))\"")
    elif production and (len(jwt_secret) < JWT_SECRET_MIN_PRODUCTION
                         or jwt_secret in KNOWN_PLACEHOLDER_SECRETS):
        problems.append(f"JWT_SECRET is too weak for production: use a random value of at "
                        f"least {JWT_SECRET_MIN_PRODUCTION} characters")

    cors_origins = tuple(o.strip() for o in (environ.get("CORS_ORIGINS") or "").split(",")
                         if o.strip())
    if production and "*" in cors_origins:
        problems.append("CORS_ORIGINS must list origins in production, not *")

    provider = (environ.get("PHOTO_ANALYSIS_PROVIDER") or "").strip() or "disabled"
    if provider not in PHOTO_ANALYSIS_PROVIDERS:
        problems.append(f"PHOTO_ANALYSIS_PROVIDER must be one of "
                        f"{', '.join(PHOTO_ANALYSIS_PROVIDERS)} (got {provider!r})")

    def clean(value: str | None) -> str | None:
        return (value or "").strip() or None

    storage_backend = (environ.get("STORAGE_BACKEND") or "").strip() or "local"
    if storage_backend not in STORAGE_BACKENDS:
        problems.append(f"STORAGE_BACKEND must be one of {', '.join(STORAGE_BACKENDS)} "
                        f"(got {storage_backend!r})")
    oss_region, oss_bucket = clean(environ.get("OSS_REGION")), clean(environ.get("OSS_BUCKET"))
    if storage_backend == "oss":
        problems += [f"{name} is required with STORAGE_BACKEND=oss"
                     for name, value in (("OSS_REGION", oss_region), ("OSS_BUCKET", oss_bucket))
                     if value is None]
    if production and storage_backend == "local":
        problems.append("STORAGE_BACKEND must be oss in production (got 'local'; "
                        "unset means local)")

    if problems:
        raise ConfigError("backend configuration: " + "; ".join(problems))
    return Settings(app_env=app_env, dev_mode=dev_mode, jwt_secret=jwt_secret,
                    cors_origins=cors_origins, photo_analysis_provider=provider,
                    storage_backend=storage_backend,
                    upload_dir=clean(environ.get("UPLOAD_DIR")) or "uploads",
                    oss_region=oss_region, oss_bucket=oss_bucket,
                    oss_endpoint=clean(environ.get("OSS_ENDPOINT")),
                    oss_ram_role_name=clean(environ.get("OSS_RAM_ROLE_NAME")))


@lru_cache(maxsize=1)
def settings() -> Settings:
    """The process's settings, from the environment (main.py loads backend/.env first)."""
    return load_settings(os.environ)
