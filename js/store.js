/* store.js - settings + stats persistence (localStorage, with a safe fallback). */
(function (global) {
  'use strict';

  var SKEY = 'mochi.settings.v1';
  var TKEY = 'mochi.stats.v1';
  var RKEY = 'mochi.run.v1';

  var DEFAULTS = {
    focusMin: 25,
    shortMin: 5,
    longMin: 15,
    roundsPerSet: 4,
    autoBreak: true,
    autoFocus: false,
    keepAwakeTitle: true,

    sound: true,
    alarm: 'chime',
    volume: 55,
    tick: false,

    notify: false,

    petOn: true,
    petAlways: true,
    petRoam: true,
    petClock: true,
    petSize: 5,
    petCorner: 'left',

    theme: 'mocha',
    catColor: 'blue',
    pattern: 'stars',
    scanlines: false,
    stageOn: true,
    reduceMotion: false,

    task: ''
  };

  var mem = {};
  function read(key) {
    try {
      var raw = global.localStorage.getItem(key);
      return raw ? JSON.parse(raw) : null;
    } catch (e) { return mem[key] || null; }
  }
  function write(key, val) {
    try { global.localStorage.setItem(key, JSON.stringify(val)); }
    catch (e) { mem[key] = val; }
  }

  function today() {
    var d = new Date();
    return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
  }

  var settings = Object.assign({}, DEFAULTS, read(SKEY) || {});
  var stats = Object.assign({ date: today(), todayCount: 0, todayMinutes: 0, totalCount: 0, totalMinutes: 0 }, read(TKEY) || {});
  if (stats.date !== today()) {
    stats.date = today();
    stats.todayCount = 0;
    stats.todayMinutes = 0;
    write(TKEY, stats);
  }

  global.Store = {
    defaults: DEFAULTS,
    settings: settings,
    stats: stats,
    save: function () { write(SKEY, settings); },
    saveStats: function () { write(TKEY, stats); },
    set: function (k, v) { settings[k] = v; write(SKEY, settings); },
    resetSettings: function () {
      Object.keys(DEFAULTS).forEach(function (k) { settings[k] = DEFAULTS[k]; });
      write(SKEY, settings);
    },
    clearStats: function () {
      stats.date = today(); stats.todayCount = 0; stats.todayMinutes = 0;
      stats.totalCount = 0; stats.totalMinutes = 0;
      write(TKEY, stats);
    },
    recordFocus: function (minutes) {
      if (stats.date !== today()) { stats.date = today(); stats.todayCount = 0; stats.todayMinutes = 0; }
      stats.todayCount += 1;
      stats.todayMinutes += minutes;
      stats.totalCount += 1;
      stats.totalMinutes += minutes;
      write(TKEY, stats);
    },
    saveRun: function (r) { write(RKEY, r); },
    loadRun: function () { return read(RKEY); },
    clearRun: function () { write(RKEY, null); }
  };
})(window);
