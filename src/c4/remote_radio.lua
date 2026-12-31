-- The text messages of an SR-250 or SR-260 remote: its keys, its status lines and its menus. The remote
-- sleeps between uses, loses some messages, and asks again and again for the items of a menu it doesn't
-- understand. This side keeps the menus, so they open without waiting for the other project.
require("lib.utils")
local Page = require("lib.ui.page")
local json = require("JSON")
local metrics = require("c4.performance")
local Radio = {}

local PROFILE, CLUSTER = 0xC25C, 1
-- Control4's network messages, and their endpoint.
local NETWORK, NODE = 0xC25D, 0xC4
-- The longest message that arrives whole, with its line end.
local LONGEST = 62
local ANSWER, TRIES, AWAKE, NOTICE = 1500, 3, 30, 3000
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
-- How many menus back the remote can still read.
local KEEP = 8

-- The keys that open a menu. Control4 opens its menu on the TV instead where the room has one, and Extend
-- shows the list.
local OPENS = { WATCH = "WATCH", LISTEN = "LISTEN", DISPLAY = "LIST", CONTROL4 = "LIST" }
-- How far a page key moves in a menu.
local PAGE_STEP = { PAGE_UP = -5, PAGE_DOWN = 5 }

-- What each key sends, by its number on the model.
local MODELS = {
  ["SR-260"] = {
    text = LONG,
    bar = true,
    clock = " 01",
    -- What goes before a menu's title and an entry: one that opens a page, any other, and one with a state.
    title = "\129",
    submenu = "\129",
    opens = "\130",
    plain = "\1",
    marks = {},
    -- Its symbols for a state aren't known, so the text says it.
    words = { current = " (current)", on = ": On", off = ": Off", closed = ": Closed", open = ": Open" },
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
    -- An entry can change without sending the menu again.
    updates = true,
    symbols = true,
    clock = "",
    title = "",
    submenu = "\\<",
    opens = "\\c",
    plain = "",
    marks = { current = "\\0", on = "\\1", off = "\\2", closed = "\\5", open = "\\6" },
    words = {},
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
local ACTIONS = { b = "press", h = "hold", e = "release" }

-- emit(event) gets what the remote's user did:
--   { key =, action = "press" | "hold" | "release" }  a key, by the name of its room command
--   { menu = name, pick = id }                        an entry chosen on the screen
--   { open = name }                                   a page that this side doesn't keep
--   { closed = true }                                 the page that came last isn't on the screen now
-- seen(model) gets the model when the remote shows it.
-- about() returns what only the remote knows, by the entry of the About page: { firmware =, address = }.
function Radio.new(emit, seen, about)
  local radio = {}
  local model, known = MODELS["SR-260"], false
  local menus, room, line, offline = {}, "", "", true
  local queue, waiting, sequence, orders, heard, clocked = {}, nil, 0, 0, 0, 0
  -- The menu on the screen: its number, name, title, entries, the menus above it and the selected entry. Then
  -- the page asked for, with the menus above that. Each menu above has its name and selected entry.
  local current, menuNumber, wanted = nil, 0, nil
  -- The entries of the last menus by number. The remote reads all of a menu before it answers, and by then
  -- another key may have asked for the next one.
  local sent = {}
  -- The status lines sent last, whether a notice covers them, and the key that is down.
  local shown, noticed, down, drawn

  local function raw(text)
    C4:SendZigbeePacket(text .. "\r\n", PROFILE, CLUSTER, 0, 1, 1)
  end

  -- Tells the remote that nothing more is coming, as Control4's driver does each time its last message is
  -- answered or lost. The remote goes to sleep some seconds later, and wakes with its next key.
  local function rest()
    orders = (orders + 1) % 256
    C4:SendZigbeePacket(string.char(1, orders, 4), NETWORK, CLUSTER, 0, NODE, NODE)
  end

  local function clean(text, limit)
    text = text:gsub('"', "'"):gsub("%c", " ")
    if model.ascii then
      text = text:gsub("\226\128\153", "'"):gsub("[\128-\255]+", ""):gsub("\\", "/")
    end
    return Page.cut(text, limit)
  end

  local function silent()
    queue, waiting, shown = {}, nil, nil
    CancelTimer("RemoteAnswer")
  end

  -- The next message goes out once the remote answers. One it doesn't answer is repeated. After that the
  -- remote is asleep, and gets its lines when it wakes.
  local function transmit()
    waiting.tries = waiting.tries + 1
    raw(waiting.text)
    SetTimer("RemoteAnswer", ANSWER, function()
      if waiting.tries < TRIES then
        transmit()
      else
        metrics:finish(waiting.span, "lost")
        clocked = 0
        -- Symbols are sent again with the next key, unless all arrived.
        for _, message in ipairs({ waiting, unpack(queue) }) do
          drawn = drawn and not message.slot:match("^symbol")
        end
        silent()
        rest()
      end
    end)
  end
  local function pump()
    if not waiting and #queue > 0 then
      waiting = table.remove(queue, 1)
      sequence = sequence % 0xFFFF + 1
      waiting.id = ("%04x"):format(sequence)
      waiting.text = "0" .. waiting.kind .. waiting.id .. " " .. waiting.text
      waiting.span = metrics:start("remote.answer")
      transmit()
    end
  end

  -- A newer message of the same slot replaces one that hasn't gone out.
  local function send(kind, text, slot)
    local entry = { kind = kind, text = text, slot = slot, tries = 0 }
    for index, queued in ipairs(queue) do
      if queued.slot == slot then
        queue[index] = entry
        return
      end
    end
    queue[#queue + 1] = entry
    pump()
  end

  local function lines(second)
    local first = clean(room, 22)
    second = clean(second, LONGEST - #'0s0000 c4.ln.ri "" ""\r\n' - #first)
    send("s", ('c4.ln.ri "%s" "%s"'):format(first, second), "lines")
  end

  local function refresh()
    local second = offline and "Not connected" or line
    local wanted = room .. "\n" .. second
    if not noticed and shown ~= wanted and os.time() - heard <= AWAKE then
      shown = wanted
      lines(second)
    end
  end

  -- Shows something on the second line for a moment.
  local function notice(text)
    noticed, shown = true, nil
    lines(text)
    SetTimer("RemoteNotice", NOTICE, function()
      noticed = false
      refresh()
    end)
  end

  -- A page of the other project follows its devices until it is closed.
  local function left()
    if wanted or (current and not menus[current.name]) then
      emit({ closed = true })
    end
    wanted = nil
  end

  -- Closes the menu on the remote, which may be one from before this driver restarted.
  local function dismiss()
    left()
    current, shown = nil, nil
    send("i", "c4.ln.le", "list")
    refresh()
  end

  local function close()
    if current then
      return dismiss()
    end
    left()
    refresh()
  end

  local function entryText(entry)
    local mark = model.marks[entry[4]] or (entry[3] and model.opens) or model.plain
    local word = model.words[entry[4]] or ""
    return '"' .. mark .. clean(entry[2], model.text - #word) .. word .. '"'
  end

  local function display(menu, above, selected)
    menuNumber = menuNumber % 0x7FF0 + 1
    current = { number = menuNumber, name = menu.menu, title = menu.title, entries = menu.entries, above = above }
    sent[menuNumber], sent[menuNumber - KEEP] = menu.entries, nil
    current.selected = math.max(0, math.min(selected or 0, #menu.entries - 1))
    local text, sign = 'c4.ln.sl %04x %04x %04x "%s%s"', #above > 0 and model.submenu or model.title
    -- Changes of the entries that the menu replaces.
    for index = #queue, 1, -1 do
      if queue[index].slot:match("^entry") then
        table.remove(queue, index)
      end
    end
    send("i", text:format(menuNumber, #menu.entries, current.selected, sign, clean(menu.title, 23)), "list")
  end

  local function open(name, above, selected)
    local menu = menus[name]
    if offline or (not menu and not above) then
      close()
      return notice("Not connected")
    end
    left()
    if menu and name == "ABOUT" then
      -- Each of these has a line for its name, then one for itself.
      local known = about()
      for index, entry in ipairs(menu.entries) do
        if known[entry[1]] and index % 2 == 0 then
          entry[2] = "  " .. known[entry[1]]
        end
      end
    end
    if menu then
      return display(menu, above or {}, selected)
    end
    wanted = { name = name, above = above, selected = selected }
    emit({ open = name })
  end

  local function within(menu)
    local above = { unpack(menu.above) }
    above[#above + 1] = { menu.name, menu.selected }
    return above
  end

  local function back()
    local above = current and { unpack(current.above) } or {}
    local last = table.remove(above)
    if last then
      return open(last[1], above, last[2])
    end
    dismiss()
  end

  -- Only entries changed: the remote keeps its place in the menu.
  local function update(menu)
    if not model.updates or menu.title ~= current.title or #menu.entries ~= #current.entries then
      return display(menu, current.above, current.selected)
    end
    for index, entry in ipairs(menu.entries) do
      local text = entryText(entry)
      if text ~= entryText(current.entries[index]) then
        send("s", ("c4.ln.si %04x %04x %s"):format(current.number, index - 1, text), "entry" .. index)
      end
    end
    current.entries, sent[current.number] = menu.entries, menu.entries
  end

  -- A page arrived. It is shown only if it was asked for, or follows from the one on the screen.
  local function arrived(menu)
    if #menu.entries == 0 then
      menu.entries = { { false, "Empty" } }
    end
    if wanted and wanted.name == menu.asked then
      local asked = wanted
      wanted = nil
      return display(menu, asked.above, asked.selected)
    elseif not current or wanted then
      return
    elseif current.name == menu.menu then
      if current.picked then
        display(menu, current.above, current.selected)
      elseif json:encode(current.entries) ~= json:encode(menu.entries) or current.title ~= menu.title then
        update(menu)
      end
    elseif current.picked then
      -- The choice led back to a page above, or on to another.
      local above = {}
      for _, last in ipairs(current.above) do
        if last[1] == menu.menu then
          return display(menu, above, last[2])
        end
        above[#above + 1] = last
      end
      display(menu, within(current))
    end
  end

  local function items(request, number, first, count)
    local entries = sent[number] or {}
    local found, size = {}, #"0r0000 000 0000\r\n"
    for index = first + 1, math.min(first + count, #entries) do
      local text = entryText(entries[index])
      size = size + #text + 1
      if #found > 0 and size > LONGEST then
        break
      end
      found[#found + 1] = text
    end
    local answer = model.counts and ("%04x "):format(#found) or ""
    raw("0r" .. request .. " 000 " .. answer .. table.concat(found, " "))
    if not current then
      -- A menu from before this driver restarted.
      send("i", "c4.ln.le", "list")
    end
  end

  local function picked(number, index)
    local menu = current and current.number == number and current
    if current and not menu and waiting then
      -- From a menu that another key has replaced, and the new one is still on its way.
      return
    end
    local entry = menu and menu.entries[index + 1]
    if not entry then
      return dismiss()
    end
    menu.selected = index
    if not entry[1] then
      -- "Empty". The remote waits for an answer to every choice.
      return display(menu, menu.above, index)
    elseif entry[3] == "CONFIG" then
      -- The remote's own page. It says when that is closed.
      return send("i", 'c4.ln.sc 0e 0 0 0 ""', "list")
    elseif entry[3] then
      return open(entry[3], within(menu))
    end
    if menu.name == "WATCH" or menu.name == "LISTEN" then
      close()
    else
      menu.picked = true
    end
    emit({ menu = menu.name, pick = entry[1] })
  end

  -- What the remote is, from its own message or from before this driver started.
  function radio.is(kind)
    if MODELS[kind] then
      model, known = MODELS[kind], true
      seen(kind)
    end
  end

  local function pressed(action, code, number, index, extra)
    -- Only an SR-260 adds a last number to its keys, and not after it has started again.
    if extra ~= "" or not known then
      radio.is(extra ~= "" and "SR-260" or "SR-250")
    end
    -- The remote closes a menu by itself after a while, and its next key names no menu.
    if action == "press" and number == 0 and current and not waiting then
      left()
      current, shown = nil, nil
      refresh()
    end
    -- Back, used inside a menu, reports only its release. A press can be lost before its holds.
    if action == "release" and down ~= code then
      return
    end
    down = action ~= "release" and code or nil
    local name = model.keys[code]
    if OPENS[name] then
      if action == "press" then
        open(OPENS[name])
      end
    elseif current and PAGE_STEP[name] then
      if action == "press" then
        display(
          { menu = current.name, title = current.title, entries = current.entries },
          current.above,
          index + PAGE_STEP[name]
        )
      end
    elseif name then
      if name == "ROOM_OFF" and action == "press" then
        close()
      end
      emit({ key = name, action = action })
    end
  end

  -- Goes out after what a key shows, because a message that gets no answer drops those behind it.
  local function clock()
    if model.symbols and not drawn then
      drawn = true
      for slot = 0, #SYMBOLS do
        send("s", ("c4.ln.ci %02x %s"):format(slot, SYMBOLS[slot]), "symbol" .. slot)
      end
    end
    if os.time() - clocked > 43200 then
      clocked = os.time()
      local now = os.date("*t")
      send("s", ("c4.zr.tm %02x %02x %02x%s"):format(now.hour, now.min, now.sec, model.clock), "clock")
    end
  end

  function radio.received(text)
    local answered = text:match("^0r(%x%x%x%x)")
    if answered then
      if waiting and waiting.id == answered then
        CancelTimer("RemoteAnswer")
        metrics:finish(waiting.span, "ok")
        waiting = nil
        if #queue > 0 then
          pump()
        else
          rest()
        end
      end
      return
    end
    -- Sent each time it joins: c4:control4_sr260:C4-SR260
    local joined = text:match("c4:control4_sr(2[56]0):C4%-SR2[56]0")
    if joined then
      drawn = false
      return radio.is("SR-" .. joined)
    end
    if not text:find(" c4.", 1, true) then
      return
    end
    heard = os.time()
    local action, code, menu, index, extra = text:match(" c4%.zr%.b([bhe]) (%x+) (%x+) (%x+) ?(%x*)")
    if action then
      pressed(ACTIONS[action], tonumber(code, 16), tonumber(menu, 16), tonumber(index, 16), extra)
      clock()
    end
    local request, number, first, count = text:match("^0i(%x%x%x%x) .*c4%.ln%.gi (%x+) (%x+) (%x+)")
    if request then
      return items(request, tonumber(number, 16), tonumber(first, 16), tonumber(count, 16))
    end
    -- Releasing the select key sends "ise" with the menu that is open by then, often the next one.
    number, first = text:match(" c4%.ln%.is (%x+) (%x+)")
    if number then
      return picked(tonumber(number, 16), tonumber(first, 16))
    end
    if text:find(" c4.ln.lb ", 1, true) then
      return back()
    end
    if text:find(" c4.ln.cbb 0e", 1, true) and current then
      return display(
        { menu = current.name, title = current.title, entries = current.entries },
        current.above,
        current.selected
      )
    end
    if not current then
      refresh()
    end
  end

  -- The remote joined again, perhaps with new batteries, and has forgotten its lines and the time.
  function radio.online()
    heard, clocked, shown = os.time(), 0, nil
    if not current then
      refresh()
    end
  end

  -- What the other project shows. nil when it is disconnected.
  function radio.show(change)
    offline = change == nil
    if offline then
      return close()
    end
    if change.forget then
      -- A page kept until now can have a state in another room, or after a change of the project.
      menus = {}
      return
    elseif change.refreshed then
      -- The menus are new, so an open one closes, as Control4's own remote does then.
      clocked = 0
      return close()
    elseif change.gone then
      return close()
    elseif change.open then
      local menu = change.entries and change or menus[change.menu]
      if menu then
        menu.asked = change.asked or menu.menu
        arrived(menu)
      end
      return
    elseif change.menu then
      if #change.entries == 0 then
        change.entries = { { false, "Empty" } }
      end
      menus[change.menu] = change
    end
    room, line = change.room or room, change.line or line
    if tonumber(change.volume) and model.bar then
      send("i", ('c4.ln.sc 0a 0 64 %02x "Volume"'):format(change.volume), "volume")
    elseif change.volume then
      notice(tonumber(change.volume) and "Volume " .. change.volume or change.volume)
    elseif not current then
      refresh()
    end
  end

  function radio.stop()
    silent()
    CancelTimer("RemoteNotice")
  end
  return radio
end

return Radio
