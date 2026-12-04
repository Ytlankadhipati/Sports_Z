from datetime import datetime, timezone

import pytest
from bson import ObjectId
from fastapi import HTTPException

from app.modules.home_notifications import service


class FakeNotificationsRepository:

    def insert_notification(self, document):
        row = {"_id": ObjectId(), **document}
        self.rows.append(row)
        return row

    def __init__(self):
        self.rows = []
        self.read_calls = []
        self.read_all_calls = []
        self.unread = 2

    def list_for_user(self, user_id, cursor, limit):
        rows = [
            row for row in self.rows
            if row["user_id"] == user_id
        ]
        if cursor:
            rows = [row for row in rows if row["_id"] < cursor]
        return rows[:limit], None

    def mark_read(self, user_id, public_id):
        self.read_calls.append((user_id, public_id))
        for row in self.rows:
            if row["user_id"] == user_id and row["public_id"] == public_id:
                row["read"] = True
                return True
        return False

    def mark_all_read(self, user_id):
        self.read_all_calls.append(user_id)
        count = 0
        for row in self.rows:
            if row["user_id"] == user_id and not row.get("read", False):
                row["read"] = True
                count += 1
        return count

    def count_unread(self, user_id):
        return sum(
            1 for row in self.rows
            if row["user_id"] == user_id and not row.get("read", False)
        )


@pytest.fixture
def fake_notifications(monkeypatch):
    fake = FakeNotificationsRepository()
    monkeypatch.setattr(service, "repository", fake)
    return fake


def _notification(user_id="athlete-a", public_id="notif-1", read=False):
    return {
        "_id": ObjectId(),
        "public_id": public_id,
        "user_id": user_id,
        "type": "event",
        "title": "New event",
        "body": "An event is available",
        "deep_link": "/events/evt-1",
        "read": read,
        "created_at": datetime(2026, 12, 3, tzinfo=timezone.utc),
    }


def test_list_notifications_returns_only_the_requested_users_items(
    fake_notifications,
):
    fake_notifications.rows = [
        _notification("athlete-a", "notif-a"),
        _notification("athlete-b", "notif-b"),
    ]

    items, cursor = service.list_notifications("athlete-a")

    assert len(items) == 1
    assert items[0]["id"] == "notif-a"
    assert items[0]["type"] == "event"
    assert items[0]["read"] is False
    assert cursor is None


def test_list_notifications_rejects_invalid_limit():
    with pytest.raises(HTTPException) as error:
        service.list_notifications("athlete-a", limit=51)

    assert error.value.status_code == 422


def test_list_notifications_rejects_invalid_cursor():
    with pytest.raises(HTTPException) as error:
        service.list_notifications("athlete-a", cursor="invalid")

    assert error.value.status_code == 400


def test_mark_notification_read_is_scoped_to_user(fake_notifications):
    fake_notifications.rows = [_notification("athlete-a")]

    service.mark_notification_read("athlete-a", "notif-1")

    assert fake_notifications.rows[0]["read"] is True
    assert fake_notifications.read_calls == [("athlete-a", "notif-1")]


def test_user_cannot_mark_another_users_notification_read(
    fake_notifications,
):
    fake_notifications.rows = [_notification("athlete-a")]

    with pytest.raises(HTTPException) as error:
        service.mark_notification_read("athlete-b", "notif-1")

    assert error.value.status_code == 404
    assert fake_notifications.rows[0]["read"] is False


def test_mark_all_notifications_read_affects_only_requested_user(
    fake_notifications,
):
    fake_notifications.rows = [
        _notification("athlete-a", "notif-a"),
        _notification("athlete-b", "notif-b"),
    ]

    count = service.mark_all_notifications_read("athlete-a")

    assert count == 1
    assert fake_notifications.rows[0]["read"] is True
    assert fake_notifications.rows[1]["read"] is False


def test_unread_count_is_user_specific(fake_notifications):
    fake_notifications.rows = [
        _notification("athlete-a", "notif-a"),
        _notification("athlete-a", "notif-b", read=True),
        _notification("athlete-b", "notif-c"),
    ]

    assert service.unread_count("athlete-a") == 1


def test_build_notification_creates_unread_notification():
    result = service.build_notification(
        user_id="athlete-a",
        title="New opportunity",
        body="An opportunity is available",
        notification_type="opportunity",
        deep_link="/opportunities/opp-1",
    )

    assert result["user_id"] == "athlete-a"
    assert result["title"] == "New opportunity"
    assert result["type"] == "opportunity"
    assert result["deep_link"] == "/opportunities/opp-1"
    assert result["read"] is False
    assert result["public_id"]
    assert isinstance(result["created_at"], datetime)

def test_notification_service_emit_persists_notification():
    from app.core.notify import NotificationService

    fake = FakeNotificationsRepository()
    emitter = NotificationService(repository=fake)

    result = emitter.emit(
        user_id="athlete-a",
        title="New event",
        body="An event is available",
        notification_type="event",
        deep_link="/events/evt-1",
    )

    assert result["user_id"] == "athlete-a"
    assert result["title"] == "New event"
    assert result["type"] == "event"
    assert result["read"] is False
    assert len(fake.rows) == 1
    assert fake.rows[0]["public_id"] == result["public_id"]
