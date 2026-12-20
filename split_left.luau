--!nonstrict
-- Left half of the split on-screen keyboard.

local PanelApp = require("./core/panel_app.luau")

local app = PanelApp.new({
  entryKey = "keyboard_left",
  form = "split_left",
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
