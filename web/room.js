'use strict';
const $ = selector => document.querySelector(selector);
const phases = ['Dawn', 'Day', 'Dusk', 'Night'];
const durations = {
  idle: 1100, pet: 1280, crumbs: 1100, smile: 1420, focus: 1720, curious: 1480,
  tuck: 1560, sleep: 3520, wake: 1560
};
const pig = $('#pet');
let scene = newRoom();
let paused = matchMedia('(prefers-reduced-motion: reduce)').matches;
let previousPose, animation;
for (const name of [...Object.keys(durations), ...Object.keys(snacks)]) {
  const img = new Image();
  img.src = 'art/' + name + '.png';
}

function animate(pose) {
  animation?.cancel();
  pig.className = 'pig ' + pose;
  const n = ['idle','crumbs'].includes(pose) ? 6 : 8;
  const columns = pose === 'idle' ? 6 : 8;
  const frames = Array.from({length:n}, (_, i) => ({
    backgroundPosition: (100 * i / (columns - 1)) + '% 0%', offset: i/n,
    easing: 'steps(1, end)'
  }));
  frames.push({ ...frames[n - 1], offset:1 });
  animation = pig.animate(frames, {
    duration: durations[pose] || 1480, iterations: busy(scene) ? 1 : Infinity, fill:'forwards'
  });
  if (paused) animation.pause();
}

function key(action, label, icon = '', style = '', disabled = false, pressed = null) {
  const b = document.createElement('button');
  b.className = style === 'link' ? style : 'key ' + style;
  b.dataset.action = action;
  if (icon) {
    const glyph = document.createElement('i');
    glyph.className = 'glyph ' + icon;
    glyph.setAttribute('aria-hidden', 'true');
    b.append(glyph);
  }
  b.append(label);
  b.disabled = disabled || busy(scene);
  if (pressed !== null) b.setAttribute('aria-pressed', pressed);
  return b;
}

function row(...elements) {
  const group = document.createElement('div');
  group.className = 'row';
  group.append(...elements);
  return group;
}

function controls(s) {
  if (s.care) {
    const m = s.edit ?? s.estimate;
    return [
      row(...['Breakfast','Lunch','Dinner'].map((meal,i) =>
        key('meal' + i, (s.meals[i] ? '✓ ' : '') + meal, '', 'compact', false, s.meals[i]))),
      row(key('earlier','−15 min','','compact', m <= 1350),
        (s.edit === null ? 'Estimate ' : 'Edited ') + timeOf(m),
        key('later','+15 min','','compact', m >= 1425)),
      row(key('signal','Later estimate','','link',s.estimate === 1400),
        key('auto','Use estimate','','link',s.edit === null),key('care','Back to room','','link')),
      'Fictional night · Bedtime 22:30 · Estimate ' + timeOf(s.estimate) + '. A correction takes priority.'
    ];
  }
  if (s.mode === 'web') {
    return [
      row(...Object.keys(snacks).map((food, i) =>
        key(food,snacks[food],['cookie','cake','berry-icon','icecream'][i],'compact',!!s.queued))),
      row(key('link',s.linked ? 'Pause link' : 'Reconnect','','compact'), 'Delivered · ' + s.delivered),
      s.queued ? snacks[s.queued] + ' queued. Reconnect to deliver it once.' :
        (s.linked ? 'Simulated link. Pause it, then send a snack to the desktop.' : 'Link paused. Pick a treat to hold for later.')
    ];
  }
  if (s.pose === 'crumbs') return [key('wipe','Wipe snout','love','primary'), 'Tap Pudge to wipe the jam, or wait for it to fade.'];
  if (s.pose === 'sleep' || s.pose === 'tuck') return [key('wake','Wake Pudge','bolt','primary'), 'A nap for Pudge leaves the Care timeline untouched.'];
  if (s.pose === 'focus') return [key('check','Check in','bolt','primary'), key('done','Done','love'), 'A 15-second focus session. No window tracking.'];
  if (s.pose === 'curious') return [key('done','Done','love','primary'), key('again','Keep going','bolt'), 'Finish here or start another 15 seconds.'];
  return [
    key('berry','Berry tart','berry-icon','primary'),
    s.mode === 'desktop' ? key('focus','Focus','bolt') : key('care','Care','calendar'),
    key('sleep','Sleep','moon'),
    s.mode === 'desktop' ? 'Tap Pudge to pet him, or share a tart and wipe his snout.' :
      'Change the light above, or open Care to edit a fictional day.'
  ];
}

function render() {
  const s = scene;
  const phase = phases[['sleep','tuck'].includes(s.pose) ? 3 : s.phase];
  $('.room').className = 'room ' + phase.toLowerCase();
  $('#phase').textContent = phase;
  $('#phase').disabled = busy(s) || s.pose === 'sleep';
  $('#title').textContent = {desktop:'Desktop',android:s.care?'Android · Care':'Android',web:'Web'}[s.mode];
  if (s.pose !== previousPose) {
    animate(s.pose);
    previousPose = s.pose;
  }
  pig.disabled = (!['idle','crumbs'].includes(s.pose) || s.care || !!s.queued);
  pig.setAttribute('aria-label',s.pose === 'crumbs' ? 'Wipe Pudge’s snout' : 'Pet Pudge');
  $('#bubble').textContent = s.care ? 'Your call.' : s.line;
  $('.console').classList.toggle('care', s.care);
  const active = document.activeElement.dataset.action;
  const children = controls(s);
  $('#hint').textContent = children.pop();
  $('#buttons').replaceChildren(...children);
  if (active) $('#buttons [data-action="' + active + '"]')?.focus({preventScroll:true});
  document.querySelectorAll('[data-mode]').forEach(b => b.setAttribute('aria-pressed', b.dataset.mode === s.mode));
  tickLabel();
}

function tickLabel(){
  if (scene.pose === 'focus') {
    const seconds = Math.max(0, Math.ceil((scene.until - performance.now()) / 1000));
    $('#bubble').textContent = 'Focus · 0:' + String(seconds).padStart(2,'0');
  }
}

function send(action) {
  const updated = step(scene, action, performance.now());
  if (scene !== updated) {
    scene = updated;
    render();
  } else if (scene.pose === 'focus') tickLabel();
}

function navigate() {
  const hash = location.hash.slice(1);
  const page = ['design','architecture'].includes(hash) ? hash : 'play';
  for (const el of document.querySelectorAll('main>section')) el.hidden = el.id !== page;
  for (const a of document.querySelectorAll('nav a')) {
    if (a.hash === '#' + page) a.setAttribute('aria-current','page');
    else a.removeAttribute('aria-current');
  }
  if (page === 'play') {
    const mode = ['web','android','desktop'].includes(hash) ? hash : 'desktop';
    if (scene.mode !== mode) scene = newRoom(mode);
    render();
  }
  window.scrollTo(0,0);
}

function motion(){
  $('#motion').textContent = paused ? 'Resume motion' : 'Pause motion';
  if (paused) animation?.pause();
  else animation?.play();
}
$('#motion').onclick = () => { paused = !paused; motion(); };
$('#reset').onclick = () => {
  scene = newRoom();
  previousPose = null;
  if (location.hash !== '#play') location.hash = 'play';
  else navigate();
};
for (const btn of document.querySelectorAll('[data-mode]')) {
  btn.onclick = () => { if (scene.mode !== btn.dataset.mode) location.hash = btn.dataset.mode; };
}
$('#buttons').onclick = event => {
  const button = event.target.closest('button');
  if (button && !button.disabled) send(button.dataset.action);
};
pig.onclick = () => send('pet');
$('#phase').onclick = () => send('phase');
window.addEventListener('hashchange', navigate);
navigate();
motion();
setInterval(() => send('tick'), 100);
