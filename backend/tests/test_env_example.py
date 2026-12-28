"""Every environment variable the backend reads is listed in backend/.env.example, so a
deployment copied from it misses nothing."""

import re
from pathlib import Path

BACKEND = Path(__file__).resolve().parents[1]
SKIP_DIRS = {"tests", "__pycache__", "uploads", "migrations"}

READ = re.compile(
    r"""(?:getenv|environ\.get)\(\s*["']([A-Z][A-Z0-9_]*)["']"""
    r"""|environ\[\s*["']([A-Z][A-Z0-9_]*)["']\s*\]""")
LISTED = re.compile(r"^([A-Z][A-Z0-9_]*)=", re.MULTILINE)


def source_files():
    def walk(d: Path):
        for p in sorted(d.iterdir()):
            if p.is_dir():
                if p.name not in SKIP_DIRS and not (p / "pyvenv.cfg").exists():
                    yield from walk(p)
            elif p.suffix == ".py":
                yield p
    return list(walk(BACKEND))


def names_read() -> dict[str, set[str]]:
    found: dict[str, set[str]] = {}
    for f in source_files():
        for m in READ.finditer(f.read_text(encoding="utf-8")):
            found.setdefault(m.group(1) or m.group(2), set()).add(
                f.relative_to(BACKEND).as_posix())
    return found


def test_the_scan_sees_the_backend():
    files = {f.relative_to(BACKEND).as_posix() for f in source_files()}
    assert {"main.py", "config.py", "database.py", "auth/service.py"} <= files
    assert not any(f.startswith(("tests/", "venv/", "fastapi/")) for f in files)
    read = names_read()
    assert {"APP_ENV", "JWT_SECRET", "DATABASE_URL", "AUTH_SEND_LIMIT_IP_PER_HOUR"} <= set(read)
    assert "database.py" in read["DATABASE_URL"]          # read across a line break


def test_every_variable_read_is_in_env_example():
    listed = set(LISTED.findall((BACKEND / ".env.example").read_text(encoding="utf-8")))
    missing = {name: sorted(files) for name, files in names_read().items() if name not in listed}
    assert not missing, f"add to backend/.env.example: {missing}"
