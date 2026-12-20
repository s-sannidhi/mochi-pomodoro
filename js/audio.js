/* audio.js - chiptune-ish blips generated with WebAudio oscillators.
   All tones are written here as plain note arrays; nothing is sampled. */
(function (global) {
  'use strict';

  var ctx = null;
  var muted = false;
  var volume = 0.5;

  function ac() {
    if (!ctx) {
      var AC = global.AudioContext || global.webkitAudioContext;
      if (!AC) return null;
      ctx = new AC();
    }
    if (ctx.state === 'suspended') ctx.resume();
    return ctx;
  }

  function tone(freq, start, dur, type, gain) {
    var c = ac();
    if (!c) return;
    var o = c.createOscillator();
    var g = c.createGain();
    o.type = type || 'square';
    o.frequency.setValueAtTime(freq, c.currentTime + start);
    var peak = Math.max(0.0001, (gain == null ? 0.22 : gain) * volume);
    g.gain.setValueAtTime(0.0001, c.currentTime + start);
    g.gain.exponentialRampToValueAtTime(peak, c.currentTime + start + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0001, c.currentTime + start + dur);
    o.connect(g); g.connect(c.destination);
    o.start(c.currentTime + start);
    o.stop(c.currentTime + start + dur + 0.02);
  }

  var PATTERNS = {
    chime: function () {
      [[659.25, 0], [830.61, 0.12], [987.77, 0.24], [1318.5, 0.38]].forEach(function (n) {
        tone(n[0], n[1], 0.32, 'triangle', 0.26);
      });
    },
    arp: function () {
      var notes = [523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5];
      notes.forEach(function (f, i) { tone(f, i * 0.085, 0.16, 'square', 0.16); });
    },
    bell: function () {
      tone(880, 0, 1.1, 'sine', 0.3);
      tone(1760, 0, 0.8, 'sine', 0.1);
      tone(2640, 0.02, 0.5, 'sine', 0.05);
    },
    blip: function () {
      tone(1046.5, 0, 0.09, 'square', 0.22);
      tone(1567.98, 0.1, 0.12, 'square', 0.22);
    }
  };

  global.Chip = {
    setVolume: function (v) { volume = Math.max(0, Math.min(1, v)); },
    setMuted: function (m) { muted = !!m; },
    unlock: function () { ac(); },
    play: function (name) {
      if (muted) return;
      (PATTERNS[name] || PATTERNS.chime)();
    },
    tick: function () {
      if (muted) return;
      tone(1800, 0, 0.018, 'square', 0.045);
    },
    pop: function () {
      if (muted) return;
      tone(740, 0, 0.05, 'triangle', 0.14);
      tone(1100, 0.05, 0.06, 'triangle', 0.12);
    },
    thud: function () {
      if (muted) return;
      tone(220, 0, 0.07, 'triangle', 0.1);
    }
  };
})(window);
