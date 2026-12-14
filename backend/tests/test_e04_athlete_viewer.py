import importlib
import sys
import types

import pytest

mongomock = pytest.importorskip("mongomock")
pytest.importorskip("httpx")

from fastapi import FastAPI, Header  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app.core.errors import register_error_handlers  # noqa: E402
from app.devtools.fixtures import seed_fixtures  # noqa: E402
from app.modules.identity.profile_repository import ProfileRepository  # noqa: E402


@pytest.fixture()
def e04_api(monkeypatch):
    stub = types.ModuleType("app.core.dependencies")
    stub.get_current_user = lambda: {}
    monkeypatch.setitem(sys.modules, "app.core.dependencies", stub)
    for m in ("app.core.authz.deps", "app.modules.identity.athlete_viewer_router"):
        sys.modules.pop(m, None)
    deps = importlib.import_module("app.core.authz.deps")
    viewer_router = importlib.import_module("app.modules.identity.athlete_viewer_router")
    from app.devtools.router import _viewer
    from app.modules.relationships.container import build_container, get_container

    db = mongomock.MongoClient()["e04"]
    container = build_container(db, db["users"], db["athlete_profiles"])
    container.ensure_indexes()
    ids = seed_fixtures(db["users"], db["athlete_profiles"])

    profiles = {
        ids["ATHLETE_1"]: {
            "user_id": ids["ATHLETE_1"],
            "full_name": "Target Athlete",
            "bio": "Secret bio",
            "city": "Lucknow",
            "date_of_birth": "2008-01-01",
            "privacy": {
                "discoverable": True,
                "field_overrides": {"bio": "hidden"},
            },
        },
        ids["ATHLETE_2"]: {
            "user_id": ids["ATHLETE_2"],
            "full_name": "Hidden Athlete",
            "privacy": {"discoverable": False},
        },
    }

    id_map = {
        "SZ-ATH1-0001": ids["ATHLETE_1"],
        "SZ-ATH2-0002": ids["ATHLETE_2"],
    }

    monkeypatch.setattr(ProfileRepository, "get_user_id_by_sportsz_id", staticmethod(lambda sid: id_map.get(sid)))
    monkeypatch.setattr(ProfileRepository, "get_public_profile", staticmethod(lambda uid: profiles.get(uid)))

    app = FastAPI()
    register_error_handlers(app)
    app.include_router(viewer_router.router)

    def fake_viewer(x_test_user: str | None = Header(default=None)):
        from fastapi import HTTPException
        if not x_test_user:
            raise HTTPException(401, {"code": "AUTH_REQUIRED", "message": "Authentication required", "details": []})
        return _viewer(container, db["users"], x_test_user)

    app.dependency_overrides[deps.get_viewer_context] = fake_viewer
    app.dependency_overrides[get_container] = lambda: container
    yield TestClient(app), ids, container
    for m in ("app.core.authz.deps", "app.modules.identity.athlete_viewer_router"):
        sys.modules.pop(m, None)


def test_e04_requires_auth(e04_api):
    client, *_ = e04_api
    assert client.get("/v1/athletes/SZ-ATH1-0001").status_code == 401


def test_e04_projects_fields_and_drops_hidden(e04_api):
    client, *_ = e04_api
    r = client.get("/v1/athletes/SZ-ATH1-0001", headers={"X-Test-User": "COACH_V"})
    assert r.status_code == 200
    data = r.json()["data"]
    assert data["full_name"] == "Target Athlete"
    assert data["sportsz_id"] == "SZ-ATH1-0001"
    assert "bio" not in data  # hidden via field_overrides
    assert "date_of_birth" not in data


def test_e04_hidden_and_blocked_return_404(e04_api):
    client, ids, container = e04_api
    missing = client.get("/v1/athletes/SZ-NOPE-0000", headers={"X-Test-User": "COACH_V"})
    undiscoverable = client.get("/v1/athletes/SZ-ATH2-0002", headers={"X-Test-User": "COACH_V"})
    assert missing.status_code == undiscoverable.status_code == 404

    container.connections.repo.insert(ids["ATHLETE_1"], ids["COACH_V"], None)
    # Block pair
    from app.devtools.router import _viewer
    # Directly mark blocked in connections repo
    doc = container.connections.repo.get_by_pair(ids["ATHLETE_1"], ids["COACH_V"])
    container.connections.repo.update(doc["id"], {"status": "blocked"})
    blocked = client.get("/v1/athletes/SZ-ATH1-0001", headers={"X-Test-User": "COACH_V"})
    assert blocked.status_code == 404
    assert blocked.json()["error"]["code"] == missing.json()["error"]["code"]
