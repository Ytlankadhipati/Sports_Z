from datetime import datetime, timezone

from app.core.authz.viewer_context import build_viewer_context
from app.modules.identity.profile_repository import ProfileRepository

from app.modules.events import service as events_service
from app.modules.opportunities import service as opportunities_service
from app.modules.relationships.container import get_container
from app.modules.home_notifications import service as notifications_service


def _iso(value):
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.isoformat()
    return str(value)


def _items_and_cursor(result):
    if isinstance(result, tuple):
        return result[0], result[1]
    return result, None


def _date_key(value):
    if isinstance(value, datetime):
        return value
    if isinstance(value, str):
        try:
            return datetime.fromisoformat(value.replace("Z", "+00:00"))
        except ValueError:
            pass
    return datetime.max.replace(tzinfo=timezone.utc)


def _verification_status(value):
    allowed = {
        "pending", "in_review", "verified",
        "rejected", "needs_info", "revoked",
    }
    return value if value in allowed else "pending"


def _profile(user_id: str, current_user: dict):
    repo = ProfileRepository()
    profile = repo.get_by_user_id(user_id)
    sportsz = repo.get_sportsz_id(user_id)

    if not profile:
        return None

    if isinstance(sportsz, dict):
        sportsz = sportsz.get("sportsz_id")

    return {
        "display_name": profile.get("full_name") or "",
        "photo_url": profile.get("photo_url"),
        "sportsz_id": sportsz,
        "verification_status": _verification_status(
            current_user.get("verification_status")
        ),
    }


def _performance(user_id: str):
    from app.modules.sports_record import service as performance_service

    records = performance_service.list_performance(user_id) or []
    recent = []

    for item in records[:3]:
        recent.append({
            "id": item.get("public_id"),
            "sport": item.get("sport_id"),
            "metric": item.get("metric_key"),
            "value": item.get("value"),
            "unit": item.get("unit"),
            "recorded_at": _iso(item.get("recorded_at")),
            "verification_status": _verification_status(
                item.get("verification_status")
            ),
        })

    return {"total": len(records), "recent": recent}

def _upcoming(user_id: str):
    event_result = events_service.list_events(
        None, "upcoming", 3, None, user_id
    )
    events, _ = _items_and_cursor(event_result)

    opportunity_result = opportunities_service.list_opportunities(
        None, None, "open", 3, None
    )
    opportunities, _ = _items_and_cursor(opportunity_result)

    items = []

    for event in events:
        items.append({
            "id": event.get("public_id"),
            "kind": "event",
            "title": event.get("title", ""),
            "starts_at": _iso(event.get("starts_at")),
            "location": event.get("location"),
        })

    for opportunity in opportunities:
        # M3 exposes an application deadline, not a start date.
        # The Home card uses starts_at as its date field.
        items.append({
            "id": opportunity.get("public_id"),
            "kind": "opportunity",
            "title": opportunity.get("title", ""),
            "starts_at": _iso(opportunity.get("deadline")),
            "location": opportunity.get("location"),
        })

    items.sort(key=lambda item: _date_key(item["starts_at"]))
    return items[:3]


def _links(user_id: str, current_user: dict):
    viewer = build_viewer_context(current_user, "athlete")
    links_service = get_container().links

    active_result = links_service.list(
        viewer, ["active"], 100, None
    )
    pending_result = links_service.list(
        viewer, ["requested"], 100, None
    )

    active, _ = _items_and_cursor(active_result)
    pending, _ = _items_and_cursor(pending_result)

    return {
        "active": len(active),
        "pending": len(pending),
    }


def get_home_data(current_user: dict) -> dict:
    user_id = current_user["user_id"]

    sections = {
        "profile": lambda: _profile(user_id, current_user),
        "performance": lambda: _performance(user_id),
        "upcoming": lambda: _upcoming(user_id),
        "links": lambda: _links(user_id, current_user),
        "notifications": lambda: {
            "unread": notifications_service.unread_count(user_id)
        },
    }

    result = {}
    for name, load_section in sections.items():
        try:
            result[name] = load_section()
        except Exception:
            # The Home contract allows individual sections to fail independently.
            result[name] = None

    return result
