--!nonstrict
-- Keyboard lifecycle controller.
--
-- The controller is the single owner of which panels should be open. It
-- reconciles that desired state with the panel entries' reported onOpen /
-- onClose state, handles auto-hide timeouts, swaps standard / split / 75%
-- panels when the layout setting changes, and shows the floating handle while
-- the keyboard is closed if enabled.
--
-- Entries communicate through noctalia.state:
--   vk.cmd            { seq, action = "toggle" | "open" | "close" | "activity" | "layout", layout? }
--   vk.open           desired keyboard visibility (controller-owned)
--   vk.status         published snapshot for the bar widget
--   vk.panel.<id>     actual panel visibility reported by panel entries
--   vk.last_activity  timestamp of the last key / open action
--   vk.physical       physical keys currently held, keyed by layout token

local Physical = require("./core/physical.luau")

local function shell_quote(value)
  local escaped = string.gsub(value, "'", "'\\''")
  return "'" .. escaped .. "'"
end

local physicalCounts = {}

local function publishPhysical()
  local active = {}
  for token, count in pairs(physicalCounts) do
    if count > 0 then
      active[token] = true
    end
  end
  noctalia.state.set("vk.physical", active)
end

local function onPhysicalLine(line)
  local code, pressed = string.match(line or "", "^(%d+) ([01])$")
  if code == nil then
    return
  end
  local token = Physical.token_for_code(tonumber(code))
  if token == nil then
    return
  end
  local count = physicalCounts[token] or 0
  if pressed == "1" then
    count = count + 1
  elseif count > 0 then
    count = count - 1
  else
    return
  end
  if count > 0 then
    physicalCounts[token] = count
  else
    physicalCounts[token] = nil
  end
  publishPhysical()
end

local function startPhysicalWatcher()
  noctalia.state.set("vk.physical", {})
  if not noctalia.commandExists("python3") then
    return
  end
  local dir = noctalia.pluginDir()
  if type(dir) ~= "string" or dir == "" then
    return
  end
  local script = dir .. "/scripts/keyboard_events.py"
  if not noctalia.fileExists(script) then
    return
  end
  noctalia.runStream("python3 " .. shell_quote(script), onPhysicalLine)
end

startPhysicalWatcher()

local ENTRY_IDS = {
  keyboard = "rambeau/virtual-keyboard:keyboard",
  keyboard_left = "rambeau/virtual-keyboard:keyboard_left",
  keyboard_right = "rambeau/virtual-keyboard:keyboard_right",
  keyboard_75 = "rambeau/virtual-keyboard:keyboard_75",
  handle = "rambeau/virtual-keyboard:handle",
}

local ORDER = { "keyboard", "keyboard_left", "keyboard_right", "keyboard_75", "handle" }

local IS_KEYBOARD = {
  keyboard = true,
  keyboard_left = true,
  keyboard_right = true,
  keyboard_75 = true,
}

local PANEL_TOGGLE_TIMEOUT_MS = 2500

local configuredLayout = "standard"
local layoutOverride = nil
local layout = "standard"
local autoHide = "stay_open"
local hideSeconds = 20
local showHandle = false

local function loadConfig()
  local layoutValue = noctalia.getConfig("layout")
  local nextLayout = "standard"
  if layoutValue == "split" or layoutValue == "75" then
    nextLayout = layoutValue
  end
  if nextLayout ~= configuredLayout then
    -- Changing the saved layout in settings clears a session toolbar override.
    configuredLayout = nextLayout
    layoutOverride = nil
  end
  layout = layoutOverride or configuredLayout

  local autoHideValue = noctalia.getConfig("auto_hide")
  if autoHideValue == "timeout" or autoHideValue == "manual" or autoHideValue == "stay_open" then
    autoHide = autoHideValue
  else
    autoHide = "stay_open"
  end

  hideSeconds = tonumber(noctalia.getConfig("auto_hide_seconds")) or 20
  if hideSeconds < 1 then
    hideSeconds = 20
  end

  showHandle = noctalia.getConfig("show_handle") == true
end

loadConfig()

local initialized = noctalia.state.get("vk.initialized") == true
local desiredOpen = noctalia.state.get("vk.open") == true
local lastActivity = tonumber(noctalia.state.get("vk.last_activity")) or noctalia.nowMs()
local actual = {}
for _, id in ipairs(ORDER) do
  actual[id] = noctalia.state.get("vk.panel." .. id) == true
end
local pending = {}
local retryAfter = {}
local lastSeq = 0
local publishedKey = nil

do
  local command = noctalia.state.get("vk.cmd")
  if type(command) == "table" then
    lastSeq = tonumber(command.seq) or 0
  end
end

local function touch()
  lastActivity = noctalia.nowMs()
  noctalia.state.set("vk.last_activity", lastActivity)
end

if not initialized then
  noctalia.state.set("vk.initialized", true)
  for _, id in ipairs(ORDER) do
    actual[id] = false
    noctalia.state.set("vk.panel." .. id, false)
  end
  desiredOpen = autoHide == "stay_open"
  touch()
end
noctalia.state.set("vk.open", desiredOpen)

local function publish()
  local handleOpen = actual.handle == true
  local key = (desiredOpen and "1" or "0")
    .. "|"
    .. layout
    .. "|"
    .. (handleOpen and "1" or "0")
  if key == publishedKey then
    return
  end
  publishedKey = key
  noctalia.state.set("vk.status", {
    open = desiredOpen,
    layout = layout,
    handle = handleOpen,
  })
end

local function wantedPanels()
  return {
    keyboard = desiredOpen and layout == "standard",
    keyboard_left = desiredOpen and layout == "split",
    keyboard_right = desiredOpen and layout == "split",
    keyboard_75 = desiredOpen and layout == "75",
    handle = (not desiredOpen) and showHandle,
  }
end

local RETRY_BACKOFF_MS = 5000

local function reconcile()
  local now = noctalia.nowMs()
  local want = wantedPanels()
  for _, id in ipairs(ORDER) do
    local item = pending[id]
    if actual[id] == want[id] then
      pending[id] = nil
      retryAfter[id] = nil
      item = nil
    elseif item ~= nil and now - item.at >= PANEL_TOGGLE_TIMEOUT_MS then
      -- The entry never reported the requested state. Avoid a tight toggle
      -- loop while it stays unavailable; try again after a backoff.
      pending[id] = nil
      retryAfter[id] = now + RETRY_BACKOFF_MS
      item = nil
    end
    if item == nil and actual[id] ~= want[id] and now >= (retryAfter[id] or 0) then
      pending[id] = { target = want[id], at = now }
      noctalia.togglePanel(ENTRY_IDS[id])
    end
  end
  publish()
end

local function watchPanel(id)
  noctalia.state.watch("vk.panel." .. id, function(value)
    local isOpen = value == true
    actual[id] = isOpen

    local item = pending[id]
    if item ~= nil then
      if item.target == isOpen then
        pending[id] = nil
      end
      publish()
      reconcile()
      return
    end

    -- No toggle was initiated by us, so this came from outside the controller
    -- (a panel's close key, the panel IPC command, or direct IPC toggle).
    if IS_KEYBOARD[id] then
      if isOpen then
        if not desiredOpen then
          desiredOpen = true
          touch()
        end
      else
        desiredOpen = false
      end
      noctalia.state.set("vk.open", desiredOpen)
    end
    publish()
    reconcile()
  end)
end

for _, id in ipairs(ORDER) do
  watchPanel(id)
end

noctalia.state.watch("vk.cmd", function(command)
  if type(command) ~= "table" then
    return
  end
  local seq = tonumber(command.seq) or 0
  if seq <= lastSeq then
    return
  end
  lastSeq = seq

  local action = command.action
  if action == "toggle" then
    desiredOpen = not desiredOpen
    if desiredOpen then
      touch()
    end
    noctalia.state.set("vk.open", desiredOpen)
    publish()
    reconcile()
  elseif action == "open" then
    desiredOpen = true
    touch()
    noctalia.state.set("vk.open", desiredOpen)
    publish()
    reconcile()
  elseif action == "close" then
    desiredOpen = false
    noctalia.state.set("vk.open", desiredOpen)
    publish()
    reconcile()
  elseif action == "layout" then
    local target = command.layout
    if target == "standard" or target == "split" or target == "75" then
      if target ~= layout then
        if target == configuredLayout then
          layoutOverride = nil
        else
          layoutOverride = target
        end
        layout = target
        touch()
        publish()
        reconcile()
      end
    end
  elseif action == "activity" then
    touch()
  end
end)

function update()
  local reported = tonumber(noctalia.state.get("vk.last_activity"))
  if reported ~= nil and reported > lastActivity then
    lastActivity = reported
  end

  if autoHide == "timeout"
    and desiredOpen
    and (noctalia.nowMs() - lastActivity) >= hideSeconds * 1000
  then
    desiredOpen = false
    noctalia.state.set("vk.open", false)
  end

  reconcile()
end

function onConfigChanged()
  loadConfig()
  publish()
  reconcile()
end

noctalia.setUpdateInterval(250)
publish()
reconcile()
