-- The menus of a remote, as Control4's own remote shows them. They come from the room and from what each device
-- says about itself, and a choice does what it does there.
-- A page is named by its kind, and by its device where it has one: "LIGHTS" or "thermostat/12".
require("lib.utils")
local log = require("lib.logging")
local Service = require("c4.remote_service")
local Pages = {}

local function ask(device, command, params)
  local ok, answer = pcall(SendUIRequest, device, command, params or {})
  if not ok then
    log:warn("%s could not be asked for %s: %s", C4:GetDeviceDisplayName(device) or device, command, tostring(answer))
  end
  return ok and type(answer) == "string" and answer or ""
end
local function field(xml, name)
  return XMLDecode(xml:match("<" .. name .. ">(.-)</" .. name .. ">") or "")
end
local function called(id)
  return C4:GetDeviceDisplayName(id) or ""
end
local function send(id, command, params)
  C4:SendToDevice(id, command, params or {})
end
-- The entries of one of the room's menus, in its order. The special ones are Control4's own pages.
local function devices(room, list)
  local result = {}
  for id, kind in ask(room, "GET_" .. list):gmatch("<id>(%d+)</id>%s*<type>(.-)</type>") do
    id = tonumber(id)
    if kind ~= "DIGITAL_AUDIO_CLIENT" and (kind:match("^SPECIAL_") or called(id) ~= "") then
      result[#result + 1] = { id = id, name = called(id), kind = kind }
    end
  end
  return result
end
local function driver(id)
  local _, row = next(C4:GetDevices({ DeviceIds = tostring(id) }) or {})
  return row and row.driverFileName or ""
end
local function agent(file)
  return tonumber((next(C4:GetDevicesByC4iName(file) or {})))
end

-- Each kind of page: build(argument, detail, room) returns its title, its entries and what it shows the
-- state of: { device, variable }, or { device } for an experience button. The remote keeps a page without states.
-- An entry is { id, text, page to open, mark }. The marks are "current", "on", "off", "closed", "open",
-- "locked", "unlocked" and "label", a line that can't be chosen.
-- act(pick, argument, detail) does what an entry says, and can return the page to show next, and in how many
-- seconds to look at the page again.
local kinds = {}

-- Watch and Listen. A source with its own menus opens them.
local NOW_PLAYING, SHARE = 4294966299, 4294966298
local function sources(title, list, command)
  return {
    build = function(room)
      local entries = {}
      for _, device in ipairs(devices(room, list)) do
        if device.id == NOW_PLAYING then
          entries[#entries + 1] = { device.id, "Now Playing", "PLAYING" }
        elseif device.id == SHARE then
          entries[#entries + 1] = { device.id, "Share", "SHARE" }
        elseif not device.kind:match("^SPECIAL_") and not Service.hidden(device.id) then
          entries[#entries + 1] = { device.id, device.name, Service.page(device.id) }
        end
      end
      return title, entries
    end,
    act = function(pick, room)
      send(room, command, { deviceid = pick })
    end,
  }
end
kinds.WATCH = sources("Watch", "WATCH_DEVICES", "SELECT_VIDEO_DEVICE")
kinds.LISTEN = sources("Listen", "LISTEN_DEVICES", "SELECT_AUDIO_DEVICE")

-- Change Rooms: the floors, then the rooms of one. A hidden room is left out. The remote can control another
-- room until this driver starts again.
local FLOOR, ROOM = 4, 8
local function floors()
  local result, item = {}, {}
  local places = C4:GetProjectItems("LOCATIONS", "LIMIT_DEVICE_DATA", "NO_ROOT_TAGS") or ""
  -- Each place has its id, name and type, then the places in it.
  for tag, text in places:gsub("<itemdata>.-</itemdata>", ""):gmatch("<(%l+)>([^<]*)") do
    if tag == "id" or tag == "name" then
      item[tag] = text
    elseif tag == "type" then
      local place = { id = tonumber(item.id), name = XMLDecode(item.name), rooms = {} }
      if tonumber(text) == FLOOR then
        result[#result + 1] = place
      elseif tonumber(text) == ROOM and #result > 0 then
        table.insert(result[#result].rooms, place)
      end
    end
  end
  return result
end
kinds.ROOMS = {
  build = function()
    local entries = {}
    for _, floor in ipairs(floors()) do
      if #floor.rooms > 0 then
        entries[#entries + 1] = { floor.id, floor.name, "floor/" .. floor.id }
      end
    end
    return "Change Rooms", entries
  end,
}
local function hidden(room)
  return field(ask(room.id, "IS_ROOM_HIDDEN_V2"), "room_hidden") == "1"
end
kinds.floor = {
  build = function(id, _, current)
    for _, floor in ipairs(floors()) do
      if floor.id == id then
        local entries = {}
        for _, room in ipairs(floor.rooms) do
          if not hidden(room) then
            entries[#entries + 1] = { room.id, room.name, nil, room.id == current and "current" or nil }
          end
        end
        return floor.name, entries
      end
    end
    return nil, {}
  end,
}

--- @param by integer 1 for the room after this one in the project, or -1 for the one before.
--- @return integer room The next one that isn't hidden, from the last to the first.
function Pages.beside(current, by)
  local rooms, place = {}, 0
  for _, floor in ipairs(floors()) do
    for _, room in ipairs(floor.rooms) do
      rooms[#rooms + 1] = room
      place = room.id == current and #rooms or place
    end
  end
  for offset = 1, #rooms do
    local room = rooms[(place - 1 + by * offset) % #rooms + 1]
    if not hidden(room) then
      return room.id
    end
  end
  return current
end

-- Share: what plays now, each by a room that has it, and the rooms that join or leave it. A page of it is named
-- by that room. Two rooms share when they have the same source, and the same queue of Control4's own player.
local SOURCE, MEDIA, PLAYER = 1000, 1031, 100002
local function sessions(current)
  local rooms, found, order, watch = {}, {}, {}, {}
  for _, floor in ipairs(floors()) do
    for _, room in ipairs(floor.rooms) do
      rooms[#rooms + 1] = room
    end
  end
  table.sort(rooms, function(first, second)
    return first.id < second.id
  end)
  for _, room in ipairs(rooms) do
    -- It changes with the source, whose own listener belongs to the room's line.
    watch[#watch + 1] = { room.id, MEDIA }
    local source = tonumber((C4:GetVariable(room.id, SOURCE))) or 0
    if source > 0 then
      local queue = source == PLAYER and tostring((C4:GetVariable(room.id, MEDIA))):match("<queueid>(%d+)") or ""
      local key = source .. "/" .. queue
      if not found[key] then
        found[key] = { source = source, rooms = {}, has = {} }
        order[#order + 1] = found[key]
      end
      table.insert(found[key].rooms, room)
      found[key].has[room.id] = true
    end
  end
  for _, session in ipairs(order) do
    session.room = session.has[current] and current or session.rooms[1].id
  end
  return order, rooms, watch
end
local function sessionOf(id)
  local found, rooms, watch = sessions(id)
  for _, session in ipairs(found) do
    if session.has[id] then
      return session, rooms, watch
    end
  end
  return nil, rooms, watch
end
kinds.SHARE = {
  build = function(current)
    local found, _, watch = sessions(current)
    local entries = {}
    for _, session in ipairs(found) do
      entries[#entries + 1] = { session.room, called(session.room), "session/" .. session.room }
    end
    return "Share", entries, watch
  end,
}
kinds.session = {
  build = function(id)
    local _, _, watch = sessions(id)
    local entries = {}
    for _, entry in ipairs({ { "join", "Add Room" }, { "leave", "Remove Room" }, { "mute", "Mute" }, { "stop", "Off" } }) do
      entries[#entries + 1] = { entry[1], entry[2], entry[1] .. "/" .. id }
    end
    return called(id), entries, watch
  end,
}
-- A page of rooms. Each choice returns to the page above.
local function sharing(title, joining, act)
  return {
    build = function(id)
      local session, rooms, watch = sessionOf(id)
      local entries = {}
      for _, room in ipairs(session and rooms or {}) do
        local listed = session.has[room.id]
        if joining then
          listed = not listed
            and not hidden(room)
            and ask(room.id, "GET_LISTEN_DEVICES"):find("<id>" .. session.source .. "</id>", 1, true)
        end
        if listed then
          entries[#entries + 1] = { room.id, room.name }
        end
      end
      return title, entries, watch
    end,
    act = function(pick, id)
      act(pick, id, (sessionOf(id)).source)
      return "session/" .. id
    end,
  }
end
-- Control4's own remote sends JOIN. To a driver the player only answers it with the queue, and no room is added.
kinds.join = sharing("Add Room", true, function(room, id, source)
  if source == PLAYER then
    send(source, "ADD_ROOMS_TO_SESSION", { ROOM_ID = id, ROOM_ID_LIST = room })
  else
    send(room, "SELECT_AUDIO_DEVICE", { deviceid = source })
  end
end)
-- Control4's own remote adds the number of the media session, which a driver can't read. The room leaves without it.
kinds.leave = sharing("Remove Room", false, function(room, _, source)
  send(room, "DESELECT_AUDIO_PATH", { SOURCE_ID = source })
end)
kinds.mute = sharing("Mute", false, function(room)
  send(room, "MUTE_TOGGLE")
end)
kinds.stop = sharing("Off", false, function(room)
  send(room, "ROOM_OFF")
end)

-- Custom Buttons: the menus for the whole project and for the room, then the buttons of one by their position.
local function customButtons(room)
  local device, menus = agent("control4_agent_custombuttons.c4i"), {}
  local answer = device and ask(device, "GET_ROOM_SCREENS", { ROOM_ID = room }) or ""
  for screen in answer:gmatch("<screen.->(.-)</screen>") do
    local menu = { id = tonumber(field(screen, "id")), name = field(screen, "name"), buttons = {} }
    for button in screen:gmatch("<button>(.-)</button>") do
      local place = tonumber(field(button, "title"):match("%d+")) or 0
      table.insert(menu.buttons, { id = tonumber(field(button, "id")), name = field(button, "name"), place = place })
    end
    table.sort(menu.buttons, function(a, b)
      return a.place < b.place
    end)
    menus[#menus + 1] = menu
  end
  return menus, device
end
kinds.BUTTONS = {
  build = function(room)
    local entries = {}
    for _, menu in ipairs(customButtons(room)) do
      entries[#entries + 1] = { menu.id, menu.name, "buttons/" .. menu.id }
    end
    return "Custom Buttons", entries
  end,
}
kinds.buttons = {
  build = function(id, _, room)
    for _, menu in ipairs(customButtons(room)) do
      if menu.id == id then
        local entries = {}
        for _, button in ipairs(menu.buttons) do
          entries[#entries + 1] = { button.id, button.name }
        end
        return menu.name, entries
      end
    end
    return nil, {}
  end,
  act = function(pick)
    local device = agent("control4_agent_custombuttons.c4i")
    send(device, "PRESS_BUTTON", { ID = pick })
    send(device, "RELEASE_BUTTON", { ID = pick })
  end,
}

local ON = 1000
kinds.LIGHTS = {
  build = function(room)
    local entries, watch = {}, {}
    for _, device in ipairs(devices(room, "LIGHT_DEVICES")) do
      local on = tonumber((C4:GetVariable(device.id, ON))) == 1
      entries[#entries + 1] = { device.id, device.name, nil, on and "on" or "off" }
      watch[#watch + 1] = { device.id, ON }
    end
    return "Lighting", entries, watch
  end,
  act = function(pick)
    send(pick, "CLICK_TOGGLE_BUTTON")
  end,
  -- 1 to 9 dim to 10% to 90% and 0 switches, as native-menus.md records.
  key = function(pick, key)
    local digit = tonumber(key:match("^NUMBER_(%d)$"))
    if digit == 0 then
      send(pick, "CLICK_TOGGLE_BUTTON")
    elseif digit then
      send(pick, "SET_BRIGHTNESS_TARGET", { PERCENT = digit * 10 })
    end
  end,
}

-- Shades
kinds.SHADES = {
  build = function(room)
    local entries = {}
    for _, device in ipairs(devices(room, "BLIND_DEVICES")) do
      entries[#entries + 1] = { device.id, device.name, "shade/" .. device.id }
    end
    return "Shades", entries
  end,
}
-- A shade's proxy variables. One with levels tells where it is, and while it moves it can only be stopped.
local CLOSED, OPENED, LEVEL, TARGET, OPENING, CLOSING = 1001, 1003, 1004, 1005, 1008, 1009
kinds.shade = {
  build = function(id)
    local setup = ask(id, "GET_SETUP")
    local stops, entries = field(setup, "can_stop") == "True", {}
    if field(setup, "has_level") ~= "True" then
      entries = { { "TOGGLE", "Toggle" }, { "UP", "Open" }, { "DOWN", "Close" }, stops and { "STOP", "Stop" } or nil }
      return called(id), entries
    end
    local watch = {}
    for _, variable in ipairs({ CLOSED, OPENED, LEVEL, TARGET, OPENING, CLOSING }) do
      watch[#watch + 1] = { id, variable }
    end
    local function value(variable)
      return tostring((C4:GetVariable(id, variable)) or "")
    end
    local moving = value(OPENING) == "1" or value(CLOSING) == "1"
    entries[1] = { "now", "Position: " .. (moving and "->" .. value(TARGET) or value(LEVEL)) .. "%", nil, "label" }
    if moving and stops then
      entries[2] = { "STOP", "Stop" }
      return called(id), entries, watch
    end
    entries[2] = { "TOGGLE", "Toggle" }
    if value(OPENED) ~= "1" then
      entries[#entries + 1] = { "UP", "Open" }
    end
    if value(CLOSED) ~= "1" then
      entries[#entries + 1] = { "DOWN", "Close" }
    end
    return called(id), entries, watch
  end,
  act = function(pick, id)
    if pick ~= "now" then
      send(id, pick)
    end
  end,
}

-- An experience button shows its state, if it has one, and is pressed by choosing it.
local function button(entries, watch, device)
  local state = field(ask(device.id, "GetState"), "icon_description")
  entries[#entries + 1] = { device.id, device.name .. (state ~= "" and ": " .. state or "") }
  watch[#watch + 1] = { device.id }
end
local function pressButton(pick)
  send(pick, "SELECT")
end
-- A page with nothing to follow is kept.
local function watched(watch)
  return #watch > 0 and watch or nil
end

kinds.COMFORT = {
  build = function(room)
    local entries, watch = {}, {}
    for _, device in ipairs(devices(room, "COMFORT_DEVICES")) do
      if device.kind == "Thermostat" then
        entries[#entries + 1] = { device.id, device.name, "thermostat/" .. device.id }
      elseif not device.kind:match("^SPECIAL_") then
        button(entries, watch, device)
      end
    end
    return "Comfort", entries, watched(watch)
  end,
  act = pressButton,
}
local THERMOSTAT = { 1104, 1105, 1130, 1131, 1132, 1133, 1134, 1135, 1138, 1149, 1150 }
local POINTS = {
  heat = { "Heat Setpoint", "SET_SETPOINT_HEAT" },
  cool = { "Cool Setpoint", "SET_SETPOINT_COOL" },
  single = { "Setpoint", "SET_SETPOINT_SINGLE" },
}
-- The choices of a thermostat: its field, title and command.
local CHOICES = {
  { "hvac", "Mode", "SET_MODE_HVAC", "MODE" },
  { "hold", "Hold", "SET_MODE_HOLD", "MODE" },
  { "fan", "Fan", "SET_MODE_FAN", "MODE" },
  { "preset", "Preset", "SET_PRESET", "NAME" },
}
for _, choice in ipairs(CHOICES) do
  CHOICES[choice[1]] = choice
end
local function thermostat(id)
  local setup, state, watch = ask(id, "GET_SETUP"), ask(id, "GET_STATE"), {}
  for _, number in ipairs(THERMOSTAT) do
    watch[#watch + 1] = { id, number }
  end
  return setup, state, field(state, "scale"):upper():match("^C") and "c" or "f", watch
end
-- A thermostat behind a cloud service takes seconds to report a new setpoint. Until it does, the menus show and
-- count from what was asked of it, so that every press counts.
local CONFIRM_SECONDS = 15
local asked = {}
local function setpoint(id, name, unit, state)
  local reported = tonumber(field(state, "setpoint_" .. name .. "_" .. unit))
  local key = id .. "/" .. name .. "/" .. unit
  local wanted = asked[key]
  if wanted and (wanted.value == reported or os.time() >= wanted.expires) then
    asked[key], wanted = nil, nil
  end
  return wanted and wanted.value or reported, key
end
-- What a choice is now, and what it can be.
local function choices(id, which, setup, state)
  local result = {}
  if which == "preset" then
    if field(setup, "can_preset") == "True" then
      for name in ask(id, "GET_PRESETS"):gmatch("<name>(.-)</name>") do
        result[#result + 1] = XMLDecode(name)
      end
    end
    return result, field(state, "preset")
  end
  for mode in field(setup, which .. "_modes"):gmatch("[^,]+") do
    result[#result + 1] = mode
  end
  return result, field(state, which .. "_mode")
end
kinds.thermostat = {
  build = function(id)
    local setup, state, unit, watch = thermostat(id)
    local entries, mode = {}, field(state, "hvac_mode"):lower()
    local temperature = field(state, "current_temperature_" .. unit)
    if temperature ~= "" and field(setup, "has_temperature") == "True" then
      entries[1] = { "now", "Current Temp: " .. temperature }
    end
    local function point(name)
      local value = setpoint(id, name, unit, state)
      if value then
        entries[#entries + 1] = { name, POINTS[name][1] .. ": " .. value, "setpoint/" .. id .. "/" .. name }
      end
    end
    if field(setup, "has_single_setpoint") == "True" and mode == "auto" then
      point("single")
    else
      if field(setup, "can_heat") == "True" and mode ~= "cool" then
        point("heat")
      end
      if field(setup, "can_cool") == "True" and mode ~= "heat" then
        point("cool")
      end
    end
    for _, choice in ipairs(CHOICES) do
      local list, now = choices(id, choice[1], setup, state)
      if #list > 0 then
        entries[#entries + 1] = { choice[1], choice[2] .. ": " .. now, "choice/" .. id .. "/" .. choice[1] }
      end
    end
    return called(id), entries, watch
  end,
}
kinds.setpoint = {
  build = function(id, name)
    local setup, state, unit, watch = thermostat(id)
    local step = tonumber(field(setup, "setpoint_" .. name .. "_resolution_" .. unit)) or 1
    return POINTS[name][1],
      {
        { "now", POINTS[name][1] .. ": " .. (setpoint(id, name, unit, state) or "") },
        { "up", "Raise Setpoint +" .. step },
        { "down", "Lower Setpoint -" .. step },
      },
      watch
  end,
  act = function(pick, id, name)
    local setup, state, unit = thermostat(id)
    local function limit(kind, default)
      return tonumber(field(setup, "setpoint_" .. name .. "_" .. kind .. "_" .. unit)) or default
    end
    local step, value, key = limit("resolution", 1), setpoint(id, name, unit, state)
    if value and pick ~= "now" then
      value = pick == "up" and math.min(value + step, limit("max", 95)) or math.max(value - step, limit("min", 4))
      send(id, POINTS[name][2], { [unit == "c" and "CELSIUS" or "FAHRENHEIT"] = value })
      asked[key] = { value = value, expires = os.time() + CONFIRM_SECONDS }
      return nil, CONFIRM_SECONDS
    end
  end,
}
kinds.choice = {
  build = function(id, which)
    local setup, state, _, watch = thermostat(id)
    local entries, list, now = {}, choices(id, which, setup, state)
    for _, name in ipairs(list) do
      entries[#entries + 1] = { name, name, nil, name:lower() == now:lower() and "current" or nil }
    end
    return CHOICES[which][2] .. ": " .. now, entries, watch
  end,
  act = function(pick, id, which)
    send(id, CHOICES[which][3], { [CHOICES[which][4]] = pick })
  end,
}

-- Security. Control4's own remote leaves out the alarm.
kinds.SECURITY = {
  build = function(room)
    local entries, watch = {}, {}
    for _, device in ipairs(devices(room, "SECURITY_DEVICES")) do
      if device.kind == "SPECIAL_SECURITY_CONTACTS" then
        entries[#entries + 1] = { device.id, "Locks & Sensors", "DOORS" }
      elseif device.kind ~= "Security" and not device.kind:match("^SPECIAL_") then
        button(entries, watch, device)
      end
    end
    return "Security", entries, watched(watch)
  end,
  act = pressButton,
}
-- The state of a lock, sensor or relay as text and as a mark, and what can be done with it. A door lock's relay is
-- open while the door is locked. Nothing here switches with one press: choosing a device opens its page first.
local function door(id)
  local file = driver(id)
  local state = tostring((C4:GetVariable(id, 1000)) or "")
  if file == "lock.c4i" then
    return state:sub(1, 1):upper() .. state:sub(2),
      state == "locked" and "locked" or "unlocked",
      { { "LOCK", "Lock" }, { "UNLOCK", "Unlock" } }
  elseif file:match("^relaysingle_doorlock") then
    local locks = { { "OPEN", "Lock" }, { "CLOSE", "Unlock" } }
    return state == "0" and "Locked" or "Unlocked", state == "0" and "locked" or "unlocked", locks
  end
  local relay = file:match("^relaysingle_") and { { "OPEN", "Open" }, { "CLOSE", "Close" } } or nil
  return state == "1" and "Closed" or "Open", state == "1" and "closed" or "open", relay
end
kinds.DOORS = {
  build = function(room)
    local entries, watch = {}, {}
    for _, device in ipairs(devices(room, "CONTACTRELAY_DEVICES")) do
      local _, mark, commands = door(device.id)
      entries[#entries + 1] = { device.id, device.name, commands and "door/" .. device.id or nil, mark }
      watch[#watch + 1] = { device.id, 1000 }
    end
    return "Locks & Sensors", entries, watch
  end,
}
kinds.door = {
  build = function(id)
    local state, _, commands = door(id)
    return called(id) .. ": " .. state, commands or {}, { { id, 1000 } }
  end,
  act = function(pick, id)
    send(id, pick)
  end,
}

-- Settings. The link driver adds what only the remote knows, and Config is the remote's own page.
kinds.SETTINGS = {
  build = function()
    return "Settings", { { "help", "Help", "HELP" }, { "config", "Config", "CONFIG" }, { "about", "About", "ABOUT" } }
  end,
}
kinds.HELP = {
  build = function()
    return "Help", { { "keys", "Button Programming", "PROGRAMMING" } }
  end,
}
-- Control4's rooms have no answer for this one either.
kinds.PROGRAMMING = {
  build = function()
    return "Button Programming", {}
  end,
}
kinds.ABOUT = {
  build = function()
    return "About",
      {
        { "director", "Director version:" },
        { "director", "  " .. C4:GetVersionInfo().version },
        { "firmware", "Firmware version:" },
        { "firmware", "  " },
        { "address", "MAC address:" },
        { "address", "  " },
      }
  end,
}

local menus = { "ROOMS", "BUTTONS", "LIGHTS", "SHADES", "COMFORT", "SECURITY", "SETTINGS" }
kinds.LIST = {
  -- built gets the pages that this one is made of, by name.
  build = function(room, _, _, built)
    local entries = {}
    for _, name in ipairs(menus) do
      local title, found, watch = kinds[name].build(room)
      if built then
        built[name] = { title, found, watch }
      end
      if #found > 0 then
        entries[#entries + 1] = { name, title, name }
      end
    end
    return called(room), entries
  end,
}

-- Capital names are the room's own menus. The others name their device, and exist only while the page above
-- offers them: the name comes from the other project, which must not reach a device outside the room's menus.
local above = {
  floor = "ROOMS",
  buttons = "BUTTONS",
  shade = "SHADES",
  thermostat = "COMFORT",
  setpoint = "thermostat/%d",
  choice = "thermostat/%d",
  door = "DOORS",
  session = "SHARE",
  join = "session/%d",
  leave = "session/%d",
  mute = "session/%d",
  stop = "session/%d",
}
local nothing = {
  build = function()
    return nil, {}
  end,
}
local function offers(entries, page)
  for _, entry in ipairs(entries) do
    if entry[3] == page then
      return true
    end
  end
  return false
end
local function split(page)
  return page:match("^(%l+)/(%d+)/?(.*)$")
end
local function parts(page, room)
  local kind, id, detail = split(page)
  if not above[kind] then
    return kinds[page:match("^%u+$")], room
  end
  id = tonumber(id)
  local parent, argument, more = parts(above[kind]:format(id), room)
  if offers(select(2, parent.build(argument, more, room)), page) then
    return kinds[kind], id, detail
  end
  return nothing
end

--- @return boolean offered Whether Watch or Listen has this source's own menus.
function Pages.music(page, room)
  for _, name in ipairs({ "WATCH", "LISTEN" }) do
    if offers(select(2, kinds[name].build(room)), page) then
      return true
    end
  end
  return false
end

--- @return table menus The room's menus that show no state, List first.
function Pages.kept(room)
  Service.forget()
  local found, names = {}, { "LIST", "WATCH", "LISTEN" }
  local seen, built = { LIST = true, WATCH = true, LISTEN = true }, {}
  for _, name in ipairs(names) do
    local kind, id, detail = split(name)
    local page = kinds[kind or name]
    if page then
      local result = built[name] or { page.build(tonumber(id) or room, detail, room, built) }
      local title, entries, watch = result[1], result[2], result[3]
      if not watch then
        found[#found + 1] = { menu = name, title = title, entries = entries }
        for _, entry in ipairs(entries) do
          if entry[3] and not seen[entry[3]] then
            seen[entry[3]] = true
            names[#names + 1] = entry[3]
          end
        end
      end
    end
  end
  return found
end

--- @return table|nil page The menu for the remote, and what changes it.
function Pages.build(name, room)
  local kind, id, detail = parts(name, room)
  if kind then
    local title, entries, watch = kind.build(id, detail, room)
    if title then
      return { menu = name, title = title, entries = entries }, watch or {}
    end
  end
end

-- The page of an entry, if the page has it now.
local function holding(name, pick, room)
  local kind, id, detail = parts(name, room)
  for _, entry in ipairs(kind and select(2, kind.build(id, detail, room)) or {}) do
    if entry[1] == pick then
      return kind, id, detail
    end
  end
end

--- Does what an entry says. Only an entry that the page has now is taken.
--- @return boolean taken
--- @return string|nil next The page to show next, or nil for the same one.
--- @return number|nil again In how many seconds to look at the page again, for a device that never answers.
function Pages.act(name, pick, room)
  local kind, id, detail = holding(name, pick, room)
  if not kind then
    return false
  end
  if kind.act then
    return true, kind.act(pick, id, detail)
  end
  return true
end

--- Uses a key on the highlighted entry, if that page has a use for it.
function Pages.key(name, pick, key, room)
  local kind = kinds[name]
  if kind and kind.key and holding(name, pick, room) then
    kind.key(pick, key)
  end
end

return Pages
