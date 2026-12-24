# SportsZ Role Guards (Client & Server Enforcement)

## Roles
- `athlete`: Athlete user (primary phase-1 role)
- `coach`: Coach user (verified or unverified)
- `recruiter`: Recruiter / Academy user (verified or unverified)
- `admin`: Platform administrator
- `null` (no role selected yet): Authenticated via Firebase, must complete `RoleSelectionScreen`

---

## Route & Endpoint Access Matrix

| Surface / Route | Unauth | `role=null` | `athlete` | `coach` | `recruiter` | `admin` | Enforcement |
|---|---|---|---|---|---|---|---|
| `A01–A06` Auth / `GET /v1/id/{sportsz_id}` | Allow | Allow | Allow | Allow | Allow | Allow | Public / Pre-auth |
| `POST /v1/auth/session`, `POST /v1/auth/select-role`, `GET /v1/me` | 401 | Allow | Allow | Allow | Allow | Allow | `get_current_user` |
| `HomeScreen` (Athlete 4-tab shell), `O01–O12`, `P01–P16`, `I01–I04` | 401 | Redirect `RoleSelectionScreen` | Allow | Redirect `CoachDashboardScreen` (or limited) | Allow (fallback) | Allow | Client `SplashScreen` + Server `get_current_athlete` (`403` if `role != 'athlete'`) |
| `/me/profile/athlete*`, `/me/sportsz-id*`, `/me/performance*`, `/me/achievements*`, `/me/media*`, `/me/documents*`, `/me/verification*` | 401 | 403 | Allow (OWN) | 403 | 403 | 403 | Server `Depends(get_current_athlete)` |
| `/connections*`, `/coach-links*`, `/access-grants*`, `/conversations*` | 401 | 403 / HIDDEN | Allow | Allow | Allow | Read-only (admin) | Server `get_viewer_context` + `authorize()` (`ROLES_WITH_RELATIONSHIPS`) |
| `GET /v1/athletes/{sportsz_id}` (E04) | 401 | 404 (HIDDEN) | Allow (PROJ) | Allow (PROJ) | Allow (PROJ) | Allow (ADMIN) | Server `authorize()` + `project()` |
| `GET /v1/admin/verification`, `POST /v1/admin/verification/{id}/decide` | 401 | 403 | 403 | 403 | 403 | Allow | Server `user.get('role') != 'admin'` -> `403` |
| `/v1/devtools/*` | 404 | 404 | 404 (unless `DEV_TOOLS_ENABLED=true` & `ENV != prod`) | — | — | — | `require_dev_tools` + `X-Dev-Secret` |

---

## How Enforcement Works

1. **Client (`client/lib/features/auth/presentation/screens/splash_screen.dart`):**
   - Verifies Firebase user + email verification, then calls `POST /v1/auth/session`.
   - `role == null` -> `RoleSelectionScreen`.
   - `role == 'athlete'` -> checks profile completeness (`full_name`, `dob`, `gender`, `sports`, `bio`, `physical`, `privacy`, `sportsz_id`) -> `HomeScreen` or `AthleteIdentityScreen`.
   - On any `401` after token-refresh retry (`AuthInterceptor` + `ErrorInterceptor`), `UnauthorizedEvents` routes globally to `SessionExpiredScreen`.
2. **Server (`backend/app/core/dependencies.py` & `backend/app/core/authz/`):**
   - Never trusts client-supplied `user_id` or `role`; resolves identity strictly from verified Firebase ID token.
   - `get_current_athlete` enforces `role == "athlete"` (`403` otherwise).
   - `authorize()` + `project()` enforce ownership, block symmetry (`404` indistinguishable from missing), discoverability, and `field_overrides` server-side before returning any profile fields.
