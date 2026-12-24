from types import SimpleNamespace

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core.audit import AuditService
from app.core.dependencies import get_current_athlete, get_current_user
from app.core.errors import register_error_handlers
from app.core.jobs import OutboxService
from app.modules.home_notifications import m2_router, m2_service


class _InMemoryCollection:
    def __init__(self):
        self.docs = []

    def insert_one(self, doc):
        self.docs.append(dict(doc))
        return SimpleNamespace(inserted_id=doc.get("public_id"))

    def find_one(self, query):
        for doc in self.docs:
            if all(doc.get(k) == v for k, v in query.items()):
                return dict(doc)
        return None

    def find(self, query):
        rows = []
        for doc in self.docs:
            ok = True
            for k, v in query.items():
                if isinstance(v, dict) and "$lte" in v:
                    if doc.get(k) > v["$lte"]:
                        ok = False
                        break
                elif doc.get(k) != v:
                    ok = False
                    break
            if ok:
                rows.append(dict(doc))
        return _FakeCursor(rows)

    def update_one(self, query, update, upsert=False):
        for doc in self.docs:
            if all(doc.get(k) == v for k, v in query.items()):
                for k, v in update.get("$set", {}).items():
                    doc[k] = v
                for k, v in update.get("$inc", {}).items():
                    doc[k] = doc.get(k, 0) + v
                return SimpleNamespace(matched_count=1, modified_count=1)
        if upsert:
            new_doc = dict(query)
            new_doc.update(update.get("$setOnInsert", {}))
            new_doc.update(update.get("$set", {}))
            self.docs.append(new_doc)
            return SimpleNamespace(matched_count=1, modified_count=1)
        return SimpleNamespace(matched_count=0, modified_count=0)

    def delete_one(self, query):
        for idx, doc in enumerate(self.docs):
            if all(doc.get(k) == v for k, v in query.items()):
                self.docs.pop(idx)
                return SimpleNamespace(deleted_count=1)
        return SimpleNamespace(deleted_count=0)


class _FakeCursor(list):
    def sort(self, key, direction):
        return _FakeCursor(sorted(self, key=lambda d: d.get(key) or "", reverse=direction < 0))

    def limit(self, n):
        return _FakeCursor(self[:n])


def _wire_in_memory(monkeypatch):
    prefs = _InMemoryCollection()
    devices = _InMemoryCollection()
    exports = _InMemoryCollection()
    deletions = _InMemoryCollection()
    reports = _InMemoryCollection()
    audits = _InMemoryCollection()
    outbox = _InMemoryCollection()

    monkeypatch.setattr(m2_service.m2_repository, "notification_prefs_collection", prefs)
    monkeypatch.setattr(m2_service.m2_repository, "devices_collection", devices)
    monkeypatch.setattr(m2_service.m2_repository, "data_exports_collection", exports)
    monkeypatch.setattr(m2_service.m2_repository, "deletion_requests_collection", deletions)
    monkeypatch.setattr(m2_service.m2_repository, "reports_collection", reports)
    monkeypatch.setattr(m2_service, "AuditService", lambda: AuditService(audits))
    monkeypatch.setattr(m2_service, "OutboxService", lambda: OutboxService(outbox))
    return prefs, devices, exports, deletions, reports, audits, outbox


def _make_client(user=None):
    app = FastAPI()
    register_error_handlers(app)
    app.include_router(m2_router.router)
    current = user or {"user_id": "athlete-1", "role": "athlete"}
    app.dependency_overrides[get_current_user] = lambda: current
    app.dependency_overrides[get_current_athlete] = lambda: current
    return TestClient(app)


def test_audit_and_outbox_services():
    audit_col = _InMemoryCollection()
    outbox_col = _InMemoryCollection()
    audit = AuditService(audit_col)
    outbox = OutboxService(outbox_col)

    evt = audit.record("u1", "test.action", "user", "u1", request_id="req-1")
    assert evt["actor_id"] == "u1"
    assert len(audit_col.docs) == 1

    job = outbox.enqueue("account.data_export", {"user_id": "u1"}, owner_id="u1")
    assert len(outbox.list_pending()) == 1
    assert outbox.mark_completed(job["public_id"]) is True
    assert len(outbox.list_pending()) == 0

    job2 = outbox.enqueue("email.send", {"to": "a@b.com"})
    assert outbox.mark_failed(job2["public_id"], "smtp timeout") is True
    saved = outbox_col.find_one({"public_id": job2["public_id"]})
    assert saved["status"] == "failed"
    assert saved["attempts"] == 1


def test_notification_prefs_and_devices_endpoints(monkeypatch):
    _, _, _, _, _, audits, _ = _wire_in_memory(monkeypatch)
    client = _make_client()

    r = client.get("/v1/me/notification-prefs")
    assert r.status_code == 200
    assert r.json()["data"]["push_enabled"] is True

    r = client.put(
        "/v1/me/notification-prefs",
        json={
            "push_enabled": False,
            "email_enabled": True,
            "messages_enabled": False,
            "connections_enabled": True,
            "events_enabled": True,
            "opportunities_enabled": True,
            "verification_enabled": True,
            "allow_direct_messages": False,
            "allow_connection_requests": True,
            "allow_coach_invites": True,
        },
    )
    assert r.status_code == 200
    assert r.json()["data"]["push_enabled"] is False
    assert r.json()["data"]["allow_direct_messages"] is False

    r = client.post(
        "/v1/me/devices",
        json={"device_id": "dev-1", "push_token": "tok-abc", "platform": "ios"},
    )
    assert r.status_code == 200
    assert r.json()["data"]["device_id"] == "dev-1"

    r = client.delete("/v1/me/devices/dev-1")
    assert r.status_code == 200
    assert r.json()["data"]["deleted"] is True

    r = client.delete("/v1/me/devices/dev-missing")
    assert r.status_code == 404
    assert len(audits.docs) == 3


def test_data_export_deletion_and_reports_endpoints(monkeypatch):
    _, _, _, _, _, audits, outbox = _wire_in_memory(monkeypatch)
    client = _make_client()

    r = client.post("/v1/me/data-export")
    assert r.status_code == 200
    assert r.json()["data"]["status"] == "queued"

    r = client.get("/v1/me/data-export")
    assert r.status_code == 200
    assert len(r.json()["data"]) == 1

    r = client.request("DELETE", "/v1/me", json={"reason": "Taking a break"})
    assert r.status_code == 200
    assert r.json()["data"]["status"] == "scheduled"
    assert r.json()["data"]["scheduled_for"] is not None

    r = client.post("/v1/me/cancel-deletion")
    assert r.status_code == 200
    assert r.json()["data"]["status"] == "cancelled"

    r = client.post("/v1/me/cancel-deletion")
    assert r.status_code == 404

    r = client.post(
        "/v1/reports",
        json={
            "category": "bug",
            "subject": "Upload timeout",
            "description": "Video upload stalled at 80 percent.",
        },
    )
    assert r.status_code == 200
    assert r.json()["data"]["status"] == "open"

    r = client.get("/v1/me/reports")
    assert r.status_code == 200
    assert len(r.json()["data"]) == 1
    assert len(outbox.docs) == 2
    assert len(audits.docs) == 4


def test_dashboard_endpoint(monkeypatch):
    _wire_in_memory(monkeypatch)
    monkeypatch.setattr(
        m2_service.home_service,
        "get_home_data",
        lambda _user: {
            "profile": {"display_name": "Aarav", "sportsz_id": "SZ-1234-ABCD"},
            "performance": {"total": 4, "recent": []},
            "upcoming": [{"id": "e1", "kind": "event", "title": "Trials"}],
            "links": {"active": 2, "pending": 1},
            "notifications": {"unread": 3},
        },
    )
    client = _make_client()
    r = client.get("/v1/me/dashboard")
    assert r.status_code == 200
    data = r.json()["data"]
    assert data["stats"]["performance_total"] == 4
    assert data["stats"]["active_coach_links"] == 2
    assert data["stats"]["upcoming_count"] == 1
    assert data["stats"]["unread_notifications"] == 3
    assert data["account_status"]["deletion_pending"] is False
