from fastapi import APIRouter, Depends, Query, Request

from app.core.dependencies import get_current_athlete
from app.core.response import success_response
from app.modules.home_notifications import service
from app.modules.home_notifications import home_service


router = APIRouter(prefix="/v1/me", tags=["M2 Home and Notifications"])


def _request_id(request: Request):
    return getattr(request.state, "request_id", None)


@router.get("/home")
def get_home(
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        home_service.get_home_data(current_user),
        request_id=_request_id(request),
    )


@router.get("/notifications")
def get_notifications(
    request: Request,
    cursor: str | None = None,
    limit: int = Query(default=20, ge=1, le=50),
    current_user: dict = Depends(get_current_athlete),
):
    items, next_cursor = service.list_notifications(
        current_user["user_id"], cursor, limit
    )
    return success_response(
        items,
        request_id=_request_id(request),
        next_cursor=next_cursor,
    )


@router.patch("/notifications/{notification_id}/read")
def mark_notification_read(
    notification_id: str,
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    service.mark_notification_read(current_user["user_id"], notification_id)
    return success_response(
        {"updated": True},
        request_id=_request_id(request),
    )


@router.patch("/notifications/read-all")
def mark_all_notifications_read(
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    updated = service.mark_all_notifications_read(current_user["user_id"])
    return success_response(
        {"updated_count": updated},
        request_id=_request_id(request),
    )
