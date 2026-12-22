'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { newRoom, step, timeOf } = require('../web/model.js');

test('a bite completes before the snout can be wiped', () => {
  let s = step(newRoom(), 'berry', 0);
  assert.equal(step(s, 'sleep', 300), s);
  s = step(s, 'tick', 1480);
  assert.equal(s.pose, 'crumbs');
  assert.equal(step(s, 'pet', 1600).pose, 'smile');
  assert.equal(step(s, 'tick', 10480).pose, 'idle');
});

test('a focus round checks in and offers another full round', () => {
  let s = step(newRoom(), 'focus', 300);
  assert.equal(step(s, 'tick', 15299).pose, 'focus');
  s = step(s, 'tick', 15300);
  assert.equal(s.pose, 'curious');
  s = step(s, 'again', 17000);
  assert.equal(s.until, 32000);
  assert.equal(step(s, 'done', 17500).pose, 'smile');
});

test('sleeping and waking Pudge leave the care sample alone', () => {
  const start = newRoom('android');
  let s = step(start, 'sleep', 0);
  assert.equal(step(s, 'wake', 50).pose, 'tuck');
  s = step(s, 'tick', 1560);
  assert.equal(s.pose, 'sleep');
  s = step(step(s, 'wake', 1600), 'tick', 3160);
  assert.equal(s.pose, 'idle');
  assert.deepEqual(s.meals, start.meals);
  assert.equal(s.estimate, start.estimate);
  assert.equal(s.edit, null);
});

test('an explicit edit survives new evidence until released', () => {
  let s = step(newRoom('android'), 'care', 0);
  s = step(s, 'meal1', 1);
  s = step(s, 'earlier', 2);
  s = step(s, 'signal', 3);
  assert.equal(timeOf(s.edit), '22:45');
  assert.equal(timeOf(s.estimate), '23:20');
  assert.deepEqual(s.meals, [true, true, false]);
  assert.equal(step(s, 'auto', 4).edit, null);
  assert.deepEqual(newRoom('android').meals, [true, false, false]);
});

test('a queued treat occupies exactly one slot', () => {
  let s = step(newRoom('web'), 'link', 0);
  s = step(s, 'matcha', 1);
  s = step(s, 'berry', 2);
  assert.equal(s.queued, 'matcha');
  assert.equal(s.delivered, 0);
  s = step(s, 'link', 3);
  assert.equal(s.queued, null);
  assert.equal(s.pose, 'matcha');
  assert.equal(step(s, 'link', 4).delivered, 1);
  s = step(step(s, 'link', 2000), 'link', 2100);
  assert.equal(s.delivered, 1);
});
