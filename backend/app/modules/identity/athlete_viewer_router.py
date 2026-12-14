from fastapi import APIRouter, Depends, Request

from app.core.authz import Resource, ViewerContext, authorize, enforce, project
from app.core.authz.deps import get_viewer_context
from app.core.errors import not_found
from app.core.response import success_response
from app.modules.identity.profile_repository import ProfileRepository
from app.modules.relationships.container import M4Container, get_container

router = APIRouter(prefix="/v1/athletes", tags=["M1 - Athlete Viewer"])


@router.get("/{sportsz_id}")
def get_athlete_profile(
    sportsz_id: str,
    request: Request,
    viewer: ViewerContext = Depends(get_viewer_context),
    c: M4Container = Depends(get_container),
):
    """E04: view another athlete's profile with server-side authorize() + project()."""
    target_user_id = ProfileRepository.get_user_id_by_sportsz_id(sportsz_id.strip().upper())
    if not target_user_id:
        raise not_found()

    profile = ProfileRepository.get_public_profile(target_user_id)
    if not profile:
        raise not_found()

    rel = c.resolver.relationship(viewer, target_user_id)
    discoverable = bool((profile.get("privacy") or {}).get("discoverable", True))
    res = Resource(
        type="athlete_profile",
        owner_id=target_user_id,
        discoverable=discoverable,
        relationship=rel,
    )
    enforce(authorize(viewer, res, "read"))
    projected = project(viewer, profile, res)
    projected["sportsz_id"] = sportsz_id.strip().upper()

    return success_response(
        projected,
        request_id=getattr(request.state, "request_id", None),
    )
