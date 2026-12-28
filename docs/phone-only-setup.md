# Phone-only setup (Rs 0, no computer)

Last updated: 28 December 2026.

This is the exact path to a working APK link and a free admin dashboard, using only your phone.
You need: a Google account, a GitHub account (free), and a phone browser.
You do **not** need a card, a computer, a domain, or the Play Store.

**Read this first:** Stage 0 is setup only. The real app code starts in Stage 1. There is no APK link yet.
When the app code is in your GitHub repo and the Firebase settings below exist, GitHub Actions builds the APK and puts it at a public link.

---

## Order of work

1. Create a GitHub repo (empty, public).
2. Create the Firebase project on **Spark** and turn on Google sign-in + Firestore.
3. Put the Firestore rules in the Firebase console (the admin Gmail is set there).
4. Download `google-services.json` and add the GitHub secret.
5. Get the code into the repo (I can push it for you).
6. Run the "Build Android APK" workflow. Download and install the APK.
7. Open the admin dashboard, claim admin, and load starter data.

---

## Step 1 — GitHub repo

1. Open [github.com/signup](https://github.com/signup) on your phone. Create a free account.
2. Open [github.com/new](https://github.com/new).
3. Repository name: `kerala-local-workers`.
4. Choose **Public**. (GitHub Actions and GitHub Pages are free only on public repos.)
5. Do **not** add a README, `.gitignore` or license. Click **Create repository**.
6. Copy the repo address. It looks like `https://github.com/YOUR-NAME/kerala-local-workers`.
7. Keep this repo empty for now. Step 5 puts the code in it.

**Do not upload files by hand on the phone.** Tell me the repo address after Step 2 and I will push the code.

---

## Step 2 — Firebase project (Spark, no card)

Open [console.firebase.google.com](https://console.firebase.google.com) in your phone browser and sign in with the Google account you want to own the project.

### 2.1 Create the project

1. Tap **Add project** (or **Create a project**).
2. Project name: `Kerala Local Workers`. Accept the suggested project ID, or type `klw-app` / `klw-prod` if it is free.
3. Turn **Google Analytics** off. It is not needed.
4. Tap **Create project**.
5. Open the left menu → **Usage and billing**. Check that it says **Spark**. Do **not** tap Upgrade. Do **not** add a card.

### 2.2 Turn on Google sign-in

1. Left menu → **Build** → **Authentication** → **Get started**.
2. Open **Sign-in method**.
3. Tap **Google** → turn **Enable** on → choose your email as support email → **Save**.
4. Do not enable Phone. Do not enable Email/Password. Google sign-in covers workers, customers and admin.

### 2.3 Create Firestore

1. Left menu → **Build** → **Firestore Database** → **Create database**.
2. Choose **Standard edition**.
3. Location: **asia-south1 (Mumbai)**. This cannot be changed later.
4. Start in **Production mode**. The rules are added in Step 3.
5. Tap **Create**.

### 2.4 Skip Storage

Do **not** open Storage and do not tap "Get started".
Cloud Storage for Firebase needs the paid Blaze plan and a card. It does not work on Spark, even if you pick `us-central1`.
For the free pilot, photos are off. The app and the dashboard do not need Storage.

### 2.5 Register the Android app and add the SHA-1

1. Tap the gear icon → **Project settings** → **General**.
2. Scroll to **Your apps** → tap the Android icon.
3. Android package name: `in.keralalocalworkers.app`
4. Nickname: `KLW Android`
5. Tap **Register app**.
6. On the next screen, open **Add fingerprint** (or go to Project settings → Your apps → KLW Android → **Add fingerprint**).
7. Paste this SHA-1 (from the test signing key in this repo, `app/android/klw-ci-test.p12`):

```
0E:1B:2D:B7:95:3C:38:1E:21:1F:D7:79:48:81:6C:9D:7D:7D:32:48
```

8. Download `google-services.json` to your phone. Keep this file; you need it in Step 4.
   If the page shows the download button before you add the SHA-1, add the SHA-1 first, then download again. The file must include the fingerprint.

This key and fingerprint are public test credentials. Never use them for a Play Store release. A real release key comes later.

### 2.6 Register the admin web app

1. Still in **Project settings** → **General** → **Your apps** → tap the **Web** icon (`</>`).
2. Nickname: `KLW Admin`.
3. Do **not** tick Firebase Hosting. Tap **Register app**.
4. Copy the `firebaseConfig` object (it contains `apiKey`, `authDomain`, `projectId`, `appId`, and more). Paste it in your phone notes. You need it in Step 7.
5. Tap **Continue to console**.

The Firebase web config is not a secret password. It is safe in the admin web page. Do not paste it in public chats or add it to this repo.

### 2.7 Allow the admin dashboard domain

1. **Authentication** → **Settings** → **Authorized domains** → **Add domain**.
2. Add `<your-github-username>.github.io` (no `https://`, no repo name).
   Example: if your GitHub username is `anil`, add `anil.github.io`.
3. Save.

---

## Step 3 — Publish the Firestore rules

1. Open `firestore.rules` in the file panel of this Freebuff chat (or on GitHub after I push the code) and tap **Raw**.
2. Select all and copy.
3. Firebase console → **Firestore Database** → **Rules** tab.
4. Delete the default rules, paste the copied rules, tap **Publish**.
5. If the editor shows a red error, tell me the line number. Do not edit the rules at random.

**Admin Gmail:** The rules allow only one Google account to claim admin: `razlansree@gmail.com`. This is the line `return 'razlansree@gmail.com';` in the `adminEmail()` function near the top of `firestore.rules`. To use a different Gmail, change that one line in the Firebase rules editor, keep the quotes, and tap **Publish** again. Do not change any other line.

You do not need to create any composite indexes. `firestore.indexes.json` is empty on purpose. Pilot queries use automatic indexes only.

What these rules do in short:

- Only the admin Gmail set in the rules (`razlansree@gmail.com`) can claim admin, and only for its own account. A stranger cannot claim admin.
- Workers have a public profile (coarse area only) and a private document (exact GPS + phone).
- Customers cannot read a worker's exact GPS point or private phone number.
- A worker's phone is shared only when the worker accepts a job or replies to an enquiry.
- Jobs do not store coordinates. Exact job location and customer phone are in `jobPrivate`, readable by the chosen worker only after assignment.
- Only an admin can approve workers, edit reference data, resolve complaints, or remove reviews.

---

## Step 4 — Add the GitHub secret for the APK build

The APK build needs `google-services.json`. Do not commit that file. Put it in a GitHub Actions secret.

1. On your phone, open the downloaded `google-services.json` with a text editor (Files app → tap the file → Open with → Text editor). Select all and copy the full JSON text.
2. Open your GitHub repo in the phone browser.
3. Tap **Settings** → **Secrets and variables** → **Actions** → **New repository secret**.
4. Name: `GOOGLE_SERVICES_JSON` (exact spelling, capital letters).
5. Secret: paste the whole JSON text. Tap **Add secret**.
6. Check the JSON starts with `{` and ends with `}`. Bad JSON makes the build fail.

No other GitHub secrets or variables are needed. The admin web config is entered in the dashboard, not in GitHub.

---

## Step 5 — Get the code into the repo

The code is in my workspace. Choose one method:

- **Simple method (I push it):** save a GitHub fine-grained token as a Freebuff project secret named `GITHUB_TOKEN`, then tell me your repo address. Token settings: Repository access = only `kerala-local-workers`; Contents = Read and write; Workflows = Read and write; Metadata = Read. I push the code and the workflows to your repo.
- **Login-code method (no token):** tell me your repo address and write "start GitHub login". I send you a short one-time code. Open [github.com/login/device](https://github.com/login/device) on your phone, enter the code, and approve. I push the code.

Secret safety: a token or login code is like a password. Never paste it in chat. Save a token only in **Freebuff → Settings → Project settings → Secrets** (or GitHub itself). If you think it leaked, delete it in GitHub.

I push the Stage 0 files first (so you can open `firestore.rules` on GitHub). Stage 1 adds `app/` (Flutter) and `.github/workflows/android-apk.yml`. Stage 5 adds `admin/` and `.github/workflows/admin-pages.yml`. No app code exists yet.

---

## Step 6 — Build and install the APK

After the Stage 1 code is pushed, GitHub Actions builds the APK.

1. Open your repo → **Actions** tab.
2. Tap **Build Android APK** → **Run workflow** → **Run workflow** (green button). A new push also starts it.
3. Wait for the green check (about 5–10 minutes the first time).
4. Go back to the repo home → **Releases** (right side) → open the release named **Latest APK**.
5. Download `klw-android.apk`.
6. Open the downloaded file. Android asks to allow installs from the browser. Allow it, then tap **Install**.
7. Open **Kerala Local Workers** and sign in with Google.

Public download link (works after the first build, when the repo is public):

```
https://github.com/YOUR-NAME/kerala-local-workers/releases/download/apk-latest/klw-android.apk
```

If Google sign-in fails with error 10 (`DEVELOPER_ERROR`), the SHA-1 is missing from Firebase. Add the SHA-1 from Step 2.5, download `google-services.json` again, replace the GitHub secret, and run the workflow again.

Stage 1 only proves the app shell, sign-in and navigation. Job features arrive in Stages 2–4.

---

## Step 7 — Open the admin dashboard on your phone

The admin dashboard is a static web app on GitHub Pages. It uses the same Firebase project.

1. In your repo: **Settings** → **Pages** → **Build and deployment** → Source: **GitHub Actions**.
2. After the Stage 5 code is pushed, open the **Actions** tab and check that **Deploy Admin Dashboard** is green.
3. Open your dashboard address:

```
https://YOUR-NAME.github.io/kerala-local-workers/
```

4. On first open, paste the `firebaseConfig` object from Step 2.6 and save. It stays in your phone browser only.
5. Tap **Sign in with Google**. Choose the admin Gmail from the rules: `razlansree@gmail.com`.
6. Tap **Claim admin**. The rules accept the claim only from `razlansree@gmail.com`. A different Google account gets a permission error. You can claim at any time; no other account can claim admin.
7. Tap **Load starter data**. This writes 15 categories, 14 districts and 119 localities to Firestore.
8. Go to **Workers**. New worker profiles show as **Pending**. Approve or reject them there.

To hand admin to a different Gmail later: open **Firestore Database** → **Rules**, change the line in `adminEmail()` to the new Gmail, and tap **Publish**. Then sign in with the new Gmail in the dashboard and tap **Claim admin**.

To reset admin: open Firestore in the Firebase console, delete the document in `admins` (collection `admins`, document id = your Google account's user id), then claim again with `razlansree@gmail.com`. No computer is needed.

If Google sign-in says `auth/unauthorized-domain`: add `<your-github-username>.github.io` in **Authentication → Settings → Authorized domains** (Step 2.7).

---

## What I need from you now

Reply in chat with:

1. The GitHub repo address after Step 1.
2. Confirmation that you finished Step 2 (Firebase Spark, Google sign-in, Firestore, Android app + SHA-1, Web app).
3. Your GitHub username (so the authorized domain is exact).
4. How you want me to push the code: `GITHUB_TOKEN` project secret, or "start GitHub login".

I will then push Stage 1 and send you the APK link from the first GitHub Actions run.

---

## Limits you should know (no server, no card)

| Limit | What happens | Workaround |
|-------|--------------|------------|
| No Cloud Storage | No profile/work photo uploads in the app at first | Use initials. Add photos later if you accept Blaze or another free image host. |
| No Cloud Functions | No automatic push to another phone when the app is closed | Notifications are saved and shown inside the app. |
| Daily limits | App limits jobs/enquiries per day. Rules cannot count docs, so a modified app could bypass them | Fine for a small pilot. Add server limits later if needed. |
| Admin claim | Only the admin Gmail in the rules (`razlansree@gmail.com`) can claim admin | Change the Gmail line in `adminEmail()` in the rules and publish again. |
| OpenStreetMap tiles | Free but low volume only; high use can be blocked | The app sends a clear app name, caches tiles, and shows "© OpenStreetMap contributors". Move to another tile provider if the pilot grows. |
| GitHub Pages | Public repo only on free plan | Keep the repo public. No secrets are stored in it. |
| Spark limits | Firestore stops for the day at 50,000 reads / 20,000 writes / 20,000 deletes | A Kundara pilot is far below this. |

Costs and sources are in [stage-0-setup.md](stage-0-setup.md#costs-and-sources).
