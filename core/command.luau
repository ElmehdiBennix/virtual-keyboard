--!nonstrict
-- Helpers for the configurable top-right command slider.
--
-- The slider is driven by two user-configured shell commands: `command_query`
-- prints a number that initialises the slider, and `command_set` is a shell
-- command template whose `{value}` placeholder is replaced by a validated
-- integer from 0 to 100. The placeholder is the only value ever substituted
-- into the template, so slider movement cannot inject shell syntax.

local M = {}

local DEFAULTS = {
  label = "Volume",
  query = "wpctl get-volume @DEFAULT_AUDIO_SINK@",
  setCommand = "wpctl set-volume @DEFAULT_AUDIO_SINK@ {value}%",
}

local function trim(value)
  if type(value) ~= "string" then
    return ""
  end
  return (string.match(value, "^%s*(.-)%s*$")) or ""
end

local function settingText(value, fallback)
  if type(value) == "string" then
    return trim(value)
  end
  return fallback
end

function M.config()
  -- Literal keys let `noctalia plugins lint .` verify the manifest settings.
  local label = settingText(noctalia.getConfig("command_label"), DEFAULTS.label)
  local query = settingText(noctalia.getConfig("command_query"), DEFAULTS.query)
  local setCommand = settingText(noctalia.getConfig("command_set"), DEFAULTS.setCommand)
  return {
    label = label,
    query = query,
    setCommand = setCommand,
  }
end

-- Parses the first number printed by the query command into a 0-100 integer.
-- PipeWire's `wpctl get-volume` prints a fraction such as "Volume: 0.28", so
-- decimal values between 0 and 1 are treated as a fraction and scaled by 100.
function M.parse_value(output)
  if type(output) ~= "string" then
    return nil
  end
  local token = string.match(output, "[+-]?%d+%.?%d*")
  if token == nil then
    return nil
  end
  local value = tonumber(token)
  if value == nil then
    return nil
  end
  if string.find(token, ".", 1, true) ~= nil and value >= 0 and value <= 1 then
    value = value * 100
  end
  local rounded = math.floor(value + 0.5)
  if rounded < 0 then
    rounded = 0
  elseif rounded > 100 then
    rounded = 100
  end
  return rounded
end

function M.set_command(template, value)
  if type(template) ~= "string" or template == "" then
    return nil
  end
  local number = tonumber(value)
  if number == nil then
    return nil
  end
  local clamped = math.floor(number + 0.5)
  if clamped < 0 then
    clamped = 0
  elseif clamped > 100 then
    clamped = 100
  end

  local replaced = false
  local command = string.gsub(template, "{value}", function()
    replaced = true
    return tostring(clamped)
  end)
  if not replaced then
    return nil
  end
  return command
end

local function failed(result)
  return type(result) ~= "table" or result.timedOut == true or result.exitCode ~= 0
end

local function reportFailure(action, result)
  -- Only the exit status is logged; command output stays out of the log.
  local reason = action .. " command failed"
  if type(result) == "table" then
    if result.timedOut then
      reason = action .. " command timed out"
    else
      reason = action .. " command exited with code " .. tostring(result.exitCode)
    end
  end
  noctalia.log("virtual-keyboard: " .. reason)
end

function M.query(config, callback)
  if config == nil or type(config.query) ~= "string" or trim(config.query) == "" then
    return false
  end
  local started = noctalia.runAsync(config.query, function(result)
    if failed(result) then
      reportFailure("query", result)
      callback(nil)
      return
    end
    callback(M.parse_value(result.stdout))
  end, 2000)
  if started ~= true then
    callback(nil)
    return false
  end
  return true
end

function M.apply(config, value, callback)
  if config == nil then
    return false
  end
  local command = M.set_command(config.setCommand, value)
  if command == nil then
    noctalia.log("virtual-keyboard: set command needs a {value} placeholder")
    if callback ~= nil then
      callback(false)
    end
    return false
  end
  local started = noctalia.runAsync(command, function(result)
    local ok = not failed(result)
    if not ok then
      reportFailure("set", result)
    end
    if callback ~= nil then
      callback(ok)
    end
  end, 2000)
  if started ~= true then
    if callback ~= nil then
      callback(false)
    end
    return false
  end
  return true
end

return M
