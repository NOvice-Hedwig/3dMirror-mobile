"""
STORAGE_BACKEND=local: photos as files under UPLOAD_DIR, at the path their key names
(UPLOAD_DIR/photos/{user_id}/{photo_id}.jpg). For development and a single server.
"""

import asyncio
from pathlib import Path

from .base import PhotoNotFoundError, check_key, check_prefix


class LocalPhotoStorage:
    def __init__(self, root: Path):
        self.root = Path(root)

    def _path(self, key: str) -> Path:
        check_key(key)
        return self.root.joinpath(*key.split("/"))

    async def put(self, key: str, data: bytes) -> None:
        path = self._path(key)

        def write():
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        await asyncio.to_thread(write)

    async def get(self, key: str) -> bytes:
        path = self._path(key)
        try:
            return await asyncio.to_thread(path.read_bytes)
        except FileNotFoundError:
            raise PhotoNotFoundError(key) from None

    async def delete(self, key: str) -> None:
        path = self._path(key)
        await asyncio.to_thread(path.unlink, missing_ok=True)

    async def delete_prefix(self, prefix: str) -> int:
        check_prefix(prefix)
        folder = self.root.joinpath(*prefix[:-1].split("/"))

        def remove() -> int:
            if not folder.is_dir():
                return 0
            files = [p for p in folder.rglob("*") if p.is_file()]
            for p in files:
                p.unlink()
            for d in sorted((p for p in folder.rglob("*") if p.is_dir()), reverse=True):
                d.rmdir()
            folder.rmdir()
            return len(files)
        return await asyncio.to_thread(remove)
