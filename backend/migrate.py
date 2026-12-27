"""
Versioned database migrations: numbered SQL files in backend/migrations/, recorded in the
schema_migrations table.

Usage (from backend/; DATABASE_URL from the environment or backend/.env):
  python -m migrate status     # applied, pending and unknown migrations
  python -m migrate up         # apply the pending migrations, in order
  python -m migrate baseline   # once, for a database created before migrations existed:
                               # record it as being at 0001 without running 0001

Rules:
- Files are named NNNN_short_name.sql (lowercase, digits, underscores), numbered 0001, 0002,
  … with no gaps or duplicates.
- An applied file is never edited. Its checksum is recorded, and `up` refuses to run if it
  changed; change the schema in a new file instead.
- Each file runs in one transaction together with its schema_migrations row, so a failing
  file leaves nothing behind. Write files without BEGIN/COMMIT.
- Runs are serialized with a Postgres advisory lock, so two runners never overlap.
- The backend never migrates on startup: it refuses to start when migrations are pending
  and warns when the database is ahead (check_at_startup).
"""

import argparse
import asyncio
import difflib
import hashlib
import logging
import os
import re
import sys
import uuid
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import urlsplit, urlunsplit

import asyncpg

MIGRATIONS_DIR = Path(__file__).resolve().parent / "migrations"
DEFAULT_DATABASE_URL = "postgresql://mirror:mirror@localhost/mirror_db"   # as database.py
LOCK_KEY = 0x3D4D_4947   # pg_advisory_lock key for migration runs

_FILE_NAME = re.compile(r"^(\d{4})_([a-z0-9_]+)\.sql$")

_CREATE_TABLE = """
CREATE TABLE IF NOT EXISTS schema_migrations (
    version    INTEGER     PRIMARY KEY,
    name       TEXT        NOT NULL,
    checksum   TEXT        NOT NULL,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
)
"""
_RECORD = "INSERT INTO schema_migrations (version, name, checksum) VALUES ($1, $2, $3)"

log = logging.getLogger("migrate")


class MigrationError(Exception):
    """The migrations or the database are not in a state this tool will act on."""


@dataclass(frozen=True)
class Migration:
    version: int
    name: str        # the file name, e.g. 0001_baseline.sql
    sql: str
    checksum: str


@dataclass(frozen=True)
class State:
    tracked: bool                    # schema_migrations exists
    applied: list[int]               # versions recorded in the database
    pending: list[Migration]         # files not recorded yet, in order
    unknown: list[int]               # recorded, but no such file here: the database is ahead
    changed: list[Migration]         # recorded with a different checksum: the file was edited


def checksum(data: bytes) -> str:
    """SHA-256 of a file's bytes with CRLF read as LF, so a Windows checkout made before
    .gitattributes (CRLF) gives the same checksum as the repository (LF)."""
    return hashlib.sha256(data.replace(b"\r\n", b"\n")).hexdigest()


def load_migrations(directory: Path = MIGRATIONS_DIR) -> list[Migration]:
    """The migration files in version order. Other files in the directory are ignored."""
    migrations = []
    for path in directory.iterdir():
        if path.suffix != ".sql":
            continue
        match = _FILE_NAME.match(path.name)
        if not match:
            raise MigrationError(
                f"bad migration file name {path.name!r}: expected NNNN_short_name.sql")
        data = path.read_bytes()
        migrations.append(Migration(int(match.group(1)), path.name, data.decode("utf-8"),
                                    checksum(data)))
    migrations.sort(key=lambda m: (m.version, m.name))
    versions = [m.version for m in migrations]
    if versions != list(range(1, len(versions) + 1)):
        raise MigrationError(
            "migration files must be numbered 0001, 0002, … with no gaps or duplicates; "
            f"found {[m.name for m in migrations]}")
    return migrations


async def _has_tables(conn: asyncpg.Connection) -> bool:
    return await conn.fetchval(
        "SELECT EXISTS (SELECT 1 FROM pg_tables"
        " WHERE schemaname = 'public' AND tablename <> 'schema_migrations')")


async def get_state(conn: asyncpg.Connection, migrations: list[Migration]) -> State:
    tracked = await conn.fetchval("SELECT to_regclass('public.schema_migrations') IS NOT NULL")
    recorded = {}
    if tracked:
        rows = await conn.fetch("SELECT version, checksum FROM schema_migrations")
        recorded = {r["version"]: r["checksum"] for r in rows}
    by_version = {m.version: m for m in migrations}
    return State(
        tracked=tracked,
        applied=sorted(recorded),
        pending=[m for m in migrations if m.version not in recorded],
        unknown=sorted(v for v in recorded if v not in by_version),
        changed=[by_version[v] for v in sorted(recorded)
                 if v in by_version and by_version[v].checksum != recorded[v]],
    )


def _refuse_if_inconsistent(state: State) -> None:
    if state.unknown:
        raise MigrationError(
            f"the database has migration(s) {state.unknown} that this code doesn't have "
            "(it is ahead of this branch); switch to code that has them")
    if state.changed:
        raise MigrationError(
            f"applied migration file(s) {[m.name for m in state.changed]} were edited after "
            "they ran; restore them and put the change in a new file")


async def up(conn: asyncpg.Connection, migrations: list[Migration]) -> list[Migration]:
    """Apply the pending migrations in order; returns the ones applied."""
    await conn.execute("SELECT pg_advisory_lock($1)", LOCK_KEY)
    try:
        state = await get_state(conn, migrations)
        _refuse_if_inconsistent(state)
        if not state.applied and await _has_tables(conn):
            raise MigrationError(
                "the database already has tables but no recorded migrations; if it was "
                "created before migrations existed, run `python -m migrate baseline` once")
        await conn.execute(_CREATE_TABLE)
        done = []
        for m in state.pending:
            async with conn.transaction():
                await conn.execute(m.sql)
                await conn.execute(_RECORD, m.version, m.name, m.checksum)
            done.append(m)
        return done
    finally:
        await conn.execute("SELECT pg_advisory_unlock($1)", LOCK_KEY)


async def check_at_startup(conn: asyncpg.Connection,
                           migrations: list[Migration] | None = None) -> None:
    """Called by main.py before the backend serves requests. Raises MigrationError when the
    database is behind this code (pending migrations, or no schema_migrations table), so the
    backend refuses to start; logs a warning when it is ahead (it has versions this code
    doesn't). Never changes the database."""
    if migrations is None:
        migrations = load_migrations()
    state = await get_state(conn, migrations)
    if not state.tracked:
        raise MigrationError(
            "the database has no schema_migrations table. Run `python -m migrate up` in "
            "backend/ with the same DATABASE_URL (or `python -m migrate baseline` once, for a "
            "database created before migrations existed), then start the backend again")
    if state.pending:
        raise MigrationError(
            f"the database is behind this code: {len(state.pending)} pending migration(s) "
            f"({', '.join(m.name for m in state.pending)}). Run `python -m migrate up` in "
            "backend/ with the same DATABASE_URL, then start the backend again")
    if state.unknown:
        log.warning("the database is ahead of this code: it has migration(s) %s that this "
                    "code doesn't have", state.unknown)


# ── Baseline ─────────────────────────────────────────────────────────────────────

_SNAPSHOT = """
SELECT format('column %s.%s #%s %s %s default=%s', relname, attname, ordinal, coltype,
              nullability, coalesce(def, '')) AS item
FROM (
    SELECT c.relname, a.attname, format_type(a.atttypid, a.atttypmod) AS coltype,
           CASE WHEN a.attnotnull THEN 'not null' ELSE 'null' END AS nullability,
           pg_get_expr(d.adbin, d.adrelid) AS def,
           row_number() OVER (PARTITION BY c.oid ORDER BY a.attnum) AS ordinal
    FROM pg_attribute a
    JOIN pg_class c ON c.oid = a.attrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum
    WHERE n.nspname = 'public' AND c.relkind IN ('r', 'v', 'm', 'p', 'f')
      AND a.attnum > 0 AND NOT a.attisdropped
      AND c.relname <> 'schema_migrations'
) cols
UNION ALL
SELECT format('relation %s kind=%s', c.relname, c.relkind)
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname NOT IN ('schema_migrations', 'schema_migrations_pkey')
UNION ALL
SELECT format('constraint %s.%s %s', c.relname, con.conname, pg_get_constraintdef(con.oid))
FROM pg_constraint con
JOIN pg_class c ON c.oid = con.conrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname <> 'schema_migrations'
UNION ALL
SELECT format('index %s', indexdef) FROM pg_indexes
WHERE schemaname = 'public' AND tablename <> 'schema_migrations'
UNION ALL
SELECT format('view %s %s', viewname, definition) FROM pg_views WHERE schemaname = 'public'
UNION ALL
SELECT format('trigger %s', pg_get_triggerdef(t.oid))
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND NOT t.tgisinternal
UNION ALL
SELECT format('function %s(%s)', p.proname, pg_get_function_identity_arguments(p.oid))
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND NOT EXISTS (SELECT 1 FROM pg_depend dep
                  WHERE dep.objid = p.oid AND dep.deptype = 'e')   -- not an extension's
UNION ALL
SELECT format('extension %s', extname) FROM pg_extension
"""


async def snapshot(conn: asyncpg.Connection) -> list[str]:
    """The public schema as sorted text lines (tables, columns in order, types, defaults,
    constraints, indexes, views, triggers, functions, extensions), without
    schema_migrations. Two databases with the same snapshot have the same schema."""
    return sorted(r["item"] for r in await conn.fetch(_SNAPSHOT))


def _url_for_database(url: str, name: str) -> str:
    return urlunsplit(urlsplit(url)._replace(path=f"/{name}"))


async def snapshot_of(sql: str, url: str) -> list[str]:
    """The snapshot of a throwaway database (on the same server as `url`) built from `sql`.
    The throwaway database is dropped afterwards."""
    conn = await asyncpg.connect(url)
    try:
        base = await conn.fetchval("SELECT current_database()")
        name = f"{base[:40]}_migref_{uuid.uuid4().hex[:8]}"
        await conn.execute(f'CREATE DATABASE "{name}"')
        try:
            ref = await asyncpg.connect(_url_for_database(url, name))
            try:
                await ref.execute(sql)
                return await snapshot(ref)
            finally:
                await ref.close()
        finally:
            await conn.execute(f'DROP DATABASE IF EXISTS "{name}"')
    finally:
        await conn.close()


async def baseline(url: str, migrations: list[Migration]) -> None:
    """Record an existing database as being at 0001 without running 0001. Refuses unless
    its schema is exactly what 0001 builds (compared in a throwaway database)."""
    first = migrations[0]
    conn = await asyncpg.connect(url)
    try:
        await conn.execute("SELECT pg_advisory_lock($1)", LOCK_KEY)
        try:
            state = await get_state(conn, migrations)
            if state.tracked:
                raise MigrationError("schema_migrations already exists: nothing to baseline")
            if not await _has_tables(conn):
                raise MigrationError("the database is empty: run `python -m migrate up` instead")
            expected = await snapshot_of(first.sql, url)
            actual = await snapshot(conn)
            if actual != expected:
                diff = "\n".join(difflib.unified_diff(
                    expected, actual, f"built by {first.name}", "this database", lineterm=""))
                raise MigrationError(
                    f"the schema differs from {first.name}; nothing was recorded:\n{diff}")
            async with conn.transaction():
                await conn.execute(_CREATE_TABLE)
                await conn.execute(_RECORD, first.version, first.name, first.checksum)
        finally:
            await conn.execute("SELECT pg_advisory_unlock($1)", LOCK_KEY)
    finally:
        await conn.close()


# ── Command line ─────────────────────────────────────────────────────────────────

async def _status(url: str, migrations: list[Migration]) -> None:
    conn = await asyncpg.connect(url)
    try:
        state = await get_state(conn, migrations)
    finally:
        await conn.close()
    if not state.tracked:
        print("No schema_migrations table: run `python -m migrate up` (empty database) or "
              "`python -m migrate baseline` (database created before migrations).")
    changed = {m.version for m in state.changed}
    for m in migrations:
        mark = ("CHANGED" if m.version in changed
                else "applied" if m.version in state.applied else "pending")
        print(f"  {mark:8} {m.name}")
    for v in state.unknown:
        print(f"  {'unknown':8} version {v} (recorded in the database, no file here)")


async def _main(command: str) -> None:
    url = os.getenv("DATABASE_URL", DEFAULT_DATABASE_URL)
    migrations = load_migrations()
    if command == "status":
        await _status(url, migrations)
    elif command == "up":
        conn = await asyncpg.connect(url)
        try:
            done = await up(conn, migrations)
        finally:
            await conn.close()
        print("\n".join(f"applied {m.name}" for m in done) or "Already up to date.")
    elif command == "baseline":
        await baseline(url, migrations)
        print(f"Recorded {migrations[0].name} as applied (it was not run).")


def main(argv: list[str] | None = None) -> int:
    from dotenv import load_dotenv
    load_dotenv()

    parser = argparse.ArgumentParser(prog="python -m migrate", description=__doc__.split("\n\n")[0])
    parser.add_argument("command", choices=["status", "up", "baseline"])
    args = parser.parse_args(argv)
    try:
        asyncio.run(_main(args.command))
    except MigrationError as e:
        print(f"migrate: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
