# 3D Mirror — Developer Onboarding

> Last updated 2026-10-12 (first written 2026-10-10). Reflects the code on `main`.
> Product context lives in [brief.md](brief.md), visual rules in [design-system/MASTER.md](design-system/MASTER.md).
> The original [README.md](README.md) (Chinese) is **out of date**. Where they disagree, trust this file.

**What it is:** a mobile app for women aged 20–35 who are new to fat loss. Users log body metrics, workouts, diet and sleep. The app shows a stylised body avatar, simple trend predictions and coaching cards. The look is "editorial luxury": ivory, charcoal and a gold accent.

**State of the build:** an MVP in progress. Auth, session logging, daily logs, prediction, coach and challenge all have backend and UI, and the full stack runs end to end on the Android emulator. The 3D avatar is **not connected**: a Flutter `CustomPaint` silhouette stands in for it, and the Unity side is just five C# scripts.

---

## ⚠️ Read first

- **Resolved this week (2026-10-10 → 10-12):** the DB-layer runtime failures (JSON, dates, period date, duplicate-day logs), the incomplete `migration.sql`, the failing 401 test, the tracked `backend/.env`, and timezone handling of log dates. The `JWT_SECRET` was rotated and `backend/.env` is no longer tracked. Details in [§8.1](#81-resolved-this-week).
- **Login identifiers:** phones are validated per country (mobile numbers only) and stored as E.164; emails are trimmed and lowercased. Sending codes is rate-limited **in memory, so the backend must run as a single instance** until that moves to a shared store. See [§6 "Login identifiers"](#login-identifiers-and-send-limits-since-2026-10-27).
- **Schema changes go in a new numbered file in `backend/migrations/`,** applied with `python -m migrate up`; the backend refuses to start while migrations are pending. See [§2.1](#21-backend).
- **Time rule:** calendar dates are always the user's local date. The app sends its IANA timezone in an `X-Timezone` header, and instants are timezone-aware UTC. See [§6 "Time rule"](#time-rule-since-2026-10-12) before touching anything date-related.
- **Still open, most important first:** the Unity avatar isn't wired up (photo analysis is now stored and returned, but no avatar code applies it yet), and the strings in the avatar-owned files still need translating (everything else is translated; see the handoff section below). See [§8.2](#82-open-issues).
- **i18n:** UI text goes in the ARB files, never in Dart literals. Errors the user sees carry a stable `code` next to `detail`, and the app translates the code. See [§6 "i18n"](#i18n-since-2026-11-15).
- **Photo analysis** results live in `body_analyses`. Their shape is documented in [§6 "Photo analysis data contract"](#photo-analysis-data-contract-since-2026-11-14), including a note for the avatar owner about the `shoulder_norm` / `shoulder_width_norm` naming.

---

## Handoff for the avatar owner (2026-12-27)

A map of what is yours, what is waiting for you, and what changed around your code. The details are in the linked sections.

**Your files.** These were left untouched by everyone else, apart from the two Home lines below:
- `flutter_app/lib/features/home/home_screen.dart`, `features/home/widgets/mirror_hud.dart`, `features/home/widgets/unity_view_wrapper.dart`
- `flutter_app/lib/features/result/result_screen.dart`
- `flutter_app/lib/core/widgets/body_viewport.dart`
- `flutter_app/lib/models/models.dart` (`AvatarParams`), `flutter_app/lib/services/unity_bridge/unity_bridge.dart`
- `unity_project/` (the C# scripts and `BRIDGE_SPEC.md`)

**Strings still to translate** (the only Chinese or untranslated UI text left in the app; file and line list in [§6 "i18n"](#i18n-since-2026-11-15)):
- Home: 数据加载失败，请检查网络连接, 重试; the HUD labels NOW, TARGET, 摄入, 消耗, 运动, 睡眠 and 连续 $streak 天 (needs a placeholder), which show in Chinese on the English Home (§8.2 #24).
- Result: 加载失败, 重试, 返回, 你的体重, 体脂率, 瘦体重, 腰围, plus the overlines BODY · METRICS, SAVE · SHARE, TIME · COMPARE and NOW (overlines stay English in both languages, but like the others in the app they come from ARB keys).
- `body_viewport.dart`: 拖动旋转 (also seen on the English Predict and Compare screens). `unity_view_wrapper.dart`: the `UNITY ✓` debug badge.
- How to add them: one key per string in both ARB files (`lib/core/l10n/app_en.arb`, `app_zh.arb`); `loadFailed` and `retry` already exist.

**Open items assigned to you** ([§8.2](#82-open-issues)):
- #1 The Unity avatar isn't wired up (no plugin or channel; also the `studioMinimal` / `studio_minimal` lighting name mismatch, and Result's share depends on it).
- #2 Photo analysis is stored but not applied to the avatar; `limb_proportion_norm` has no consumer.
- #3 / #24 The strings above.
- #14 The Home exercise tile still shows "--" after a workout is logged from the + menu (Home reads sessions; + menu workouts go to `workout_logs`).
- #20 / #25 Result: the big numbers overlap the text below (needs the two-part fix described below), and Result overflows at font scale 2.0 (TIME · COMPARE row by 32 px, the top row by about 9 px).
- #30 The dark Home palette: `today_supplements_prompt.dart` and `core/widgets/root_shell.dart` import `features/home/home_design.dart`. How to organize it is your decision.
- "Other logic bugs" in §8.2: the target avatar is saved but never loaded back.

**Data you can use:**
- **Photo analysis:** the record and its null rules are in [§6 "Photo analysis data contract"](#photo-analysis-data-contract-since-2026-11-14). `AvatarParams.applyPhotoAnalysis` reads `shoulder_norm`, the analysis field is `shoulder_width_norm`; `PhotoAnalysisResult.toAvatarOverrides()` bridges the two until you choose one.
- **Gender and height** come from the account profile, not device settings; older sessions keep the values saved with them ([§6 "Profile and onboarding"](#profile-and-onboarding-since-2026-12-06), note at the end).
- **Target avatar:** `PUT /coach/target`, shape `TargetAvatarParams` in `backend/routers/coach.py` (seven `*_norm` floats and `gender`); returned by `GET /users/me` (same section, note at the end).
- **Predictions on the avatar:** `predict_screen.dart` (`_avatarParamsFromMetrics`) and `compare_screen.dart` (`_avatarParamsFromPredict`) map `GET /predict` to `AvatarParams`; not your files, but they decide what the avatar shows there ([§6 "Photo analysis data contract"](#photo-analysis-data-contract-since-2026-11-14), second note, and [§6 "Prediction"](#prediction-since-2026-12-05)).

**Changed near your code:**
- **`home_screen.dart` has two added lines** for the supplement strip: the import and `const TodaySupplementsPrompt(),` in the Stack. Its position was set against the placeholder avatar; where it finally goes is your decision ([§6 "Supplement plan"](#supplement-plan-and-todays-supplements-since-2026-12-10), note at the end).
- **One provider container and one router per sign-in session:** navigate through `context` (`context.go` / `push` / `pop`), never a stored router, container or `ref`, and check `mounted` after an `await`. Your files needed no change ([§6 "App sessions and navigation"](#app-sessions-and-navigation-since-2026-12-10)).
- **`CountUpText` has an opt-in `textHeightBehavior` parameter.** Fixing Result's numbers needs both parts together: pass `TextHeightBehavior(applyHeightToLastDescent: false)` to the two hero numbers, and align their rows on the baseline instead of bottom padding on the units ([§6 "Big display numbers"](#big-display-numbers-since-2026-12-10)).
- **Not yours, but in `features/home/widgets/`:** the + menu (`fab_button.dart`) now lays out its buttons from measured label sizes so they stay on screen at large font sizes, and `MirrorChip` (`log_sheets/_sheet_base.dart`) responds to taps on its whole width (§8.2 #29, #32).
- **Line endings:** the repo now keeps LF in working copies (`.gitattributes`). A clone made before 2026-12-27 needs one re-checkout ([§2.4](#24-line-endings-since-2026-12-27)).

**Running it locally:**
- Backend, database and app: [§2.1](#21-backend) to [§2.3](#23-flutter-app). With `DEV_MODE=true` in `backend/.env`, no SMS is sent and every code is `123456`. The Android emulator reaches the backend at `http://10.0.2.2:8000` (the default).
- Test accounts in the dev database (§8.2 #15): `+86 138 0013 8001` (Tester One, with sessions and logs) and `+86 138 0013 8002` (Tester Two), both onboarded, code `123456`. They're for testing only.
- Tests: `cd flutter_app && flutter test` and `flutter analyze` (§7).

---

## 1. Tech stack and key dependencies

### Monorepo layout

| Part | Tech | Status |
|---|---|---|
| `flutter_app/` | Flutter (Dart), Riverpod, GoRouter | Main client. iOS first; Android, web and desktop scaffolds exist |
| `backend/` | FastAPI + asyncpg on Postgres 16 | Working API, raw SQL, no ORM |
| `unity_project/` | Unity C# scripts only | **Not a Unity project.** No `ProjectSettings/`, scenes or packages |
| `design-system/` | Markdown design spec | Source of truth for UI tokens |

### Backend: `backend/requirements.txt` (pinned)

| Package | Version | Used for |
|---|---|---|
| fastapi | 0.115.12 | HTTP API |
| uvicorn[standard] | 0.30.0 | ASGI server |
| asyncpg | 0.31.0 | Postgres driver (raw SQL, connection pool) |
| pydantic[email] | 2.13.4 | Request and response models |
| python-dotenv | 1.0.0 | Loads `.env` in `main.py` |
| httpx | 0.27.0 | Outbound calls to Aliyun, Twilio, SendGrid, Apple |
| PyJWT[crypto] | 2.8.0 | HS256 app tokens, RS256 Apple identity tokens |
| cryptography | 42.0.0 | Needed by PyJWT for RSA |
| anthropic | 0.40.0 | Claude vision analysis of body photos (old SDK) |
| python-multipart | 0.0.9 | Photo uploads, form fields |
| tzdata | 2026.5 | IANA timezone database for `zoneinfo` (Windows and slim Docker images ship none) |
| phonenumbers | 9.0.42 | Phone validation and E.164 normalization (Python port of Google's libphonenumber) |
| alibabacloud-oss-v2 | 1.4.2 | Aliyun OSS, Aliyun's official Python SDK (V2): photo storage with `STORAGE_BACKEND=oss` (since 2026-12-28) |
| alibabacloud-credentials | 1.0.13 | ECS RAM role credentials for OSS (the V2 SDK has no RAM role provider of its own) |

Runtime: **Python 3.12** in the [Dockerfile](backend/Dockerfile). Both local venvs were built with **Python 3.14.2**. Postgres image: `postgres:16-alpine`. Test-only packages (`pytest`, `pytest-asyncio`, pinned) are in `backend/requirements-dev.txt`, which includes `requirements.txt` via `-r`. Never add them to `requirements.txt`, which the Docker image installs.

### Flutter: `flutter_app/pubspec.yaml` (resolved versions from `pubspec.lock`)

| Package | Constraint | Resolved | Notes |
|---|---|---|---|
| flutter_riverpod | ^2.5.0 | 2.6.1 | State management |
| go_router | ^14.0.0 | 14.8.1 | Routing with auth redirect |
| http | ^1.5.0 | 1.6.0 | All API calls (no Dio). 1.5 for `Abortable`, used to cancel a stalled photo upload |
| http_parser | ^4.0.0 | 4.1.2 | Multipart content types |
| shared_preferences | ^2.3.0 | 2.5.5 | Which account onboarded on this device, locale |
| flutter_secure_storage | ^11.2.0 | 11.2.0 | The session: token and user id (Android Keystore, iOS Keychain), since 2026-12-28 |
| sign_in_with_apple | ^6.1.0 | 6.1.4 | Apple login |
| image_picker | ^1.1.0 | 1.2.2 | Body photo capture |
| flutter_animate | ^4.5.0 | 4.5.2 | Motion |
| intl / flutter_localizations | ^0.20.2 / SDK | 0.20.2 | i18n (generated `S` class) |
| path_provider | ^2.1.0 | 2.1.5 | |
| flutter_timezone | ^5.1.1 | 5.1.1 | Device IANA timezone for the `X-Timezone` header (native plugin; needs a full rebuild, not hot reload) |
| phone_numbers_parser | ^9.0.28 | 9.0.28 | Phone validation, E.164, ISO and dialing codes for the country picker. It has no country names; those come from `lib/core/data/country_names.dart` (see §6) |
| riverpod_annotation, riverpod_generator, build_runner | — | 2.6.1 / 2.6.5 / 2.5.4 | **Declared but unused.** No `@riverpod` or `.g.dart` anywhere |
| flutter_lints | ^4.0.0 | 4.0.0 | |

SDK: the lockfile needs **Flutter ≥ 3.38.4 / Dart ≥ 3.10.3**. The local toolchain is Flutter 3.41.3. README says "3.22+", which is wrong.
Not present: `flutter_unity_widget`. [BRIDGE_SPEC.md](unity_project/BRIDGE_SPEC.md) assumes it.

### External services

| Service | Purpose | Needed when |
|---|---|---|
| Postgres 16 | Primary datastore | Always |
| Aliyun SMS | OTP to China numbers (sent the national number, e.g. `13800138000`) | `DEV_MODE=false` and phone login for CN |
| Twilio | OTP to every other country (sent E.164) | `DEV_MODE=false` and phone login outside CN |
| SendGrid | Email OTP | `DEV_MODE=false` and email login |
| Apple Sign-In (`appleid.apple.com/auth/keys`) | Verify identity tokens | Apple login. Always live, no dev bypass |
| Aliyun OSS | Store body photos (private bucket, SSE AES256, RAM role) | Only with `STORAGE_BACKEND=oss` (since 2026-12-28; the default `local` keeps them under `UPLOAD_DIR`). No bucket exists yet |
| Anthropic API | Estimate body proportions from photos | Only with `PHOTO_ANALYSIS_PROVIDER=anthropic` (since 2026-12-28; the default `disabled` sends photos nowhere). Without a key each analysis is stored with status `unavailable` |

---

## 2. Local setup

### 2.1 Backend

```bash
cd backend
python -m venv .venv && source .venv/bin/activate     # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env                                   # then set JWT_SECRET; set DEV_MODE=true for local
```

> **Existing `backend/.env` files (since 2026-12-27):** the backend refuses to start without `APP_ENV` (no default). Add `APP_ENV=development` to a local `.env` made before then. `.env.example` already has it.

> Older local checkouts may contain stray virtualenvs at `backend/fastapi/` and `backend/venv/`. They're gitignored and not part of the repo; build your own as above.

**Database (versioned migrations, since 2026-12-27).** The schema is built by numbered SQL files in [backend/migrations/](backend/migrations/), applied by [migrate.py](backend/migrate.py), which records each file in the `schema_migrations` table:

```bash
docker run -d --name mirror-db -e POSTGRES_USER=mirror -e POSTGRES_PASSWORD=mirror \
  -e POSTGRES_DB=mirror_db -p 5432:5432 postgres:16-alpine

python -m migrate up        # from backend/: applies the pending files; `python -m migrate status` lists them
```

- **The backend checks on startup:** it refuses to start while migrations are pending, with a message naming the command, and logs a warning when the database has versions the code doesn't (e.g. after switching to an older branch). It never migrates by itself.
- **Changing the schema:** add the next file, e.g. `0002_add_exercise_to_workouts.sql`: plain SQL, without `BEGIN`/`COMMIT` (each file runs in one transaction with its `schema_migrations` row, so a failing file leaves nothing behind). Then run `python -m migrate up` on each of your databases (`mirror_db`, `3dmirror_test`).
- **Never edit an applied file.** Its checksum is recorded and `up` refuses if it changed (line endings don't count). Put the change in a new file.
- **`up` also refuses** when the database has versions this code doesn't have, and when an untracked database already has tables. Two runs at once are serialized with an advisory lock.
- **A database created before 2026-12-27** (from the old `migration.sql`) has no `schema_migrations`: run `python -m migrate baseline` once. It records `0001_baseline.sql` without running it, and only if the schema is exactly what 0001 builds (compared in a throwaway database; otherwise it prints the differences and records nothing). On the main development machine `mirror_db` and `3dmirror_test` were baselined on 2026-12-27; a `pg_dump -Fc` of `mirror_db` taken just before is in `db_backups/mirror_db_2026-12-27_before_migrations.dump`, next to the repository.
- `backend/scripts/` now holds only `report_timezone_skew.py`, a read-only audit (§6 "Time rule"). `migration.sql` and the one-off schema scripts were removed.

**Run.**

```bash
uvicorn main:app --reload --port 8000     # Swagger at http://localhost:8000/docs
```

There's also a VS Code compound launch, "Full stack", in [3dmirror.code-workspace](3dmirror.code-workspace). Its `python.defaultInterpreterPath` is the POSIX `./backend/venv/bin/python`; on Windows, change it to `Scripts\python.exe`.

**Docker Compose** (`docker compose up --build`). A one-shot `migrate` service runs `python -m migrate up` once the database is healthy, and the api starts only after it succeeds. A compose database created before 2026-12-27 needs `docker compose run --rm migrate python -m migrate baseline` once; until then `migrate` refuses and the api doesn't start. Compose recreates the `db` container the first time, because its `init.sql` mount was removed; the data stays in the `pgdata` volume. The api container uses `--reload`, bind-mounts `./backend`, and loads your local `backend/.env` (so `DEV_MODE` is whatever you set there); compose sets `APP_ENV: development` for it. There's no `.dockerignore`, so any local venvs and `uploads/` get copied into the image.

### 2.2 Environment variables (backend)

All of these are listed in [backend/.env.example](backend/.env.example); `tests/test_env_example.py` fails if the backend reads a variable that isn't there. [backend/config.py](backend/config.py) checks the settings at startup and refuses to start, listing every problem, when one is missing or unsafe.

| Var | Default in code | Required | Notes |
|---|---|---|---|
| `APP_ENV` | none | yes | `development` or `production` (since 2026-12-27). Production refuses `DEV_MODE` on, a weak `JWT_SECRET`, `CORS_ORIGINS=*` and (since 2026-12-28) any `STORAGE_BACKEND` but `oss` |
| `DATABASE_URL` | `postgresql://mirror:mirror@localhost/mirror_db` | yes | Compose overrides with host `db` |
| `JWT_SECRET` | none (since 2026-12-27) | yes | HS256, 90-day tokens, no revocation. In production at least 32 characters and not the `.env.example` placeholder |
| `DEV_MODE` | off | dev only | `true/1/yes` means no SMS or email is sent and **every** OTP is `123456`. Refused in production |
| `CORS_ORIGINS` | empty | optional | Comma-separated browser origins. Empty means no CORS middleware (the mobile app doesn't need it); `*` is refused in production |
| `ALIYUN_ACCESS_KEY_ID`, `ALIYUN_ACCESS_KEY_SEC`, `ALIYUN_SMS_SIGN`, `ALIYUN_SMS_TEMPLATE` | empty / `3D Mirror` / `SMS_000000` | CN phone login | |
| `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_FROM_NUMBER` | empty | intl phone login | |
| `SENDGRID_API_KEY`, `EMAIL_FROM` | empty / `noreply@3dmirror.app` | email login | |
| `APPLE_BUNDLE_ID` | `com.yourcompany.3dmirror` | Apple login | JWT audience check |
| `PHOTO_ANALYSIS_PROVIDER` | `disabled` | optional | Where body photos are sent for analysis (since 2026-12-28): `disabled` (nowhere; each analysis is stored with status `disabled`) or `anthropic`. Any other value stops the backend at startup |
| `ANTHROPIC_API_KEY` | — | with `anthropic` | Without it, photo analysis is stored with status `unavailable` |
| `VISION_MODEL` | `claude-haiku-4-5-20251001` | optional | Model ID for photo analysis (Claude Haiku 4.5, still active). Stored per analysis in `body_analyses.model` |
| `STORAGE_BACKEND` | `local` | optional | Where body photos are stored (since 2026-12-28): `local` (files under `UPLOAD_DIR`) or `oss` (Aliyun OSS). Any other value stops the backend at startup. Production requires `oss`: `local`, set or unset, stops it |
| `UPLOAD_DIR` | `uploads` | `local` | The photo folder, relative to the CWD. Photos sit at their key's path, `photos/{user_id}/{photo_id}.jpg` |
| `OSS_REGION`, `OSS_BUCKET` | none | `oss` | E.g. `cn-hangzhou` and the bucket name. The backend refuses to start with `oss` without them |
| `OSS_ENDPOINT` | the region's public endpoint | optional | On ECS use the internal one, e.g. `oss-cn-hangzhou-internal.aliyuncs.com` |
| `OSS_RAM_ROLE_NAME` | the instance's role | optional | The ECS RAM role used for OSS. There is no AccessKey setting: credentials come only from the role |
| `AUTH_SEND_LIMIT_IP_PER_MINUTE`, `AUTH_SEND_LIMIT_IP_PER_HOUR` | `5` / `20` | optional | Per-client-IP limit on sending codes. Raise only for automated test runs from one IP (§7) |

### 2.3 Flutter app

```bash
cd flutter_app
flutter pub get
flutter gen-l10n                     # also runs automatically because pubspec has `generate: true`
flutter run --dart-define=API_BASE_URL=http://localhost:8000     # iOS simulator
flutter run                                                       # Android emulator → defaults to http://10.0.2.2:8000
```

- `API_BASE_URL` is read once, as `kApiBaseUrl` in [lib/core/config/api_config.dart](flutter_app/lib/core/config/api_config.dart) (since 2026-12-27; it used to be read in each of the nine `services/api/*_api.dart` files). Without it, debug and profile builds use the Android-emulator host.
- **Release builds need an https `API_BASE_URL` (since 2026-12-27):** `flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com`. Without it, or with `http://`, the Android build stops in `preReleaseBuild` with "Release builds need --dart-define=API_BASE_URL=https://<host>" ([build.gradle.kts](flutter_app/android/app/build.gradle.kts)), and a release app built some other way (e.g. iOS) refuses to start (`checkReleaseApiConfig()`, first in `main()`). The main Android manifest now has the `INTERNET` permission, which release builds were missing.
- **Fonts are bundled (since 2026-12-27)** in [assets/fonts/](flutter_app/assets/fonts/): Outfit, Cormorant Garamond, Playfair Display and Barlow, the exact files `google_fonts` used to download at first launch (it needed network and a Google service; it was removed). [SOURCES.md](flutter_app/assets/fonts/SOURCES.md) lists each file's source and sha256. Each file is its own family (`MirrorFonts` in [bundled_fonts.dart](flutter_app/lib/core/theme/bundled_fonts.dart)), as `google_fonts` registered them, so a `copyWith` to another weight or to italic keeps the same file and the engine makes it bolder (from w600) or slanted. To use a weight or italic that looks different, add its file and a family first. The OFL licences are registered with `LicenseRegistry`; no screen shows the licence page yet.
- Apple Sign-In: add the capability in Xcode (`ios/Runner.xcworkspace`) and match `APPLE_BUNDLE_ID`. The Android `applicationId` is still the template `com.example.mirror_3d` ([build.gradle.kts](flutter_app/android/app/build.gradle.kts) TODOs).
- **Logging in locally (`DEV_MODE=true`):**
  - Log in with a **validly formatted mobile number** such as `+86 138 0013 8000` and code `123456`. Other countries work too, e.g. `+44 7400 123456`, as does any well-formed email.
  - Arbitrary strings like `123` **no longer work**, because phone numbers are validated even in `DEV_MODE`.
  - You can request a code for the same number at most once a minute.
  - Accounts created earlier with such strings can't log in by phone; see §8.2 #7.

### 2.4 Line endings (since 2026-12-27)

The root [.gitattributes](.gitattributes) makes every text file use LF in the repository **and in your working copy**, whatever your `core.autocrlf` setting (Git for Windows sets it to `true` system-wide). Only `*.bat` and `*.cmd` are checked out with CRLF. Without this, Windows checkouts got CRLF while `flutter gen-l10n` (run by every build) writes LF, so the generated `app_localizations*.dart` files showed as modified after each build with no real change. Editors should save LF (VS Code: `"files.eol": "\n"`).

**Existing clones made before this rule keep their CRLF files** until those files are checked out again, and a plain `git checkout -- .` doesn't rewrite them. Once, with a clean working tree (commit or stash first, because this discards local changes):

```bash
git rm -r --cached -q . && git reset --hard
git ls-files --eol | grep w/crlf          # should print nothing
```

---

## 3. Directory structure and architecture

```
3dmirror_full/                     ← git root (remote: NOvice-Hedwig/3dMirror-mobile)
├── .gitignore                     Secrets, venvs, caches, build output, uploads/, dumps, local tool settings
├── backend/
│   ├── main.py                    App factory: settings check, lifespan opens the DB pool, CORS_ORIGINS, mounts routers, /health
│   ├── config.py                  Settings from the environment (APP_ENV, JWT_SECRET, DEV_MODE, CORS_ORIGINS); refuses unsafe ones
│   ├── database.py                Database class: global asyncpg pool with JSON/JSONB codecs
│   ├── clock.py                   now_utc(), X-Timezone dependency, local_today(): the only time source
│   ├── schemas.py                 Pydantic models for sessions and photos
│   ├── auth/
│   │   ├── identity.py            Phone (E.164, mobile only) and email normalization + legacy-number forms
│   │   ├── rate_limit.py          In-memory limits on sending codes (per destination and per IP)
│   │   ├── service.py             OTP store (in-memory), SMS routing (Aliyun CN / Twilio), email, Apple, JWT
│   │   └── router.py              /auth/* + `current_user` dependency (every authenticated route)
│   ├── routers/                   One file per resource; SQL inline in handlers
│   │   ├── users.py  sessions.py  photos.py  logs.py  predict.py  coach.py  challenge.py
│   ├── services/
│   │   ├── photo_service.py       body_photos and body_analyses SQL; save_photo stores through storage/
│   │   ├── storage/               PhotoStorage interface (base.py: keys, put/get/delete/delete_prefix),
│   │   │                          chosen by STORAGE_BACKEND: local.py (files), oss.py (Aliyun OSS)
│   │   └── analysis/              PhotoAnalyzer interface (base.py), chosen by PHOTO_ANALYSIS_PROVIDER:
│   │                              disabled.py (sends nothing), anthropic.py (Claude vision call,
│   │                              image type sniffing, reply parsing)
│   ├── scripts/                   report_timezone_skew.py (read-only audit of pre-fix timestamps)
│   ├── tests/
│   │   ├── test_auth.py           Unit tests (mocked DB)
│   │   └── integration/           Live-server HTTP tests + frozen-clock timezone tests (see §7)
│   ├── migrate.py                 Migration runner: python -m migrate status | up | baseline
│   ├── migrations/                0001_baseline.sql, 0002_…: the schema, one numbered file per change
│   ├── api.http                   VS Code REST Client samples
│   └── uploads/                   Body photos with STORAGE_BACKEND=local, at photos/{user_id}/… (gitignored; keep it that way)
├── flutter_app/lib/
│   ├── main.dart                  ProviderScope → MaterialApp.router
│   ├── core/
│   │   ├── router/app_router.dart Routes + redirect guard (reads SessionStore and SharedPreferences)
│   │   ├── theme/                 design_tokens.dart (MirrorColors/Text/Duration/Curve), app_theme.dart
│   │   ├── l10n/                  ARB files (zh template, en) + generated S class
│   │   ├── widgets/               RootShell (3-tab bar), MirrorScaffold, BodyViewport, animations
│   │   ├── validation/            login_identity.dart: phone/email checks, country search (UX only)
│   │   ├── data/                  country_names.dart: GENERATED zh/en names (tool/gen_country_names.py)
│   │   └── enums/
│   ├── features/<feature>/        Screens. Mostly StatefulWidgets that call *Api directly
│   │   ├── auth  onboarding  input  result  history  compare  predict  snapshot
│   │   ├── home/ (+ widgets/: HUD, FAB, week dots, unity_view_wrapper, log_sheets/*)
│   │   ├── coach/ (+ exercise library)   me/ (+ challenge)
│   ├── models/                    Hand-written fromJson/toJson classes (no freezed/json_serializable)
│   ├── providers/                 Riverpod providers (a mix of APIs, see §6)
│   ├── services/api/              One singleton per backend resource: XxxApi.instance;
│   │                              local_time.dart adds X-Timezone and formats local dates
│   ├── services/unity_bridge/     MethodChannel/EventChannel wrapper (no native side)
│   └── constants/                 exercise_library.dart, food_library.dart (static data)
├── unity_project/
│   ├── BRIDGE_SPEC.md             Intended Flutter↔Unity contract
│   └── Assets/Scripts/{Avatar,Bridge,Camera,Lighting}/*.cs
├── design-system/MASTER.md  brief.md  README.md  CLAUDE.md
└── docker-compose.yml  3dmirror.code-workspace
```

### Architectural pattern

**Backend: a thin "router does everything" layering.**
`router (FastAPI handler)` → *(sometimes)* `services/*` → `Database.pool()` raw SQL.
- Only photos go through a service layer. Every other router mixes validation, business rules (prediction maths, challenge progress, coach heuristics) and SQL in the handler.
- JSON/JSONB columns are converted once, by codecs registered on every pooled connection in `database.py`. Routers pass and receive plain dicts and lists; **never** call `json.dumps`/`json.loads` on DB values.
- Time comes only from `clock.py` (see §6, "Time rule"). Never use `datetime.utcnow()`, naive `datetime.now()`, `date.today()` or SQL `CURRENT_DATE` in request handling.
- Auth: every authenticated route uses `Depends(current_user)` (since 2026-12-27; five routers had their own `_uid` helper). It checks the token and that the account still exists, before the body, so a bad token with a bad body returns 401.
- No ORM, no migrations tool (Alembic etc.), no repository layer.

**Flutter: feature-first folders with a thin service layer.**
`Screen (features/*)` → `XxxApi.instance` (http + the token from `SessionStore`) → backend.
Riverpod sits beside this rather than mediating it. Home, coach, predict, challenge, logs and the profile (Me header, input) use providers. Result, history, compare, snapshot and onboarding call APIs from `initState` and hold results in `setState`.

**Unity: intended as an embedded view** driven over `MethodChannel('com.3dmirror.unity_bridge')` and `EventChannel('com.3dmirror.unity_events')`. None of the plumbing exists yet (see §8.2).

---

## 4. Entry points and one core flow end to end

### Entry points

| Layer | Entry |
|---|---|
| Backend | [backend/main.py](backend/main.py): `app`; run with `uvicorn main:app`. `GET /health` |
| Flutter | [flutter_app/lib/main.dart](flutter_app/lib/main.dart): `main()` → `AppSession` (a provider container and router per sign-in session; §8.2 #27) → `MirrorApp` → `createAppRouter()` |
| Routing guard | [app_router.dart](flutter_app/lib/core/router/app_router.dart) `routeRedirect()`: `/auth` → `/onboarding` → `/photo-capture` → `/` (home), from the token and user id in `SessionStore` (secure storage) and the prefs key `mirror_onboarded_user` (onboarding is per account; §6 "Profile and onboarding") |
| Unity | `BridgeReceiver.cs` (GameObject must be named `BridgeReceiver`) |

### Screen map

`/auth` → `/onboarding` (terms, then nickname/gender/age/height/weight, then goal; saved to the account) → `/photo-capture` (front/side/back, upload, analysis in the background; uploading or skipping finishes onboarding) → **shell with 3 tabs**: `/` Mirror (home), `/coach`, `/me`.
From home: FAB log sheets (workout, diet, sleep, health, supplements), `/predict`, `/history` → `/compare?a=&b=`, `/snapshots`, `/photo-capture` (left swipe, to retake photos; since 2026-12-29, §8.2 #37). Also `/input` → `/result?id=`, `/me` → `/challenge`, `/me` → `/supplements`, `/coach` → `/exercise-library`.

### Trace: "record today's body data and see the result"

**1. UI.** [input_screen.dart:318](flutter_app/lib/features/input/input_screen.dart#L318) `_submit()`
- Reads gender and height from the account profile (`profileProvider`, `GET /users/me`), with no fallback: onboarding, which the router requires, sets both.
- Builds `BodyData` (weight, optional body-fat and waist) and `ActivityData` (if not rest).
- **Client-side business logic:** [`AvatarParams.fromBodyData`](flutter_app/lib/models/models.dart#L98) turns kg/cm into 0–1 "norm" values. It computes BMI, estimates body fat from BMI when missing, derives lean mass, then shoulder, hip and muscle heuristics by gender. *The avatar model is computed on the client and stored by the server as-is.*
- Wraps everything in a `SessionRecord` and calls `SessionApi.instance.create()`.

**2. API client.** [session_api.dart:23](flutter_app/lib/services/api/session_api.dart#L23)
`POST {API_BASE_URL}/sessions` with headers `Authorization: Bearer <jwt>` and `X-User-Id` (the backend ignores this one). The body is `SessionRecord.toJson()`. (Its three `print()` debug lines, which logged the response body, were removed on 2026-12-27.)

**3. API.** [routers/sessions.py](backend/routers/sessions.py) `create_session`
- `Depends(current_user)` validates the JWT first (401 on a bad token) and yields `sub`, the user id. The `user_id` in the body is required by the schema but ignored.
- FastAPI validates `SessionIn` ([schemas.py:34](backend/schemas.py#L34)): `weight_kg` 20–300, `body_fat_pct` 3–70, `waist_cm` 40–200. Extra client fields (`id`, `date`, `photo_ids`, `photo_enhanced`…) are dropped silently.

**4. Data.** `INSERT INTO sessions (id, user_id, body_data, avatar_params, activity_data, thumbnail_url, created_at)`. The three JSONB columns receive `model_dump()` dicts, which the pool's JSON codec encodes. `created_at` is `clock.now_utc()`, a timezone-aware UTC instant.
Returns `SessionOut`. Flutter then does `context.push('/result?id=<id>')`.

**5. Result.** [result_screen.dart:31](flutter_app/lib/features/result/result_screen.dart#L31): `GET /sessions/{id}`, then `UnityBridge.loadAvatar('<gender>_base')` and `applyBodyParams(...)`. Those throw `MissingPluginException` (no native handler), which is caught and ignored.

**Downstream readers of `sessions`:** `GET /predict` (a capped least-squares trend over the user's local days in the last 90 days; §6 "Prediction"), `GET /coach/suggestions` (7-day heuristics), `GET /challenge/progress`, and the home providers `latestSessionProvider`, `streakProvider` and `weekWorkoutMinutesProvider`.

---

## 5. Data model and API contracts

### 5.1 Database schema

The files in [backend/migrations/](backend/migrations/) are the single source of truth: `0001_baseline.sql` is the schema as of 2026-12-27, and each later file changes it. A database built from them is identical to the development databases (`pg_dump --schema-only` compared on 2026-12-27).

| Table | Key columns | Notes |
|---|---|---|
| `users` | `id UUID`, `phone UNIQUE`, `email CITEXT UNIQUE`, `apple_id UNIQUE`, `display_name`, `locale DEFAULT 'zh'`, `gender`, `height_cm`, `birth_year SMALLINT`, `goal`, `start_weight_kg`, `onboarded_at`, `terms_accepted_at`, `target_avatar_params JSONB`, `challenge_goal JSONB`, `challenge_start_date DATE`, timestamps | CHECK: at least one of phone/email/apple_id. Profile values are checked by the API, not the database (§6 "Profile and onboarding"). `locale` can be set with `PATCH /users/me` (`zh`/`en`); the app doesn't send it yet (its language stays in device prefs) |
| `sessions` | `user_id → users`, `body_data JSONB NOT NULL`, `avatar_params JSONB NOT NULL`, `activity_data JSONB`, `thumbnail_url`, `created_at` | Index `(user_id, created_at DESC)`. The core "check-in" record |
| `body_photos` | `user_id`, `session_id → sessions (nullable)`, `angle ∈ {front,side,back}`, `storage_key` (was `file_path` until 0003, 2026-12-28), `llm_analysis JSONB` | `storage_key` is `photos/{user_id}/{photo_id}.jpg` in the storage backend; rows from before 0003 keep their old file paths. `session_id` is never set. `llm_analysis` is **legacy**: no longer written or read since 2026-11-14, old rows kept (all `{}`) |
| `body_analyses` | `user_id`, `created_at`, `status ∈ {ok,unavailable,failed,disabled}` (`disabled` since 0002, 2026-12-28), `model`, `photo_ids uuid[]`, four nullable `*_norm` proportions, `detail` | One row per photo analysis run. Contract in §6 |
| `session_summary` (view) | flattens weight/body-fat/waist/workout_type | Unused by code |
| `workout_logs` | `type`, `sub_type`, `duration_min`, `intensity`, `with_weight`, `muscle_group`, `sets JSONB`, `estimated_kcal`, `logged_at` | |
| `diet_logs` | `meal ∈ {早餐,午餐,晚餐,加餐}`, `food_name`, `grams`, `calories`, `protein_g`, `entry_method` | Enum values are Chinese literals |
| `sleep_logs` | `date`, `bedtime`, `wake_time`, `quality 1–5`, `source`; `UNIQUE(user_id,date)` | Upserted: a repeat log for the same day overwrites it |
| `period_logs` | `date NOT NULL`, `phase ∈ {start,ongoing,end}`, `symptoms text[]`, `intensity 1–3`; `UNIQUE(user_id,date)` | Upserted. `date` is the user's local date; optional in the API, defaulting to today in `X-Timezone` |
| `supplement_logs` | `name`, `dosage`, `logged_at` | `name` is a preset's Chinese value or a custom name as typed. `reminder_time` / `reminder_enabled` were dropped on 2026-12-10 (never used; §8.2 #4) |
| `supplement_plan_items` | `user_id`, `supplement`, `days_of_week SMALLINT[] DEFAULT {1..7}`, `created_at` | The "my supplements" plan (§6 "Supplement plan"). CHECK: name 1–50 characters, 1–7 ISO weekdays; unique `(user_id, lower(supplement))`; 20 per user (API) |
| `body_snapshots` | `date`, `measurements JSONB`; `UNIQUE(user_id,date)` | Upsert merges JSON; `date` defaults like period. Nothing reads it |

`DATE` columns hold the **user's local** calendar date. `TIMESTAMPTZ` columns hold UTC instants; `logged_at` and `sessions.created_at` are written by the backend from `clock.now_utc()` (the `DEFAULT NOW()` remains only as a fallback).

**JSON shapes stored in `sessions`:**
- `body_data`: `{weight_kg, body_fat_pct?, waist_cm?, hip_cm?, lean_mass_kg?, fat_mass_kg?}`
- `avatar_params`: `{height_norm, weight_norm, body_fat_norm, waist_norm, hip_norm, shoulder_norm, muscle_norm, gender, lighting_profile}` (all norms 0–1)
- `activity_data`: `{workout_type, duration_min?, intensity?, steps?}`

Workout data lives in **two places**: `sessions.activity_data` (Input screen) and `workout_logs` (FAB sheet). Home streaks and week dots read the former; `/logs/today-stats` reads the latter.

### 5.2 HTTP API

All endpoints except `/health` and `/auth/*/send|verify|apple` need `Authorization: Bearer <jwt>`, and return 401 when it is missing, invalid or expired, or its account no longer exists (since 2026-12-27). Errors use FastAPI's `{"detail": ...}`, and some messages are in Chinese. Errors meant for the user also carry a stable **`code`**, e.g. `{"detail": "邮箱格式不正确", "code": "email_invalid"}`. The app translates the code and falls back to `detail` (codes listed in §6 "i18n").

The app sends **`X-Timezone: <IANA name>`** (e.g. `America/New_York`) on every request. It is **required (422 if missing or unknown)** on every endpoint that decides a calendar date: `/logs/period`, `/logs/measurements`, `/logs/today-stats`, `/challenge/progress`, `/coach/suggestions`, `/predict`, `/supplements/today` and `PATCH /users/me` (the birth-year range uses the local year). Other endpoints ignore it.

Formats:
- Dates are the user's local `YYYY-MM-DD`.
- Datetimes **must carry an offset** (`Z` or `±HH:MM`); a naive datetime returns 422.
- Any malformed value returns **422**.

| Method & path | Body / query | Response |
|---|---|---|
| `GET /health` | — | `{status, version}`; 503 `{"status": "unavailable"}` when the database doesn't answer `SELECT 1` within 2 s (since 2026-12-27) |
| `POST /auth/phone/send` | `{phone}` with country code, e.g. `+86 138…` | `{message}`; 422 `{detail, code}` bad number; 429 `{detail, code}` + `Retry-After` when rate-limited |
| `POST /auth/phone/verify` | `{phone, code(6)}` | `AuthOut {user_id, token, is_new_user}`; 422 bad number; 400 `code_invalid`; 429 `code_attempts_exceeded` on the 5th wrong code |
| `POST /auth/email/send` | `{email}` | `{message}`; 422 bad email; 429 when rate-limited |
| `POST /auth/email/verify` | `{email, code(6)}` | `AuthOut`; 422 bad email; 400 / 429 as for phone |
| `POST /auth/apple` | `{identity_token, full_name?}` | `AuthOut`. `full_name` fills an empty `display_name` (new or existing account), never overwrites one. An email already used by another account is not stored or linked (§6) |
| `GET /auth/me` | — | `{id, phone, email, display_name, created_at}` |
| `GET /users/me` | — | the above plus `locale, gender, height_cm, birth_year, goal, start_weight_kg, onboarded, target_avatar_params` (overlaps `/auth/me`) |
| `PATCH /users/me` | `X-Timezone`; any of `display_name, gender, height_cm, birth_year, goal, start_weight_kg, locale` | The profile, as `GET`. Only the fields sent change; others are 422. Ranges in §6 "Profile and onboarding"; 422 `birth_year_out_of_range` |
| `POST /users/me/onboarding` | `{terms_accepted: true}` | The profile with `onboarded: true`. 400 `profile_incomplete` unless gender, height, birth year, goal and start weight are set; 422 `terms_not_accepted`. Repeats keep the first timestamps |
| `POST /sessions` | `SessionIn {user_id, body_data, avatar_params, activity_data?, thumbnail_url?}` | `SessionOut` |
| `GET /sessions?limit=30` | — | `SessionOut[]` newest first |
| `GET /sessions/{id}` | — | `SessionOut` / 404 |
| `POST /photos/upload` | multipart, `front`/`side`/`back` files (≤10 MB, jpeg/png/webp/heic) | `{photo_ids[]}` |
| `POST /photos/analyze` | form `photo_ids` (repeated) | The stored `body_analyses` record (§6 contract). **200 even when the analysis failed** (check `status`); 404 unknown photos; 422 malformed IDs |
| `GET /photos/analysis/latest` | optional `?status=ok\|unavailable\|failed\|disabled` | The user's most recent analysis record; 404 if none |
| `GET /photos?session_id=` | — | `{photos[]}` (`storage_key` is the key in the storage backend, not a URL; photos are never served) |
| `POST /logs/workout` | `{type, sub_type, duration_min, intensity, with_weight, muscle_group?, sets?, estimated_kcal?}` | 201 `{id}` |
| `POST /logs/diet` | `{meal, food_name, grams?, calories, protein_g?, entry_method}` | 201 `{id}` |
| `POST /logs/sleep` | `{date, bedtime, wake_time, quality, source}`; `bedtime`/`wake_time` offset-aware | 201 `{id}` created / 200 `{id}` same-day row updated |
| `POST /logs/period` | `{date?, phase, symptoms[], intensity}` + `X-Timezone` | 201 `{id}` created / 200 `{id}` same-day row updated |
| `POST /logs/supplements` | `[{name, dosage?}]` (other fields are ignored, e.g. older builds' `reminder_time`) | 201 `{count}` |
| `PUT /logs/measurements` | `{date?, weight_kg?, waist_cm?, hip_cm?, chest_cm?, thigh_cm?}` + `X-Timezone` | `{date}` |
| `GET /logs/today-stats` | `X-Timezone` | `{total_kcal_in, sleep_hours, workout_minutes}` for the user's local today |
| `GET /predict?weeks=4` | `X-Timezone`; `weeks` 1–26 | `{weeks, predicted_weight_kg, weight_delta_kg, predicted_body_fat_pct?, body_fat_delta_pct?, predicted_waist_cm?, waist_delta_cm?, confidence, data_points, trend_capped}` (`?` = null without enough data for that metric); 400 `predict_not_enough_data` without weight on 2 local days at least 7 days apart in the last 90 days. See §6 "Prediction" |
| `GET /coach/suggestions` | — | `{cards[{category, code, params, title, body, priority}], data_points, generated_at}`; see §6 "i18n" for the codes |
| `PUT /coach/target` | `AvatarParams` (no lighting) | `{ok}` |
| `POST /challenge/goal` | `{goal_type, target_*?, start_date, end_date}` | `{ok}` |
| `GET /challenge/progress` | — | `{goal, current_*, progress_pct, days_remaining, is_completed, discount_eligible}`; 404 `challenge_not_set` if no goal |
| `DELETE /challenge/goal` | — | `{ok}` |
| `GET /supplements/plan` | — | `[{id, supplement, days_of_week, created_at}]` in the order added |
| `POST /supplements/plan` | `{supplement, days_of_week?}` (default every day) | 201 the item; 409 `supplement_plan_duplicate` / `supplement_plan_limit`; 422 empty or over 50 characters, no day, a day outside 1–7, unknown fields |
| `PATCH /supplements/plan/{id}` | any of `supplement, days_of_week` | The item; 404 `supplement_plan_not_found` (also another user's id); 409 `supplement_plan_duplicate`; neither field can be cleared |
| `DELETE /supplements/plan/{id}` | — | 204; 404 `supplement_plan_not_found` |
| `GET /supplements/today` | `X-Timezone` | `{date, items[{id, supplement, done}]}`: the items planned on the user's local weekday, each `done` if logged on the local date |

Contract drift between client and server (fields the server drops silently): `WorkoutLogEntry.weight_kg`, `DietLogEntry.carbs_g/fat_g`, `AvatarParams.photo_enhanced`, `SessionRecord.photo_ids`, and the `X-User-Id` header.

---

## 6. State management and configuration

### Flutter state

| Concern | Where | Mechanism |
|---|---|---|
| Auth token and user id | `SessionStore` ([session_store.dart](flutter_app/lib/services/api/session_store.dart)): `flutter_secure_storage` keys `mirror_token`, `mirror_user_id`, always written and cleared together (since 2026-12-28; on iOS Keychain items survive an uninstall, SharedPreferences don't). Sessions older builds saved in SharedPreferences are not read: those users sign in once more. `android:allowBackup="false"` | Read through `AuthApi.getToken()` by every `XxxApi._headers()`, and by the router. `SessionEvents.expire` runs one call at a time so parallel 401s end the session once |
| Onboarding done | prefs `mirror_onboarded_user`: the user id of the account that finished onboarding on this device, copied from `GET /users/me` `onboarded` | Router redirect (`routeRedirect`); cleared when the session ends |
| Profile | `profileProvider` (FutureProvider, `GET /users/me`); `profileApiProvider` for saving | Me header, input screen; reset when the session ends. Nothing about the profile is kept on the device |
| Body photos taken on the photo step | image_picker's files (Android: `<uuid><digits>.jpg` and its `scaled_` copy in the app's cache folder; iOS: the returned file) | Not kept: `PickedPhotos` ([picked_photos.dart](flutter_app/lib/services/picked_photos.dart)) deletes the uploaded ones right after the upload, and when the step closes the rest and every camera file in the cache folder, e.g. the empty original of a cancelled capture (since 2026-12-29, §8.2 #38) |
| Language | prefs `locale` (`system`\|`zh`\|`en`) → `appLanguageProvider` (Notifier), loaded in `main()` before `runApp` | Drives `MaterialApp.locale`; see §6 "i18n" |
| Sessions | `sessionsProvider` (AsyncNotifier) and the derived `latestSessionProvider`, `streakProvider`, `weekWorkoutMinutesProvider`, `todayWorkoutMinProvider` | home_provider.dart |
| Logs | `todayStatsProvider` (FutureProvider); log sheets `ref.invalidate` it after saving | |
| Predict, coach, challenge | `predictMetricsProvider.family(weeks)`, `coachSuggestionsProvider`, `challengeProgressProvider` (autoDispose FutureProviders) | |
| Target avatar | `targetParamsNotifierProvider` (StateNotifier, in-memory) | Saved to the server but **never loaded back**, so it's lost on restart |
| Screen-local data | `setState` in result, history, compare, snapshot, coach, input and onboarding | |

Riverpod API styles are mixed: legacy `StateNotifier`, `Notifier`, `AsyncNotifier` and `FutureProvider`. `authProvider`, `currentUserIdProvider`, `sessionDetailProvider` and `inputDraftProvider` are defined but **unused**.

**Theming.** Tokens live in `core/theme/design_tokens.dart` (`MirrorColors`, `MirrorText`, `MirrorDuration`, `MirrorCurve`) and the home-specific `features/home/home_design.dart` (`kHomeBg`, `kGold`…). There's only a light theme, while the home screen is a dark "immersive" page. The brief asks for light and dark.

**i18n.** See "i18n" below. Only some screens are migrated so far.

### Backend configuration

Environment variables only (§2.2). `load_dotenv()` runs at the top of `main.py`. Since 2026-12-27, `config.settings()` (called when `main.py` is imported) reads and checks `APP_ENV`, `JWT_SECRET`, `DEV_MODE`, `CORS_ORIGINS` and (since 2026-12-28) `PHOTO_ANALYSIS_PROVIDER`, `STORAGE_BACKEND`, `UPLOAD_DIR` and the `OSS_*` settings and raises `ConfigError` listing every problem; `APP_ENV=production` adds the production checks. The other variables are still read at import time as module globals in `auth/service.py`, `auth/rate_limit.py` and `services/analysis/anthropic.py`. `services.storage.get_storage()` builds the storage backend once from the settings. There is no logging configuration.

### Login identifiers and send limits (since 2026-10-27)

**The backend (`auth/identity.py`) is the source of truth.** The app (`core/validation/login_identity.dart`) applies the same rules only for UX.

- **Phone:**
  - The input must carry a country code, so the app always sends `+…`. Spaces, dashes, dots and parentheses are ignored.
  - The number must be valid for its region **and** be `MOBILE` or `FIXED_LINE_OR_MOBILE` (US/CA can't distinguish). Fixed line, toll-free, premium-rate, VoIP etc. are rejected.
  - Normalized to **E.164**, which is used as the OTP key, the stored `users.phone` and the lookup key.
- **Email:** trimmed and lowercased, then validated as `EmailStr` (no DNS). That value is the OTP key and the stored value; `users.email` is `CITEXT`.
- **Errors:** 422 with a Chinese `detail` and a `code` (the app's own checks return the same codes):
  - `phone_empty`: 请输入手机号 (enter a phone number)
  - `phone_needs_country_code`: 请选择国家/地区代码，例如 +86 (choose a country code, e.g. +86)
  - `phone_invalid`: 该国家/地区的手机号格式不正确 (invalid mobile format for this country)
  - `phone_not_mobile`: 仅支持手机号，不支持座机、免费电话等号码 (mobile numbers only, no landline or toll-free)
  - `email_empty`: 请输入邮箱 (enter an email)
  - `email_invalid`: 邮箱格式不正确 (invalid email format)
- **SMS routing:** China goes to Aliyun with the national number; every other country goes to Twilio in E.164.
- **Verifying codes (since 2026-12-27):** codes come from `secrets`. Each code allows 5 wrong tries: tries 1–4 return 400 `code_invalid`; the 5th voids the code and returns 429 `code_attempts_exceeded` (验证码错误次数过多，请重新获取), after which even the right code fails until a new one is sent. Sending a new code resets the count. The comparison is constant-time.
- **Provider failures (since 2026-12-27):** the response carries only `sms_send_failed` "SMS could not be sent" or `email_send_failed` "Email could not be sent" (500), and `apple_token_invalid` "Apple sign-in failed" (400). Provider error text can repeat the number or address, so it is never returned or logged: the log has the masked destination (`+861*******00`, `ja***@example.com`) and only the provider's HTTP status and error code (`ProviderError` in `auth/service.py`), or the exception type.
- **Apple email (since 2026-12-27):** if the email in a new Apple account's token already belongs to another account (e.g. an email login), the Apple account is created without an email, the accounts are not linked, and a warning with the email masked is logged.
- **Legacy numbers:** older builds stored whatever was typed (`13800138000`, `8613800138000`, `+86 138 0013 8000`).
  - Login matches stored values by digits: country code + national number for any country, and the bare national number **for China only**, since old input without a code was always China.
  - A matched legacy row is rewritten to E.164 on login.
  - If another row already holds that E.164 value, nothing is rewritten or merged: the collision is logged with the number masked, and the E.164 row wins.
- **Send limits (`auth/rate_limit.py`), on `/auth/phone/send` and `/auth/email/send`:**
  - **Per destination:** 1 per 60 s and 5 per hour.
  - **Per client IP:** 5 per minute and 20 per hour, configurable via `AUTH_SEND_LIMIT_IP_*`.
  - Exceeding a limit returns 429 "请求过于频繁，请稍后再试" (too many requests, try again later), code `rate_limited`, with `Retry-After`.
  - Only sends that pass every limit are counted; rejected and invalid requests use no quota.
  - ⚠️ **The counters are in memory and per process.** With more than one backend instance (or `uvicorn --workers` > 1), each instance counts separately and the effective limit multiplies. **Move them to a shared store (e.g. Redis) before scaling out.** The same applies to the OTP store in `auth/service.py`.
  - The client IP is the direct peer. Behind a reverse proxy, configure trusted forwarded-for headers, or every user will share the proxy's IP limit.
- **Country picker:**
  - Search covers Chinese name, English name, ISO code and dialing code. For a shared code (`+44`, `+1`), the main country comes first.
  - The default comes from the device locale, falling back to China. Typing or pasting `+…` makes the picker follow.
  - `phone_numbers_parser` has no country names, so `lib/core/data/country_names.dart` is **generated from Unicode CLDR** by `tool/gen_country_names.py` (dev-time Babel). Re-run it after upgrading `phone_numbers_parser`.
  - Each row shows the name in the app language, with the other language underneath. In English the list is sorted by English name; in Chinese (since 2026-12-27, §8.2 #10) by the pinyin of the Chinese name, then the English name. The pinyin key (toneless syllables separated by spaces, ü written `v`, e.g. 德国 `de guo`) is generated with the names by `tool/gen_country_names.py` (`pip install babel pypinyin`; the header records both versions). Characters with more than one reading are checked by hand: `READING_FIXES` in the generator overrides the readings pypinyin gets wrong in country names (e.g. 秘鲁 `bi lu`, 洪都拉斯 `du`), and the generator stops if a fix no longer matches a name.

### i18n (since 2026-11-15)

- **Setup:**
  - `l10n.yaml` generates the `S` class from `lib/core/l10n/app_zh.arb` (template) and `app_en.arb`.
  - The generated `app_localizations*.dart` files are committed. `flutter gen-l10n` (or any build) refreshes them.
- **Language:**
  - With **Follow system** (the default), any Chinese variant (`zh-Hant` and `zh-TW` included) gets Simplified Chinese, and English gets English. Any other device language falls back to Chinese (`resolveAppLocale` in `providers/locale_provider.dart`).
  - The Me screen's LANGUAGE row overrides this with Follow system, 简体中文 or English. The choice is saved in prefs `locale` and read in `main()` before `runApp`, so the first frame is already in the right language.
- **Adding text:**
  - Add the key to **both** ARB files and use `S.of(context).key`.
  - All-caps decorative labels (`SIGN  ·  OUT`, `CONTINUE WITH`…) are in the ARB files too, with the **same English value in both languages for now**. To translate them, change only `app_zh.arb`.
- **Checks:** `test/l10n_test.dart` fails if:
  - the two ARB files have different keys or placeholders;
  - an English message contains Chinese;
  - any file listed in `migratedFiles` gets a Chinese string literal back. Add each file to that list when you migrate it.
- **Server errors:**
  - Raise `api_errors.ApiError(status, code, detail)` for any error the user may see. The response is `{detail, code}`, and `detail` stays the Chinese text older builds display.
  - The app maps codes in `lib/core/l10n/error_text.dart` (`errorCodeText`, `serverErrorText`). For a code the app doesn't know, it shows `detail` on 400/422/429, and otherwise a network error with the status.
  - Codes are API contract: add new ones, never rename or reuse one.
  - Current codes:
    - `phone_empty`, `phone_needs_country_code`, `phone_invalid`, `phone_not_mobile`, `email_empty`, `email_invalid` (422)
    - `rate_limited` (429), `code_attempts_exceeded` (429, `/auth/*/verify`; since 2026-12-27)
    - `code_invalid`, `apple_token_invalid` (400)
    - `predict_not_enough_data` (400, `GET /predict` without weight on 2 local days at least 7 days apart in the last 90 days; the app shows its own "not enough data" state)
    - `challenge_not_set` (404, `GET /challenge/progress` with no goal; the app shows the setup view, not the text)
    - `birth_year_out_of_range` (422, `PATCH /users/me`), `profile_incomplete` (400) and `terms_not_accepted` (422, `POST /users/me/onboarding`); since 2026-12-06
    - `supplement_plan_duplicate`, `supplement_plan_limit` (409) and `supplement_plan_not_found` (404), `/supplements/plan`; since 2026-12-10
    - `sms_send_failed`, `email_send_failed` (500)
    - `user_not_found` (404, `/auth/me` and `/users/me`; not shown by the app)
  - Errors still without a code, none shown to users as text:
    - 401s (`Missing Bearer token`, `Invalid or expired token`, `Account no longer exists`): `ApiHttp` ends the session and the app shows its translated session-expired snackbar;
    - the `X-Timezone` 422s in `clock.py` (the app always sends the header);
    - `Session not found` (English), and FastAPI's validation 422s for `PATCH /users/me` (the app's pickers stay inside the ranges; the nickname field is limited to 30);
    - the photo upload checks (400/413/415, English), and the photo lookups `照片编号格式不正确` (422), `未找到对应的照片` and `尚无体型分析结果` (404), which `PhotoApi` turns into technical exceptions.
- **Coach cards** (`GET /coach/suggestions`, `backend/routers/coach.py` → `suggestion_cards`): each card has a `code` and numeric `params` next to the unchanged Chinese `title`/`body` (older builds show those). The app's `core/l10n/coach_text.dart` turns code + params into text; an unknown code, or a missing param, shows the server text. Codes are API contract, like error codes:

  | Code | Params | Category |
  |---|---|---|
  | `training_not_started` | — | training |
  | `training_few_days` | `days` (int, 1–2) | training |
  | `training_on_track` | `days` (int, ≥ 3) | training |
  | `weight_stable` | — | nutrition |
  | `weight_up` | `delta_kg` (float, 1 decimal) | nutrition |
  | `weight_down` | `delta_kg` (float, 1 decimal, positive) | nutrition |
  | `diet_start_logging` | — | nutrition |
  | `recovery_after_strength` | — | recovery |
  | `recovery_sleep` | — | recovery |

  `test/coach_me_l10n_test.dart` reads `coach.py` and fails if the app and the backend disagree on the set of codes, or if a Chinese body differs from the server's.
- **Stored values stay Chinese:** some values are data, not display text, so translate only how they are shown, never the value sent to the server.
  - They are defined once in `lib/models/log_values.dart`, and `lib/core/l10n/log_value_labels.dart` turns them into labels.
  - In Chinese the label is the stored value itself. A value with no label (a custom name or old data) is shown as it is.
  - `test/log_values_test.dart` pins the exact values, checks the meal list against the CHECK in `backend/migrations/` and the `无氧` comparison in `coach.py`, and saves each sheet in English to assert the Chinese value goes over the wire.

  | Set | Stored values → English label | Why the value must not change |
  |---|---|---|
  | `MealValue` (`diet_logs.meal`) | 早餐 Breakfast, 午餐 Lunch, 晚餐 Dinner, 加餐 Snack | DB CHECK constraint |
  | `WorkoutLogType` (`type`) | 有氧 Cardio, 无氧 Strength, 普拉提 Pilates, 球类 Ball sports, 其他 Other | `coach.py` compares `无氧` |
  | `WorkoutSubType` (`sub_type`) | 跑步 Running, 跳绳 Jump rope, 跳操 Dance aerobics, HIIT, 游泳 Swimming, 爬山 Hiking, 骑行 Cycling, 其他 Other, 垫上普拉提 Mat Pilates, 器械普拉提 Reformer Pilates, 篮球 Basketball, 羽毛球 Badminton, 网球 Tennis, 乒乓球 Table tennis, 足球 Soccer | calorie estimate compares 跑步/跳绳/HIIT; stored data |
  | `MuscleGroupValue` (`muscle_group`) | 胸 Chest, 背 Back, 腿 Legs, 肩 Shoulders, 手臂 Arms, 核心 Core | keys of `exercise_library.dart`; stored data |
  | `SymptomValue` (`period_logs.symptoms`) | 痛经 Cramps, 情绪波动 Mood swings, 水肿 Bloating, 长痘 Acne, 疲劳 Fatigue, 腰酸 Lower back pain | stored data |
  | `SupplementValue` (`supplement_logs.name`) | 蛋白粉 Protein powder, 肌酸 Creatine, 维生素D Vitamin D, 胶原蛋白 Collagen, 鱼油 Fish oil, 维生素C Vitamin C, 铁 Iron, 叶酸 Folic acid, 镁 Magnesium, 锌 Zinc | stored data; custom names are stored as typed |
  | Food library names (`diet_logs.food_name`) | the 48 names in `constants/food_library.dart`, e.g. 鸡胸肉 Chicken breast, 豆浆 Soy milk (unsweetened), 饺子（猪肉白菜） Pork & cabbage dumplings | stored data; other names are stored as typed |

  Workout intensity (`low`/`medium`/`high`) and period phase (`start`/`ongoing`/`end`) were already English codes, so only their labels moved to the ARB files.
- **Exercise and food libraries (since 2026-12-22, §8.2 #9):** `constants/exercise_library.dart` (60 exercises, 5 equipment values) and `constants/food_library.dart` (48 foods) keep their Chinese names as the values. `core/l10n/library_labels.dart` gives the labels (`exerciseLabel`, `equipmentLabel`, `foodLabel`; 113 ARB keys whose Chinese values are the names) and the search:
  - `searchExercises` and `searchFood` match the name or equipment in either language, whatever the app language (trimmed, spaces folded, case ignored), in library order. So 深蹲 finds Squat in English and "squat" finds 深蹲 in Chinese. No pinyin search.
  - The diet sheet fills the name field with the label; on Save, `foodPresetFor` turns a library food's label in either language back into its Chinese name ("Banana" → 香蕉). A name that isn't a library label, including an edited one, is stored as typed.
  - Exercises are only shown: the chosen exercise isn't sent (§8.2 #31).
  - `test/library_labels_test.dart` checks that every entry has a unique English label and that the Chinese label equals the stored name.
- **Typed workout names under "Other" (since 2026-12-22):** when the name typed under Other is a preset sub-type in either language (`workoutSubTypeFor`; "Other" and type names never match), the sheet shows a tappable suggestion, e.g. "Switch to Ball sports · Table tennis?" / "改为 球类 · 乒乓球？". Tapping it switches the type and sub-type (so 球类 / 乒乓球 is stored); otherwise the workout is saved as typed under 其他.
- **Log sheets on a phone (since 2026-12-22):** the chip rows that ran off a phone screen now wrap onto a second line: the workout type row (it was a horizontal scroll with no sign that it scrolls, so "Other" was off screen in English), the workout intensity, diet meal and entry method, and health phase and flow rows. The health PERIOD title, the workout "with weight" label, the calorie estimate row and the sleep duration box also fit at font scale 2.0. The calorie row stays on one line (label left, number and Edit right) when it fits and wraps otherwise; the sleep duration box keeps the full width.
  - **Tests use a phone-sized window:** `test/log_sheets_layout_test.dart` opens all five sheets at Pixel 8 size (1080 × 2400 px, 2.625 dpr) in both languages at font scale 1.0 and 2.0, steps through their states and fails on any overflow. The sheet tests in `log_values_test.dart` and `library_screens_test.dart` use the same window instead of the earlier 1200 × 3000 one, and the wide-window workaround for the "Other" suggestion tests is gone.
  - **Emulator check (2026-12-22, Pixel 8, account 02, both languages, font scale 1.0 and 2.0):** the library and the workout picker show names in the app language ("squat" finds Squat / 深蹲 and the other squats); in English on the phone, Other → "table tennis" → tapping "Switch to Ball sports · Table tennis?" selected Ball sports / Table tennis and saved 球类 / 乒乓球; in Chinese the suggestion read 改为 球类 · 乒乓球？ (2.0) and 改为 有氧 · HIIT？ (1.0) and switched when tapped; the diet search found Chicken breast / 鸡胸肉 and 香蕉 for "banana", and saving Chicken breast stored 鸡胸肉; every sheet's rows stayed on screen at both scales (at 2.0 in Chinese the sleep times wrap to 下午 / 10:30 inside their boxes); the library Back link fits beside the centred title at 2.0. The two rows saved for the check were deleted and the row counts match those before it.
- **Migrated so far:**
  - Me;
  - login (screen, validation messages, country picker, server errors) and the expired-session snackbar;
  - the home FAB and the five log sheets;
  - onboarding and photo capture. Photo-angle labels and the analysis status text moved out of `models/body_photo.dart` into `core/l10n/photo_labels.dart` (`photoAngleLabel`, `photoAngleHint`, `bodyAnalysisStatusLabel`). `PhotoException` messages are now technical English with the HTTP status, because no screen shows them;
  - Me, challenge, coach (including the cards above) and the exercise library. The library's muscle-group chips use the stored `MuscleGroupValue`s with `muscleGroupLabel`; exercise names and equipment are translated since 2026-12-22 (above). `UnauthorizedException.toString()` is now technical English; users see the translated session-expired snackbar;
  - records: input, history, snapshot, compare and predict. Session workout types and intensity (`WorkoutType`, `Intensity` in `models/models.dart`, stored by enum name) get their labels from `core/l10n/session_labels.dart`. `PredictApi` recognises the `predict_not_enough_data` code (not every 400). Dates (`2026.11.15`) and month abbreviations (`NOV`) are the same in both languages, as before.
- **Remaining:** no app screen outside the avatar-owned files (below) has Chinese string literals left. Still Chinese by design: the stored values (`models/log_values.dart`), the library names in `constants/` (shown through `library_labels.dart`) and the country names' Chinese column (`core/data/country_names.dart`, shown next to the English name).
- **Avatar-owned files (not migrated, for the avatar owner):** these files belong to the 3D avatar work and were left untouched. Each string needs an ARB key; `loadFailed` and `retry` already exist.

  | File | Strings |
  |---|---|
  | `features/home/home_screen.dart` | `数据加载失败，请检查网络连接` (156), `重试` (162) |
  | `features/home/widgets/mirror_hud.dart` | `NOW` (79), `TARGET` (97), `摄入` (114), `消耗` (124), `运动` (138), `睡眠` (144), `连续 $streak 天` (184, needs a placeholder). These are the home screen labels; still shown in Chinese on the English home screen (seen 2026-12-06, §8.2 #24) |
  | `features/result/result_screen.dart` | `加载失败` (102), `重试` (106), `返回` (138), `BODY  ·  METRICS` (181), `你的体重` (215), `SAVE  ·  SHARE` (271), `TIME · COMPARE` (285), `NOW` (324), `体脂率` (362), `瘦体重` (400), `腰围` (426) |
  | `core/widgets/body_viewport.dart` | `拖动旋转` (56; shown in Chinese on the English Predict and Compare screens, seen 2026-12-05) |
  | `features/home/widgets/unity_view_wrapper.dart` | `UNITY ✓` (178, debug badge) |

### Photo analysis data contract (since 2026-11-14)

**Flow:**
1. After uploading body photos, `photo_capture_screen.dart` calls `latestBodyAnalysisProvider.notifier.analyze(photoIds)` in the background; the user isn't blocked.
2. The backend runs the analyzer chosen by `PHOTO_ANALYSIS_PROVIDER` (`services/analysis/`) and **stores every run** in `body_analyses`, including disabled, unavailable and failed ones, and returns the record.
   - **`disabled`** (the default, since 2026-12-28): the photos are stored on the server and sent nowhere; they aren't even opened. Every run is stored with status `disabled` and no values.
   - **`anthropic`**: Claude vision, as described below.
3. The provider holds the latest record. It loads from `GET /photos/analysis/latest` on first read and is reset on sign-out.

**Record** (`body_analyses` row = API response = Flutter `BodyAnalysis`):

| Field | Type | Null? | Meaning |
|---|---|---|---|
| `id` | UUID | no | Analysis run ID |
| `status` | `ok` \| `unavailable` \| `failed` \| `disabled` | no | `ok`: **at least one** proportion was estimated (enforced by a DB constraint). `unavailable`: no `ANTHROPIC_API_KEY` on the server. `failed`: see `detail`. `disabled` (since 2026-12-28): analysis is turned off on the server (`PHOTO_ANALYSIS_PROVIDER=disabled`). Unknown values are treated as `failed` by the app |
| `created_at` | timestamptz | no | When the run finished; aware UTC from `clock.now_utc()` (the app converts it to local time) |
| `model` | text | yes | Model ID used (e.g. `claude-haiku-4-5-20251001`); null when `unavailable` or `disabled` |
| `photo_ids` | UUID[] | no | Photos submitted. No foreign key, so IDs stay even if a photo is deleted later |
| `shoulder_width_norm` | float 0–1 | yes | Relative shoulder width: 0 = narrow, 1 = very broad |
| `waist_norm` | float 0–1 | yes | Relative waist circumference: 0 = very slim, 1 = very wide |
| `hip_norm` | float 0–1 | yes | Relative hip width: 0 = narrow, 1 = very wide |
| `limb_proportion_norm` | float 0–1 | yes | Relative limb length vs torso: 0 = short limbs, 1 = long limbs |
| `detail` | text | yes | Reason for `unavailable`/`failed`/`disabled` (e.g. `API error 529 (InternalServerError)`, `no photo in a supported format …`), or a note on an `ok` run (e.g. `skipped 1 photo(s): HEIC/HEIF`). For logs and debugging, not for display |

**Units and null rules:**
- Proportions are **unitless model estimates on a 0–1 scale**, not measurements in cm. They're clamped to [0, 1], and the DB enforces the range.
- Each proportion is `null` when the model didn't estimate it, and **all four are always `null` unless `status` is `ok`**. Consumers should treat `null` as "keep the current value".
- On an `ok` run, any subset may still be `null`.

**Images:**
- Claude accepts only JPEG, PNG, GIF and WebP. The backend detects each photo's real type **from its bytes**, not its file name; the app names every upload `<angle>.jpg`.
- HEIC/HEIF (uploadable, but not accepted by the API) and unreadable files are **skipped**. If nothing usable remains, the run is `failed`.
- The app itself always uploads JPEG, so HEIC only comes from other clients. To analyze HEIC, convert server-side first (e.g. with `pillow-heif`); this isn't done yet (§8.2 #8).

**Development data (2026-12-28):** the 11 photos `mirror_db` held from development (5 test accounts, June–October 2026) were deleted with their files in `backend/uploads/`, after a `pg_dump` checked with `pg_restore --list`. There were no analyses to delete.

**Failure handling:** API errors (4xx/5xx after the SDK's 2 retries), connection errors or timeouts (60 s), refusals and unparseable replies are all stored as `failed` and returned with **HTTP 200**, never a 500. The client uses `anthropic.AsyncAnthropic`, so the server isn't blocked during the call.

**Reading it in the app:**
- `ref.watch(latestBodyAnalysisProvider)` gives an `AsyncValue<BodyAnalysis?>`.
- `.values` is a `PhotoAnalysisResult` (`shoulderWidthNorm`, `waistNorm`, `hipNorm`, `limbProportionNorm`).
- `bodyAnalysisStatusLabel(S.of(context), analysis.status)` (`core/l10n/photo_labels.dart`) gives the status text in the app language. It replaced `BodyAnalysis.statusLabel`, so the model holds data only. For `disabled` it is "AI analysis is off" / 「AI 分析未开启」 (since 2026-12-28); no screen shows any status yet.
- `PhotoApi.fetchLatestAnalysis(okOnly: true)` (`?status=ok`) gets the latest run that has values.

> **Note for the avatar owner (decision needed):** `AvatarParams.applyPhotoAnalysis` (`models.dart`) reads the key **`shoulder_norm`**, but the analysis field is **`shoulder_width_norm`**. Passing the analysis values directly would silently ignore the shoulder estimate.
> - **Current bridge:** `PhotoAnalysisResult.toAvatarOverrides()` (`body_photo.dart`) returns `{shoulder_norm, waist_norm, hip_norm}`, so `base.applyPhotoAnalysis(analysis.values.toAvatarOverrides())` works today without changing avatar code. This is tested in `test/body_analysis_test.dart`.
> - **Your choice:** either change `applyPhotoAnalysis` to read `shoulder_width_norm` (then drop the adapter), or keep using the adapter.
> - **`limb_proportion_norm` has no consumer:** `AvatarParams` has no matching field, and the adapter doesn't pass it.
> - **Not wired yet:** nothing applies the analysis to the visible avatar.

> **Note for the avatar owner: predictions drive the avatar on Predict and Compare.**
> - `predict_screen.dart` (`_avatarParamsFromMetrics`) and `compare_screen.dart` (`_avatarParamsFromPredict`) convert the `GET /predict` response into `AvatarParams` and pass them to `BodyViewport`.
>   - They start from a session's params, then add weight delta / 60 to `weightNorm` and waist delta / 30 to `waistNorm`, each limited to ±0.3 and clamped to 0–1.
>   - These files are not avatar-owned, but they decide what the avatar shows on those screens.
> - **Since 2026-12-05 (§6 "Prediction"):**
>   - A missing waist trend (`waist_delta_cm: null`) means no waist change: `(m.waistDeltaCm ?? 0) / 30.0`.
>   - Capped trends (`trend_capped`) make the predicted body shape move less than before.
>   - Tested in `test/records_l10n_test.dart` (the "avatar" tests).
> - You may want to own or adjust these mappings later. Body fat is not mapped at all today.

### Photo storage (since 2026-12-28)

Photo bytes go through `services/storage/` (`PhotoStorage`: `put`, `get`, `delete`, `delete_prefix`); `body_photos.storage_key` holds the key.

- **Keys:** `photos/{user_id}/{photo_id}.jpg` (`photo_key`), whatever the image type (the analyzer reads the type from the bytes). All of a user's photos start with `user_prefix(user_id)`, so `delete_prefix` removes them in one call; nothing calls it yet (account deletion will). Keys with empty, `.` or `..` segments or backslashes are refused, and a prefix must end with `/`.
- **Upload:** `photo_service.save_photo` stores the photo, then inserts its row; if the insert fails, the photo is deleted again.
- **`local`** (default): files under `UPLOAD_DIR` at the key's path. For development and a single server.
- **`oss`:** Aliyun OSS through the official V2 SDK. Every object is written with `x-oss-server-side-encryption: AES256`; no URLs are made (no presigning, no public ACL). Credentials come only from the ECS instance's RAM role (`alibabacloud-credentials`), fetched on the first request and refreshed by that library. The SDK is synchronous, so each call runs in a worker thread.
- **Production requires `oss`** (since 2026-12-28): with `APP_ENV=production` the backend refuses to start when `STORAGE_BACKEND` is `local` or unset, so no production photos sit unencrypted on the server's disk. Development keeps `local` as the default.
- **Before switching a deployment to `oss`** (no bucket exists yet; production can't start until it does): create a private bucket in the deployment's region with block public access on and default server-side encryption (AES256); give the ECS instance a RAM role whose policy allows only `oss:PutObject`, `oss:GetObject`, `oss:DeleteObject` and `oss:ListObjects` on that bucket; set `STORAGE_BACKEND=oss`, `OSS_REGION`, `OSS_BUCKET`, and the internal `OSS_ENDPOINT`. Photos already under `UPLOAD_DIR` are not copied over.

### Prediction (since 2026-12-05)

`GET /predict?weeks=N` (`backend/routers/predict.py`). The pure function `predict_metrics(rows, tz, weeks, today)` does the maths and `tests/test_predict.py` covers it. Every limit is a named constant at the top of the file.

- **Local days:** sessions are grouped by the user's local date from `X-Timezone`, so the endpoint requires the header (422 without it). Each day is one point per metric: the mean of that day's values. Several sessions on one day never make a trend.
- **Data needed** (`WINDOW_DAYS` 90, `MIN_DAYS` 2, `MIN_SPAN_DAYS` 7):
  - Only days in the last 90 local days (today included) count.
  - Each metric needs at least 2 distinct days, with the first and last at least 7 days apart.
  - Without that for weight, the response is 400 `predict_not_enough_data`. This covers no sessions, a single day, a span under 7 days, and nothing recent.
  - Without that for body fat or waist, that metric and its delta are `null`. There are no made-up defaults (previously 20 % / 75 cm). The app shows `—`.
- **Trend:** a least-squares line through the daily points, so one outlier counts much less than when only the two endpoints were used.
- **Cap** (`MAX_WEEKLY_CHANGE`):
  - The rate is limited to 1.0 kg, 1.0 percentage point of body fat, and 1.5 cm of waist per week.
  - The result is then kept inside the input validation ranges (`OUTPUT_RANGE`: weight 20–300 kg, body fat 3–70 %, waist 40–200 cm).
  - If either applied to any metric, `trend_capped` is `true`, and the app shows "Limited to a realistic pace" / "已按合理变化速度限制" under the predicted weight.
- **Baseline: the mean of the latest logged day,** not the fitted line's value at that day.
  - This is the number the user actually recorded, and the one the avatar mapping starts from (the latest session's `AvatarParams`).
  - The delta is exactly rate × time, so the weekly cap bounds it: |delta| ≤ cap × weeks plus the elapsed time.
  - The cost: an unusual latest day moves the starting point (not the trend). The fitted line would hide that, but its value at the latest day can differ from anything the user logged.
- **Horizon: N weeks from today** in the user's timezone, not from the latest logged day.
  - If the latest data is 20 days old, the projection covers 20 days plus N weeks.
  - `weight_delta_kg` and the other deltas are measured against the latest logged day.
- **Confidence:**
  - The base is `CONF_MAX` (0.95) × (half from the number of weight days, full at `CONF_FULL_DAYS` 10, plus half from their span, full at `CONF_FULL_SPAN_DAYS` 90).
  - It's multiplied by `CONF_CAPPED_FACTOR` (0.5) when `trend_capped`.
  - It doesn't yet reflect how well the line fits.
- **`weeks`:** 1–26 (`MIN_WEEKS`, `MAX_WEEKS`), 422 otherwise. The app uses 4, 8 and 12.
- **`data_points`:** sessions with a weight in the window, shown as "Based on N records".
- **The app's hint:** the "not enough data" hint names the rule ("on 2 days at least a week apart" / "相隔至少 7 天的两天"), and so does the server's `detail`. Update both ARB files and `NOT_ENOUGH_DETAIL` if `MIN_DAYS` or `MIN_SPAN_DAYS` changes.

### Profile and onboarding (since 2026-12-06)

Onboarding and the profile belong to the **account**, not the device (`backend/routers/users.py`, `backend/profile_rules.py`; app: `services/api/profile_api.dart`, `providers/profile_provider.dart`, `core/router/app_router.dart`).

- **Flow:**
  1. Login (`auth_screen`) saves the token, then copies the server's `onboarded` to the device setting `mirror_onboarded_user` (the account's user id). It then goes home; the router sends an account that hasn't finished to `/onboarding`.
  2. `/onboarding`: consent, then nickname (optional), gender, age, height, weight, then goal. On open it loads the profile: an account that has already finished (e.g. a failed check at login) goes straight home, and an interrupted onboarding is filled in. The last step saves everything with `PATCH /users/me`.
  3. `/photo-capture`: uploading or skipping calls `POST /users/me/onboarding`, which records `onboarded_at` and `terms_accepted_at` (once), then sets `mirror_onboarded_user` and goes home. If it fails, the user stays on the step with the reason. The local photo files are deleted right after a successful upload and when the step closes (§8.2 #38). An upload fails after 30 s without sending anything and without an answer (`PhotoApi.uploadIdleTimeout`, counted from the last bytes sent, so slow uploads of up to 10 MB per photo aren't cut off); the request is cancelled, and the step shows "The upload took too long…" / 「上传超时…」 with Retry, keeping the photos (§8.2 #39).
- **Router** (`routeRedirect`, a pure function): onboarding is done only when `mirror_onboarded_user` equals the signed-in `mirror_user_id`. So another account on the same device goes through onboarding, an existing account on a new device skips it (login copies the server's record), and starting the app needs no network. Signing out or an expired session clears the setting. Once onboarded, `/auth` and `/onboarding` go home, but `/photo-capture` stays open so photos can be retaken from home (finishing it again calls `POST /users/me/onboarding`, which keeps the first timestamps).
- **What is stored where:** all profile values are on `users` (§5.1). The device keeps only the token, the user id and `mirror_onboarded_user`. The old prefs keys (`mirror_onboarded`, `mirror_photo_captured`, `mirror_terms_accepted`, `mirror_gender`, `mirror_age`, `mirror_height`, `mirror_weight`, `mirror_goal`) are no longer read or written; values left on existing devices are ignored.
- **Values** (`PATCH /users/me`; only the fields sent change; unknown fields are 422):

  | Field | Rule |
  |---|---|
  | `display_name` | Trimmed, inner whitespace folded to one space, 1–30 characters (`DISPLAY_NAME_MAX`); `null` or empty clears it |
  | `gender` | `female` or `male` |
  | `height_cm` | 100–250 (the picker offers 130–220) |
  | `birth_year` | From (local year − 100) to (local year − `MIN_AGE_YEARS`), in the `X-Timezone` year; 422 `birth_year_out_of_range` otherwise. The app sends local year − chosen age |
  | `goal` | `lose_fat`, `build_muscle`, `recomp`, `health` |
  | `start_weight_kg` | Over 20 and under 300, the session weight range (the picker offers 30–150) |
  | `locale` | `zh` or `en`, the app's supported languages (`Locale` in `backend/routers/users.py`); exact match, so `EN` or `zh_CN` are 422. Not sent by the app yet |

  Gender, height, birth year, goal and start weight can be changed but not cleared (422), since onboarding requires them. `locale` can't be cleared either (the column is NOT NULL, default `zh`). `target_avatar_params` is not accepted here (422); see the note below.
- **Minimum age (product/legal decision): 18.** The app collects body photos and health data, so users must be adults. It is one constant on each side: `MIN_AGE_YEARS` in `backend/profile_rules.py` (enforced on `birth_year`) and `kMinAgeYears` in `flutter_app/lib/constants/profile_rules.dart` (the onboarding age picker). Change both together; `test_profile_rules.py` and `profile_onboarding_test.dart` assert the value.
- **Nickname:** optional in onboarding, shown on the Me header and edited by tapping it. Empty shows "3D Mirror user" / "3D Mirror 用户" (`meUserName`). Apple sign-in fills an empty `display_name` from Apple's name (sent only on the first authorization) for new and existing accounts, cut to 30 characters, and never overwrites one.
- **Gender and height on Me (since 2026-12-10):** the PROFILE row shows them ("Female · 165 cm" / "女 · 165 cm") and opens a sheet with the Female/Male switch and the height wheel (130–220 cm in 0.5 steps); Save sends `PATCH /users/me {gender, height_cm}`. A failed save keeps the sheet open with the reason. Saving without moving the wheel keeps the stored height, even outside the wheel's range. The switch, the wheel and the picker sheet are shared with onboarding (`core/widgets/profile_pickers.dart`). The input screen has no gender toggle; it always used the profile's values (§8.2 #22).
- **Me header masking** (`features/me/account_mask.dart`): phones show the country code and the first 3 and last 2 digits of the national number (`+86 138 ****** 01`); a value that doesn't parse as a phone keeps only its last 2 digits; emails show the first 2 characters of the local part.
- **Existing accounts:** every account created before 2026-12-06 has no profile and `onboarded_at` NULL, so it goes through onboarding (including consent) on the next app start. No data was backfilled.

> **Note for the avatar owner: gender and height now come from the account profile.**
> - `input_screen` passes the profile's `gender` and `height_cm` to `AvatarParams.fromBodyData` (`models.dart`), instead of device settings with a `'male'` / 170 fallback. The avatar-owned files are unchanged.
> - Effect: new devices use the real values, and accounts sharing a device no longer inherit each other's. Every session saved before 2026-12-06 has `gender: female` (the old onboarding default) in `avatar_params`.
> - `result_screen.dart` and `unity_view_wrapper.dart` still read gender from the session's `avatar_params`, not from the profile.
> - Since 2026-12-10 gender and height can be changed on Me. **A change affects only sessions saved afterwards**: sessions already saved keep the old `gender` and `height_norm` in their `avatar_params`, so Result and History show the old body for them. Checked on the emulator: after switching the test account to male, 170 cm, the next session was saved with `gender: male` and `height_norm: 0.4`; the one before keeps `female` and `0.3`.

> **Note for the avatar owner: the target avatar (`users.target_avatar_params`).**
> - `PUT /coach/target` is the only write path. `PATCH /users/me` rejects the field (422), so the column holds only validated values.
> - Its shape is `TargetAvatarParams` in `backend/routers/coach.py` (seven `*_norm` floats and `gender`), matching the app's `AvatarParams` without the lighting and photo fields. Changing it is your call; update the model and `test_coach_target_roundtrip_via_users_me` together.
> - It is saved but never loaded back: `GET /users/me` returns it and nothing reads it (§8.2 "Other logic bugs", "Target avatar").

### Supplement plan and today's supplements (since 2026-12-10)

In-app reminders, not notifications: when the user opens the app, Home shows which of today's planned supplements have not been logged yet (`backend/routers/supplements.py`; app: `features/supplements/`, `services/api/supplement_api.dart`, `providers/supplement_provider.dart`). No notification permission, scheduling or background work.

- **The plan** (`supplement_plan_items`, §5.1): a supplement and the ISO weekdays it is planned on (1 = Monday … 7 = Sunday, default every day). No time of day. At most 20 items per account; names are trimmed with whitespace folded, 1–50 characters, unique per account ignoring case. Managed from Me → MY SUPPLEMENTS (`/supplements`): add, edit, delete, with preset chips or a custom name and Mon–Sun chips (weekday names from `intl`'s `DateFormat.E`).
- **Done today:** an item is done when `supplement_logs` has a row for the account on its **local date** (`X-Timezone`, §6 "Time rule") whose name matches: trimmed, whitespace folded, case ignored (`supplement_key`, Python `casefold`). Presets are matched by their stored Chinese value.
- **Typed preset names:** in the plan screen and the log sheet's name field, a name equal to a preset's Chinese or English label (trimmed, case ignored) selects that preset and is stored as its Chinese value (`supplementPresetFor` in `core/l10n/log_value_labels.dart`), e.g. "creatine " → 肌酸. So a custom "Creatine" can't sit beside the preset and never match it. Other names are stored as typed.
- **Where it shows:**
  - **Home:** `TodaySupplementsPrompt`, a strip above the + button listing today's items not logged yet. Tapping one opens the log sheet with it selected. Hidden when nothing is left, nothing is planned today, or the list fails to load.
  - **Log sheet:** a TODAY · PLANNED section with the items not logged yet. Opened from the + button they start selected; opened from one item, only that one is (a custom name goes in the name field, next to the dosage). Logging takes two taps: the item, then Save.
  - **Plan screen:** LOG on today's items not logged yet, "Logged today" on the rest.
  - **Me:** the MY SUPPLEMENTS row says how many are left today.
- **Refresh:** `todaySupplementsProvider` is reloaded after logging a supplement or changing the plan, and when the app returns to the foreground (so "today" is right after midnight). `supplementPlanProvider` is reloaded after changing the plan and also on returning to the foreground, so a change made on another device shows up. An app left open in the foreground across midnight keeps yesterday's list until one of these happens.
- **Accounts:** the plan and today's list are providers in the session's container (§6 "App sessions"), so another account never sees them. Nothing is stored on the device.
- **Text:** the overline labels MY · SUPPLEMENTS (Me), MY SUPPLEMENTS (plan screen), TODAY · SUPPLEMENTS (Home) and TODAY · PLANNED (log sheet) are English in both languages, like the other overlines (§6 "i18n"). Sentences, buttons and day names are translated (今日还有 1 种未记录, 记录, 周一).

> **Note for the avatar owner: the supplement strip on Home.**
> - `home_screen.dart` has **two new lines**: `import '../supplements/today_supplements_prompt.dart';` and `const TodaySupplementsPrompt(),` in the Stack, after the + button (Layer 3). Nothing else in your files changed.
> - **Why on Home:** the point is to show what is left when the app opens, and the app opens on Home. The other places (log sheet, plan screen, Me) only show it once the user goes there.
> - **The widget positions itself** (`Positioned(left: 24, right: 24, bottom: 232)`, above the load-error banner at 168 and the + button at 88), and returns an empty `Positioned` when hidden, because Home's Stack uses `StackFit.expand`.
> - **The position was set against the placeholder avatar,** not the real Unity one. Where it finally sits on Home (or whether it moves into the HUD) is **your decision**; changing `TodaySupplementsPrompt.bottom` or the `Positioned` in `features/supplements/today_supplements_prompt.dart` is enough.

### Big display numbers (since 2026-12-10)

- **The problem (§8.2 #20):** Cormorant Garamond's old-style digits 3, 5, 7 and 9 descend 0.275 em below the baseline (font metrics: ascent 0.924 em, descent 0.287 em). With a `height` below 1, Flutter splits the line box 76/24 around the baseline, so `MirrorText.displayHero` (76 px, `height: 0.9`) leaves 0.213 em and `displayXl` (52 px, `height: 0.95`) 0.225 em below it. The digit tails then reach into the text underneath.
- **The fix, per widget:** `TextHeightBehavior(applyHeightToLastDescent: false)` keeps the font's full descent below the last line and changes nothing above it. `CountUpText` takes it as an opt-in `textHeightBehavior` parameter (default unchanged). Predict's weight and body-fat numbers and Challenge's day count use it, with their units aligned to the digits' baseline and the numbers in `FittedBox(scaleDown)` so large font sizes shrink rather than overflow.
- **Why not in the shared styles:** a larger `height` in `displayHero` / `displayXl` (at least 1.16) also adds space above every number. Measured on the emulator, Result gained about 15 dp above 58.0 and about 8 dp above 20.0, which put the body-fat number lower than its neighbours. The styles are unchanged.

> **Note for the avatar owner: Result's big numbers still overlap the text below.**
> - On Result (`result_screen.dart`), the "5" of 58.0 reaches into 你的体重, the same bug as §8.2 #20. The fix needs **both** of these changes, made together:
>   1. pass `textHeightBehavior: const TextHeightBehavior(applyHeightToLastDescent: false)` to the two `CountUpText` hero numbers (weight, `displayHero`; body fat, `displayXl`);
>   2. change their two `Row`s from `CrossAxisAlignment.end` with `Padding(bottom: …)` on the unit to `CrossAxisAlignment.baseline` + `TextBaseline.alphabetic`, with no padding (as on Predict).
> - With only the first change, the number boxes grow at the bottom, and the bottom-aligned units drop below the digits. Measured on the emulator (Pixel 8, 2.625 px per dp): "kg" moved down 32 px (about 12 dp), from 10 px above the baseline to 22 px below it, and "%" moved down 19 px (about 7 dp).
> - Optional: wrap each row in `FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft)` with `mainAxisSize: MainAxisSize.min`, as on Predict.

### App sessions and navigation (since 2026-12-10)

- **One provider container and one router per sign-in session (§8.2 #27).** `AppSession` (`main.dart`) creates a `ProviderContainer` and a `GoRouter` from `createAppRouter()` (`app_router.dart`). When the session ends (sign-out, or a 401 for the stored token), it replaces both, rebuilds the app under them starting at `/auth`, and disposes the old ones. The global `appRouter` no longer exists.
- **What this changes on screen:** at a session end the old screens are unmounted immediately, with no page transition. Before, they faded out on the way to `/auth`.

> **Note for the avatar owner: navigating after the AppSession change.**
> - **Navigate through `context`:** `context.go` / `context.push` / `context.pop`, or `GoRouter.of(context)`. These reach the current session's router. Don't keep a router, a `ProviderContainer` or a `ref` in a static or global field, and don't call `createAppRouter()` yourself. A stored one belongs to a session that may have ended.
> - **After an `await`,** check `mounted` before using `context` or `ref`. The session can end during the wait, and its container is then disposed.
> - **Your files need no change (checked 2026-12-10):** `home_screen.dart` navigates with `context.push` (Predict, History, photo capture, Snapshots) and `result_screen.dart` with `context.pop`. `mirror_hud.dart`, `body_viewport.dart`, `unity_view_wrapper.dart`, `unity_bridge.dart` and `models.dart` don't navigate. The only code that used `appRouter` was in `main.dart`.
> - **Unity view:** home's Unity view is disposed at a session end with the rest of the old screens and created again after the next sign-in. It was already disposed then, because `/auth` is outside the shell that holds home.

### Time rule (since 2026-10-12)

- **Calendar dates are the user's local date**, never the server's or the database's.
  - The client sends the date explicitly where it matters (sleep, period, measurements, challenge start/end).
  - Server-side defaults use `clock.local_today(tz)`, with `tz` taken from the `X-Timezone` header via the `clock.user_timezone` dependency.
  - "Today" queries compare `(ts AT TIME ZONE <user tz>)::date`.
- **Instants are timezone-aware UTC.** The backend takes "now" only from `clock.now_utc()`, so tests can freeze it, and accepts only offset-aware datetimes (`AwareDatetime`).
- **Client side:**
  - `lib/services/api/local_time.dart` adds `X-Timezone` (from `flutter_timezone`) to every request and formats local dates.
  - Instants are sent with `toUtc().toIso8601String()`.
  - Server timestamps are parsed with `.toLocal()` so `.day`/`.month` are local.
  - Date arithmetic uses calendar math (`DateTime(y, m, d + n)`), not `Duration(days: n)`, which breaks across DST.
- **Why:** asyncpg treats a naive datetime as the backend host's local time. Before this rule, sessions written from `datetime.utcnow()` on a New York host were stored 4 h (EDT) / 5 h (EST) in the future, and "today" meant a UTC day in SQL but a host-local day in Python.
- **Pre-fix data:** `scripts/report_timezone_skew.py` is a read-only audit of rows written before the fix. On 2026-10-12 it found the 17 dev sessions correct (written by a UTC backend) and no sleep logs.

---

## 7. Tests

| Suite | Location | Status (run 2026-10-12) |
|---|---|---|
| Backend unit | `backend/tests/test_auth.py`, 8 tests | **8 pass** with `DEV_MODE=true` and with `DEV_MODE=false` (since 2026-12-27, §8.2 #5). The send tests patch `auth.router.send_*_otp` and check the send was awaited with the normalized phone or email. Since 2026-12-27 also `/health`: 200 with the fake pool, 503 when the pool isn't connected, the query fails or it hangs |
| Backend release blockers (unit, 2026-12-27) | `test_config.py` 62, `test_otp.py` 11, `test_provider_errors.py` 9, `test_apple_email_race.py` 2, `test_env_example.py` 2 | **86 pass**: the startup settings check (missing or unknown `APP_ENV`, missing `JWT_SECRET`, and each production refusal, all listed at once; since 2026-12-28 `PHOTO_ANALYSIS_PROVIDER`: unset or blank is `disabled`, unknown values refused; `STORAGE_BACKEND`: unset is `local`, `oss` needs `OSS_REGION` and `OSS_BUCKET`, unknown values refused, production refuses `local` set or unset); 5 wrong codes void a code (endpoint sequence 4×400, 429, then the right code 400) and a new code resets the count; provider failures with the number or address in their error text return and log none of it; an Apple email taken between the check and the insert; every variable the backend reads is in `.env.example` |
| Backend integration | `backend/tests/integration/test_api_integration.py`, 43 tests | **43 pass** against a live server and a disposable Postgres database (2026-11-16: checks for `predict_not_enough_data`, `challenge_not_set`, and code + params on coach cards). 2026-12-10: the 5 supplement-reminder tests were removed with the reminder fields |
| Backend timezone rules | `backend/tests/integration/test_timezone_rules.py`, 17 tests | **17 pass** (2026-12-05) in-process with a frozen clock against the same disposable database. The 7 predict tests cover: same local day → 400, local vs UTC day, a 2-day trend, and 422 without `X-Timezone` or with `weeks` out of range. Before the fix (at `a62d365`), the same-day test failed with 200 and 13.1 kg, reproducing §8.2 #18 |
| Backend predict (unit) | `backend/tests/test_predict.py`, 28 tests | **28 pass** (2026-12-05): local-day grouping, the 7-day/90-day rules, outliers at either end, caps, output ranges, null metrics, a 20-day-old baseline and horizon, confidence, and the §8.2 #18 same-day example (no DB) |
| Backend login identifiers (unit) | `backend/tests/test_identity.py`, 45 tests | **45 pass**: phone and email rules, legacy forms, SMS routing, rate limiter (no DB) |
| Backend login identifiers (integration) | `backend/tests/integration/test_auth_identity.py`, 41 tests | **41 pass** in-process against the disposable database: routes, 422/429, legacy rows, collisions |
| Backend photo analysis (unit) | `backend/tests/test_photo_analysis.py`, 29 tests | **29 pass**: image type detection, reply parsing, every outcome, using a fake Anthropic client (no network, no cost). Since 2026-12-28: every provider has an analyzer, and `disabled` neither calls the client nor opens the photos |
| Backend photo storage (unit, 2026-12-28) | `backend/tests/test_photo_storage.py`, 38 tests | **38 pass**: key format and refused keys and prefixes; the same contract on the local backend and on OSS against a fake of the SDK client (put/get/replace, missing photo, quiet delete, `delete_prefix` removing one user's photos only, not a user whose id shares the first characters); OSS writes with SSE AES256 and no ACL, closes the body, raises errors other than `NoSuchKey`, lists by prefix and deletes in batches of 1000; building the OSS backend makes no network call and uses the RAM role on first use |
| Backend photo analysis (integration) | `backend/tests/integration/test_photo_analysis_api.py`, 11 tests | **11 pass** in-process against the disposable database (needs `body_analyses`, i.e. the migrations applied); photos are stored locally in a temp dir. Since 2026-12-28 also: each upload is stored under `photos/{user_id}/{photo_id}.jpg`, with that key in its row. Each test sets `PHOTO_ANALYSIS_PROVIDER` itself. Since 2026-12-28: with `disabled` the photos are kept, nothing is sent, and a `disabled` row is stored and found by `?status=disabled` |
| Backend API error codes | `backend/tests/test_api_errors.py`, 4 tests | **4 pass**: `{detail, code}` shape and headers; plain `HTTPException` and validation errors unchanged |
| Backend coach cards (2026-11-16) | `backend/tests/test_coach_cards.py`, 11 tests | **11 pass**: every card's code and params, the exact Chinese title/body, sort order, JSON shape, and the full set of codes (no DB) |
| Backend profile rules (unit, 2026-12-06) | `backend/tests/test_profile_rules.py`, 46 tests | **46 pass**: the minimum age, the birth-year range, nickname cleaning, and the `PATCH /users/me` model (only fields sent, unknown fields including `target_avatar_params`, clearing, every range boundary, enums, `locale`) (no DB) |
| Backend profile and onboarding (integration, 2026-12-06) | `backend/tests/integration/test_user_profile.py`, 39 tests | **39 pass** in-process against the disposable database: `GET`/`PATCH /users/me` (including saving `locale` and rejecting other values without saving), the birth-year range in the local year (frozen at 23:30 on 31 Dec in New York), `POST /users/me/onboarding` (incomplete profile, terms, first timestamps kept, per account), and Apple sign-in filling an empty name for new and existing accounts without overwriting one (Apple's token check replaced). Since 2026-12-27: an Apple email already used by an email account is not stored or linked (a 500 before), a free one is stored |
| Backend deleted accounts (integration, 2026-12-27) | `backend/tests/integration/test_deleted_user.py`, 32 tests | **32 pass** in-process against the disposable database: a token for a deleted account gets 401 on each of the 29 authenticated routes (31 of the 32 tests failed before the fix), every authenticated route is in that list, and a non-UUID subject or a token without `Bearer ` gets 401 |
| Backend supplement plan (unit, 2026-12-10) | `backend/tests/test_supplement_plan.py`, 39 tests | **39 pass**: name cleaning and matching (case, spaces, `casefold`, no label mapping), the limits, and the request models (default days, sorting, boundaries, unknown fields, no clearing) (no DB) |
| Backend supplement plan (integration, 2026-12-10) | `backend/tests/integration/test_supplement_plan_api.py`, 45 tests | **45 pass** in-process against the disposable database: plan CRUD, duplicates ignoring case and spaces, the limit of 20, another user's id (404), 401/422; `/supplements/today` frozen at 23:30 Monday in New York (Tuesday in UTC): the local weekday, a Sunday-night log not counting, name matching; `supplement_logs` without the reminder columns; the plan's constraints in a database built by the migrations (since 2026-12-27; the upgrade from the old `supplement_logs` is no longer tested, as every database is past it). Mutation checks (UTC date, UTC weekday, exact names, no limit) each fail tests |
| Flutter | `test/body_analysis_test.dart`, `login_identity_test.dart`, `api_http_test.dart`, `home_provider_error_test.dart`, 47 tests | **47 pass** (2026-12-28: the `disabled` status and its label in both languages, a distinct label for every status, and `BodyPhoto` reading `storage_key`). `login_identity_test.dart` (29) also checks the country pinyin keys (format, 德国 `de guo`, 中国 `zhong guo`) and the list order in both languages (德国 before 中国 in Chinese; the 阿 countries in pinyin order; English unchanged) |
| Flutter i18n (2026-11-15) | `test/l10n_test.dart` (ARB parity, Chinese-literal check, locale resolution, persistence, runtime switch) and `test/error_text_test.dart` (code → text in both languages, response parsing, fallbacks), 23 tests | **23 pass** |
| Flutter smoke test (2026-11-15) | `flutter_app/test/widget_test.dart`, 2 tests | **2 pass**: pumps the real app root (`AppSession` since 2026-12-10, before that `MirrorApp` in a `ProviderScope`) and checks a signed-out start shows the login screen, in Chinese and in English. Replaced the counter template, which didn't compile |
| Flutter stored log values (2026-11-15) | `test/log_values_test.dart`, 16 tests | **16 pass**: exact stored values, backend CHECK/`coach.py` agreement, labels in both languages, and each log sheet saved in English sends the Chinese value. Since 2026-12-22: typed workout names under "Other" match preset sub-types in either language |
| Flutter onboarding and photos (2026-11-15) | `test/onboarding_l10n_test.dart`, 4 tests, plus a photo-angle label test in `body_analysis_test.dart` | **pass**: onboarding walked through in English (since 2026-12-06: the profile is sent with `PATCH /users/me` and nothing is stored on the device), Chinese text including the nickname row, photo capture in both languages, and (2026-12-10) each step starting at the top |
| Flutter profile and onboarding (2026-12-06) | `test/profile_onboarding_test.dart`, 17 tests | **17 pass**: `routeRedirect` for every combination of token, user id and onboarded account (since 2026-12-29: an onboarded account may open the photo step, §8.2 #37); `UserProfile` JSON; the age limits; sign-out clearing the onboarded account; the new error codes in both languages; onboarding going home for an onboarded account, pre-filling an interrupted one, showing the minimum age, and staying with the reason when the save is rejected; the photo step finishing onboarding, or staying on failure |
| Flutter Me profile (2026-12-06) | `test/me_profile_test.dart`, 14 tests | **14 pass**: phone, email and unparseable masking; the header with and without a nickname in both languages; a long nickname on one line; editing and clearing the nickname; a failed save keeping the sheet open; (2026-12-10) the PROFILE row in both languages, changing gender and height, saving unchanged values (including a height outside the wheel), cancelling, and a failed save |
| Flutter records (2026-11-16) | `test/records_l10n_test.dart`, 22 tests | **22 pass**: workout-type and intensity labels (Chinese unchanged), the predict error code, and the input, history, snapshot and predict screens in English and Chinese with no overflow, including history compare mode without a prediction, the snapshot values sharing one baseline, and the English input title. Since 2026-12-05 it also covers predictions with null body fat and waist (`—`), the `trend_capped` caption in both languages, and the predict-to-avatar mappings on Predict and Compare. The tests with predicted numbers ignore RenderFlex overflows, because the 1-em-per-glyph test font is far wider than the display fonts; that layout is checked on the emulator. Since 2026-12-10: Predict's big numbers keep the font's descent and share a baseline with their units, HISTORY · COMPARE opens history in compare mode with the oldest and newest sessions selected (and history opened normally or empty is unaffected), and the input screen has no gender toggle |
| Flutter Me and Coach (2026-11-16) | `test/coach_me_l10n_test.dart`, 16 tests | **16 pass**: since 2026-12-27 the Challenge metric table at font scale 0.5, 1.0 and 2.0 in both languages (values and headers each on one line, no overlap or overflow; one row when it fits, the label above the columns otherwise; §8.2 #26). Also: coach codes match `coach.py`, Chinese card text equals the server's, English text with params, fallbacks, JSON parsing, the coach, exercise library and challenge screens in English, and the goal-slider label column (fits the widest label; 52 in Chinese). Since 2026-12-10: the library's Back link doesn't overlap its centred title, and Challenge's day count keeps the font's descent |
| Flutter account switch (2026-12-10) | `test/account_switch_test.dart`, 2 tests | **2 pass**: the real app root with a fake `/users/me` and `/supplements/today` per token; signing out of one account and in to another without restarting shows only the new account's profile and supplement count, and an expired token returns to login with the notice; both get a new provider container (§8.2 #27) |
| Flutter supplement plan (2026-12-10) | `test/supplement_plan_test.dart`, 23 tests | **23 pass**: the API model, typed preset names in both languages ("creatine " → 肌酸), the error codes' text, the plan screen in English and Chinese (list, add, edit, delete, duplicate, limit, no day) with no overflow at font scale 2.0, reloading on return to the foreground, and the Me row's count |
| Flutter today's supplements (2026-12-10) | `test/today_supplements_test.dart`, 22 tests | **22 pass**: the Home prompt (only today's not logged, both languages, hidden and not blocking taps when empty or failed, font scale 2.0), tapping it opens the sheet with that item and saving removes it; the sheet's TODAY · PLANNED section, typed preset names, one entry per name, no reminder controls or fields; the plan screen's LOG |
| Backend migrations (unit, 2026-12-27) | `backend/tests/test_migrate.py`, 17 tests | **17 pass**: file names, version order, gaps and duplicates, other files ignored, checksums (CRLF reads as LF, any other change counts) (no DB) |
| Backend migrations (integration, 2026-12-27) | `backend/tests/integration/test_migrations.py`, 23 tests | **23 pass** (since 2026-12-28 also: 0002 accepts `disabled`, still refuses other statuses and values on a `disabled` row; 0003 renames `file_path` to `storage_key` keeping the values) in throwaway databases next to `3dmirror_test`: `up` builds an empty database and records each file, a second run applies nothing, only new files run, a failing file is rolled back with nothing recorded, an edited applied file and a database ahead of the code are refused (a CRLF copy is not an edit), an untracked database with tables is refused, two runners at once apply each file once, a database built by `up` has `3dmirror_test`'s schema; `baseline` records 0001 without running it and refuses a differing schema (an extra column, a missing constraint), an empty or already tracked database; the startup check passes, refuses pending migrations (naming the file and command, without migrating) and an untracked database, warns when ahead, and the app itself refuses to start on an empty database and starts once migrated |
| **Backend total** (2026-12-28) | `pytest tests` with the integration environment variables set | **602 pass, 0 fail** (351 unit, 251 integration). The 351 unit tests also pass with `DEV_MODE=false` |
| Flutter exercise and food libraries (2026-12-22) | `test/library_labels_test.dart`, 14 tests; `test/library_screens_test.dart`, 19 tests | **33 pass**: since 2026-12-27 the library's muscle-group chips start at the page margin when they fit and scroll when they don't (§8.2 #33). Also: every entry has a unique English label and its Chinese label is the stored name; search in either language; typed food labels give the Chinese name. On screen (Pixel 8 size): the library and the workout picker in both languages, the diet sheet saving 鸡胸肉 / 香蕉 for English labels and an edited name as typed, the "Other" suggestion (not tapped → 其他 as typed; tapped → 球类 / 乒乓球), no overflow while a sheet opens, and the library Back link fitting beside the centred title at font scale 2.0 in both languages |
| Flutter log sheets on a phone (2026-12-22) | `test/log_sheets_layout_test.dart`, 32 tests | **32 pass**: the five log sheets at Pixel 8 size in both languages at font scale 1.0 and 2.0, stepped through their states, with no overflow; every workout type chip on screen; the calorie row on one line when it fits (label left, Edit right) and wrapped otherwise; the sleep duration box at full width |
| Flutter chips (2026-12-27) | `test/mirror_chip_test.dart`, 2 tests | **2 pass**: tapping the gap after a chip's text selects that chip (failed before the fix, §8.2 #29), and tapping the next chip still selects the next one |
| Flutter Home + menu (2026-12-27) | `test/fab_button_test.dart`, 26 tests | **26 pass** (§8.2 #32): at test-font scale 0.5 (about the default size on a phone) the circles sit on the original radius-110 fan points, unshifted, with full-size labels; in both languages at font scale 1.0 and 2.0, on a 411 dp and a 360 dp wide screen, with the button 115 dp and 24 dp from the right edge: every circle and label within 8 dp of the edges, no label overlapping another button's circle or label, and labels never smaller than at font scale 1.0; each button opens its sheet. The overlap check failed on the first fix (`f7a6527`): the Diet label over the Workout circle in English at 1.0 and 2.0, 饮食 over 运动 in Chinese at 2.0 |
| Flutter release config (2026-12-27) | `test/api_config_test.dart` 6, `test/android_manifest_test.dart` 1, `test/no_print_test.dart` 1 | **8 pass**: only `api_config.dart` reads `API_BASE_URL`; the release rule (https with a host; unset, http, other schemes, no host and garbage refused); no check outside release builds; `INTERNET` in the main manifest; no `print`/`debugPrint` in `lib/`. The Gradle check was verified with real release builds (commit `1b2b0a8`) |
| Flutter bundled fonts (2026-12-27) | `test/bundled_fonts_test.dart`, 6 tests | **6 pass**: every `MirrorFonts` family declared once with its file at the expected length, each text style's weight equal to its file's weight, `kBarlow` refusing unbundled weights, the four OFL licences present and registered, nothing importing `google_fonts`. On the emulator, the main build (`google_fonts`) and the bundled build were pixel-identical below the status bar on Home, Me, Challenge, Coach and the login screen, in English and Chinese at font scale 1.0 and 2.0 (20 pairs) |
| Flutter session storage (2026-12-28) | `test/session_store_test.dart`, 4 tests, plus `android_manifest_test.dart` (`allowBackup="false"`) | **5 pass**: signing in writes nothing to SharedPreferences; sign-out clears the token, user id and onboarded marker; a session an older build left in SharedPreferences opens on login; a secure-storage session opens past it. Tests seed sessions with `test/support/fake_session.dart` (`seedSession`), which mocks both stores |
| Flutter photo copies (2026-12-29) | `test/picked_photos_test.dart` 6, `test/photo_capture_cache_test.dart` 5 | **11 pass** (§8.2 #38): `PickedPhotos` deletes the files given and, with a cache folder, every camera file in it (original, `scaled_`, a cancelled capture's) but no other file or folder; a missing file, folder or failing lookup is not an error. The photo step, with a fake camera and backend: no copy left after a successful upload; the uploaded copies deleted at once even when finishing then fails; a photo taken during the upload kept and shown; a failed upload keeps the photos, then Back deletes them; Later deletes them. The 5 screen tests failed before the fix. On the emulator (Android 15, test account deleted afterwards): a cancelled capture left a 0-byte original and 3 photos left 3 `scaled_` files; after upload the cache folder was empty; leaving with Back during an upload and tapping Later each left it empty; no image file anywhere in the app's data |
| Flutter photo upload timeout (2026-12-29) | `test/photo_upload_timeout_test.dart` 6, `test/photo_capture_cache_test.dart` +3 | **9 pass** (§8.2 #39): no answer → `PhotoUploadTimeout` and the request's `abortTrigger` completed; a connection that never reads the body times out; a slow upload that keeps sending (longer in total than the timeout) succeeds; a late answer times out; an error status is still a plain `PhotoException`. On the photo step: the timeout message with Retry in English and Chinese, the photos kept, Retry uploading and finishing, and leaving after a timeout deleting the photos. The two English screen tests failed before the fix (the upload never ended). On the emulator (backend stopped, so the connection hangs; Tester Two via home's left swipe): the timeout message and Retry after about 30 s in English and Chinese at font scale 1.0 and 2.0 (at 2.0 Retry is reached by scrolling), the photo kept, and Back emptying the cache folder each time |
| **Flutter total** | `flutter test` | **340 pass, 0 fail** (2026-12-29) |
| iOS/macOS | `RunnerTests.swift` | Xcode template stubs |

**Run backend unit tests:**

```bash
cd backend
pip install -r requirements-dev.txt       # requirements.txt + pinned pytest, pytest-asyncio
pytest tests/ -v                           # integration tests are skipped unless INTEGRATION_BASE_URL is set
```

**Run backend integration tests.** These need a running server pointed at a **disposable** database, never your real one:

```bash
# create a scratch DB once:  CREATE DATABASE "3dmirror_test";  then, from backend/ (and after pulling new migrations):
#   DATABASE_URL=postgresql://mirror:mirror@localhost:5432/3dmirror_test python -m migrate up
# terminal 1 (backend/)
DATABASE_URL=postgresql://mirror:mirror@localhost:5432/3dmirror_test DEV_MODE=true \
AUTH_SEND_LIMIT_IP_PER_MINUTE=1000 AUTH_SEND_LIMIT_IP_PER_HOUR=1000 \
uvicorn main:app --port 8765               # ~50 test logins come from one IP
# terminal 2 (backend/)
INTEGRATION_BASE_URL=http://127.0.0.1:8765 \
INTEGRATION_DATABASE_URL=postgresql://mirror:mirror@localhost:5432/3dmirror_test \
pytest tests -v                            # runs unit + live-server + frozen-clock suites
```

**Live-server suite** covers:
- every `/logs/*` endpoint and the session save/read flow
- JSON round-trips through predict, coach, challenge and `/users/me`
- 422 for bad dates, offset-less datetimes, and missing or unknown `X-Timezone`
- same-day upserts, the 401-before-422 auth order, and `sessions.created_at` equal to the real UTC time

**Frozen-clock suite** (`test_timezone_rules.py`) runs the app in-process with `clock.now_utc()` pinned. It refuses to run unless the database is `3dmirror_test`. It covers:
- 23:30 in New York, when the UTC date is already tomorrow: default dates, explicit dates, sleep instants, today-stats, session `created_at`, the challenge baseline and `days_remaining`, and coach day counting
- 01:30 on 2026-11-01, the DST change, which occurs twice: both occurrences map to the same local day, and sleep duration across the repeated hour

Mutation checks confirmed that each old behaviour (UTC dates, UTC "today" in SQL, naive `utcnow()`) makes at least one test fail.

**Login identifier suites** (`test_identity.py`, `test_auth_identity.py`) cover:
- mobile numbers from China, US, UK, Japan, Germany and India in several formats
- rejected toll-free, premium-rate and fixed-line numbers, and the exact 422 messages
- email case and whitespace
- legacy China rows in four stored formats being matched and rewritten; bare national numbers never matching outside China
- collisions with an existing E.164 row, and several legacy rows
- SMS routing
- 429 per destination and per IP, recovery after 60 s, and invalid input not using quota

Mutation checks (no legacy rewrite, rewriting despite a collision, bare-number matching for every country, rejecting `FIXED_LINE_OR_MOBILE`, accepting any number type, no email lowercasing, no rate limit, OTP keyed by a non-E.164 value) each make at least one test fail.

**Coverage gaps:** a real Claude vision call (tests use a fake client) and the photo upload/list routes beyond analysis, the real SMS, email and Apple provider calls, and Flutter UI and widget behaviour (the auth screen's inline errors, disabled button and country picker are untested; only their validation logic is). There's no CI config in the repo.

**Run the Flutter suite** (once it's fixed): `cd flutter_app && flutter test`. Lints: `flutter analyze` (`flutter_lints` + `avoid_print`; `session_api.dart` violates it).

---

## 8. TODOs, incomplete features, bugs and inconsistencies

### 8.0 Explicit TODO/FIXME comments

| Location | Comment |
|---|---|
| [auth_screen.dart:258](flutter_app/lib/features/auth/auth_screen.dart#L258) | `TODO: launch privacy policy / terms URL when available`. The legal consent the brief requires has no actual documents |
| [android/app/build.gradle.kts:26](flutter_app/android/app/build.gradle.kts#L26) | `TODO: Specify your own unique Application ID` (still `com.example.mirror_3d`) |
| [android/app/build.gradle.kts:38](flutter_app/android/app/build.gradle.kts#L38) | `TODO: Add your own signing config for the release build` |
| `linux/` and `windows/flutter/CMakeLists.txt:9` | Flutter template TODOs (ignore) |
| README "下一步开发 (Week 4-5)" | Unity integration, `BridgeReceiver` channel, `UnityWidget` in result, history replay. **All still open** |

Placeholder markers (占位 / placeholder): [unity_view_wrapper.dart:2](flutter_app/lib/features/home/widgets/unity_view_wrapper.dart#L2) (gold CustomPaint silhouette standing in for Unity), [predict_screen.dart:155](flutter_app/lib/features/predict/predict_screen.dart#L155) (static 3D viewport), `ProceduralAvatar.cs` / `AvatarController.cs` (placeholder mesh).

### 8.1 Resolved this week

All verified by the integration tests in §7.

| Issue | How it was fixed |
|---|---|
| **JSON/JSONB handling.** Dicts were passed to JSONB columns with no codec, causing 500s on session save/read, coach, challenge and `/users/me` | JSON/JSONB codecs are registered on every pool connection in `database.py`, and all manual `json.dumps`/`json.loads` for DB columns were removed |
| **Date/time typing.** Strings were passed to `date`/`time` columns in sleep, measurements and supplements, causing 500s | Request models use `datetime.date`/`datetime.time` (also challenge goal dates), so bad formats return 422 at the API boundary |
| **Period log date.** It was never inserted into a `NOT NULL` column | `date` is now optional in the request and defaults to the user's local today (from `X-Timezone`) |
| **Duplicate same-day sleep/period logs** returned 500 on `UNIQUE(user_id, date)` | `INSERT … ON CONFLICT (user_id, date) DO UPDATE`: 201 when created, 200 with the existing `id` when updated |
| **401 test** (`test_create_session_requires_auth` got 422) | `/sessions` endpoints use `Depends(current_user)`, so auth runs before body validation |
| **Tracked `backend/.env`** | `JWT_SECRET` was rotated; `backend/.env` is no longer tracked and is covered by the root `.gitignore`, along with caches, venvs, build output, `uploads/` and local tool settings |
| **`migration.sql` incomplete** (missing the five daily-log tables) | They were added to `migration.sql`; a fresh database built from it alone matches the live schema exactly |
| **Unvalidated phone/email at login.** Raw input was the OTP key and stored value, so `13800138000` and `+8613800138000` became two accounts; email OTP keys were case-sensitive; SMS routing used `lstrip("+86")`, which strips characters rather than a prefix; there was no limit on sending codes | Phone validated per country (mobile only) and normalized to E.164; email trimmed and lowercased; 422 with Chinese messages; legacy rows matched and rewritten on login; Aliyun receives the parsed national number; per-destination and per-IP send limits (429). App: country picker, inline errors, disabled send button (§6 "Login identifiers") |
| **Photo analysis discarded** (2026-11-14). The app ignored the result; the backend wrote `{}` without a key, returned 500 on API errors, blocked the event loop with the sync client, and sent HEIC labelled as JPEG | Every run is stored in `body_analyses` with a `status` and returned (200 even on failure); `GET /photos/analysis/latest`; async client; image type detected from bytes and unsupported formats (HEIC) skipped; the app keeps the latest record in `latestBodyAnalysisProvider`; `toAvatarOverrides()` bridges the shoulder key (§6). `body_photos.llm_analysis` is no longer written |
| **Log dates mixed timezones.** They used the backend host's local time, UTC in Postgres, offset-less device times, and UTC days in Flutter; sessions were stored 4 h (EDT) / 5 h (EST) in the future from naive `utcnow()` | One rule (§6 "Time rule"): the app sends `X-Timezone`, dates are the user's local date, and instants are aware UTC from `clock.now_utc()`. Applied to logs, sessions, challenge and coach, plus Flutter parsing and a DST-safe challenge end date |

### 8.2 Open issues

**Most important first** (new items are appended to keep the numbers stable):

1. **Unity avatar is not wired up.**
   - There's no `flutter_unity_widget`, and no native MethodChannel handler in `MainActivity.kt` or `AppDelegate.swift`. Every `UnityBridge` call throws `MissingPluginException`, which the callers swallow silently.
   - `BridgeReceiver.SendToFlutter` only `Debug.Log`s, and there's no Unity project, scene, prefab or asset.
   - A stray directory `unity_project/Assets/{Scripts/{Bridge,Avatar,Camera,Lighting},Materials,Models,Prefabs,Scenes}` was left by an unexpanded shell brace; delete it.
   - Naming mismatch: Dart sends lighting as `studioMinimal` (enum name) while `AvatarParams.lighting_profile` is `studio_minimal`.
   - Screenshot/share (`result_screen._shareScreenshot`) depends on Unity, so it's a no-op.
2. **Photo analysis is stored but not yet applied to the avatar (avatar owner).** Results are stored and available in the app (see §6 "Photo analysis data contract").
   - `AvatarParams.applyPhotoAnalysis` is still never called.
   - It reads `'shoulder_norm'` while the analysis field is `shoulder_width_norm`; `toAvatarOverrides()` bridges this until the avatar owner decides.
   - `limb_proportion_norm` has no consumer.
   - HEIC photos are skipped rather than converted; the app itself only uploads JPEG (#8).
3. **i18n: avatar-owned screens remain.** Every other screen, the server error codes and the coach cards (code + params) are translated (§6 "i18n"). Left: the strings in the avatar-owned files (home, HUD, result, viewport; listed in §6). The exercise and food library names were done on 2026-12-22 (#9).
4. ~~**Supplement reminders are not implemented.**~~ Resolved 2026-12-10 **in the app, without notifications** (§6 "Supplement plan and today's supplements").
   - **Decision:** no system notifications. Home shows today's planned supplements not logged yet when the app opens; no notification permission, scheduling or background work.
   - **Data:** a standing plan per supplement (`supplement_plan_items`: supplement and weekdays, no time), separate from the log. The unused `supplement_logs.reminder_time` / `reminder_enabled` and the log sheet's REMINDER · TIME switch and time picker were removed; the columns were dropped from `mirror_db` and `3dmirror_test` (every existing row had no reminder, and row counts were unchanged). A `pg_dump -Fc` of `mirror_db` taken before the change is in `db_backups/mirror_db_2026-12-10_before_supplement_plan.dump`, next to the repository (not in it).
5. ~~**Two unit tests fail with `DEV_MODE=false`.**~~ Resolved 2026-12-27. `test_phone_send_called` and `test_email_send_called` patched `auth.service.send_*_otp`, but the router imports those names directly, so the patch had no effect; they passed only when `DEV_MODE` skipped the real Aliyun and SendGrid calls. They now patch `auth.router.send_*_otp` and check the send was awaited once, with the E.164 number (`+8613800138000`) or the email. Both failed (awaited 0 times) before the change; all 204 unit tests now pass with `DEV_MODE=true` and `DEV_MODE=false`. Test-only change; the app code is unchanged.
6. ~~**Default Flutter widget test.**~~ Resolved 2026-11-15: `widget_test.dart` is now an app smoke test (§7).
7. **Stored phone values that aren't valid numbers (decision pending).** A read-only count on 2026-10-27 found 9 users in the dev `mirror_db`:
   - 1 legacy-format China mobile (`86…` without `+`), which will be matched and rewritten to E.164 on its next login.
   - **8 values that aren't valid numbers at all** (e.g. 3–12 digit test strings typed under `DEV_MODE`). Since login now requires a valid mobile number, **those accounts can no longer log in by phone.**
   - No collisions.
   - **Decision (2026-10-28): leave them unchanged for now.** They own 17 rows in total (6 sessions, 10 body photos, 1 workout log), and none has an email or Apple login as an alternative. Revisit before any production data exists: delete them, or map them in a one-off migration. No script exists yet, and nothing runs on `mirror_db` without approval.
8. **HEIC photos (low priority; findings 2026-11-14).** Claude's API accepts only JPEG, PNG, GIF and WebP, so the backend skips HEIC/HEIF photos (§6 "Photo analysis data contract"). **The current app can't produce HEIC**, according to the plugin source (not yet confirmed on a device):
   - **The app only uses the camera:** `photo_capture_screen.dart` calls `pickImage(source: ImageSource.camera, imageQuality: 85)`, with no gallery picking and no `maxWidth`/`maxHeight`.
   - **iOS (`image_picker_ios` 0.8.13+6):** a camera capture has no photo-library asset, so the plugin always encodes the in-memory image with `UIImageJPEGRepresentation` (quality 0.85) to a `.jpg` file, whatever the iPhone's "High Efficiency" camera setting. Even the gallery path, unused today, re-encodes HEIC to JPEG ("converts to JPEG by default").
   - **Android (`image_picker_android` 0.8.13+17):** `imageQuality < 100` forces decode and re-encode, as JPEG unless the image has transparency (PNG, also accepted).
   - **So HEIC can only arrive from another client** calling `/photos/upload` directly, which accepts `image/heic`. **No client change is needed now.**
   - **If gallery picking is added later:** keep using `image_picker` (it converts HEIC on both platforms), or call it with an `imageQuality` below 100.
   - **To support HEIC from other clients:** either reject `image/heic` at upload (415), or convert server-side with `pillow-heif`.
   - **Optional:** add `maxWidth: 2000, maxHeight: 2000` to `pickImage`. Claude downscales to about 1568 px on the long edge anyway, so this would cut upload size with no loss in analysis.
9. ~~**Exercise and food library names are Chinese only.**~~ Resolved 2026-12-22: `constants/exercise_library.dart` (60 exercises; the earlier count of 71 was wrong) and `constants/food_library.dart` (48 foods) keep their Chinese names as values, with labels in both languages, search in either language, and a typed food label stored as the Chinese name (§6 "i18n", "Exercise and food libraries"). Checked on the emulator in both languages at font scale 1.0 and 2.0 (§6 "Log sheets on a phone").
10. ~~**Country picker order in Chinese (low priority, 2026-11-15).**~~ Resolved 2026-12-27. The list was sorted by English name in both languages. `tool/gen_country_names.py` now emits a pinyin key per country (pypinyin 0.56.0 at generation time), and `searchCountries(query, languageCode:)` sorts by it in Chinese, by English name in English (§6 "Login identifiers").
    - **Readings checked:** 95 characters in the Chinese names have more than one common reading. Each name containing one was checked against the reading used in that country name; pypinyin was wrong in 8 names, now fixed in `READING_FIXES`: 洪都拉斯 (都 `du`), 佛得角 (佛 `fo`), 秘鲁 (秘 `bi`), 尼泊尔 (泊 `bo`), and 勒 `le` in 圣巴泰勒米, 荷属加勒比区, 巴勒斯坦领土 and 圣赫勒拿.
    - **Emulator (2026-12-27):** in Chinese the list starts 阿尔巴尼亚, 阿尔及利亚, 阿富汗, 阿根廷 … 阿森松岛, then 爱尔兰, at font scale 1.0 and 2.0; in English it's unchanged (Afghanistan, Albania …).
11. ~~**Onboarding completion is stored per device, not per account (found on the emulator 2026-11-16).**~~ Resolved 2026-12-06: completion is `users.onboarded_at`, and the router compares the account that onboarded on this device with the signed-in one. See §6 "Profile and onboarding".
12. ~~**Onboarding doesn't send gender or height to the backend (found 2026-11-16).**~~ Resolved 2026-12-06: onboarding saves nickname, gender, birth year, height, start weight and goal with `PATCH /users/me`; `input_screen` reads gender and height from the profile, with no fallback.
13. **Back photo card is about 10px larger than Front and Side (low priority, 2026-11-16).** In `photo_capture_screen.dart` the three cards share a `Row` of `Expanded`s, but only the first two get `right: 10` padding, so the last card is 10px wider and, at a 3:4 ratio, taller. Not an i18n change; the old code did the same.
14. **For the avatar owner: the home exercise tile still shows "--" after a workout is saved (2026-11-16).** Seen on the emulator after logging a workout from the FAB (`home_screen.dart` / `mirror_hud.dart`). Likely cause: home reads sessions, while FAB workouts go to `workout_logs` (see "Workout duplication" below). Not investigated: avatar-owned files.
15. **Test account in `mirror_db` (2026-11-16).** `+8613800138001`, user_id prefix `43660d18` (`43660d18-3733-425f-ad30-a5a117b86d78`), created for the i18n emulator check with DEV_MODE code `123456`. It owns 5 `sessions` (the fifth is described below; 65.3 kg strength and 63.5 kg yoga, both 2026-11-16, used for the records screens; 58.0 kg / 20.0 % / 80.0 cm rest day on 2026-12-05, logged through the app for the #18 prediction check; 58.1 kg rest day on 2026-12-06, logged in the #17 new-device check), 1 `diet_logs`, 1 `workout_logs`, 1 `period_logs` and 2 `supplement_logs` rows (meal `午餐`, `球类`/`乒乓球`, symptoms `{痛经}`, `肌酸` and `Glutamine XL`). Keep it for testing, or delete it with its rows (cascade from `users`) before any real data exists.
   - **Fifth session (2026-12-10):** a 58.0 kg rest day saved in the #22 emulator check after switching the profile to male, 170 cm, so its `avatar_params` has `gender: male` and `height_norm: 0.4`. The profile was then restored to female, 165 cm, and the weight challenge set for the #20 screenshots was cleared (`challenge_goal` and `challenge_start_date` NULL).
   - **Second test account (2026-12-06):** `+8613800138002`, user_id `de8c388a-ac3c-4920-aa32-5e57b679e21b`, created with DEV_MODE code `123456` for the per-account onboarding check (§8.2 #11). Like the first, it's for testing only. It has no logs or sessions. For the #27 check (2026-12-10) its height was set to 172 cm and one session was saved; the session was deleted and the height restored to 165 cm.
   - **Profiles set by the #17 emulator checks (2026-12-06):** the first account is `Tester One`, female, 165 cm, born 2001, goal `recomp`, start weight 60.0 kg; the second is `Tester Two`, male, 165 cm, born 2001, goal `build_muscle`, start weight 60.0 kg. Both are onboarded (`onboarded_at` and `terms_accepted_at` set).
16. ~~**History compare mode breaks when there's no prediction.**~~ Resolved 2026-11-16: `_PredictRow` uses `.valueOrNull`, so a range without a prediction shows `—`; covered by `test/records_l10n_test.dart`.
17. ~~**User profile and onboarding (follow-up after the i18n branch is merged, 2026-11-16).**~~ Resolved 2026-12-06 with #11 and #12: an optional nickname in onboarding, shown and editable on the Me header (fallback "3D Mirror user" / "3D Mirror 用户"); Apple sign-in fills an empty `display_name` for new and existing accounts; the Me masking matches its rule. See §6 "Profile and onboarding". The original findings:
   - `users.display_name` exists (and `GET /users/me` returns it, `PATCH /users/me` accepts it), but the app never reads or sets it. The Me header shows a fixed "3D MIRROR USER" (`meUserName`) with a masked phone or email below it; no screen shows a name.
   - Apple sign-in saves `full_name` into `display_name` only when it creates a new account (`auth/router.py`). Apple sends the name only on the first authorization, so it should fill `display_name` whenever that is empty, not only for new accounts.
   - Related: onboarding stored per device (#11), onboarding not sending gender/height (#12), and the phone masking rule in `me_screen` (comment says "keep first 3 and last 2", code shows only the last 2; "Other logic bugs" below). Handle them together.
18. ~~**High priority: predictions extrapolate wildly from sessions close together (2026-11-16).**~~ Resolved 2026-12-05. Two sessions on the same day 1.8 kg apart gave 13.1 kg in 4 weeks, because `days_span` was whole days with a minimum of 1. `GET /predict` now groups sessions by the user's local day (`X-Timezone` required), needs 2 days at least 7 days apart in the last 90 days (otherwise 400 `predict_not_enough_data`), fits a least-squares line, caps the weekly rate, clamps to the input ranges, and returns `null` instead of made-up defaults for body fat and waist. See §6 "Prediction".
19. ~~**Exercise library: the Back link overlaps the LIBRARY title.**~~ Resolved 2026-12-10: the masthead is a `Row` (Back in an `Expanded`, the title, an empty `Expanded`), so the title stays centred; covered by `coach_me_l10n_test.dart` and checked on the emulator in both languages. Since 2026-12-22 the link also fits at font scale 2.0: a `FittedBox` scales it down to its half of the row (`library_screens_test.dart`, checked on the emulator).
20. ~~**Large numbers overlap their captions.**~~ Resolved 2026-12-10 on Predict and Challenge (§6 "Big display numbers"); checked on the emulator in both languages at font scale 1.0 and 2.0. **Result still overlaps** (avatar-owned): see the note for the avatar owner in that section.
21. ~~**Predict's "HISTORY · COMPARE" button does nothing.**~~ Resolved 2026-12-10: it opens `/history?compare=1`, which starts history in compare mode with the oldest and newest sessions selected (`HistoryScreen.startInCompare`); checked on the emulator in both languages, through to Compare.
22. ~~**The input screen's Female/Male toggle is never used.**~~ Resolved 2026-12-10: the toggle is removed, and gender and height are edited from Me's PROFILE row (§6 "Profile and onboarding").
23. ~~**Onboarding: empty space above the basics step.**~~ Resolved 2026-12-10: the step `AnimatedSwitcher` has a `layoutBuilder` that aligns steps to the top; checked on the emulator in both languages.
24. **For the avatar owner: home screen labels are still Chinese in English (2026-12-06).** On the English home screen the HUD shows `摄入`, `消耗`, `运动`, `睡眠` and `连续 0 天`. They are in `mirror_hud.dart`, avatar-owned and listed in §6 "i18n" (part of #3).
25. **For the avatar owner: Result overflows at font scale 2.0 (2026-12-10).** At Android's largest font size, Result's TIME · COMPARE row overflows by 32 px (the 8 W / 12 W tabs are cut off), and its top row (返回, the session id and date) by about 9 px. Seen in both languages; `result_screen.dart` is avatar-owned and was not changed.
26. ~~**Challenge: the metric table runs together at font scale 2.0 (2026-12-10).**~~ Resolved 2026-12-27. In `challenge_screen.dart` the NOW / TARGET / DIFF columns were too narrow at the largest font size: values and units wrapped onto two lines and touched ("55.0+3.0" above "kgkg"), and the TARGET header wrapped in English. `_GoalMetricGrid` now measures its headers and values: when they all fit their fixed columns (72 / 72 / 64 dp) and the label fits the rest, it keeps the one-row table; otherwise the label goes above three equal right-aligned columns, each value scaled down only if it still doesn't fit. Tests in `coach_me_l10n_test.dart` (§7). **Emulator (account 02, a temporary goal, both languages):** one row at font scale 1.0, unchanged; stacked at 2.0 with every value on one line, including `107.5 cm` and `+27.5 cm`. The goal was then given up; `challenge_goal` and `challenge_start_date` are NULL again.
27. ~~**Switching accounts without restarting shows the previous account's data (privacy; found after #17).**~~ Resolved 2026-12-10. After signing out of one account and in to another, Me kept the previous account's name, masked phone and gender/height, and Home its streak. The input screen didn't save the previous profile: it couldn't save at all ("Couldn't save: UnauthorizedException: session expired (401)"), so on the emulator nothing was written.
   - **Cause:** on a session end, `main.dart` called `ref.invalidate` on a list of per-user providers. Riverpod keeps a provider's last value while it reloads, and the screens still on screen during the transition to `/auth` (Me, Home) refetched with no token (`GET /users/me` and `GET /sessions` 401 in the backend log). So `profileProvider` held the old profile with that 401, `todayStatsProvider` the old stats, and nothing refetched them after the next sign-in, which only stores the token and navigates. A restart hid it.
   - **Fix:** `AppSession` (main.dart) gives each sign-in session its own `ProviderContainer` and `GoRouter` (`createAppRouter()`). A session end (sign-out or expired token) replaces both and disposes the old ones, so no provider (profile, sessions, logs, challenge, coach, prediction, photo analysis) carries over, and nothing refetches while signed out. The language setting is carried over; the expired-token notice shows once the new session's first page is built. The router is new too because a reused router keeps its navigator's `GlobalKey`, so Flutter would move the old navigator, with the screens still transitioning out, into the new container, where they would refetch without a token. This is reasoned from how `GlobalKey` reparenting works; it wasn't tested on its own.
   - **Tests:** `test/account_switch_test.dart` (2 tests): signing out of one account and in to another shows only the new account's name and profile, `profileProvider` (what the input screen saves with) returns the new account's gender and height, and the container is new; an expired token returns to login with the notice and a new container. The first failed before the fix, showing "Tester One" after signing in as Tester Two.
   - **Emulator check:** signed in as 01, out, in as 02 without restarting. Me showed Tester Two (male, 172 cm set for the check), Home 0 days, and a session saved from the input screen had `gender: male`, `height_norm: 0.44` (172 cm). See #15 for the test data.
28. ~~**Adopt versioned database migrations before the colleague starts development (2026-12-10).**~~ Resolved 2026-12-27 with numbered SQL files and a `schema_migrations` table (chosen over Alembic: no ORM here, so Alembic would add SQLAlchemy for migrations that would be plain SQL anyway). See §2.1.
   - **Before:** schema changes were made by editing a re-runnable `backend/migration.sql` and applying it by hand to each database. Nothing recorded which changes a database had, and `CREATE TABLE IF NOT EXISTS` silently skipped changes to existing tables.
   - **Baseline:** `0001_baseline.sql` builds exactly the schema `mirror_db` and `3dmirror_test` had (pg_dump identical). Both were baselined with `python -m migrate baseline`: the only change is `schema_migrations` with version 1; their other schema and row counts were unchanged (`mirror_db`: 12 users, 22 sessions, 11 body photos …). `mirror_db` was backed up first and the dump checked with `pg_restore --list`.
   - **Removed:** `migration.sql`, `scripts/run_migration.py`, `add_missing_columns.py`, `add_workout_logs.py`, `create_log_tables.py`, and the compose `init.sql` mount (a one-shot `migrate` service replaces it). An empty leftover database from an earlier migration check, `3dmirror_migcheck`, was dropped.
   - **Not done:** downgrades. To undo a migration on `mirror_db`, restore the backup taken before running it, or write a new migration that reverses it.
29. ~~**`MirrorChip` only responds to taps on its text (found 2026-12-10).**~~ Resolved 2026-12-27. In `features/home/widgets/log_sheets/_sheet_base.dart` the chip's `GestureDetector` used the default hit-test behaviour and wrapped a `Padding(right: trailingPad)`, so the trailing gap wasn't tappable (tapping just right of "Fri" in the plan screen's day row did nothing). It now uses `behavior: HitTestBehavior.opaque`; `test/mirror_chip_test.dart` taps the gap (failed before the fix). The chip is used by every log sheet, the supplement plan screen and Challenge. **Emulator:** tapping the gap after "Combined" selects it.
30. **The Home supplement strip uses Home-only design tokens (2026-12-10).** `features/supplements/today_supplements_prompt.dart` imports `features/home/home_design.dart` (`kGold`, `kTextPrimary`…), whose header comment says the file is only for `lib/features/home/`. It is drawn on Home, so it uses Home's dark colours on purpose. Consider moving the shared dark colours into the core theme (`core/theme/design_tokens.dart`, e.g. a dark palette next to `MirrorColors`), so features outside `home/` don't depend on it. Coordinate with the avatar owner, who owns the Home screen.
    - **Note (2026-12-27):** `core/widgets/root_shell.dart` also imports `home_design.dart`, so it isn't only the supplement strip. How to organize the dark palette (where it lives, what it's called, which files use it) is for the avatar owner to decide; nothing was changed.
31. **The chosen exercise is never saved (found 2026-12-22).** The workout sheet's strength section lets the user pick an exercise from the library (`_selectedExercise` in `workout_log_sheet.dart`) and shows it, but `WorkoutLogEntry` has no exercise field and the sets hold only reps, weight and drop-set, so the choice is lost on Save. `workout_logs` has no column for it. Fixing it needs a schema change (e.g. an `exercise` column, or one per set) and a decision on what to store: the library's Chinese name, like food names.
32. ~~**The Home + menu's Supplements button runs past the right edge at font scale 2.0 (found 2026-12-22).**~~ Resolved 2026-12-27 (`f7a6527`, `9622003`). In `features/home/widgets/fab_button.dart` (not avatar-owned) `_FanOverlay` kept each button's left edge at most `screenW - 56`, assuming a 48 px wide button, but each button is a `Column` of the 48 px circle and its label, so at font scale 2.0 "Supplements" ran off the screen ("Supplen").
    - **Fix:** each button is centred on its fan point using its measured width, and the whole fan is shifted to stay 8 dp from the screen edges. The fan radius starts at the original 110 dp and only grows, until no label overlaps a neighbouring circle or label (the first fix alone let the Supplements circle cover "Health" in English at 2.0). If the grown fan doesn't fit the screen width, labels shrink in steps, but **never below their size at font scale 1.0**; no case in the tests or on the emulator needed to shrink at all.
    - **Tests:** `test/fab_button_test.dart`, 26 tests (§7), including a 360 dp wide phone.
    - **Emulator (Pixel 8, account 02):** at font scale 1.0 the buttons are where they were before, in both languages. At 2.0 the fan grows: in English Workout 127,1711–300,1916 and Supplements 786,1711–1059,1916 (px), all within the margins with no overlap and full-size labels; in Chinese 运动 324,1727–450,1932 and 补剂 933,1727–1059,1932. Tapping Supplements opens its sheet.
33. ~~**Exercise library: the muscle-group chips are centred when they fit on one line (found 2026-12-22).**~~ Resolved 2026-12-27. In `features/coach/exercise_library_screen.dart` the chips are a `Row` in a horizontal `SingleChildScrollView` inside the screen's `Column`, which centred the scroll view when the row was narrower than the screen (Chinese at font scale 1.0). The scroll view now has the full width (`SizedBox(width: double.infinity)`), so the chips start at the left margin and still scroll when wider; covered by `library_screens_test.dart` (the chips started at 75.7 instead of 24 before the fix). **Emulator:** in Chinese at 1.0, 全部 starts at 63 px instead of 199; English unchanged.
34. **Six labels ask for weight 500 but render in Outfit Light (found 2026-12-27; rendering unchanged on purpose).** They use `MirrorText.body` / `bodyS` (Outfit Light, w300) with `copyWith(fontWeight: FontWeight.w500)`. Only the Light file backs that family, and the engine fakes bold only from w600, so they draw as Light; `google_fonts` did the same. The labels: the picker confirm buttons in [profile_pickers.dart:109](flutter_app/lib/core/widgets/profile_pickers.dart#L109) and [input_screen.dart:356](flutter_app/lib/features/input/input_screen.dart#L356), the login Phone/Email tabs ([auth_screen.dart:337](flutter_app/lib/features/auth/auth_screen.dart#L337)), the coach card title ([coach_screen.dart:399](flutter_app/lib/features/coach/coach_screen.dart#L399)), the history compare action ([history_screen.dart:323](flutter_app/lib/features/history/history_screen.dart#L323)) and the chosen exercise in the workout sheet ([workout_log_sheet.dart:312](flutter_app/lib/features/home/widgets/log_sheets/workout_log_sheet.dart#L312)). To show a real medium weight, decide with the designer, then bundle Outfit Medium (500) as its own family (`assets/fonts/SOURCES.md`) and use it for these six.
35. **The Challenge heading asks for a font that isn't registered (found 2026-12-27; rendering unchanged on purpose).** [challenge_screen.dart:151](flutter_app/lib/features/me/challenge_screen.dart#L151) uses `TextStyle(fontFamily: 'Barlow', …, fontWeight: FontWeight.w600)`. No family is named plain `Barlow` (`google_fonts` registered names like `Barlow_regular`; the bundled ones are `Barlow Regular` / `Barlow Medium`), so the heading draws in the system font (Roboto on Android) with w600. Decide whether it should be Barlow, and at which weight (only 400 and 500 are bundled).
36. **No licence page yet (2026-12-27).** The bundled fonts' OFL licences are registered with `LicenseRegistry`, but no screen opens `showLicensePage`, and the OFL requires the licence to be available to users. **Planned:** a "Licences" row on Me, added in the privacy-flow step.
37. ~~**Photos couldn't be retaken from home (found 2026-12-28).**~~ Resolved 2026-12-29. Home's left swipe pushes `/photo-capture`, but rule 3 of `routeRedirect` in [app_router.dart](flutter_app/lib/core/router/app_router.dart) sent every onboarded account on `/auth`, `/onboarding` or `/photo-capture` home, so the swipe did nothing (since `fe4f92c`; the screen map listed the route anyway). **Fix:** rule 3 sends only `/auth` and `/onboarding` home. **Test:** `profile_onboarding_test.dart` "the photo step stays open" failed before the fix (`'/'` instead of null).
38. ~~**Copies of body photos stayed on the phone (found 2026-12-28).**~~ Resolved 2026-12-29. With `imageQuality: 85`, image_picker on Android writes a `scaled_` copy of each camera photo to the app's cache folder, and a capture cancelled in the camera app leaves an empty original there; nothing deleted them after the upload. **Fix:** `PickedPhotos` ([picked_photos.dart](flutter_app/lib/services/picked_photos.dart)); the photo step deletes the uploaded files right after a successful upload (`delete`, so a photo taken during the upload stays) and, when it closes, every file it got plus every camera file in the cache folder (`deleteAll`). **Tests:** §7 "Flutter photo copies". **Not covered:** if the app is killed while on the step, its files stay until the step is next closed.
39. ~~**A photo upload could hang forever (found 2026-12-29).**~~ Resolved 2026-12-29. `PhotoApi.uploadPhotos` had no timeout; with the backend unreachable from the emulator the spinner ran for over 80 s with no error. **Fix:** fails with `PhotoUploadTimeout` after 30 s without progress and cancels the request; the photo step shows a timeout message and Retry, and keeps the photos until the upload succeeds or the step closes (§8.2 #38). **Tests:** §7 "Flutter photo upload timeout".

**Other logic bugs:**
- **Coach recovery card never triggers:** it checks `activity_data.get("type") == "无氧"`, but `sessions.activity_data` uses `workout_type` with English enum values (`strength`…). Workouts logged via the FAB go to `workout_logs`, which coach doesn't read. "Training days" counts distinct session days, not workouts.
- **Challenge:**
  - The baseline needs a session on exactly the (local) start date. Otherwise it falls back to *current* values, which gives 0% progress.
  - `_pct_single` assumes lower is better, so gain goals (muscle) clamp to 0.
- **Predict:** the same-day extrapolation and made-up defaults are resolved (#18, 2026-12-05). Remaining: it reads only `sessions`, so `body_snapshots` measurements are never used.
- **Target avatar** is saved via `PUT /coach/target` but never loaded back. `/users/me` returns it and nothing reads it.
- **Workout duplication:** strength workouts from the FAB send `duration_min: 0`. Home streak and week dots ignore FAB workouts entirely because they read sessions.
- `photo_service.link_photos_to_session` is never called, so `body_photos.session_id` is always NULL and `GET /photos?session_id=` never matches. Photos are stored but never served (no static route); `BodyPhoto.remoteUrl` holds the storage key (since 2026-12-28), not a URL, and `listPhotos` is never called.
- `GET /sessions/{id}` with a non-UUID id returns a 500 (asyncpg cast error) instead of a 404.

### 8.3 Incomplete features

- **Legal consent:** checkboxes exist but no policy URLs (TODO above). Since 2026-12-06 acceptance is recorded per account (`users.terms_accepted_at`, set when onboarding finishes), but not which version of the terms was accepted.
- **Brief features not started:** Apple Health / Oura import, avatar "sculpting" at onboarding, 3D timeline scrubbing, exportable "magazine cover" reports, subscription/freemium gating (`discount_eligible` is computed but unused).
- **No read endpoints for logs** apart from `today-stats`, so history only shows sessions.

### 8.4 Security and ops smells

- `DEV_MODE=true` in a local `backend/.env` reaches Docker Compose through `env_file`, and **anyone can then log in as any phone or email with `123456`.** Since 2026-12-27 the backend refuses to start with `APP_ENV=production` and `DEV_MODE` on, but nothing stops a deployment that sets `APP_ENV=development`.
- OTPs:
  - Sending is rate-limited and, since 2026-12-27, each code allows 5 wrong tries and codes come from `secrets` (§6).
  - The OTP store, attempt counts and rate-limit counters are in memory: not shared across instances and lost on restart.
- JWT: 90-day expiry, no refresh or revocation. Since 2026-12-27 a deleted account's token is refused (401). Since 2026-12-28 it is kept in secure storage (Keystore/Keychain) and Android backup is off.
- CORS: since 2026-12-27 only the origins in `CORS_ORIGINS` (none by default); `*` is refused in production.
- Body photos (sensitive biometric data) have no delete endpoint and no retention policy (`delete_prefix(user_prefix(user_id))` exists for that, unused yet). With `STORAGE_BACKEND=local` (the development default) they sit unencrypted on local disk; `oss` stores them encrypted in a private bucket, and production refuses anything else (since 2026-12-28), but no bucket exists yet. `uploads/` is gitignored; keep real images out of the repo.

### 8.5 Code smells and inconsistencies

- `/auth/me` and `/users/me` overlap.
- Header-building is duplicated in 9 Flutter files (`API_BASE_URL` is shared since 2026-12-27). There's no shared HTTP client, retry handling, 401 auto-logout, or common error type (`AuthException`, `PhotoException`, bare `Exception`).
- Business logic is split across client and server: avatar norms on the client, prediction and coach on the server, and predict-to-avatar mapping on the client again in `predict_screen._avatarParamsFromMetrics`.
- `log_models.dart:87` comment says workouts are "stored as activity_data JSON in the existing sessions table (no new table)". That's false; they go to `workout_logs`.
- Unused: `BodySnapshot` model, the `session_summary` view, riverpod codegen deps, `authProvider` and friends, `link_photos_to_session`.
- Docs drift:
  - README's tree, endpoint list, font instructions, Flutter version and "edit defaultValue in auth_api/session_api" advice are all stale.
  - `brief.md` §7 says React Native / Three.js / OpenAI; the actual stack is Flutter / Unity / Anthropic.
  - The design system says "no streaks" and "no gamification", but the home HUD shows a streak badge (`mirror_hud.dart:44`) and the challenge has a discount mechanic.
  - The brief asks for dark mode support; only a light theme exists.
- No `.dockerignore`, so local venvs and `uploads/` are copied into the backend image.
- `CLAUDE.md` holds the team's working rules for AI assistants, in Chinese. They say: describe the plan and get approval before coding; ask when requirements are unclear; write a reproduction test before fixing a bug; split work touching more than 3 files into smaller tasks; no backward-compatibility code unless asked. Human contributors should follow the same flow.

---

## 9. Suggested next steps

1. Decide the 3D path (flutter_unity_widget vs. a lighter in-Flutter renderer) before investing more in `UnityBridge`.
2. Avatar owner: apply `latestBodyAnalysisProvider` to the avatar, decide on the `shoulder_norm` key versus `toAvatarOverrides()`, and decide what `limb_proportion_norm` should drive. Optionally convert HEIC uploads server-side.
3. Avatar owner: decide where the supplement strip sits on Home (§6 "Supplement plan").
4. Move the OTP store, attempt counts and send limits to a shared store before running more than one backend instance.
5. Add a CI workflow that runs unit tests plus the integration suite against a Postgres service container.
6. Centralise the HTTP client and headers in Flutter.
7. Finish the i18n batches (§6 "i18n"), including coach suggestions as `code` + `params`.
