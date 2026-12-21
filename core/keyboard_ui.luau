--!nonstrict
-- Declarative UI builders shared by the panels and the lock-screen widget.
-- Keys use controls available to both panels and desktop widgets: ui.column,
-- ui.row, ui.label, and ui.button. The panel-only toolbar also uses ui.spacer
-- and ui.slider; the lock-screen widget has no toolbar.

local Physical = require("./physical.luau")

local M = {}

function M.char_text(action, shift, caps)
  if action == nil or action.kind ~= "char" then
    return ""
  end
  local value = action.value or ""
  if action.upper == nil then
    return value
  end
  local isLetter = #value == 1 and string.match(value, "^[a-z]$") ~= nil
  if isLetter then
    -- Caps Lock toggles letter case like a real keyboard; Shift reverses it
    -- while Caps Lock is active.
    local uppercase = (shift == true) ~= (caps == true)
    return uppercase and action.upper or value
  end
  if shift then
    return action.upper
  end
  return value
end

local function is_ascii_letter(value)
  return type(value) == "string" and #value == 1 and string.match(value, "^[a-z]$") ~= nil
end

-- Modified number and punctuation keys show both legends stacked (for example
-- "!" above "1"). Plain letters keep their dynamic case label and keys with a
-- right-click alternate but no Shift legend stay plain buttons so the
-- alternate remains reachable.
local function dual_labels(key)
  local action = key.action
  if action == nil or action.kind ~= "char" then
    return nil
  end
  local value = action.value
  local upper = action.upper
  if type(value) ~= "string" or type(upper) ~= "string" then
    return nil
  end
  if value == "" or value == " " or upper == "" or upper == value then
    return nil
  end
  if is_ascii_letter(value) then
    return nil
  end
  return value, upper
end

local function key_selected(key, opts)
  local action = key.action
  local selected = false
  if action.kind == "shift" then
    selected = opts.shift == true
  elseif action.kind == "caps" then
    selected = opts.caps == true
  elseif action.kind == "mod" then
    selected = opts.mods ~= nil and opts.mods[action.mod] == true
  end
  if not selected and opts.physical ~= nil then
    selected = Physical.is_active(opts.physical, Physical.key_token(key))
  end
  return selected
end

local function button_for(key, opts)
  local action = key.action
  local label = key.label
  if action.kind == "char" then
    label = M.char_text(action, opts.shift, opts.caps)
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
    props.fontSize = key.fontSize or opts.fontSize or 20
  end

  local selected = key_selected(key, opts)
  -- `selected` styles a secondary key with the primary colour. A key that is
  -- already primary (Return) would show no change, so invert it instead.
  local invert = selected and props.variant == "primary"
  props.selected = selected and not invert
  if selected then
    props.variant = invert and "secondary" or "primary"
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

local function dual_key_for(key, opts, base, upper)
  local selected = key_selected(key, opts)
  local shift = opts.shift == true
  local baseColor = selected and "on_primary" or "on_secondary_container"
  local upperColor
  if selected then
    upperColor = "on_primary/0.8"
  elseif shift then
    upperColor = "primary"
  else
    upperColor = "on_secondary_container/0.75"
  end
  local keyId = tostring(key.id or "key")
  local props = {
    key = key.id,
    height = opts.keyHeight or 50,
    flexGrow = key.flex or 1.0,
    gap = 0,
    paddingV = 2,
    align = "center",
    justify = "center",
    fill = selected and "primary" or "secondary_container",
    border = selected and "primary" or "outline_variant",
    borderWidth = 1,
    radius = 6,
    onClick = function()
      opts.onActivate(key, false)
    end,
  }
  return ui.column(props, {
    ui.label({
      key = keyId .. ".upper",
      text = upper,
      fontSize = 12,
      color = upperColor,
      maxLines = 1,
      textAlign = "center",
    }),
    ui.label({
      key = keyId .. ".base",
      text = base,
      fontSize = key.fontSize or opts.fontSize or 20,
      color = baseColor,
      maxLines = 1,
      textAlign = "center",
    }),
  })
end

local LAYOUT_OPTIONS = {
  {
    value = "standard",
    label = "keyboard.toolbar.standard",
    tooltip = "keyboard.toolbar.switch_standard",
  },
  {
    value = "split",
    label = "keyboard.toolbar.split",
    tooltip = "keyboard.toolbar.switch_split",
  },
  {
    value = "75",
    label = "keyboard.toolbar.kb75",
    tooltip = "keyboard.toolbar.switch_kb75",
  },
}

-- opts: { activeLayout, showLayouts, showCommand, showHide, compact, command?,
--         onLayout?, onClose? }
-- The command group is only built when showCommand is true and command is set.
function M.toolbar(opts)
  opts = opts or {}
  local showLayouts = opts.showLayouts ~= false
  local showCommand = opts.showCommand == true and opts.command ~= nil
  local showHide = opts.showHide == true
  local children = {}

  if showLayouts then
    for _, item in ipairs(LAYOUT_OPTIONS) do
      local isActive = opts.activeLayout == item.value
      children[#children + 1] = ui.button({
        key = "layout-" .. item.value,
        text = noctalia.tr(item.label),
        fontSize = 13,
        height = 34,
        variant = isActive and "primary" or "secondary",
        selected = isActive,
        tooltip = noctalia.tr(item.tooltip),
        onClick = function()
          if opts.onLayout ~= nil then
            opts.onLayout(item.value)
          end
        end,
      })
    end
  end

  local hasRight = showCommand or showHide
  if showLayouts and hasRight then
    children[#children + 1] = ui.spacer({ key = "toolbar-spacer", flexGrow = 1 })
  end

  if showCommand then
    local command = opts.command
    if command.label ~= nil and command.label ~= "" then
      children[#children + 1] = ui.label({
        key = "command-label",
        text = command.label,
        fontSize = 13,
        color = "on_surface_variant",
        maxWidth = opts.compact and 68 or 140,
        maxLines = 1,
      })
    end
    children[#children + 1] = ui.slider({
      key = "command-slider",
      width = opts.compact and 150 or 190,
      controlSize = "sm",
      min = command.min or 0,
      max = command.max or 100,
      step = command.step or 1,
      value = command.value or 0,
      enabled = command.enabled == true,
      onChange = function(raw)
        if command.onChange ~= nil then
          command.onChange(raw)
        end
      end,
      onDragEnd = function()
        if command.onDragEnd ~= nil then
          command.onDragEnd()
        end
      end,
    })
    children[#children + 1] = ui.label({
      key = "command-value",
      text = command.ready and (tostring(command.value or 0) .. "%") or "--",
      fontSize = 13,
      color = "on_surface_variant",
      width = opts.compact and 38 or 44,
      textAlign = "end",
      maxLines = 1,
    })
  end

  if showHide then
    children[#children + 1] = ui.button({
      key = "toolbar-hide",
      glyph = "chevron-down",
      glyphSize = 20,
      variant = "secondary",
      width = 38,
      height = 34,
      tooltip = noctalia.tr("keyboard.hide"),
      onClick = function()
        if opts.onClose ~= nil then
          opts.onClose()
        end
      end,
    })
  end

  local justify = "start"
  if not showLayouts and hasRight then
    justify = "end"
  end
  return ui.row({
    key = "toolbar",
    height = 36,
    gap = 8,
    align = "center",
    justify = justify,
  }, children)
end

-- opts: { rows, shift, caps?, mods?, physical?, width?, height?, padding?,
--         gap?, keyHeight?, fontSize?, toolbar?, omitClose?, onActivate }
-- When width/height are omitted the tree fills its host panel; when supplied
-- (lock-screen desktop widget) it keeps a stable intrinsic size so toggling
-- between the handle and the keyboard does not rescale the widget.
function M.keyboard_tree(opts)
  local gap = opts.gap or 6
  local children = {}
  if opts.toolbar ~= nil then
    children[#children + 1] = opts.toolbar
  end
  for r = 1, #opts.rows do
    local buttons = {}
    local row = opts.rows[r]
    for i = 1, #row do
      local key = row[i]
      local skip = opts.omitClose == true
        and key.action ~= nil
        and key.action.kind == "close"
      if not skip then
        local base, upper = dual_labels(key)
        if base ~= nil then
          buttons[#buttons + 1] = dual_key_for(key, opts, base, upper)
        else
          buttons[#buttons + 1] = button_for(key, opts)
        end
      end
    end
    children[#children + 1] = ui.row({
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

  return ui.column(props, children)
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
