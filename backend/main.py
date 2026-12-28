"""
3D Mirror — FastAPI Backend
Run locally: uvicorn main:app --reload --port 8000
"""

from dotenv import load_dotenv
load_dotenv()

import asyncio
import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware

import api_errors
import config
import migrate
from database import Database
from routers import sessions, users, photos
from auth.router import router as auth_router
from routers import logs, predict, coach, challenge, supplements

log = logging.getLogger("mirror.health")

# Refuses to start (ConfigError) when a setting is missing or unsafe: see config.py.
SETTINGS = config.settings()

@asynccontextmanager
async def lifespan(app: FastAPI):
    await Database.connect()
    try:
        # Refuses to start when the database is behind this code (migrate.py).
        async with Database.pool().acquire() as conn:
            await migrate.check_at_startup(conn)
    except BaseException:
        await Database.disconnect()
        raise
    yield
    await Database.disconnect()


app = FastAPI(
    title="3D Mirror API",
    version="0.1.0",
    lifespan=lifespan,
)

api_errors.install(app)



def install_cors(app: FastAPI, origins: tuple[str, ...]) -> None:
    """Allow browser calls from these origins only; none configured means no CORS at all
    (the mobile app doesn't need it)."""
    if origins:
        app.add_middleware(CORSMiddleware, allow_origins=list(origins),
                           allow_methods=["*"], allow_headers=["*"])


install_cors(app, SETTINGS.cors_origins)

app.include_router(auth_router,          prefix="/auth",     tags=["auth"])
app.include_router(users.router,         prefix="/users",    tags=["users"])
app.include_router(sessions.router,      prefix="/sessions", tags=["sessions"])
app.include_router(photos.router,        prefix="/photos",   tags=["photos"])
app.include_router(logs.router,    prefix="/logs",    tags=["logs"])
app.include_router(predict.router, prefix="/predict", tags=["predict"])
app.include_router(coach.router,      prefix="/coach",      tags=["coach"])
app.include_router(challenge.router,  prefix="/challenge",  tags=["challenge"])
app.include_router(supplements.router, prefix="/supplements", tags=["supplements"])

HEALTH_DB_TIMEOUT_S = 2


@app.get("/health")
async def health():
    """200 only when the database answers; otherwise 503, so a load balancer or container
    check takes this instance out of service. The reason is logged, not returned."""
    try:
        await asyncio.wait_for(Database.pool().fetchval("SELECT 1"), HEALTH_DB_TIMEOUT_S)
    except Exception as e:
        log.warning("health check: database unavailable (%s)", type(e).__name__)
        return JSONResponse(status_code=503, content={"status": "unavailable"})
    return {"status": "ok", "version": "0.1.0"}
