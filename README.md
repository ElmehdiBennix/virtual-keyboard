# Virtual Keyboard

A touch on-screen keyboard for [Noctalia](https://noctalia.dev) sessions, with
a standard layout, a split two-hand layout, a physical-style 75% layout,
symbol and accented-character pages, a configurable command slider, and a
keyboard widget for the Noctalia lock screen.

Typing is injected with [`wtype`](https://github.com/atx/wtype) — the plugin is
honest about that: `wtype` is its only input backend in v0.1. The plugin never
installs packages, runs `sudo`, or changes compositor or system settings.

- Plugin ID: `rambeau/virtual-keyboard`
- License: MIT
- Plugin API: 30 (Noctalia v5.8.0+)

## Features

- **Standard layout** — one wide keyboard centered at the bottom of the screen.
- **Split layout** — two halves at the bottom-left and bottom-right corners for
  holding a tablet or handheld with both hands.
- **75% layout** — a physical-style six-row keyboard on a 16u grid: Esc,
  F1–F12, PrtSc, Pause, number row, Tab, Caps Lock, Shift, Ctrl, Alt, Super,
  and a right-hand navigation column (Del, Home, PgUp, PgDn, End, Right). Up
  sits under Enter beside right Shift, with Down below it and Left/Right on the
  bottom row.
- **Shifted legends on keys** — number and punctuation keys show both legends
  stacked (for example `!` above `1`) and use the upper character while Shift
  is latched.
- **Top action row** — switch between Standard, Split, and 75% layouts and hide
  the keyboard from a toolbar above the keys. Split halves share the row: the
  left half has the layout buttons and the right half has the command slider
  and Hide.
- **Command slider** — a top-right slider that runs a configurable command,
  defaulting to PipeWire volume through `wpctl` (see
  [Command slider](#command-slider)).
- **Physical key feedback** — when a physical keyboard is readable, pressing a
  physical key briefly highlights the matching key on the on-screen keyboard.
- **Pages** — letters, `?123` symbols, and `é` accents, reachable from the
  bottom row of the standard and split layouts.
- **Bottom-row controls** — Shift (one-shot), page switches, Space, Return,
  and Backspace; the lock-screen keyboard keeps its bottom Hide key.
- **Alternate characters** — secondary symbols are available on a right-click
  on letter keys and the `?`/`!` symbol keys (see
  [Hold and alternate actions](#hold-and-alternate-actions)).
- **Three ways to open it** — a bar widget, an optional floating handle, or the
  Noctalia panel command / IPC.
- **Auto-hide modes** — stay open (default), hide after an inactivity timeout,
  or start closed and open only when toggled.
- **Noctalia lock-screen keyboard** — a desktop-widget entry that renders on
  Noctalia's lock screen; see [Lock screen](#lock-screen).

## Requirements

- Noctalia v5.8.0 or newer (plugin API 30).
- A Wayland compositor that supports the `virtual-keyboard-unstable-v1`
  protocol (Hyprland, Sway, niri).
- `wtype` on `PATH` (package `wtype` on most distributions). The plugin does
  not install it. When `wtype` is missing, the keyboard shows a setup card with
  a **Check again** button instead of silently swallowing key presses.
- Optional, for physical key feedback: `python3` and read access to the
  keyboard's `/dev/input/event*` device (normally granted by `systemd-logind`
  to the active seat). If Python or the device is unavailable, the on-screen
  keyboard still works; only the physical-key highlight is skipped.
- Optional, for the default command slider: `wpctl` (WirePlumber). If the query
  command fails, the slider appears disabled with `--`; configure different
  query/set commands in the plugin settings or clear them to hide the slider.

## Installation

From a local checkout, drop the folder into Noctalia's local plugin directory,
then enable it:

```sh
mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/noctalia/plugins"
ln -sfn "$PWD" "${XDG_DATA_HOME:-$HOME/.local/share}/noctalia/plugins/virtual-keyboard"
noctalia msg plugins enable rambeau/virtual-keyboard
```

(A path *source* points at a parent directory that contains plugin folders, not
at the plugin folder itself.) Edits to `.luau` files hot-reload; manifest or
translation changes need `noctalia msg config-reload`. Then open the plugin's
settings to choose layout and auto-hide behavior.

Typing needs `wtype` installed; for example `sudo pacman -S wtype`,
`sudo apt install wtype`, or the equivalent for your distribution.

## Using the keyboard

### Opening and hiding

- **Bar widget** — add the **Virtual Keyboard** widget to a bar; clicking it
  toggles the keyboard.
- **Floating handle** — enable *Show floating handle* in plugin settings. A
  small round keyboard button sits in the bottom-right corner while the
  keyboard is closed.
- **IPC** — toggle the panel entry directly:

  ```sh
  noctalia msg panel-toggle rambeau/virtual-keyboard:keyboard
  ```

The **Hide** button in the top action row (chevron-down glyph) closes the
keyboard; in the split layout it is in the right half. The lock-screen
keyboard keeps its bottom-row chevron-down Hide key because it has no top
toolbar.

### Layouts and pages

- **Standard** — a single wide panel at the bottom of the screen.
- **Split** — a left half at the bottom-left and a right half at the
  bottom-right. Shift, Space, and the page keys live on the left; Hide,
  Backspace, and Return live on the right. The top action row is shared: the
  left half has the layout buttons and the right half has the command slider
  and Hide.
- **75%** — a physical-style six-row panel: Esc, F1–F12, PrtSc, Pause, and the
  number row (with shifted symbols); Tab, QWERTY, brackets, backslash; Caps
  Lock, home row, Enter; Shift, ZXCVBNM, punctuation, and Up under Enter beside
  right Shift; Ctrl, Alt, Super, Space, Left, Down, and Right on the bottom
  row. The right-hand column holds Del, Home, PgUp, PgDn, End, and Right from
  top to bottom. Shifted legends are drawn above the base legends on the
  number and punctuation keys. The alternate `é` characters remain available
  on letter keys by right-click.

Each panel has a top action row. Its **Standard**, **Split**, and **75%**
buttons switch layouts immediately for the open session; the saved `layout`
setting remains in effect on the next session, and changing that setting
clears the session override. In the split layout, each half's panel swaps in
place with the selected layout's panels.

In the standard and split layouts the bottom row switches between **letters**,
**?123** symbols, and **é** accented characters. Page changes are per panel
session; closing the keyboard always resets to the letters page. The 75% layout
is a single physical-style page.

### Modifiers and Caps Lock

Shift, Ctrl, Alt, and Super are one-shot latches: tap one to highlight it,
tap a key to send the combination (for example Ctrl + `c` or Alt + `Tab`), and
the latched modifier clears automatically. Ctrl, Alt, and Super are available
on the 75% layout; Shift is available on every layout.

Shift also selects the shifted character of number and punctuation keys on
every layout and page — for example Shift + `1` types `!`, Shift + `/` types
`?`, and Shift + `,` types `<`. Modified keys show both legends stacked, with
the upper legend highlighted while Shift is latched. Shifted accented letters
(Shift + `é` → `É`) work on the accent pages too.

Caps Lock latches uppercase letter typing until tapped again; tapping Shift
while Caps Lock is on reverses the case, like a physical keyboard. Caps Lock
is handled by the on-screen keyboard itself and does not change the desktop's
Caps Lock state outside the characters it sends.

### Command slider

The top-right command slider is driven by two plugin settings:

- **Query command** runs when the keyboard opens. Its output must contain a
  number from 0 to 100 (a decimal from 0.0 to 1.0 is treated as a fraction and
  scaled to 0–100). The default is
  `wpctl get-volume @DEFAULT_AUDIO_SINK@`.
- **Set command** is a shell command template run when the slider is released.
  `{value}` is replaced by the validated integer from 0 to 100. The default is
  `wpctl set-volume @DEFAULT_AUDIO_SINK@ {value}%`.

The slider label is configurable too. Clear the query or set command to hide
the slider entirely. If a command cannot run or returns no number, the slider
is disabled and shows `--`; failures are logged with exit status only, never
command output. The lock-screen keyboard does not include the toolbar or
command slider.

### Physical keyboard feedback

When the session can read a physical keyboard's `/dev/input/event*` device,
keys held on the physical keyboard highlight the matching keys in the open
on-screen keyboard. Modifier keys (Shift, Ctrl, Alt, Super), Caps Lock,
function keys, Page Up / Page Down, and the arrow keys all participate. This
is display feedback only: the plugin does not intercept, alter, or log those
physical keystrokes.

### Hold and alternate actions

Alternate characters are attached to letter keys and the `?`/`!` symbol keys —
for example `a` → `à`, `c` → `ç`, `?` → `¿`, and `!` → `¡`. A tooltip on each
such key shows both the primary and alternate characters. Comma and period use
stacked Shift legends instead (`,`/`<` and `.`/`>`); semicolon is on the
symbols page and the 75% semicolon key, and `…` is on the symbols page.

- **Alternate character** — right-click (or long-touch where the desktop
  translates a long touch to a right-click) to type the alternate character.
- **Hold to repeat** — not available in this release. Stock Noctalia v5.8.0
  plugin buttons expose only `onClick`, `onRightClick`, and `onHover`; there
  are no press/release callbacks, so the plugin cannot tell which key is being
  held down and therefore cannot implement hold-to-repeat or hold-for-alternate
  natively. This is a host API limitation, not a layout choice, and is tracked
  honestly here rather than faked with double-click detection.

### Auto-hide

Configured in the plugin settings:

| Setting | Behavior |
| --- | --- |
| `Open at start and stay open` (default) | The keyboard opens with Noctalia and stays open until you hide it. |
| `Hide after inactivity` | Closes after the configured number of seconds without a key press. |
| `Start closed, toggle manually` | Starts closed; opens only from the bar widget, handle, or IPC. |

The floating handle, when enabled, appears whenever the keyboard is closed and
disappears while it is open.

## Lock screen

The keyboard can be used on the **Noctalia lock screen** (the
`ext-session-lock` screen that asks for your password). Regular plugin panels
and layer-shell surfaces are always below the lock surface, so the keyboard is
shipped as a desktop-widget entry that Noctalia renders inside the lock surface
itself.

Setup:

1. Open Noctalia's lock-screen widget settings.
2. Add the **Virtual Keyboard** desktop widget once.
3. Give it a box of roughly **860 × 238 logical pixels** (for example at the
   bottom center of the screen). The widget fits its keyboard to the box; the
   plugin cannot resize the box at runtime.
4. Lock the screen. A keyboard handle appears in the widget's bottom-right
   corner (the widget root has a transparent background while collapsed). Tap
   it to expand the keyboard, tap the chevron-down key to collapse it.

The lock-screen keyboard always uses the standard layout and its own
letters / symbols / accents pages. Typing injects keys with `wtype` into the
lock surface's focused password field. If keys do not land in the field, tap
the password field first so it has focus — Noctalia's lock surface re-focuses
the password field on key events, so a focus shift from tapping a key
recovers on the next press.

Not supported: display-manager / greeter logins that run **before** your
session exists (`ly`, `gtkgreet`, `tuigreet`, and similar). Those do not host
Noctalia or its plugin runtime. This plugin covers only the Noctalia lock
screen inside a running session.

See [docs/lockscreen.md](docs/lockscreen.md) for more detail.

## Privacy note

`wtype` receives the typed text as process arguments, so while a key is being
sent it is briefly visible in the process table (to the same user and root).
This is inherent to `wtype`. The plugin itself never logs typed characters, and
the lock-screen keyboard never raises error notifications that could reveal
whether a password keystroke was typed.

Physical-key feedback reads raw key press/release events from readable
`/dev/input/event*` devices so it can highlight the corresponding on-screen
key. It maps Linux key codes only to visual key tokens; it never writes key
names, typed text, device paths, or key sequences to logs, disk, or the
cross-entry state beyond the set of keys currently held. The watcher is a
local user process and does not grab or consume input from the compositor.

## Limitations

- **No hold-to-repeat / timed long-press** — blocked on the stock Noctalia
  plugin UI callbacks; alternates use right-click.
- **One-shot modifiers** — Ctrl, Alt, Shift, and Super latch for the next
  key rather than staying held; Caps Lock is a local uppercase latch and does
  not toggle the desktop's Caps Lock state.
- **Layout switching is per session** — the toolbar changes the active panel
  until the saved `layout` setting changes or the plugin reloads; the
  lock-screen widget is always standard.
- **Right-click alternates need buttons** — keys with stacked Shift legends
  (number/punctuation keys, including comma and period) respond to left-click
  only because stock container callbacks have no `onRightClick`. Alternate
  characters remain on letter keys and `?`/`!`; `é` alternates stay on letter
  keys in every layout.
- **Command slider needs a working command** — the default volume slider uses
  `wpctl`; change the query/set commands if you use another mixer, or clear
  them to hide the slider.
- **Fixed desktop-widget box** — lock-screen widget size is chosen by the user
  in Noctalia's widget editor and the plugin cannot grow or shrink it.
- **`wtype` only** — requires a compositor supporting the virtual keyboard
  protocol; no auto-install and no permission changes.
- **Physical key feedback is best-effort** — requires `python3` and readable
  `/dev/input/event*` devices (seat ACLs); without them the highlight is
  silently unavailable.
- **No greeter logins** — see above.
- Key presses are not buffered before `wtype` creates its virtual keyboard;
  each key waits briefly inside `wtype` (`-s 15` for text, `-s 10` for named
  keys) to reduce dropped input.

## Development

From the plugin directory, lint the manifest and Luau sources:

```sh
noctalia plugins lint .
```

Reload the plugin by restarting Noctalia, or add it as a local source:

```sh
noctalia msg plugins source add dev path "$PWD"
noctalia msg plugins enable rambeau/virtual-keyboard
```

After editing Luau entries, Noctalia hot-reloads them. After editing
`plugin.toml` or `translations/en.json`, reload the Noctalia config.

Project layout:

| Path | Purpose |
| --- | --- |
| `plugin.toml` | Manifest: settings, bar widget, controller service, standard/split/75% panels, optional handle, lock-screen widget. |
| `core/layout.luau` | Key definitions for standard, split-left, split-right, and 75% forms and their pages. |
| `core/keyboard_ui.luau` | Shared declarative UI tree for panels and the lock-screen widget, including stacked Shift legends and the top action row. |
| `core/physical.luau` | Linux key-code to on-screen-key token mapping for physical feedback. |
| `core/command.luau` | Configurable command-slider query/set parsing and execution. |
| `core/backend.luau` | `wtype` detection and argv-form injection. Never logs typed text. |
| `core/panel_app.luau` | Shared panel behavior: rendering, Shift, Caps Lock, modifiers, page state, physical highlights, alternate actions, toolbar actions, and command slider. |
| `core/state.luau` | Cross-entry state helpers (`vk.cmd` with payloads, `vk.panel.*`). |
| `panel.luau`, `split_left.luau`, `split_right.luau`, `kb75.luau` | Panel entry wrappers. |
| `controller.luau` | Service that owns visibility, saved layout selection and session overrides, timeout auto-hide, the floating handle, and the physical-key watcher. |
| `scripts/keyboard_events.py` | Small evdev reader that emits physical key press/release codes for highlighting. |
| `bar.luau` | Bar widget toggling the keyboard and showing its state. |
| `handle.luau` | Optional floating handle panel. |
| `lockscreen.luau` | Lock-screen desktop widget (collapsed handle ↔ keyboard in a fixed box). |
| `translations/en.json` | English labels and tooltips. |
| `docs/lockscreen.md` | Lock-screen setup and behavior notes. |
