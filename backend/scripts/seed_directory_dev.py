"""DEV-ONLY seed script for clearly fake E05/E06 coach and recruiter profiles.

Refuses to run in production or when DEV_TOOLS_ENABLED != "true".
Usage (from backend/):
    ENVIRONMENT=development DEV_TOOLS_ENABLED=true .venv/bin/python scripts/seed_directory_dev.py
"""

from __future__ import annotations

import os
import sys


def _guard_dev_only() -> None:
    env = os.getenv("ENVIRONMENT", os.getenv("ENV", "production")).lower()
    if env in ("production", "prod"):
        raise SystemExit("Refusing to run dev seed script in production.")
    if os.getenv("DEV_TOOLS_ENABLED", "").lower() != "true":
        raise SystemExit("Refusing to run dev seed script without DEV_TOOLS_ENABLED=true.")


def seed() -> None:
    _guard_dev_only()
    from app.core.database import users_collection
    from app.modules.discovery.directory_repository import (
        coach_profiles_collection,
        ensure_directory_indexes,
        recruiter_profiles_collection,
    )

    ensure_directory_indexes()

    fake_users = [
        {
            "firebase_uid": "dev-fake-coach-1",
            "email": "fake-coach-1@example.invalid",
            "role": "coach",
            "verification_status": "verified",
        },
        {
            "firebase_uid": "dev-fake-coach-2",
            "email": "fake-coach-2@example.invalid",
            "role": "coach",
            "verification_status": "in_review",
        },
        {
            "firebase_uid": "dev-fake-recruiter-1",
            "email": "fake-recruiter-1@example.invalid",
            "role": "recruiter",
            "verification_status": "verified",
        },
        {
            "firebase_uid": "dev-fake-recruiter-2",
            "email": "fake-recruiter-2@example.invalid",
            "role": "recruiter",
            "verification_status": "pending",
        },
    ]

    user_ids: dict[str, str] = {}
    for u in fake_users:
        users_collection.update_one(
            {"firebase_uid": u["firebase_uid"]},
            {"$set": u},
            upsert=True,
        )
        doc = users_collection.find_one({"firebase_uid": u["firebase_uid"]})
        user_ids[u["firebase_uid"]] = str(doc["_id"])

    coaches = [
        {
            "public_id": "COACH-DEV-0001",
            "user_id": user_ids["dev-fake-coach-1"],
            "full_name": "DEV FAKE — Vikram Rao",
            "photo_url": None,
            "sport_ids": ["athletics"],
            "city": "Lucknow",
            "region": "UP",
            "organization": "Fake State Athletics Academy",
            "title": "Sprint Coach (Fake)",
            "bio": "Clearly fake development seed profile for E05 testing.",
            "experience_years": 8,
            "certifications": ["NIS Diploma (Sample)"],
            "discoverable": True,
        },
        {
            "public_id": "COACH-DEV-0002",
            "user_id": user_ids["dev-fake-coach-2"],
            "full_name": "DEV FAKE — Ananya Sen",
            "photo_url": None,
            "sport_ids": ["football"],
            "city": "Kolkata",
            "region": "WB",
            "organization": "Fake Youth FC",
            "title": "Youth Coach (Fake)",
            "bio": "Clearly fake development seed profile in review.",
            "experience_years": 4,
            "certifications": ["AIFF D License (Sample)"],
            "discoverable": True,
        },
    ]

    recruiters = [
        {
            "public_id": "RECR-DEV-0001",
            "user_id": user_ids["dev-fake-recruiter-1"],
            "full_name": "DEV FAKE — Neha Verma",
            "photo_url": None,
            "organization": "Fake National Sports Foundation",
            "title": "Talent Scout (Fake)",
            "sport_ids": ["athletics", "football"],
            "city": "Delhi",
            "region": "Delhi",
            "bio": "Clearly fake development seed recruiter profile for E06 testing.",
            "active_roles": ["U19 Athletics Scholarship (Fake)"],
            "discoverable": True,
        },
        {
            "public_id": "RECR-DEV-0002",
            "user_id": user_ids["dev-fake-recruiter-2"],
            "full_name": "DEV FAKE — Rohan Nair",
            "photo_url": None,
            "organization": "Fake Pro Club",
            "title": "Junior Recruiter (Fake)",
            "sport_ids": ["cricket"],
            "city": "Mumbai",
            "region": "MH",
            "bio": "Clearly fake unverified recruiter seed profile.",
            "active_roles": ["Trial Intake (Fake)"],
            "discoverable": True,
        },
    ]

    for c in coaches:
        coach_profiles_collection.update_one(
            {"public_id": c["public_id"]},
            {"$set": c},
            upsert=True,
        )
    for r in recruiters:
        recruiter_profiles_collection.update_one(
            {"public_id": r["public_id"]},
            {"$set": r},
            upsert=True,
        )

    print(f"Seeded {len(coaches)} fake coaches and {len(recruiters)} fake recruiters.")


if __name__ == "__main__":
    seed()
    sys.exit(0)
