from typing import Any, Callable

from app.modules.discovery import directory_repository as repo
from app.modules.discovery.directory_schemas import normalize_verification_status


def _default_is_blocked(viewer_id: str, target_id: str | None) -> bool:
    if not target_id or not viewer_id:
        return False
    try:
        from app.modules.relationships.container import get_container

        return bool(get_container().resolver.is_blocked(viewer_id, target_id))
    except Exception:
        return False


def _verification_from_server(user_id: str | None) -> str:
    """NEVER trust self-entered verification_status from profile docs."""
    raw = repo.lookup_user_verification_status(user_id)
    return normalize_verification_status(raw)


def _matches_query(doc: dict[str, Any], q: str | None) -> bool:
    if not q or not q.strip():
        return True
    needle = q.strip().lower()
    haystack = " ".join([
        str(doc.get("full_name") or ""),
        str(doc.get("organization") or ""),
        str(doc.get("title") or ""),
        str(doc.get("city") or ""),
        " ".join(doc.get("sport_ids") or []),
    ]).lower()
    return needle in haystack


def _project_coach_summary(doc: dict[str, Any], status: str) -> dict[str, Any]:
    # Explicitly exclude email, phone, firebase_uid, _id, and user_id from lists.
    return {
        "public_id": doc["public_id"],
        "full_name": doc.get("full_name") or "",
        "photo_url": doc.get("photo_url"),
        "sport_ids": list(doc.get("sport_ids") or []),
        "city": doc.get("city"),
        "region": doc.get("region"),
        "organization": doc.get("organization"),
        "title": doc.get("title"),
        "verification_status": status,
    }


def _project_coach_detail(
    doc: dict[str, Any],
    status: str,
    *,
    viewer_id: str,
    can_connect: bool,
) -> dict[str, Any]:
    data = _project_coach_summary(doc, status)
    data.update({
        "bio": doc.get("bio"),
        "experience_years": doc.get("experience_years"),
        "certifications": list(doc.get("certifications") or []),
        "can_connect": can_connect,
    })
    # Return user_id ONLY on detail and ONLY when can_connect is True.
    if can_connect and doc.get("user_id") and doc.get("user_id") != viewer_id:
        data["user_id"] = doc["user_id"]
    return data


def _project_recruiter_summary(doc: dict[str, Any], status: str) -> dict[str, Any]:
    # Explicitly exclude email, phone, firebase_uid, _id, and user_id from lists.
    return {
        "public_id": doc["public_id"],
        "full_name": doc.get("full_name") or "",
        "photo_url": doc.get("photo_url"),
        "organization": doc.get("organization"),
        "title": doc.get("title"),
        "sport_ids": list(doc.get("sport_ids") or []),
        "city": doc.get("city"),
        "region": doc.get("region"),
        "verification_status": status,
    }


def _project_recruiter_detail(
    doc: dict[str, Any],
    status: str,
    *,
    viewer_id: str,
    can_connect: bool,
) -> dict[str, Any]:
    data = _project_recruiter_summary(doc, status)
    data.update({
        "bio": doc.get("bio"),
        "active_roles": list(doc.get("active_roles") or []),
        "can_connect": can_connect,
    })
    # Return user_id ONLY on detail and ONLY when can_connect is True.
    if can_connect and doc.get("user_id") and doc.get("user_id") != viewer_id:
        data["user_id"] = doc["user_id"]
    return data


def list_coaches(
    viewer_id: str,
    *,
    q: str | None = None,
    sport_id: str | None = None,
    city: str | None = None,
    verified_only: bool = False,
    limit: int = 20,
    cursor: str | None = None,
    is_blocked: Callable[[str, str | None], bool] | None = None,
) -> tuple[list[dict[str, Any]], str | None]:
    blocker = is_blocked or _default_is_blocked
    docs, next_cursor = repo.list_directory_docs(
        repo.coach_profiles_collection,
        sport_id=sport_id,
        city=city,
        limit=limit,
        cursor=cursor,
    )
    items: list[dict[str, Any]] = []
    for doc in docs:
        target_uid = doc.get("user_id")
        if target_uid and blocker(viewer_id, target_uid):
            continue
        if not _matches_query(doc, q):
            continue
        status = _verification_from_server(target_uid)
        if verified_only and status != "verified":
            continue
        items.append(_project_coach_summary(doc, status))
    return items, next_cursor


def get_coach(
    viewer_id: str,
    public_id: str,
    *,
    is_blocked: Callable[[str, str | None], bool] | None = None,
) -> dict[str, Any] | None:
    blocker = is_blocked or _default_is_blocked
    doc = repo.get_by_public_id(repo.coach_profiles_collection, public_id)
    if not doc:
        return None
    target_uid = doc.get("user_id")
    if target_uid and blocker(viewer_id, target_uid):
        return None
    status = _verification_from_server(target_uid)
    can_connect = bool(target_uid and target_uid != viewer_id)
    return _project_coach_detail(
        doc, status, viewer_id=viewer_id, can_connect=can_connect
    )


def list_recruiters(
    viewer_id: str,
    *,
    q: str | None = None,
    sport_id: str | None = None,
    organization: str | None = None,
    verified_only: bool = False,
    limit: int = 20,
    cursor: str | None = None,
    is_blocked: Callable[[str, str | None], bool] | None = None,
) -> tuple[list[dict[str, Any]], str | None]:
    blocker = is_blocked or _default_is_blocked
    docs, next_cursor = repo.list_directory_docs(
        repo.recruiter_profiles_collection,
        sport_id=sport_id,
        organization=organization,
        limit=limit,
        cursor=cursor,
    )
    items: list[dict[str, Any]] = []
    for doc in docs:
        target_uid = doc.get("user_id")
        if target_uid and blocker(viewer_id, target_uid):
            continue
        if not _matches_query(doc, q):
            continue
        status = _verification_from_server(target_uid)
        if verified_only and status != "verified":
            continue
        items.append(_project_recruiter_summary(doc, status))
    return items, next_cursor


def get_recruiter(
    viewer_id: str,
    public_id: str,
    *,
    is_blocked: Callable[[str, str | None], bool] | None = None,
) -> dict[str, Any] | None:
    blocker = is_blocked or _default_is_blocked
    doc = repo.get_by_public_id(repo.recruiter_profiles_collection, public_id)
    if not doc:
        return None
    target_uid = doc.get("user_id")
    if target_uid and blocker(viewer_id, target_uid):
        return None
    status = _verification_from_server(target_uid)
    can_connect = bool(target_uid and target_uid != viewer_id)
    return _project_recruiter_detail(
        doc, status, viewer_id=viewer_id, can_connect=can_connect
    )
