'use strict';

const crypto = require('node:crypto');
const { getApps, initializeApp } = require('firebase-admin/app');
const { FieldValue, Timestamp, getFirestore } = require('firebase-admin/firestore');
const { HttpsError, onCall } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const {
  B6ValidationError,
  DAY_MS,
  MAX_CODE_ATTEMPTS,
  codeMac,
  effectiveInviteState,
  equalHex,
  normalizeTaskNote,
  normalizeTaskTexts,
  publicTaskList,
  requireCode,
  requireDigest,
  requireOpaqueSecret,
  requireTaskStatus,
  sameTaskTexts,
  sha256,
} = require('./src/b6_domain');

const REGION = 'europe-central2';
const CODE_PEPPER = defineSecret('B6_CODE_PEPPER');
if (getApps().length === 0) initializeApp();
const db = getFirestore();

function callable(handler, { usesCodePepper = false } = {}) {
  const options = {
    region: REGION,
    enforceAppCheck: true,
    maxInstances: 10,
  };
  if (usesCodePepper) options.secrets = [CODE_PEPPER];

  return onCall(options, async (request) => {
    try {
      return await handler(request);
    } catch (error) {
      if (error instanceof HttpsError) throw error;
      if (error instanceof B6ValidationError) {
        throw new HttpsError('invalid-argument', error.message);
      }
      // Never log request payloads: they contain one-time secrets and task text.
      logger.error('B6 callable failed.', {
        errorName: error && error.name ? error.name : 'UnknownError',
      });
      throw new HttpsError('internal', 'The task-link service could not complete the request.');
    }
  });
}

function dataOf(request) {
  return request && request.data && typeof request.data === 'object'
    ? request.data
    : {};
}

function timestampMillis(value) {
  return value && typeof value.toMillis === 'function' ? value.toMillis() : 0;
}

function dateIso(value) {
  return value && typeof value.toDate === 'function'
    ? value.toDate().toISOString()
    : null;
}

function errorForInviteState(state) {
  if (state === 'revoked') return new HttpsError('permission-denied', 'This invite was revoked.');
  if (state === 'locked') return new HttpsError('resource-exhausted', 'This invite is locked.');
  if (state === 'expired') return new HttpsError('deadline-exceeded', 'This invite has expired.');
  return new HttpsError('permission-denied', 'This invite is not available.');
}

function assertActiveGuestSession(record, sessionSecret, nowMillis) {
  if (!record || record.state !== 'active') {
    throw errorForInviteState(record ? effectiveInviteState(record, nowMillis) : 'expired');
  }
  if (nowMillis >= timestampMillis(record.sessionExpiresAt)) {
    throw new HttpsError('deadline-exceeded', 'The guest session has expired.');
  }
  if (!equalHex(record.guestSessionHash, sha256(sessionSecret))) {
    throw new HttpsError('permission-denied', 'The guest session is not valid.');
  }
}

function ownerResponse(inviteId, record, nowMillis) {
  return {
    inviteId,
    state: effectiveInviteState(record, nowMillis),
    createdAt: dateIso(record.createdAt),
    redeemBy: dateIso(record.redeemBy),
    redeemedAt: dateIso(record.redeemedAt),
    sessionExpiresAt: dateIso(record.sessionExpiresAt),
    tasks: publicTaskList(record.tasks),
  };
}

exports.createB6TaskInvite = callable(async (request) => {
  const data = dataOf(request);
  const ownerSecret = requireOpaqueSecret(data.ownerSecret, 'ownerSecret');
  const inviteToken = requireOpaqueSecret(data.inviteToken, 'inviteToken');
  const code = requireCode(data.code);
  const taskTexts = normalizeTaskTexts(data.tasks);
  const ownerKeyHash = sha256(ownerSecret);
  const inviteId = sha256(inviteToken);
  const codeHash = codeMac(code, CODE_PEPPER.value());
  const nowMillis = Date.now();
  const now = Timestamp.fromMillis(nowMillis);
  const redeemBy = Timestamp.fromMillis(nowMillis + DAY_MS);
  const inviteRef = db.collection('b6TaskInvites').doc(inviteId);
  const ownerRef = db.collection('b6TaskOwners').doc(ownerKeyHash);

  const result = await db.runTransaction(async (transaction) => {
    const inviteSnapshot = await transaction.get(inviteRef);
    if (inviteSnapshot.exists) {
      const existing = inviteSnapshot.data();
      const sameOwner = existing.ownerKeyHash === ownerKeyHash;
      const sameTexts = sameTaskTexts(existing.tasks, taskTexts);
      const sameCode = existing.state !== 'pending' || equalHex(existing.codeHash, codeHash);
      if (!sameOwner || !sameTexts || !sameCode) {
        throw new HttpsError('already-exists', 'This invite token is already in use.');
      }
      if (!['pending', 'active'].includes(existing.state)) {
        throw errorForInviteState(effectiveInviteState(existing, nowMillis));
      }
      // Idempotent retry after a lost network response; the original expiry is unchanged.
      return ownerResponse(inviteId, existing, nowMillis);
    }

    const ownerSnapshot = await transaction.get(ownerRef);
    const activeInviteId = ownerSnapshot.exists
      ? ownerSnapshot.data().activeInviteId
      : null;
    if (typeof activeInviteId === 'string' && activeInviteId !== inviteId) {
      const activeRef = db.collection('b6TaskInvites').doc(activeInviteId);
      const activeSnapshot = await transaction.get(activeRef);
      if (activeSnapshot.exists) {
        const active = activeSnapshot.data();
        const currentState = effectiveInviteState(active, nowMillis);
        if (currentState === 'pending' || currentState === 'active') {
          throw new HttpsError(
            'failed-precondition',
            'This owner already has an invite that is still active.',
          );
        }
      }
    }

    const tasks = taskTexts.map((text) => ({
      id: crypto.randomUUID(),
      text,
      status: 'pending',
      note: '',
      updatedAt: now,
    }));

    transaction.create(inviteRef, {
      ownerKeyHash,
      state: 'pending',
      tasks,
      codeHash,
      failedCodeAttempts: 0,
      createdAt: now,
      redeemBy,
      redeemedAt: null,
      sessionExpiresAt: null,
      guestSessionHash: null,
      expireAt: redeemBy,
      updatedAt: now,
    });
    transaction.set(ownerRef, {
      activeInviteId: inviteId,
      expireAt: redeemBy,
      updatedAt: now,
    }, { merge: true });

    return ownerResponse(inviteId, {
      state: 'pending',
      tasks,
      createdAt: now,
      redeemBy,
      redeemedAt: null,
      sessionExpiresAt: null,
    }, nowMillis);
  });

  return result;
}, { usesCodePepper: true });

exports.claimB6TaskInvite = callable(async (request) => {
  const data = dataOf(request);
  const inviteToken = requireOpaqueSecret(data.inviteToken, 'inviteToken');
  const guestSessionSecret = requireOpaqueSecret(data.guestSessionSecret, 'guestSessionSecret');
  const code = requireCode(data.code);
  const inviteId = sha256(inviteToken);
  const sessionHash = sha256(guestSessionSecret);
  const submittedCodeHash = codeMac(code, CODE_PEPPER.value());
  const inviteRef = db.collection('b6TaskInvites').doc(inviteId);

  const result = await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(inviteRef);
    if (!snapshot.exists) return { error: 'unavailable' };
    const record = snapshot.data();
    const nowMillis = Date.now();

    // The guest creates and securely stores this session secret before the request,
    // so a retry after a lost response cannot consume the single-use invite twice.
    if (record.state === 'active' &&
        timestampMillis(record.sessionExpiresAt) > nowMillis &&
        equalHex(record.guestSessionHash, sessionHash)) {
      return {
        inviteId,
        state: 'active',
        sessionExpiresAt: dateIso(record.sessionExpiresAt),
        tasks: publicTaskList(record.tasks),
      };
    }

    const currentState = effectiveInviteState(record, nowMillis);
    if (currentState !== 'pending') return { error: currentState };
    if (nowMillis >= timestampMillis(record.redeemBy)) return { error: 'expired' };

    if (!equalHex(record.codeHash, submittedCodeHash)) {
      const attempts = (record.failedCodeAttempts || 0) + 1;
      const locked = attempts >= MAX_CODE_ATTEMPTS;
      transaction.update(inviteRef, {
        failedCodeAttempts: attempts,
        state: locked ? 'locked' : 'pending',
        updatedAt: Timestamp.fromMillis(nowMillis),
      });
      return {
        error: locked ? 'locked' : 'wrong-code',
        attemptsRemaining: Math.max(0, MAX_CODE_ATTEMPTS - attempts),
      };
    }

    const redeemedAt = Timestamp.fromMillis(nowMillis);
    const sessionExpiresAt = Timestamp.fromMillis(nowMillis + DAY_MS);
    transaction.update(inviteRef, {
      state: 'active',
      codeHash: FieldValue.delete(),
      failedCodeAttempts: 0,
      redeemedAt,
      sessionExpiresAt,
      guestSessionHash: sessionHash,
      expireAt: sessionExpiresAt,
      updatedAt: redeemedAt,
    });
    transaction.set(
      db.collection('b6TaskOwners').doc(record.ownerKeyHash),
      { expireAt: sessionExpiresAt, updatedAt: redeemedAt },
      { merge: true },
    );
    return {
      inviteId,
      state: 'active',
      sessionExpiresAt: sessionExpiresAt.toDate().toISOString(),
      tasks: publicTaskList(record.tasks),
    };
  });

  if (result.error === 'wrong-code') {
    throw new HttpsError(
      'permission-denied',
      `The access code is not correct. ${result.attemptsRemaining} attempts remain.`,
    );
  }
  if (result.error) {
    if (result.error === 'locked') throw errorForInviteState('locked');
    if (result.error === 'expired') throw errorForInviteState('expired');
    if (result.error === 'revoked') throw errorForInviteState('revoked');
    throw errorForInviteState('expired');
  }
  return result;
}, { usesCodePepper: true });

exports.getB6GuestTasks = callable(async (request) => {
  const data = dataOf(request);
  const inviteId = requireDigest(data.inviteId, 'inviteId');
  const guestSessionSecret = requireOpaqueSecret(data.guestSessionSecret, 'guestSessionSecret');
  const snapshot = await db.collection('b6TaskInvites').doc(inviteId).get();
  if (!snapshot.exists) throw errorForInviteState('expired');
  const record = snapshot.data();
  assertActiveGuestSession(record, guestSessionSecret, Date.now());
  return {
    inviteId,
    state: 'active',
    sessionExpiresAt: dateIso(record.sessionExpiresAt),
    tasks: publicTaskList(record.tasks),
  };
});

exports.updateB6GuestTask = callable(async (request) => {
  const data = dataOf(request);
  const inviteId = requireDigest(data.inviteId, 'inviteId');
  const guestSessionSecret = requireOpaqueSecret(data.guestSessionSecret, 'guestSessionSecret');
  if (typeof data.taskId !== 'string' || !/^[0-9a-f-]{36}$/.test(data.taskId)) {
    throw new B6ValidationError('taskId must be a UUID.');
  }
  const status = requireTaskStatus(data.status);
  const hasNote = Object.prototype.hasOwnProperty.call(data, 'note');
  const note = hasNote ? normalizeTaskNote(data.note) : null;
  const inviteRef = db.collection('b6TaskInvites').doc(inviteId);

  return db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(inviteRef);
    if (!snapshot.exists) throw errorForInviteState('expired');
    const record = snapshot.data();
    const nowMillis = Date.now();
    assertActiveGuestSession(record, guestSessionSecret, nowMillis);

    const taskIndex = record.tasks.findIndex((task) => task.id === data.taskId);
    if (taskIndex < 0) throw new HttpsError('not-found', 'The task was not found.');
    const updatedAt = Timestamp.fromMillis(nowMillis);
    const tasks = record.tasks.map((task, index) => index === taskIndex
      ? {
          ...task,
          status,
          ...(hasNote ? { note } : {}),
          updatedAt,
        }
      : task);
    transaction.update(inviteRef, { tasks, updatedAt });
    return {
      inviteId,
      state: 'active',
      sessionExpiresAt: dateIso(record.sessionExpiresAt),
      tasks: publicTaskList(tasks),
    };
  });
});

exports.getB6OwnerInvite = callable(async (request) => {
  const data = dataOf(request);
  const ownerSecret = requireOpaqueSecret(data.ownerSecret, 'ownerSecret');
  const ownerKeyHash = sha256(ownerSecret);
  const ownerSnapshot = await db.collection('b6TaskOwners').doc(ownerKeyHash).get();
  if (!ownerSnapshot.exists || typeof ownerSnapshot.data().activeInviteId !== 'string') {
    return { invite: null };
  }
  const inviteId = ownerSnapshot.data().activeInviteId;
  const inviteSnapshot = await db.collection('b6TaskInvites').doc(inviteId).get();
  if (!inviteSnapshot.exists || inviteSnapshot.data().ownerKeyHash !== ownerKeyHash) {
    return { invite: null };
  }
  return { invite: ownerResponse(inviteId, inviteSnapshot.data(), Date.now()) };
});

exports.revokeB6OwnerInvite = callable(async (request) => {
  const data = dataOf(request);
  const ownerSecret = requireOpaqueSecret(data.ownerSecret, 'ownerSecret');
  const ownerKeyHash = sha256(ownerSecret);
  const ownerRef = db.collection('b6TaskOwners').doc(ownerKeyHash);

  return db.runTransaction(async (transaction) => {
    const ownerSnapshot = await transaction.get(ownerRef);
    if (!ownerSnapshot.exists || typeof ownerSnapshot.data().activeInviteId !== 'string') {
      return { state: 'none' };
    }
    const inviteId = ownerSnapshot.data().activeInviteId;
    const inviteRef = db.collection('b6TaskInvites').doc(inviteId);
    const inviteSnapshot = await transaction.get(inviteRef);
    const now = Timestamp.now();
    if (inviteSnapshot.exists && inviteSnapshot.data().ownerKeyHash === ownerKeyHash) {
      transaction.update(inviteRef, {
        state: 'revoked',
        codeHash: FieldValue.delete(),
        guestSessionHash: FieldValue.delete(),
        revokedAt: now,
        updatedAt: now,
      });
    }
    transaction.set(ownerRef, { activeInviteId: null, updatedAt: now }, { merge: true });
    return { state: 'revoked' };
  });
});
