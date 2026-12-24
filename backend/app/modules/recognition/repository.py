from typing import Any

from app.core.database import db

recognition_collection = db["recognition_items"]


def ensure_indexes() -> None:
    recognition_collection.create_index(
        [("public_id", 1)],
        unique=True,
        name="uq_recognition_public_id",
    )
    recognition_collection.create_index(
        [("user_id", 1), ("created_at", -1)],
        name="ix_recognition_user_created",
    )


def insert_item(document: dict[str, Any]) -> dict[str, Any]:
    recognition_collection.insert_one(document)
    return document


def list_for_user(user_id: str, limit: int = 50) -> list[dict[str, Any]]:
    return list(
        recognition_collection.find({"user_id": user_id})
        .sort("created_at", -1)
        .limit(limit)
    )


def get_by_public_id(public_id: str) -> dict[str, Any] | None:
    return recognition_collection.find_one({"public_id": public_id})
