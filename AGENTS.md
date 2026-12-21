# AGENTS.md

## Project facts

- Noctalia plugin (`plugin_api = 30`, Noctalia v5.8.0+) implementing a Wayland on-screen keyboard. Luau sources, no build step, no test suite.
- Input backend is `wtype` only; the plugin never installs packages, runs `sudo`, or edits compositor/system config.
- Noctalia host APIs are globals (`noctalia`, `panel`, `ui`, `barWidget`, `desktopWidget`); entrypoints are declared in `plugin.toml`.
- Detailed user behavior lives in `README.md`; lock-screen rationale is in `docs/lockscreen.md`.

## Verification and local dev

- Only automated check: `noctalia plugins lint .` (validates `plugin.toml` and cross-checks declared settings against `noctalia.getConfig` keys used in code).
- Dev install from README: symlink the repo to `${XDG_DATA_HOME:-$HOME/.local/share}/noctalia/plugins/virtual-keyboard`, then `noctalia msg plugins enable rambeau/virtual-keyboard`.
- `.luau` edits hot-reload. Changes to `plugin.toml` or `translations/en.json` require `noctalia msg config-reload`.
- IPC example: `noctalia msg panel-toggle rambeau/virtual-keyboard:keyboard` (panel IDs are `rambeau/virtual-keyboard:<entry-id>`).

## Architecture and entry wiring

- Each `.luau` entry file runs in its own isolated VM. Entries may `require("./core/...")` for shared code but must not require or call other entry files; cross-entry communication goes through `noctalia.state`.
- `controller.luau` is the single owner of desired visibility, layout selection, timeout auto-hide, and handle visibility. It reconciles desired state with panel reports from `vk.panel.<entryKey>`.
- Keyboard panels must report open/close through `State.panel(...)` (see `core/panel_app.luau` and `handle.luau`). Adding or renaming a panel requires updating `controller.luau` (`ENTRY_IDS`, `ORDER`, `IS_KEYBOARD`) and `plugin.toml`; otherwise the controller retries/toggles it (2.5s toggle timeout, 5s retry backoff).
- Commands (`toggle`, `open`, `close`, `activity`) go through `core/state.luau`'s `State.send` using a monotonic `vk.cmdSeq`, because `state.watch` ignores repeated identical values. `bar.luau` and `handle.luau` send commands; panels close via `panel.close()` and let `onClose` report state.
- `core/layout.luau` is pure key data (`char`, `key`, `page`, `shift`, `close` action kinds) shared by panels and lock screen. `core/panel_app.luau` is shared by `panel.luau`, `split_left.luau`, and `split_right.luau`.
- `core/keyboard_ui.luau` builds both panel and desktop-widget trees; only `ui.column`, `ui.row`, `ui.label`, and `ui.button` are safe for desktop widgets.
- `lockscreen.luau` must remain a `[[desktop_widget]]`, not a panel: layer-shell panels are always below Noctalia's `ext-session-lock` surface. Its root box is fixed at 860×238 logical pixels.

## Non-negotiable constraints

- Privacy: never log typed text, `wtype` arguments/stderr, or add lock-screen error notifications that could reveal a password keystroke. `core/backend.luau` logs only exit status, and `lockscreen.luau` passes `notify = false` and falls back to the setup card on failure.
- Run `wtype` via `noctalia.runAsync` in argv form with `--` before text; never use a shell. Check availability with `noctalia.commandExists("wtype")` and keep the setup card + **Check again** flow.
- Stock Noctalia 5.8.0 buttons expose only `onClick`, `onRightClick`, and `onHover` — there are no press/release callbacks. Alternate characters use right-click; do not fake hold-to-repeat with double-click detection.
- Opening a keyboard resets to the letters page and clears one-shot Shift.
- All user-visible labels/tooltips use `noctalia.tr(...)`; keys live in `translations/en.json` (English only). Add translation keys alongside new UI text.
- Keep manifest settings in `plugin.toml` aligned with `noctalia.getConfig` keys in `controller.luau`/bar code; lint enforces this.
