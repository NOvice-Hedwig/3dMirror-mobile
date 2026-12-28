"""Photo storage (services/storage/): keys, the local backend, and the OSS backend against a
fake of the Aliyun SDK client (no network, no bucket). Both backends run the same contract."""

import asyncio
import os
import sys
import uuid
from types import SimpleNamespace

import alibabacloud_oss_v2 as oss
import pytest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from config import load_settings                                  # noqa: E402
from services import storage                                      # noqa: E402
from services.storage import PhotoNotFoundError, photo_key, user_prefix  # noqa: E402
from services.storage import oss as oss_backend                    # noqa: E402
from services.storage.base import check_key, check_prefix          # noqa: E402
from services.storage.local import LocalPhotoStorage               # noqa: E402

U1 = "11111111-1111-1111-1111-111111111111"
U2 = "22222222-2222-2222-2222-222222222222"
P1 = "aaaaaaaa-0000-0000-0000-000000000001"
P2 = "aaaaaaaa-0000-0000-0000-000000000002"


def run(coro):
    return asyncio.run(coro)


# ── Keys ───────────────────────────────────────────────────────────────────────

def test_photo_key_format():
    assert photo_key(U1, P1) == f"photos/{U1}/{P1}.jpg"
    assert user_prefix(U1) == f"photos/{U1}/"
    assert photo_key(U1.upper(), P1).startswith(user_prefix(U1))     # normalised UUIDs


@pytest.mark.parametrize("bad", ["not-a-uuid", "", f"{U1}/../x"])
def test_photo_key_needs_uuids(bad):
    with pytest.raises(ValueError):
        photo_key(bad, P1)
    with pytest.raises(ValueError):
        photo_key(U1, bad)


@pytest.mark.parametrize("key", ["", "/photos/a.jpg", "photos//a.jpg", "photos/../a.jpg",
                                 "photos/./a.jpg", "photos\\a.jpg", "photos/a/", ".."])
def test_unsafe_keys_are_refused(key):
    with pytest.raises(ValueError, match="invalid storage key"):
        check_key(key)


@pytest.mark.parametrize("prefix", ["photos/a", "photos", "", "/", "../", "photos//"])
def test_a_prefix_must_be_a_key_followed_by_a_slash(prefix):
    with pytest.raises(ValueError, match="invalid storage"):
        check_prefix(prefix)


# ── Fake OSS client ────────────────────────────────────────────────────────────
# Stands in for alibabacloud_oss_v2.Client: the methods OssPhotoStorage calls, receiving the
# SDK's real request models, with OSS's answers (NoSuchKey on a missing get, 204 on a missing
# delete, listings in pages).

def oss_error(operation: str, status: int, code: str) -> oss.exceptions.OperationError:
    """What the SDK raises for an error answer from OSS."""
    return oss.exceptions.OperationError(name=operation, error=oss.exceptions.ServiceError(
        status_code=status, code=code, message=code, request_id="req", ec="0000-00000000",
        timestamp="", request_target=""))


class FakeOssClient:
    PAGE = 2

    def __init__(self):
        self.objects: dict[tuple[str, str], bytes] = {}
        self.requests: list = []

    def put_object(self, request):
        assert isinstance(request, oss.PutObjectRequest)
        self.requests.append(request)
        self.objects[(request.bucket, request.key)] = bytes(request.body)

    def get_object(self, request):
        assert isinstance(request, oss.GetObjectRequest)
        self.requests.append(request)
        data = self.objects.get((request.bucket, request.key))
        if data is None:
            raise oss_error("GetObject", 404, "NoSuchKey")
        return SimpleNamespace(body=FakeBody(data))

    def delete_object(self, request):
        assert isinstance(request, oss.DeleteObjectRequest)
        self.requests.append(request)
        self.objects.pop((request.bucket, request.key), None)

    def list_objects_v2_paginator(self):
        return SimpleNamespace(iter_page=self._pages)

    def _pages(self, request):
        assert isinstance(request, oss.ListObjectsV2Request)
        self.requests.append(request)
        keys = sorted(k for b, k in self.objects if b == request.bucket
                      and k.startswith(request.prefix))
        for i in range(0, max(len(keys), 1), self.PAGE):
            yield SimpleNamespace(contents=[SimpleNamespace(key=k) for k in keys[i:i + self.PAGE]]
                                  or None)

    def delete_multiple_objects(self, request):
        assert isinstance(request, oss.DeleteMultipleObjectsRequest)
        self.requests.append(request)
        for o in request.delete.objects:
            self.objects.pop((request.bucket, o.key), None)


class FakeBody:
    def __init__(self, data):
        self.data, self.closed = data, False

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.closed = True

    def read(self):
        return self.data


@pytest.fixture(params=["local", "oss"])
def backend(request, tmp_path):
    if request.param == "local":
        return LocalPhotoStorage(tmp_path)
    return oss_backend.OssPhotoStorage(FakeOssClient(), "mirror-photos")


# ── Contract: both backends ────────────────────────────────────────────────────

def test_put_then_get_returns_the_bytes(backend):
    run(backend.put(photo_key(U1, P1), b"\xff\xd8 photo"))
    assert run(backend.get(photo_key(U1, P1))) == b"\xff\xd8 photo"


def test_put_replaces(backend):
    run(backend.put(photo_key(U1, P1), b"old"))
    run(backend.put(photo_key(U1, P1), b"new"))
    assert run(backend.get(photo_key(U1, P1))) == b"new"


def test_get_of_a_missing_photo_raises_not_found(backend):
    with pytest.raises(PhotoNotFoundError):
        run(backend.get(photo_key(U1, P1)))


def test_delete_removes_and_is_quiet_when_already_gone(backend):
    run(backend.put(photo_key(U1, P1), b"x"))
    run(backend.delete(photo_key(U1, P1)))
    run(backend.delete(photo_key(U1, P1)))
    with pytest.raises(PhotoNotFoundError):
        run(backend.get(photo_key(U1, P1)))


def test_delete_prefix_removes_one_users_photos_only(backend):
    other = "11111111-1111-1111-1111-1111111111aa"        # shares U1's first characters
    run(backend.put(photo_key(U1, P1), b"1"))
    run(backend.put(photo_key(U1, P2), b"2"))
    run(backend.put(f"{user_prefix(U1)}nested/{P1}.jpg", b"3"))
    run(backend.put(photo_key(U2, P1), b"keep"))
    run(backend.put(photo_key(other, P1), b"keep too"))

    assert run(backend.delete_prefix(user_prefix(U1))) == 3
    for key in (photo_key(U1, P1), photo_key(U1, P2), f"{user_prefix(U1)}nested/{P1}.jpg"):
        with pytest.raises(PhotoNotFoundError):
            run(backend.get(key))
    assert run(backend.get(photo_key(U2, P1))) == b"keep"
    assert run(backend.get(photo_key(other, P1))) == b"keep too"
    assert run(backend.delete_prefix(user_prefix(U1))) == 0


def test_every_method_refuses_unsafe_keys(backend):
    for call in (lambda: backend.put("../x.jpg", b""), lambda: backend.get("/x.jpg"),
                 lambda: backend.delete("a//b"), lambda: backend.delete_prefix("photos")):
        with pytest.raises(ValueError):
            run(call())


# ── Local backend ──────────────────────────────────────────────────────────────

def test_local_files_sit_at_their_key_under_the_root(tmp_path):
    store = LocalPhotoStorage(tmp_path / "uploads")
    run(store.put(photo_key(U1, P1), b"x"))
    assert (tmp_path / "uploads" / "photos" / U1 / f"{P1}.jpg").read_bytes() == b"x"
    run(store.delete_prefix(user_prefix(U1)))
    assert not (tmp_path / "uploads" / "photos" / U1).exists()
    assert (tmp_path / "uploads" / "photos").is_dir()


# ── OSS backend ────────────────────────────────────────────────────────────────

def test_oss_put_is_encrypted_private_and_in_the_bucket():
    client = FakeOssClient()
    run(oss_backend.OssPhotoStorage(client, "mirror-photos").put(photo_key(U1, P1), b"x"))
    (req,) = client.requests
    assert (req.bucket, req.key, req.body) == ("mirror-photos", photo_key(U1, P1), b"x")
    assert req.server_side_encryption == "AES256"
    assert req.acl is None                         # the object keeps the private bucket's ACL


def test_oss_get_closes_the_body():
    client = FakeOssClient()
    store = oss_backend.OssPhotoStorage(client, "b")
    run(store.put(photo_key(U1, P1), b"x"))
    body = FakeBody(b"x")
    client.get_object = lambda request: SimpleNamespace(body=body)
    assert run(store.get(photo_key(U1, P1))) == b"x" and body.closed


def test_oss_errors_other_than_a_missing_key_are_raised():
    client = FakeOssClient()

    def denied(request):
        raise oss_error("GetObject", 403, "AccessDenied")
    client.get_object = denied
    with pytest.raises(oss.exceptions.OperationError):
        run(oss_backend.OssPhotoStorage(client, "b").get(photo_key(U1, P1)))


def test_oss_delete_prefix_lists_by_prefix_and_deletes_in_batches_of_1000():
    client = FakeOssClient()
    client.PAGE = 400
    store = oss_backend.OssPhotoStorage(client, "b")
    for _ in range(1001):
        client.objects[("b", photo_key(U1, str(uuid.uuid4())))] = b""
    client.objects[("b", photo_key(U2, P1))] = b"keep"

    assert run(store.delete_prefix(user_prefix(U1))) == 1001
    lists = [r for r in client.requests if isinstance(r, oss.ListObjectsV2Request)]
    deletes = [r for r in client.requests if isinstance(r, oss.DeleteMultipleObjectsRequest)]
    assert [r.prefix for r in lists] == [user_prefix(U1)]
    assert [len(r.delete.objects) for r in deletes] == [1000, 1]
    assert all(r.delete.quiet and r.bucket == "b" for r in deletes)
    assert list(client.objects) == [("b", photo_key(U2, P1))]


# ── Choosing the backend ───────────────────────────────────────────────────────

def settings(**extra):
    return load_settings({"APP_ENV": "development", "JWT_SECRET": "x", **extra})


def test_build_storage_local_uses_upload_dir(tmp_path):
    store = storage.build_storage(settings(UPLOAD_DIR=str(tmp_path)))
    assert isinstance(store, LocalPhotoStorage) and store.root == tmp_path
    assert storage.build_storage(settings()).root.as_posix() == "uploads"


def test_build_storage_oss_makes_no_network_call_and_uses_the_ram_role(monkeypatch):
    made = []

    class FakeCredentialsClient:
        def __init__(self, config):
            made.append(config)

        def get_credential(self):
            return SimpleNamespace(access_key_id="STS.id", access_key_secret="secret",
                                   security_token="token")
    monkeypatch.setattr(oss_backend, "CredentialsClient", FakeCredentialsClient)

    store = storage.build_storage(settings(
        STORAGE_BACKEND="oss", OSS_REGION="cn-hangzhou", OSS_BUCKET="mirror-photos",
        OSS_ENDPOINT="oss-cn-hangzhou-internal.aliyuncs.com", OSS_RAM_ROLE_NAME="mirror-api"))
    assert isinstance(store, oss_backend.OssPhotoStorage) and store.bucket == "mirror-photos"
    assert made == []                              # credentials are fetched on first use

    creds = oss_backend.ram_role_credentials("mirror-api")()
    assert (made[0].type, made[0].role_name) == ("ecs_ram_role", "mirror-api")
    assert (creds.access_key_id, creds.access_key_secret, creds.security_token) == \
        ("STS.id", "secret", "token")


def test_get_storage_is_built_once_from_the_settings(monkeypatch, tmp_path):
    import config
    monkeypatch.setenv("UPLOAD_DIR", str(tmp_path))
    monkeypatch.delenv("STORAGE_BACKEND", raising=False)
    config.settings.cache_clear()
    storage.get_storage.cache_clear()
    try:
        first = storage.get_storage()
        assert first is storage.get_storage() and first.root == tmp_path
    finally:
        config.settings.cache_clear()
        storage.get_storage.cache_clear()
