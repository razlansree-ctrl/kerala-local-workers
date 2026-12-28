#!/usr/bin/env node
// Checks the seed data and the Firebase config files. Needs no account or key.
// Run: npm run validate:data

import { readFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const errors = [];

const fail = (message) => errors.push(message);

async function readJson(relativePath) {
  const text = await readFile(path.join(root, relativePath), "utf8");
  try {
    return JSON.parse(text);
  } catch (error) {
    fail(`${relativePath}: not valid JSON (${error.message})`);
    return null;
  }
}

const DISTRICTS = [
  "kollam", "thiruvananthapuram", "pathanamthitta", "alappuzha", "kottayam", "idukki",
  "ernakulam", "thrissur", "palakkad", "malappuram", "kozhikode", "wayanad", "kannur", "kasaragod",
];

const CATEGORIES = [
  "plumber", "electrician", "painter", "welder", "cleaner", "aluminium-fabricator",
  "carpenter", "mason", "construction-worker", "mechanic", "ac-technician", "gardener",
  "tailor", "other-skilled", "other-unskilled",
];

const SLUG = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const MALAYALAM = /[\u0D00-\u0D7F]/;
const KERALA_BOX = { minLat: 8.0, maxLat: 13.0, minLng: 74.5, maxLng: 77.6 };

const isPoint = (point) =>
  !!point &&
  typeof point.latitude === "number" &&
  typeof point.longitude === "number" &&
  Number.isFinite(point.latitude) &&
  Number.isFinite(point.longitude);

const inKerala = (point) =>
  isPoint(point) &&
  point.latitude >= KERALA_BOX.minLat &&
  point.latitude <= KERALA_BOX.maxLat &&
  point.longitude >= KERALA_BOX.minLng &&
  point.longitude <= KERALA_BOX.maxLng;

const [categories, districts, localities, firebaseJson, indexes] = await Promise.all([
  readJson("data/categories.json"),
  readJson("data/districts.json"),
  readJson("data/localities.json"),
  readJson("firebase.json"),
  readJson("firestore.indexes.json"),
]);

// ---------- categories ----------
if (Array.isArray(categories)) {
  const ids = categories.map((c) => c.id);
  const orders = new Set();
  const seen = new Set();

  for (const item of categories) {
    const label = `categories/${item.id}`;
    if (!SLUG.test(item.id ?? "")) fail(`${label}: id must be a lowercase slug`);
    if (seen.has(item.id)) fail(`${label}: duplicate id`);
    seen.add(item.id);
    if (!CATEGORIES.includes(item.id)) fail(`${label}: not in the 15 required professions`);

    for (const field of ["nameEnglish", "nameMalayalam", "icon"]) {
      if (typeof item[field] !== "string" || !item[field].trim()) fail(`${label}: empty ${field}`);
    }
    if (typeof item.nameMalayalam === "string" && !MALAYALAM.test(item.nameMalayalam)) {
      fail(`${label}: nameMalayalam has no Malayalam characters`);
    }
    if (!Number.isInteger(item.order) || item.order < 1) fail(`${label}: order must be a positive integer`);
    if (orders.has(item.order)) fail(`${label}: duplicate order ${item.order}`);
    orders.add(item.order);
    if (typeof item.active !== "boolean") fail(`${label}: active must be true or false`);
  }

  for (const id of CATEGORIES) {
    if (!seen.has(id)) fail(`categories: missing "${id}"`);
  }
  if (categories.length !== CATEGORIES.length) {
    fail(`categories: expected ${CATEGORIES.length}, found ${categories.length}`);
  }
  for (let n = 1; n <= categories.length; n++) {
    if (!orders.has(n)) fail(`categories: order ${n} is missing`);
  }
} else if (categories !== null) {
  fail("categories.json: must be an array");
}

// ---------- districts ----------
const districtIds = new Set();
if (Array.isArray(districts)) {
  for (const district of districts) {
    const label = `districts/${district.id}`;
    if (!SLUG.test(district.id ?? "")) fail(`${label}: id must be a lowercase slug`);
    if (districtIds.has(district.id)) fail(`${label}: duplicate id`);
    districtIds.add(district.id);
    if (!DISTRICTS.includes(district.id)) fail(`${label}: not a Kerala district id`);

    for (const field of ["nameEnglish", "nameMalayalam"]) {
      if (typeof district[field] !== "string" || !district[field].trim()) fail(`${label}: empty ${field}`);
    }
    if (typeof district.nameMalayalam === "string" && !MALAYALAM.test(district.nameMalayalam)) {
      fail(`${label}: nameMalayalam has no Malayalam characters`);
    }
    if (!inKerala(district.geoPoint)) fail(`${label}: geoPoint missing or outside Kerala`);
  }
  for (const id of DISTRICTS) {
    if (!districtIds.has(id)) fail(`districts: missing "${id}"`);
  }
} else if (districts !== null) {
  fail("districts.json: must be an array");
}

// ---------- localities ----------
const localityCounts = new Map();
const localityIds = new Set();
if (Array.isArray(localities)) {
  for (const locality of localities) {
    const label = `localities/${locality.id}`;
    if (!SLUG.test(locality.id ?? "")) fail(`${label}: id must be a lowercase slug`);
    if (localityIds.has(locality.id)) fail(`${label}: duplicate id`);
    localityIds.add(locality.id);

    if (!districtIds.has(locality.districtId)) fail(`${label}: unknown districtId "${locality.districtId}"`);
    if (!String(locality.id).startsWith(`${locality.districtId}-`)) {
      fail(`${label}: id must start with "${locality.districtId}-"`);
    }
    for (const field of ["nameEnglish", "nameMalayalam"]) {
      if (typeof locality[field] !== "string" || !locality[field].trim()) fail(`${label}: empty ${field}`);
    }
    if (typeof locality.nameMalayalam === "string" && !MALAYALAM.test(locality.nameMalayalam)) {
      fail(`${label}: nameMalayalam has no Malayalam characters`);
    }
    if (!inKerala(locality.geoPoint)) fail(`${label}: geoPoint missing or outside Kerala`);

    localityCounts.set(locality.districtId, (localityCounts.get(locality.districtId) ?? 0) + 1);
  }

  for (const id of districtIds) {
    if (!localityCounts.get(id)) fail(`localities: district "${id}" has no locality`);
  }
  if (!localityIds.has("kollam-kundara")) fail('localities: launch area "kollam-kundara" (Kundara) is missing');
} else if (localities !== null) {
  fail("localities.json: must be an array");
}

// ---------- Firebase config (free plan: no Functions, no Storage) ----------
if (firebaseJson) {
  if (firebaseJson.firestore?.rules !== "firestore.rules") fail("firebase.json: firestore.rules is not set");
  if (firebaseJson.firestore?.indexes !== "firestore.indexes.json") fail("firebase.json: firestore.indexes is not set");
  if (firebaseJson.functions) fail("firebase.json: remove the functions block (Cloud Functions need the paid Blaze plan)");
  if (firebaseJson.storage) fail("firebase.json: remove the storage block (Cloud Storage needs the paid Blaze plan)");
}
if (indexes && !Array.isArray(indexes.indexes)) {
  fail("firestore.indexes.json: indexes must be an array");
}

// ---------- report ----------
if (errors.length > 0) {
  console.error(`FAILED: ${errors.length} problem(s)`);
  for (const error of errors) console.error(`  - ${error}`);
  process.exit(1);
}

console.log("OK - seed data and config are valid");
console.log(`  categories: ${categories.length}`);
console.log(`  districts:  ${districts.length}`);
console.log(`  localities: ${localities.length}`);
const perDistrict = [...districtIds].map((id) => `${id}=${localityCounts.get(id)}`).join(", ");
console.log(`  localities per district: ${perDistrict}`);
console.log(`  composite indexes: ${indexes.indexes.length} (pilot queries use automatic indexes only)`);
