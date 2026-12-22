'use strict';

// In-memory demonstration. The host supplies elapsed milliseconds, never the wall clock.
function newRoom(mode = 'desktop') {
  return {
    mode, phase: { desktop: 1, android: 0, web: 2 }[mode], pose: 'idle',
    until: null, line: { desktop: 'Hi, you!', android: 'Good morning!', web: 'Snack delivery?' }[mode],
    care: false, meals: [true, false, false], estimate: 1380, edit: null,
    linked: true, queued: null, delivered: 0,
  };
}

const snacks = { biscuit: 'Biscuit', matcha: 'Matcha', berry: 'Berry tart', ice: 'Ice cream' };
const busy = state => ['tuck', 'wake', 'pet', 'smile', ...Object.keys(snacks)].includes(state.pose);
const timeOf = m => Math.floor(m / 60) + ':' + String(m % 60).padStart(2, '0');

function step(s, action, now) {
  function show(pose, line, duration = 0) {
    return { ...s, pose, line, until: duration ? now + duration : null };
  }
  function deliver(food) {
    return { ...show(food, snacks[food] + ' received!', 1480),
      linked: true, queued: null, delivered: s.delivered + 1 };
  }
  if (s.until !== null && now >= s.until) {
    if (s.pose === 'berry' && s.mode === 'desktop') s = show('crumbs', 'A little jam?', 9000);
    else if (s.pose === 'focus') s = show('curious', 'How did it go?');
    else if (s.pose === 'tuck') s = show('sleep', 'Snork…');
    else s = show('idle', s.pose === 'crumbs' ? 'All clean!' : 'Right here.');
  }
  if (action === 'tick' || busy(s)) return s;
  if (action === 'phase' && s.pose !== 'sleep') return { ...s, phase: (s.phase + 1) % 4 };
  if (s.mode === 'android') {
    if (action === 'care') return { ...s, care: !s.care };
    if (s.care) {
      if (/^meal[012]$/.test(action)) return { ...s,
        meals: s.meals.map((v, i) => i === Number(action.at(-1)) ? !v : v) };
      if (action === 'earlier' || action === 'later') {
        const edited = (s.edit ?? s.estimate) + (action === 'earlier' ? -15 : 15);
        return { ...s, edit: Math.max(1350, Math.min(1425, edited)) };
      }
      if (action === 'signal') return { ...s, estimate: 1400 };
      if (action === 'auto') return { ...s, edit: null };
      return s;
    }
  }
  if (s.pose === 'sleep') return action === 'wake' ? show('wake', 'There you are!', 1560) : s;
  if (s.pose === 'focus' || s.pose === 'curious') {
    if (action === 'done') return show('smile', 'Nice work!', 1420);
    if (action === 'check') return show('curious', 'How did it go?');
    if (action === 'again') return show('focus', 'I’ll keep watch.', 15000);
    return s;
  }
  if (s.mode === 'web') {
    if (action === 'link') {
      if (s.queued) return deliver(s.queued);
      return { ...s, linked: !s.linked, line: s.linked ? 'Waiting for a link.' : 'Back online!' };
    }
    if (Object.hasOwn(snacks, action) && !s.queued) {
      if (s.linked) return deliver(action);
      return { ...s, queued: action, line: 'Saved one for later.' };
    }
  }
  if (s.pose === 'crumbs') return ['wipe', 'pet'].includes(action) ? show('smile', 'All clean!', 1420) : s;
  if (action === 'pet' && !s.queued) return show('pet', 'That tickles!', 1280);
  if (action === 'focus' && s.mode === 'desktop') return show('focus', 'I’ll keep watch.', 15000);
  if (action === 'berry' && s.mode !== 'web') return show('berry', 'Tiny tart!', 1480);
  if (action === 'sleep' && s.mode !== 'web') return show('tuck', 'Five more minutes…', 1560);
  return s;
}

if (typeof module !== 'undefined') module.exports = { newRoom, step, timeOf };
