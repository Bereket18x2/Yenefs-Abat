"use strict";

const {randomUUID} = require("node:crypto");
const {FieldValue, Timestamp} = require("firebase-admin/firestore");

const PAGE = 100;
const HOUR = 3600000;
const DAY = 24 * HOUR;
const later = ms => Timestamp.fromMillis(Date.now() + ms);

function recent(authTime, now = Math.floor(Date.now() / 1000)) {
  return Number.isSafeInteger(authTime) && authTime <= now && now - authTime <= 300;
}

// The UID lock and opaque receipt reservation are committed together.
async function enqueue(db, uid, receiptId = randomUUID()) {
  const lock = db.collection("deletions").doc(uid);
  const receipt = db.collection("deletionReceipts").doc(receiptId);
  const batch = db.batch();
  batch.create(lock, {receiptId, nextRun:later(0)});
  batch.create(receipt, {status:"pending"});
  batch.delete(db.collection("users").doc(uid));
  try {
    await batch.commit();
    return receiptId;
  } catch (error) {
    // Concurrent submissions share a single winning create. The stored ID
    // also resolves an ambiguous commit acknowledgement on a later retry.
    const existing = await lock.get();
    if (existing.exists) return existing.get("receiptId");
    if (error.code === 6 && (await receipt.get()).exists) return null;
    throw error;
  }
}

async function deletePage(db, query) {
  const page = await query.limit(PAGE).get();
  if (page.empty) return false;
  const batch = db.batch();
  for (const doc of page.docs) batch.delete(doc.ref);
  await batch.commit();
  return true;
}

// Empty groups cannot accept new members. Keep the parent until all child
// writes finish, so an interrupted purge can always rediscover it.
async function purgeEmpty(db, ref) {
  const group = await ref.get();
  if (!group.exists || group.get("memberUids")?.length !== 0) return;
  while (await deletePage(db, ref.collection("prayerRequests"))) {}
  while (await deletePage(db, db.collection("inviteCodes").where("familyId", "==", ref.id))) {}
  await ref.delete();
}

async function detach(db, ref, uid) {
  await db.runTransaction(async tx => {
    const group = (await tx.get(ref)).data();
    if (!group) return;
    const remaining = group.memberUids.filter(id => id !== uid);
    if (remaining.length === group.memberUids.length && group.createdBy !== uid) return;
    if (group.inviteCode) tx.delete(db.collection("inviteCodes").doc(group.inviteCode));
    if (!remaining.length)
      tx.update(db.collection("deletions").doc(uid), {emptyFamilies:FieldValue.arrayUnion(ref.id)});
    tx.update(ref, {memberUids:remaining, createdBy:remaining.includes(group.createdBy)
      ? group.createdBy : remaining[0] ?? null, inviteCode:""});
  });
}

// Each call consumes at most one matching page. Completed work disappears
// from subsequent queries. No client or worker-held cursor is required.
async function advance(db, auth, uid) {
  const job = db.collection("deletions").doc(uid);
  const snapshot = await job.get();
  if (!snapshot.exists || snapshot.get("expiresAt")) return false;
  const families = db.collection("families");
  const empty = snapshot.get("emptyFamilies")?.[0];
  if (empty) {
    await purgeEmpty(db, families.doc(empty));
    await job.update({emptyFamilies:FieldValue.arrayRemove(empty)});
    return true;
  }
  for (const [field, op] of [["memberUids","array-contains"], ["createdBy","=="]]) {
    const page = await families.where(field, op, uid).limit(10).get();
    if (!page.empty) {
      for (const doc of page.docs) await detach(db, doc.ref, uid);
      return true;
    }
  }
  const prayers = db.collectionGroup("prayerRequests");
  if (await deletePage(db, prayers.where("authorUid","==",uid))) return true;
  const reactions = await prayers.where("prayedByUids","array-contains",uid).limit(PAGE).get();
  if (!reactions.empty) {
    await db.runTransaction(async tx => {
      const docs = await tx.getAll(...reactions.docs.map(d => d.ref));
      for (const doc of docs) {
        if (doc.exists && doc.get("prayedByUids")?.includes(uid))
          tx.update(doc.ref,{prayedByUids:FieldValue.arrayRemove(uid)});
      }
    });
    return true;
  }
  const quotas = db.collection("requestLimits").doc(uid);
  if (await deletePage(db, quotas.collection("limits"))) return true;
  await quotas.delete();
  try { await auth.deleteUser(uid); }
  catch (error) { if (error.code !== "auth/user-not-found") throw error; }
  await db.runTransaction(async tx => {
    const current = await tx.get(job);
    if (!current.exists || current.get("expiresAt") || current.get("emptyFamilies")?.length) return;
    tx.update(db.collection("deletionReceipts").doc(current.get("receiptId")), {
      status:"complete", expiresAt:later(7 * DAY)
    });
    // Even an already-issued Firestore ID token cannot recreate the profile.
    tx.set(job,{receiptId:current.get("receiptId"), expiresAt:later(2 * HOUR)});
  });
  return false;
}

// Walk pre-expiry indexes too. Recheck both sides transactionally so a
// concurrent rotation cannot accidentally remove a newly issued mapping.
async function sweepInvites(db) {
  const cursor = db.doc("maintenance/invites");
  const after = (await cursor.get()).get("after");
  let query = db.collection("inviteCodes").orderBy("__name__").limit(PAGE);
  if (after) query = query.startAfter(after);
  const page = await query.get();
  for (const doc of page.docs) {
    await db.runTransaction(async tx => {
      const invite = (await tx.get(doc.ref)).data();
      if (!invite) return;
      const family = typeof invite.familyId === "string" && /^[A-Za-z0-9]{20}$/.test(invite.familyId)
        ? db.collection("families").doc(invite.familyId) : null;
      const group = family && (await tx.get(family)).data();
      if (group?.memberUids?.length && group.inviteCode === doc.id &&
          invite.expiresAt instanceof Timestamp && invite.expiresAt.toMillis() > Date.now()) return;
      tx.delete(doc.ref);
      if (group?.inviteCode === doc.id) tx.update(family,{inviteCode:""});
    });
  }
  await cursor.set({after:page.size === PAGE ? page.docs.at(-1).id : null});
}

async function maintain(db, auth) {
  const now = Timestamp.now();
  const jobs = await db.collection("deletions").where("nextRun","<=",now).limit(20).get();
  let failures = 0;
  for (const job of jobs.docs) {
    try {
      // Persist a short retry delay before work. A crash releases itself.
      await db.runTransaction(async tx => {
        const current = await tx.get(job.ref);
        if (current.get("nextRun")) tx.update(job.ref,{nextRun:later(60000)});
      });
      for (let i = 0; i < 6 && await advance(db,auth,job.id); i++) {}
    } catch { failures++; }
  }
  for (const name of ["deletions","deletionReceipts"]) {
    await deletePage(db, db.collection(name).where("expiresAt","<=",now));
  }
  await sweepInvites(db);
  if (failures) throw Error("Account cleanup requires retry");
}

module.exports = {recent, enqueue, advance, maintain, purgeEmpty};
