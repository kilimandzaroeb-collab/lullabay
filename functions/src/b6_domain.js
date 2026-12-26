'use strict';

const crypto = require('node:crypto');

const DAY_MS = 24 * 60 * 60 * 1000;
const TASK_COUNT = 3;
const TASK_TEXT_MAX = 120;
const NOTE_TEXT_MAX = 240;
const MAX_CODE_ATTEMPTS = 5;

const SECRET_RE = /^[A-Za-z0-9_-]{43}$/;
const DIGEST_RE = /^[a-f0-9]{64}$/;
const CODE_RE = /^[0-9]{8}$/;
const CONTROL_CHARS_RE = /[\u0000-\u001F\u007F]/;
const NOTE_CONTROL_CHARS_RE = /[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/;
const TASK_STATUSES = new Set(['pending', 'completed', 'skipped']);

class B6ValidationError extends Error {
  constructor(message) {
    super(message);
    this.name = 'B6ValidationError';
  }
}

function requireOpaqueSecret(value, label) {
  if (typeof value !== 'string' || !SECRET_RE.test(value)) {
    throw new B6ValidationError(`${label} must be a 32-byte base64url secret.`);
  }
  return value;
}

function requireDigest(value, label) {
  if (typeof value !== 'string' || !DIGEST_RE.test(value)) {
    throw new B6ValidationError(`${label} must be a SHA-256 hex digest.`);
  }
  return value;
}

function requireCode(value) {
  if (typeof value !== 'string' || !CODE_RE.test(value)) {
    throw new B6ValidationError('The separate access code must contain 8 digits.');
  }
  return value;
}

function normalizeTaskTexts(value) {
  if (!Array.isArray(value) || value.length !== TASK_COUNT) {
    throw new B6ValidationError(`Exactly ${TASK_COUNT} task texts are required.`);
  }

  return value.map((item, index) => {
    if (typeof item !== 'string') {
      throw new B6ValidationError(`Task ${index + 1} must be text.`);
    }
    const text = item.trim();
    if (text.length === 0 || text.length > TASK_TEXT_MAX) {
      throw new B6ValidationError(
        `Task ${index + 1} must contain 1-${TASK_TEXT_MAX} characters.`,
      );
    }
    if (CONTROL_CHARS_RE.test(text)) {
      throw new B6ValidationError(`Task ${index + 1} contains a control character.`);
    }
    return text;
  });
}

function normalizeTaskNote(value) {
  if (typeof value !== 'string') {
    throw new B6ValidationError('The task note must be text.');
  }
  const note = value.trim();
  if (note.length > NOTE_TEXT_MAX) {
    throw new B6ValidationError(`A task note may contain at most ${NOTE_TEXT_MAX} characters.`);
  }
  if (NOTE_CONTROL_CHARS_RE.test(note)) {
    throw new B6ValidationError('The task note contains an unsupported control character.');
  }
  return note;
}

function requireTaskStatus(value) {
  if (typeof value !== 'string' || !TASK_STATUSES.has(value)) {
    throw new B6ValidationError('Task status must be pending, completed, or skipped.');
  }
  return value;
}

function sha256(value) {
  return crypto.createHash('sha256').update(value, 'utf8').digest('hex');
}

function codeMac(code, pepper) {
  requireCode(code);
  if (typeof pepper !== 'string' || Buffer.byteLength(pepper, 'utf8') < 32) {
    throw new Error('B6_CODE_PEPPER must be set to a secret of at least 32 bytes.');
  }
  return crypto.createHmac('sha256', pepper).update(code, 'utf8').digest('hex');
}

function equalHex(left, right) {
  if (typeof left !== 'string' || typeof right !== 'string') return false;
  if (!DIGEST_RE.test(left) || !DIGEST_RE.test(right)) return false;
  return crypto.timingSafeEqual(Buffer.from(left, 'hex'), Buffer.from(right, 'hex'));
}

function sameTaskTexts(tasks, texts) {
  return Array.isArray(tasks) &&
    tasks.length === texts.length &&
    tasks.every((task, index) => task && task.text === texts[index]);
}

function publicTaskList(tasks) {
  if (!Array.isArray(tasks)) return [];
  return tasks.map((task) => ({
    id: task.id,
    text: task.text,
    status: task.status,
    note: typeof task.note === 'string' ? task.note : '',
    updatedAt: task.updatedAt && typeof task.updatedAt.toDate === 'function'
      ? task.updatedAt.toDate().toISOString()
      : null,
  }));
}

function effectiveInviteState(record, nowMillis) {
  if (record.state === 'revoked') return 'revoked';
  if (record.state === 'locked') return 'locked';
  if (record.state === 'pending') {
    const redeemBy = record.redeemBy && typeof record.redeemBy.toMillis === 'function'
      ? record.redeemBy.toMillis()
      : 0;
    return nowMillis >= redeemBy ? 'expired' : 'pending';
  }
  if (record.state === 'active') {
    const sessionExpiresAt = record.sessionExpiresAt &&
        typeof record.sessionExpiresAt.toMillis === 'function'
      ? record.sessionExpiresAt.toMillis()
      : 0;
    return nowMillis >= sessionExpiresAt ? 'expired' : 'active';
  }
  return 'expired';
}

module.exports = {
  B6ValidationError,
  CODE_RE,
  DAY_MS,
  DIGEST_RE,
  MAX_CODE_ATTEMPTS,
  NOTE_TEXT_MAX,
  SECRET_RE,
  TASK_COUNT,
  TASK_STATUSES,
  TASK_TEXT_MAX,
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
};
