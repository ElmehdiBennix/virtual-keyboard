--!nonstrict
-- Bar widget that shows whether the keyboard is open and toggles it.

local State = require("./core/state.luau")

local isOpen = false

local function render()
  local backendOk = noctalia.commandExists("wtype")
  barWidget.setGlyph("keyboard")
  barWidget.setText("")

  if not backendOk then
    barWidget.setColor("error")
  elseif isOpen then
    barWidget.setColor("primary")
  else
    barWidget.setColor("on_surface")
  end

  local tooltip
  if not backendOk then
    tooltip = noctalia.tr("bar.missing")
  elseif isOpen then
    tooltip = noctalia.tr("bar.open")
  else
    tooltip = noctalia.tr("bar.closed")
  end
  barWidget.setTooltip(tooltip)
end

function update()
  render()
end

function onClick()
  State.send("toggle")
end

noctalia.state.watch("vk.status", function(status)
  if type(status) == "table" then
    isOpen = status.open == true
  end
  render()
end)

local status = noctalia.state.get("vk.status")
if type(status) == "table" then
  isOpen = status.open == true
end

noctalia.setUpdateInterval(5000)
render()
