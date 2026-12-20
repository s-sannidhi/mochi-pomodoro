/* pixelfont.js - a hand-authored 5x7 bitmap font, drawn to canvas.
   No web fonts, no downloads: every glyph is pixel data in this file. */
(function (global) {
  'use strict';

  var G = {
    '0': ['.###.', '#...#', '#..##', '#.#.#', '##..#', '#...#', '.###.'],
    '1': ['..#..', '.##..', '..#..', '..#..', '..#..', '..#..', '.###.'],
    '2': ['.###.', '#...#', '....#', '...#.', '..#..', '.#...', '#####'],
    '3': ['####.', '....#', '....#', '.###.', '....#', '....#', '####.'],
    '4': ['...#.', '..##.', '.#.#.', '#..#.', '#####', '...#.', '...#.'],
    '5': ['#####', '#....', '####.', '....#', '....#', '#...#', '.###.'],
    '6': ['..##.', '.#...', '#....', '####.', '#...#', '#...#', '.###.'],
    '7': ['#####', '....#', '...#.', '..#..', '.#...', '.#...', '.#...'],
    '8': ['.###.', '#...#', '#...#', '.###.', '#...#', '#...#', '.###.'],
    '9': ['.###.', '#...#', '#...#', '.####', '....#', '...#.', '.##..'],
    ':': ['...', '.#.', '.#.', '...', '.#.', '.#.', '...'],
    '.': ['...', '...', '...', '...', '...', '.#.', '...'],
    '-': ['.....', '.....', '.....', '#####', '.....', '.....', '.....'],
    ' ': ['...', '...', '...', '...', '...', '...', '...']
  };

  /* Measure a string in font pixels (not screen pixels). */
  function measure(text, gap) {
    gap = gap == null ? 1 : gap;
    var w = 0;
    for (var i = 0; i < text.length; i++) {
      var g = G[text[i]] || G[' '];
      w += g[0].length + (i < text.length - 1 ? gap : 0);
    }
    return { w: w, h: 7 };
  }

  /* Draw text with square pixels. opts: {scale, color, shadow, shadowColor, gap} */
  function draw(ctx, text, x, y, opts) {
    opts = opts || {};
    var s = opts.scale || 4;
    var gap = opts.gap == null ? 1 : opts.gap;
    var cursor = x;
    for (var i = 0; i < text.length; i++) {
      var g = G[text[i]] || G[' '];
      for (var r = 0; r < g.length; r++) {
        for (var c = 0; c < g[r].length; c++) {
          if (g[r][c] !== '#') continue;
          var px = cursor + c * s;
          var py = y + r * s;
          if (opts.shadow) {
            ctx.fillStyle = opts.shadowColor || 'rgba(0,0,0,.25)';
            ctx.fillRect(px + opts.shadow * s, py + opts.shadow * s, s, s);
          }
          ctx.fillStyle = opts.color || '#000';
          ctx.fillRect(px, py, s, s);
        }
      }
      cursor += (g[0].length + gap) * s;
    }
  }

  global.PixelFont = { draw: draw, measure: measure, glyphs: G };
})(window);
