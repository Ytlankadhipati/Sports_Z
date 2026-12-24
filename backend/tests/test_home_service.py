from datetime import datetime, timedelta, timezone

from app.modules.home_notifications import home_service


def test_home_keeps_other_sections_when_one_fails(monkeypatch):
    user = {
        "user_id": "athlete-a",
        "role": "athlete",
        "verification_status": "verified",
    }

    monkeypatch.setattr(
        home_service, "_profile",
        lambda uid, current: {"display_name": "Test Athlete"},
    )
    monkeypatch.setattr(
        home_service, "_performance",
        lambda uid: (_ for _ in ()).throw(RuntimeError("Unavailable")),
    )
    monkeypatch.setattr(home_service, "_upcoming", lambda uid: [])
    monkeypatch.setattr(
        home_service, "_links",
        lambda uid, current: {"active": 1, "pending": 0},
    )
    monkeypatch.setattr(
        home_service.notifications_service,
        "unread_count",
        lambda uid: 2,
    )

    result = home_service.get_home_data(user)

    assert result["profile"]["display_name"] == "Test Athlete"
    assert result["performance"] is None
    assert result["upcoming"] == []
    assert result["links"] == {"active": 1, "pending": 0}
    assert result["notifications"] == {"unread": 2}


def test_home_upcoming_sorts_and_limits_items(monkeypatch):
    now = datetime.now(timezone.utc)

    monkeypatch.setattr(
        home_service.events_service,
        "list_events",
        lambda *args: ([
            {
                "public_id": f"event-{i}",
                "title": f"Event {i}",
                "starts_at": now + timedelta(days=i + 2),
                "location": None,
            }
            for i in range(3)
        ], None),
    )
    monkeypatch.setattr(
        home_service.opportunities_service,
        "list_opportunities",
        lambda *args: ([
            {
                "public_id": "opportunity-1",
                "title": "Opportunity",
                "deadline": now + timedelta(days=1),
                "location": "Online",
            }
        ], None),
    )

    result = home_service._upcoming("athlete-a")

    assert len(result) == 3
    assert result[0]["id"] == "opportunity-1"
    assert result[0]["kind"] == "opportunity"
