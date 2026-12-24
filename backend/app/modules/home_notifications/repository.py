from datetime import datetime, timezone

from bson import ObjectId

from app.core.database import db


notifications_collection = db["notifications"]


def ensure_indexes() -> None:
    notifications_collection.create_index(
        [("user_id", 1), ("_id", -1)],
        name="ix_notifications_user_id_id",
    )
    notifications_collection.create_index(
        [("public_id", 1)],
        unique=True,
        partialFilterExpression={"public_id": {"$type": "string"}},
        name="uq_notifications_public_id",
    )


def list_for_user(user_id: str, cursor: ObjectId | None, limit: int):
    query = {"user_id": user_id}
    if cursor is not None:
        query["_id"] = {"$lt": cursor}

    rows = list(
        notifications_collection.find(query)
        .sort("_id", -1)
        .limit(limit + 1)
    )

    has_more = len(rows) > limit
    rows = rows[:limit]
    next_cursor = str(rows[-1]["_id"]) if has_more and rows else None
    return rows, next_cursor


def mark_read(user_id: str, public_id: str) -> bool:
    result = notifications_collection.update_one(
        {"user_id": user_id, "public_id": public_id},
        {"$set": {"read": True, "updated_at": datetime.now(timezone.utc)}},
    )
    return result.matched_count == 1


def mark_all_read(user_id: str) -> int:
    result = notifications_collection.update_many(
        {"user_id": user_id, "read": {"$ne": True}},
        {"$set": {"read": True, "updated_at": datetime.now(timezone.utc)}},
    )
    return result.modified_count


def count_unread(user_id: str) -> int:
    return notifications_collection.count_documents(
        {"user_id": user_id, "read": {"$ne": True}}
    )


def insert_notification(document: dict) -> None:
    notifications_collection.insert_one(document)
