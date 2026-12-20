/* app.js - timer engine, settings wiring, and the big cat in the card. */
(function () {
  'use strict';

  var S = Store.settings;
  var Stats = Store.stats;

  var el = {
    body: document.body,
    modes: document.getElementById('modes'),
    phase: document.getElementById('phase-label'),
    digits: document.getElementById('digits'),
    srTime: document.getElementById('sr-time'),
    bar: document.getElementById('bar'),
    rounds: document.getElementById('rounds'),
    start: document.getElementById('btn-start'),
    reset: document.getElementById('btn-reset'),
    skip: document.getElementById('btn-skip'),
    task: document.getElementById('task'),
    stage: document.getElementById('stage-sprite'),
    brand: document.getElementById('brand-sprite'),
    brandSub: document.getElementById('brand-sub'),
    overlay: document.getElementById('overlay'),
    toast: document.getElementById('toast'),
    statToday: document.getElementById('stat-today'),
    statMinutes: document.getElementById('stat-minutes'),
    statTotal: document.getElementById('stat-total')
  };

  var dctx = el.digits.getContext('2d');
  var sctx = el.stage.getContext('2d');
  var bctx = el.brand.getContext('2d');

  /* ---------- timer state ---------- */
  var T = {
    mode: 'focus',
    running: false,
    remaining: S.focusMin * 60000,
    endAt: 0,
    completedInSet: 0,
    cheerUntil: 0
  };

  function lengthFor(mode) {
    if (mode === 'short') return S.shortMin * 60000;
    if (mode === 'long') return S.longMin * 60000;
    return S.focusMin * 60000;
  }

  function phaseColor() {
    var t = Themes.get(S.theme);
    return t.css[T.mode === 'focus' ? 'focus' : (T.mode === 'short' ? 'short' : 'long')];
  }

  function phaseName(m) {
    return m === 'focus' ? 'Focus' : (m === 'short' ? 'Short Break' : 'Long Break');
  }

  function fmt(ms) {
    var t = Math.max(0, Math.ceil(ms / 1000));
    var m = Math.floor(t / 60), s = t % 60;
    return (m < 10 ? '0' : '') + m + ':' + (s < 10 ? '0' : '') + s;
  }

  /* ---------- rendering ---------- */
  function renderDigits() {
    var cssW = Math.max(180, Math.min(420, el.digits.parentNode.clientWidth));
    var text = fmt(T.remaining);
    var m = PixelFont.measure(text);
    var scale = Math.max(3, Math.floor((cssW - 10) / m.w));
    var cssH = m.h * scale + 10;
    var dpr = Math.min(2, window.devicePixelRatio || 1);

    el.digits.style.width = cssW + 'px';
    el.digits.style.height = cssH + 'px';
    el.digits.width = Math.round(cssW * dpr);
    el.digits.height = Math.round(cssH * dpr);
    dctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    dctx.clearRect(0, 0, cssW, cssH);

    var x = Math.round((cssW - m.w * scale) / 2);
    PixelFont.draw(dctx, text, x, 4, {
      scale: scale,
      color: phaseColor(),
      shadow: T.running ? 0.5 : 0,
      shadowColor: Themes.get(S.theme).css.border,
      gap: 1
    });
    el.srTime.textContent = fmt(T.remaining) + ' remaining, ' + phaseName(T.mode);
  }

  var BAR_CELLS = 40;
  function buildBar() {
    el.bar.innerHTML = '';
    for (var i = 0; i < BAR_CELLS; i++) el.bar.appendChild(document.createElement('i'));
  }
  function renderBar() {
    var total = lengthFor(T.mode) || 1;
    var done = 1 - Math.max(0, Math.min(1, T.remaining / total));
    var n = Math.round(done * BAR_CELLS);
    var cells = el.bar.children;
    for (var i = 0; i < cells.length; i++) cells[i].classList.toggle('on', i < n);
  }

  function renderRounds() {
    el.rounds.innerHTML = '';
    for (var i = 0; i < S.roundsPerSet; i++) {
      var d = document.createElement('i');
      if (i < T.completedInSet) d.classList.add('on');
      el.rounds.appendChild(d);
    }
    var lab = document.createElement('span');
    lab.className = 'rounds-label';
    lab.textContent = T.completedInSet + '/' + S.roundsPerSet + ' to long break';
    el.rounds.appendChild(lab);
  }

  function renderModes() {
    Array.prototype.forEach.call(el.modes.children, function (b) {
      b.setAttribute('aria-selected', b.dataset.mode === T.mode ? 'true' : 'false');
    });
    el.phase.textContent = phaseName(T.mode);
    document.body.style.setProperty('--phase', phaseColor());
    el.body.setAttribute('data-napping', (T.running && T.mode !== 'focus') ? 'yes' : 'no');
  }

  function renderStats() {
    el.statToday.textContent = Stats.todayCount;
    el.statMinutes.textContent = Stats.todayMinutes;
    el.statTotal.textContent = Stats.totalCount;
  }

  function renderButtons() {
    el.start.textContent = T.running ? 'Pause' : (T.remaining <= 0 ? 'Next' : 'Start');
  }

  function renderTitle() {
    if (S.keepAwakeTitle && (T.running || T.remaining < lengthFor(T.mode))) {
      document.title = fmt(T.remaining) + ' \u00b7 ' + phaseName(T.mode) + ' \u2014 Mochi';
    } else {
      document.title = 'Mochi Pomodoro';
    }
  }

  function renderAll() {
    renderModes();
    renderDigits();
    renderBar();
    renderRounds();
    renderButtons();
    renderStats();
    renderTitle();
    pushPet();
  }

  function pushPet() {
    Pet.update({
      phase: T.mode,
      running: T.running,
      remaining: T.remaining,
      total: lengthFor(T.mode)
    });
  }

  /* ---------- the cat in the card ---------- */
  var stageBlinkT = 0, stageBlink = false, stageBob = 0, stageLast = 0;

  function stageScale() {
    return window.innerWidth <= 680 ? 8 : 10;
  }

  function sizeStage() {
    var s = stageScale();
    var w = Mochi.W * s, h = Mochi.H * s;
    var dpr = Math.min(2, window.devicePixelRatio || 1);
    el.stage.style.width = w + 'px';
    el.stage.style.height = h + 'px';
    el.stage.width = Math.round(w * dpr);
    el.stage.height = Math.round(h * dpr);
    sctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    sctx.imageSmoothingEnabled = false;
  }

  function stagePose() {
    if (T.cheerUntil > Date.now()) return 'cheer';
    if (T.running && T.mode !== 'focus') return 'sleep';
    if (stageBlink) return 'blink';
    if (T.running) return 'focus';
    return 'idle';
  }

  function stageFrame(ts) {
    requestAnimationFrame(stageFrame);
    if (!S.stageOn) return;
    var dt = stageLast ? Math.min(0.1, (ts - stageLast) / 1000) : 0.016;
    stageLast = ts;

    stageBlinkT -= dt;
    if (stageBlinkT <= 0) { stageBlink = !stageBlink; stageBlinkT = stageBlink ? 0.13 : (1.8 + Math.random() * 3); }
    stageBob += dt;

    var s = stageScale();
    var napping = T.running && T.mode !== 'focus';
    var bob = S.reduceMotion ? 0 : Math.sin(stageBob * (napping ? 1.5 : 2.6)) * (napping ? 1.5 : 2.2);
    if (T.cheerUntil > Date.now() && !S.reduceMotion) {
      bob = -Math.abs(Math.sin(stageBob * 13)) * 7;
    }

    sctx.clearRect(0, 0, Mochi.W * s + 40, Mochi.H * s + 40);
    Mochi.paint(sctx, stagePose(), Themes.sprite(S.theme, S.catColor), s, 0, Math.round(bob));
  }

  function renderBrand() {
    var s = 2;
    var dpr = Math.min(2, window.devicePixelRatio || 1);
    var w = Mochi.W * s, h = Mochi.H * s;
    el.brand.style.width = w + 'px';
    el.brand.style.height = h + 'px';
    el.brand.width = Math.round(w * dpr);
    el.brand.height = Math.round(h * dpr);
    bctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    bctx.clearRect(0, 0, w, h);
    Mochi.paint(bctx, 'idle', Themes.sprite(S.theme, S.catColor), s, 0, 0);
  }

  /* ---------- timer control ---------- */
  var ticker = 0, lastTickSecond = -1;

  function loop() {
    if (!T.running) return;
    var now = Date.now();
    T.remaining = Math.max(0, T.endAt - now);

    var sec = Math.ceil(T.remaining / 1000);
    if (S.tick && S.sound && sec !== lastTickSecond && T.remaining > 0) {
      lastTickSecond = sec;
      Chip.tick();
    }

    renderDigits(); renderBar(); renderTitle(); pushPet();

    if (T.remaining <= 0) complete();
  }

  function startTicker() {
    clearInterval(ticker);
    ticker = setInterval(loop, 120);
  }

  function start() {
    if (T.remaining <= 0) { advance(true); return; }
    Chip.unlock();
    T.running = true;
    T.endAt = Date.now() + T.remaining;
    startTicker();
    saveRun();
    renderAll();
    if (T.mode === 'focus') Pet.say('focus time!', 1.8);
  }

  function pause() {
    T.running = false;
    T.remaining = Math.max(0, T.endAt - Date.now());
    clearInterval(ticker);
    saveRun();
    renderAll();
  }

  function toggle() { T.running ? pause() : start(); }

  function reset() {
    T.running = false;
    clearInterval(ticker);
    T.remaining = lengthFor(T.mode);
    saveRun();
    renderAll();
  }

  function setMode(mode, keepRunning) {
    T.mode = mode;
    T.remaining = lengthFor(mode);
    T.running = false;
    clearInterval(ticker);
    if (keepRunning) start(); else { saveRun(); renderAll(); }
  }

  function complete() {
    T.running = false;
    clearInterval(ticker);
    T.remaining = 0;

    if (S.sound) Chip.play(S.alarm);
    T.cheerUntil = Date.now() + 2200;
    Pet.celebrate();

    var wasFocus = T.mode === 'focus';
    if (wasFocus) {
      Store.recordFocus(S.focusMin);
      T.completedInSet += 1;
    }

    notify(wasFocus ? 'Focus done!' : 'Break over!',
      wasFocus ? (el.task.value ? 'Nice work on: ' + el.task.value : 'Time for a break.') : 'Back to it when you are ready.');

    advance(false);
  }

  /* Move to the next phase. force = user pressed Skip/Next. */
  function advance(force) {
    var next;
    if (T.mode === 'focus') {
      var setDone = T.completedInSet >= S.roundsPerSet;
      next = setDone ? 'long' : 'short';
      if (setDone) T.completedInSet = 0;
    } else {
      next = 'focus';
    }

    var auto = next === 'focus' ? S.autoFocus : S.autoBreak;
    T.mode = next;
    T.remaining = lengthFor(next);
    T.running = false;
    clearInterval(ticker);

    if (auto || force) start(); else { saveRun(); renderAll(); }
  }

  function skip() {
    clearInterval(ticker);
    T.running = false;
    if (T.mode === 'focus') T.completedInSet += 1;
    toast('Skipped to next phase');
    advance(false);
  }

  /* ---------- persistence of the running clock ---------- */
  function saveRun() {
    Store.saveRun({
      mode: T.mode, running: T.running, remaining: T.remaining,
      endAt: T.endAt, completedInSet: T.completedInSet, at: Date.now()
    });
  }

  function restoreRun() {
    var r = Store.loadRun();
    if (!r) return;
    T.mode = r.mode || 'focus';
    T.completedInSet = Math.min(r.completedInSet || 0, S.roundsPerSet);
    if (r.running && r.endAt) {
      var left = r.endAt - Date.now();
      if (left > 0) { T.remaining = left; T.endAt = r.endAt; T.running = true; startTicker(); }
      else { T.remaining = lengthFor(T.mode); }
    } else {
      T.remaining = Math.min(r.remaining != null ? r.remaining : lengthFor(T.mode), lengthFor(T.mode));
    }
  }

  /* ---------- notifications & toast ---------- */
  function notify(title, body) {
    if (!S.notify) return;
    if (!('Notification' in window) || Notification.permission !== 'granted') return;
    try { new Notification(title, { body: body, silent: true }); } catch (e) { /* ignore */ }
  }

  var toastT = 0;
  function toast(msg) {
    el.toast.textContent = msg;
    el.toast.hidden = false;
    clearTimeout(toastT);
    toastT = setTimeout(function () { el.toast.hidden = true; }, 1800);
  }

  /* ---------- look ---------- */
  function applyLook() {
    Themes.apply(S.theme);
    el.body.setAttribute('data-pattern', S.pattern);
    el.body.setAttribute('data-scanlines', S.scanlines ? 'on' : 'off');
    el.body.setAttribute('data-stage', S.stageOn ? 'on' : 'off');
    el.body.setAttribute('data-reduce', S.reduceMotion ? 'yes' : 'no');
    document.body.style.setProperty('--phase', phaseColor());
    renderBrand();
    Pet.refresh();
    el.brandSub.textContent = Themes.get(S.theme).name.toLowerCase();
  }

  /* ---------- settings panel ---------- */
  var SWITCHES = ['autoBreak', 'autoFocus', 'keepAwakeTitle', 'sound', 'tick', 'notify',
    'petOn', 'petAlways', 'petRoam', 'petClock', 'scanlines', 'stageOn', 'reduceMotion'];
  var NUMBERS = ['focusMin', 'shortMin', 'longMin', 'roundsPerSet'];
  var SELECTS = ['alarm', 'petCorner', 'pattern'];
  var RANGES = ['volume', 'petSize'];

  function syncPanel() {
    SWITCHES.forEach(function (k) {
      var b = document.getElementById('set-' + k);
      if (b) b.setAttribute('aria-checked', S[k] ? 'true' : 'false');
    });
    NUMBERS.forEach(function (k) {
      var i = document.getElementById('set-' + k);
      if (i) i.value = S[k];
    });
    SELECTS.forEach(function (k) {
      var s = document.getElementById('set-' + k);
      if (s) s.value = S[k];
    });
    RANGES.forEach(function (k) {
      var r = document.getElementById('set-' + k);
      if (r) r.value = S[k];
    });
    Array.prototype.forEach.call(document.querySelectorAll('#swatches .swatch'), function (b) {
      b.setAttribute('aria-pressed', b.dataset.theme === S.theme ? 'true' : 'false');
    });
    Array.prototype.forEach.call(document.querySelectorAll('#cat-swatches .swatch'), function (b) {
      b.setAttribute('aria-pressed', b.dataset.cat === S.catColor ? 'true' : 'false');
    });
    var note = document.getElementById('notify-note');
    if (note) {
      if (!('Notification' in window)) note.textContent = 'This browser has no notification support.';
      else if (Notification.permission === 'denied') note.textContent = 'Blocked by the browser \u2014 allow notifications for this page in site settings.';
      else if (Notification.permission === 'granted') note.textContent = 'Allowed.';
      else note.textContent = 'Turning this on will ask the browser for permission.';
    }
  }

  function onSettingChanged(key) {
    Store.save();
    if (key === 'volume') Chip.setVolume(S.volume / 100);
    if (key === 'sound') Chip.setMuted(!S.sound);
    if (['theme', 'pattern', 'scanlines', 'stageOn', 'reduceMotion', 'catColor'].indexOf(key) >= 0) applyLook();
    if (['petSize', 'petOn', 'petAlways', 'petRoam', 'petClock'].indexOf(key) >= 0) Pet.refresh();
    if (key === 'petCorner') Pet.corner();
    if (NUMBERS.indexOf(key) >= 0) {
      var keyForMode = { focus: 'focusMin', short: 'shortMin', long: 'longMin' }[T.mode];
      if (!T.running && key === keyForMode) T.remaining = lengthFor(T.mode);
      if (key === 'roundsPerSet') T.completedInSet = Math.min(T.completedInSet, S.roundsPerSet);
    }
    renderAll();
    syncPanel();
  }

  function buildSwatches() {
    var wrap = document.getElementById('swatches');
    wrap.innerHTML = '';
    Themes.list.forEach(function (t) {
      var b = document.createElement('button');
      b.className = 'swatch';
      b.dataset.theme = t.id;
      b.title = t.name;
      b.setAttribute('aria-label', t.name);
      [t.css.bg, t.css.panel, t.css.accent, t.css.focus].forEach(function (c) {
        var sp = document.createElement('span');
        sp.style.background = c;
        b.appendChild(sp);
      });
      b.addEventListener('click', function () {
        S.theme = t.id;
        onSettingChanged('theme');
      });
      wrap.appendChild(b);
    });

    var cw = document.getElementById('cat-swatches');
    cw.innerHTML = '';
    Themes.catColors.forEach(function (name) {
      var b = document.createElement('button');
      b.className = 'swatch';
      b.dataset.cat = name;
      b.title = name;
      b.setAttribute('aria-label', 'cat colour ' + name);
      var sp = document.createElement('span');
      sp.style.background = Themes.get(S.theme).accents[name];
      b.appendChild(sp);
      b.addEventListener('click', function () {
        S.catColor = name;
        onSettingChanged('catColor');
        buildSwatches();
        syncPanel();
      });
      cw.appendChild(b);
    });
  }

  function wirePanel() {
    SWITCHES.forEach(function (k) {
      var b = document.getElementById('set-' + k);
      if (!b) return;
      b.addEventListener('click', function () {
        if (k === 'notify' && !S.notify) {
          if ('Notification' in window && Notification.permission === 'default') {
            Notification.requestPermission().then(function (p) {
              S.notify = (p === 'granted');
              onSettingChanged('notify');
              if (p !== 'granted') toast('Notifications not allowed');
            });
            return;
          }
          if (!('Notification' in window) || Notification.permission === 'denied') {
            toast('Browser is blocking notifications');
            return;
          }
        }
        S[k] = !S[k];
        onSettingChanged(k);
      });
    });

    NUMBERS.forEach(function (k) {
      var input = document.getElementById('set-' + k);
      if (!input) return;
      function commit(v) {
        var min = Number(input.min), max = Number(input.max);
        v = Math.round(Number(v));
        if (isNaN(v)) v = Store.defaults[k];
        S[k] = Math.max(min, Math.min(max, v));
        input.value = S[k];
        onSettingChanged(k);
      }
      input.addEventListener('change', function () { commit(input.value); });
      var row = input.closest('.row');
      row.querySelectorAll('button[data-step]').forEach(function (btn) {
        btn.addEventListener('click', function () {
          commit(Number(S[k]) + Number(btn.dataset.step));
        });
      });
    });

    SELECTS.forEach(function (k) {
      var s = document.getElementById('set-' + k);
      if (!s) return;
      s.addEventListener('change', function () { S[k] = s.value; onSettingChanged(k); });
    });

    RANGES.forEach(function (k) {
      var r = document.getElementById('set-' + k);
      if (!r) return;
      r.addEventListener('input', function () { S[k] = Number(r.value); onSettingChanged(k); });
    });

    document.getElementById('btn-test-sound').addEventListener('click', function () {
      Chip.unlock(); Chip.setVolume(S.volume / 100); Chip.setMuted(false); Chip.play(S.alarm);
    });

    document.getElementById('btn-reset-all').addEventListener('click', function () {
      Store.resetSettings();
      S = Store.settings;
      Chip.setVolume(S.volume / 100);
      Chip.setMuted(!S.sound);
      applyLook();
      buildSwatches();
      syncPanel();
      reset();
      toast('Settings restored');
    });

    document.getElementById('btn-clear-stats').addEventListener('click', function () {
      Store.clearStats();
      renderStats();
      toast('Stats cleared');
    });

    document.getElementById('btn-close').addEventListener('click', closePanel);
    el.overlay.addEventListener('click', function (e) {
      if (e.target === el.overlay) closePanel();
    });
  }

  function openPanel() { syncPanel(); buildSwatches(); el.overlay.hidden = false; }
  function closePanel() { el.overlay.hidden = true; }

  /* ---------- events ---------- */
  function wire() {
    el.start.addEventListener('click', toggle);
    el.reset.addEventListener('click', reset);
    el.skip.addEventListener('click', skip);

    Array.prototype.forEach.call(el.modes.children, function (b) {
      b.addEventListener('click', function () { setMode(b.dataset.mode, false); });
    });

    document.getElementById('btn-settings').addEventListener('click', openPanel);
    document.getElementById('btn-close').addEventListener('click', closePanel);
    document.getElementById('btn-theme').addEventListener('click', function () {
      var i = Themes.list.findIndex(function (t) { return t.id === S.theme; });
      S.theme = Themes.list[(i + 1) % Themes.list.length].id;
      onSettingChanged('theme');
      toast(Themes.get(S.theme).name);
    });
    document.getElementById('btn-stats').addEventListener('click', function () {
      toast(Stats.todayCount + ' today \u00b7 ' + Stats.todayMinutes + ' min \u00b7 ' + Stats.totalCount + ' all time');
    });

    el.task.value = S.task || '';
    el.task.addEventListener('input', function () {
      S.task = el.task.value;
      Store.save();
    });

    document.addEventListener('keydown', function (e) {
      if (e.target.tagName === 'INPUT' || e.target.tagName === 'SELECT' || e.target.tagName === 'TEXTAREA') {
        if (e.key === 'Escape') e.target.blur();
        return;
      }
      if (e.key === 'Escape') { closePanel(); return; }
      if (e.key === ' ' || e.code === 'Space') { e.preventDefault(); toggle(); }
      else if (e.key === 'r' || e.key === 'R') reset();
      else if (e.key === 's' || e.key === 'S') skip();
      else if (e.key === ',') { e.preventDefault(); openPanel(); }
      else if (e.key === 't' || e.key === 'T') document.getElementById('btn-theme').click();
      else if (e.key === '1') setMode('focus', false);
      else if (e.key === '2') setMode('short', false);
      else if (e.key === '3') setMode('long', false);
    });

    window.addEventListener('resize', function () {
      sizeStage();
      renderDigits();
    });

    document.addEventListener('visibilitychange', function () {
      if (!document.hidden && T.running) loop();
    });

    window.addEventListener('beforeunload', saveRun);
  }

  /* ---------- boot ---------- */
  function boot() {
    Chip.setVolume(S.volume / 100);
    Chip.setMuted(!S.sound);

    buildBar();
    Pet.init(S);
    applyLook();
    buildSwatches();
    wirePanel();
    wire();
    sizeStage();
    restoreRun();
    renderAll();
    requestAnimationFrame(stageFrame);
  }

  boot();
})();
