--!nonstrict
-- Mapping between Linux evdev key codes and on-screen keyboard keys.
--
-- The controller runs the physical-key watcher and publishes active tokens on
-- `vk.physical`. UI builders compare each key's token with that table to
-- highlight the key while it is held on a physical keyboard. No key text or
-- key sequence is ever logged or persisted.

local M = {}

local CODE_TO_TOKEN = {
  [1] = "esc",
  [2] = "1",
  [3] = "2",
  [4] = "3",
  [5] = "4",
  [6] = "5",
  [7] = "6",
  [8] = "7",
  [9] = "8",
  [10] = "9",
  [11] = "0",
  [12] = "-",
  [13] = "=",
  [14] = "backspace",
  [15] = "tab",
  [16] = "q",
  [17] = "w",
  [18] = "e",
  [19] = "r",
  [20] = "t",
  [21] = "y",
  [22] = "u",
  [23] = "i",
  [24] = "o",
  [25] = "p",
  [26] = "[",
  [27] = "]",
  [28] = "enter",
  [29] = "ctrl_left",
  [30] = "a",
  [31] = "s",
  [32] = "d",
  [33] = "f",
  [34] = "g",
  [35] = "h",
  [36] = "j",
  [37] = "k",
  [38] = "l",
  [39] = ";",
  [40] = "'",
  [41] = "`",
  [42] = "shift_left",
  [43] = "\\",
  [44] = "z",
  [45] = "x",
  [46] = "c",
  [47] = "v",
  [48] = "b",
  [49] = "n",
  [50] = "m",
  [51] = ",",
  [52] = ".",
  [53] = "/",
  [54] = "shift_right",
  [56] = "alt_left",
  [57] = "space",
  [58] = "caps",
  [59] = "f1",
  [60] = "f2",
  [61] = "f3",
  [62] = "f4",
  [63] = "f5",
  [64] = "f6",
  [65] = "f7",
  [66] = "f8",
  [67] = "f9",
  [68] = "f10",
  [86] = "\\",
  [87] = "f11",
  [88] = "f12",
  [97] = "ctrl_right",
  [99] = "print",
  [100] = "alt_right",
  [102] = "home",
  [103] = "up",
  [104] = "page_up",
  [105] = "left",
  [106] = "right",
  [107] = "end",
  [108] = "down",
  [109] = "page_down",
  [111] = "delete",
  [119] = "pause",
  [125] = "super_left",
  [126] = "super_right",
}

local NAMED_TOKENS = {
  Escape = "esc",
  BackSpace = "backspace",
  Tab = "tab",
  Return = "enter",
  Print = "print",
  Pause = "pause",
  Home = "home",
  End = "end",
  Delete = "delete",
  Left = "left",
  Right = "right",
  Up = "up",
  Down = "down",
  Page_Up = "page_up",
  Page_Down = "page_down",
}

function M.token_for_code(code)
  if type(code) ~= "number" then
    return nil
  end
  return CODE_TO_TOKEN[code]
end

local function side(id)
  if type(id) ~= "string" then
    return nil
  end
  if string.sub(id, -5) == "_left" then
    return "left"
  end
  if string.sub(id, -6) == "_right" then
    return "right"
  end
  return nil
end

function M.key_token(key)
  local action = key.action
  if action == nil then
    return nil
  end
  local kind = action.kind
  if kind == "char" then
    local value = action.value or ""
    if value == " " then
      return "space"
    end
    if #value == 1 then
      return string.lower(value)
    end
    return nil
  end
  if kind == "key" then
    local token = NAMED_TOKENS[action.name]
    if token ~= nil then
      return token
    end
    local fkey = string.match(action.name or "", "^F(%d+)$")
    if fkey ~= nil then
      return "f" .. fkey
    end
    return nil
  end
  if kind == "shift" then
    return "shift_" .. (side(key.id) or "any")
  end
  if kind == "caps" then
    return "caps"
  end
  if kind == "mod" then
    return tostring(action.mod) .. "_" .. (side(key.id) or "any")
  end
  return nil
end

function M.is_active(active, token)
  if type(active) ~= "table" or token == nil then
    return false
  end
  if active[token] == true then
    return true
  end
  if token == "shift_any" then
    return active.shift_left == true
      or active.shift_right == true
      or active.shift == true
  end
  if token == "ctrl_any" then
    return active.ctrl_left == true
      or active.ctrl_right == true
      or active.ctrl == true
  end
  if token == "alt_any" then
    return active.alt_left == true
      or active.alt_right == true
      or active.alt == true
  end
  if token == "super_any" then
    return active.super_left == true
      or active.super_right == true
      or active.super == true
  end
  return false
end

return M
