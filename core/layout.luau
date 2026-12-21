--!nonstrict
-- Key definitions shared by the desktop panels and the lock-screen widget.
--
-- A key is plain data so the UI layer can render the same definitions for a
-- panel and for a desktop widget:
--   { id, label?, glyph?, tooltip?, flex?, variant?, action, alt? }
--
-- Action kinds:
--   char  { value, upper? }       type text (upper is used while Shift is held)
--   key   { name }                send a named XKB key with `wtype -k`
--   page  { page }                switch to "letters", "symbols" or "accents"
--   shift                         toggle one-shot Shift
--   caps                          toggle the local Caps Lock latch
--   mod   { mod = "ctrl" | "alt" | "super" }  toggle a one-shot modifier
--   close                         close the panel / collapse the lock-screen widget
--
-- `alt` is the secondary action offered by a key. Stock Noctalia 5.8.0 exposes
-- button clicks and right-clicks, but no press/release callbacks, so secondary
-- actions are reached with a right-click rather than a timed long press.

local M = {}

-- Shifted characters for the unshifted keys on the symbols and accent pages.
-- Letters carry their own uppercase forms; the 75% layout defines its shifted
-- pairs explicitly inline.
local SHIFT_CHARS = {
  ["1"] = "!",
  ["2"] = "@",
  ["3"] = "#",
  ["4"] = "$",
  ["5"] = "%",
  ["6"] = "^",
  ["7"] = "&",
  ["8"] = "*",
  ["9"] = "(",
  ["0"] = ")",
  ["-"] = "_",
  ["="] = "+",
  ["["] = "{",
  ["]"] = "}",
  ["\\"] = "|",
  [";"] = ":",
  ["'"] = "\"",
  [","] = "<",
  ["."] = ">",
  ["/"] = "?",
  ["`"] = "~",
  ["é"] = "É",
  ["è"] = "È",
  ["ê"] = "Ê",
  ["ë"] = "Ë",
  ["á"] = "Á",
  ["à"] = "À",
  ["â"] = "Â",
  ["ä"] = "Ä",
  ["ç"] = "Ç",
  ["ß"] = "ẞ",
  ["ñ"] = "Ñ",
  ["ü"] = "Ü",
  ["ö"] = "Ö",
  ["õ"] = "Õ",
  ["œ"] = "Œ",
  ["æ"] = "Æ",
  ["å"] = "Å",
  ["ø"] = "Ø",
  ["ì"] = "Ì",
  ["ï"] = "Ï",
  ["í"] = "Í",
  ["î"] = "Î",
  ["ò"] = "Ò",
  ["ó"] = "Ó",
  ["ô"] = "Ô",
  ["ù"] = "Ù",
  ["ú"] = "Ú",
  ["û"] = "Û",
  ["ý"] = "Ý",
  ["ÿ"] = "Ÿ",
}

local LETTER_ALTS = {
  a = { "à", "À" },
  c = { "ç", "Ç" },
  e = { "é", "É" },
  i = { "í", "Í" },
  n = { "ñ", "Ñ" },
  o = { "ó", "Ó" },
  s = { "ß", "ẞ" },
  u = { "ú", "Ú" },
  y = { "ÿ", "Ÿ" },
}

local function char(label, value, opts)
  opts = opts or {}
  local upper = opts.upper
  if upper == nil then
    upper = SHIFT_CHARS[value]
  end
  local key = {
    id = opts.id,
    label = label,
    action = { kind = "char", value = value, upper = upper },
    variant = opts.variant,
    flex = opts.flex,
    tooltip = opts.tooltip,
  }
  if opts.alt ~= nil then
    local altUpper = opts.alt.upper
    if altUpper == nil then
      altUpper = SHIFT_CHARS[opts.alt.value]
    end
    key.alt = {
      kind = "char",
      value = opts.alt.value,
      upper = altUpper,
      label = opts.alt.value,
    }
  end
  return key
end

local function page_key(label, target, opts)
  opts = opts or {}
  return {
    id = opts.id,
    label = label,
    action = { kind = "page", page = target },
    variant = opts.variant or "secondary",
    flex = opts.flex,
  }
end

local function letter(c, id)
  local alt = LETTER_ALTS[c]
  return char(c, c, {
    id = id,
    upper = string.upper(c),
    alt = alt and { value = alt[1], upper = alt[2] } or nil,
  })
end

local function letters(prefix, text)
  local row = {}
  for i = 1, #text do
    row[#row + 1] = letter(string.sub(text, i, i), prefix .. i)
  end
  return row
end

-- Each item is either a plain character or { label, value, alt?, tooltip? }.
local function chars(prefix, items)
  local row = {}
  for i = 1, #items do
    local item = items[i]
    if type(item) == "table" then
      row[#row + 1] = char(item.label or item.value, item.value, {
        id = prefix .. i,
        alt = item.alt,
        tooltip = item.tooltip,
      })
    else
      row[#row + 1] = char(item, item, { id = prefix .. i })
    end
  end
  return row
end

local function shift_key(id)
  return {
    id = id,
    glyph = "arrow-big-up",
    tooltip = noctalia.tr("keyboard.shift"),
    action = { kind = "shift" },
    variant = "secondary",
    flex = 1.25,
  }
end

local function shift_label_key(id, flex)
  return {
    id = id,
    label = noctalia.tr("keyboard.shift"),
    tooltip = noctalia.tr("keyboard.shift"),
    action = { kind = "shift" },
    variant = "secondary",
    flex = flex,
  }
end

local function caps_key(id, flex)
  return {
    id = id,
    label = noctalia.tr("keyboard.caps"),
    tooltip = noctalia.tr("keyboard.caps_lock"),
    action = { kind = "caps" },
    variant = "secondary",
    flex = flex,
  }
end

local function mod_key(id, mod, label_key, flex)
  local label = noctalia.tr(label_key)
  return {
    id = id,
    label = label,
    tooltip = label,
    action = { kind = "mod", mod = mod },
    variant = "secondary",
    flex = flex,
  }
end

local function named_key(label, name, opts)
  opts = opts or {}
  return {
    id = opts.id,
    label = label,
    glyph = opts.glyph,
    tooltip = opts.tooltip,
    action = { kind = "key", name = name },
    variant = opts.variant or "secondary",
    flex = opts.flex,
    fontSize = opts.fontSize,
  }
end

local function pair_key(id, value, upper, opts)
  opts = opts or {}
  return char(value, value, {
    id = id,
    upper = upper,
    alt = opts.alt,
    flex = opts.flex,
    tooltip = opts.tooltip or (value .. "  ·  " .. upper),
  })
end

local function backspace_key(id, flex)
  return {
    id = id,
    glyph = "backspace",
    tooltip = noctalia.tr("keyboard.backspace"),
    action = { kind = "key", name = "BackSpace" },
    variant = "secondary",
    flex = flex or 1.35,
  }
end

local function enter_key(id, flex)
  return {
    id = id,
    glyph = "corner-down-left",
    tooltip = noctalia.tr("keyboard.enter"),
    action = { kind = "key", name = "Return" },
    variant = "primary",
    flex = flex or 1.4,
  }
end

local function space_key(id, flex)
  return char(noctalia.tr("keyboard.space"), " ", {
    id = id,
    flex = flex or 4.0,
    tooltip = noctalia.tr("keyboard.space"),
  })
end

local function comma_key(id, flex)
  return char(",", ",", {
    id = id,
    flex = flex or 1.0,
    tooltip = ",  ·  <",
  })
end

local function period_key(id, flex)
  return char(".", ".", {
    id = id,
    flex = flex or 1.0,
    tooltip = ".  ·  >",
  })
end

local function close_key(id, flex)
  return {
    id = id,
    glyph = "chevron-down",
    tooltip = noctalia.tr("keyboard.hide"),
    action = { kind = "close" },
    variant = "secondary",
    flex = flex or 0.85,
  }
end

-- Standard form -----------------------------------------------------------

local function standard_letters()
  local p = "standard.letters."
  local row3 = { shift_key(p .. "shift") }
  for _, key in ipairs(letters(p .. "3.", "zxcvbnm")) do
    row3[#row3 + 1] = key
  end
  row3[#row3 + 1] = backspace_key(p .. "backspace")

  return {
    letters(p .. "1.", "qwertyuiop"),
    letters(p .. "2.", "asdfghjkl"),
    row3,
    {
      page_key("?123", "symbols", { id = p .. "symbols", flex = 1.2 }),
      page_key("é", "accents", { id = p .. "accents", flex = 1.0 }),
      comma_key(p .. "comma", 1.0),
      space_key(p .. "space"),
      period_key(p .. "period", 1.0),
      enter_key(p .. "enter"),
      close_key(p .. "close"),
    },
  }
end

local function standard_symbols()
  local p = "standard.symbols."
  return {
    chars(p .. "1.", { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }),
    chars(p .. "2.", { "-", "_", "=", "+", "/", "\\", ":", ";", "(", ")" }),
    chars(p .. "3.", {
      "@",
      "#",
      "$",
      "%",
      "&",
      "*",
      { label = "?", value = "?", alt = { value = "¿" } },
      { label = "!", value = "!", alt = { value = "¡" } },
      "'",
      "\"",
      "…",
    }),
    {
      page_key("ABC", "letters", { id = p .. "letters", flex = 1.2 }),
      page_key("é", "accents", { id = p .. "accents", flex = 1.0 }),
      comma_key(p .. "comma", 1.0),
      space_key(p .. "space"),
      period_key(p .. "period", 1.0),
      enter_key(p .. "enter"),
      close_key(p .. "close"),
    },
  }
end

local function standard_accents()
  local p = "standard.accents."
  return {
    chars(p .. "1.", { "é", "è", "ê", "ë", "á", "à", "â", "ä", "ç", "ß" }),
    chars(p .. "2.", { "ñ", "ü", "ö", "õ", "œ", "æ", "å", "ø", "ì", "ï" }),
    chars(p .. "3.", { "í", "î", "ò", "ó", "ô", "ù", "ú", "û", "ý", "ÿ" }),
    {
      page_key("ABC", "letters", { id = p .. "letters", flex = 1.2 }),
      page_key("123", "symbols", { id = p .. "symbols", flex = 1.0 }),
      comma_key(p .. "comma", 1.0),
      space_key(p .. "space"),
      period_key(p .. "period", 1.0),
      enter_key(p .. "enter"),
      close_key(p .. "close"),
    },
  }
end

-- Split form: 5-column halves ----------------------------------------------

local function split_left_letters()
  local p = "split_left.letters."
  local row3 = { shift_key(p .. "shift") }
  for _, key in ipairs(letters(p .. "3.", "zxcv")) do
    row3[#row3 + 1] = key
  end
  return {
    letters(p .. "1.", "qwert"),
    letters(p .. "2.", "asdfg"),
    row3,
    {
      page_key("?123", "symbols", { id = p .. "symbols", flex = 1.4 }),
      page_key("é", "accents", { id = p .. "accents", flex = 1.0 }),
      space_key(p .. "space", 2.2),
    },
  }
end

local function split_right_letters()
  local p = "split_right.letters."
  local row3 = letters(p .. "3.", "bnm")
  row3[#row3 + 1] = comma_key(p .. "comma", 1.0)
  row3[#row3 + 1] = period_key(p .. "period", 1.0)
  return {
    letters(p .. "1.", "yuiop"),
    letters(p .. "2.", "hjkl'"),
    row3,
    {
      close_key(p .. "close"),
      backspace_key(p .. "backspace"),
      enter_key(p .. "enter"),
    },
  }
end

local function split_left_symbols()
  local p = "split_left.symbols."
  return {
    chars(p .. "1.", { "1", "2", "3", "4", "5" }),
    chars(p .. "2.", { "-", "_", "=", "+", "/" }),
    chars(p .. "3.", { "@", "#", "$", "%", "&" }),
    {
      page_key("ABC", "letters", { id = p .. "letters", flex = 1.4 }),
      page_key("é", "accents", { id = p .. "accents", flex = 1.0 }),
      space_key(p .. "space", 2.2),
    },
  }
end

local function split_right_symbols()
  local p = "split_right.symbols."
  return {
    chars(p .. "1.", { "6", "7", "8", "9", "0" }),
    chars(p .. "2.", { "\\", ":", ";", "(", ")" }),
    chars(p .. "3.", {
      "*",
      { label = "?", value = "?", alt = { value = "¿" } },
      { label = "!", value = "!", alt = { value = "¡" } },
      "'",
      "\"",
      "…",
    }),
    {
      close_key(p .. "close"),
      backspace_key(p .. "backspace"),
      enter_key(p .. "enter"),
    },
  }
end

local function split_left_accents()
  local p = "split_left.accents."
  return {
    chars(p .. "1.", { "é", "è", "ê", "ë", "á" }),
    chars(p .. "2.", { "ñ", "ü", "ö", "õ", "œ" }),
    chars(p .. "3.", { "í", "î", "ò", "ó", "ô" }),
    {
      page_key("ABC", "letters", { id = p .. "letters", flex = 1.4 }),
      page_key("123", "symbols", { id = p .. "symbols", flex = 1.0 }),
      space_key(p .. "space", 2.2),
    },
  }
end

local function split_right_accents()
  local p = "split_right.accents."
  return {
    chars(p .. "1.", { "à", "â", "ä", "ç", "ß" }),
    chars(p .. "2.", { "æ", "å", "ø", "ì", "ï" }),
    chars(p .. "3.", { "ù", "ú", "û", "ý", "ÿ" }),
    {
      close_key(p .. "close"),
      backspace_key(p .. "backspace"),
      enter_key(p .. "enter"),
    },
  }
end

-- 75% form: six-row physical-style keyboard with a 16u grid ---------------
--
-- Every row totals 16 flex units. The right-hand column stacks Delete, Home,
-- PgUp, PgDn, End, and Right; Up sits under Enter beside right Shift, with
-- Down below it and Left/Right on the bottom row.

local function kb75_letters()
  local p = "kb75.letters."

  local row1 = {
    named_key(noctalia.tr("keyboard.esc"), "Escape", {
      id = p .. "esc",
      tooltip = noctalia.tr("keyboard.escape"),
    }),
  }
  for i = 1, 12 do
    row1[#row1 + 1] = named_key("F" .. i, "F" .. i, { id = p .. "f" .. i })
  end
  row1[#row1 + 1] = named_key(noctalia.tr("keyboard.print_short"), "Print", {
    id = p .. "print",
    tooltip = noctalia.tr("keyboard.print_screen"),
    fontSize = 13,
  })
  row1[#row1 + 1] = named_key(noctalia.tr("keyboard.pause"), "Pause", {
    id = p .. "pause",
    tooltip = noctalia.tr("keyboard.pause"),
    fontSize = 13,
  })
  row1[#row1 + 1] = named_key(noctalia.tr("keyboard.delete_short"), "Delete", {
    id = p .. "delete",
    tooltip = noctalia.tr("keyboard.delete"),
    fontSize = 13,
  })

  local row2 = {
    pair_key(p .. "grave", "`", "~"),
    pair_key(p .. "1", "1", "!"),
    pair_key(p .. "2", "2", "@"),
    pair_key(p .. "3", "3", "#"),
    pair_key(p .. "4", "4", "$"),
    pair_key(p .. "5", "5", "%"),
    pair_key(p .. "6", "6", "^"),
    pair_key(p .. "7", "7", "&"),
    pair_key(p .. "8", "8", "*"),
    pair_key(p .. "9", "9", "("),
    pair_key(p .. "0", "0", ")"),
    pair_key(p .. "minus", "-", "_"),
    pair_key(p .. "equal", "=", "+"),
    backspace_key(p .. "backspace", 2.0),
    named_key(noctalia.tr("keyboard.home"), "Home", {
      id = p .. "home",
      tooltip = noctalia.tr("keyboard.home"),
      fontSize = 13,
    }),
  }

  local row3 = {
    named_key(noctalia.tr("keyboard.tab"), "Tab", {
      id = p .. "tab",
      tooltip = noctalia.tr("keyboard.tab"),
      flex = 1.5,
    }),
  }
  for _, key in ipairs(letters(p .. "3.", "qwertyuiop")) do
    row3[#row3 + 1] = key
  end
  row3[#row3 + 1] = pair_key(p .. "lbracket", "[", "{")
  row3[#row3 + 1] = pair_key(p .. "rbracket", "]", "}")
  row3[#row3 + 1] = pair_key(p .. "backslash", "\\", "|", { flex = 1.5 })
  row3[#row3 + 1] = named_key(noctalia.tr("keyboard.page_up_short"), "Page_Up", {
    id = p .. "page_up",
    tooltip = noctalia.tr("keyboard.page_up"),
    fontSize = 13,
  })

  local row4 = { caps_key(p .. "caps", 1.75) }
  for _, key in ipairs(letters(p .. "4.", "asdfghjkl")) do
    row4[#row4 + 1] = key
  end
  row4[#row4 + 1] = pair_key(p .. "semicolon", ";", ":")
  row4[#row4 + 1] = pair_key(p .. "apostrophe", "'", "\"")
  row4[#row4 + 1] = enter_key(p .. "enter", 2.25)
  row4[#row4 + 1] = named_key(noctalia.tr("keyboard.page_down_short"), "Page_Down", {
    id = p .. "page_down",
    tooltip = noctalia.tr("keyboard.page_down"),
    fontSize = 13,
  })

  local row5 = { shift_label_key(p .. "shift_left", 2.25) }
  for _, key in ipairs(letters(p .. "5.", "zxcvbnm")) do
    row5[#row5 + 1] = key
  end
  row5[#row5 + 1] = pair_key(p .. "comma", ",", "<")
  row5[#row5 + 1] = pair_key(p .. "period", ".", ">")
  row5[#row5 + 1] = pair_key(p .. "slash", "/", "?")
  row5[#row5 + 1] = shift_label_key(p .. "shift_right", 1.75)
  row5[#row5 + 1] = named_key(nil, "Up", {
    id = p .. "up",
    glyph = "arrow-up",
    tooltip = noctalia.tr("keyboard.up"),
  })
  row5[#row5 + 1] = named_key(noctalia.tr("keyboard.end"), "End", {
    id = p .. "end",
    tooltip = noctalia.tr("keyboard.end"),
    fontSize = 13,
  })

  local row6 = {
    mod_key(p .. "ctrl_left", "ctrl", "keyboard.ctrl", 1.25),
    mod_key(p .. "super_left", "super", "keyboard.super", 1.25),
    mod_key(p .. "alt_left", "alt", "keyboard.alt", 1.25),
    space_key(p .. "space", 6.25),
    mod_key(p .. "alt_right", "alt", "keyboard.alt", 1.0),
    mod_key(p .. "super_right", "super", "keyboard.super", 1.0),
    mod_key(p .. "ctrl_right", "ctrl", "keyboard.ctrl", 1.0),
    named_key(nil, "Left", {
      id = p .. "left",
      glyph = "arrow-left",
      tooltip = noctalia.tr("keyboard.left"),
    }),
    named_key(nil, "Down", {
      id = p .. "down",
      glyph = "arrow-down",
      tooltip = noctalia.tr("keyboard.down"),
    }),
    named_key(nil, "Right", {
      id = p .. "right",
      glyph = "arrow-right",
      tooltip = noctalia.tr("keyboard.right"),
    }),
  }

  return { row1, row2, row3, row4, row5, row6 }
end

local BUILDERS = {
  standard = {
    letters = standard_letters,
    symbols = standard_symbols,
    accents = standard_accents,
  },
  split_left = {
    letters = split_left_letters,
    symbols = split_left_symbols,
    accents = split_left_accents,
  },
  split_right = {
    letters = split_right_letters,
    symbols = split_right_symbols,
    accents = split_right_accents,
  },
  kb75 = {
    letters = kb75_letters,
  },
}

function M.rows(form, page)
  local formBuilders = BUILDERS[form] or BUILDERS.standard
  local builder = formBuilders[page] or formBuilders.letters
  return builder()
end

return M
