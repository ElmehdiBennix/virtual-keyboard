# Lock-screen keyboard

Noctalia renders the lock screen as an `ext-session-lock` surface. Layer-shell
panels — including this plugin's keyboard panels — are always below a lock
surface by protocol, so they cannot be shown while the screen is locked.

Noctalia's lock surface hosts Noctalia desktop widgets, and plugins can declare
`[[desktop_widget]]` entries. Virtual Keyboard therefore ships
`lockscreen.luau` as a desktop widget. The plugin does not touch your Noctalia
configuration: you add the widget once in the lock-screen widget settings and
the plugin renders into the box you give it.

## Adding the widget

1. Open the Noctalia lock-screen widget editor.
2. Add **Virtual Keyboard**.
3. Resize/position its box to roughly **860 × 238 logical pixels**, preferably
   bottom-center. The content is fitted and centered in the box; the plugin
   cannot resize the box at runtime.
4. Lock the screen.

The widget starts collapsed: it draws a transparent 860 × 238 root with a round
keyboard handle in its bottom-right corner. Tapping the handle expands the
keyboard inside the same box; the chevron-down key collapses it again.

## Behavior

- Uses the standard layout and its letters / symbols / accents pages.
- Shift is one-shot, like the session keyboard; modified keys show stacked
  base and Shift legends.
- Alternates (for example `a` → `à`, `?` → `¿`) are available by right-click.
- There is no top action row or command slider; the chevron-down key hides the
  keyboard and the saved layout setting remains standard on the lock screen.
- If `wtype` is missing, the expanded state shows the setup card with a
  **Check again** button instead of the keys.
- If injection fails, the lock-screen widget silently returns to the setup
  card on the next key press; it does not raise a notification that could
  disclose what was typed.

## Why typing works without a panel

`wtype` injects through the compositor's virtual-keyboard protocol as ordinary
keyboard events delivered to the focused client. While locked, Noctalia's lock
surface handles key events on the password field and refocuses that field on
key presses, so the injected characters reach the password prompt even after a
click on a widget button moves widget focus.

## Scope

Only the Noctalia lock screen is covered. Display-manager and greeter logins
(`ly`, `gtkgreet`, `tuigreet`, and similar) run without a Noctalia session and
are out of scope.

`wtype` passes text as process arguments, which are briefly visible to the
same user and root in the process table. The plugin never logs typed text.
