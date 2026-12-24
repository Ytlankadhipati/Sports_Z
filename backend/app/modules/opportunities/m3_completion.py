from datetime import datetime, timezone
from typing import Any
from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, ConfigDict, Field

from app.core.database import athlete_profiles_collection, db
from app.core.dependencies import get_current_athlete
from app.core.errors import not_found
from app.core.response import success_response
from app.modules.opportunities import service as opp_service

applications_collection = db["opportunity_applications"]

router = APIRouter(prefix="/v1", tags=["M3 - Eligibility and Applications"])


def ensure_indexes() -> None:
    applications_collection.create_index(
        [("public_id", 1)],
        unique=True,
        name="uq_applications_public_id",
    )
    applications_collection.create_index(
        [("user_id", 1), ("opportunity_id", 1)],
        unique=True,
        name="uq_applications_user_opp",
    )


class ApplicationCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    note: str | None = Field(default=None, max_length=1000)


def _iso(value: Any) -> str | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.isoformat()
    return str(value)


def _rid(request: Request) -> str | None:
    return getattr(request.state, "request_id", None)


class EligibilityService:
    """OP03: evaluates whether an athlete satisfies opportunity criteria."""

    @staticmethod
    def evaluate(opportunity: dict[str, Any], profile: dict[str, Any] | None) -> dict[str, Any]:
        reasons: list[str] = []
        status = opportunity.get("status", "open")
        if status != "open":
            reasons.append("Opportunity is no longer open")
        if profile is None:
            reasons.append("Complete your athlete profile first")
            return {"eligible": False, "reasons": reasons, "status": status}

        req_sport = opportunity.get("sport_id")
        if req_sport:
            athlete_sports = set()
            if profile.get("primary_sport_id"):
                athlete_sports.add(profile["primary_sport_id"])
            for s in profile.get("sports") or []:
                if isinstance(s, str):
                    athlete_sports.add(s)
                elif isinstance(s, dict) and s.get("sport_id"):
                    athlete_sports.add(s["sport_id"])
            if athlete_sports and req_sport not in athlete_sports:
                reasons.append(f"Requires sport: {req_sport}")

        return {
            "eligible": len(reasons) == 0,
            "reasons": reasons,
            "status": status,
        }


def _serialize_app(doc: dict[str, Any]) -> dict[str, Any]:
    return {
        "id": doc["public_id"],
        "opportunity_id": doc["opportunity_id"],
        "opportunity_title": doc.get("opportunity_title", ""),
        "status": doc.get("status", "submitted"),
        "note": doc.get("note"),
        "created_at": _iso(doc.get("created_at")),
        "updated_at": _iso(doc.get("updated_at")),
    }


def check_eligibility(public_id: str, user_id: str) -> dict[str, Any]:
    opp = opp_service.get_opportunity(public_id, False)
    if opp is None:
        raise not_found("Opportunity not found")
    profile = athlete_profiles_collection.find_one({"user_id": user_id})
    return {
        "opportunity_id": public_id,
        **EligibilityService.evaluate(opp, profile),
    }


def apply_to_opportunity(
    public_id: str, user_id: str, note: str | None = None
) -> dict[str, Any]:
    opp = opp_service.get_opportunity(public_id, False)
    if opp is None:
        raise not_found("Opportunity not found")
    existing = applications_collection.find_one(
        {"user_id": user_id, "opportunity_id": public_id}
    )
    if existing and existing.get("status") != "withdrawn":
        raise HTTPException(
            status_code=409,
            detail={
                "code": "CONFLICT",
                "message": "Already applied to this opportunity",
                "details": [],
            },
        )
    now = datetime.now(timezone.utc)
    if existing:
        applications_collection.update_one(
            {"public_id": existing["public_id"]},
            {
                "$set": {
                    "status": "submitted",
                    "note": note,
                    "updated_at": now,
                }
            },
        )
        updated = applications_collection.find_one({"public_id": existing["public_id"]})
        return _serialize_app(updated or existing)

    doc = {
        "public_id": str(uuid4()),
        "user_id": user_id,
        "opportunity_id": public_id,
        "opportunity_title": opp.get("title", ""),
        "status": "submitted",
        "note": note,
        "created_at": now,
        "updated_at": now,
    }
    applications_collection.insert_one(doc)
    return _serialize_app(doc)


def list_my_applications(user_id: str) -> list[dict[str, Any]]:
    rows = list(
        applications_collection.find({"user_id": user_id})
        .sort("created_at", -1)
        .limit(50)
    )
    return [_serialize_app(r) for r in rows]


def get_application(application_id: str, user_id: str) -> dict[str, Any]:
    doc = applications_collection.find_one(
        {"public_id": application_id, "user_id": user_id}
    )
    if not doc:
        raise not_found("Application not found")
    return _serialize_app(doc)


def withdraw_application(application_id: str, user_id: str) -> dict[str, Any]:
    doc = applications_collection.find_one(
        {"public_id": application_id, "user_id": user_id}
    )
    if not doc:
        raise not_found("Application not found")
    now = datetime.now(timezone.utc)
    applications_collection.update_one(
        {"public_id": application_id, "user_id": user_id},
        {"$set": {"status": "withdrawn", "updated_at": now}},
    )
    doc["status"] = "withdrawn"
    doc["updated_at"] = now
    return _serialize_app(doc)


@router.get("/opportunities/{public_id}/eligibility")
def get_eligibility(
    public_id: str,
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        check_eligibility(public_id, current_user["user_id"]),
        request_id=_rid(request),
    )


@router.post("/opportunities/{public_id}/applications", status_code=201)
def create_application(
    public_id: str,
    body: ApplicationCreateRequest,
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        apply_to_opportunity(public_id, current_user["user_id"], body.note),
        request_id=_rid(request),
    )


@router.get("/me/applications")
def get_my_applications(
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        list_my_applications(current_user["user_id"]),
        request_id=_rid(request),
    )


@router.get("/applications/{application_id}")
def get_single_application(
    application_id: str,
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        get_application(application_id, current_user["user_id"]),
        request_id=_rid(request),
    )


@router.post("/applications/{application_id}/withdraw")
def withdraw_single_application(
    application_id: str,
    request: Request,
    current_user: dict = Depends(get_current_athlete),
):
    return success_response(
        withdraw_application(application_id, current_user["user_id"]),
        request_id=_rid(request),
    )
