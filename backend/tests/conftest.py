"""
Test-wide settings, applied before any test module imports main.py or auth.service.

main.py refuses to start without APP_ENV and JWT_SECRET (config.py). Tests run as
development with their own signing secret, whatever backend/.env says: load_dotenv()
never overrides a variable that is already set.
"""

import os

os.environ.setdefault("APP_ENV", "development")
os.environ.setdefault("JWT_SECRET", "test-only-secret-" + "x" * 32)
