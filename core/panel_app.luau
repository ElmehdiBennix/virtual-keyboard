--!nonstrict
-- Shared implementation for the keyboard panels (standard, split halves, 75%).
-- Each panel entry file is a thin wrapper around M.new().

local Backend = require("./backend.luau")
local Command = require("./command.luau")
local KeyboardUi = require("./keyboard_ui.luau")
local Layout = require("./layout.luau")
local State = require("./state.luau")

local M = {}

local FORM_LAYOUT = {
  standard = "standard",
  split_left = "split",
  split_right = "split",
  kb75 = "75",
}

local function validLayout(value)
  if value == "standard" or value == "split" or value == "75" then
    return value
  end
  return nil
end

local function currentLayout(fallback)
  local status = noctalia.state.get("vk.status")
  if type(status) == "table" then
    local layout = validLayout(status.layout)
    if layout ~= nil then
      return layout
    end
  end
  return fallback
end

function M.new(opts)
  local fallbackLayout = FORM_LAYOUT[opts.form] or "standard"
  local self = {
    entryKey = opts.entryKey,
    form = opts.form,
    page = "letters",
    shift = false,
    caps = false,
    mods = { ctrl = false, alt = false, super = false },
    physical = {},
    backendOk = false,
    open = false,
    activeLayout = currentLayout(fallbackLayout),
    command = {
      label = "",
      query = "",
      setCommand = "",
      value = 0,
      ready = false,
      available = false,
      token = 0,
    },
  }

  local initialPhysical = noctalia.state.get("vk.physical")
  if type(initialPhysical) == "table" then
    self.physical = initialPhysical
  end

  local function clearMods()
    local changed = false
    for mod, active in pairs(self.mods) do
      if active then
        self.mods[mod] = false
        changed = true
      end
    end
    return changed
  end

  local function loadCommandConfig()
    local config = Command.config()
    self.command.label = config.label
    self.command.query = config.query
    self.command.setCommand = config.setCommand
    self.command.available = config.query ~= "" and config.setCommand ~= ""
  end

  local function hasCommandSlider()
    return self.form ~= "split_left"
  end

  local function refreshCommand()
    self.command.token = self.command.token + 1
    local token = self.command.token
    loadCommandConfig()
    self.command.ready = false
    if not self.command.available or not hasCommandSlider() then
      return
    end
    local config = {
      query = self.command.query,
      setCommand = self.command.setCommand,
    }
    Command.query(config, function(value)
      if token ~= self.command.token then
        return
      end
      if value ~= nil then
        self.command.value = value
        self.command.ready = true
      else
        self.command.ready = false
      end
      if self.open and self.backendOk then
        self.render()
      end
    end)
  end

  local function switchLayout(target)
    local nextLayout = validLayout(target)
    if nextLayout == nil or nextLayout == self.activeLayout then
      return
    end
    State.activity()
    State.send("layout", { layout = nextLayout })
  end

  local function onCommandChange(raw)
    local value = tonumber(raw)
    if value == nil then
      return
    end
    State.activity()
    value = math.floor(value + 0.5)
    if value < 0 then
      value = 0
    elseif value > 100 then
      value = 100
    end
    if value == self.command.value then
      return
    end
    self.command.value = value
    if self.open and self.backendOk then
      self.render()
    end
  end

  local function onCommandDragEnd()
    if not self.command.available or not self.command.ready then
      return
    end
    State.activity()
    Command.apply({ setCommand = self.command.setCommand }, self.command.value)
    if self.open and self.backendOk then
      self.render()
    end
  end

  function self.setupTree()
    panel.render(KeyboardUi.setup_tree({
      onRecheck = function()
        self.backendOk = Backend.available()
        if self.backendOk then
          if hasCommandSlider() then
            refreshCommand()
          else
            loadCommandConfig()
          end
        end
        self.render()
      end,
      onClose = function()
        panel.close()
      end,
    }))
  end

  local function toolbarTree()
    local showLayouts = self.form ~= "split_right"
    local showCommand = self.form ~= "split_left" and self.command.available
    local showHide = self.form ~= "split_left"
    local compact = self.form == "split_left" or self.form == "split_right"
    local commandOpts = nil
    if showCommand then
      commandOpts = {
        label = self.command.label,
        value = self.command.value,
        ready = self.command.ready,
        enabled = self.command.ready,
        min = 0,
        max = 100,
        step = 1,
        onChange = function(raw)
          onCommandChange(raw)
        end,
        onDragEnd = function()
          onCommandDragEnd()
        end,
      }
    end
    return KeyboardUi.toolbar({
      activeLayout = self.activeLayout,
      showLayouts = showLayouts,
      showCommand = showCommand,
      showHide = showHide,
      compact = compact,
      command = commandOpts,
      onLayout = function(target)
        switchLayout(target)
      end,
      onClose = function()
        panel.close()
      end,
    })
  end

  function self.render()
    if not self.backendOk then
      self.setupTree()
      return
    end
    panel.render(KeyboardUi.keyboard_tree({
      rows = Layout.rows(self.form, self.page),
      shift = self.shift,
      caps = self.caps,
      mods = self.mods,
      physical = self.physical,
      padding = 10,
      omitClose = true,
      toolbar = toolbarTree(),
      onActivate = function(key, useAlt)
        self.activate(key, useAlt)
      end,
    }))
  end

  function self.activate(key, useAlt)
    local action = useAlt and key.alt or key.action
    if action == nil then
      return
    end
    State.activity()

    if action.kind == "page" then
      self.page = action.page or "letters"
      self.shift = false
      clearMods()
      self.render()
      return
    end
    if action.kind == "shift" then
      self.shift = not self.shift
      self.render()
      return
    end
    if action.kind == "caps" then
      self.caps = not self.caps
      self.render()
      return
    end
    if action.kind == "mod" then
      self.mods[action.mod] = not self.mods[action.mod]
      self.render()
      return
    end
    if action.kind == "close" then
      panel.close()
      return
    end

    -- Shift is folded into the text for character keys; named keys (Tab,
    -- arrows, F-keys, ...) need it as a real wtype modifier.
    local charMods = {}
    local keyMods = {}
    if self.shift then
      keyMods[#keyMods + 1] = "shift"
    end
    if self.mods.ctrl then
      charMods[#charMods + 1] = "ctrl"
      keyMods[#keyMods + 1] = "ctrl"
    end
    if self.mods.alt then
      charMods[#charMods + 1] = "alt"
      keyMods[#keyMods + 1] = "alt"
    end
    if self.mods.super then
      charMods[#charMods + 1] = "logo"
      keyMods[#keyMods + 1] = "logo"
    end
    if self.shift and #charMods > 0 then
      -- Shift + another modifier (for example Ctrl+Shift+T) needs Shift as a
      -- real modifier in addition to the shifted character, so apps see the
      -- full modifier state.
      table.insert(charMods, 1, "shift")
    end

    local sent = false
    if action.kind == "char" then
      sent = Backend.sendText(KeyboardUi.char_text(action, self.shift, self.caps), {
        notify = true,
        modifiers = charMods,
      })
    elseif action.kind == "key" then
      sent = Backend.sendKey(action.name, { notify = true, modifiers = keyMods })
    end

    local changed = false
    if not sent then
      self.backendOk = false
      changed = true
    end
    if self.shift then
      self.shift = false
      changed = true
    end
    if clearMods() then
      changed = true
    end
    if changed then
      self.render()
    end
  end

  function self.onOpen(_context)
    self.open = true
    self.page = "letters"
    self.shift = false
    self.caps = false
    clearMods()
    self.activeLayout = currentLayout(fallbackLayout)
    local currentPhysical = noctalia.state.get("vk.physical")
    self.physical = type(currentPhysical) == "table" and currentPhysical or {}
    self.backendOk = Backend.available()
    State.panel(self.entryKey, true)
    State.activity()
    refreshCommand()
    self.render()
  end

  function self.onClose()
    self.open = false
    self.command.token = self.command.token + 1
    State.panel(self.entryKey, false)
  end

  function self.onConfigChanged()
    self.backendOk = Backend.available()
    if self.open then
      if self.backendOk and hasCommandSlider() then
        refreshCommand()
      else
        loadCommandConfig()
      end
      self.render()
    else
      loadCommandConfig()
    end
  end

  noctalia.state.watch("vk.physical", function(value)
    self.physical = type(value) == "table" and value or {}
    if self.open and self.backendOk then
      self.render()
    end
  end)

  noctalia.state.watch("vk.status", function(status)
    if type(status) ~= "table" then
      return
    end
    local nextLayout = validLayout(status.layout)
    if nextLayout == nil or nextLayout == self.activeLayout then
      return
    end
    self.activeLayout = nextLayout
    if self.open and self.backendOk then
      self.render()
    end
  end)

  loadCommandConfig()
  return self
end

return M
