from datetime import datetime, timezone
from typing import Any
from uuid import uuid4


def build_outbox_job(
    job_type: str,
    payload: dict[str, Any],
    *,
    owner_id: str | None = None,
    scheduled_at: datetime | None = None,
) -> dict[str, Any]:
    now = datetime.now(timezone.utc)
    return {
        "public_id": str(uuid4()),
        "job_type": job_type,
        "owner_id": owner_id,
        "payload": payload,
        "status": "pending",
        "attempts": 0,
        "last_error": None,
        "scheduled_at": scheduled_at or now,
        "created_at": now,
        "updated_at": now,
    }


class OutboxService:
    """Shared transactional-style outbox queue for background M2 jobs."""

    def __init__(self, collection=None):
        self._collection = collection

    def _col(self):
        if self._collection is not None:
            return self._collection
        from app.core.database import db

        return db["outbox_jobs"]

    def enqueue(
        self,
        job_type: str,
        payload: dict[str, Any],
        *,
        owner_id: str | None = None,
        scheduled_at: datetime | None = None,
    ) -> dict[str, Any]:
        job = build_outbox_job(
            job_type,
            payload,
            owner_id=owner_id,
            scheduled_at=scheduled_at,
        )
        self._col().insert_one(job)
        return job

    def list_pending(self, limit: int = 50) -> list[dict[str, Any]]:
        now = datetime.now(timezone.utc)
        return list(
            self._col()
            .find({"status": "pending", "scheduled_at": {"$lte": now}})
            .sort("scheduled_at", 1)
            .limit(max(1, min(limit, 200)))
        )

    def mark_completed(self, public_id: str) -> bool:
        result = self._col().update_one(
            {"public_id": public_id},
            {
                "$set": {
                    "status": "completed",
                    "updated_at": datetime.now(timezone.utc),
                }
            },
        )
        return result.matched_count == 1

    def mark_failed(self, public_id: str, error: str) -> bool:
        result = self._col().update_one(
            {"public_id": public_id},
            {
                "$set": {
                    "status": "failed",
                    "last_error": error[:500],
                    "updated_at": datetime.now(timezone.utc),
                },
                "$inc": {"attempts": 1},
            },
        )
        return result.matched_count == 1
