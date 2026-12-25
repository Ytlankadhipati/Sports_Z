from contextlib import asynccontextmanager
from uuid import uuid4

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware

from app.core.database import client, ensure_indexes
from app.core.errors import register_error_handlers
from app.modules.identity import auth_router
from app.modules.identity import me_router
from app.modules.identity import profile_router
from app.modules.identity import sports_router
from app.modules.identity import organizations_router
from app.modules.identity import sportsz_id_router
from app.modules.identity import public_id_router
from app.modules.identity import athlete_viewer_router
from app.modules.opportunities import router as opportunities_router
from app.modules.opportunities import m3_completion as opportunities_m3_router
from app.modules.events import router as events_router
from app.modules.discovery import router as saved_router
from app.modules.discovery import search_router as explore_search_router
from app.modules.discovery import directory_router
from app.modules.discovery.directory_repository import ensure_directory_indexes
from app.modules.recognition import router as recognition_router
from app.modules.recognition.repository import ensure_indexes as ensure_recognition_indexes
from app.modules.events.repository import ensure_indexes as ensure_event_indexes
from app.modules.discovery.repository import ensure_indexes as ensure_saved_indexes
from app.modules.relationships import router as relationships_router
from app.modules.messaging import router as messaging_router
from app.devtools import router as devtools_router
from app.modules.relationships.container import ensure_indexes as ensure_m4_indexes
from app.modules.sports_record import router as sports_record_router
from app.modules.evidence import router as evidence_router
from app.modules.verification import router as verification_router
from app.modules.sports_record.repository import ensure_indexes as ensure_m5_indexes
from app.modules.home_notifications import router as home_notifications_router
from app.modules.home_notifications import m2_router as home_notifications_m2_router
from app.modules.home_notifications.repository import ensure_indexes as ensure_notification_indexes
from app.modules.home_notifications.m2_repository import ensure_m2_indexes


@asynccontextmanager
async def lifespan(_: FastAPI):
    client.admin.command("ping")
    ensure_indexes()
    ensure_event_indexes()
    ensure_saved_indexes()
    ensure_directory_indexes()
    ensure_m4_indexes()
    ensure_m5_indexes()
    ensure_notification_indexes()
    ensure_m2_indexes()
    ensure_recognition_indexes()
    opportunities_m3_router.ensure_indexes()
    yield


app = FastAPI(title="SportsZ API", version="1.0.0", lifespan=lifespan)


app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Development ke liye sab allow, production me specific domains
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


register_error_handlers(app)


@app.middleware("http")
async def request_id_middleware(request: Request, call_next):
    request_id = str(uuid4())
    request.state.request_id = request_id
    response = await call_next(request)
    response.headers["X-Request-ID"] = request_id
    return response


app.include_router(auth_router.router)
app.include_router(me_router.router)
app.include_router(profile_router.router)
app.include_router(sports_router.router)
app.include_router(organizations_router.router)
app.include_router(sportsz_id_router.router)
app.include_router(public_id_router.router)
app.include_router(athlete_viewer_router.router)
app.include_router(opportunities_router.router)
app.include_router(opportunities_m3_router.router)
app.include_router(events_router.router)
app.include_router(saved_router.router)
app.include_router(explore_search_router.router)
app.include_router(directory_router.router)
app.include_router(recognition_router.router)
app.include_router(relationships_router.router)
app.include_router(messaging_router.router)
app.include_router(sports_record_router.router)
app.include_router(evidence_router.router)
app.include_router(verification_router.router)
app.include_router(home_notifications_router.router)
app.include_router(home_notifications_m2_router.router)
if devtools_router.dev_tools_enabled():
    app.include_router(devtools_router.router)


@app.get("/")
def read_root():
    return {"message": "SportsZ backend is running!"}
