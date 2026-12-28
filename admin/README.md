# Admin web dashboard — GitHub Pages, Rs 0

**Stage 0 status: empty.** Dashboard code starts in Stage 5. This file lists the plan and settings.

The dashboard is a React + Vite + TypeScript web app in `admin/`. It uses the same Firebase project as the Android app. It is hosted on **GitHub Pages** (free for public repos) and works in a phone browser. No Cloud Functions, no service account, no Firebase Hosting.

- Public address: `https://<github-username>.github.io/<repo>/`
- Sign-in: Google account
- Admin rights: Firestore document `admins/{uid}` (rules check it)

## One-time setup on the phone

1. Add `<github-username>.github.io` in Firebase console → Authentication → Settings → **Authorized domains**.
2. GitHub repo → **Settings** → **Pages** → **Build and deployment** → Source: **GitHub Actions**.
3. After the Stage 5 code is pushed, check that the **Deploy Admin Dashboard** workflow is green.
4. Open the dashboard address. On first open, paste the `firebaseConfig` object from the Firebase web app `KLW Admin`. It is saved in this browser's local storage only.
5. Sign in with Google. Use **redirect sign-in** on phones, not popup.
6. Tap **Claim admin**. This writes `admins/{uid}`. The rules accept it only from the admin Gmail in `firestore.rules` (`razlansree@gmail.com`), for its own account. A stranger cannot claim admin.
7. Tap **Load starter data** to write the bundled `data/categories.json`, `data/districts.json` and `data/localities.json` to Firestore (15 + 14 + 119 documents). Use batches of at most 500 writes. The data is bundled at build time from the repo's `data/` folder.

## Stage 5 screens

| Screen | Actions |
|--------|---------|
| Setup / Login | Paste Firebase config, Google sign-in, claim admin |
| Dashboard | Counts: pending workers, open jobs, complaints, customers, workers |
| Workers | Filter by status / district / profession; view profile; approve, reject, verify, block/unblock |
| Customers | List, view, block/unblock |
| Categories | Add, rename (English + Malayalam), reorder, enable/disable, delete |
| Districts & localities | View/add/edit/delete; correct approximate points |
| Jobs | View job requests, status and chosen worker |
| Complaints & reviews | Read reports, mark resolved/dismissed, delete abusive reviews |
| Admins | Add another admin (existing admin only) |
| Audit log | Recent `adminLogs` entries |

Each admin action writes a document to `adminLogs` (`adminId`, `action`, `targetId`, `details`, `createdAt`). Use a batch with the action and the log where possible.

## Data access

- Read: admin can read all collections (rules check `admins/{uid}`).
- Write: admin can update workers (status/verified), users (blocked), reference data, complaints, reviews (delete), admins.
- Do not add client writes outside what `firestore.rules` allows. If an action fails with `permission-denied`, fix the dashboard payload; do not loosen the rules.
- Worker approval changes `workers/{uid}.status` to `approved` or `rejected`. Notify the worker with an in-app notification.

## Security notes

- The first admin is locked to the Gmail in `adminEmail()` in `firestore.rules` (`razlansree@gmail.com`). To change it, edit that line, publish, then claim again with the new Gmail. To reset, delete the `admins/{uid}` document in the Firestore console.
- The web config is not a secret, but keep it out of the repo. It is pasted at runtime.
- Use redirect sign-in on mobile browsers to avoid popup blockers.
- Do not use service-account keys in the browser.
- Enable App Check for the web app later, when a free option fits.
- No secret is stored in the dashboard. Admin rights come only from `admins/{uid}` in Firestore.

## Workflow (added in Stage 5)

`.github/workflows/admin-pages.yml`:

1. Checkout; set up Node 22.
2. `npm ci` in `admin/` (commit `admin/package-lock.json`).
3. `npm run build` with Vite `base: './'` so assets work under `/<repo>/`.
4. Upload `admin/dist` as a Pages artifact and deploy with `actions/deploy-pages`.
5. Triggers: push to `main` when `admin/**`, `data/**` or the workflow changes, plus manual `workflow_dispatch`.

No VITE variables or secrets are needed for the admin build: the Firebase web config is entered in the browser on first open.
