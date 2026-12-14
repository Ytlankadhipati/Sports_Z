# SportsZ `TODO` & `TODO(confirm)` Index

Generated during Phase 2 audit. Lists all `TODO` and `TODO(confirm)` markers across `backend/app/`, `client/lib/`, and `docs/api/`.

## Backend (`backend/app/`)
- `backend/app/core/ratelimit.py:4` — `TODO(confirm)` with M2: swap in-memory rate limit store for Redis on multi-instance deployments.
- `backend/app/core/authz/field_registry.py:7` — `TODO(confirm)` in `docs/api/relationships.yaml`: team confirmation of field registry scopes.
- `backend/app/modules/identity/profile_schema.py:177` — `TODO`: `photo_url` / media reserved for M5 media integration.
- `backend/app/modules/identity/auth_router.py:31` — `TODO`: remove legacy `/auth/verify` route after all members migrate.
- `backend/app/modules/identity/auth_router.py:44` — `TODO`: `AuditService.append` (M2) and logout-all-devices (ST03).
- `backend/app/modules/identity/profile_service.py:128` — `TODO`: M5 media module owns cover uploads (`cover_photo_url=None`).
- `backend/app/modules/events/service.py:116` — `TODO(M3)`: `EligibilityService` check (OP03).
- `backend/app/modules/events/service.py:161` — `TODO(M2)`: emit notification on registration confirmed.
- `backend/app/modules/events/service.py:203` — `TODO(M3)`: promote earliest waitlisted registration.
- `backend/app/modules/messaging/service.py:25` — `TODO(M3)`: replace `no_applications` stub with real applications lookup.
- `backend/app/modules/relationships/service.py:30` — `TODO(confirm)`: `GRANT_SCOPES`.
- `backend/app/modules/relationships/router.py:95` — `TODO(confirm)` open item: `POST /connections/{connection_id}/unblock`.
- `backend/app/modules/relationships/router.py:125` — `TODO(confirm)` open item: `POST /coach-links/{link_id}/decline`.
- `backend/app/modules/relationships/router.py:155` — `TODO(confirm)` open item: `POST /access-grants`.
- `backend/app/modules/relationships/repository.py:174` — `TODO(confirm, M5)`: where verification state lives (`users.verification_status`).
- `backend/app/modules/relationships/privacy.py:16` — `TODO(confirm)`: `CONTACT_POLICIES` values.

## Flutter (`client/lib/`)
- `client/lib/features/profile/presentation/screens/my_profile_screen.dart:34` — `TODO(M1-backend)`: map verification field.
- `client/lib/features/profile/presentation/screens/my_profile_screen.dart:52` — `TODO(M5-backend)`: map performance summary API.
- `client/lib/features/profile/presentation/screens/my_profile_screen.dart:65` — `TODO(M5-backend)`: map achievements API.
- `client/lib/features/profile/presentation/screens/my_profile_screen.dart:73` — `TODO(M1-backend)`: map Media Gallery recent-media data.
- `client/lib/features/profile/presentation/screens/my_profile_screen.dart:93,103` — `TODO(M1-backend)`: map media/photo count fields.
- `client/lib/features/profile/presentation/screens/my_profile_screen.dart:111` — `TODO(M3-backend)`: map badges API.
- `client/lib/features/profile/presentation/screens/my_profile_screen.dart:157-170,479,587,809,1015,1037,1127,1175` — `TODO`: wire remaining profile action callbacks (cover/photo upload, overflow menu, badges/verification/performance).

## Contracts (`docs/api/`)
- `docs/api/m1.yaml:6,47,133,175,234` — `TODO(confirm)` items for `full_name` source, 429 limit, I04 photo toggle, `playing_role` mapping.
- `docs/api/relationships.yaml:6,60,98,163,193,254,269,307,372,487,574,575` — `TODO(confirm)` / `TODO(M3)` items for relationship routes, grant scopes, verification source, and applications stub.
