/* sprites.js - Mochi, a small sitting pixel cat.
   Rules taken from studying good small pixel cats:
     - a dark outline around the whole silhouette (generated, see outline())
     - fur in two tones plus a cream muzzle and chest
     - small eyes set low and wide on a big head
     - sharp ears with pink insides, head sitting on a pear-shaped body
   Only the fill is authored by hand; the outline is traced automatically so it
   always hugs the shape exactly.

   palette keys:  o outline  b fur  d fur shadow  w cream  i inner ear
                  p blush    n nose/tongue  e eyes & mouth
                  c watch case  C watch face  k watch hand
*/
(function (global) {
  'use strict';

  var W = 24, H = 22;

  var HEAD = '..bbbbbbbbbbbbbbbbbbbb..';

  var BASE = [
    '........................',
    '.....b............b.....',
    '....bbb..........bbb....',
    '....biib........biib....',
    '...bbibbbbbbbbbbbbibb...',
    '..bbbbbbbbbbbbbbbbbbbb..',
    '..bbbbbbbbbbbbbbbbbbbb..',
    '..bbbbeebbbbbbbbeebbbb..',
    '..bbbbeebbbbbbbbeebbbb..',
    '..bbppbbbwwnnwwbbbppbb..',
    '..bbbbbbbwwwwwwbbbbbbb..',
    '...bbbbbbbbbbbbbbbbbb...',
    '......dddddddddddd....b.',
    '.....bbbbbwwwwbbbbb...b.',
    '....bbbbbbwwwwbbbbdd..b.',
    '....bbbbbbwwwwbbbbdd.b..',
    '....bbbbbbwwwwbbbbdd.b..',
    '....bbbbbbwwwwbbbbddb...',
    '....bwwwwbbbbbbwwwwd....',
    '.....wwwwbbbbbbwwww.....',
    '........................',
    '........................'
  ];

  var POSE_ROWS = {
    idle: {},
    focus: {},
    peek: {},
    blink: { 7: HEAD },
    sleep: { 7: HEAD },
    cheer: {
      8: '..bbbebbebbbbbbebbebbb..',
      10: '..bbbbbbbwweewwbbbbbbb..'
    },
    clock: {
      13: '.....bbbbbwccwbbbbb...b.',
      14: '....bbbbbbcCCcbbbbdd..b.',
      15: '....bbbbbwcCkcwbbbdd.b..',
      16: '....bbbbbbwccwbbbbdd.b..'
    },
    walk1: { 19: '.........bbbbbbwwww.....' },
    walk2: { 19: '.....wwwwbbbbbb.........' }
  };

  function outline(g) {
    var add = [];
    for (var y = 0; y < H; y++) {
      for (var x = 0; x < W; x++) {
        if (g[y][x] !== '.') continue;
        var hit = false;
        [[1, 0], [-1, 0], [0, 1], [0, -1]].forEach(function (d) {
          var nx = x + d[0], ny = y + d[1];
          if (nx < 0 || ny < 0 || nx >= W || ny >= H) return;
          var v = g[ny][nx];
          if (v !== '.' && v !== 'o') hit = true;
        });
        if (hit) add.push([x, y]);
      }
    }
    add.forEach(function (p) { g[p[1]][p[0]] = 'o'; });
  }

  function buildGrid(pose) {
    var over = POSE_ROWS[pose] || {};
    var g = new Array(H);
    for (var y = 0; y < H; y++) {
      var row = over[y] != null ? over[y] : BASE[y];
      g[y] = row.split('');
    }
    outline(g);
    return g;
  }

  var POSES = ['idle', 'blink', 'walk1', 'walk2', 'focus', 'sleep', 'cheer', 'clock', 'peek'];
  var grids = {};
  POSES.forEach(function (p) { grids[p] = buildGrid(p); });

  function paint(ctx, pose, palette, scale, ox, oy, flip) {
    var g = grids[pose] || grids.idle;
    ctx.save();
    if (flip) {
      ctx.translate(ox + W * scale, oy);
      ctx.scale(-1, 1);
    } else {
      ctx.translate(ox, oy);
    }
    for (var y = 0; y < H; y++) {
      for (var x = 0; x < W; x++) {
        var k = g[y][x];
        if (k === '.') continue;
        var col = palette[k];
        if (!col) continue;
        ctx.fillStyle = col;
        ctx.fillRect(x * scale, y * scale, scale, scale);
      }
    }
    ctx.restore();
  }

  /* Chunky pocket watch for the hover bubble. frac 1 -> full, 0 -> empty. */
  var WATCH = [
    '...kk...',
    '..cccc..',
    '.cCCCCc.',
    'cCCCCCCc',
    'cCCCCCCc',
    'cCCCCCCc',
    '.cCCCCc.',
    '..cccc..'
  ];

  function paintWatch(ctx, size, frac, palette) {
    var N = 8;
    var s = Math.max(2, Math.floor(size / (N + 1)));
    var ox = Math.floor((size - N * s) / 2);
    var oy = ox;
    for (var y = 0; y < WATCH.length; y++) {
      for (var x = 0; x < WATCH[y].length; x++) {
        var k = WATCH[y][x];
        if (k === '.' || !palette[k]) continue;
        ctx.fillStyle = palette[k];
        ctx.fillRect(ox + x * s, oy + y * s, s, s);
      }
    }
    var ang = -Math.PI / 2 + (1 - Math.max(0, Math.min(1, frac))) * Math.PI * 2;
    var cxp = 3.5, cyp = 4.5;
    for (var i = 1; i <= 2; i++) {
      var hx = Math.round(cxp + Math.cos(ang) * i);
      var hy = Math.round(cyp + Math.sin(ang) * i);
      ctx.fillStyle = palette.k || palette.e;
      ctx.fillRect(ox + hx * s, oy + hy * s, s, s);
    }
    ctx.fillStyle = palette.e;
    ctx.fillRect(ox + Math.round(cxp) * s, oy + Math.round(cyp) * s, s, s);
  }

  global.Mochi = {
    W: W, H: H,
    poses: POSES,
    paint: paint,
    paintWatch: paintWatch,
    grid: function (p) { return grids[p]; },
    base: BASE,
    poseRows: POSE_ROWS
  };
})(window);
