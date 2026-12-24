from datetime import datetime, timezone

from bson import ObjectId
from fastapi import HTTPException, status

from app.core.notify.service import build_notification_document
from app.modules.home_notifications import repository

def _serialize(item: dict) -> dict:
    created_at = item.get("created_at") or datetime.now(timezone.utc)
    if isinstance(created_at, datetime):
        created_at = created_at.isoformat()

    return {
        "id": item["public_id"],
        "type": item.get("type", "general"),
        "title": item.get("title", ""),
        "body": item.get("body", ""),
        "deep_link": item.get("deep_link"),
        "read": bool(item.get("read", False)),
        "created_at": created_at,
    }


def list_notifications(user_id: str, cursor: str | None = None, limit: int = 20):
    if limit < 1 or limit > 50:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="limit must be between 1 and 50",
        )

    cursor_id = None
    if cursor:
        if not ObjectId.is_valid(cursor):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid notification cursor",
            )
        cursor_id = ObjectId(cursor)

    rows, next_cursor = repository.list_for_user(user_id, cursor_id, limit)
    return [_serialize(row) for row in rows], next_cursor


def mark_notification_read(user_id: str, public_id: str) -> None:
    if not repository.mark_read(user_id, public_id):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Notification not found",
        )


def mark_all_notifications_read(user_id: str) -> int:
    return repository.mark_all_read(user_id)


def unread_count(user_id: str) -> int:
    return repository.count_unread(user_id)


def build_notification(
    user_id: str,
    title: str,
    body: str,
    notification_type: str = "general",
    deep_link: str | None = None,
) -> dict:
    return build_notification_document(
        user_id=user_id,
        title=title,
        body=body,
        notification_type=notification_type,
        deep_link=deep_link,
    )
