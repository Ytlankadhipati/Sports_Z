# GET /me/home  (H01 Home)

- METHOD: GET
- ENDPOINT: /v1/me/home
- AUTH: Bearer (Firebase)
- AUTHORIZATION: OWN (athlete only, own data)
- REQUEST: none
- RESPONSE: {data: {profile, performance, upcoming, links, notifications}, meta: {request_id}}
  - Each top-level section may be `null` when its source failed. The screen renders the rest.
  - profile: {display_name, photo_url|null, sportsz_id, verification_status}
  - performance: {total, recent: [{id, sport, metric, value, unit|null, recorded_at, verification_status}]} (max 3)
  - upcoming: [{id, kind: "event"|"opportunity", title, starts_at|null, deadline|null, location|null}] (max 3)
  - links: {active, pending}
  - notifications: {unread}
  - Event items provide starts_at and deadline=null.
  - Opportunity items provide deadline and starts_at=null.
  - profile.verification_status: source account verification status, or null when unavailable.
  - performance[].verification_status: source performance-record verification status, or null when unavailable.
- ERRORS: 401, 500 (envelope: {error:{code,message,details[],request_id}})
- COLLECTION: none (composed; stores nothing)
- OWNER: M2
- DEPENDENCIES: M1 profile/sportsz_id, M5 performance, M3 events/opportunities, M4 coach links, M2 notifications.
  Call owners' services/APIs, never their collections.

> Shape above is PROPOSED by M2 (the source PDF names the endpoint but not the response). Confirm with M1/M3/M4/M5 before merging.

## Status
- **Backend (`home_notifications`):** Owned by M2 on `feature/member2-m2-backend` (not yet implemented in this branch).
- **Flutter client:** `HomeRepository.fetch()` (`/v1/me/home`) and `NotificationsRepository.list()` (`/v1/me/notifications`) catch HTTP `404` and fall back gracefully (live profile/performance composition for Home, empty page for Notifications) so the app never crashes while the M2 backend is missing.
