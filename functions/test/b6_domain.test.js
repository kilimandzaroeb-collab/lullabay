'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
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
} = require('../src/b6_domain');

const secret = (character = 'a') => character.repeat(43);
const fakeTimestamp = (millis) => ({ toMillis: () => millis, toDate: () => new Date(millis) });

test('B6 link, owner, and session secrets must be 32-byte base64url strings', () => {
  assert.equal(requireOpaqueSecret(secret(), 'token'), secret());
  assert.throws(() => requireOpaqueSecret('too-short', 'token'), B6ValidationError);
  assert.throws(() => requireOpaqueSecret(`${secret()}=`, 'token'), B6ValidationError);
});

test('invite ids are SHA-256 hex digests and codes are exactly eight digits', () => {
  const digest = sha256(secret());
  assert.equal(requireDigest(digest, 'inviteId'), digest);
  assert.throws(() => requireDigest('z'.repeat(64), 'inviteId'), B6ValidationError);
  assert.equal(requireCode('12345678'), '12345678');
  assert.throws(() => requireCode('1234567'), B6ValidationError);
  assert.throws(() => requireCode('1234ABCD'), B6ValidationError);
});

test('exactly three non-empty task texts are normalized and length-limited', () => {
  assert.deepEqual(
    normalizeTaskTexts(['  Przynieś wodę  ', 'Pomóż z obiadem', 'Zadzwoń później']),
    ['Przynieś wodę', 'Pomóż z obiadem', 'Zadzwoń później'],
  );
  assert.throws(() => normalizeTaskTexts(['one', 'two']), B6ValidationError);
  assert.throws(() => normalizeTaskTexts(['one', 'two', '   ']), B6ValidationError);
  assert.throws(() => normalizeTaskTexts(['x'.repeat(121), 'two', 'three']), B6ValidationError);
  assert.throws(() => normalizeTaskTexts(['one\ntwo', 'two', 'three']), B6ValidationError);
});

test('guest notes allow up to 240 characters and preserve ordinary newlines', () => {
  assert.equal(normalizeTaskNote('  Przyjdę po pracy.  '), 'Przyjdę po pracy.');
  assert.equal(normalizeTaskNote('pierwsza linia\ndruga linia'), 'pierwsza linia\ndruga linia');
  assert.equal(normalizeTaskNote('x'.repeat(240)).length, 240);
  assert.throws(() => normalizeTaskNote('x'.repeat(241)), B6ValidationError);
  assert.throws(() => normalizeTaskNote('a\u0000b'), B6ValidationError);
});

test('only the three expected guest status values are accepted', () => {
  assert.equal(requireTaskStatus('pending'), 'pending');
  assert.equal(requireTaskStatus('completed'), 'completed');
  assert.equal(requireTaskStatus('skipped'), 'skipped');
  assert.throws(() => requireTaskStatus('deleted'), B6ValidationError);
});

test('the short code is HMACed with a server pepper and compared as fixed-size hex', () => {
  const pepper = 'test-pepper-'.repeat(4);
  const first = codeMac('12345678', pepper);
  const same = codeMac('12345678', pepper);
  const different = codeMac('87654321', pepper);
  assert.equal(first.length, 64);
  assert.equal(equalHex(first, same), true);
  assert.equal(equalHex(first, different), false);
  assert.equal(equalHex(first, 'not-a-digest'), false);
  assert.throws(() => codeMac('12345678', 'short'), /B6_CODE_PEPPER/);
});

test('task comparison ignores unrelated response fields but preserves exact text', () => {
  const tasks = [{ id: 'one', text: 'A', status: 'completed' }, { id: 'two', text: 'B' }, { id: 'three', text: 'C' }];
  assert.equal(sameTaskTexts(tasks, ['A', 'B', 'C']), true);
  assert.equal(sameTaskTexts(tasks, ['A', 'B', 'different']), false);
  assert.equal(sameTaskTexts([], ['A', 'B', 'C']), false);
});

test('owner-facing invite state changes at the server-side deadlines', () => {
  const now = 1000000;
  assert.equal(effectiveInviteState({ state: 'pending', redeemBy: fakeTimestamp(now + 1) }, now), 'pending');
  assert.equal(effectiveInviteState({ state: 'pending', redeemBy: fakeTimestamp(now) }, now), 'expired');
  assert.equal(effectiveInviteState({ state: 'active', sessionExpiresAt: fakeTimestamp(now + 1) }, now), 'active');
  assert.equal(effectiveInviteState({ state: 'active', sessionExpiresAt: fakeTimestamp(now) }, now), 'expired');
  assert.equal(effectiveInviteState({ state: 'locked' }, now), 'locked');
  assert.equal(effectiveInviteState({ state: 'revoked' }, now), 'revoked');
});

test('public task payload is allow-listed and omits server-only fields', () => {
  const result = publicTaskList([{
    id: 'task-1',
    text: 'Przynieś wodę',
    status: 'pending',
    note: '',
    ownerKeyHash: 'must-not-leak',
    codeHash: 'must-not-leak',
    updatedAt: fakeTimestamp(1000),
  }]);
  assert.deepEqual(result, [{
    id: 'task-1',
    text: 'Przynieś wodę',
    status: 'pending',
    note: '',
    updatedAt: new Date(1000).toISOString(),
  }]);
});

test('security constants retain 24-hour windows and a bounded PIN attempt count', () => {
  assert.equal(DAY_MS, 24 * 60 * 60 * 1000);
  assert.equal(MAX_CODE_ATTEMPTS, 5);
});
