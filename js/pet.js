/* pet.js - the roaming desk buddy. Wanders the bottom of the window while the
   timer runs, naps through breaks, and pulls out a pocket watch on hover. */
(function (global) {
  'use strict';

  var el, canvas, cx, bubble, clockCanvas, clockCtx;
  var pbPhase, pbTime, pbNote;
  var S = null;               // settings reference
  var state = { phase: 'focus', running: false, remaining: 0, total: 1, justFinished: 0 };

  var x = 80, dir = 1, targetX = 300, mode = 'idle';
  var vel = 0, bobT = 0, blinkT = 0, blinking = false, walkT = 0, walkFrame = 0;
  var hovering = false, hopT = 0, cheerT = 0, lineT = 0, line = '';
  var pauseT = 1.2;
  var lastTs = 0, raf = 0;

  var LINES = [
    'hi!', 'you got this', 'nice focus', 'one step at a time',
    'i believe in you', '*happy puff noises*', 'stay hydrated!',
    'almost there', 'keep going!', 'proud of you'
  ];
  var BREAK_LINES = ['zzz...', 'nap time', 'rest those eyes', 'stretch a little'];

  function scale() { return Math.max(2, (S ? S.petSize : 5)); }
  function spriteW() { return global.Mochi.W * scale(); }
  function spriteH() { return global.Mochi.H * scale(); }

  function sizeCanvas() {
    var dpr = Math.min(2, global.devicePixelRatio || 1);
    var w = spriteW(), h = spriteH();
    canvas.style.width = w + 'px';
    canvas.style.height = h + 'px';
    canvas.width = Math.round(w * dpr);
    canvas.height = Math.round(h * dpr);
    cx.setTransform(dpr, 0, 0, dpr, 0, 0);
    cx.imageSmoothingEnabled = false;
  }

  function currentPose() {
    if (hovering && S.petClock) return 'clock';
    if (cheerT > 0) return 'cheer';
    if (mode === 'sleep') return blinking ? 'sleep' : 'sleep';
    if (blinking) return 'blink';
    if (mode === 'walk') return walkFrame ? 'walk1' : 'walk2';
    if (state.running && state.phase === 'focus') return 'focus';
    return 'idle';
  }

  function palette() {
    return global.Themes.sprite(S.theme, S.catColor);
  }

  function fmt(ms) {
    var t = Math.max(0, Math.ceil(ms / 1000));
    var m = Math.floor(t / 60), s = t % 60;
    return (m < 10 ? '0' : '') + m + ':' + (s < 10 ? '0' : '') + s;
  }

  function phaseName(p) {
    return p === 'focus' ? 'Focus' : (p === 'short' ? 'Short Break' : 'Long Break');
  }

  function drawClock() {
    if (!clockCtx) return;
    var dpr = Math.min(2, global.devicePixelRatio || 1);
    var size = 68;
    clockCanvas.width = size * dpr;
    clockCanvas.height = size * dpr;
    clockCanvas.style.width = size + 'px';
    clockCanvas.style.height = size + 'px';
    clockCtx.setTransform(dpr, 0, 0, dpr, 0, 0);
    clockCtx.clearRect(0, 0, size, size);
    var frac = state.total > 0 ? state.remaining / state.total : 0;
    global.Mochi.paintWatch(clockCtx, size, Math.max(0, Math.min(1, frac)), palette());
  }

  function updateBubble() {
    pbPhase.textContent = phaseName(state.phase);
    if (lineT > 0) {
      pbTime.textContent = line;
      pbTime.classList.add('is-line');
      pbNote.textContent = '';
    } else {
      pbTime.textContent = fmt(state.remaining);
      pbTime.classList.remove('is-line');
      pbNote.textContent = state.running ? 'left' : (state.remaining > 0 ? 'paused' : 'done!');
    }
    drawClock();
  }

  function visible() {
    if (!S.petOn) return false;
    if (state.running) return true;
    return !!S.petAlways;
  }

  function frame(ts) {
    raf = global.requestAnimationFrame(frame);
    var dt = lastTs ? Math.min(0.1, (ts - lastTs) / 1000) : 0.016;
    lastTs = ts;

    if (!visible()) { el.classList.remove('is-visible'); return; }
    el.classList.add('is-visible');

    var reduce = !!S.reduceMotion;

    /* timers */
    bobT += dt;
    blinkT -= dt;
    if (blinkT <= 0) { blinking = !blinking; blinkT = blinking ? 0.12 : (1.6 + Math.random() * 3.2); }
    if (cheerT > 0) cheerT -= dt;
    if (hopT > 0) hopT -= dt;
    if (lineT > 0) { lineT -= dt; if (lineT <= 0) updateBubble(); }

    /* behaviour mode */
    var napping = state.running && state.phase !== 'focus';
    if (napping) {
      mode = 'sleep';
      vel = 0;
    } else if (S.petRoam && state.running && !reduce) {
      if (mode !== 'walk') { pauseT -= dt; if (pauseT <= 0) { pickTarget(); mode = 'walk'; } }
      if (mode === 'walk') {
        var margin = 12;
        var maxX = Math.max(margin, global.innerWidth - spriteW() - margin);
        var d = targetX - x;
        if (Math.abs(d) < 3) {
          mode = 'idle';
          pauseT = 2 + Math.random() * 5;
          vel = 0;
        } else {
          dir = d > 0 ? 1 : -1;
          vel = dir * (26 + S.petSize * 2);
          x += vel * dt;
          x = Math.max(margin, Math.min(maxX, x));
          walkT += dt;
          if (walkT > 0.18) { walkT = 0; walkFrame = walkFrame ? 0 : 1; }
        }
      }
    } else {
      mode = 'idle';
      vel = 0;
    }

    if (hovering) { mode = mode === 'sleep' ? 'sleep' : 'idle'; vel = 0; }

    /* paint */
    var bob = reduce ? 0 : Math.sin(bobT * (napping ? 1.4 : 3.1)) * (napping ? 1.2 : 2.0);
    var hop = hopT > 0 ? -Math.sin((1 - hopT / 0.35) * Math.PI) * 14 : 0;
    var cheerHop = cheerT > 0 && !reduce ? -Math.abs(Math.sin(cheerT * 14)) * 10 : 0;

    cx.clearRect(0, 0, canvas.width, canvas.height);
    global.Mochi.paint(cx, currentPose(), palette(), scale(), 0, 0, vel < 0);

    el.style.transform = 'translate3d(' + Math.round(x) + 'px,' + Math.round(bob + hop + cheerHop) + 'px,0)';
    el.classList.toggle('is-napping', napping);
    el.style.setProperty('--pet-w', spriteW() + 'px');

    if (hovering) updateBubble();
  }

  function pickTarget() {
    var margin = 12;
    var maxX = Math.max(margin + 1, global.innerWidth - spriteW() - margin);
    targetX = margin + Math.random() * (maxX - margin);
  }

  function say(text, secs) {
    line = text;
    lineT = secs || 2.2;
    el.classList.add('is-talking');
    updateBubble();
    global.clearTimeout(say._t);
    say._t = global.setTimeout(function () {
      el.classList.remove('is-talking');
    }, (secs || 2.2) * 1000);
  }

  function init(settings) {
    S = settings;
    el = document.getElementById('pet');
    canvas = document.getElementById('pet-sprite');
    cx = canvas.getContext('2d');
    bubble = document.getElementById('pet-bubble');
    clockCanvas = document.getElementById('pet-clock');
    clockCtx = clockCanvas.getContext('2d');
    pbPhase = document.getElementById('pb-phase');
    pbTime = document.getElementById('pb-time');
    pbNote = document.getElementById('pb-note');

    sizeCanvas();
    x = S.petCorner === 'right' ? Math.max(20, global.innerWidth - spriteW() - 60) : 60;
    pickTarget();

    function enter() { hovering = true; el.classList.add('is-hovered'); updateBubble(); }
    function leave() { hovering = false; el.classList.remove('is-hovered'); }

    el.addEventListener('mouseenter', enter);
    el.addEventListener('mouseleave', leave);
    el.addEventListener('focus', enter);
    el.addEventListener('blur', leave);
    el.addEventListener('click', function () {
      hopT = 0.35;
      global.Chip.pop();
      var pool = (state.running && state.phase !== 'focus') ? BREAK_LINES : LINES;
      say(pool[Math.floor(Math.random() * pool.length)]);
    });

    global.addEventListener('resize', function () {
      var maxX = Math.max(12, global.innerWidth - spriteW() - 12);
      x = Math.min(x, maxX);
      pickTarget();
    });

    lastTs = 0;
    raf = global.requestAnimationFrame(frame);
  }

  global.Pet = {
    init: init,
    update: function (next) {
      Object.assign(state, next);
      if (hovering) updateBubble();
    },
    refresh: function () {
      if (!el) return;
      sizeCanvas();
      el.style.setProperty('--pet-w', spriteW() + 'px');
      drawClock();
    },
    celebrate: function () {
      cheerT = 1.6;
      say('ding! nice work', 2.6);
    },
    say: say,
    corner: function () {
      if (!el) return;
      x = S.petCorner === 'right' ? Math.max(20, global.innerWidth - spriteW() - 60) : 60;
      pickTarget();
    }
  };
})(window);
