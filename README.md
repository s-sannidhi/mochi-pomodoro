# Mochi

A productivity app for your Mac with a pixel-art desk buddy.

There are two versions:

- **`mac/`**: the native macOS app (Swift, AppKit + SwiftUI). One sidebar holds
  everything:
  - **Today**: what's overdue, due today, planned and done today, plus an
    "Up next" list. Unfinished plans carry over to the next day.
  - **Tasks**: subjects to group work, with Table, Board and Calendar views,
    due dates, notes with `[ ]` checklists, and progress bars.
  - **Focus**: a pomodoro timer with a daily goal and a streak. Pick the task
    you're working on and finished blocks are logged on it.
  - **Quick capture**: press `⌥ Space` in any app to add a task. Type
    `#subject` to file it and `@tomorrow`, `@fri` or `@12/5` for a due date.
  - **Reminders**: a morning summary of what's due and an evening heads-up
    for tomorrow.

  Mochi lives on your desktop. He works at his laptop during focus, sips cocoa
  on breaks, cheers when you finish a task, sweats when something is overdue,
  and shows the time and your current task when you hover him. Click him for a
  menu to start or pause, switch tasks, tick off what you're on, or open the
  window. There are 12 mascots to choose from, plus Catppuccin themes.
- **The web version** (repo root): the original browser build, described below.

## Mac app

Needs macOS 14+ and Xcode's command line tools.

```bash
cd mac
./build.sh                      # builds mac/build/Mochi.app
cp -R build/Mochi.app /Applications/
```

## Web version

Zero dependencies, zero build step, works offline.

### Running it

```bash
python3 -m http.server 8777 --bind 127.0.0.1
```

Then open <http://127.0.0.1:8777>.

Opening `index.html` directly also works, but some browsers restrict
`localStorage` on `file://`, so settings and stats may not stick between
sessions. Serving it locally avoids that.

### What's in it

**Timer** &mdash; focus / short break / long break, configurable lengths, rounds per
long break, auto-start for breaks and for the next focus block, a task field, and
a countdown in the tab title. The running clock survives a page refresh.

**Mochi** &mdash; he walks around while the timer runs, curls up and sleeps during
breaks, cheers when a block finishes, and shows a pocket watch with the time left
when you hover or focus him. Click him for a cheer-up line. Size, wandering,
which corner he starts in, and whether he sticks around while paused are all
settings.

**Themes** &mdash; Catppuccin Mocha (default), Macchiato, Frapp&eacute;, and Latte, plus
Cotton Candy, Mint Soda, and Starlight. His fur colour is picked separately from
the theme, so any of the eight accent colours works on any flavor. Background
pattern and CRT scanlines are optional.

**Sound** &mdash; four alarm styles plus an optional tick, all synthesised with
WebAudio oscillators at runtime. Volume slider with a test button.

**Notifications** &mdash; optional desktop notifications when a block ends.

### Keyboard

| key | does |
| --- | --- |
| `space` | start / pause |
| `r` | reset the current block |
| `s` | skip to the next block |
| `t` | cycle theme |
| `,` | open settings |
| `1` `2` `3` | jump to focus / short / long |
| `esc` | close settings |

### Layout

```
index.html        markup
css/style.css     all styling
js/pixelfont.js   5x7 bitmap font for the big digits
js/sprites.js     Mochi's 16x16 sprite grids and poses
js/themes.js      theme definitions + sprite palette builder
js/audio.js       WebAudio alarm and tick synthesis
js/store.js       settings, stats, and run-state persistence
js/pet.js         the roaming buddy and his hover bubble
js/app.js         timer engine, rendering, settings wiring
```

### Art

Everything visual is drawn from pixel data written out in `js/sprites.js` and
`js/pixelfont.js` &mdash; no images, no sprite sheets, no web fonts, nothing fetched
from the network. Mochi is an original character; his poses are the base 16x16
grid with a few rows swapped out, which is why he stays chunky and readable at
any scale.

To change how he looks, edit the `BASE` rows in `js/sprites.js`. Each character
is one pixel: `b` fur, `i` inner ear, `e` eye, `n` nose, `.` transparent.

## License

MIT, see [LICENSE](LICENSE).
