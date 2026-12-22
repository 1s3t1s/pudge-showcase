'use strict';
const $ = id => document.getElementById(id);
const actions = [["waving","Hello"],
  ["love","Heart burst"],
  ["jumping","Jump"],
  ["curious","Head tilt"],
  ["startled","Startled"],
  ["failed","Meltdown"],
  ["runLeft","Run left"],
  ["idle","Idle blink"],
  ["runRight","Run right"],
  ["noticeLeft","Look left"],
  ["noticeCenter","Look ahead"],
  ["noticeRight","Look right"],
  ["noticeUp","Look up"],
  ["waiting","Wait"],
  ["noticeDown","Look down"],
  ["review","Inspect"],
  ["focus","Bright idea"],
  ["focusKnock","Knock knock"],
  ["eating","Biscuit"],
  ["eatingMatcha","Matcha cake"],
  ["eatingBlueberry","Blueberry tart"],
  ["eatingIcecream","Ice cream"],
  ["smiling","Happy"],
  ["sleeping","Doze"],
  ["cozySleep","Tuck in"],
  ["cozyBlanket","Under the blanket"],
  ["cozyWake","Wake up"]];
const groups = ['Hello & movement', 'Gaze & focus', 'Snacks & sleep'];
const crumbs = {"a":"Crumbs","c":"Smudge","base":"Classic"};
const snacks = {"biscuit":"Biscuit","matcha":"Matcha cake","blueberry":"Blueberry tart","icecream":"Ice cream"};
const glances = ["idle","noticeCenter","noticeLeft","noticeRight","noticeUp","noticeDown"];
const labels = Object.fromEntries(actions);
const clips = actions.map(([file,title],i) => ({ file, title, group:groups[Math.floor(i/9)] }));
for (const [food, label] of Object.entries(snacks)) {
  const group = 'After · ' + label;
  groups.push(group);
  for (const variant of Object.keys(crumbs)) {
    for (const action of glances) {
      clips.push({ file:food + '/' + variant + '-' + action, title:labels[action], group, variant });
    }
  }
}
let index = 1;
let still = matchMedia('(prefers-reduced-motion: reduce)').matches;
let playback = 0;

function path(clip) {
  return '../media/pudge/' + clip.file + '.gif';
}

function picture(clip, animate, restart) {
  const img = new Image(272,208);
  img.alt = '';
  img.src = path(clip) + (restart ? '?play=' + (++playback) : '');
  if (animate) return img;
  const frame = document.createElement('canvas');
  frame.width = 272;
  frame.height = 208;
  img.decode().then(() => frame.getContext('2d').drawImage(img,0,0));
  return frame;
}

function play(animate) {
  const clip = clips[index];
  $('name').textContent = clip.title;
  $('number').textContent = String(index + 1).padStart(2,'0') + ' / ' + clips.length;
  $('figure').replaceChildren(picture(clip, animate, true));
  $('direct').href = path(clip);
}

function select(next, redraw = false) {
  const previous = clips[index];
  index = (next + clips.length) % clips.length;
  const clip = clips[index];
  $('group').value = clip.group;
  $('variants').hidden = !clip.variant;
  for (const button of $('variants').children) {
    button.setAttribute('aria-pressed', button.dataset.kind === clip.variant);
  }
  if (redraw || previous.group !== clip.group || previous.variant !== clip.variant) {
    $('tiles').replaceChildren();
    clips.forEach((item, i) => {
      if (item.group !== clip.group || item.variant !== clip.variant) return;
      const button = document.createElement('button');
      button.dataset.index = i;
      button.append(picture(item, !still, false),item.title);
      button.onclick = () => {
        select(i);
        if (matchMedia('(max-width:850px)').matches && $('figure').getBoundingClientRect().top < 0) {
          document.querySelector('.console').scrollIntoView({block:'start'});
        }
      };
      $('tiles').append(button);
    });
  }
  for (const b of $('tiles').children) b.setAttribute('aria-pressed', Number(b.dataset.index) === index);
  $('still').setAttribute('aria-pressed',still);
  $('still').textContent = still ? 'Animate previews' : 'Still previews';
  play(!still);
}

for (const group of groups) $('group').add(new Option(group,group));
for (const [kind,label] of Object.entries(crumbs)) {
  const b = document.createElement('button');
  b.textContent = label;
  b.dataset.kind = kind;
  b.onclick = () => {
    const current = clips[index];
    select(clips.findIndex(c => c.group === current.group && c.variant === kind && c.title === current.title));
  };
  $('variants').append(b);
}
$('group').onchange = () => select(clips.findIndex(c => c.group === $('group').value));
$('next').onclick = () => select(index+1);
$('prev').onclick = () => select(index-1);
$('replay').onclick = () => play(true);
$('shuffle').onclick = () => select(index + 1 + Math.floor(Math.random()*(clips.length-1)));
$('still').onclick = () => { still = !still; select(index,true); };
document.addEventListener('keydown',e => {
  if (e.target.tagName === 'SELECT' || e.ctrlKey || e.altKey || e.metaKey) return;
  if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
    const tileFocused = e.target.closest('#tiles');
    select(index + (e.key === 'ArrowRight' ? 1 : -1));
    if (tileFocused) document.querySelector('#tiles [aria-pressed=true]').focus({preventScroll:true});
  }
});
select(index,true);
