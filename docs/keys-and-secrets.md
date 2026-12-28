# Keys, settings and secrets (Rs 0 plan)

Checked 28 December 2026. Every key and setting in the free, phone-only setup.

**Rules**

- Never paste a secret in chat, a document, or a commit.
- Save a secret only in **Freebuff → Settings → Project settings → Secrets** or in GitHub's own secret settings.
- If a key leaks, delete it and make a new one.
- This plan uses **no service-account key** and **no billing account**.

## Table

| Key / setting | Where it goes | Secret? | Cost | Notes |
|---------------|---------------|---------|------|-------|
| **Firebase project ID** | Firebase console; `.firebaserc` if you later use the CLI | No | Free | Example `klw-app`. |
| **Firebase plan** | Spark, no card | No | Free | Do not upgrade to Blaze. |
| **Firestore location** | `asia-south1` (Mumbai) | No | Free within Spark limits | Cannot be changed later. |
| **Firestore rules** | Firebase console → Firestore → Rules → Publish | No | Free | Paste `firestore.rules`. Re-paste after any rule change. |
| **Android package name** | `in.keralalocalworkers.app` | No | Free | Must match Firebase Android app and the Flutter build. |
| **Android SHA-1** (test key) | Firebase console → Project settings → KLW Android → Add fingerprint | No | Free | `0E:1B:2D:B7:95:3C:38:1E:21:1F:D7:79:48:81:6C:9D:7D:7D:32:48`. Needed for Google sign-in. |
| **Android test keystore** | `app/android/klw-ci-test.p12` in the repo | No (public test key) | Free | Alias `klw-ci`; store/key password `klw-ci-test`; PKCS12. **Test builds only. Never use for Play.** |
| **`google-services.json`** | GitHub secret `GOOGLE_SERVICES_JSON`; the workflow writes it to `app/android/app/google-services.json` | Keep it out of the public repo, even though it is not a billing key | Free | Download it **after** adding the SHA-1. |
| **Firebase web config** (`apiKey`, `authDomain`, `projectId`, `appId`, `messagingSenderId`) | Pasted into the admin dashboard on first open; stored only in that phone browser | No | Free | Used by the web app. Do not add it to the repo. |
| **Admin web app** | Firebase console → Web app `KLW Admin` | No | Free | Register it; no Hosting needed. |
| **Authorized domain** | Authentication → Settings → Authorized domains | No | Free | Add `<github-username>.github.io`. |
| **Admin Gmail** | `adminEmail()` line in `firestore.rules` (`razlansree@gmail.com`) | No. The Google account password is the secret. | Free | Only this Gmail can claim the first admin. Edit the line and publish again to change it. |
| **Admin access** | Firestore `admins/{uid}` document, created by the admin claim in the dashboard | No key. | Free | Rules check `admins/{uid}`. An existing admin can add more admins. |
| **GitHub repo** | Public repo `kerala-local-workers` | No | Free (public) | GitHub Actions and Pages are free on public repos. |
| **GitHub token** (only if you use the simple push method) | Freebuff project secret `GITHUB_TOKEN` | **Yes** | Free | Fine-grained: repo Contents + Workflows = read/write, Metadata = read. Delete after I push, if you like. |
| **GitHub one-time login code** (alternative) | Shown in chat; entered at github.com/login/device | **Yes, short-lived** | Free | Do not share it. It expires in about 15 minutes. |
| **Test signing key password** | `klw-ci-test` (in docs, not a secret) | No | Free | Public test key only. |
| **Production signing key** (later) | Not created yet | **Yes** | Free to create | Needed only for Play Store or a trusted release. Keep it offline and backed up. |

## Not needed in this plan

| Old key / setting | Why it is gone |
|-------------------|----------------|
| Service-account JSON (`FIREBASE_SERVICE_ACCOUNT`) | No Cloud Functions, no seed script, no custom-claim admin script. |
| Google Maps Android / JavaScript API key | Using OpenStreetMap. No map key, no bill. |
| FCM server key | No server to send push messages. In-app notifications only. |
| Firebase Storage bucket and CORS config | Cloud Storage needs Blaze and a card. Not enabled. |
| Phone Auth test numbers | Phone OTP removed for now. |
| Firebase Hosting config | Admin dashboard is on GitHub Pages. |
| Play Console account | APK is shared as a file. Play Store is not used. |
| Admin email/password | Admin signs in with Google. |

## Secret checklist

- [ ] No `google-services.json` in the public repo (`.gitignore` covers it; CI writes it from the secret).
- [ ] No `.env*`, `*.pem`, `service-account*.json`, or upload keystore in the repo.
- [ ] The only keystore in the repo is the public test key `app/android/klw-ci-test.p12`.
- [ ] `GITHUB_TOKEN`, if used, is only in Freebuff project secrets, and deleted when no longer needed.
- [ ] The GitHub repo has one secret: `GOOGLE_SERVICES_JSON`. No `FIREBASE_SERVICE_ACCOUNT`.
- [ ] Firebase plan is Spark and no card is on the account.
- [ ] The admin Gmail in `firestore.rules` is `razlansree@gmail.com` (or the Gmail you want). Only that account can claim admin.
- [ ] `adminLogs` is checked after admin actions (audit trail).

## What the apps never receive

- A worker's exact GPS point or home address. The public `workers/{uid}` document has a **coarse area point** (about 1 km) and a coarse geohash. Exact point and phone stay in `workerPrivate/{uid}`, readable only by that worker and an admin.
- A worker's phone number before the worker shares it. The app shows it only from an accepted job response (`workerPhone`) or an enquiry reply typed by the worker.
- Customer coordinates in the job feed. `jobRequests` has no coordinates or phone. Exact location and customer contact phone are in `jobPrivate/{jobId}`, readable by the job's customer, an admin, and the chosen worker after assignment.
- Other users' notifications, complaints, blocks, or private profiles.

## What is visible to signed-in users

- Public worker profiles (name, photo/initials, profession, skills, experience, description, district/locality, approximate area point, service radius, availability, approval status, verified badge, work photo URLs).
- Open and assigned job requests (customer id, category, description, locality/area name, preferred time, status, chosen worker id). No exact point or phone.
- Reviews (rating and text) and reference data.

## Admin claim and recovery

- Only the admin Gmail set in `adminEmail()` in `firestore.rules` (`razlansree@gmail.com`) can claim admin. The claim writes one document: `admins/{uid}`. A stranger cannot claim admin.
- To add another admin later, use the dashboard's admin action (rules allow an existing admin to create another admin document).
- To give admin to a different Gmail: edit `adminEmail()` in `firestore.rules`, publish it in the Firebase console, sign in with the new Gmail in the dashboard, and tap **Claim admin**.
- To reset admin: in Firestore, delete the `admins/{uid}` document, then claim again with the admin Gmail.
