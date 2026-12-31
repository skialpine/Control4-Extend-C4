-- What differs between an SR-250 and an SR-260 remote: their keys, and how a menu's texts look.
local Page = require("lib.ui.page")

local LONG, SHORT = 40, 23
-- The symbols that Control4 gives an SR-250, by their number: a check mark, light on, light off, lines, a pencil,
-- closed, open, a dot and three more.
local SYMBOLS = {
  [0] = "183070380c02",
  "0c1effff1e0c",
  "0c12e1e1120c",
  "111111111111",
  "60f0f07f060c",
  "547424027c7c",
  "527222026666",
  "00183c3c1800",
  "6a365c3a6c56",
  "080878171010",
  "c0b08cb0c000",
}
-- What each key sends, by its number on the model.
local Models = {
  ["SR-260"] = {
    text = LONG,
    bar = true,
    clock = " 01",
    -- What goes before a menu's title and an entry: one that opens a page, any other, and one with a state.
    title = "\129",
    submenu = "\129",
    opens = "\130",
    plain = "\1",
    marks = {
      opens = "\130",
      current = "\3",
      on = "\10",
      off = "\11",
      unlocked = "\22",
      locked = "\23",
      open = "\24",
      closed = "\25",
    },
    -- List starts with the room, where Left and Right go to another one, and Config has pages here.
    steps = true,
    config = true,
    keys = {
      [0] = "ROOM_OFF",
      "WATCH",
      "CONTROL4",
      "LISTEN",
      "DISPLAY",
      "CUSTOM_1",
      "CUSTOM_2",
      "CUSTOM_3",
      "GUIDE",
      "PAGE_UP",
      "PAGE_DOWN",
      "RECALL",
      "VOL_UP",
      "UP",
      "CH_UP",
      "LEFT",
      "ENTER",
      "RIGHT",
      "VOL_DOWN",
      "DOWN",
      "CH_DOWN",
      "MUTE",
      "INFO",
      "MENU",
      "CANCEL",
      "SCAN_REV",
      "PVR",
      "SCAN_FWD",
      "SKIP_REV",
      "PLAY",
      "SKIP_FWD",
      "RECORD",
      "PAUSE",
      "STOP",
      "PROGRAM_A",
      "PROGRAM_B",
      "PROGRAM_C",
      "PROGRAM_D",
      "NUMBER_1",
      "NUMBER_2",
      "NUMBER_3",
      "NUMBER_4",
      "NUMBER_5",
      "NUMBER_6",
      "NUMBER_7",
      "NUMBER_8",
      "NUMBER_9",
      "STAR",
      "NUMBER_0",
      "POUND",
    },
  },
  ["SR-250"] = {
    text = SHORT,
    -- It wants the number of items before them, and takes bytes from 128 up as icons.
    counts = true,
    ascii = true,
    symbols = SYMBOLS,
    clock = "",
    title = "",
    submenu = "\\<",
    opens = "\\c",
    plain = "",
    marks = {
      current = "\\0",
      on = "\\1",
      off = "\\2",
      locked = "\\5",
      closed = "\\5",
      unlocked = "\\6",
      open = "\\6",
    },
    keys = {
      [0] = "DISPLAY",
      "ROOM_OFF",
      "WATCH",
      "LISTEN",
      "PAGE_UP",
      "PROGRAM_A",
      "PROGRAM_B",
      "PROGRAM_C",
      "PROGRAM_D",
      "CONTROL4",
      "PAGE_DOWN",
      "MUTE",
      "VOL_DOWN",
      "VOL_UP",
      "CH_UP",
      "GUIDE",
      "UP",
      "DOWN",
      "LEFT",
      "RIGHT",
      "RECALL",
      "INFO",
      "MENU",
      "CANCEL",
      "PVR",
      "SKIP_FWD",
      "SCAN_REV",
      "PAUSE",
      "SCAN_FWD",
      "STOP",
      "PLAY",
      "NUMBER_1",
      "NUMBER_2",
      "NUMBER_3",
      "NUMBER_4",
      "NUMBER_6",
      "NUMBER_7",
      "NUMBER_8",
      "NUMBER_9",
      "STAR",
      "POUND",
      "CH_DOWN",
      "ENTER",
      "SKIP_REV",
      "RECORD",
      "NUMBER_5",
      "NUMBER_0",
    },
  },
}

--- @return string text What a model can show of a text.
function Models.clean(model, text, limit)
  text = text:gsub('"', "'"):gsub("%c", " ")
  if model.ascii then
    text = text:gsub("\226\128\153", "'"):gsub("[\128-\255]+", ""):gsub("\\", "/")
  end
  return Page.cut(text, limit)
end

--- @return string text An entry of a menu as a model gets it.
function Models.entry(model, entry)
  local mark = model.marks[entry[4]] or (entry[3] and model.opens) or model.plain
  return '"' .. mark .. Models.clean(model, entry[2], model.text) .. '"'
end

return Models
