"""
migrate.py against Postgres: up, baseline and the refusals, each in a throwaway database
created next to 3dmirror_test and dropped afterwards. 3dmirror_test itself is only read.

Skipped unless INTEGRATION_DATABASE_URL points at the disposable 3dmirror_test database:
  INTEGRATION_DATABASE_URL=postgresql://mirror:mirror@localhost:5432/3dmirror_test \
  pytest tests/integration/test_migrations.py -v
"""

import asyncio
import sys
import os
import uuid
from pathlib import Path
from urllib.parse import urlsplit, urlunsplit

import asyncpg
import pytest

BACKEND = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(BACKEND))

import migrate  # noqa: E402
from migrate import MigrationError  # noqa: E402

DB_URL = os.getenv("INTEGRATION_DATABASE_URL")
EXPECTED_DB = "3dmirror_test"

pytestmark = pytest.mark.skipif(
    not DB_URL, reason="INTEGRATION_DATABASE_URL not set; needs a disposable Postgres database")


def run(coro):
    return asyncio.run(coro)


async def _fetch(url: str, sql: str, *args):
    conn = await asyncpg.connect(url)
    try:
        return await conn.fetch(sql, *args)
    finally:
        await conn.close()


async def _execute(url: str, sql: str):
    conn = await asyncpg.connect(url)
    try:
        await conn.execute(sql)
    finally:
        await conn.close()


async def _up(url: str, migrations):
    conn = await asyncpg.connect(url)
    try:
        return await migrate.up(conn, migrations)
    finally:
        await conn.close()


async def _state(url: str, migrations):
    conn = await asyncpg.connect(url)
    try:
        return await migrate.get_state(conn, migrations)
    finally:
        await conn.close()


async def _snapshot(url: str):
    conn = await asyncpg.connect(url)
    try:
        return await migrate.snapshot(conn)
    finally:
        await conn.close()


def recorded(url: str) -> list[tuple]:
    return [tuple(r) for r in run(_fetch(
        url, "SELECT version, name, checksum FROM schema_migrations ORDER BY version"))]


def tables(url: str) -> set[str]:
    return {r["tablename"] for r in run(_fetch(
        url, "SELECT tablename FROM pg_tables WHERE schemaname = 'public'"))}


@pytest.fixture(scope="module", autouse=True)
def only_next_to_the_test_database():
    name = run(_fetch(DB_URL, "SELECT current_database() AS d"))[0]["d"]
    assert name == EXPECTED_DB, f"refusing to run: INTEGRATION_DATABASE_URL must point at {EXPECTED_DB}"


@pytest.fixture
def fresh_db():
    """An empty throwaway database; yields its URL."""
    name = f"3dmirror_migtest_{uuid.uuid4().hex[:8]}"
    run(_execute(DB_URL, f'CREATE DATABASE "{name}"'))
    try:
        yield urlunsplit(urlsplit(DB_URL)._replace(path=f"/{name}"))
    finally:
        run(_execute(DB_URL, f'DROP DATABASE IF EXISTS "{name}"'))


def files(tmp_path: Path, contents: dict[str, str]):
    for name, sql in contents.items():
        (tmp_path / name).write_text(sql, encoding="utf-8")
    return migrate.load_migrations(tmp_path)


# ── up ───────────────────────────────────────────────────────────────────────────

def test_up_builds_an_empty_database_and_records_each_file(fresh_db):
    migrations = migrate.load_migrations()
    done = run(_up(fresh_db, migrations))
    assert [m.name for m in done] == [m.name for m in migrations]
    assert recorded(fresh_db) == [(m.version, m.name, m.checksum) for m in migrations]
    assert {"users", "sessions", "supplement_plan_items", "body_analyses"} <= tables(fresh_db)


def test_up_a_second_time_applies_nothing(fresh_db):
    migrations = migrate.load_migrations()
    run(_up(fresh_db, migrations))
    before = recorded(fresh_db)
    assert run(_up(fresh_db, migrations)) == []
    assert recorded(fresh_db) == before


def test_a_database_built_by_up_has_the_test_databases_schema(fresh_db):
    run(_up(fresh_db, migrate.load_migrations()))
    assert run(_snapshot(fresh_db)) == run(_snapshot(DB_URL))


def test_0002_adds_the_disabled_status_and_still_refuses_others(fresh_db):
    run(_up(fresh_db, migrate.load_migrations()))
    user = run(_fetch(fresh_db, "INSERT INTO users (phone) VALUES ('+8613800000000') RETURNING id"))
    uid = user[0]["id"]

    async def insert(status: str, waist: float | None = None):
        conn = await asyncpg.connect(fresh_db)
        try:
            await conn.execute(
                "INSERT INTO body_analyses (user_id, status, photo_ids, waist_norm)"
                " VALUES ($1, $2, '{}', $3)", uid, status, waist)
        finally:
            await conn.close()

    for status in ("disabled", "unavailable", "failed"):
        run(insert(status))
    run(insert("ok", 0.5))
    with pytest.raises(asyncpg.CheckViolationError, match="body_analyses_status_check"):
        run(insert("off"))
    # Like every status but 'ok', a disabled row carries no values.
    with pytest.raises(asyncpg.CheckViolationError, match="body_analyses_values_match_status"):
        run(insert("disabled", 0.5))


def test_0003_renames_file_path_to_storage_key_keeping_the_values(fresh_db):
    migrations = migrate.load_migrations()
    before = [m for m in migrations if m.version < 3]
    run(_up(fresh_db, before))
    uid = run(_fetch(fresh_db, "INSERT INTO users (phone) VALUES ('+8613800000000') RETURNING id"))[0]["id"]
    run(_execute(fresh_db, f"INSERT INTO body_photos (user_id, angle, file_path)"
                           f" VALUES ('{uid}', 'front', 'uploads/old.jpg')"))

    assert [m.name for m in run(_up(fresh_db, migrations))] == ["0003_body_photos_storage_key.sql"]
    columns = {r["column_name"] for r in run(_fetch(
        fresh_db, "SELECT column_name FROM information_schema.columns"
                  " WHERE table_name = 'body_photos'"))}
    assert "storage_key" in columns and "file_path" not in columns
    assert [r["storage_key"] for r in run(_fetch(fresh_db, "SELECT storage_key FROM body_photos"))] \
        == ["uploads/old.jpg"]


def test_up_applies_only_the_new_files_in_order(fresh_db, tmp_path):
    first = files(tmp_path, {"0001_a.sql": "CREATE TABLE a (id INT);"})
    run(_up(fresh_db, first))
    both = files(tmp_path, {"0002_b.sql": "CREATE TABLE b (id INT); INSERT INTO a VALUES (2);"})
    done = run(_up(fresh_db, both))
    assert [m.name for m in done] == ["0002_b.sql"]
    assert [v for v, *_ in recorded(fresh_db)] == [1, 2]
    assert [r["id"] for r in run(_fetch(fresh_db, "SELECT id FROM a"))] == [2]


def test_a_failing_file_leaves_nothing_behind(fresh_db, tmp_path):
    migrations = files(tmp_path, {
        "0001_a.sql": "CREATE TABLE a (id INT);",
        "0002_bad.sql": "CREATE TABLE b (id INT); INSERT INTO b VALUES ('not a number');",
    })
    with pytest.raises(asyncpg.InvalidTextRepresentationError):
        run(_up(fresh_db, migrations))
    assert [v for v, *_ in recorded(fresh_db)] == [1]
    assert tables(fresh_db) == {"a", "schema_migrations"}     # b was rolled back
    # Fixed file: the next run applies it.
    fixed = files(tmp_path, {"0002_bad.sql": "CREATE TABLE b (id INT);"})
    assert [m.name for m in run(_up(fresh_db, fixed))] == ["0002_bad.sql"]


def test_an_edited_applied_file_is_refused(fresh_db, tmp_path):
    run(_up(fresh_db, files(tmp_path, {"0001_a.sql": "CREATE TABLE a (id INT);"})))
    edited = files(tmp_path, {"0001_a.sql": "CREATE TABLE a (id BIGINT);",
                              "0002_b.sql": "CREATE TABLE b (id INT);"})
    with pytest.raises(MigrationError, match="were edited"):
        run(_up(fresh_db, edited))
    assert [v for v, *_ in recorded(fresh_db)] == [1]
    assert "b" not in tables(fresh_db)
    state = run(_state(fresh_db, edited))
    assert [m.name for m in state.changed] == ["0001_a.sql"]


def test_a_crlf_copy_of_an_applied_file_is_not_an_edit(fresh_db, tmp_path):
    run(_up(fresh_db, files(tmp_path, {"0001_a.sql": "CREATE TABLE a (id INT);\nSELECT 1;\n"})))
    (tmp_path / "0001_a.sql").write_bytes(b"CREATE TABLE a (id INT);\r\nSELECT 1;\r\n")
    assert run(_up(fresh_db, migrate.load_migrations(tmp_path))) == []


def test_a_database_ahead_of_the_code_is_refused(fresh_db, tmp_path):
    two = files(tmp_path, {"0001_a.sql": "CREATE TABLE a (id INT);",
                           "0002_b.sql": "CREATE TABLE b (id INT);"})
    run(_up(fresh_db, two))
    (tmp_path / "0002_b.sql").unlink()
    one = migrate.load_migrations(tmp_path)
    assert run(_state(fresh_db, one)).unknown == [2]
    with pytest.raises(MigrationError, match=r"\[2\].*ahead"):
        run(_up(fresh_db, one))


def test_up_refuses_an_untracked_database_that_already_has_tables(fresh_db):
    run(_execute(fresh_db, "CREATE TABLE users (id INT)"))
    with pytest.raises(MigrationError, match="migrate baseline"):
        run(_up(fresh_db, migrate.load_migrations()))
    assert tables(fresh_db) == {"users"}


def test_two_runners_at_once_apply_each_file_once(fresh_db, tmp_path):
    migrations = files(tmp_path, {
        "0001_a.sql": "CREATE TABLE a (id INT); SELECT pg_sleep(0.5);",
        "0002_b.sql": "CREATE TABLE b (id INT);",
    })

    async def both():
        return await asyncio.gather(_up(fresh_db, migrations), _up(fresh_db, migrations))

    first, second = run(both())
    assert sorted([len(first), len(second)]) == [0, 2]
    assert [v for v, *_ in recorded(fresh_db)] == [1, 2]


# ── baseline ─────────────────────────────────────────────────────────────────────

def _build_without_recording(url: str):
    """A database as created before migrations existed: 0001's schema, no schema_migrations."""
    run(_execute(url, migrate.load_migrations()[0].sql))


def test_baseline_records_0001_without_running_it(fresh_db):
    migrations = migrate.load_migrations()
    _build_without_recording(fresh_db)
    run(_execute(fresh_db, "INSERT INTO users (phone) VALUES ('+8613800000000')"))
    before = run(_snapshot(fresh_db))
    run(migrate.baseline(fresh_db, migrations))
    first = migrations[0]
    assert recorded(fresh_db) == [(first.version, first.name, first.checksum)]
    assert run(_snapshot(fresh_db)) == before            # schema unchanged
    assert len(run(_fetch(fresh_db, "SELECT 1 FROM users"))) == 1
    # Afterwards up continues from 0002.
    assert run(_up(fresh_db, migrations)) == [m for m in migrations if m.version > 1]


def test_baseline_refuses_a_schema_that_differs_and_records_nothing(fresh_db):
    _build_without_recording(fresh_db)
    run(_execute(fresh_db, "ALTER TABLE users ADD COLUMN nickname TEXT"))
    with pytest.raises(MigrationError, match=r"differs[\s\S]*column users\.nickname"):
        run(migrate.baseline(fresh_db, migrate.load_migrations()))
    assert "schema_migrations" not in tables(fresh_db)


def test_baseline_sees_a_missing_constraint(fresh_db):
    _build_without_recording(fresh_db)
    run(_execute(fresh_db, "ALTER TABLE diet_logs DROP CONSTRAINT diet_logs_meal_check"))
    with pytest.raises(MigrationError, match="diet_logs_meal_check"):
        run(migrate.baseline(fresh_db, migrate.load_migrations()))


def test_baseline_refuses_an_empty_database(fresh_db):
    with pytest.raises(MigrationError, match="empty"):
        run(migrate.baseline(fresh_db, migrate.load_migrations()))
    assert tables(fresh_db) == set()


def test_baseline_refuses_a_tracked_database(fresh_db):
    migrations = migrate.load_migrations()
    run(_up(fresh_db, migrations))
    with pytest.raises(MigrationError, match="already exists"):
        run(migrate.baseline(fresh_db, migrations))


def test_baseline_leaves_no_reference_database_behind(fresh_db):
    _build_without_recording(fresh_db)
    run(migrate.baseline(fresh_db, migrate.load_migrations()))
    names = [r["datname"] for r in run(_fetch(DB_URL, "SELECT datname FROM pg_database"))]
    assert not [n for n in names if "_migref_" in n]


# ── Startup check (main.py) ──────────────────────────────────────────────────────

async def _check(url: str, migrations=None):
    conn = await asyncpg.connect(url)
    try:
        await migrate.check_at_startup(conn, migrations)
    finally:
        await conn.close()


def test_startup_check_passes_when_up_to_date(fresh_db, caplog):
    run(_up(fresh_db, migrate.load_migrations()))
    run(_check(fresh_db))
    assert not [r for r in caplog.records if r.name == "migrate"]


def test_startup_check_refuses_pending_migrations_and_names_the_command(fresh_db, tmp_path):
    first = files(tmp_path, {"0001_a.sql": "CREATE TABLE a (id INT);"})
    run(_up(fresh_db, first))
    both = files(tmp_path, {"0002_b.sql": "CREATE TABLE b (id INT);"})
    with pytest.raises(MigrationError, match=r"behind.*1 pending.*0002_b\.sql.*python -m migrate up"):
        run(_check(fresh_db, both))
    assert "b" not in tables(fresh_db)          # the check never migrates


def test_startup_check_refuses_an_untracked_database(fresh_db):
    _build_without_recording(fresh_db)
    with pytest.raises(MigrationError, match=r"no schema_migrations.*migrate up.*migrate baseline"):
        run(_check(fresh_db))
    assert "schema_migrations" not in tables(fresh_db)


def test_startup_check_warns_when_the_database_is_ahead(fresh_db, tmp_path, caplog):
    run(_up(fresh_db, files(tmp_path, {"0001_a.sql": "CREATE TABLE a (id INT);",
                                       "0002_b.sql": "CREATE TABLE b (id INT);"})))
    (tmp_path / "0002_b.sql").unlink()
    with caplog.at_level("WARNING", logger="migrate"):
        run(_check(fresh_db, migrate.load_migrations(tmp_path)))
    assert any("ahead" in r.getMessage() and "[2]" in r.getMessage() for r in caplog.records)


def test_the_backend_refuses_to_start_on_a_database_that_is_behind(fresh_db, monkeypatch):
    from fastapi.testclient import TestClient
    import main

    monkeypatch.setenv("DATABASE_URL", fresh_db)          # empty: nothing applied
    with pytest.raises(MigrationError, match="python -m migrate up"):
        with TestClient(main.app):
            pass
    run(_up(fresh_db, migrate.load_migrations()))
    with TestClient(main.app) as client:                  # starts once migrated
        assert client.get("/health").status_code == 200
