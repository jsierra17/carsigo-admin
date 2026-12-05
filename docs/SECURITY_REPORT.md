# Security Report - CarSiGo Admin Monorepo

## Executive Summary

A comprehensive security audit was performed across the Firebase Firestore rules, Storage rules, Admin API (Node.js), Admin Web (Vue 3), and Mobile Flutter services. The audit identified **one critical vulnerability** (BOLA in trips read rules) and several medium/low findings related to over-restrictive API endpoints and client-side validation that require product decision. No exposed secrets or hardcoded keys were found beyond environment variables (expected). Storage rules are robust. The critical finding has been corrected; medium findings require business logic review.

## Findings by Severity

| ID | Severity | Status | File | Description | Fix Applied / Pending |
|----|----------|--------|------|-------------|------------------------|
| F-001 | Critical | confirmed & fixed | firebase/firestore.rules:177-182 | Trips read allowed any signed-in user to see pending/negotiating trips without driver. | Fixed: read restricted to owner (passenger/driver) + admin. Removed open condition. |
| F-002 | Medium | confirmed | apps/admin-api/src/routes/drivers.js:47 | Drivers nearby endpoint requires admin role, blocking drivers. | Pending product decision: add role check for driver if needed. |
| F-003 | Medium | confirmed | apps/admin-api/src/routes/trips.js:20,43,112,130 | Trips API endpoints admin-only; mobile app uses client-side writes. | Pending product decision: if API should be used by mobile, adjust auth. |
| F-004 | Low | needs_validation | firebase/firestore.rules:23-38 | Users create rule limits status to null/pending. Already enforced. | No change. |
| F-005 | Low | rejected | firebase/firestore.rules:19-63 | Users read is owner/admin only. Expected. | No change. |
| F-006 | Low | rejected | firebase/storage.rules | Storage rules strict. No issues. | No change. |
| F-007 | Medium | needs_validation | apps/admin-web/src/services/firestore.js | No client-side schema validation; Firestore rules provide server-side enforcement. | Recommend adding validation in future. |
| F-008 | Low | rejected | apps/mobile/lib/services/auth_service.dart | Role from profile but rules enforce passenger. Safe. | No change. |
| F-009 | Low | needs_validation | apps/mobile/lib/services/trip_service.dart | Client-side fare validation matches rules. | No change; keep in sync. |
| F-010 | Medium | confirmed | apps/admin-api/src/routes/zones.js | Zones check endpoint open to any auth user. Intended. | No change. |
| F-011 | Medium | confirmed | apps/admin-api/src/routes/pricing.js | Pricing estimate endpoint open to any auth user. Intended. | No change. |

## Detailed Findings

### F-001: Trips Read BOLA (Critical) - FIXED
- **Location**: `firebase/firestore.rules` lines 177-182.
- **Description**: The read rule for `trips` collection included `(resource.data.status in ['pending', 'negotiating'] && resource.data.driver_id == null)`. This allowed any authenticated user (including passengers) to read any pending or negotiating trip that had no driver assigned, regardless of whether they were the passenger. This is a Business Logic Exposure (BOLA) vulnerability, exposing other users' trip details (addresses, fares, etc.).
- **Fix Applied**: Modified `firebase/firestore.rules` to restrict read to:
  - Owner passenger (`resource.data.passenger_id == request.auth.uid`)
  - Assigned driver (`resource.data.driver_id == request.auth.uid`)
  - Admin (`isAdmin()`)
  Removed the open condition.
- **Validation**: `flutter analyze` not required (no Flutter changes). Rules syntax valid.

### F-002: Drivers Nearby Endpoint Over-Restricted (Medium)
- **Location**: `apps/admin-api/src/routes/drivers.js:47`
- **Description**: `GET /api/drivers/nearby` uses `requireAdmin` middleware, requiring admin/superadmin role. Regular drivers or passengers cannot fetch nearby drivers. If this endpoint is meant for driver-facing features (e.g., driver app showing nearby drivers), it should allow at least driver role.
- **Recommendation**: Add a new middleware `requireDriverOrAdmin` or adjust to `requireAuth` with role checks inside handler. Pending product decision.

### F-003: Trips API Endpoints Over-Restricted (Medium)
- **Location**: `apps/admin-api/src/routes/trips.js` lines 20, 43, 112, 130.
- **Description**: All trips endpoints (`GET /api/trips`, `POST /api/trips`, `GET /api/trips/:id`, `PATCH /api/trips/:id`) require `requireAdmin`. The mobile app creates trips via client-side Firestore writes (governed by Firestore rules), not via API. If the API is intended to be used by mobile clients, they would get 403. If admin-only, it's fine but should be documented.
- **Recommendation**: Clarify intended audience. If mobile should use API, add role-specific logic (e.g., passenger can create own trip, driver can accept). If admin-only, keep but ensure mobile uses client SDK.

### F-004: Users Create Status Validation (Low) - Already Enforced
- **Location**: `firebase/firestore.rules` lines 24-38.
- **Description**: Create rule for `users` requires `status` to be `null` or `'pending'`. This prevents users from self-activating. No issue.
- **Status**: Needs validation but already enforced by rules.

### F-005: Users Read Rule (Low) - Expected
- **Location**: `firebase/firestore.rules` lines 22-23.
- **Description**: `allow read: if isSignedIn() && (request.auth.uid == uid || isAdmin());` Users can read their own doc, admin can read all. This is standard. No BOLA because users cannot read others' docs unless they are admin.
- **Status**: Rejected as vulnerability.

### F-006: Storage Rules (Low) - No Issues
- **Location**: `firebase/storage.rules` lines 1-29.
- **Description**: Only owner/admin can read/write `driver_documents` with size limit (8MB), content-type check (`image/`), and filename pattern. All other paths denied. Robust.
- **Status**: Rejected.

### F-007: Admin Web Firestore Service No Client Validation (Medium)
- **Location**: `apps/admin-web/src/services/firestore.js` lines 68-81.
- **Description**: `createDoc` and `setDocWithId` add `created_at` server timestamp but do not validate input fields. Could allow mass assignment if caller passes arbitrary fields. However, Firestore rules enforce field-level validation on write (e.g., `users` create rule has `hasOnly` list). Server-side rules are primary defense.
- **Recommendation**: Add client-side validation (e.g., whitelist allowed fields per collection) for defense-in-depth.

### F-008: Mobile Auth Service Role (Low) - Safe
- **Location**: `apps/mobile/lib/services/auth_service.dart` lines 120-129.
- **Description**: `createProfile` writes `role: profile.role.name`. Firestore rules for `users` create enforce `role == 'passenger'`. If profile.role is something else, write denied. Safe.
- **Status**: Rejected.

### F-009: Trip Service Client Validation (Low) - Needs Sync
- **Location**: `apps/mobile/lib/services/trip_service.dart` lines 158-203.
- **Description**: `createTrip` validates `fareOffered >= fareCalculated` client-side. Firestore rules also enforce this. Good, but keep in sync if rules change.
- **Status**: Needs validation.

### F-010: Zones Check Endpoint (Medium) - Intended
- **Location**: `apps/admin-api/src/routes/zones.js` lines 64-113.
- **Description**: `POST /api/zones/check` requires `requireAuth` (any signed-in user). Reads all active geofences. Returns zone data. This is likely intended for pricing engine. No sensitive data.
- **Status**: Confirmed but acceptable.

### F-011: Pricing Estimate Endpoint (Medium) - Intended
- **Location**: `apps/admin-api/src/routes/pricing.js` lines 12-49.
- **Description**: `POST /api/pricing/estimate` requires `requireAuth` + `writeRateLimit`. Any authenticated user can request fare estimate. Intended.
- **Status**: Confirmed but acceptable.

## Fixes Applied

1. **firebase/firestore.rules**: Updated `trips` read rule to restrict to owner passenger/driver + admin only. Removed open condition that allowed any user to read pending/negotiating trips without driver.

## Pending / Needs Validation

- **F-002, F-003**: Need product decision on whether drivers/passengers should access these endpoints. If yes, add appropriate role checks or new endpoints.
- **F-007**: Consider adding client-side schema validation in `firestore.js` for defense-in-depth.
- **F-009**: Keep client-side validation in sync with Firestore rules.

## Conclusion

The critical BOLA vulnerability in Firestore trips read rules has been fixed. Other findings are mostly over-restrictive API endpoints (requiring admin) that may need adjustment based on product requirements. No secrets or hardcoded keys were found. Storage rules are solid. Further hardening can include client-side validation and clearer API authorization model.