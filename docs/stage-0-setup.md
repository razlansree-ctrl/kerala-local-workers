# Stage 0 — Project setup (Rs 0, phone-only plan)

Last updated: 28 December 2026.

This is the revised Stage 0 runbook. It uses only free services. No card, no Blaze plan, no computer, no Cloud Functions.

**Status:** the free-plan scaffold is ready and tested here: rules, seed data, validator, test signing key, docs. Nothing is deployed yet. I have no Firebase project, no GitHub repo, and no `google-services.json` from you. **There is no APK link yet.** The APK build starts in Stage 1.

**Start here:** [phone-only-setup.md](phone-only-setup.md) gives the exact steps to do on your phone.

---

## 1. What changed and why

| Your request | Decision in this plan |
|--------------|-----------------------|
| Use only free services; no card, no Blaze | Firebase **Spark** plan only. No card is entered, so no bill is possible. |
| Build the APK in the cloud or GitHub Actions; give a phone link | **GitHub Actions** builds the APK on a free runner. It is attached to a GitHub Release for a public download link. This workspace has no Flutter or Android SDK. |
| Replace phone OTP with Google sign-in | **Google sign-in** for workers, customers and admin. Phone OTP is removed. It can come back later on Blaze. |
| Replace Google Maps with OpenStreetMap | **OpenStreetMap tiles** in `flutter_map`. No map key and no billing. |
| No Cloud Functions; logic in app + rules | No `functions/` folder. `firestore.rules` is the gatekeeper. The app does the rest. |
| Storage in `us-central1` to stay in the free tier | **Storage is not enabled.** Firebase Cloud Storage needs Blaze and a card. A Spark project gets 402/403 errors. The `us-central1` free quota (5 GB stored, 100 GB/month download) only exists after Blaze is on. |
| Admin dashboard in the phone browser at a free web address | **GitHub Pages** at `https://<github-username>.github.io/<repo>/`. |
| No Play Store yet; give the APK file | The APK is a GitHub Release asset. Sideload it on the phone. No Play Console account. |

### What the no-server design removes

| Feature in the first brief | Status now | Reason |
|----------------------------|-------------|--------|
| Closed-app FCM push | **Not in the free pilot** | Sending a push to another phone needs a trusted server. Notifications are saved in Firestore and shown inside the app. |
| Profile photo and work photo upload | **Off at first** | Needs Cloud Storage (Blaze). Avatars use initials. |
| Server-enforced daily limits | **App-side limits only** | Rules cannot count documents. A modified app could bypass the limits. Fine for a small pilot. |
| Admin custom claim + email/password | **Google sign-in + `admins/{uid}` document** | No service account or admin script is needed. Only the Gmail set in `adminEmail()` in the rules (`razlansree@gmail.com`) can claim the first admin. A stranger cannot claim admin. |
| Server-side rating average | **Computed in the app from reviews** | One review per completed job is enforced by rules. |
| Server-side worker search | **App query + client distance** | Workers expose a coarse area point (about 1 km), never the exact GPS point. |

---

## 2. Settings to use

| Setting | Value | Where |
|---------|-------|-------|
| Firebase plan | **Spark** (no card) | Firebase console → Usage and billing |
| Firebase project ID | e.g. `klw-app` (must be unique) | Firebase console |
| Firestore location | `asia-south1` (Mumbai), Standard edition, production mode | Firestore → Create database |
| Firestore rules | `firestore.rules` (paste in console → Rules → Publish) | Firebase console |
| Firestore indexes | None for the pilot (`firestore.indexes.json` is empty) | — |
| Auth provider | **Google** only | Authentication → Sign-in method |
| Auth authorized domain | `<github-username>.github.io` | Authentication → Settings → Authorized domains |
| Admin role | Document `admins/{uid}`. Only the Gmail in `adminEmail()` in the rules (`razlansree@gmail.com`) can claim the first admin. Edit that line and publish to change it. | `firestore.rules` |
| Storage | **Not enabled** | — |
| Cloud Functions | **None** | — |
| Android package | `in.keralalocalworkers.app` | Firebase console + Flutter app |
| Android signing | Public test key `app/android/klw-ci-test.p12` (alias `klw-ci`, store/key password `klw-ci-test`) | GitHub Actions APK build |
| Android SHA-1 | `0E:1B:2D:B7:95:3C:38:1E:21:1F:D7:79:48:81:6C:9D:7D:7D:32:48` | Firebase console → Android app → Add fingerprint |
| Android SHA-256 | `7C:74:ED:94:79:3F:D5:88:BB:68:AC:7A:95:DE:D4:E6:AD:11:AC:DE:68:C4:58:4E:4F:BB:3C:45:C6:3D:C1:BF` | Optional in Firebase console |
| Admin web app | `KLW Admin`; config is pasted into the dashboard on first open | Firebase console |
| Admin hosting | GitHub Pages, source = GitHub Actions | GitHub repo → Settings → Pages |
| APK build | GitHub Actions, upload to Release `apk-latest` | `.github/workflows/android-apk.yml` (added in Stage 1) |
| App Check | Later, when the pilot grows | Not available for this free setup yet |

The test key is public on purpose. It lets every CI build have the same SHA-1, so Google sign-in works. **Never use it for a Play Store release.** A real upload key can replace it later.

---

## 3. Keys and secrets

See [keys-and-secrets.md](keys-and-secrets.md).

Short version:

- **Keep private:** your Google and GitHub account passwords, the GitHub token (if you use one), and the `GOOGLE_SERVICES_JSON` GitHub secret.
- **Not secret:** the Firebase web config, `google-services.json` contents (but do not commit it), the test signing key and its SHA-1.
- **No longer needed:** service-account JSON, `FIREBASE_SERVICE_ACCOUNT`, `GOOGLE_APPLICATION_CREDENTIALS`, Google Maps API key, FCM server key, Firebase Storage bucket.

---

## 4. What is ready in this repo

| Path | Status |
|------|--------|
| `firestore.rules` | Rewritten for the no-server design. Tested on the local emulator. |
| `firestore.indexes.json` | Empty on purpose. Pilot queries use automatic indexes only. |
| `firebase.json` | Firestore only; no Functions, no Storage. |
| `data/categories.json`, `data/districts.json`, `data/localities.json` | 15 professions, 14 districts, 119 localities. Real reference data, not sample data. |
| `scripts/seed/validate.mjs` | Checks the seed data and config. No account needed. |
| `tests/firestore.rules.test.mjs` | 9 rules tests: admin claim (Gmail lock), worker privacy, job flow, responses, review, enquiry, notification, complaint, block. |
| `app/android/klw-ci-test.p12` | Test signing key for GitHub Actions. |
| `app/README.md` | New app stack and Stage 1 plan. App code starts in Stage 1. |
| `admin/README.md` | GitHub Pages dashboard plan. Code starts in Stage 5. |
| `docs/phone-only-setup.md` | Exact phone steps. |
| `docs/data-model.md` | Collections, access, privacy and limits. |

Removed: `functions/`, `storage.rules`, service-account scripts (`seed.mjs`, `manage-admin.mjs`, `deploy.mjs`).

Seed data notes:

- Locality points are approximate town centres, good enough for pilot distance search.
- Workers store a **coarse area point** (about 1 km) in their public profile, not their exact GPS point.
- The admin dashboard will load the starter data into Firestore with an admin write. No script or service account is needed.

---

## 5. Checks already run here

| Check | Result |
|-------|--------|
| `npm run validate:data` | Pass: 15 categories, 14 districts, 119 localities, 0 composite indexes needed. |
| `npm run test:rules` | Pass: 9/9 tests on the Firestore emulator. Includes negative cases (wrong user, hidden fields, self-approval, wrong-Gmail admin claim, duplicate review). |
| Test keystore | Opens with `keytool` as PKCS12; SHA-1 matches the value above. |
| Flutter / APK build | **Not checked.** This workspace has no Flutter or Android SDK. The first real build is the Stage 1 GitHub Actions run. |
| Real Firebase project | **Not checked.** No project exists yet. |
| Phone install and Google sign-in | **Not checked.** Needs your phone and project. |

---

## 6. Manual checks after your phone steps

- [ ] Firebase project is on **Spark** with no payment method.
- [ ] Google provider is enabled; Phone and Email/Password are off.
- [ ] Firestore is in `asia-south1`.
- [ ] Storage is not enabled.
- [ ] `firestore.rules` is published without errors.
- [ ] Android app `in.keralalocalworkers.app` has the test SHA-1; `google-services.json` is downloaded after adding it.
- [ ] Web app `KLW Admin` is registered; `<github-username>.github.io` is an authorized domain.
- [ ] GitHub repo is public; `GOOGLE_SERVICES_JSON` secret is added.
- [ ] Code is pushed; the APK workflow is green; Release `apk-latest` has `klw-android.apk`.
- [ ] APK installs on the phone; Google sign-in works.
- [ ] Admin dashboard opens on GitHub Pages; only `razlansree@gmail.com` can claim admin; starter data loads (15 categories, 14 districts, 119 localities).
- [ ] A test worker can register and an admin can approve it.

---

## Costs and sources

Checked 27 December 2026. All amounts are in USD; the rupee cost is **₹0** because no paid service is enabled and no card is added.

| Service | Plan | Cost | Free limit | Source |
|---------|------|------|------------|--------|
| Firebase Spark | No card | $0 | Hard caps; no bill possible | [Firebase pricing](https://firebase.google.com/pricing), [Pricing plans](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans) |
| Firestore | Spark | $0 | 50,000 reads + 20,000 writes + 20,000 deletes per day; 1 GiB stored; 10 GiB/month outbound | [Firestore quotas](https://firebase.google.com/docs/firestore/quotas), [Firebase pricing](https://firebase.google.com/pricing) |
| Google sign-in | Spark | $0 | Free for social sign-in; Phone OTP is not on Spark | [Firebase pricing plans](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans) |
| Cloud Storage | **Not used** | $0 | Needs Blaze + card. `us-central1` free quota applies only on Blaze | [Storage billing FAQ](https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024), [Firebase pricing](https://firebase.google.com/pricing) |
| Cloud Functions | **Not used** | $0 | Needs Blaze | [Cloud Functions FAQ](https://firebase.google.com/docs/functions/faq-and-troubleshooting) |
| Phone OTP | **Not used now** | $0 | Needs Blaze; SMS billed per message | [Firebase pricing](https://firebase.google.com/pricing), [Identity Platform pricing](https://cloud.google.com/identity-platform/pricing) |
| GitHub Actions | Public repo, standard runners | $0 | Free for public repositories | [GitHub Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions) |
| GitHub Pages | Public repo | $0 | Free on public repos; no custom domain needed | [GitHub Pages docs](https://docs.github.com/en/pages/getting-started-with-github-pages/creating-a-github-pages-site), [GitHub plans](https://docs.github.com/en/get-started/learning-about-github/githubs-plans) |
| GitHub Releases | Public repo | $0 | Public download link | [GitHub pricing](https://github.com/pricing) |
| OpenStreetMap tiles | Low-volume app use | $0 | Must show "© OpenStreetMap contributors", send an app-identifying User-Agent, cache tiles, and avoid heavy use | [OSM tile usage policy](https://operations.osmfoundation.org/policies/tiles/), [flutter_map OSM guide](https://docs.fleaflet.dev/tile-servers/using-openstreetmap-direct) |
| Google Maps / Geocoding | **Not used** | $0 | Avoided by OSM + manual locality picker | [Maps billing](https://developers.google.com/maps/billing-and-pricing/pricing-categories) |
| Play Store | **Not used** | $0 | Paid later; not needed for an APK file | — |

### Pilot cost

**₹0** for the Kundara pilot if usage stays inside the Spark limits and GitHub repos stay public. No card is on file, so there is no surprise bill.

### Main risks to watch

1. **Firestore daily reads.** Search reads approved worker profiles. Keep the pilot small (up to about 100 workers), limit each search to 100 workers, cache reference data on the phone, and do not open realtime listeners on whole collections. If reads reach 50,000 in a day, Firestore stops until the next day (no charge).
2. **Firestore writes.** Each user, worker, job, response and review is a few writes. 20,000/day is far above a small pilot.
3. **OpenStreetMap tiles.** The public tile server is not a commercial service. Heavy use can be blocked. Keep map use light and show the credit. Move to another tile service if the pilot grows.
4. **No server-side abuse control.** Daily limits are in the app, and any signed-in user can send in-app notifications. Share the APK with known pilot users first.

### How to stay at ₹0

1. Never tap Upgrade to Blaze. Never add a card in the Firebase console.
2. Keep the GitHub repo public. Do not store secrets in it.
3. Use Google sign-in only. Do not enable Phone.
4. Keep photos off until you accept a paid storage service.
5. Cache categories, districts and localities in the app; they rarely change.
6. Load only the collections a screen needs. Avoid realtime listeners on large collections.
7. Keep the map view small and do not auto-download tiles for all of Kerala.
8. Watch **Firebase console → Usage and billing** once a week.

---

## 7. What happens in Stage 1

Stage 1 builds the first real APK:

- Flutter project in `app/` with Android package `in.keralalocalworkers.app`.
- Google sign-in; role choice (customer or worker).
- Malayalam and English language choice; simple, large text.
- Navigation shell: customer tabs (Home, Search, Post Job, My Jobs, Profile); worker tabs (Dashboard, Job Feed, My Jobs, Profile).
- Admin dashboard screens list and navigation shell.
- GitHub Actions workflow `.github/workflows/android-apk.yml`: builds a signed test APK with `klw-ci-test.p12`, uses the `GOOGLE_SERVICES_JSON` secret, and attaches `klw-android.apk` to Release `apk-latest`.
- Dependency list: `firebase_core`, `firebase_auth`, `google_sign_in`, `cloud_firestore`, `geolocator`, `flutter_map`, `latlong2`, `flutter_riverpod`, `shared_preferences`, `intl`. No `cloud_functions`, `firebase_storage`, `firebase_messaging`, `google_maps_flutter`.

To start Stage 1, I need the Firebase project, the GitHub repo, and the `GOOGLE_SERVICES_JSON` secret from [phone-only-setup.md](phone-only-setup.md).
