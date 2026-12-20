--!nonstrict
-- Optional floating keyboard handle. The controller opens this small
-- persistent panel only while the keyboard is closed and the handle setting
-- is enabled.

local State = require("./core/state.luau")

local function render()
  panel.render(ui.column({
    flexGrow = 1,
    padding = 4,
    align = "center",
    justify = "center",
  }, {
    ui.button({
      key = "handle-button",
      glyph = "keyboard",
      variant = "primary",
      width = 52,
      height = 52,
      tooltip = noctalia.tr("keyboard.handle"),
      onClick = function()
        State.send("toggle")
      end,
    }),
  }))
end

function onOpen(_context)
  State.panel("handle", true)
  render()
end

function onClose()
  State.panel("handle", false)
end
