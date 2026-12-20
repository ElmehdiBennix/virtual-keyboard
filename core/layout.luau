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
--   close                         close the panel / collapse the lock-screen widget
--
-- `alt` is the secondary action offered by a key. Stock Noctalia 5.8.0 exposes
-- button clicks and right-clicks, but no press/release callbacks, so secondary
-- actions are reached with a right-click rather than a timed long press.

local M = {}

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
  local key = {
    id = opts.id,
    label = label,
    action = { kind = "char", value = value, upper = opts.upper },
    variant = opts.variant,
    flex = opts.flex,
    tooltip = opts.tooltip,
  }
  if opts.alt ~= nil then
    key.alt = {
      kind = "char",
      value = opts.alt.value,
      upper = opts.alt.upper,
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

local function backspace_key(id)
  return {
    id = id,
    glyph = "backspace",
    tooltip = noctalia.tr("keyboard.backspace"),
    action = { kind = "key", name = "BackSpace" },
    variant = "secondary",
    flex = 1.35,
  }
end

local function enter_key(id)
  return {
    id = id,
    glyph = "corner-down-left",
    tooltip = noctalia.tr("keyboard.enter"),
    action = { kind = "key", name = "Return" },
    variant = "primary",
    flex = 1.4,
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
    alt = { value = ";" },
    tooltip = ",  ·  ;",
  })
end

local function period_key(id, flex)
  return char(".", ".", {
    id = id,
    flex = flex or 1.0,
    alt = { value = "…" },
    tooltip = ".  ·  …",
  })
end

local function close_key(id)
  return {
    id = id,
    glyph = "chevron-down",
    tooltip = noctalia.tr("keyboard.hide"),
    action = { kind = "close" },
    variant = "secondary",
    flex = 0.85,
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
}

function M.rows(form, page)
  local formBuilders = BUILDERS[form] or BUILDERS.standard
  local builder = formBuilders[page] or formBuilders.letters
  return builder()
end

return M
