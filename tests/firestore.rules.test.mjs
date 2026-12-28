// Firestore rules tests. Run with:
//   npm run test:rules
// Needs Java 11+ (the Firestore emulator is a Java program). No Firebase
// account, no network data, no cost.

import { readFileSync } from "node:fs";
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from "@firebase/rules-unit-testing";
import {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  writeBatch,
  serverTimestamp,
  GeoPoint,
} from "firebase/firestore";

const testEnv = await initializeTestEnvironment({
  projectId: "demo-klw",
  firestore: {
    host: "127.0.0.1",
    port: 8080,
    rules: readFileSync("firestore.rules", "utf8"),
  },
});

const results = [];
async function test(name, fn) {
  await testEnv.clearFirestore();
  try {
    await fn();
    results.push({ name, ok: true });
    console.log(`PASS  ${name}`);
  } catch (error) {
    results.push({ name, ok: false, error });
    console.log(`FAIL  ${name}\n      ${error.message}`);
  }
}

const as = (uid) => testEnv.authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: true }).firestore();
const asEmail = (uid, email, verified = true) => testEnv.authenticatedContext(uid, { email, email_verified: verified }).firestore();
const ADMIN_EMAIL = "razlansree@gmail.com";
const point = () => new GeoPoint(8.8932, 76.7215);

const user = (role, name, uid) => ({
  role,
  name,
  email: `${uid}@example.com`,
  language: "en",
  blocked: false,
  photoUrl: "",
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
});

const worker = (over = {}) => ({
  userId: "w1",
  fullName: "Worker One",
  photoUrl: "",
  professionId: "plumber",
  skills: ["pipe"],
  experienceYears: 5,
  description: "Test worker",
  districtId: "kollam",
  localityId: "kollam-kundara",
  publicGeoPoint: point(),
  publicGeohash: "t9y0x",
  workingRadiusKm: 10,
  serviceAreaIds: ["kollam"],
  workPhotoUrls: [],
  availability: "available",
  status: "pending",
  verified: false,
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...over,
});

const job = (over = {}) => ({
  customerId: "cust",
  categoryId: "plumber",
  description: "Leaking tap",
  photoUrls: [],
  districtId: "kollam",
  localityId: "kollam-kundara",
  areaName: "Kundara",
  preferredTime: "Today evening",
  status: "open",
  chosenWorkerId: "",
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...over,
});

const response = (over = {}) => ({
  jobRequestId: "job1",
  workerId: "w1",
  customerId: "cust",
  action: "accepted",
  estimateAmount: 0,
  message: "I can come today.",
  workerPhone: "9876543210",
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...over,
});

async function seed(uid, data) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), ...uid.split("/")), data);
  });
}

async function seedCommon() {
  await seed("admins/root", { email: "root@example.com", name: "Root", active: true, createdAt: new Date() });
  await seed("users/cust", { ...user("customer", "Customer", "cust"), createdAt: new Date(), updatedAt: new Date() });
  await seed("users/w1", { ...user("worker", "Worker One", "w1"), createdAt: new Date(), updatedAt: new Date() });
  await seed("users/w2", { ...user("worker", "Worker Two", "w2"), createdAt: new Date(), updatedAt: new Date() });
  await seed("users/pending", { ...user("worker", "Pending Worker", "pending"), createdAt: new Date(), updatedAt: new Date() });
  await seed("workers/w1", { ...worker(), status: "approved", verified: true, createdAt: new Date(), updatedAt: new Date() });
  await seed("workers/w2", { ...worker({ userId: "w2", fullName: "Worker Two" }), status: "approved", createdAt: new Date(), updatedAt: new Date() });
  await seed("workers/pending", { ...worker({ userId: "pending", fullName: "Pending Worker" }), createdAt: new Date(), updatedAt: new Date() });
  await seed("workerPrivate/w1", { geoPoint: point(), phone: "9876543210", updatedAt: new Date() });
}

try {
  // ---------------------------------------------------------------- admin claim
  await test("only the admin Gmail can claim admin; strangers, other uids and unverified emails fail", async () => {
    const adminDoc = (email, name) => ({ email, name, active: true, createdAt: serverTimestamp() });

    // A stranger cannot claim admin.
    const bob = as("bob");
    await assertSucceeds(setDoc(doc(bob, "users/bob"), user("customer", "Bob", "bob")));
    await assertFails(setDoc(doc(bob, "admins/bob"), adminDoc("bob@example.com", "Bob")));

    // An account with no email in the token cannot claim admin.
    const noEmail = testEnv.authenticatedContext("n1", {}).firestore();
    await assertFails(setDoc(doc(noEmail, "admins/n1"), adminDoc("", "No Email")));

    // The admin Gmail with an unverified email cannot claim admin.
    const unverified = asEmail("unv", ADMIN_EMAIL, false);
    await assertFails(setDoc(doc(unverified, "admins/unv"), adminDoc(ADMIN_EMAIL, "Unverified")));

    // The admin Gmail cannot claim an admin doc for a different uid...
    const owner = asEmail("owner", ADMIN_EMAIL);
    await assertFails(setDoc(doc(owner, "admins/bob"), adminDoc(ADMIN_EMAIL, "Bob")));
    // ...and cannot write a different email into its own admin doc.
    await assertFails(setDoc(doc(owner, "admins/owner"), adminDoc("bob@example.com", "Owner")));
    await assertFails(setDoc(doc(owner, "admins/owner"), adminDoc("razlansree@gmail.com.evil", "Owner")));

    // The admin Gmail can claim its own admin doc. Email case does not matter.
    const ownerUpper = asEmail("owner", "RazlanSree@Gmail.com");
    await assertSucceeds(setDoc(doc(ownerUpper, "admins/owner"), adminDoc(ADMIN_EMAIL, "Owner")));
    await assertSucceeds(setDoc(doc(ownerUpper, "categories/plumber"), { nameEnglish: "Plumber", order: 1 }));
    await assertSucceeds(setDoc(doc(ownerUpper, "adminLogs/log1"), {
      adminId: "owner", action: "test", targetId: "", details: "", createdAt: serverTimestamp(),
    }));

    // The stranger still has no admin rights after the claim.
    await assertFails(setDoc(doc(bob, "admins/bob"), adminDoc("bob@example.com", "Bob")));
    await assertFails(setDoc(doc(bob, "categories/electrician"), { nameEnglish: "Electrician", order: 2 }));
    await assertFails(setDoc(doc(bob, "adminLogs/log2"), {
      adminId: "bob", action: "test", targetId: "", details: "", createdAt: serverTimestamp(),
    }));
  });

  await test("only an admin can add another admin", async () => {
    await seedCommon();
    const bob = as("bob");
    await assertFails(setDoc(doc(bob, "admins/bob"), {
      email: "bob@example.com", name: "Bob", active: true, createdAt: serverTimestamp(),
    }));
    const root = as("root");
    await assertSucceeds(setDoc(doc(root, "admins/helper"), {
      email: "helper@example.com", name: "Helper", active: true, createdAt: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(doc(as("helper"), "categories/any")));
  });

  // ---------------------------------------------------------------- worker profiles
  await test("worker can register, customer can read public profile but not private data", async () => {
    await seedCommon();
    const w3 = as("w3");
    await assertSucceeds(setDoc(doc(w3, "users/w3"), user("worker", "Worker Three", "w3")));

    const batch = writeBatch(w3);
    batch.set(doc(w3, "workers/w3"), worker({ userId: "w3", fullName: "Worker Three" }));
    batch.set(doc(w3, "workerPrivate/w3"), { geoPoint: point(), phone: "9000000003", updatedAt: serverTimestamp() });
    await assertSucceeds(batch.commit());

    const cust = as("cust");
    await assertSucceeds(getDoc(doc(cust, "workers/w3")));
    await assertFails(getDoc(doc(cust, "workerPrivate/w3")));
    await assertSucceeds(getDoc(doc(w3, "workerPrivate/w3")));
    await assertSucceeds(getDoc(doc(as("root"), "workerPrivate/w3")));
  });

  await test("worker cannot self-approve or change verified; admin can", async () => {
    await seedCommon();
    const w1 = as("w1");
    await assertFails(updateDoc(doc(w1, "workers/w1"), { status: "rejected", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(w1, "workers/w1"), { verified: false, updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(w1, "workers/w1"), { availability: "busy", updatedAt: serverTimestamp() }));

    const root = as("root");
    await assertSucceeds(updateDoc(doc(root, "workers/pending"), { status: "approved", verified: true, updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(root, "users/cust"), { blocked: true, updatedAt: serverTimestamp() }));
  });

  // ---------------------------------------------------------------- jobs and responses
  await test("customer creates job + private location in one batch; hidden fields are rejected", async () => {
    await seedCommon();
    const cust = as("cust");
    const batch = writeBatch(cust);
    batch.set(doc(cust, "jobRequests/job1"), job());
    batch.set(doc(cust, "jobPrivate/job1"), {
      customerId: "cust", geoPoint: point(), contactPhone: "9999999999",
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    await assertSucceeds(batch.commit());

    await assertFails(setDoc(doc(cust, "jobRequests/job2"), job({ geoPoint: point() })));
    await assertFails(setDoc(doc(cust, "jobRequests/job3"), job({ contactPhone: "9999999999" })));
    await assertFails(setDoc(doc(cust, "jobRequests/job4"), job({ chosenWorkerId: "w1" })));
    await assertFails(setDoc(doc(cust, "jobRequests/job4"), job({ status: "assigned" })));

    await assertSucceeds(getDoc(doc(as("w1"), "jobRequests/job1")));
    await assertFails(getDoc(doc(as("pending"), "jobRequests/job1")));
    await assertFails(getDoc(doc(as("w1"), "jobPrivate/job1")));
    await assertSucceeds(getDoc(doc(cust, "jobPrivate/job1")));
    await assertFails(getDoc(doc(as("w2"), "jobRequests/job1")) && getDoc(doc(as("w2"), "jobPrivate/job1")));
  });

  await test("worker responds; customer chooses; chosen worker sees private location; completion; one review", async () => {
    await seedCommon();
    const cust = as("cust");
    const batch = writeBatch(cust);
    batch.set(doc(cust, "jobRequests/job1"), job());
    batch.set(doc(cust, "jobPrivate/job1"), {
      customerId: "cust", geoPoint: point(), contactPhone: "9999999999",
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    await assertSucceeds(batch.commit());

    const w1 = as("w1");
    const w2 = as("w2");
    // Wrong document id, unapproved worker, and the customer are blocked.
    await assertFails(setDoc(doc(w1, "jobResponses/anyid"), response()));
    await assertFails(setDoc(doc(as("pending"), "jobResponses/job1_pending"), response({ workerId: "pending" })));
    await assertFails(setDoc(doc(cust, "jobResponses/job1_cust"), response({ workerId: "cust" })));
    // Accepted without a phone is blocked.
    await assertFails(setDoc(doc(w1, "jobResponses/job1_w1"), response({ workerPhone: "" })));

    const estimate = response({ workerId: "w2", action: "estimate", estimateAmount: 500 });
    delete estimate.workerPhone;
    await assertSucceeds(setDoc(doc(w2, "jobResponses/job1_w2"), estimate));
    await assertSucceeds(setDoc(doc(w1, "jobResponses/job1_w1"), response()));
    await assertSucceeds(getDoc(doc(cust, "jobResponses/job1_w1")));
    await assertFails(getDoc(doc(as("w2"), "jobResponses/job1_w1")));

    // Only the customer can choose; only a worker who responded can be chosen.
    await assertFails(updateDoc(doc(w1, "jobRequests/job1"), {
      status: "assigned", chosenWorkerId: "w1", updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(doc(cust, "jobRequests/job1"), {
      status: "assigned", chosenWorkerId: "w2X", updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(doc(cust, "jobRequests/job1"), {
      status: "assigned", chosenWorkerId: "w1", updatedAt: serverTimestamp(),
    }));

    await assertSucceeds(getDoc(doc(w1, "jobPrivate/job1")));
    await assertFails(getDoc(doc(w2, "jobPrivate/job1")));
    // The chosen worker can no longer edit the response.
    await assertFails(updateDoc(doc(w1, "jobResponses/job1_w1"), { action: "declined", updatedAt: serverTimestamp() }));

    // Only the chosen worker can complete.
    await assertFails(updateDoc(doc(cust, "jobRequests/job1"), {
      status: "completed", completedAt: serverTimestamp(), updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(doc(w2, "jobRequests/job1"), {
      status: "completed", completedAt: serverTimestamp(), updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(doc(w1, "jobRequests/job1"), {
      status: "completed", completedAt: serverTimestamp(), updatedAt: serverTimestamp(),
    }));

    // Review: one per completed job, by the job's customer only.
    await assertFails(setDoc(doc(w2, "reviews/job1"), {
      jobRequestId: "job1", customerId: "w2", workerId: "w1", rating: 5, text: "", createdAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(cust, "reviews/job1"), {
      jobRequestId: "job1", customerId: "cust", workerId: "w1", rating: 5, text: "Good work", createdAt: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(cust, "reviews/job1"), {
      jobRequestId: "job1", customerId: "cust", workerId: "w1", rating: 1, text: "Again", createdAt: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(doc(as("w2"), "reviews/job1")));
    await assertFails(getDoc(doc(testEnv.unauthenticatedContext().firestore(), "reviews/job1")));
    await assertSucceeds(deleteDoc(doc(as("root"), "reviews/job1")));
  });

  await test("customer can cancel; worker cannot complete a cancelled job", async () => {
    await seedCommon();
    const cust = as("cust");
    const batch = writeBatch(cust);
    batch.set(doc(cust, "jobRequests/job1"), job());
    batch.set(doc(cust, "jobPrivate/job1"), {
      customerId: "cust", geoPoint: point(), contactPhone: "9999999999",
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    await assertSucceeds(batch.commit());
    await assertSucceeds(updateDoc(doc(cust, "jobRequests/job1"), { status: "cancelled", updatedAt: serverTimestamp() }));
    await assertFails(setDoc(doc(as("w1"), "jobResponses/job1_w1"), response()));
    await assertFails(updateDoc(doc(as("w1"), "jobRequests/job1"), {
      status: "completed", completedAt: serverTimestamp(), updatedAt: serverTimestamp(),
    }));
  });

  // ---------------------------------------------------------------- enquiries, notifications, complaints, blocks
  await test("enquiry goes to an approved worker only; worker reply can share phone", async () => {
    await seedCommon();
    const cust = as("cust");
    await assertFails(setDoc(doc(cust, "enquiries/e1"), {
      customerId: "cust", workerId: "pending", message: "Hello", status: "open",
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(cust, "enquiries/e2"), {
      customerId: "cust", workerId: "w1", message: "Hello", status: "open",
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(doc(as("w1"), "enquiries/e2")));
    await assertFails(getDoc(doc(as("w2"), "enquiries/e2")));
    await assertFails(updateDoc(doc(as("w2"), "enquiries/e2"), { status: "declined", updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(as("w1"), "enquiries/e2"), {
      status: "replied", reply: "Call me", workerPhone: "9876543210", updatedAt: serverTimestamp(),
    }));
  });

  await test("notifications are private; complaints and blocks are private", async () => {
    await seedCommon();
    const w1 = as("w1");
    await assertSucceeds(setDoc(doc(w1, "notifications/n1"), {
      userId: "cust", fromUserId: "w1", title: "Response", body: "New reply", type: "response",
      relatedId: "job1", read: false, createdAt: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(doc(as("cust"), "notifications/n1")));
    await assertFails(getDoc(doc(as("w2"), "notifications/n1")));
    await assertSucceeds(updateDoc(doc(as("cust"), "notifications/n1"), { read: true }));
    await assertFails(updateDoc(doc(w1, "notifications/n1"), { read: false }));

    const cust = as("cust");
    await assertSucceeds(setDoc(doc(cust, "complaints/c1"), {
      reporterId: "cust", againstUserId: "w1", relatedId: "job1", reason: "Rude behaviour",
      details: "Test", status: "open", createdAt: serverTimestamp(),
    }));
    await assertFails(getDoc(doc(as("w2"), "complaints/c1")));
    await assertSucceeds(getDoc(doc(as("root"), "complaints/c1")));
    await assertSucceeds(updateDoc(doc(as("root"), "complaints/c1"), { status: "resolved" }));

    await assertSucceeds(setDoc(doc(cust, "blocks/b1"), { blockerId: "cust", blockedId: "w1", createdAt: serverTimestamp() }));
    await assertFails(getDoc(doc(as("w2"), "blocks/b1")));
    await assertFails(setDoc(doc(cust, "blocks/b2"), { blockerId: "w2", blockedId: "w1", createdAt: serverTimestamp() }));
    await assertSucceeds(deleteDoc(doc(cust, "blocks/b1")));
  });
} finally {
  await testEnv.cleanup();
}

const failed = results.filter((r) => !r.ok);
console.log(`\n${results.length - failed.length}/${results.length} tests passed`);
process.exit(failed.length ? 1 : 0);
