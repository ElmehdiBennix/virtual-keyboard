--!nonstrict
-- 75% full-keyboard panel: a physical-style six-row layout on a 16u grid.

local PanelApp = require("./core/panel_app.luau")

local app = PanelApp.new({
  entryKey = "keyboard_75",
  form = "kb75",
})

function onOpen(context)
  app.onOpen(context)
end

function onClose()
  app.onClose()
end

function onConfigChanged()
  app.onConfigChanged()
end
