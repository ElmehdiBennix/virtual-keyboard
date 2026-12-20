# Virtual Keyboard

A touch on-screen keyboard for [Noctalia](https://noctalia.dev) sessions, with
a standard layout, a split two-hand layout, symbol and accented-character
pages, and a keyboard widget for the Noctalia lock screen.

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
- **Pages** — letters, `?123` symbols, and `é` accents, reachable from the
  bottom row of every layout.
- **Bottom-row controls** — Shift (one-shot), page switches, Space, Return,
  Backspace, and Hide.
- **Alternate characters** — secondary symbols are available on a right-click
  (see [Hold and alternate actions](#hold-and-alternate-actions)).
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

The on-screen **Hide** key (bottom-right, chevron-down glyph) closes the
keyboard; in the split layout it is in the right half.

### Layouts and pages

- **Standard** — a single centered panel at the bottom of the screen.
- **Split** — a left half at the bottom-left and a right half at the
  bottom-right. Shift, Space, and the page keys live on the left; Hide,
  Backspace, and Return live on the right. Switching the layout while the
  keyboard is open swaps the panels in place.

The bottom row switches between **letters**, **?123** symbols, and **é**
accented characters. Page changes are per panel session; closing the keyboard
always resets to the letters page.

### Hold and alternate actions

Alternate characters are attached to letter and punctuation keys — for example
`a` → `à`, `?` → `¿`, `,` → `;`, and `.` → `…`. A tooltip on each such key
shows both the primary and alternate characters.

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

## Limitations

- **No hold-to-repeat / timed long-press** — blocked on the stock Noctalia
  plugin UI callbacks; alternates use right-click.
- **A single global layout setting** — standard vs split applies to the
  session keyboard; the lock-screen widget is always standard.
- **Fixed desktop-widget box** — lock-screen widget size is chosen by the user
  in Noctalia's widget editor and the plugin cannot grow or shrink it.
- **`wtype` only** — requires a compositor supporting the virtual keyboard
  protocol; no auto-install and no permission changes.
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
| `plugin.toml` | Manifest: settings, bar widget, controller service, three panels, optional handle, lock-screen widget. |
| `core/layout.luau` | Key definitions for standard, split-left, and split-right forms and their letters/symbols/accents pages. |
| `core/keyboard_ui.luau` | Shared declarative UI tree for panels and the lock-screen widget. |
| `core/backend.luau` | `wtype` detection and argv-form injection. Never logs typed text. |
| `core/panel_app.luau` | Shared panel behavior: rendering, Shift, page state, alternate actions. |
| `core/state.luau` | Cross-entry state helpers (`vk.cmd`, `vk.panel.*`). |
| `panel.luau`, `split_left.luau`, `split_right.luau` | Panel entry wrappers. |
| `controller.luau` | Service that owns visibility, layout swaps, timeout auto-hide, and the floating handle. |
| `bar.luau` | Bar widget toggling the keyboard and showing its state. |
| `handle.luau` | Optional floating handle panel. |
| `lockscreen.luau` | Lock-screen desktop widget (collapsed handle ↔ keyboard in a fixed box). |
| `translations/en.json` | English labels and tooltips. |
| `docs/lockscreen.md` | Lock-screen setup and behavior notes. |
