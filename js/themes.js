/* themes.js - Catppuccin flavors (plus a few pastels), and the cat's palette.
   Fur colour is picked separately from the theme, so any cat works on any flavor. */
(function (global) {
  'use strict';

  function hex(c) {
    c = c.replace('#', '');
    if (c.length === 3) c = c[0] + c[0] + c[1] + c[1] + c[2] + c[2];
    return [parseInt(c.slice(0, 2), 16), parseInt(c.slice(2, 4), 16), parseInt(c.slice(4, 6), 16)];
  }
  function mix(a, b, t) {
    var A = hex(a), B = hex(b);
    var r = Math.round(A[0] + (B[0] - A[0]) * t);
    var g = Math.round(A[1] + (B[1] - A[1]) * t);
    var bl = Math.round(A[2] + (B[2] - A[2]) * t);
    return '#' + [r, g, bl].map(function (v) { return ('0' + v.toString(16)).slice(-2); }).join('');
  }

  var THEMES = [
    {
      id: 'mocha', name: 'Catppuccin Mocha', dark: true,
      css: {
        bg: '#1e1e2e', bg2: '#181825', panel: '#313244', panel2: '#45475a',
        ink: '#cdd6f4', inkDim: '#a6adc8', border: '#11111b',
        accent: '#cba6f7', accent2: '#f5c2e7',
        focus: '#f38ba8', short: '#a6e3a1', long: '#89b4fa', dot: '#45475a'
      },
      accents: { pink: '#f5c2e7', mauve: '#cba6f7', blue: '#89b4fa', green: '#a6e3a1', peach: '#fab387', yellow: '#f9e2af', teal: '#94e2d5', cream: '#f5e0dc', red: '#eba0ac' }
    },
    {
      id: 'macchiato', name: 'Catppuccin Macchiato', dark: true,
      css: {
        bg: '#24273a', bg2: '#1e2030', panel: '#363a4f', panel2: '#494d64',
        ink: '#cad3f5', inkDim: '#a5adcb', border: '#181926',
        accent: '#c6a0f6', accent2: '#f5bde6',
        focus: '#ed8796', short: '#a6da95', long: '#8aadf4', dot: '#494d64'
      },
      accents: { pink: '#f5bde6', mauve: '#c6a0f6', blue: '#8aadf4', green: '#a6da95', peach: '#f5a97f', yellow: '#eed49f', teal: '#8bd5ca', cream: '#f4dbd6', red: '#ee99a0' }
    },
    {
      id: 'frappe', name: 'Catppuccin Frapp\u00e9', dark: true,
      css: {
        bg: '#303446', bg2: '#292c3c', panel: '#414559', panel2: '#51576d',
        ink: '#c6d0f5', inkDim: '#a5adce', border: '#232634',
        accent: '#ca9ee6', accent2: '#f4b8e4',
        focus: '#e78284', short: '#a6d189', long: '#8caaee', dot: '#51576d'
      },
      accents: { pink: '#f4b8e4', mauve: '#ca9ee6', blue: '#8caaee', green: '#a6d189', peach: '#ef9f76', yellow: '#e5c890', teal: '#81c8be', cream: '#f2d5cf', red: '#ea999c' }
    },
    {
      id: 'latte', name: 'Catppuccin Latte', dark: false,
      css: {
        bg: '#eff1f5', bg2: '#e6e9ef', panel: '#ffffff', panel2: '#e6e9ef',
        ink: '#4c4f69', inkDim: '#6c6f85', border: '#4c4f69',
        accent: '#8839ef', accent2: '#ea76cb',
        focus: '#d20f39', short: '#40a02b', long: '#1e66f5', dot: '#ccd0da'
      },
      accents: { pink: '#ea76cb', mauve: '#8839ef', blue: '#1e66f5', green: '#40a02b', peach: '#fe640b', yellow: '#df8e1d', teal: '#179299', cream: '#dc8a78', red: '#e64553' }
    },
    {
      id: 'cotton', name: 'Cotton Candy', dark: false,
      css: {
        bg: '#ffe3ef', bg2: '#ffc9e0', panel: '#fff6fa', panel2: '#ffe9f3',
        ink: '#4a2436', inkDim: '#9a6c84', border: '#4a2436',
        accent: '#ff8ab8', accent2: '#ffd166',
        focus: '#ff6fa8', short: '#5fd0c5', long: '#8aa7ff', dot: '#ffd3e6'
      },
      accents: { pink: '#ffb3d1', mauve: '#c9a0ff', blue: '#8aa7ff', green: '#8fd99f', peach: '#ffab76', yellow: '#ffd166', teal: '#5fd0c5', cream: '#fff0e0', red: '#ff7a8a' }
    },
    {
      id: 'mint', name: 'Mint Soda', dark: false,
      css: {
        bg: '#dff7ef', bg2: '#bdeadd', panel: '#f3fffb', panel2: '#dff7ef',
        ink: '#1f3f3a', inkDim: '#5f8a83', border: '#1f3f3a',
        accent: '#45c4a8', accent2: '#ffc75f',
        focus: '#2fb89b', short: '#6bb7ff', long: '#9d8cff', dot: '#c6ece0'
      },
      accents: { pink: '#ff9fc0', mauve: '#b49bff', blue: '#6bb7ff', green: '#8fd98f', peach: '#ffa877', yellow: '#ffc75f', teal: '#5fd3bb', cream: '#fff3e2', red: '#ff8080' }
    },
    {
      id: 'starlight', name: 'Starlight', dark: true,
      css: {
        bg: '#101014', bg2: '#07070a', panel: '#1b1b22', panel2: '#2a2a34',
        ink: '#f2efe6', inkDim: '#9a978c', border: '#000000',
        accent: '#e8c46a', accent2: '#8fd4ff',
        focus: '#e8c46a', short: '#8fd4ff', long: '#c9a0ff', dot: '#2a2a34'
      },
      accents: { pink: '#e8948f', mauve: '#c9a0ff', blue: '#8fd4ff', green: '#9bd98f', peach: '#e8a86a', yellow: '#e8c46a', teal: '#7fd4c4', cream: '#f2efe6', red: '#e06a6a' }
    }
  ];

  var CAT_COLORS = ['pink', 'mauve', 'blue', 'green', 'peach', 'yellow', 'teal', 'cream'];

  var byId = {};
  THEMES.forEach(function (t) { byId[t.id] = t; });

  function get(id) { return byId[id] || THEMES[0]; }

  /* Build the sprite palette: flat colours only, no shading ramps. */
  function sprite(themeId, catColor) {
    var t = get(themeId);
    var fur = t.accents[catColor] || t.accents.blue;
    var dark = t.css.border;
    var pinkFur = catColor === 'pink';
    return {
      o: mix(fur, dark, 0.72),
      b: fur,
      d: mix(fur, dark, 0.22),
      w: mix(fur, '#ffffff', 0.72),
      i: pinkFur ? mix(t.accents.red, fur, 0.25) : t.accents.pink,
      p: mix(pinkFur ? t.accents.red : t.accents.pink, fur, 0.4),
      n: pinkFur ? t.accents.red : t.accents.pink,
      e: dark,
      c: t.accents.yellow,
      C: '#fdf6e3',
      k: dark
    };
  }

  function apply(id) {
    var t = get(id);
    var root = document.documentElement;
    Object.keys(t.css).forEach(function (k) {
      root.style.setProperty('--' + k.replace(/([A-Z])/g, '-$1').toLowerCase(), t.css[k]);
    });
    root.setAttribute('data-theme', t.id);
    root.setAttribute('data-dark', t.dark ? 'yes' : 'no');
    return t;
  }

  global.Themes = {
    list: THEMES,
    catColors: CAT_COLORS,
    get: get,
    sprite: sprite,
    apply: apply,
    mix: mix
  };
})(window);
