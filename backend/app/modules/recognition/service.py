from datetime import datetime, timezone
from typing import Any
from uuid import uuid4

from app.core.errors import not_found
from app.modules.recognition import repository


def _iso(value: Any) -> str | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.isoformat()
    return str(value)


def _serialize(doc: dict[str, Any]) -> dict[str, Any]:
    return {
        "id": doc["public_id"],
        "user_id": doc["user_id"],
        "title": doc.get("title", ""),
        "category": doc.get("category", "award"),
        "issuer": doc.get("issuer"),
        "sport_id": doc.get("sport_id"),
        "level": doc.get("level"),
        "description": doc.get("description"),
        "awarded_at": doc.get("awarded_at"),
        "verified": bool(doc.get("verified", False)),
        "created_at": _iso(doc.get("created_at")),
    }


def list_my_recognition(user_id: str) -> list[dict[str, Any]]:
    return [_serialize(doc) for doc in repository.list_for_user(user_id)]


def create_recognition(user_id: str, payload: dict[str, Any]) -> dict[str, Any]:
    doc = {
        "public_id": str(uuid4()),
        "user_id": user_id,
        "title": payload["title"],
        "category": payload["category"],
        "issuer": payload.get("issuer"),
        "sport_id": payload.get("sport_id"),
        "level": payload.get("level"),
        "description": payload.get("description"),
        "awarded_at": payload.get("awarded_at"),
        "verified": False,
        "created_at": datetime.now(timezone.utc),
    }
    repository.insert_item(doc)
    return _serialize(doc)


def get_recognition(public_id: str) -> dict[str, Any]:
    doc = repository.get_by_public_id(public_id)
    if not doc:
        raise not_found("Recognition item not found")
    return _serialize(doc)
