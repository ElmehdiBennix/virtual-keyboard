--!nonstrict
-- Right half of the split on-screen keyboard.

local PanelApp = require("./core/panel_app.luau")

local app = PanelApp.new({
  entryKey = "keyboard_right",
  form = "split_right",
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
