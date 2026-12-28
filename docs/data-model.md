# Data model and privacy (Firestore, no server)

Stage 0 revised for the free, no-Cloud-Functions plan. `firestore.rules` is the source of truth.

## Collections

| Collection | Doc id | Main fields | Who reads | Who writes |
|------------|--------|-------------|-----------|------------|
| `users` | auth uid | role (`customer`/`worker`), name, email, phone (optional), language, blocked, photoUrl, createdAt, updatedAt | Owner, admin | Owner creates own doc and edits name/phone/language/photoUrl; admin can edit any (block/unblock). Role and email are fixed after create. |
| `workers` | auth uid | userId, fullName, photoUrl, professionId, skills, experienceYears, description, districtId, localityId, **publicGeoPoint** (coarse), **publicGeohash** (coarse), workingRadiusKm, serviceAreaIds, workPhotoUrls, availability, status (`pending`/`approved`/`rejected`), verified, createdAt, updatedAt | Any signed-in user | Owner creates (`status: pending`, `verified: false`) and edits profile fields only. Admin edits status, verified and other fields. |
| `workerPrivate` | auth uid | geoPoint (exact), phone, updatedAt | Owner, admin | Owner only |
| `customers` | auth uid | userId, name, phone, defaultDistrictId, defaultLocalityId, savedGeoPoint, createdAt, updatedAt | Owner, admin | Owner creates/edits; admin can edit |
| `categories` | slug (`plumber`) | nameEnglish, nameMalayalam, icon, order, active | Everyone | Admin only (dashboard) |
| `districts` | slug (`kollam`) | nameEnglish, nameMalayalam, geoPoint | Everyone | Admin only |
| `localities` | slug (`kollam-kundara`) | districtId, nameEnglish, nameMalayalam, geoPoint | Everyone | Admin only |
| `jobRequests` | auto id | customerId, categoryId, description, photoUrls, districtId, localityId, areaName, preferredTime, status (`open`/`assigned`/`completed`/`cancelled`), chosenWorkerId, createdAt, updatedAt, completedAt (after completion). **No coordinates, no phone.** | Admin; the job's customer; the chosen worker; approved workers when status is `open` or `assigned` | Customer creates and chooses/cancels; chosen worker marks complete; admin can edit. |
| `jobPrivate` | same id as the job | customerId, geoPoint, contactPhone, createdAt, updatedAt | Admin; the job's customer; the chosen worker **after** assignment | Customer creates in the same batch as the job; customer updates |
| `jobResponses` | `<jobId>_<workerId>` | jobRequestId, workerId, customerId, action (`accepted`/`declined`/`estimate`), estimateAmount, message, workerPhone (required for `accepted`), createdAt, updatedAt | Admin; that worker; that job's customer | Approved worker creates/updates while the job is `open` |
| `enquiries` | auto id | customerId, workerId, message, status (`open`/`replied`/`declined`), reply, workerPhone, createdAt, updatedAt | Admin; that worker; that customer | Customer creates for an approved worker; worker updates status/reply/workerPhone |
| `notifications` | auto id | userId (recipient), fromUserId, title, body, type (`job`/`response`/`chosen`/`completed`/`enquiry`/`system`), relatedId, read, createdAt | Admin; recipient | Any signed-in user can create one for another user; recipient can change `read` only |
| `reviews` | job id | jobRequestId, customerId, workerId, rating (1–5), text, createdAt | Any signed-in user; admin | Customer creates one for their completed job; admin can delete. No edits. |
| `complaints` | auto id | reporterId, againstUserId, relatedId, reason, details, status (`open`/`resolved`/`dismissed`), createdAt (+ admin fields on update) | Admin; reporter | Reporter creates (`status: open`); admin updates |
| `blocks` | auto id | blockerId, blockedId, createdAt | Admin; blocker | Blocker creates/deletes; no update |
| `admins` | auth uid | email, name, active, createdAt | Admin; own doc | First claim by the Gmail in `adminEmail()` (own uid only) or an existing admin |
| `adminLogs` | auto id | adminId, action, targetId, details, createdAt | Admin | Admin only; immutable |

`rateLimits` is removed. Rules cannot count documents, so the daily limits live in the app.

## Privacy design

1. **Public and private worker data are split.**
   - `workers/{uid}` is the public, signed-in-readable profile. `publicGeoPoint` is a coarse point (about 1 km) and `publicGeohash` has 4–6 characters. It never holds the exact GPS point or phone number.
   - `workerPrivate/{uid}` holds `geoPoint` (exact) and `phone`. Only that worker and an admin can read it.
   - Customers never read `workerPrivate`. Search shows approximate distance and area name only.
2. **Phone numbers are shared when the worker chooses.**
   - The worker's phone is in `workerPrivate` for their own use. It is copied into `jobResponses.workerPhone` only when the worker accepts a job (rules require it for `accepted`) or into an enquiry reply typed by the worker.
   - The customer contact phone is in `jobPrivate.contactPhone`. Only the chosen worker can read it, after assignment.
3. **Jobs do not expose the customer's location in the feed.**
   - `jobRequests` stores district, locality and area name only.
   - Exact job point and contact phone are in `jobPrivate/{jobId}`. Read access for a worker requires `jobRequests/{jobId}.chosenWorkerId == uid` and `status == 'assigned'`.
4. **One review per completed job.** The review doc id is the job id. Rules check that the caller is the job's customer, the job is `completed`, and the worker id matches the chosen worker. Reviews cannot be edited; an admin can delete an abusive review.
5. **Blocks** are stored per blocker. The app hides blocked workers from search and job feeds. This is an app-level filter, not a server ban.
6. **Admin** is a document in `admins/{uid}`. Rules check it with `exists()`. No custom claim and no server are needed.

## Admin claim (locked to one Gmail)

The rules name one admin Gmail in `adminEmail()` (`razlansree@gmail.com`). Only a signed-in Google account with that email and a verified email address can claim admin. It can write only its own document:

```
admins/{their uid}  { email: <admin Gmail>, name, active: true, createdAt }
```

Rules check the token email, the token `email_verified` flag, the document email, and `uid == adminId`. A stranger cannot claim admin. No `config/bootstrap` document is needed. An existing admin can add more admins. To use a different Gmail, edit `adminEmail()` in `firestore.rules` and publish again. To reset, delete the `admins/{uid}` document in the Firestore console.

The dashboard writes an `adminLogs` document with each admin action. Rules do not force the log write; the dashboard does it in the same batch where possible. A malicious admin could skip logs, but admins are trusted project owners.

## Queries and indexes (pilot)

The pilot uses no composite indexes. There are no `orderBy` clauses on different fields, no range filters, and no collection-group queries. Several equality filters can use Firestore's automatic single-field indexes through index merging ([Firestore index overview](https://firebase.google.com/docs/firestore/query-data/index-overview)).

| Screen | Query | Sort/filter in app |
|--------|-------|--------------------|
| Worker search | `workers` where `status == 'approved'`, `professionId == <id>`, `availability == 'available'`, limit 100 | Distance from `publicGeoPoint`; radius filter (5/10/20/30/50 km); hide blocked workers |
| Worker job feed | `jobRequests` where `status == 'open'`, limit 50 | Newest first; hide blocked customers |
| Customer's jobs | `jobRequests` where `customerId == uid()` | Newest first |
| Worker's assigned jobs | `jobRequests` where `chosenWorkerId == uid()` | Newest first |
| Responses for a job | `jobResponses` where `jobRequestId == <jobId>` and `customerId == uid()` | Customer only |
| Worker's responses | `jobResponses` where `workerId == uid()` | Newest first |
| Reviews for a worker | `reviews` where `workerId == <workerId>` | Average rating and list |
| Inbox | `notifications` where `userId == uid()` | Unread first |
| Enquiries | `enquiries` where `workerId == uid()` or `customerId == uid()` | Newest first |
| Admin lists | Whole collection for `users`, `workers`, `jobRequests`, `complaints` | Filter/search in dashboard |

At larger scale, add composite indexes for `workers` (`status`, `professionId`, `availability`, `publicGeohash`), `jobRequests` (`status`, `categoryId`, `createdAt`), and similar. `firestore.indexes.json` is empty now on purpose. The Firestore console shows a direct link if a query ever needs an index.

## No-server limits (important)

| Limit | Effect | Mitigation |
|-------|--------|------------|
| Daily job/enquiry limits | App-side only: for example 5 job requests and 10 enquiries per user per day. Rules cannot count documents, so a modified app or direct API calls could bypass this. | Small pilot; complaints and blocking; add Cloud Functions later if abuse appears. |
| Notification spam | Any signed-in user can create a notification for another user, because rules cannot prove an action happened. | Rate-limit in the app; small pilot; add server later. |
| Rating average | Stored nowhere; the app computes it from `reviews`. Search cards show no aggregate unless the app loads reviews. | Profile shows reviews and average; later add a server-maintained aggregate. |
| Push when the app is closed | Not available. Notifications are saved and shown when the app opens. | Add FCM when a server exists. |
| Photos | Not available. `photoUrl` and `workPhotoUrls` stay empty. | Initials avatars; add Storage later. |
| Search cost | Each search reads up to 100 worker documents. 500 searches/day = 50,000 reads, the Spark daily cap. | Small pilot; limit search results; cache reference data. |
| Admin claim | Only the admin Gmail in the rules can claim admin. | Change `adminEmail()` in `firestore.rules` and publish again. |
| Account deletion | No server to delete the Auth record. Rules deny user deletes. | Admin can block; full deletion needs a server or manual console action later. |

## Changes from the original brief

1. Google sign-in replaces phone OTP. One account per Google account is automatic.
2. No Cloud Functions: job/responses/reviews/notifications are client writes gated by rules.
3. `workers` split into public `workers/{uid}` + private `workerPrivate/{uid}`.
4. `jobPrivate/{jobId}` holds exact point and contact phone; `jobRequests` holds none.
5. `jobResponses` uses deterministic id `<jobId>_<workerId>` so one worker has one response per job and the customer can verify a chosen worker exists.
6. `reviews` uses doc id = job id, with no `status`; admin can delete, not hide.
7. `admins` with an admin Gmail lock in the rules replaces custom claims; `adminLogs` is written by the dashboard.
8. `blocks` is added for user-level blocking.
9. `rateLimits` is removed; `fcmTokens` is removed for now.
10. Payment fields are not added; the schema leaves room for premium fields later.
