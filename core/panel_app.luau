--!nonstrict
-- Shared implementation for the three keyboard panels (standard, split left,
-- split right). Each panel entry file is a thin wrapper around M.new().

local Backend = require("./backend.luau")
local KeyboardUi = require("./keyboard_ui.luau")
local Layout = require("./layout.luau")
local State = require("./state.luau")

local M = {}

function M.new(opts)
  local self = {
    entryKey = opts.entryKey,
    form = opts.form,
    page = "letters",
    shift = false,
    backendOk = false,
    open = false,
  }

  function self.setupTree()
    panel.render(KeyboardUi.setup_tree({
      onRecheck = function()
        self.backendOk = Backend.available()
        self.render()
      end,
      onClose = function()
        panel.close()
      end,
    }))
  end

  function self.render()
    if not self.backendOk then
      self.setupTree()
      return
    end
    panel.render(KeyboardUi.keyboard_tree({
      rows = Layout.rows(self.form, self.page),
      shift = self.shift,
      padding = 10,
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
      self.render()
      return
    end
    if action.kind == "shift" then
      self.shift = not self.shift
      self.render()
      return
    end
    if action.kind == "close" then
      panel.close()
      return
    end

    local sent = false
    if action.kind == "char" then
      sent = Backend.sendText(KeyboardUi.char_text(action, self.shift), { notify = true })
    elseif action.kind == "key" then
      sent = Backend.sendKey(action.name, { notify = true })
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
    if changed then
      self.render()
    end
  end

  function self.onOpen(_context)
    self.open = true
    self.page = "letters"
    self.shift = false
    self.backendOk = Backend.available()
    State.panel(self.entryKey, true)
    State.activity()
    self.render()
  end

  function self.onClose()
    self.open = false
    State.panel(self.entryKey, false)
  end

  function self.onConfigChanged()
    self.backendOk = Backend.available()
    if self.open then
      self.render()
    end
  end

  return self
end

return M
