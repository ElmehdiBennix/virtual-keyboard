--!nonstrict
-- Declarative UI builders shared by the panels and the lock-screen widget.
-- Only controls available to both panels and desktop widgets are used here:
-- ui.column, ui.row, ui.label and ui.button.

local M = {}

function M.char_text(action, shift)
  if action == nil or action.kind ~= "char" then
    return ""
  end
  if shift and action.upper ~= nil then
    return action.upper
  end
  return action.value or ""
end

local function button_for(key, opts)
  local action = key.action
  local label = key.label
  if action.kind == "char" then
    label = M.char_text(action, opts.shift)
    -- The space bar types " " but should still display its name.
    if label == " " or label == "" then
      label = key.label
    end
  end

  local props = {
    key = key.id,
    height = opts.keyHeight or 50,
    flexGrow = key.flex or 1.0,
    variant = key.variant or "secondary",
  }
  if key.glyph ~= nil then
    props.glyph = key.glyph
    props.glyphSize = opts.glyphSize or 22
  else
    props.text = label or ""
    props.fontSize = opts.fontSize or 20
  end

  if action.kind == "shift" then
    props.selected = opts.shift == true
    if opts.shift then
      props.variant = "primary"
    end
  end

  local tooltip = key.tooltip
  if key.alt ~= nil and tooltip == nil then
    local altText = key.alt.value or ""
    if opts.shift and key.alt.upper ~= nil then
      altText = key.alt.upper
    end
    tooltip = (label or key.label or "") .. "  ·  " .. altText
  end
  props.tooltip = tooltip

  props.onClick = function()
    opts.onActivate(key, false)
  end
  if key.alt ~= nil then
    props.onRightClick = function()
      opts.onActivate(key, true)
    end
  end

  return ui.button(props)
end

-- opts: { rows, shift, width?, height?, padding?, gap?, keyHeight?, fontSize?, onActivate }
-- When width/height are omitted the tree fills its host panel; when supplied
-- (lock-screen desktop widget) it keeps a stable intrinsic size so toggling
-- between the handle and the keyboard does not rescale the widget.
function M.keyboard_tree(opts)
  local gap = opts.gap or 6
  local rowNodes = {}
  for r = 1, #opts.rows do
    local buttons = {}
    local row = opts.rows[r]
    for i = 1, #row do
      buttons[#buttons + 1] = button_for(row[i], opts)
    end
    rowNodes[#rowNodes + 1] = ui.row({
      key = "row" .. r,
      gap = gap,
      align = "stretch",
    }, buttons)
  end

  local props = {
    gap = gap,
    padding = opts.padding or 10,
    fill = "surface_container",
    radius = 18,
    align = "stretch",
  }
  if opts.width ~= nil then
    props.width = opts.width
  end
  if opts.height ~= nil then
    props.height = opts.height
  else
    props.flexGrow = 1
  end

  return ui.column(props, rowNodes)
end

-- opts: { width?, height?, onRecheck, onClose? }
function M.setup_tree(opts)
  local children = {
    ui.label({
      text = noctalia.tr("keyboard.setup.title"),
      fontSize = 20,
      fontWeight = "bold",
      color = "primary",
    }),
    ui.label({
      text = noctalia.tr("keyboard.setup.body"),
      fontSize = 14,
      color = "on_surface",
      textAlign = "center",
      maxWidth = 660,
      maxLines = 4,
    }),
  }

  local buttons = {}
  if opts.onRecheck ~= nil then
    buttons[#buttons + 1] = ui.button({
      key = "setup-recheck",
      text = noctalia.tr("keyboard.setup.recheck"),
      variant = "primary",
      onClick = function()
        opts.onRecheck()
      end,
    })
  end
  if opts.onClose ~= nil then
    buttons[#buttons + 1] = ui.button({
      key = "setup-close",
      text = noctalia.tr("keyboard.hide"),
      variant = "secondary",
      onClick = function()
        opts.onClose()
      end,
    })
  end
  if #buttons > 0 then
    children[#children + 1] = ui.row({ gap = 8, justify = "center" }, buttons)
  end

  local props = {
    gap = 12,
    padding = 20,
    fill = "surface_container",
    radius = 18,
    align = "center",
    justify = "center",
  }
  if opts.width ~= nil then
    props.width = opts.width
  end
  if opts.height ~= nil then
    props.height = opts.height
  else
    props.flexGrow = 1
  end

  return ui.column(props, children)
end

return M
