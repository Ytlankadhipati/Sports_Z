from datetime import datetime, timezone
from typing import Any

from app.core.database import db

notification_prefs_collection = db["notification_prefs"]
devices_collection = db["user_devices"]
data_exports_collection = db["data_exports"]
deletion_requests_collection = db["account_deletion_requests"]
reports_collection = db["support_reports"]
audit_events_collection = db["audit_events"]
outbox_jobs_collection = db["outbox_jobs"]


def ensure_m2_indexes() -> None:
    notification_prefs_collection.create_index(
        [("user_id", 1)],
        unique=True,
        name="uq_notification_prefs_user_id",
    )
    devices_collection.create_index(
        [("user_id", 1), ("device_id", 1)],
        unique=True,
        name="uq_user_devices_user_device",
    )
    data_exports_collection.create_index(
        [("public_id", 1)],
        unique=True,
        name="uq_data_exports_public_id",
    )
    data_exports_collection.create_index(
        [("user_id", 1), ("created_at", -1)],
        name="ix_data_exports_user_created",
    )
    deletion_requests_collection.create_index(
        [("user_id", 1)],
        unique=True,
        name="uq_deletion_requests_user_id",
    )
    reports_collection.create_index(
        [("public_id", 1)],
        unique=True,
        name="uq_support_reports_public_id",
    )
    reports_collection.create_index(
        [("user_id", 1), ("created_at", -1)],
        name="ix_support_reports_user_created",
    )
    audit_events_collection.create_index(
        [("actor_id", 1), ("created_at", -1)],
        name="ix_audit_events_actor_created",
    )
    outbox_jobs_collection.create_index(
        [("status", 1), ("scheduled_at", 1)],
        name="ix_outbox_jobs_status_scheduled",
    )


def _now() -> datetime:
    return datetime.now(timezone.utc)


def get_notification_prefs(user_id: str) -> dict[str, Any] | None:
    return notification_prefs_collection.find_one({"user_id": user_id})


def upsert_notification_prefs(user_id: str, prefs: dict[str, Any]) -> dict[str, Any]:
    now = _now()
    doc = {**prefs, "user_id": user_id, "updated_at": now}
    notification_prefs_collection.update_one(
        {"user_id": user_id},
        {"$set": doc, "$setOnInsert": {"created_at": now}},
        upsert=True,
    )
    return notification_prefs_collection.find_one({"user_id": user_id}) or doc


def upsert_device(user_id: str, device_id: str, payload: dict[str, Any]) -> dict[str, Any]:
    now = _now()
    doc = {
        "user_id": user_id,
        "device_id": device_id,
        **payload,
        "updated_at": now,
    }
    devices_collection.update_one(
        {"user_id": user_id, "device_id": device_id},
        {"$set": doc, "$setOnInsert": {"created_at": now}},
        upsert=True,
    )
    return devices_collection.find_one({"user_id": user_id, "device_id": device_id}) or doc


def delete_device(user_id: str, device_id: str) -> bool:
    result = devices_collection.delete_one(
        {"user_id": user_id, "device_id": device_id}
    )
    return result.deleted_count == 1


def create_data_export(document: dict[str, Any]) -> dict[str, Any]:
    data_exports_collection.insert_one(document)
    return document


def list_data_exports(user_id: str, limit: int = 20) -> list[dict[str, Any]]:
    return list(
        data_exports_collection.find({"user_id": user_id})
        .sort("created_at", -1)
        .limit(limit)
    )


def get_deletion_request(user_id: str) -> dict[str, Any] | None:
    return deletion_requests_collection.find_one({"user_id": user_id})


def upsert_deletion_request(user_id: str, doc: dict[str, Any]) -> dict[str, Any]:
    deletion_requests_collection.update_one(
        {"user_id": user_id},
        {"$set": doc},
        upsert=True,
    )
    return deletion_requests_collection.find_one({"user_id": user_id}) or doc


def create_report(document: dict[str, Any]) -> dict[str, Any]:
    reports_collection.insert_one(document)
    return document


def list_reports(user_id: str, limit: int = 20) -> list[dict[str, Any]]:
    return list(
        reports_collection.find({"user_id": user_id})
        .sort("created_at", -1)
        .limit(limit)
    )
