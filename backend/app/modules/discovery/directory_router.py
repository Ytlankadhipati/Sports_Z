from fastapi import APIRouter, Depends, HTTPException, Query, Request

from app.core.dependencies import get_current_user
from app.core.errors import not_found
from app.core.response import success_response
from app.modules.discovery import directory_repository, directory_service

router = APIRouter(prefix="/v1", tags=["M3 - Coaches and Recruiters Directory"])


def _rid(request: Request) -> str | None:
    return getattr(request.state, "request_id", None)


def _invalid_cursor() -> HTTPException:
    return HTTPException(
        status_code=422,
        detail={"code": "INVALID_CURSOR", "message": "Invalid cursor", "details": []},
    )


@router.get("/coaches")
def list_coaches(
    request: Request,
    q: str | None = Query(default=None, max_length=80),
    sport_id: str | None = Query(default=None, max_length=64),
    city: str | None = Query(default=None, max_length=80),
    verified_only: bool = Query(default=False),
    limit: int = Query(default=20, ge=1, le=50),
    cursor: str | None = Query(default=None),
    current_user: dict = Depends(get_current_user),
):
    try:
        items, next_cursor = directory_service.list_coaches(
            current_user["user_id"],
            q=q,
            sport_id=sport_id,
            city=city,
            verified_only=verified_only,
            limit=limit,
            cursor=cursor,
        )
    except directory_repository.InvalidDirectoryCursor:
        raise _invalid_cursor()
    return success_response(items, request_id=_rid(request), next_cursor=next_cursor)


@router.get("/coaches/{public_id}")
def get_coach(
    public_id: str,
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    item = directory_service.get_coach(current_user["user_id"], public_id)
    if item is None:
        raise not_found()
    return success_response(item, request_id=_rid(request))


@router.get("/recruiters")
def list_recruiters(
    request: Request,
    q: str | None = Query(default=None, max_length=80),
    sport_id: str | None = Query(default=None, max_length=64),
    organization: str | None = Query(default=None, max_length=120),
    verified_only: bool = Query(default=False),
    limit: int = Query(default=20, ge=1, le=50),
    cursor: str | None = Query(default=None),
    current_user: dict = Depends(get_current_user),
):
    try:
        items, next_cursor = directory_service.list_recruiters(
            current_user["user_id"],
            q=q,
            sport_id=sport_id,
            organization=organization,
            verified_only=verified_only,
            limit=limit,
            cursor=cursor,
        )
    except directory_repository.InvalidDirectoryCursor:
        raise _invalid_cursor()
    return success_response(items, request_id=_rid(request), next_cursor=next_cursor)


@router.get("/recruiters/{public_id}")
def get_recruiter(
    public_id: str,
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    item = directory_service.get_recruiter(current_user["user_id"], public_id)
    if item is None:
        raise not_found()
    return success_response(item, request_id=_rid(request))
