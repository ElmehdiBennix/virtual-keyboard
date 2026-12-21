--!nonstrict
-- wtype input backend.
--
-- All calls use the argv form of noctalia.runAsync (plugin_api >= 24), so no
-- user or layout value ever passes through a shell.
--
-- Plain text is sent as one literal argument after `--`, which keeps leading
-- dashes from being parsed as wtype options. When modifiers are also needed,
-- wtype must see `-m` releases after the text; wtype stops parsing options
-- after `--`, so leading dashes are emitted as `-k minus` commands and the
-- remaining text follows before the `-m` releases.
--
-- Note: wtype receives the text as process arguments (an inherent wtype trait).
-- Do not log key text here, especially for keystrokes typed on the lock screen.

local M = {}

local lastNotificationAt = 0

local function failed(result)
  return type(result) ~= "table" or result.timedOut == true or result.exitCode ~= 0
end

local function reportFailure(action, result, opts)
  -- Deliberately log only the exit status, never wtype's stderr or the typed
  -- value, so keystrokes (especially on the lock screen) never reach a log.
  local reason = "wtype failed"
  if type(result) == "table" then
    if result.timedOut then
      reason = "wtype timed out"
    else
      reason = "wtype exited with code " .. tostring(result.exitCode)
    end
  end
  noctalia.log("virtual-keyboard: " .. action .. ": " .. reason)

  if opts.notify == false then
    return
  end
  local now = noctalia.nowMs()
  if now - lastNotificationAt >= 5000 then
    lastNotificationAt = now
    noctalia.notifyError(
      noctalia.tr("keyboard.error.title"),
      noctalia.tr("keyboard.error.body")
    )
  end
end

local function run(args, action, opts)
  if not noctalia.commandExists("wtype") then
    return false
  end
  local started = noctalia.runAsync(args, function(result)
    if failed(result) then
      reportFailure(action, result, opts)
    end
  end)
  return started == true
end

local function normaliseModifiers(modifiers)
  local mods = {}
  if type(modifiers) ~= "table" then
    return mods
  end
  for _, name in ipairs(modifiers) do
    if type(name) == "string" and name ~= "" then
      mods[#mods + 1] = name
    end
  end
  return mods
end

function M.available()
  return noctalia.commandExists("wtype")
end

function M.sendText(text, opts)
  if type(text) ~= "string" or text == "" then
    return false
  end
  opts = opts or {}
  local mods = normaliseModifiers(opts.modifiers)
  local args = { "wtype", "-s", "15" }
  -- A short lead-in sleep lets wtype finish creating its virtual keyboard
  -- before sending the first character.
  for _, mod in ipairs(mods) do
    args[#args + 1] = "-M"
    args[#args + 1] = mod
  end
  if #mods == 0 then
    args[#args + 1] = "--"
    args[#args + 1] = text
  else
    local rest = text
    while string.sub(rest, 1, 1) == "-" do
      args[#args + 1] = "-k"
      args[#args + 1] = "minus"
      rest = string.sub(rest, 2)
    end
    if rest ~= "" then
      args[#args + 1] = rest
    end
    for i = #mods, 1, -1 do
      args[#args + 1] = "-m"
      args[#args + 1] = mods[i]
    end
  end
  return run(args, "text", opts)
end

function M.sendKey(name, opts)
  if type(name) ~= "string" or name == "" then
    return false
  end
  opts = opts or {}
  local mods = normaliseModifiers(opts.modifiers)
  local args = { "wtype", "-s", "10" }
  for _, mod in ipairs(mods) do
    args[#args + 1] = "-M"
    args[#args + 1] = mod
  end
  args[#args + 1] = "-k"
  args[#args + 1] = name
  for i = #mods, 1, -1 do
    args[#args + 1] = "-m"
    args[#args + 1] = mods[i]
  end
  return run(args, "key " .. name, opts)
end

return M
