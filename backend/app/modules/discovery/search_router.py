from typing import Any, Literal

from fastapi import APIRouter, Depends, Query, Request

from app.core.dependencies import get_current_user
from app.core.response import success_response
from app.modules.events import service as events_service
from app.modules.opportunities import service as opp_service

router = APIRouter(prefix="/v1/explore", tags=["M3 - Explore Search"])


def _rid(request: Request) -> str | None:
    return getattr(request.state, "request_id", None)


class SearchProjectionService:
    """E01-E07: safe search projection across events & opportunities."""

    @staticmethod
    def search(
        query: str,
        entity_type: Literal["all", "event", "opportunity"] = "all",
        limit: int = 20,
    ) -> list[dict[str, Any]]:
        needle = query.strip().lower()
        results: list[dict[str, Any]] = []

        if entity_type in ("all", "event"):
            events, _ = events_service.list_events(None, "upcoming", limit, None, "")
            for e in events or []:
                title = (e.get("title") or "").lower()
                loc = (e.get("location") or "").lower()
                if not needle or needle in title or needle in loc:
                    results.append({
                        "id": e.get("public_id"),
                        "type": "event",
                        "title": e.get("title", ""),
                        "subtitle": e.get("location") or e.get("status") or "",
                        "sport_id": e.get("sport_id"),
                    })

        if entity_type in ("all", "opportunity"):
            opps, _ = opp_service.list_opportunities(None, None, "open", limit, None)
            for o in opps or []:
                title = (o.get("title") or "").lower()
                loc = (o.get("location") or "").lower()
                if not needle or needle in title or needle in loc:
                    results.append({
                        "id": o.get("public_id"),
                        "type": "opportunity",
                        "title": o.get("title", ""),
                        "subtitle": o.get("location") or o.get("type") or "",
                        "sport_id": o.get("sport_id"),
                    })

        return results[:limit]


@router.get("/search")
def search_explore(
    request: Request,
    q: str = Query(default="", max_length=100),
    type: Literal["all", "event", "opportunity"] = Query(default="all"),
    limit: int = Query(default=20, ge=1, le=50),
    _current_user: dict = Depends(get_current_user),
):
    return success_response(
        SearchProjectionService.search(q, type, limit),
        request_id=_rid(request),
    )
