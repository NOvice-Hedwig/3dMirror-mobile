"""
STORAGE_BACKEND=oss: Aliyun OSS through Aliyun's official SDK (alibabacloud-oss-v2).

- The bucket is private. Nothing here makes a URL: no presigning, no public ACL.
- Every object is written with server-side encryption AES256 (x-oss-server-side-encryption),
  on top of the bucket's default encryption, which is set on the bucket itself.
- Credentials come from the ECS instance's RAM role (alibabacloud-credentials, which also
  refreshes them). There is no AccessKey in the configuration. The credentials client is
  created on the first OSS request, so building the backend makes no network call.

The SDK client is synchronous; each call runs in a worker thread.
"""

import asyncio
import threading

import alibabacloud_oss_v2 as oss
from alibabacloud_credentials.client import Client as CredentialsClient
from alibabacloud_credentials.models import Config as CredentialsConfig

from .base import PhotoNotFoundError, check_key, check_prefix

SERVER_SIDE_ENCRYPTION = "AES256"
DELETE_BATCH = 1000            # most keys one DeleteMultipleObjects request accepts


def ram_role_credentials(role_name: str | None):
    """An SDK credentials function backed by the ECS RAM role (role_name None: the role
    attached to the instance, read from the metadata service)."""
    lock = threading.Lock()
    client = None

    def credentials() -> oss.credentials.Credentials:
        nonlocal client
        with lock:
            if client is None:
                client = CredentialsClient(CredentialsConfig(type="ecs_ram_role",
                                                             role_name=role_name))
        c = client.get_credential()
        return oss.credentials.Credentials(access_key_id=c.access_key_id,
                                           access_key_secret=c.access_key_secret,
                                           security_token=c.security_token)
    return credentials


def build_client(*, region: str, endpoint: str | None, ram_role_name: str | None) -> oss.Client:
    cfg = oss.config.load_default()
    cfg.region = region
    if endpoint:
        cfg.endpoint = endpoint
    cfg.credentials_provider = oss.credentials.CredentialsProviderFunc(
        func=ram_role_credentials(ram_role_name))
    return oss.Client(cfg)


def _is_missing(error: oss.exceptions.OperationError) -> bool:
    cause = error.unwrap()
    return isinstance(cause, oss.exceptions.ServiceError) and cause.code == "NoSuchKey"


class OssPhotoStorage:
    def __init__(self, client, bucket: str):
        self._client = client
        self.bucket = bucket

    async def put(self, key: str, data: bytes) -> None:
        check_key(key)
        await asyncio.to_thread(self._client.put_object, oss.PutObjectRequest(
            bucket=self.bucket, key=key, body=data,
            server_side_encryption=SERVER_SIDE_ENCRYPTION))

    async def get(self, key: str) -> bytes:
        check_key(key)

        def read() -> bytes:
            try:
                result = self._client.get_object(
                    oss.GetObjectRequest(bucket=self.bucket, key=key))
            except oss.exceptions.OperationError as e:
                if _is_missing(e):
                    raise PhotoNotFoundError(key) from None
                raise
            with result.body as body:
                return body.read()
        return await asyncio.to_thread(read)

    async def delete(self, key: str) -> None:
        check_key(key)                 # OSS answers 204 for a key that isn't there
        await asyncio.to_thread(self._client.delete_object,
                                oss.DeleteObjectRequest(bucket=self.bucket, key=key))

    async def delete_prefix(self, prefix: str) -> int:
        check_prefix(prefix)

        def remove() -> int:
            keys = []
            pages = self._client.list_objects_v2_paginator().iter_page(
                oss.ListObjectsV2Request(bucket=self.bucket, prefix=prefix))
            for page in pages:
                keys += [o.key for o in page.contents or []]
            for i in range(0, len(keys), DELETE_BATCH):
                self._client.delete_multiple_objects(oss.DeleteMultipleObjectsRequest(
                    bucket=self.bucket,
                    delete=oss.Delete(objects=[oss.ObjectIdentifier(key=k)
                                               for k in keys[i:i + DELETE_BATCH]],
                                      quiet=True)))
            return len(keys)
        return await asyncio.to_thread(remove)
