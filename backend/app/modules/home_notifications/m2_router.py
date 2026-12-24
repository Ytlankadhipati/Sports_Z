from fastapi import APIRouter, Depends, Request

from app.core.dependencies import get_current_athlete, get_current_user
from app.core.response import success_response
from app.modules.home_notifications import m2_service
from app.modules.home_notifications.m2_schemas import (
    DeletionRequest,
    DeviceRegisterRequest,
    NotificationPrefsUpdate,
    ReportCreateRequest,
)

router = APIRouter(prefix="/v1", tags=["M2 Dashboard Settings and Support"])


def _request_id(request: Request) -> str | None:
    return getattr(request.state, "request_id", None)


@router.get("/me/dashboard")
def get_dashboard(
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        m2_service.get_dashboard_data(current_user),
        request_id=_request_id(request),
    )


@router.get("/me/notification-prefs")
def get_notification_prefs(
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    return success_response(
        m2_service.get_notification_prefs(current_user["user_id"]),
        request_id=_request_id(request),
    )


@router.put("/me/notification-prefs")
def put_notification_prefs(
    body: NotificationPrefsUpdate,
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    rid = _request_id(request)
    return success_response(
        m2_service.update_notification_prefs(
            current_user["user_id"],
            body.model_dump(),
            request_id=rid,
        ),
        request_id=rid,
    )


@router.post("/me/devices")
def register_device(
    body: DeviceRegisterRequest,
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    rid = _request_id(request)
    return success_response(
        m2_service.register_device(
            current_user["user_id"],
            body.model_dump(),
            request_id=rid,
        ),
        request_id=rid,
    )


@router.delete("/me/devices/{device_id}")
def delete_device(
    device_id: str,
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    rid = _request_id(request)
    return success_response(
        m2_service.remove_device(
            current_user["user_id"],
            device_id,
            request_id=rid,
        ),
        request_id=rid,
    )


@router.post("/me/data-export")
def request_data_export(
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    rid = _request_id(request)
    return success_response(
        m2_service.request_data_export(
            current_user["user_id"],
            request_id=rid,
        ),
        request_id=rid,
    )


@router.get("/me/data-export")
def get_data_exports(
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    return success_response(
        m2_service.list_data_exports(current_user["user_id"]),
        request_id=_request_id(request),
    )


@router.delete("/me")
def delete_my_account(
    request: Request,
    body: DeletionRequest | None = None,
    current_user: dict = Depends(get_current_user),
):
    rid = _request_id(request)
    return success_response(
        m2_service.schedule_account_deletion(
            current_user["user_id"],
            reason=body.reason if body else None,
            request_id=rid,
        ),
        request_id=rid,
    )


@router.post("/me/cancel-deletion")
def cancel_my_account_deletion(
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    rid = _request_id(request)
    return success_response(
        m2_service.cancel_account_deletion(
            current_user["user_id"],
            request_id=rid,
        ),
        request_id=rid,
    )


@router.post("/reports")
def create_report(
    body: ReportCreateRequest,
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    rid = _request_id(request)
    return success_response(
        m2_service.submit_report(
            current_user["user_id"],
            body.model_dump(),
            request_id=rid,
        ),
        request_id=rid,
    )


@router.get("/me/reports")
def get_my_reports(
    request: Request,
    current_user: dict = Depends(get_current_user),
):
    return success_response(
        m2_service.list_reports(current_user["user_id"]),
        request_id=_request_id(request),
    )
