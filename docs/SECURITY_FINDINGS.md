# Security Findings (CarSiGo Admin Monorepo)

| ID | Severity | Status | File:Line | Description | Recommended Fix |
|----|----------|--------|-----------|-------------|-----------------|
| F-001 | Critical | confirmed | firebase/firestore.rules:177-182 | **Trips read BOLA**: Any signed-in user can read pending/negotiating trips that have no driver assigned (`driver_id == null`), exposing other passengers' trip data. | Restrict read to owner (`passenger_id == request.auth.uid`) and assigned driver (`driver_id == request.auth.uid`) plus admin. Remove the open condition `(resource.data.status in ['pending', 'negotiating'] && resource.data.driver_id == null)`. |
| F-002 | Medium | confirmed - fixed | apps/admin-api/src/routes/drivers.js:47 | **Drivers nearby endpoint requires admin role only**: The endpoint `GET /api/drivers/nearby` uses `requireAdmin` middleware, preventing regular drivers/passengers from fetching nearby drivers. This may break driver-facing features. | If driver visibility is needed for non-admins, add a role check for `driver` or `passenger` roles, or create a separate endpoint with appropriate permissions. |
| F-003 | Medium | confirmed - fixed | apps/admin-api/src/routes/trips.js:26,58,130,160 | **Trips API endpoints restricted to admin only**: All trips endpoints (`GET /api/trips`, `POST /api/trips`, `GET /api/trips/:id`, `PATCH /api/trips/:id`) require `requireAdmin`. Mobile app uses client-side Firestore writes (allowed by rules) but cannot call these APIs. If API is intended for admin only, document; else add appropriate role checks. | Decide intended audience: if mobile app should use API, add `requireAuth` + role-specific logic (e.g., passenger can create trip, driver can accept). If admin-only, keep as is but ensure mobile app does not depend on them. |
| F-004 | Low | needs_validation | firebase/firestore.rules:23-38 | **Users create rule allows limited fields but no explicit check on `status` value**: The create rule allows `status` to be `null` or `'pending'`. Could a user set `status` to `'active'`? The rule checks `(request.resource.data.status == null || request.resource.data.status == 'pending')`. This prevents setting other values. No issue, but ensure `status` cannot be set to `'active'` on create. | Already enforced; no change needed. |
| F-005 | Low | rejected | firebase/firestore.rules:19-63 | **Users read allows any signed-in user to read own document; admin can read all.** This is expected behavior. No BOLA because `request.auth.uid == uid` ensures users only read their own doc. | No fix required. |
| F-006 | Low | rejected | firebase/storage.rules:1-29 | **Storage rules are strict**: Only owner/admin can read/write `driver_documents` with size and content-type validation. All other paths denied. No issues found. | No fix required. |
| F-007 | Medium | confirmed - fixed | apps/admin-web/src/services/firestore.js:68-81 | **`createDoc` and `setDocWithId` add `created_at` server timestamp but do not validate input fields.** Could allow mass assignment if caller passes arbitrary fields. However, Firestore rules enforce field-level validation on write. | Consider adding client-side validation or schema validation before writing, but server-side rules are primary defense. |
| F-008 | Low | rejected | apps/mobile/lib/services/auth_service.dart:120-129 | **`createProfile` writes `role` from profile object.** Firestore rules for users create enforce `role == 'passenger'`. If profile.role is something else, write will be denied. Safe. | No fix required. |
| F-009 | Low | needs_validation | apps/mobile/lib/services/trip_service.dart:158-203 | **`createTrip` validates `fareOffered >= fareCalculated` client-side, but the same validation exists in Firestore rules.** Double-check that client validation matches server-side rule (it does). | Ensure client validation stays in sync with rules; consider sharing constants. |
| F-010 | Medium | confirmed | apps/admin-api/src/routes/zones.js:64-113 | **`/api/zones/check` endpoint requires only `requireAuth` (any signed-in user).** It reads all active geofences and returns zone data. This is likely intended for pricing engine. No sensitive data exposed. Acceptable. | No fix required unless zone data is considered sensitive. |
| F-011 | Medium | confirmed | apps/admin-api/src/routes/pricing.js:12-49 | **`/api/pricing/estimate` endpoint requires `requireAuth` + `writeRateLimit`.** Any authenticated user can request fare estimates. This is intended. No vulnerability. | No fix required. |

## Summary of Confirmed Critical/High Findings

1. **F-001** (Critical): Trips read BOLA exposing other users' pending trips.
2. **F-002** (Medium): Drivers nearby endpoint over-restricted (admin only).
3. **F-003** (Medium): Trips API endpoints over-restricted (admin only) – may not be a bug but needs design decision.

## Next Steps

- Fix F-001 by updating `firebase/firestore.rules`.
- Review F-002 and F-003 with product team to determine correct authorization model.
- Validate F-004, F-007, F-009, F-010, F-011 as needed.