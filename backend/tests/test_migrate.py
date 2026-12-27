"""
Migration files and checksums (migrate.py), without a database.
The runner against Postgres is covered by tests/integration/test_migrations.py.
"""

import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import migrate  # noqa: E402
from migrate import MigrationError, checksum, load_migrations  # noqa: E402


def write(directory: Path, name: str, sql: str = "SELECT 1;") -> None:
    (directory / name).write_bytes(sql.encode("utf-8"))


def test_the_repository_migrations_load_in_order_from_the_baseline():
    migrations = load_migrations()
    assert migrations[0].version == 1
    assert migrations[0].name == "0001_baseline.sql"
    assert [m.version for m in migrations] == list(range(1, len(migrations) + 1))
    assert "CREATE TABLE users" in migrations[0].sql


def test_files_load_in_version_order_with_their_checksums(tmp_path):
    write(tmp_path, "0002_second.sql", "SELECT 2;")
    write(tmp_path, "0001_first.sql", "SELECT 1;")
    write(tmp_path, "0003_third_step.sql", "SELECT 3;")
    migrations = load_migrations(tmp_path)
    assert [(m.version, m.name) for m in migrations] == [
        (1, "0001_first.sql"), (2, "0002_second.sql"), (3, "0003_third_step.sql")]
    assert migrations[1].sql == "SELECT 2;"
    assert migrations[1].checksum == checksum(b"SELECT 2;")


def test_other_files_are_ignored(tmp_path):
    write(tmp_path, "0001_first.sql")
    (tmp_path / "README.md").write_text("notes")
    (tmp_path / "0002_draft.sql.bak").write_text("SELECT 2;")
    assert [m.name for m in load_migrations(tmp_path)] == ["0001_first.sql"]


def test_an_empty_directory_has_no_migrations(tmp_path):
    assert load_migrations(tmp_path) == []


@pytest.mark.parametrize("name", [
    "1_first.sql", "0001-first.sql", "0001_First.sql", "0001_.sql", "0001 first.sql",
    "00001_first.sql", "first.sql",
])
def test_a_badly_named_sql_file_is_refused(tmp_path, name):
    write(tmp_path, name)
    with pytest.raises(MigrationError, match="bad migration file name"):
        load_migrations(tmp_path)


@pytest.mark.parametrize("names", [
    ["0002_second.sql"],                                   # does not start at 1
    ["0001_first.sql", "0003_third.sql"],                  # gap
    ["0001_first.sql", "0002_a.sql", "0002_b.sql"],        # duplicate number
])
def test_numbers_must_run_from_1_without_gaps_or_duplicates(tmp_path, names):
    for n in names:
        write(tmp_path, n)
    with pytest.raises(MigrationError, match="no gaps or duplicates"):
        load_migrations(tmp_path)


def test_checksum_reads_crlf_as_lf_but_sees_any_other_change():
    lf = b"CREATE TABLE t (id INT);\nSELECT 1;\n"
    assert checksum(lf) == checksum(lf.replace(b"\n", b"\r\n"))
    assert checksum(lf) != checksum(lf + b"\n")
    assert checksum(lf) != checksum(lf.replace(b"INT", b"BIGINT"))


def test_crlf_and_lf_copies_of_a_file_get_the_same_checksum(tmp_path):
    a, b = tmp_path / "a", tmp_path / "b"
    a.mkdir(); b.mkdir()
    (a / "0001_first.sql").write_bytes(b"SELECT 1;\nSELECT 2;\n")
    (b / "0001_first.sql").write_bytes(b"SELECT 1;\r\nSELECT 2;\r\n")
    assert load_migrations(a)[0].checksum == load_migrations(b)[0].checksum


def test_the_command_line_rejects_unknown_commands(capsys):
    with pytest.raises(SystemExit):
        migrate.main(["drop"])
    assert "invalid choice" in capsys.readouterr().err
