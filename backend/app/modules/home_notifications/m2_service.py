from datetime import datetime, timedelta, timezone
from typing import Any
from uuid import uuid4

from app.core.audit import AuditService
from app.core.errors import not_found
from app.core.jobs import OutboxService
from app.modules.home_notifications import home_service, m2_repository

DEFAULT_NOTIFICATION_PREFS: dict[str, bool] = {
    "push_enabled": True,
    "email_enabled": True,
    "messages_enabled": True,
    "connections_enabled": True,
    "events_enabled": True,
    "opportunities_enabled": True,
    "verification_enabled": True,
    "allow_direct_messages": True,
    "allow_connection_requests": True,
    "allow_coach_invites": True,
}


def _iso(value: Any) -> str | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.isoformat()
    return str(value)


def get_dashboard_data(current_user: dict) -> dict[str, Any]:
    """D01 Dashboard read model extending H01 home composition."""
    home = home_service.get_home_data(current_user)
    user_id = current_user["user_id"]
    exports = m2_repository.list_data_exports(user_id, limit=5)
    reports = m2_repository.list_reports(user_id, limit=5)
    deletion = m2_repository.get_deletion_request(user_id)

    perf = home.get("performance") or {}
    links = home.get("links") or {}
    notif = home.get("notifications") or {}

    return {
        "profile": home.get("profile"),
        "stats": {
            "performance_total": perf.get("total", 0),
            "active_coach_links": links.get("active", 0),
            "pending_coach_links": links.get("pending", 0),
            "upcoming_count": len(home.get("upcoming") or []),
            "unread_notifications": notif.get("unread", 0),
        },
        "recent_performance": perf.get("recent", []),
        "upcoming": home.get("upcoming") or [],
        "account_status": {
            "deletion_pending": bool(deletion and deletion.get("status") == "scheduled"),
            "scheduled_for": _iso(deletion.get("scheduled_for")) if deletion else None,
            "exports_count": len(exports),
            "open_reports_count": sum(1 for r in reports if r.get("status") == "open"),
        },
    }


def _serialize_prefs(doc: dict[str, Any] | None) -> dict[str, Any]:
    result = dict(DEFAULT_NOTIFICATION_PREFS)
    if doc:
        for key in DEFAULT_NOTIFICATION_PREFS:
            if key in doc:
                result[key] = bool(doc[key])
        result["updated_at"] = _iso(doc.get("updated_at"))
    else:
        result["updated_at"] = None
    return result


def get_notification_prefs(user_id: str) -> dict[str, Any]:
    return _serialize_prefs(m2_repository.get_notification_prefs(user_id))


def update_notification_prefs(
    user_id: str,
    prefs: dict[str, Any],
    *,
    request_id: str | None = None,
    audit: AuditService | None = None,
) -> dict[str, Any]:
    saved = m2_repository.upsert_notification_prefs(user_id, prefs)
    (audit or AuditService()).record(
        actor_id=user_id,
        action="notification_prefs.updated",
        target_type="user",
        target_id=user_id,
        request_id=request_id,
    )
    return _serialize_prefs(saved)


def register_device(
    user_id: str,
    payload: dict[str, Any],
    *,
    request_id: str | None = None,
    audit: AuditService | None = None,
) -> dict[str, Any]:
    device_id = payload["device_id"]
    doc = m2_repository.upsert_device(user_id, device_id, payload)
    (audit or AuditService()).record(
        actor_id=user_id,
        action="device.registered",
        target_type="device",
        target_id=device_id,
        metadata={"platform": payload.get("platform")},
        request_id=request_id,
    )
    return {
        "device_id": doc["device_id"],
        "platform": doc.get("platform"),
        "app_version": doc.get("app_version"),
        "updated_at": _iso(doc.get("updated_at")),
    }


def remove_device(
    user_id: str,
    device_id: str,
    *,
    request_id: str | None = None,
    audit: AuditService | None = None,
) -> dict[str, Any]:
    deleted = m2_repository.delete_device(user_id, device_id)
    if not deleted:
        raise not_found("Device not found")
    (audit or AuditService()).record(
        actor_id=user_id,
        action="device.removed",
        target_type="device",
        target_id=device_id,
        request_id=request_id,
    )
    return {"deleted": True, "device_id": device_id}


def _serialize_export(doc: dict[str, Any]) -> dict[str, Any]:
    return {
        "id": doc["public_id"],
        "status": doc.get("status", "queued"),
        "created_at": _iso(doc.get("created_at")),
        "completed_at": _iso(doc.get("completed_at")),
    }


def request_data_export(
    user_id: str,
    *,
    request_id: str | None = None,
    audit: AuditService | None = None,
    outbox: OutboxService | None = None,
) -> dict[str, Any]:
    now = datetime.now(timezone.utc)
    doc = {
        "public_id": str(uuid4()),
        "user_id": user_id,
        "status": "queued",
        "created_at": now,
        "completed_at": None,
    }
    m2_repository.create_data_export(doc)
    (outbox or OutboxService()).enqueue(
        "account.data_export",
        {"export_id": doc["public_id"], "user_id": user_id},
        owner_id=user_id,
    )
    (audit or AuditService()).record(
        actor_id=user_id,
        action="data_export.requested",
        target_type="data_export",
        target_id=doc["public_id"],
        request_id=request_id,
    )
    return _serialize_export(doc)


def list_data_exports(user_id: str) -> list[dict[str, Any]]:
    return [_serialize_export(doc) for doc in m2_repository.list_data_exports(user_id)]


def _serialize_deletion(doc: dict[str, Any] | None) -> dict[str, Any]:
    if not doc:
        return {"status": "none", "requested_at": None, "scheduled_for": None, "reason": None}
    return {
        "status": doc.get("status", "none"),
        "requested_at": _iso(doc.get("requested_at")),
        "scheduled_for": _iso(doc.get("scheduled_for")),
        "reason": doc.get("reason"),
    }


def schedule_account_deletion(
    user_id: str,
    reason: str | None = None,
    *,
    request_id: str | None = None,
    audit: AuditService | None = None,
    outbox: OutboxService | None = None,
) -> dict[str, Any]:
    now = datetime.now(timezone.utc)
    scheduled_for = now + timedelta(days=30)
    doc = {
        "user_id": user_id,
        "status": "scheduled",
        "reason": reason,
        "requested_at": now,
        "scheduled_for": scheduled_for,
        "updated_at": now,
    }
    saved = m2_repository.upsert_deletion_request(user_id, doc)
    (outbox or OutboxService()).enqueue(
        "account.deletion_execute",
        {"user_id": user_id},
        owner_id=user_id,
        scheduled_at=scheduled_for,
    )
    (audit or AuditService()).record(
        actor_id=user_id,
        action="account.deletion_scheduled",
        target_type="user",
        target_id=user_id,
        metadata={"scheduled_for": scheduled_for.isoformat()},
        request_id=request_id,
    )
    return _serialize_deletion(saved)


def cancel_account_deletion(
    user_id: str,
    *,
    request_id: str | None = None,
    audit: AuditService | None = None,
) -> dict[str, Any]:
    existing = m2_repository.get_deletion_request(user_id)
    if not existing or existing.get("status") != "scheduled":
        raise not_found("No scheduled account deletion found")
    now = datetime.now(timezone.utc)
    saved = m2_repository.upsert_deletion_request(
        user_id,
        {
            "user_id": user_id,
            "status": "cancelled",
            "reason": existing.get("reason"),
            "requested_at": existing.get("requested_at"),
            "scheduled_for": None,
            "cancelled_at": now,
            "updated_at": now,
        },
    )
    (audit or AuditService()).record(
        actor_id=user_id,
        action="account.deletion_cancelled",
        target_type="user",
        target_id=user_id,
        request_id=request_id,
    )
    return _serialize_deletion(saved)


def _serialize_report(doc: dict[str, Any]) -> dict[str, Any]:
    return {
        "id": doc["public_id"],
        "category": doc.get("category"),
        "subject": doc.get("subject"),
        "description": doc.get("description"),
        "target_id": doc.get("target_id"),
        "status": doc.get("status", "open"),
        "created_at": _iso(doc.get("created_at")),
    }


def submit_report(
    user_id: str,
    payload: dict[str, Any],
    *,
    request_id: str | None = None,
    audit: AuditService | None = None,
) -> dict[str, Any]:
    now = datetime.now(timezone.utc)
    doc = {
        "public_id": str(uuid4()),
        "user_id": user_id,
        "category": payload["category"],
        "subject": payload["subject"],
        "description": payload["description"],
        "target_id": payload.get("target_id"),
        "status": "open",
        "created_at": now,
    }
    m2_repository.create_report(doc)
    (audit or AuditService()).record(
        actor_id=user_id,
        action="report.submitted",
        target_type="report",
        target_id=doc["public_id"],
        metadata={"category": doc["category"]},
        request_id=request_id,
    )
    return _serialize_report(doc)


def list_reports(user_id: str) -> list[dict[str, Any]]:
    return [_serialize_report(doc) for doc in m2_repository.list_reports(user_id)]
