from datetime import datetime, timezone
from typing import Any
from uuid import uuid4


def build_audit_document(
    actor_id: str,
    action: str,
    target_type: str,
    target_id: str | None = None,
    metadata: dict[str, Any] | None = None,
    request_id: str | None = None,
) -> dict[str, Any]:
    return {
        "public_id": str(uuid4()),
        "actor_id": actor_id,
        "action": action,
        "target_type": target_type,
        "target_id": target_id,
        "metadata": metadata or {},
        "request_id": request_id,
        "created_at": datetime.now(timezone.utc),
    }


class AuditService:
    """Shared append-only audit logger owned by M2."""

    def __init__(self, collection=None):
        self._collection = collection

    def _col(self):
        if self._collection is not None:
            return self._collection
        from app.core.database import db

        return db["audit_events"]

    def record(
        self,
        actor_id: str,
        action: str,
        target_type: str,
        target_id: str | None = None,
        metadata: dict[str, Any] | None = None,
        request_id: str | None = None,
    ) -> dict[str, Any]:
        doc = build_audit_document(
            actor_id=actor_id,
            action=action,
            target_type=target_type,
            target_id=target_id,
            metadata=metadata,
            request_id=request_id,
        )
        self._col().insert_one(doc)
        return doc
