from bson import ObjectId
import mongomock
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core.dependencies import get_current_user
from app.core.errors import register_error_handlers
from app.modules.discovery import directory_repository, directory_router, directory_service


@pytest.fixture()
def env(monkeypatch):
    mock_db = mongomock.MongoClient()["sportsz_dir_test"]
    users = mock_db["users"]
    coaches = mock_db["coach_profiles"]
    recruiters = mock_db["recruiter_profiles"]

    monkeypatch.setattr(directory_repository, "users_collection", users)
    monkeypatch.setattr(directory_repository, "coach_profiles_collection", coaches)
    monkeypatch.setattr(directory_repository, "recruiter_profiles_collection", recruiters)

    blocked_pairs: set[tuple[str, str]] = set()
    monkeypatch.setattr(
        directory_service,
        "_default_is_blocked",
        lambda a, b: (a, b) in blocked_pairs or (b, a) in blocked_pairs,
    )

    viewer_oid = str(ObjectId())
    c1_oid = str(ObjectId())
    c2_oid = str(ObjectId())
    c_blocked_oid = str(ObjectId())
    c_hidden_oid = str(ObjectId())
    r1_oid = str(ObjectId())
    r_blocked_oid = str(ObjectId())

    users.insert_many([
        {"_id": ObjectId(c1_oid), "role": "coach", "verification_status": "verified", "email": "secret1@x.com"},
        # Server says "in_review" even though profile doc tries to spoof "verified"
        {"_id": ObjectId(c2_oid), "role": "coach", "verification_status": "in_review", "email": "secret2@x.com"},
        {"_id": ObjectId(c_blocked_oid), "role": "coach", "verification_status": "verified"},
        {"_id": ObjectId(c_hidden_oid), "role": "coach", "verification_status": "verified"},
        {"_id": ObjectId(r1_oid), "role": "recruiter", "verification_status": "revoked", "phone": "9999999999"},
        {"_id": ObjectId(r_blocked_oid), "role": "recruiter", "verification_status": "verified"},
    ])

    coaches.insert_many([
        {
            "public_id": "COACH-1",
            "user_id": c1_oid,
            "full_name": "Vikram Rao",
            "sport_ids": ["athletics"],
            "city": "Lucknow",
            "organization": "State Academy",
            "verification_status": "verified",
            "email": "leak@example.com",
            "discoverable": True,
        },
        {
            "public_id": "COACH-2",
            "user_id": c2_oid,
            "full_name": "Ananya Sen",
            "sport_ids": ["football"],
            "city": "Kolkata",
            "organization": "Youth FC",
            "verification_status": "verified",  # spoofed self-entered value!
            "discoverable": True,
        },
        {
            "public_id": "COACH-BLOCKED",
            "user_id": c_blocked_oid,
            "full_name": "Blocked Coach",
            "sport_ids": ["athletics"],
            "discoverable": True,
        },
        {
            "public_id": "COACH-HIDDEN",
            "user_id": c_hidden_oid,
            "full_name": "Hidden Coach",
            "sport_ids": ["athletics"],
            "discoverable": False,
        },
        {
            "public_id": "COACH-SELF",
            "user_id": viewer_oid,
            "full_name": "Self Coach",
            "sport_ids": ["athletics"],
            "discoverable": True,
        },
    ])

    recruiters.insert_many([
        {
            "public_id": "RECR-1",
            "user_id": r1_oid,
            "full_name": "Neha Verma",
            "organization": "Sports Foundation",
            "sport_ids": ["athletics"],
            "verification_status": "verified",  # spoofed self-entered value!
            "phone": "8888888888",
            "discoverable": True,
        },
        {
            "public_id": "RECR-BLOCKED",
            "user_id": r_blocked_oid,
            "full_name": "Blocked Recruiter",
            "organization": "Blocked Org",
            "sport_ids": ["athletics"],
            "discoverable": True,
        },
    ])

    blocked_pairs.add((viewer_oid, c_blocked_oid))
    blocked_pairs.add((viewer_oid, r_blocked_oid))

    app = FastAPI()
    register_error_handlers(app)
    app.include_router(directory_router.router)
    app.dependency_overrides[get_current_user] = lambda: {"user_id": viewer_oid, "role": "athlete"}
    return TestClient(app), app, {
        "viewer": viewer_oid,
        "c1": c1_oid,
        "c2": c2_oid,
        "r1": r1_oid,
    }


def test_auth_required():
    app = FastAPI()
    register_error_handlers(app)
    app.include_router(directory_router.router)
    c = TestClient(app)
    assert c.get("/v1/coaches").status_code == 401
    assert c.get("/v1/recruiters").status_code == 401


def test_coaches_list_filters_blocked_and_never_leaks_user_id(env):
    client, _, _ = env
    r = client.get("/v1/coaches")
    assert r.status_code == 200
    items = r.json()["data"]
    ids = {i["public_id"] for i in items}
    assert "COACH-1" in ids and "COACH-2" in ids
    assert "COACH-BLOCKED" not in ids
    assert "COACH-HIDDEN" not in ids
    for item in items:
        assert "user_id" not in item
        assert "email" not in item
        assert "phone" not in item
        assert "_id" not in item

    by_id = {i["public_id"]: i for i in items}
    # Server verification source overrides spoofed self-entered status
    assert by_id["COACH-1"]["verification_status"] == "verified"
    assert by_id["COACH-2"]["verification_status"] == "in_review"

    only_verified = client.get("/v1/coaches?verified_only=true").json()["data"]
    assert {i["public_id"] for i in only_verified} == {"COACH-1"}

    filtered = client.get("/v1/coaches?sport_id=football&q=ananya").json()["data"]
    assert [i["public_id"] for i in filtered] == ["COACH-2"]

    assert client.get("/v1/coaches?cursor=not-an-oid").status_code == 422


def test_coach_detail_user_id_and_uniform_404(env):
    client, _, ids = env
    ok = client.get("/v1/coaches/COACH-1")
    assert ok.status_code == 200
    data = ok.json()["data"]
    assert data["can_connect"] is True
    assert data["user_id"] == ids["c1"]
    assert "email" not in data

    # Self profile: can_connect is False -> user_id MUST NOT be returned
    self_r = client.get("/v1/coaches/COACH-SELF")
    assert self_r.status_code == 200
    assert self_r.json()["data"]["can_connect"] is False
    assert "user_id" not in self_r.json()["data"]

    missing = client.get("/v1/coaches/COACH-DOES-NOT-EXIST")
    hidden = client.get("/v1/coaches/COACH-HIDDEN")
    blocked = client.get("/v1/coaches/COACH-BLOCKED")
    assert missing.status_code == hidden.status_code == blocked.status_code == 404
    assert missing.json()["error"]["code"] == hidden.json()["error"]["code"] == blocked.json()["error"]["code"]


def test_recruiters_list_and_detail(env):
    client, _, ids = env
    r = client.get("/v1/recruiters")
    assert r.status_code == 200
    items = r.json()["data"]
    assert [i["public_id"] for i in items] == ["RECR-1"]
    assert "user_id" not in items[0]
    assert "phone" not in items[0]
    # Server source says "revoked", ignoring spoofed "verified"
    assert items[0]["verification_status"] == "revoked"

    detail = client.get("/v1/recruiters/RECR-1")
    assert detail.status_code == 200
    assert detail.json()["data"]["can_connect"] is True
    assert detail.json()["data"]["user_id"] == ids["r1"]
    assert client.get("/v1/recruiters/RECR-BLOCKED").status_code == 404


def test_seed_script_refuses_in_production(monkeypatch):
    from scripts import seed_directory_dev

    monkeypatch.setenv("ENVIRONMENT", "production")
    monkeypatch.setenv("DEV_TOOLS_ENABLED", "true")
    with pytest.raises(SystemExit):
        seed_directory_dev._guard_dev_only()

    monkeypatch.setenv("ENVIRONMENT", "development")
    monkeypatch.delenv("DEV_TOOLS_ENABLED", raising=False)
    with pytest.raises(SystemExit):
        seed_directory_dev._guard_dev_only()
