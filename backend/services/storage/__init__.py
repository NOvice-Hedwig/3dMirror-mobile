"""
Body photo storage. STORAGE_BACKEND (config.py) chooses where the bytes go:

  local  files under UPLOAD_DIR (local.py); the default
  oss    Aliyun OSS, private bucket, encrypted, RAM role (oss.py)
"""

from functools import lru_cache
from pathlib import Path

import config

from .base import PhotoNotFoundError, PhotoStorage, photo_key, user_prefix

__all__ = ["PhotoNotFoundError", "PhotoStorage", "build_storage", "get_storage",
           "photo_key", "user_prefix"]


def build_storage(settings: config.Settings) -> PhotoStorage:
    if settings.storage_backend == "local":
        from .local import LocalPhotoStorage
        return LocalPhotoStorage(Path(settings.upload_dir))
    if settings.storage_backend == "oss":
        from .oss import OssPhotoStorage, build_client
        return OssPhotoStorage(
            build_client(region=settings.oss_region, endpoint=settings.oss_endpoint,
                         ram_role_name=settings.oss_ram_role_name),
            settings.oss_bucket)
    raise ValueError(f"unknown storage backend {settings.storage_backend!r}")


@lru_cache(maxsize=1)
def get_storage() -> PhotoStorage:
    """The process's photo storage, built from config.settings() on first use."""
    return build_storage(config.settings())
