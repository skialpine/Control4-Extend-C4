-- An SR-250 or SR-260 remote by its text messages: what its keys do, and which model it is.
local Models = require("c4.remote_models")
local Messages = require("c4.remote_messages")
local Screen = require("c4.remote_screen")
local Config = require("c4.remote_config")
local Radio = {}

-- The keys that open a menu. Control4 opens its menu on the TV instead where the room has one, and Extend
-- shows the list.
local OPENS = { WATCH = "WATCH", LISTEN = "LISTEN", DISPLAY = "LIST", CONTROL4 = "LIST" }
-- How far a page key moves in a menu.
local PAGE_STEP = { PAGE_UP = -5, PAGE_DOWN = 5 }
local ACTIONS = { b = "press", h = "hold", e = "release" }
-- The remote gets the time twice a day, and is asked for its battery's charge.
local CLOCK = 43200

-- emit(event) gets what the remote's user did:
--   { key =, action = "press" | "hold" | "release" }  a key, by the name of its room command
--   { menu = name, pick = id }                        an entry chosen on the screen
--   { open = name }                                   a page that this side doesn't keep
--   { closed = true }                                 the page that came last isn't on the screen now
--   { step = 1 | -1 }                                 the next room, or the one before
--   { battery = percent }                             the charge of its battery
-- seen(model) gets the model when the remote shows it.
-- about() returns what only the remote knows, by the entry of the About page: { firmware =, address = }.
function Radio.new(emit, seen, about)
  local radio = {}
  -- Whether the model is known, the key that is down, when the time was sent and whether the symbols were.
  local known, down, clocked, drawn = false, nil, 0, false
  -- When the battery's charge was asked for.
  local measured = 0
  local screen
  local messages = Messages.new(function(slots, asleep)
    clocked, measured = 0, 0
    -- Symbols are sent again with the next key, unless all arrived.
    for _, slot in ipairs(slots) do
      drawn = drawn and not slot:match("^symbol")
    end
    screen.lost(asleep)
  end)
  screen = Screen.new(messages, emit, about)

  -- What the remote is, from its own message or from before this driver started.
  function radio.is(kind)
    if Models[kind] then
      screen.model, known = Models[kind], true
      seen(kind)
    end
  end

  local function pressed(action, code, number, index, extra)
    -- Only an SR-260 adds a last number to its keys, and not after it has started again.
    if extra ~= "" or not known then
      radio.is(extra ~= "" and "SR-260" or "SR-250")
    end
    -- The remote closes a menu by itself after a while, and its next key names no menu.
    if action == "press" and number == 0 and screen.opened() and not messages.pending() then
      screen.gone()
      screen.idle()
    end
    -- Back, used inside a menu, reports only its release. A press can be lost before its holds.
    if action == "release" and down ~= code then
      return
    end
    down = action ~= "release" and code or nil
    local name = screen.model.keys[code]
    if OPENS[name] then
      if action == "press" then
        screen.open(OPENS[name])
      end
    elseif PAGE_STEP[name] and screen.opened() then
      if action == "press" then
        screen.again(index + PAGE_STEP[name])
      end
    elseif name then
      if name == "ROOM_OFF" and action == "press" then
        screen.close()
      end
      -- With a menu open, a number is for the entry that is highlighted and not for the room.
      local menu, entry = nil, nil
      if action == "press" and number > 0 and name:match("^NUMBER_") then
        menu, entry = screen.highlighted(number, index)
        menu = menu or ""
      end
      emit({ key = name, action = action, menu = menu, entry = entry })
    end
  end

  -- These go out after what a key shows, because a message that gets no answer drops those behind it.
  local function symbols()
    if screen.model.symbols and not drawn then
      drawn = true
      for slot = 0, #screen.model.symbols do
        messages.send("s", ("c4.ln.ci %02x %s"):format(slot, screen.model.symbols[slot]), "symbol" .. slot)
      end
    end
  end
  local function clock()
    if os.time() - clocked > CLOCK then
      clocked = os.time()
      local now = os.date("*t")
      local text = ("c4.zr.tm %02x %02x %02x%s"):format(now.hour, now.min, now.sec, screen.model.clock)
      messages.send("s", text, "clock")
    end
    if os.time() - measured > CLOCK then
      measured = os.time()
      Config.battery(messages)
    end
  end

  function radio.received(text)
    local battery = text:match(" c4%.zr%.bl (%x+)")
    if battery then
      emit({ battery = math.min(tonumber(battery, 16), 100) })
    end
    local answered = text:match("^0r(%x%x%x%x)")
    if answered then
      return messages.answered(answered, text:match(" c4%.zr%.%l+ (%x+)"))
    end
    -- Sent each time it joins: c4:control4_sr260:C4-SR260, or c4:control4_sr250b:C4-SR250B
    local joined = text:match("c4:control4_sr(2[56]0)b?:C4%-SR2[56]0")
    if joined then
      drawn = false
      -- After a restart its menu is gone.
      screen.gone()
      return radio.is("SR-" .. joined)
    end
    if not text:find(" c4.", 1, true) then
      return
    end
    messages.heard()
    local action, code, menu, index, extra = text:match(" c4%.zr%.b([bhe]) (%x+) (%x+) (%x+) ?(%x*)")
    if action then
      pressed(ACTIONS[action], tonumber(code, 16), tonumber(menu, 16), tonumber(index, 16), extra)
      symbols()
      clock()
    end
    local request, number, first, count = text:match("^0i(%x%x%x%x) .*c4%.ln%.gi (%x+) (%x+) (%x+)")
    if request then
      return screen.items(request, tonumber(number, 16), tonumber(first, 16), tonumber(count, 16))
    end
    -- Releasing the select key sends "ise" with the menu that is open by then, often the next one.
    local how
    number, first, how = text:match(" c4%.ln%.is (%x+) (%x+) ?(%x*)")
    if number then
      return screen.picked(tonumber(number, 16), tonumber(first, 16), how == "0000")
    end
    number, first = text:match(" c4%.ln%.lb (%x+) (%x+)")
    if number then
      return screen.back(tonumber(number, 16), tonumber(first, 16))
    end
    -- It has been woken, with no menu and perhaps an empty screen. Control4 sends the time and the lines each time.
    if text:find(" c4.zr.mot", 1, true) then
      clocked = 0
      clock()
      screen.gone()
      return screen.online()
    end
    -- Its own page, bar or picture was closed.
    local closed = text:match(" c4%.ln%.cbb (%x+)")
    if (closed == "0e" or closed == "64" or text:find(" c4.ln.cs ", 1, true)) and screen.opened() then
      return screen.again()
    end
    screen.idle()
  end

  -- The remote joined again, and may have forgotten the time.
  function radio.online()
    messages.heard()
    clocked = 0
    screen.online()
  end

  -- What the other project shows. nil when it is disconnected.
  function radio.show(change)
    if change and change.refreshed then
      clocked = 0
    end
    if change and change.beep then
      local text = ("c4.zr.fr 01 %02x"):format(change.beep)
      if messages.awake() then
        return messages.send("i", text, "beep")
      end
      return messages.leave("i", text)
    end
    screen.show(change)
  end

  function radio.stop()
    messages.stop()
    screen.stop()
  end
  return radio
end

return Radio
