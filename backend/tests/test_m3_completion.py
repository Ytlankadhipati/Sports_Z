from types import SimpleNamespace

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core.dependencies import get_current_athlete, get_current_user
from app.core.errors import register_error_handlers
from app.modules.discovery import search_router
from app.modules.opportunities import m3_completion
from app.modules.recognition import router as recognition_router, service as rec_service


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
        rows = [
            dict(doc)
            for doc in self.docs
            if all(doc.get(k) == v for k, v in query.items())
        ]
        return _FakeCursor(rows)

    def update_one(self, query, update):
        for doc in self.docs:
            if all(doc.get(k) == v for k, v in query.items()):
                doc.update(update.get("$set", {}))
                return SimpleNamespace(matched_count=1, modified_count=1)
        return SimpleNamespace(matched_count=0, modified_count=0)


class _FakeCursor(list):
    def sort(self, key, direction):
        return _FakeCursor(sorted(self, key=lambda d: d.get(key) or "", reverse=direction < 0))

    def limit(self, n):
        return _FakeCursor(self[:n])


def _make_client():
    app = FastAPI()
    register_error_handlers(app)
    app.include_router(m3_completion.router)
    app.include_router(search_router.router)
    app.include_router(recognition_router.router)

    @app.middleware("http")
    async def add_req_id(request, call_next):
        request.state.request_id = "req-test"
        return await call_next(request)

    user = {"user_id": "athlete-1", "role": "athlete"}
    app.dependency_overrides[get_current_user] = lambda: user
    app.dependency_overrides[get_current_athlete] = lambda: user
    return TestClient(app)


def test_eligibility_and_applications_flow(monkeypatch):
    apps_col = _InMemoryCollection()
    profiles_col = _InMemoryCollection()
    profiles_col.insert_one({"user_id": "athlete-1", "primary_sport_id": "athletics"})

    monkeypatch.setattr(m3_completion, "applications_collection", apps_col)
    monkeypatch.setattr(m3_completion, "athlete_profiles_collection", profiles_col)
    monkeypatch.setattr(
        m3_completion.opp_service,
        "get_opportunity",
        lambda pid, _saved: {
            "public_id": pid,
            "title": "State Scholarship",
            "status": "open",
            "sport_id": "athletics",
        }
        if pid == "opp-1"
        else None,
    )

    client = _make_client()

    r = client.get("/v1/opportunities/opp-1/eligibility")
    assert r.status_code == 200
    assert r.json()["data"]["eligible"] is True

    r = client.post("/v1/opportunities/opp-1/applications", json={"note": "Ready"})
    assert r.status_code == 201
    app_id = r.json()["data"]["id"]

    r = client.post("/v1/opportunities/opp-1/applications", json={"note": "Dup"})
    assert r.status_code == 409

    r = client.get("/v1/me/applications")
    assert r.status_code == 200
    assert len(r.json()["data"]) == 1

    r = client.post(f"/v1/applications/{app_id}/withdraw")
    assert r.status_code == 200
    assert r.json()["data"]["status"] == "withdrawn"

    # Can re-apply after withdrawing
    r = client.post("/v1/opportunities/opp-1/applications", json={"note": "Reapply"})
    assert r.status_code == 201
    assert r.json()["data"]["status"] == "submitted"


def test_explore_search_projection(monkeypatch):
    monkeypatch.setattr(
        search_router.events_service,
        "list_events",
        lambda *_: (
            [{"public_id": "e1", "title": "State Trials", "location": "Lucknow", "sport_id": "athletics"}],
            None,
        ),
    )
    monkeypatch.setattr(
        search_router.opp_service,
        "list_opportunities",
        lambda *_: (
            [{"public_id": "o1", "title": "Academy Scholarship", "location": "Delhi", "type": "scholarship"}],
            None,
        ),
    )
    client = _make_client()

    r = client.get("/v1/explore/search?q=trials")
    assert r.status_code == 200
    data = r.json()["data"]
    assert len(data) == 1
    assert data[0]["type"] == "event"

    r = client.get("/v1/explore/search?type=opportunity")
    assert r.status_code == 200
    assert len(r.json()["data"]) == 1
    assert r.json()["data"][0]["type"] == "opportunity"


def test_recognition_crud(monkeypatch):
    rec_col = _InMemoryCollection()
    monkeypatch.setattr(rec_service.repository, "recognition_collection", rec_col)
    client = _make_client()

    r = client.post(
        "/v1/me/recognition",
        json={"title": "Gold Medal 100m", "category": "award", "issuer": "UP Athletics"},
    )
    assert r.status_code == 201
    rec_id = r.json()["data"]["id"]

    r = client.get("/v1/me/recognition")
    assert r.status_code == 200
    assert len(r.json()["data"]) == 1

    r = client.get(f"/v1/recognition/{rec_id}")
    assert r.status_code == 200
    assert r.json()["data"]["title"] == "Gold Medal 100m"

    r = client.get("/v1/recognition/missing-id")
    assert r.status_code == 404
