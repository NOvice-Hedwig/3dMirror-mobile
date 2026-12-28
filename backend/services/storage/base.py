"""
Where body photo bytes live. STORAGE_BACKEND (config.py) chooses the backend; the database
keeps only each photo's key (body_photos.storage_key).

Keys are photos/{user_id}/{photo_id}.jpg (photo_key), so every object of one user starts with
user_prefix(user_id) and delete_prefix(user_prefix(user_id)) removes all of them.
"""

import uuid
from typing import Protocol


class PhotoNotFoundError(Exception):
    """No photo is stored under this key."""


def photo_key(user_id: str, photo_id: str) -> str:
    return f"{user_prefix(user_id)}{uuid.UUID(photo_id)}.jpg"


def user_prefix(user_id: str) -> str:
    return f"photos/{uuid.UUID(user_id)}/"


def check_key(key: str) -> None:
    """A key is non-empty '/'-separated segments, none empty, '.' or '..', no backslash."""
    if not key or "\\" in key or any(s in ("", ".", "..") for s in key.split("/")):
        raise ValueError(f"invalid storage key {key!r}")


def check_prefix(prefix: str) -> None:
    """A prefix is a key followed by '/', so photos/a/ never matches photos/ab/."""
    if not prefix.endswith("/"):
        raise ValueError(f"invalid storage prefix {prefix!r}: must end with '/'")
    check_key(prefix[:-1])


class PhotoStorage(Protocol):
    async def put(self, key: str, data: bytes) -> None:
        """Store data under key, replacing what was there."""
        ...

    async def get(self, key: str) -> bytes:
        """The stored bytes; raises PhotoNotFoundError when there are none."""
        ...

    async def delete(self, key: str) -> None:
        """Remove the photo; no error when it is already gone."""
        ...

    async def delete_prefix(self, prefix: str) -> int:
        """Remove every photo whose key starts with prefix; returns how many."""
        ...
