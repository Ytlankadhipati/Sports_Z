from fastapi import APIRouter, Depends, Request

from app.core.dependencies import get_current_athlete, get_current_user
from app.core.response import success_response
from app.modules.recognition import service
from app.modules.recognition.schemas import RecognitionCreateRequest

router = APIRouter(prefix="/v1", tags=["M3 - Recognition"])


def _rid(request: Request) -> str | None:
    return getattr(request.state, "request_id", None)


@router.get("/me/recognition")
def list_my_recognition(
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        service.list_my_recognition(current_user["user_id"]),
        request_id=_rid(request),
    )


@router.post("/me/recognition", status_code=201)
def create_recognition(
    body: RecognitionCreateRequest,
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        service.create_recognition(current_user["user_id"], body.model_dump()),
        request_id=_rid(request),
    )


@router.get("/recognition/{public_id}")
def get_recognition(
    public_id: str,
    request: Request,
    _current_user: dict = Depends(get_current_user),
):
    return success_response(
        service.get_recognition(public_id),
        request_id=_rid(request),
    )
