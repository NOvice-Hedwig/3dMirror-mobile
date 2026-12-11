-- 3D Mirror — Postgres Schema
-- Run: psql $DATABASE_URL -f migration.sql

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "citext";

-- ── Users ─────────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
    id            UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    phone         TEXT        UNIQUE,
    email         CITEXT      UNIQUE,
    apple_id      TEXT        UNIQUE,
    display_name  TEXT,
    locale        TEXT        NOT NULL DEFAULT 'zh',
    gender        TEXT,
    height_cm     NUMERIC(5,1),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT at_least_one_auth
        CHECK (phone IS NOT NULL OR email IS NOT NULL OR apple_id IS NOT NULL)
);

-- ── Sessions ──────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS sessions (
    id            UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id       UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    body_data     JSONB       NOT NULL,
    avatar_params JSONB       NOT NULL,
    activity_data JSONB,
    thumbnail_url TEXT,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS sessions_user_date
    ON sessions (user_id, created_at DESC);

-- ── Body Photos ───────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS body_photos (
    id           UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id      UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    session_id   UUID        REFERENCES sessions(id) ON DELETE SET NULL,
    angle        TEXT        NOT NULL CHECK (angle IN ('front', 'side', 'back')),
    file_path    TEXT        NOT NULL,
    llm_analysis JSONB,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS body_photos_user
    ON body_photos (user_id, created_at DESC);

-- ── Summary view ──────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW session_summary AS
SELECT
    s.id,
    s.user_id,
    s.created_at,
    (s.body_data->>'weight_kg')::FLOAT     AS weight_kg,
    (s.body_data->>'body_fat_pct')::FLOAT  AS body_fat_pct,
    (s.body_data->>'waist_cm')::FLOAT      AS waist_cm,
    s.activity_data->>'workout_type'        AS workout_type,
    s.thumbnail_url
FROM sessions s;

-- ── Workout Logs ──────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS workout_logs (
    id             UUID        DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id        UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    logged_at      TIMESTAMPTZ DEFAULT NOW(),
    type           TEXT        NOT NULL,
    sub_type       TEXT        NOT NULL,
    duration_min   INT         NOT NULL,
    intensity      TEXT        NOT NULL,
    with_weight    BOOLEAN     NOT NULL DEFAULT FALSE,
    muscle_group   TEXT,
    sets           JSONB,
    estimated_kcal INT
);

CREATE INDEX IF NOT EXISTS idx_workout_user_date
    ON workout_logs (user_id, logged_at);

-- ── Patch columns (归档自临时执行的 ALTER TABLE) ───────────────────────────────
ALTER TABLE users ADD COLUMN IF NOT EXISTS target_avatar_params  JSONB;
ALTER TABLE users ADD COLUMN IF NOT EXISTS challenge_goal        JSONB;
ALTER TABLE users ADD COLUMN IF NOT EXISTS challenge_start_date  DATE;

-- ── Profile and onboarding (2026-12-06) ──────────────────────────────────────
-- Value ranges are checked by the API (routers/users.py), like the session values.
-- onboarded_at / terms_accepted_at: set once, when the account finishes onboarding.
ALTER TABLE users ADD COLUMN IF NOT EXISTS birth_year         SMALLINT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS goal               TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS start_weight_kg    NUMERIC(5,1);
ALTER TABLE users ADD COLUMN IF NOT EXISTS onboarded_at       TIMESTAMPTZ;
ALTER TABLE users ADD COLUMN IF NOT EXISTS terms_accepted_at  TIMESTAMPTZ;

-- ── Daily log tables (same DDL as scripts/create_log_tables.py) ──────────────
CREATE TABLE IF NOT EXISTS diet_logs (
    id           UUID          DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id      UUID          NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    logged_at    TIMESTAMPTZ   DEFAULT NOW(),
    meal         TEXT          NOT NULL CHECK (meal IN ('早餐','午餐','晚餐','加餐')),
    food_name    TEXT          NOT NULL,
    grams        NUMERIC(6,1),
    calories     NUMERIC(7,1)  NOT NULL,
    protein_g    NUMERIC(6,1),
    entry_method TEXT          NOT NULL DEFAULT 'manual'
);

CREATE INDEX IF NOT EXISTS idx_diet_user_date
    ON diet_logs (user_id, logged_at);

CREATE TABLE IF NOT EXISTS sleep_logs (
    id        UUID        DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id   UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    date      DATE        NOT NULL,
    bedtime   TIMESTAMPTZ NOT NULL,
    wake_time TIMESTAMPTZ NOT NULL,
    quality   SMALLINT    CHECK (quality BETWEEN 1 AND 5),
    source    TEXT        NOT NULL DEFAULT 'manual',
    UNIQUE (user_id, date)
);

CREATE TABLE IF NOT EXISTS period_logs (
    id        UUID     DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id   UUID     NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    date      DATE     NOT NULL,
    phase     TEXT     NOT NULL CHECK (phase IN ('start','ongoing','end')),
    symptoms  TEXT[]   NOT NULL DEFAULT '{}',
    intensity SMALLINT CHECK (intensity BETWEEN 1 AND 3),
    UNIQUE (user_id, date)
);

CREATE TABLE IF NOT EXISTS supplement_logs (
    id               UUID        DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id          UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    logged_at        TIMESTAMPTZ DEFAULT NOW(),
    name             TEXT        NOT NULL,
    dosage           TEXT
);

-- The reminder columns were never used (no reminders were scheduled); dropped 2026-12-10.
ALTER TABLE supplement_logs DROP COLUMN IF EXISTS reminder_time,
                            DROP COLUMN IF EXISTS reminder_enabled;

CREATE INDEX IF NOT EXISTS idx_supplement_user_date
    ON supplement_logs (user_id, logged_at);

-- ── Supplement plan ("my supplements", 2026-12-10) ───────────────────────────
-- What the user plans to take, and on which days; the app shows today's items that have
-- not been logged yet. supplement is the stored value: a preset's Chinese value (e.g. 肌酸)
-- or a custom name, trimmed with whitespace runs folded to one space by the API.
-- days_of_week: ISO weekdays, 1 = Monday … 7 = Sunday, sorted and unique (the API sorts them).
-- An item is done today when supplement_logs has a row with the same name (trimmed, spaces
-- folded, case ignored) on the user's local date: see routers/supplements.py.
CREATE TABLE IF NOT EXISTS supplement_plan_items (
    id           UUID        DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id      UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    supplement   TEXT        NOT NULL CHECK (char_length(supplement) BETWEEN 1 AND 50),
    days_of_week SMALLINT[]  NOT NULL DEFAULT '{1,2,3,4,5,6,7}'
        CHECK (cardinality(days_of_week) BETWEEN 1 AND 7
               AND days_of_week <@ '{1,2,3,4,5,6,7}'::SMALLINT[]),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- One item per supplement per user, whatever the case.
CREATE UNIQUE INDEX IF NOT EXISTS uq_supplement_plan_user_supplement
    ON supplement_plan_items (user_id, lower(supplement));

CREATE TABLE IF NOT EXISTS body_snapshots (
    id           UUID  DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id      UUID  NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    date         DATE  NOT NULL,
    measurements JSONB NOT NULL,
    UNIQUE (user_id, date)
);

-- ── Body photo analyses (one row per analysis run) ───────────────────────────
-- Proportions are unitless 0–1 estimates from the vision model, NULL when not estimated.
-- status: 'ok' (at least one value), 'unavailable' (no API key), 'failed' (see detail).
-- photo_ids has no foreign key: it records which photos were submitted, even if deleted later.
-- Replaces body_photos.llm_analysis, which is no longer written (kept for old rows).
CREATE TABLE IF NOT EXISTS body_analyses (
    id                   UUID             DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id              UUID             NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at           TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
    status               TEXT             NOT NULL CHECK (status IN ('ok', 'unavailable', 'failed')),
    model                TEXT,
    photo_ids            UUID[]           NOT NULL,
    shoulder_width_norm  DOUBLE PRECISION CHECK (shoulder_width_norm  BETWEEN 0 AND 1),
    waist_norm           DOUBLE PRECISION CHECK (waist_norm           BETWEEN 0 AND 1),
    hip_norm             DOUBLE PRECISION CHECK (hip_norm             BETWEEN 0 AND 1),
    limb_proportion_norm DOUBLE PRECISION CHECK (limb_proportion_norm BETWEEN 0 AND 1),
    detail               TEXT,
    CONSTRAINT body_analyses_values_match_status CHECK (
        (status = 'ok') = (shoulder_width_norm IS NOT NULL OR waist_norm IS NOT NULL
                           OR hip_norm IS NOT NULL OR limb_proportion_norm IS NOT NULL)
    )
);

CREATE INDEX IF NOT EXISTS idx_body_analyses_user_created
    ON body_analyses (user_id, created_at DESC);
