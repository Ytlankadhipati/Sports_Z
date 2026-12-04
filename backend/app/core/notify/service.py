from datetime import datetime, timezone
from uuid import uuid4


def build_notification_document(
    user_id: str,
    title: str,
    body: str,
    notification_type: str = "general",
    deep_link: str | None = None,
) -> dict:
    return {
        "public_id": str(uuid4()),
        "user_id": user_id,
        "type": notification_type,
        "title": title,
        "body": body,
        "deep_link": deep_link,
        "read": False,
        "created_at": datetime.now(timezone.utc),
    }


class NotificationService:
    """Shared notification emitter; M2 owns notification persistence."""

    def __init__(self, repository=None):
        self._repository = repository

    def emit(
        self,
        user_id: str,
        title: str,
        body: str,
        notification_type: str = "general",
        deep_link: str | None = None,
    ) -> dict:
        repository = self._repository

        if repository is None:
            from app.modules.home_notifications import repository

        notification = build_notification_document(
            user_id=user_id,
            title=title,
            body=body,
            notification_type=notification_type,
            deep_link=deep_link,
        )
        repository.insert_notification(notification)
        return notification
