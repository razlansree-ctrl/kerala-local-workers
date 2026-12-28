# Kerala Local Workers

Mobile app for Kerala that connects local workers (plumber, electrician, carpenter and more) with

customers near them.

Launch area: **Kundara and nearby places in Kollam district**, then Kollam, then all of Kerala.
Languages: **Malayalam and English**.

**Current stage: Stage 0, revised for Rs 0 and a phone-only setup.** The plan now uses only free services. No card, no Blaze plan, no computer.

**There is no APK download link yet.** Stage 0 is setup only. The APK is built by GitHub Actions after the Firebase project and the Stage 1 app code exist. See [docs/phone-only-setup.md](docs/phone-only-setup.md) for the exact phone steps.

## What changed from the first Stage 0 plan

| Item | Old plan | New plan (Rs 0) |
|------|----------|-----------------|
| Sign-in | Phone OTP + email/password for admin | **Google sign-in** for workers, customers and admin. Phone OTP later. |
| Map | Google Maps | **OpenStreetMap** with `flutter_map`. No map key, no billing. |
| Server code | Cloud Functions | **None.** Logic is in the app and in `firestore.rules`. |
| Photos | Firebase Storage in `asia-south1` | **No Storage.** Cloud Storage needs the paid Blaze plan (card), even in `us-central1`. Photos are off at first. |
| Push when app is closed | FCM from Cloud Functions | **In-app notifications only.** Sending a push to another phone needs a server. |
| Admin | Custom claim + email/password | **Google sign-in.** Only the Gmail set in the rules (`razlansree@gmail.com`) can claim admin. A stranger cannot claim admin. Rules check `admins/{uid}`. |
| Admin hosting | Firebase Hosting | **GitHub Pages** (free for public repos). |
| APK build | Your computer or CI | **GitHub Actions** (free for public repos). APK is attached to a GitHub Release. |
| Billing | Blaze + budget alert | **Spark only.** No card, no bill. |

## Free services used

| Service | Use | Cost | Limit to know |
|---------|-----|------|---------------|
| Firebase Spark | Auth + Firestore | Rs 0 | 50,000 reads + 20,000 writes + 20,000 deletes per day; 1 GiB stored |
| GitHub Actions | Build APK | Rs 0 on public repos | Standard runners are free |
| GitHub Pages | Admin dashboard | Rs 0 on public repos | Public repo |
| GitHub Releases | APK download link | Rs 0 on public repos | Public repo |
| OpenStreetMap tiles | Map | Rs 0 | Low-volume use only; show credit and name the app in requests |

**Firebase Cloud Storage is not in this list on purpose.** Google's current docs say Cloud Storage for Firebase needs Blaze. A card is required, and a Spark project gets 402/403 errors. The `us-central1` free tier only helps after Blaze is active. We do not enable Storage.

## What is in this repo

| Path | What it is |
|------|------------|
| `docs/phone-only-setup.md` | **Start here.** Exact steps to do on your phone: GitHub, Firebase, rules, secret, APK, dashboard. |
| `docs/stage-0-setup.md` | Revised setup runbook: settings, acceptance checks, costs, limits, Stage 1 plan. |
| `docs/keys-and-secrets.md` | Every key and setting: where it goes, secret or not, cost. |
| `docs/data-model.md` | Firestore collections, access rules, privacy, and limits of the no-server design. |
| `firestore.rules` | Firestore security rules. This is the server-side logic now. |
| `firestore.indexes.json` | Empty. Pilot queries use automatic indexes only. |
| `firebase.json` | Firebase CLI config for Firestore only (no Functions, no Storage). |
| `data/` | Real reference data: 15 professions, 14 districts, 119 localities (including Kundara). |
| `app/` | Flutter app. Code starts in Stage 1. See `app/README.md`. |
| `app/android/klw-ci-test.p12` | Public **test-only** signing key for GitHub Actions. Its SHA-1 is in the setup doc. Not for Play. |
| `admin/` | Admin web dashboard. Code starts in Stage 5. See `admin/README.md`. |
| `scripts/seed/validate.mjs` | Checks seed data and config. Needs no account. |
| `tests/firestore.rules.test.mjs` | Rules tests on the local Firestore emulator. No Firebase account, no cost. |

## Quick checks (no Firebase account needed)

```bash
npm install
npm run validate:data     # checks seed data + config (no account)
npm run test:rules        # runs 9 rules tests on the local emulator (needs Java 25+)
```

## Build order

- **Stage 0 (now):** revised zero-cost setup, rules, phone-only steps.
- **Stage 1:** Flutter app shell, Google sign-in, navigation, language choice, GitHub Actions APK build.
- **Stage 2:** Customer and worker profiles, worker approval.
- **Stage 3:** Search by profession and distance with the OpenStreetMap map.
- **Stage 4:** Job requests, responses, choose, complete, review, enquiries, in-app notifications.
- **Stage 5:** Admin dashboard on GitHub Pages.
- **Stage 6:** Pilot test in Kundara with real workers and customers.
- **Stage 7:** Kerala launch. Play Store is optional and paid. Not part of this plan.

Open [docs/phone-only-setup.md](docs/phone-only-setup.md) first.
