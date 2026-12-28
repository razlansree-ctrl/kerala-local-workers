# Mobile app (Flutter, Android first) — free plan

**Stage 0 status: empty.** App code starts in Stage 1. No APK exists yet.

The app uses Flutter (Dart) with Firebase **Spark** services only: Google sign-in, Cloud Firestore, and FCM is not used yet. There are no Cloud Functions, no Cloud Storage, no Google Maps, and no phone OTP.

| Need | Package / service | Cost |
|------|-------------------|------|
| Google sign-in | `firebase_auth` + `google_sign_in` | Free on Spark |
| Database | `cloud_firestore` | Free within daily limits |
| Location | `geolocator` | Free (phone GPS) |
| Map | `flutter_map` + `latlong2` with OpenStreetMap tiles | Free, low-volume use only |
| State, storage, text | `flutter_riverpod`, `shared_preferences`, `intl` | Free |
| Build | GitHub Actions + test keystore | Free on public repo |

Removed from the old list: `firebase_storage`, `cloud_functions`, `firebase_messaging`, `google_maps_flutter`, `image_picker`, `image`, `geofire_common` (optional later).

## How the app connects to Firebase (no computer needed)

1. The GitHub Actions workflow reads the `GOOGLE_SERVICES_JSON` secret and writes `app/android/app/google-services.json`.
2. The workflow builds the APK with the test key `app/android/klw-ci-test.p12` (alias `klw-ci`, store/key password `klw-ci-test`).
3. Firebase must have the package name `in.keralalocalworkers.app` and the matching SHA-1 (see [../docs/phone-only-setup.md](../docs/phone-only-setup.md)).
4. No `firebase_options.dart` is needed for Android-only builds; `Firebase.initializeApp()` reads `google-services.json`.

## SHA-1 of the test signing key

```
SHA-1:   0E:1B:2D:B7:95:3C:38:1E:21:1F:D7:79:48:81:6C:9D:7D:7D:32:48
SHA-256: 7C:74:ED:94:79:3F:D5:88:BB:68:AC:7A:95:DE:D4:E6:AD:11:AC:DE:68:C4:58:4E:4F:BB:3C:45:C6:3D:C1:BF
```

This is a public test key. Use it only for test APKs. A real upload key is needed only for a Play Store release, which is not part of this plan.

## Stage 1 code plan

- `main.dart`: Firebase init, language choice (Malayalam / English), auth gate.
- `AuthGate`: Google sign-in button; on first sign-in choose **Customer** or **Worker**; create `users/{uid}` with `serverTimestamp()`.
- Customer tabs: **Home**, **Search**, **Post Job**, **My Jobs**, **Profile**.
- Worker tabs: **Dashboard**, **Job Feed**, **My Jobs**, **Profile**.
- Worker onboarding: profile form writes `workers/{uid}` (status `pending`, coarse point) and `workerPrivate/{uid}` (exact point, phone) in one batch.
- Pending screen: a worker waits for admin approval; a live listener on their own `workers/{uid}` updates the status.
- Simple, large text; all labels in Malayalam and English.

## How writes work without Cloud Functions

All logic is in the app and `firestore.rules`. Use batches for connected writes:

| Action | Batch writes |
|--------|--------------|
| Worker sign-up | `workers/{uid}` + `workerPrivate/{uid}` |
| Post a job | `jobRequests/{jobId}` + `jobPrivate/{jobId}` + a notification for each nearby matched worker (optional, in chunks) |
| Respond to a job | `jobResponses/{jobId}_{uid}`, then notify the customer |
| Choose a worker | update `jobRequests/{jobId}` (`status: assigned`, `chosenWorkerId`) + notify chosen worker + a "job filled" notification to other responders (optional) |
| Complete a job | update `jobRequests/{jobId}` (`status: completed`, `completedAt`) + notify the customer |
| Review | `reviews/{jobId}` + notify the worker |
| Enquiry | `enquiries/{id}` + notify the worker |

The UI must use the exact field names and document ids in [../docs/data-model.md](../docs/data-model.md) and [../firestore.rules](../firestore.rules). Deterministic response ids and `serverTimestamp()` are required by the rules.

## Search and distance

1. Ask for location permission (or let the customer pick a district/locality manually).
2. Query `workers` with `status == 'approved'`, `professionId == <chosen>`, `availability == 'available'`, limit 100. No `orderBy` on other fields, so no composite index is needed.
3. Compute distance from the customer's point to each worker's **coarse** `publicGeoPoint` (Haversine). Filter by radius: 5, 10, 20, 30, 50 km. Sort nearest first.
4. Hide workers in the customer's `blocks` list and workers whose `users.blocked == true` when available. Blocked users cannot write anyway.
5. Worker public point = round exact latitude/longitude to 2 decimal places (about 1.1 km) and build a 5-character geohash. Never put the exact point in `workers/{uid}`.
6. Show **area name + approximate distance** only. Never render `workerPrivate` fields.

## OpenStreetMap rules

- Tile URL: `https://tile.openstreetmap.org/{z}/{x}/{y}.png`.
- In `TileLayer`, set `userAgentPackageName: 'in.keralalocalworkers.app'`.
- Show credit on the map: `© OpenStreetMap contributors` (use `RichAttributionWidget`).
- Keep a tile cache; do not bulk-download tiles or preload large areas.
- OpenStreetMap's public tile servers are run by donations and are not a commercial service. Heavy use can be blocked. If the pilot grows, switch to another tile provider or self-host.
- No map key, no Google Maps SDK, no billing.
- Policy: <https://operations.osmfoundation.org/policies/tiles/>

## Notifications (no push)

- Save notifications in `notifications` with `userId` = recipient, `fromUserId` = actor, `type`, `relatedId`, `read: false`, `createdAt: serverTimestamp()`.
- Show them in an in-app inbox and as a badge. Do **not** claim closed-app push.
- Do not add `firebase_messaging` until a server is available to send messages.

## Daily limits (app-side)

Suggested pilot limits:

- 5 job requests per customer per day.
- 10 enquiries per customer per day.
- 20 notifications sent per user per day.

Count them from the user's own job/enquiry/notification documents for today. These limits are not enforced by rules (rules cannot count documents), so they stop normal overuse only.

## Profile photos (off at first)

Show initials in a coloured circle. `photoUrl` stays empty. `workPhotoUrls` stays empty. Add photo upload only if you later accept Blaze (Storage in `us-central1` gets 5 GB free then) or another free image host.

## GitHub Actions workflow (added in Stage 1)

`.github/workflows/android-apk.yml`:

1. Checkout; set up Java 17 and Flutter stable.
2. Write `google-services.json` from the `GOOGLE_SERVICES_JSON` secret.
3. Write Android signing config that uses `app/android/klw-ci-test.p12`.
4. `flutter pub get`, then `flutter build apk --release`.
5. Upload `klw-android.apk` to Release `apk-latest` with the workflow token.

The public download link is:

```
https://github.com/<owner>/<repo>/releases/download/apk-latest/klw-android.apk
```
