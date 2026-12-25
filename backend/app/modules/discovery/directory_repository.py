from typing import Any

from bson import ObjectId
from bson.errors import InvalidId

from app.core.database import db, users_collection

coach_profiles_collection = db["coach_profiles"]
recruiter_profiles_collection = db["recruiter_profiles"]


class InvalidDirectoryCursor(Exception):
    pass


def ensure_directory_indexes() -> None:
    for col, prefix in (
        (coach_profiles_collection, "coach_profiles"),
        (recruiter_profiles_collection, "recruiter_profiles"),
    ):
        col.create_index([("public_id", 1)], unique=True, name=f"uq_{prefix}_public_id")
        col.create_index([("discoverable", 1), ("_id", -1)], name=f"ix_{prefix}_discoverable_id")
        col.create_index([("sport_ids", 1)], name=f"ix_{prefix}_sport_ids")


def _parse_cursor(cursor: str | None) -> ObjectId | None:
    if cursor is None or cursor == "":
        return None
    try:
        return ObjectId(cursor)
    except (InvalidId, TypeError) as exc:
        raise InvalidDirectoryCursor() from exc


def list_directory_docs(
    collection,
    *,
    sport_id: str | None = None,
    city: str | None = None,
    organization: str | None = None,
    limit: int = 20,
    cursor: str | None = None,
) -> tuple[list[dict[str, Any]], str | None]:
    query: dict[str, Any] = {"discoverable": True}
    if sport_id:
        query["sport_ids"] = sport_id
    if city:
        query["city"] = {"$regex": f"^{city.strip()}$", "$options": "i"}
    if organization:
        query["organization"] = {"$regex": organization.strip(), "$options": "i"}
    cursor_oid = _parse_cursor(cursor)
    if cursor_oid is not None:
        query["_id"] = {"$lt": cursor_oid}

    rows = list(collection.find(query).sort("_id", -1).limit(limit + 1))
    has_more = len(rows) > limit
    rows = rows[:limit]
    next_cursor = str(rows[-1]["_id"]) if has_more and rows else None
    return rows, next_cursor


def get_by_public_id(collection, public_id: str) -> dict[str, Any] | None:
    return collection.find_one({"public_id": public_id, "discoverable": True})


def lookup_user_verification_status(user_id: str | None) -> str | None:
    """Server-side verification source only: users_collection."""
    if not user_id:
        return None
    user = None
    try:
        user = users_collection.find_one({"_id": ObjectId(user_id)})
    except Exception:
        user = users_collection.find_one({"_id": user_id})
    if user is None:
        user = users_collection.find_one({"user_id": user_id})
    if not user:
        return None
    status = user.get("verification_status")
    if isinstance(status, str):
        return status
    verification = user.get("verification")
    if isinstance(verification, dict) and isinstance(verification.get("status"), str):
        return verification["status"]
    return None
