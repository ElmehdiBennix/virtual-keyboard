--!nonstrict
-- Lock-screen on-screen keyboard for Noctalia's ext-session-lock surface.
--
-- This is a [[desktop_widget]] entry, not a layer: ext-session-lock surfaces
-- always stay above regular layer-shell surfaces, while Noctalia renders
-- plugin desktop widgets inside the lock surface itself. The user adds this
-- widget once in Settings -> Lock Screen widgets.
--
-- The root keeps a fixed intrinsic size in both the collapsed (handle) and
-- expanded (keyboard) states so the desktop widget host does not rescale the
-- content when the keyboard opens. Give the widget a matching box (about
-- 860 x 238 logical pixels) in the lock-screen widget editor.

local Backend = require("./core/backend.luau")
local KeyboardUi = require("./core/keyboard_ui.luau")
local Layout = require("./core/layout.luau")

local WIDGET_WIDTH = 860
local WIDGET_HEIGHT = 238

local expanded = false
local page = "letters"
local shift = false
local physical = {}
local initialPhysical = noctalia.state.get("vk.physical")
if type(initialPhysical) == "table" then
  physical = initialPhysical
end
local backendOk = Backend.available()

local render

local function collapse()
  expanded = false
  page = "letters"
  shift = false
  render()
end

local function activate(key, useAlt)
  local action = useAlt and key.alt or key.action
  if action == nil then
    return
  end

  if action.kind == "page" then
    page = action.page or "letters"
    shift = false
    render()
    return
  end
  if action.kind == "shift" then
    shift = not shift
    render()
    return
  end
  if action.kind == "close" then
    collapse()
    return
  end

  local sent = false
  if action.kind == "char" then
    sent = Backend.sendText(KeyboardUi.char_text(action, shift), { notify = false })
  elseif action.kind == "key" then
    sent = Backend.sendKey(action.name, { notify = false })
  end

  local changed = false
  if not sent then
    backendOk = false
    changed = true
  end
  if shift then
    shift = false
    changed = true
  end
  if changed then
    render()
  end
end

render = function()
  if not expanded then
    desktopWidget.render(ui.column({
      width = WIDGET_WIDTH,
      height = WIDGET_HEIGHT,
      align = "end",
      justify = "end",
    }, {
      ui.button({
        key = "lockscreen-handle",
        glyph = "keyboard",
        variant = "primary",
        width = 64,
        height = 64,
        tooltip = noctalia.tr("keyboard.handle"),
        onClick = function()
          expanded = true
          page = "letters"
          shift = false
          local currentPhysical = noctalia.state.get("vk.physical")
          physical = type(currentPhysical) == "table" and currentPhysical or {}
          backendOk = Backend.available()
          render()
        end,
      }),
    }))
    return
  end

  if not backendOk then
    desktopWidget.render(KeyboardUi.setup_tree({
      width = WIDGET_WIDTH,
      height = WIDGET_HEIGHT,
      onRecheck = function()
        backendOk = Backend.available()
        render()
      end,
      onClose = collapse,
    }))
    return
  end

  desktopWidget.render(KeyboardUi.keyboard_tree({
    rows = Layout.rows("standard", page),
    shift = shift,
    physical = physical,
    width = WIDGET_WIDTH,
    height = WIDGET_HEIGHT,
    padding = 10,
    keyHeight = 50,
    onActivate = activate,
  }))
end

noctalia.state.watch("vk.physical", function(value)
  physical = type(value) == "table" and value or {}
  if expanded and backendOk then
    render()
  end
end)

render()
