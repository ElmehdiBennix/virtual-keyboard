--!nonstrict
-- Standard on-screen keyboard panel.

local PanelApp = require("./core/panel_app.luau")

local app = PanelApp.new({
  entryKey = "keyboard",
  form = "standard",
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
