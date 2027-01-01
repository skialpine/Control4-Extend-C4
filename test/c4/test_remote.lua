-- A handheld remote from its radio messages to the other project's room, through the catalog and both drivers.
require("c4_shim")
require("lib.utils")
-- Everything that is timed uses the one clock.
local clock = require("c4_fixtures").virtualClock({ start = 1e12 })
os.time = function()
  return math.floor(clock.now() / 1000)
end
local Catalog = require("c4.catalog")
local Remote = require("c4.remote_link")

local LINK, HOST = 70, 1
local me = LINK
function C4:GetDeviceID()
  return me
end
local links = { [LINK] = { driverFileName = Remote.package, deviceName = "Handheld", roomName = "Studio" } }
function C4:GetDevices(filter)
  local files = {
    ["46"] = "contactsingle_doorcontactsensor_c4.c4i",
    ["47"] = "lock.c4i",
    ["50"] = "relaysingle_doorlock_c4.c4i",
    ["51"] = "relaysingle_gate_c4.c4i",
  }
  if filter.DeviceIds then
    return { [filter.DeviceIds] = { driverFileName = files[filter.DeviceIds] } }
  end
  return filter.C4iNames == Remote.package and links or {}
end
function C4:GetDevicesByC4iName(name)
  if name == "roomdevice.c4i" then
    return { ["10"] = "Study", ["11"] = "Den" }
  elseif name == "control4_agent_custombuttons.c4i" then
    return { ["3"] = "Custom Buttons" }
  end
  return { [HOST] = "C4 Extend Connector" }
end
C4.GetRoomID = nil
function C4:UpdateProperty(name, value)
  Properties[name] = value
end
Properties["Driver Status"], Properties["Remote Model"], Properties["Remote Status"] = "", "", ""
Properties["Battery Level"] = ""
function C4:GetNetworkConnections()
  local connections = { { deviceid = "9", firmware = "1" }, { firmware = "" } }
  connections[3] = { deviceid = tostring(C4:GetDeviceID()), firmware = "2.2.50" }
  return { connections = connections }
end
function C4:GetZigbeeEUID()
  return "000fff0000000001"
end

-- The room of the destination project.
local room = 10
function C4:RoomGetId()
  return room
end
local names = { [10] = "Study", [11] = "Den", [21] = "Apple TV", [22] = "Café Radio", [23] = "My Music" }
for id, name in pairs({ [41] = "Lamp", [42] = "Porch", [43] = "Blind", [44] = "Hall", [45] = "Alarm" }) do
  names[id] = name
end
names[46], names[47], names[48], names[49] = "Door", "Front", "Fireplace", "Good Night"
names[24], names[50], names[51], names[52] = "Tunes", "Back", "Gate", "Awning"
for index = 1, 10 do
  names[30 + index] = "Streaming Station " .. index
end
function C4:GetDeviceDisplayName(id)
  return names[id]
end
local lists = {
  GET_WATCH_DEVICES = "<sources><source><id>21</id><type>HDMI</type></source></sources>",
  GET_LISTEN_DEVICES = "<sources><source><id>22</id><type>RADIO</type></source><source><id>23</id>"
    .. "<type>DIGITAL_AUDIO_CLIENT</type></source><source><id>4294966298</id><type>SPECIAL_AUDIO</type></source>",
}
for index = 1, 10 do
  lists.GET_LISTEN_DEVICES = lists.GET_LISTEN_DEVICES
    .. ("<source><id>%d</id><type>RADIO</type></source>"):format(30 + index)
end
local function list(kinds)
  local xml = ""
  for id, kind in pairs(kinds) do
    xml = xml .. ("<source><id>%d</id><type>%s</type></source>"):format(id, kind)
  end
  return "<sources>" .. xml .. "</sources>"
end
lists.GET_LIGHT_DEVICES = list({ [41] = "light" }) .. list({ [42] = "light" })
lists.GET_BLIND_DEVICES = list({ [43] = "Blind" }) .. list({ [52] = "Blind" })
lists.GET_COMFORT_DEVICES = list({ [4294966306] = "SPECIAL_COMFORT_WEATHER" }) .. list({ [44] = "Thermostat" })
lists.GET_COMFORT_DEVICES = lists.GET_COMFORT_DEVICES .. list({ [48] = "UIButton" }) .. list({ [49] = "UIButton" })
lists.GET_SECURITY_DEVICES = list({ [45] = "Security" }) .. list({ [4294966302] = "SPECIAL_SECURITY_CONTACTS" })
lists.GET_CONTACTRELAY_DEVICES = list({ [46] = "ContactRelay" }) .. list({ [47] = "ContactRelay" })
local setups = {
  [43] = "<blind_setup><has_level>True</has_level><can_stop>True</can_stop></blind_setup>",
  [52] = "<blind_setup><has_level>False</has_level><can_stop>False</can_stop></blind_setup>",
  [44] = "<thermostat_setup><hvac_modes>Off,Heat,Cool</hvac_modes><fan_modes/><hold_modes>Off,2 Hours</hold_modes>"
    .. "<can_heat>True</can_heat><can_cool>True</can_cool><has_temperature>True</has_temperature>"
    .. "<can_preset>True</can_preset></thermostat_setup>",
}
local thermostat = "<thermostat_state><scale>FAHRENHEIT</scale><current_temperature_f>71</current_temperature_f>"
  .. "<setpoint_heat_f>68</setpoint_heat_f><setpoint_cool_f>75</setpoint_cool_f><hvac_mode>Heat</hvac_mode>"
  .. "<hold_mode>Off</hold_mode><preset>Away</preset>"
  .. "</thermostat_state>"
local buttonState = "On"
local broken
local screens = "<screens>"
  .. '<screen roomid="0"><id>1</id><name>Whole House</name><buttons>'
  .. "<button><id>102</id><name>Lights Off</name><title>button2</title></button>"
  .. "<button><id>101</id><name>All Off</name><title>button1</title></button></buttons></screen></screens>"
function C4:GetProjectItems()
  local function place(id, name, kind, inside)
    return ("<item><id>%d</id><name>%s</name><type>%d</type><itemdata><name>x</name></itemdata><subitems>%s</subitems></item>"):format(
      id,
      name,
      kind,
      inside or ""
    )
  end
  local main = place(5, "Main", 4, place(10, "Study", 8) .. place(11, "Den", 8) .. place(12, "Closet", 8))
  return place(1, "Project", 1, place(2, "Home", 2, place(3, "House", 3, main .. place(6, "Attic", 4))))
end
function SendUIRequest(device, command, params)
  if command == broken then
    error("no answer")
  end
  if command == "IS_ROOM_HIDDEN_V2" then
    return "<room_hidden>" .. (device == 12 and 1 or 0) .. "</room_hidden>"
  elseif command == "GetState" then
    return "<state><icon_description>" .. (device == 48 and buttonState or "") .. "</icon_description></state>"
  elseif command == "GET_ROOM_SCREENS" then
    return params.ROOM_ID == 10 and screens or "<screens/>"
  elseif command == "GET_PRESETS" then
    return "<presets><preset><name>Home</name></preset><preset><name>Away</name></preset></presets>"
  end
  if command == "GET_SETUP" then
    return setups[device]
  elseif command == "GET_STATE" then
    return device == 44 and thermostat
  end
  return lists[command]
end
local variables = { [1000] = "0", [1011] = "30", [1018] = "0" }
local states = {
  [41] = { [1000] = "1", [1001] = "40" },
  [42] = { [1000] = "0" },
  [43] = { [1001] = "0", [1003] = "0", [1004] = "28", [1005] = "28", [1008] = "0", [1009] = "0" },
  [46] = { [1000] = "0" },
  [47] = { [1000] = "locked" },
}
function C4:GetVariable(device, id)
  return (states[device] or variables)[id]
end
local commands, controlled, sentShows = {}, nil, 0

-- Everything that goes between the drivers of one project, and the room's commands.
function C4:SendToDevice(device, command, params)
  if device == LINK or device == HOST then
    sentShows = sentShows + (command == "ExtendRemoteShow" and 1 or 0)
    if EC[command] then
      EC[command](params)
    end
  elseif device == 10 or device == 11 then
    controlled = device
    commands[#commands + 1] = command .. (params.deviceid and " " .. params.deviceid or "")
  else
    local text = device .. ":" .. command
    for _, name in ipairs({ "ID", "FAHRENHEIT", "MODE", "NAME", "ROOM_ID", "ROOM_ID_LIST", "PERCENT" }) do
      text = text .. (params[name] and " " .. params[name] or "")
    end
    if params.CELSIUS then
      text = text .. " CELSIUS " .. params.CELSIUS
    end
    commands[#commands + 1] = text
  end
end
local function took()
  local result = table.concat(commands, ",")
  commands = {}
  return result
end

-- The remote itself: it answers each message unless it is asleep, and its keys name the menu it shows.
local packets, asleep, showing, rests = {}, false, "0000", {}
local settings =
  { ["c4.zr.wom"] = "01", ["c4.zr.ls"] = "00", ["c4.zr.tc"] = "bb", ["c4.zr.bt"] = "00", ["c4.zr.bl"] = "64" }
function C4:SendZigbeePacket(packet, profile, cluster, group, from, to)
  if profile == 0xC25D then
    assert(cluster == 1 and group == 0 and from == 196 and to == 196)
    rests[#rests + 1] = { packet:byte(1, -1) }
    return OnZigbeePacketIn(packet)
  end
  assert(profile == 0xC25C and cluster == 1 and packet:sub(-2) == "\r\n" and #packet <= 62, packet)
  packets[#packets + 1] = packet:sub(1, -3)
  local id = packet:match("^0[sig](%x%x%x%x)")
  if id and not asleep then
    local get, setting, value = packet:match("^0([sg])%x+ (c4%.zr%.%l+) ?(%x*)\r\n$")
    if get == "g" then
      return OnZigbeePacketIn("0r" .. id .. " 000 " .. setting .. " " .. settings[setting] .. "\r\n")
    elseif settings[setting] then
      settings[setting] = value
    end
    showing = packet:match("c4%.ln%.sl (%x+)") or packet:find("c4.ln.le", 1, true) and "0000" or showing
    OnZigbeePacketIn("0r" .. id .. " 000\r\n")
  end
end
local function screen()
  local result = packets
  packets = {}
  return table.concat(result, "\n")
end
local function press(code, action)
  OnZigbeePacketIn(("0t0001 sa c4.zr.b%s %s %s 0000 00000000\r\n"):format(action or "b", code, showing))
end
local function tap(code)
  press(code)
  press(code, "e")
end
local function shows(text, plain)
  local seen = screen()
  assert(seen:find(text, 1, plain ~= false), text .. " not in:\n" .. seen)
  return seen
end

local starts = {}
require("extend.foundation").install = function(driver)
  starts[#starts + 1] = driver
end
dofile("../drivers/remote_link/driver.lua")
starts[1].start()
assert(Properties["Driver Status"] == "Add it in the other project")

-- The catalog lists the remote, and its key and kind survive the trip.
local channels = Remote.discover({})
local key, channel = next(channels)
assert(key == "remote:Extend.RemoteLink.c4z/70" and channel.kind == "remote" and Catalog.kindOf(key) == "remote")
assert(Catalog.key({ key, "Studio", "Handheld", false, false, "remote" }) == key)
assert(Catalog.packageFor("remote") == "Extend.Remote.c4z")

-- Pressed before the other project is connected.
screen()
tap("01")
shows('"" "Not connected"')
clock.run(5000)
screen()

local remote = require("c4.remote").new()
local receive
local server = Catalog.server(
  function()
    return Remote.discover({})
  end,
  "root",
  function(frame)
    if receive and frame:match("^remote ") then
      assert(receive(frame), frame)
    end
  end
)
assert(server.receive("browse root -\n"))
remote.start()
receive = remote.connectPorts("r1", function(frame)
  assert(server.receive(frame), frame)
end)
assert(server.receive("open r1 " .. key .. "\n"))
assert(Properties["Driver Status"] == "Connected")
shows('c4.ln.ri "Study" ""')

-- Watch opens at once from the copy, and the pick selects the source.
press("01")
local number = shows('0000 "\129Watch"'):match("c4%.ln%.sl (%x+) 0001")
OnZigbeePacketIn("0i00aa sa c4.ln.gi " .. number .. " 0000 000f 00\r\n")
shows('0r00aa 000 "\1Apple TV"')
OnZigbeePacketIn("0t0002 sa c4.ln.is " .. number .. " 0000 0001\r\n")
shows("c4.ln.le")
assert(took() == "SELECT_VIDEO_DEVICE 21")
variables[1000] = "21"
OnWatchedVariableChanged(10, 1000, "21")
shows('c4.ln.ri "Study" "Apple TV"')

-- Listen leaves out what the remote can't open, and comes in parts that fit.
press("03")
number = shows('"\129Listen"'):match("c4%.ln%.sl (%x+) 000c")
OnZigbeePacketIn("0i00ab sa c4.ln.gi " .. number .. " 0000 000c 00\r\n")
local first = select(2, screen():gsub('"[\1\130]', ""))
assert(first >= 1 and first < 12)
-- The SR-250 wants the count first and plain names.
local function joins(model)
  OnZigbeePacketIn("\1@\2Bc4:control4_sr" .. model .. ":C4-SR" .. model:upper() .. "\5\0B\6" .. "2.2.50\1")
end
joins("250b")
assert(Properties["Remote Model"] == "SR-250")
OnZigbeePacketIn("0t0003 sa c4.zr.bb 03 0000 0000\r\n")
local drawn = shows('0000 "Listen"')
assert(select(2, drawn:gsub("c4%.ln%.ci ", "")) == 11 and drawn:find("c4.ln.ci 0a c0b08cb0c000", 1, true))
number = drawn:match("c4%.ln%.sl (%x+) 000c")
OnZigbeePacketIn("0i00ac sa c4.ln.gi " .. number .. " 0000 0001 00\r\n")
shows('0r00ac 000 0001 "Caf Radio"')
assert(Properties["Remote Model"] == "SR-250")
OnZigbeePacketIn("0t0004 sa c4.ln.is " .. number .. " 0000 0001\r\n")
assert(took() == "SELECT_AUDIO_DEVICE 22")

-- An SR-260 that has just started leaves out the last number too, and its List button is still List.
screen()
joins("260")
OnZigbeeOnlineStatusChanged("ONLINE")
screen()
OnZigbeePacketIn("0t0004 sa c4.zr.bb 04 0000 0000\r\n")
assert(shows('"\129Study"'):match("^0i%x+ c4.ln.sl.*c4.zr.tm"), "the menu goes out before the clock")
assert(Properties["Remote Model"] == "SR-260")
OnZigbeePacketIn("0t0005 sa c4.ln.lb " .. showing .. " 0001\r\n")
screen()

-- A second menu key can come while the remote still reads the first menu. It reads all of that one before it
-- answers, so the first keeps its entries, and a pick from it doesn't close the second.
asleep = true
OnZigbeePacketIn("0t0010 sa c4.zr.bb 01 0000 0000 00000000\r\n")
local before = #packets
local first = packets[before]:match("c4%.ln%.sl (%x+)")
OnZigbeePacketIn("0t0011 sa c4.zr.bb 04 0000 0000 00000000\r\n")
OnZigbeePacketIn("0t0012 sa c4.ln.is " .. first .. " 0000 0001\r\n")
OnZigbeePacketIn("0i0013 c4.ln.gi " .. first .. " 0000 0005 00\r\n")
assert(#packets == before + 1 and packets[#packets]:find('^0r0013 000 "\1Apple TV'), packets[#packets])
asleep = false
OnZigbeePacketIn("0r" .. packets[before]:sub(3, 6) .. " 000\r\n")
assert(showing ~= first and showing ~= "0000" and shows('"\129Study"'))
OnZigbeePacketIn("0t0014 sa c4.ln.lb " .. showing .. " 0001\r\n")
screen()

-- Helpers for the menus: open an entry by its text, and expect a page.
local function choose(number, index)
  OnZigbeePacketIn(("0t0005 sa c4.ln.is %s %04x 0001\r\n"):format(number, index))
end
local function page(title)
  return shows('"\129' .. title .. '"'):match(".*c4%.ln%.sl (%x+)")
end
local MARKS =
  { ["\1"] = "", ["\2"] = " (label)", ["\130"] = "", ["\3"] = " (current)", ["\10"] = ": On", ["\11"] = ": Off" }
MARKS["\22"], MARKS["\23"], MARKS["\24"], MARKS["\25"] = ": Unlocked", ": Locked", ": Open", ": Closed"
local function read(number)
  local texts, count = {}, 0
  repeat
    screen()
    OnZigbeePacketIn(("0i00ad sa c4.ln.gi %s %04x 000f 00\r\n"):format(number, #texts))
    count = #texts
    for mark, text in screen():gmatch('"([%c\130])(.-)"') do
      texts[#texts + 1] = text .. assert(MARKS[mark], mark:byte())
    end
  until #texts == count
  return table.concat(texts, "|")
end
local function back(number)
  OnZigbeePacketIn("0t0006 sa c4.ln.lb " .. number .. " 0001\r\n")
end

-- List and Control4 open the room's menu, with only what the room has. Back returns to the entry that was chosen,
-- and closes the first menu.
press("04")
number = page("Study")
assert(read(number) == "Study|Custom Buttons|Lighting|Shades|Comfort|Security|Settings", read(number))
press("02")
number = page("Study")
choose(number, 1)
number = page("Custom Buttons")
assert(read(number) == "Whole House")
back(number)
number = shows('0007 0001 "\129Study"'):match(".*c4%.ln%.sl (%x+)")
press("0f", "e")
back(number)
shows("c4.ln.le")
assert(took() == "", "the back arrow's release isn't sent to the room")

-- A custom button is pressed and released. They are in the order of their places.
press("04")
choose(page("Study"), 1)
choose(page("Custom Buttons"), 0)
number = page("Whole House")
assert(read(number) == "All Off|Lights Off")
choose(number, 1)
assert(took() == "3:PRESS_BUTTON 102,3:RELEASE_BUTTON 102")
back(page("Whole House"))
back(page("Custom Buttons"))

-- Lights show their state, which follows the light while the page is open. Choosing one switches it.
choose(page("Study"), 2)
number = page("Lighting")
assert(read(number) == "Lamp: On|Porch: Off", read(number))
choose(number, 1)
assert(took() == "42:CLICK_TOGGLE_BUTTON")
clock.run(400)
-- A number dims the highlighted light, and only that.
number = page("Lighting")
local function numbered(code, menu, index)
  for _, action in ipairs({ "b", "h", "e" }) do
    OnZigbeePacketIn(("0t0009 sa c4.zr.b%s %s %s %s 00000000\r\n"):format(action, code, menu, index))
  end
  return took()
end
assert(numbered("2a", number, "0001") == "42:SET_BRIGHTNESS_TARGET 50")
assert(numbered("26", number, "0000") == "41:SET_BRIGHTNESS_TARGET 10")
assert(numbered("2e", number, "0000") == "41:SET_BRIGHTNESS_TARGET 90")
assert(numbered("30", number, "0001") == "42:CLICK_TOGGLE_BUTTON")
assert(numbered("2a", number, "0007") == "", "no such light")
assert(numbered("2a", "0001", "0000") == "", "a menu that has been replaced")
states[42][1000] = "1"
OnWatchedVariableChanged(42, 1000, "1")
clock.run(400)
assert(not shows("c4.ln.si " .. number .. ' 0001 "\10Porch"'):find("c4.ln.sl", 1, true))
assert(read(number) == "Lamp: On|Porch: On")
clock.run(400)
assert(not screen():find("c4.ln.sl", 1, true), "an unchanged page isn't sent again")

-- An SR-250 has symbols, and gets only the entry that changed.
back(number)
back(page("Study"))
joins("250")
local function key250(code)
  OnZigbeePacketIn(("0t0003 sa c4.zr.bb %s %s 0000\r\n"):format(code, showing))
end
key250("00")
number = shows('0007 0000 "Study"'):match(".*c4%.ln%.sl (%x+)")
OnZigbeePacketIn("0i00ae sa c4.ln.gi " .. number .. " 0000 0001 00\r\n")
shows('000 0001 "\\cChange Rooms"')
choose(number, 2)
number = shows('0002 0000 "\\<Lighting"'):match(".*c4%.ln%.sl (%x+)")
OnZigbeePacketIn("0i00af sa c4.ln.gi " .. number .. " 0000 0002 00\r\n")
shows('000 0002 "\\1Lamp" "\\1Porch"')
states[41][1000] = "0"
OnWatchedVariableChanged(41, 1000, "0")
clock.run(400)
assert(not shows("c4.ln.si " .. number .. ' 0000 "\\2Lamp"'):find("c4.ln.sl", 1, true))
back(number)
number = shows('0007 0002 "Study"'):match(".*c4%.ln%.sl (%x+)")
-- It has its own Config page, and says when that is closed.
choose(number, 6)
choose(shows('"\\<Settings"'):match(".*c4%.ln%.sl (%x+)"), 1)
shows('c4.ln.sc 0e 0 0 0 ""')
OnZigbeePacketIn("0t0008 sa c4.ln.cbb 0e 12\r\n")
number = shows('0003 0001 "\\<Settings"'):match(".*c4%.ln%.sl (%x+)")
back(number)
back(shows('0006 "Study"'):match(".*c4%.ln%.sl (%x+)"))
joins("260")
screen()

-- A page key moves the selection in the menu and isn't sent to the room.
press("03")
page("Listen")
press("0a")
shows('0005 "\129Listen"')
assert(took() == "")

-- Letting go of the select key isn't another choice, though it names the menu that opened meanwhile.
press("04")
choose(page("Study"), 2)
number = page("Lighting")
OnZigbeePacketIn("0t0007 sa c4.ln.ise " .. number .. " 0001 0001\r\n")
assert(took() == "")
assert(not screen():find("c4.ln.sl", 1, true))
-- Past the end a page key selects the last entry, also when the menu grows after that.
do
  local before = lists.GET_LIGHT_DEVICES
  press("0a")
  shows('0002 0001 "\129Lighting"')
  lists.GET_LIGHT_DEVICES = before .. list({ [24] = "light" })
  OnWatchedVariableChanged(42, 1000, states[42][1000])
  clock.run(400)
  shows('0003 0001 "\129Lighting"')
  lists.GET_LIGHT_DEVICES = before
end

-- The remote's side has every menu that shows no state, and no page that does.
do
  local names = {}
  for _, menu in ipairs(require("c4.remote_pages").kept(tointeger(C4:RoomGetId()))) do
    names[#names + 1] = menu.menu
  end
  names = " " .. table.concat(names, " ") .. " "
  for name in ("LIST WATCH LISTEN ROOMS floor/5 BUTTONS buttons/1 SHADES SECURITY SETTINGS ABOUT"):gmatch("%S+") do
    assert(names:find(" " .. name .. " ", 1, true), name .. " not in" .. names)
  end
  for _, name in ipairs({ "LIGHTS", "COMFORT", "DOORS", "SHARE", "music/" }) do
    assert(not names:find(name, 1, true), name)
  end
end

-- Share. A room that joins leaves the list of rooms to add, and each choice returns to the entry it came from.
do
  local function plays(id, queue)
    states[id] = { [1000] = queue and "100002" or "0", [1031] = queue and "<queueid>" .. queue .. "</queueid>" or "" }
    OnWatchedVariableChanged(id, 1031, states[id][1031])
    clock.run(400)
  end
  states[11], states[12] = { [1000] = "0" }, { [1000] = "0" }
  local before = lists.GET_LISTEN_DEVICES
  lists.GET_LISTEN_DEVICES = before:gsub("<id>23</id>", "<id>100002</id>")
  plays(10, 7)
  press("03")
  choose(page("Listen"), 1)
  number = page("Share")
  assert(read(number) == "Study")
  choose(number, 0)
  number = page("Study")
  assert(read(number) == "Add Room|Remove Room|Mute|Off")
  choose(number, 0)
  number = page("Add Room")
  assert(read(number) == "Den", read(number))
  choose(number, 0)
  assert(took() == "100002:ADD_ROOMS_TO_SESSION 10 11")
  plays(11, 7)
  choose(page("Study"), 1)
  number = page("Remove Room")
  assert(read(number) == "Study|Den")
  choose(number, 1)
  assert(took() == "DESELECT_AUDIO_PATH" and controlled == 11)
  plays(11, 8)
  local drawnAgain = shows('0001 "\129Study"')
  back(drawnAgain:match(".*c4%.ln%.sl (%x+)"))
  assert(read(page("Share")) == "Study|Den", "another queue is another session")
  choose(showing, 1)
  page("Den")
  plays(11, nil)
  shows("c4.ln.le")
  -- The room's line still follows its source.
  states[10] = { [1000] = "22" }
  OnWatchedVariableChanged(10, 1000, "22")
  shows('c4.ln.ri "Study" "Caf')
  states[10], states[11], states[12] = nil, nil, nil
  OnWatchedVariableChanged(10, 1000, variables[1000])
  lists.GET_LISTEN_DEVICES = before
  screen()
end

-- Relays: a lock's is open while it is locked, and any other opens and closes.
do
  local before = lists.GET_CONTACTRELAY_DEVICES
  lists.GET_CONTACTRELAY_DEVICES = list({ [50] = "ContactRelay" }) .. list({ [51] = "ContactRelay" })
  states[50], states[51] = { [1000] = "0" }, { [1000] = "0" }
  local function opens(index, title, entries, picked)
    press("04")
    choose(page("Study"), 5)
    choose(page("Security"), 0)
    number = page("Locks & Sensors")
    assert(read(number) == "Back: Locked|Gate: Open", read(number))
    choose(number, index)
    number = page(title)
    assert(read(number) == entries, read(number))
    choose(number, 0)
    local first = took()
    choose(number, 1)
    assert(first .. "," .. took() == picked)
  end
  opens(0, "Back: Locked", "Lock|Unlock", "50:OPEN,50:CLOSE")
  opens(1, "Gate: Open", "Open|Close", "51:OPEN,51:CLOSE")
  lists.GET_CONTACTRELAY_DEVICES = before
  clock.run(400)
  screen()
end

-- Shades
press("04")
choose(page("Study"), 3)
choose(page("Shades"), 0)
assert(shows('0004 0001 "\129Blind"'), "the line with the position can't be selected")
number = showing
assert(read(number) == "Position: 28% (label)|Toggle|Open|Close", read(number))
choose(number, 1)
assert(took() == "43:TOGGLE")
clock.run(400)
number = page("Blind")
assert(numbered("2a", number, "0001") == "" and numbered("30", number, "0001") == "", "numbers do nothing here")
-- While it moves it can only be stopped. The menu is shorter then, and after that the same entry is selected.
local function moves(changes)
  screen()
  for id, value in pairs(changes) do
    states[43][id] = value
    OnWatchedVariableChanged(43, id, value)
  end
  clock.run(400)
end
choose(number, 2)
assert(took() == "43:UP")
moves({ [1005] = "100", [1008] = "1" })
number = shows('0002 0001 "\129Blind"'):match(".*c4%.ln%.sl (%x+)")
assert(read(number) == "Position: ->100% (label)|Stop", read(number))
moves({ [1003] = "1", [1004] = "100", [1008] = "0" })
number = shows('0003 0002 "\129Blind"'):match(".*c4%.ln%.sl (%x+)")
assert(read(number) == "Position: 100% (label)|Toggle|Close", read(number))
choose(number, 2)
assert(took() == "43:DOWN")
moves({ [1003] = "0", [1005] = "0", [1009] = "1" })
number = page("Blind")
assert(read(number) == "Position: ->0% (label)|Stop", read(number))
choose(number, 1)
assert(took() == "43:STOP")
moves({ [1001] = "1", [1004] = "0", [1009] = "0" })
number = page("Blind")
assert(read(number) == "Position: 0% (label)|Toggle|Open", read(number))
-- One that can't stop keeps what it can do.
setups[43] = setups[43]:gsub("<can_stop>True", "<can_stop>False")
moves({ [1005] = "100", [1008] = "1" })
assert(read(number) == "Position: ->100% (label)|Toggle|Open", read(number))
moves({ [1005] = "0", [1008] = "0" })
choose(number, 0)
clock.run(400)
assert(took() == "")
back(page("Blind"))
-- An SR-250 can't draw the note in front of the song that plays.
do
  local Models = require("c4.remote_models")
  local entry = { 1, "\226\153\171 Song" }
  assert(Models.entry(Models["SR-250"], entry) == '"Song"')
  assert(Models.entry(Models["SR-260"], entry) == '"\1\226\153\171 Song"')
end
-- One without levels doesn't tell where it is.
choose(page("Shades"), 1)
number = page("Awning")
assert(read(number) == "Toggle|Open|Close", read(number))
choose(showing, 0)
choose(showing, 1)
choose(showing, 2)
assert(took() == "52:TOGGLE,52:UP,52:DOWN")

-- A thermostat has the lines that it says it can do in its mode.
press("04")
choose(page("Study"), 4)
number = page("Comfort")
assert(read(number) == "Hall|Fireplace: On|Good Night", read(number))
choose(number, 1)
assert(took() == "48:SELECT")
buttonState = "Off"
OnSystemEvent('<c4soap name="OnDataToUI"><param name="iddevice" type="number">48</param></c4soap>')
clock.run(400)
number = page("Comfort")
assert(read(number) == "Hall|Fireplace: Off|Good Night")
choose(number, 0)
number = page("Hall")
assert(read(number) == "Current Temp: 71|Heat Setpoint: 68|Mode: Heat|Hold: Off|Preset: Away", read(number))
choose(number, 1)
number = page("Heat Setpoint")
assert(read(number) == "Heat Setpoint: 68|Raise Setpoint +1|Lower Setpoint -1")
choose(number, 1)
assert(took() == "44:SET_SETPOINT_HEAT 69")
-- It has not reported that yet. The menu shows what was asked, and the next press counts from there.
clock.run(400)
number = page("Heat Setpoint")
assert(read(number) == "Heat Setpoint: 69|Raise Setpoint +1|Lower Setpoint -1", read(number))
choose(number, 1)
choose(number, 1)
assert(took() == "44:SET_SETPOINT_HEAT 70,44:SET_SETPOINT_HEAT 71", "every press counts")
choose(number, 2)
assert(took() == "44:SET_SETPOINT_HEAT 70")
-- One that never reports it is shown as it says it is.
clock.run(16000)
number = page("Heat Setpoint")
assert(read(number) == "Heat Setpoint: 68|Raise Setpoint +1|Lower Setpoint -1", read(number))
choose(number, 1)
assert(took() == "44:SET_SETPOINT_HEAT 69")
-- Once it reports the new one, the thermostat's own setpoint counts again.
do
  local state = thermostat
  thermostat = state:gsub("<setpoint_heat_f>68<", "<setpoint_heat_f>69<")
  clock.run(400)
  thermostat = state
  choose(page("Heat Setpoint"), 2)
  assert(took() == "44:SET_SETPOINT_HEAT 67")
  clock.run(16000)
  number = page("Heat Setpoint")
end
-- The thermostat's own limits, steps and scale.
do
  local setup, state = setups[44], thermostat
  setups[44] = setup:gsub("</thermostat_setup>", "<setpoint_heat_max_f>68</setpoint_heat_max_f>%0")
  choose(number, 1)
  assert(took() == "44:SET_SETPOINT_HEAT 68", "not above its highest")
  setups[44] = setup:gsub("</thermostat_setup>", "<setpoint_heat_resolution_c>0.5</setpoint_heat_resolution_c>%0")
  thermostat =
    state:gsub("FAHRENHEIT", "CELSIUS"):gsub("</thermostat_state>", "<setpoint_heat_c>20</setpoint_heat_c>%0")
  clock.run(400)
  number = page("Heat Setpoint")
  assert(read(number) == "Heat Setpoint: 20|Raise Setpoint +0.5|Lower Setpoint -0.5", read(number))
  choose(number, 2)
  assert(took() == "44:SET_SETPOINT_HEAT CELSIUS 19.5")
  setups[44], thermostat = setup, state
end
clock.run(400)
back(page("Heat Setpoint"))
choose(page("Hall"), 2)
number = page("Mode: Heat")
assert(read(number) == "Off|Heat (current)|Cool")
choose(number, 2)
assert(took() == "44:SET_MODE_HVAC Cool")
clock.run(400)
back(page("Mode: Heat"))
choose(page("Hall"), 4)
number = page("Preset: Away")
assert(read(number) == "Home|Away (current)")
choose(number, 0)
assert(took() == "44:SET_PRESET Home")
clock.run(400)
back(page("Preset: Away"))
back(page("Hall"))
page("Comfort")

-- Settings has what the remote knows about itself, and opens its own page.
press("04")
choose(page("Study"), 6)
number = page("Settings")
assert(read(number) == "Help|Config|About")
choose(number, 2)
number = page("About")
local about = read(number)
assert(about:find("Firmware version:|  2.2.50|MAC address:|  000fff0000000001", 1, true), about)
-- A line of text does nothing.
choose(number, 0)
clock.run(400)
number = page("About")
assert(read(number) == about, read(number))
back(number)
choose(page("Settings"), 0)
choose(page("Help"), 0)
number = page("Button Programming")
assert(read(number) == "Empty")
choose(number, 0)
back(page("Button Programming"))
back(page("Help"))
back(page("Settings"))

-- Control4's own remote doesn't show the alarm. The remote closed a page by itself: its next key names no menu, and
-- the room's lines return.
press("04")
choose(page("Study"), 5)
number = page("Security")
assert(read(number) == "Locks & Sensors")
showing = "0000"
variables[1000] = "22"
OnWatchedVariableChanged(10, 1000, "22")
assert(not screen():find("c4.ln.ri", 1, true))
tap("26")
assert(took() == "NUMBER_1")
shows('c4.ln.ri "Study"')
variables[1000] = "21"
OnWatchedVariableChanged(10, 1000, "21")
press("04")
choose(page("Study"), 5)

-- A lock opens its own page first, so one press never unlocks a door.
choose(page("Security"), 0)
number = page("Locks & Sensors")
assert(read(number) == "Door: Open|Front: Locked")
choose(number, 0)
clock.run(400)
assert(took() == "", "a contact has nothing to do")
choose(page("Locks & Sensors"), 1)
number = page("Front: Locked")
assert(read(number) == "Lock|Unlock")
choose(number, 1)
assert(took() == "47:UNLOCK")

-- The other project can't reach a device, an arm type or a room that the room's menus don't offer.
local function sends(event)
  EC.ExtendRemoteEvent({
    DEVICE = tostring(LINK),
    TAG = "r1",
    DATA = C4:Base64Encode(require("JSON"):encode(event)),
  })
end
clock.run(400)
screen()
for name, id in pairs({
  ["door/99"] = "UNLOCK",
  ["thermostat/47"] = "now",
  ["buttons/9"] = 9,
  ["music/47"] = 1,
  ["music/47/1"] = 1,
  ["alarm/45"] = "disarm",
  ["door"] = "UNLOCK",
  ["floor/5"] = 12,
}) do
  if name ~= "floor/5" then
    sends({ open = name })
  end
  sends({ menu = name, pick = id })
  assert(took() == "", name)
end
tap("1d")
assert(took() == "PLAY,END_PLAY" and controlled == 10)
screen()

-- After a refresh, a page that has begun to show a state isn't the one from before.
do
  local before = lists.GET_COMFORT_DEVICES
  for _, comfort in ipairs({ { 44, "Thermostat", "Hall" }, { 48, "UIButton", "Fireplace: " .. buttonState } }) do
    lists.GET_COMFORT_DEVICES = list({ [comfort[1]] = comfort[2] })
    OnSystemEvent('<c4soap async="1" name="OnPIP" result="0"/>')
    clock.run(5000)
    screen()
    press("04")
    choose(page("Study"), 4)
    number = page("Comfort")
    assert(read(number) == comfort[3], read(number))
  end
  lists.GET_COMFORT_DEVICES = before
  OnSystemEvent('<c4soap async="1" name="OnPIP" result="0"/>')
  clock.run(5000)
  screen()
end

-- Another room, until it is chosen again. A hidden room and a floor without rooms are left out.
local function toRoom(from, index)
  press("04")
  choose(page(from), 0)
  number = page("Change Rooms")
  assert(read(number) == "Main")
  choose(number, 0)
  number = page("Main")
  assert(read(number) == (from == "Study" and "Study (current)|Den" or "Study|Den (current)"), read(number))
  choose(number, index)
end
-- "Empty" can be chosen, and its page still shows what comes later.
do
  local lights = lists.GET_LIGHT_DEVICES
  press("04")
  choose(page("Study"), 2)
  number = page("Lighting")
  lists.GET_LIGHT_DEVICES = "<sources/>"
  OnWatchedVariableChanged(41, 1000, "0")
  clock.run(400)
  number = page("Lighting")
  assert(read(number) == "Empty")
  choose(number, 0)
  number = page("Lighting")
  lists.GET_LIGHT_DEVICES = lights
  OnWatchedVariableChanged(41, 1000, "0")
  clock.run(400)
  assert(read(page("Lighting")):match("^Lamp: O%a+|Porch: O%a+$"))
  -- A room that can't be asked has an empty menu, and the log says why.
  local logged, log = nil, require("lib.logging")
  local warn = log.warn
  log.warn = function(_, text, ...)
    logged = text:format(...)
  end
  broken = "GET_LIGHT_DEVICES"
  OnWatchedVariableChanged(41, 1000, "0")
  clock.run(400)
  broken, log.warn = nil, warn
  assert(read(page("Lighting")) == "Empty" and logged:find("Study could not be asked for GET_LIGHT_DEVICES", 1, true))
  press("04")
  back(page("Study"))
  screen()
end

-- On the first line of List the right arrow goes to the next room and the left one to the room before, past the
-- hidden one and around the end. Select opens the floors.
do
  local function arrow(number, left)
    OnZigbeePacketIn(("0t0015 sa c4.ln.%s %s 0000%s\r\n"):format(left and "lb" or "is", number, left and "" or " 0000"))
  end
  press("04")
  number = shows('c4.ln.sl 0001 0007 0001 "\129Study"'):match(".*c4%.ln%.sl (%x+)")
  for _, turn in ipairs({ { false, "Den" }, { false, "Study" }, { true, "Den" }, { true, "Study" } }) do
    arrow(number, turn[1])
    local seen = shows('0000 "\129' .. turn[2] .. '"')
    assert(seen:find("c4.ln.sl 0001 ", 1, true), "the remote draws its arrows in this menu only")
    assert(seen:find('c4.ln.dm 5a "Loading Room..."', 1, true) and seen:find('c4.ln.ri "' .. turn[2], 1, true), seen)
    number = seen:match(".*c4%.ln%.sl (%x+)")
    assert(read(number):match("^" .. turn[2] .. "|"))
  end
  -- The right arrow opens any other entry, and Back on one closes the menu.
  OnZigbeePacketIn(("0t0016 sa c4.ln.is %s 0001 0000\r\n"):format(number))
  back(page("Custom Buttons"))
  back(page("Study"))
  shows("c4.ln.le")
end

-- An SR-260's Config: the remote says what each setting is, and gets the choice. Back returns to the setting.
do
  local function config(index)
    press("04")
    choose(page("Study"), 6)
    choose(page("Settings"), 1)
    number = page("Config")
    assert(
      read(number):match("^Display Brightness|Keypad Brightness|.*|Battery Level|Recharge Station|Factory Defaults$"),
      read(number)
    )
    choose(number, index)
  end
  for _, setting in ipairs({
    { 2, "Motion Detect", "Off|Low|Medium|High (current)", 1, "c4.zr.wom 03", "Off|Low (current)|Medium|High" },
    { 3, "Light Sensor", "On|Off (current)", 0, "c4.zr.ls 01", "On (current)|Off" },
    { 6, "Recharge Station", "No (current)|Yes", 1, "c4.zr.bt 01", "No|Yes (current)" },
  }) do
    config(setting[1])
    number = page(setting[2])
    assert(read(number) == setting[3], read(number))
    choose(number, setting[4])
    number = shows(setting[5]):match(".*c4%.ln%.sl (%x+)")
    assert(read(number) == setting[6], read(number))
    back(number)
    shows(("%04x"):format(setting[1]) .. ' "\129Config"')
  end
  -- The last of two quick choices is the one that is marked.
  config(2)
  number = page("Motion Detect")
  asleep = true
  choose(number, 1)
  choose(number, 2)
  asleep = false
  OnZigbeePacketIn("0r" .. packets[#packets]:match("^0s(%x+) c4%.zr%.wom 03$") .. " 000\r\n")
  number = shows("c4.zr.wom 02"):match(".*c4%.ln%.sl (%x+)")
  assert(read(number) == "Off|Low|Medium (current)|High", read(number))
  back(number)
  config(4)
  choose(page("Text Color"), 5)
  number = page("Grey")
  assert(read(number) == "Shadow|Manatee|White (current)", read(number))
  choose(number, 0)
  shows("c4.zr.tc 6d")
  assert(read(showing) == "Shadow (current)|Manatee|White")
  back(showing)
  back(page("Text Color"))
  -- The brightness has a bar, which the remote says is closed. The battery has a picture.
  choose(page("Config"), 1)
  shows('c4.ln.slc 04 01 "Keypad Brightness"')
  OnZigbeePacketIn("0t0017 sa c4.ln.cc 04 20\r\n")
  assert(not screen():find("c4.ln.sl ", 1, true))
  OnZigbeePacketIn("0t0018 sa c4.ln.cs 04 32\r\n")
  shows('0008 0001 "\129Config"')
  choose(showing, 5)
  shows('c4.ln.sc 64 00 64 64 "Battery Level"')
  assert(took() == "")
  OnZigbeePacketIn("0t0019 sa c4.zr.mot\r\n")
  shows('c4.ln.ri "Study"')
  -- Factory Defaults asks first, and both answers lead back to it. The remote then starts again, with no menu.
  for answer = 0, 1 do
    config(7)
    number = page("Factory Defaults")
    assert(read(number) == "Cancel|Ok", read(number))
    choose(number, answer)
    local seen = shows('0008 0007 "\129Config"')
    assert((seen:match("0i%x+ c4%.zr%.frs") ~= nil) == (answer == 1), seen)
  end
  OnZigbeePacketIn("\28@\16\193\10\7\0B\26c4:control4_sr260:C4-SR260\0")
  OnZigbeeOnlineStatusChanged("ONLINE")
  shows('c4.ln.ri "Study"')
  -- The remote sends its charge by itself too. Both projects show it.
  assert(Properties["Battery Level"] == "100%")
  OnZigbeePacketIn("0t001a sa c4.zr.bl 3d \r\n")
  assert(Properties["Battery Level"] == "61%" and require("lib.values"):getValue("BATTERY_LEVEL").value == 61)
  screen()
end

toRoom("Study", 1)
number = page("Den")
tap("1d")
assert(took() == "PLAY,END_PLAY" and controlled == 11)
toRoom("Den", 0)
number = page("Study")
back(number)
screen()

-- Keys, as Control4's remote sends them.
tap("1d")
assert(took() == "PLAY,END_PLAY")
tap("15")
assert(took() == "MUTE_TOGGLE")
press("0d")
press("0d", "h")
press("0d", "h")
press("0d", "e")
assert(took() == "UP,START_UP,STOP_UP")
press("0d")
press("0d", "h")
clock.run(2000)
assert(took() == "UP,START_UP,STOP_UP", "a lost release ends the hold")
press("0d", "e")
assert(took() == "", "a release after that isn't a tap")
press("0c")
press("0c", "h")
press("0c", "h")
press("0c", "e")
assert(took() == "PULSE_VOL_UP,START_VOL_UP_LIMITED,START_VOL_UP_LIMITED,STOP_VOL_UP")
screen()
variables[1011] = "31"
OnWatchedVariableChanged(10, 1011, "31")
shows('c4.ln.sc 0a 0 64 1f "Volume"')
-- A volume that something else changes later isn't for the remote.
clock.run(6000)
OnWatchedVariableChanged(10, 1011, "31")
assert(screen() == "")
-- The SR-250 has no volume bar, so its second line shows it for a moment.
joins("250")
OnZigbeePacketIn("0t0008 sa c4.zr.bb 0d 0000 0000\r\n")
OnWatchedVariableChanged(10, 1011, "31")
shows('"Study" "Volume 31"')
OnZigbeePacketIn("0t0009 sa c4.zr.be 0d 0000 0000\r\n")
assert(not screen():find("Apple TV"))
clock.run(3500)
shows('"Study" "Apple TV"')
took()

-- Refreshing navigators sends the menus again and closes the open one. A source removed before that isn't selected.
lists.GET_WATCH_DEVICES = lists.GET_WATCH_DEVICES:gsub("21", "31")
press("01")
number = shows('"\129Watch"'):match("c4%.ln%.sl (%x+)")
OnZigbeePacketIn("0t000a sa c4.ln.is " .. number .. " 0000 0001\r\n")
assert(took() == "")
lists.GET_WATCH_DEVICES = lists.GET_WATCH_DEVICES:gsub("31", "32")
press("01")
assert(showing ~= "0000")
screen()
OnSystemEvent('<c4soap async="1" name="OnPIP" result="0"/>')
shows("c4.ln.le")
press("01")
number = shows('"\129Watch"'):match("c4%.ln%.sl (%x+)")
OnZigbeePacketIn("0t000b sa c4.ln.is " .. number .. " 0000 0001\r\n")
assert(took() == "SELECT_VIDEO_DEVICE 32")

-- The device moved to another room.
room = 11
tap("1d")
assert(took() == "PLAY,END_PLAY")
shows('c4.ln.ri "Den"')

-- A menu without entries says so.
local sources = lists.GET_WATCH_DEVICES
lists.GET_WATCH_DEVICES = "<sources/>"
OnSystemEvent('<c4soap async="1" name="OnPIP" result="0"/>')
screen()
press("01")
number = page("Watch")
assert(read(number) == "Empty")
choose(number, 0)
assert(took() == "")
back(page("Watch"))
lists.GET_WATCH_DEVICES = sources
OnSystemEvent('<c4soap async="1" name="OnPIP" result="0"/>')
clock.run(5000)
screen()

-- A page that never reached the remote leaves the menu before it on the screen. A choice there closes it.
press("04")
number = page("Den")
asleep = true
choose(number, 0)
clock.run(10000)
asleep = false
screen()
choose(number, 0)
shows("c4.ln.le")
assert(took() == "")

-- A sleeping remote is asked three times and gets its lines when it wakes.
joins("250")
screen()
settings["c4.zr.bl"] = "5e"
asleep = true
variables[1000] = "0"
OnWatchedVariableChanged(11, 1000, "0")
clock.run(10000)
assert(select(2, screen():gsub('c4.ln.ri "Den" ""', "")) == 3)
asleep = false
OnZigbeePacketIn("0t000c sa c4.zr.mot\r\n")
-- An SR-250 is asked for its battery's charge too, and again after a message was lost.
assert(shows('c4.ln.ri "Den" ""'):match("0g%x+ c4%.zr%.bl"))
assert(Properties["Remote Model"] == "SR-250" and Properties["Battery Level"] == "94%")
-- One that has been quiet for a while is asleep, and gets a change when it wakes.
clock.run(31000)
screen()
variables[1000] = "22"
OnWatchedVariableChanged(11, 1000, "22")
assert(screen() == "")
OnZigbeePacketIn("0t000c sa c4.zr.mot\r\n")
shows('c4.ln.ri "Den" "Caf')
variables[1000] = "0"
OnWatchedVariableChanged(11, 1000, "0")
screen()

-- It can wake with an empty screen, so it gets the time and its lines each time, also after a menu was left open.
for _ = 1, 2 do
  OnZigbeePacketIn("0t000c sa c4.zr.mot\r\n")
  local woken = shows('c4.ln.ri "Den"')
  assert(woken:find("c4.zr.tm", 1, true), woken)
end
press("04")
page("Den")
OnZigbeePacketIn("0t000c sa c4.zr.mot\r\n")
shows('c4.ln.ri "Den"')

-- A beep goes out at once. For a remote that is asleep the controller keeps it, and it isn't sent again after that.
OnZigbeePacketIn("0t000c sa c4.zr.mot\r\n")
screen()
remote.beep(5)
shows("c4.zr.fr 01 05")
clock.run(31000)
screen()
asleep = true
remote.beep(255)
clock.run(60000)
do
  local id = packets[#packets]:match("^0i(%x+) c4%.zr%.fr 01 ff$")
  assert(id, "sent at once")
  assert(select(2, screen():gsub("c4.zr.fr", "")) == 1, "and once")
  -- It takes the beep when it looks for messages, and may then sleep on.
  local before = #rests
  asleep = false
  OnZigbeePacketIn("0r" .. id .. " 000\r\n")
  assert(#rests == before + 1)
end
OnZigbeePacketIn("0t000c sa c4.zr.mot\r\n")
assert(not screen():find("c4.zr.fr", 1, true), "not when it wakes later")
clock.run(5000)
screen()

-- It is told to sleep once, after the last message is answered, and also when it doesn't answer.
clock.run(5000)
rests = {}
asleep = true
press("01")
press("01", "e")
local open = packets[#packets]
variables[1000] = "32"
OnWatchedVariableChanged(11, 1000, "32")
assert(#rests == 0, "not while a message waits for its answer")
asleep = false
OnZigbeePacketIn("0r" .. open:sub(3, 6) .. " 000\r\n")
assert(#rests == 1 and #rests[1] == 3 and rests[1][1] == 1 and rests[1][3] == 4)
showing = open:match("c4%.ln%.sl (%x+)")
OnZigbeePacketIn("0t000d sa c4.ln.lb " .. showing .. " 0000\r\n")
assert(rests[#rests][2] == (rests[1][2] + #rests - 1) % 256, "each order has the next number")
rests, asleep = {}, true
variables[1000] = "0"
OnWatchedVariableChanged(11, 1000, "0")
clock.run(10000)
assert(#rests == 1, "after the last try")
asleep = false
OnZigbeePacketIn("0t000e sa c4.zr.mot\r\n")
screen()

-- A page of the other project that is open when the remote falls asleep is closed there, so its changes no longer
-- go out. The key that wakes the remote gets its lines again.
press("04")
choose(page("Den"), 1)
page("Lighting")
clock.run(400)
screen()
asleep = true
states[42][1000] = states[42][1000] == "1" and "0" or "1"
OnWatchedVariableChanged(42, 1000, states[42][1000])
clock.run(10000)
assert(select(2, screen():gsub("c4.ln.si", "")) == 3)
sentShows = 0
states[42][1000] = states[42][1000] == "1" and "0" or "1"
OnWatchedVariableChanged(42, 1000, states[42][1000])
clock.run(10000)
assert(screen() == "" and sentShows == 0, "nothing follows a page that nobody sees")
asleep, showing = false, "0000"
tap("26")
assert(took() == "NUMBER_1")
shows('c4.ln.ri "Den" ""')

-- A long menu takes longer to read than the tries last. A remote that still reads it keeps it.
asleep = true
press("03")
number = packets[#packets]:match("c4%.ln%.sl (%x+)")
for index = 0, 11 do
  OnZigbeePacketIn(("0i00b0 sa c4.ln.gi %s %04x 0001 00\r\n"):format(number, index))
  clock.run(600)
end
assert(not shows("0r00b0 000"):find("c4.ln.le", 1, true))
asleep, showing = false, number
OnZigbeePacketIn("0t0010 sa c4.ln.lb " .. number .. " 0000\r\n")
screen()

-- A key right after the last try wakes the remote. It still gets the line that it missed.
clock.run(5000)
screen()
asleep, showing = true, "0000"
variables[1000] = "22"
OnWatchedVariableChanged(11, 1000, "22")
clock.run(4000)
assert(select(2, screen():gsub('c4.ln.ri "Den" "Caf', "")) == 3)
tap("26")
clock.run(1000)
asleep = false
tap("26")
shows('c4.ln.ri "Den" "Caf')
variables[1000] = "0"
OnWatchedVariableChanged(11, 1000, "0")
took()
screen()

-- Joining again leaves an open menu alone.
press("01")
screen()
OnZigbeeOnlineStatusChanged("ONLINE", "", "")
assert(Properties["Remote Status"] == "Paired" and screen() == "")
-- A remote that has gone to sleep has the status UNKNOWN.
OnZigbeeOnlineStatusChanged("UNKNOWN")
assert(Properties["Remote Status"] == "Paired")
OnZigbeeOnlineStatusChanged("OFFLINE")
assert(Properties["Remote Status"] == "Offline")

-- A choice or Back in a menu from before the driver restarted closes it. The remote waits for an answer.
OnZigbeePacketIn("0t000f sa c4.ln.lb " .. showing .. " 0000\r\n")
assert(showing == "0000")
for _, message in ipairs({ "is 7777 0002", "lb 7777 0000" }) do
  screen()
  showing = "7777"
  OnZigbeePacketIn("0t0010 sa c4.ln." .. message .. "\r\n")
  shows("c4.ln.le")
  assert(showing == "0000" and took() == "")
end

-- The link driver restarted, and later the projects disconnect.
EC.ExtendRemoteReady({ DEVICE = "70" })
receive = nil
server.close()
assert(Properties["Driver Status"] == "Add it in the other project")
tap("1d")
assert(took() == "")
remote.disconnect()

-- Every key of both remotes, by its number.
do
  local expected = {
    ["SR-260"] = [[ROOM_OFF WATCH CONTROL4 LISTEN DISPLAY CUSTOM_1 CUSTOM_2 CUSTOM_3 GUIDE PAGE_UP PAGE_DOWN RECALL
      VOL_UP UP CH_UP LEFT ENTER RIGHT VOL_DOWN DOWN CH_DOWN MUTE INFO MENU CANCEL SCAN_REV PVR SCAN_FWD SKIP_REV PLAY
      SKIP_FWD RECORD PAUSE STOP PROGRAM_A PROGRAM_B PROGRAM_C PROGRAM_D NUMBER_1 NUMBER_2 NUMBER_3 NUMBER_4 NUMBER_5
      NUMBER_6 NUMBER_7 NUMBER_8 NUMBER_9 STAR NUMBER_0 POUND]],
    ["SR-250"] = [[DISPLAY ROOM_OFF WATCH LISTEN PAGE_UP PROGRAM_A PROGRAM_B PROGRAM_C PROGRAM_D CONTROL4 PAGE_DOWN MUTE
      VOL_DOWN VOL_UP CH_UP GUIDE UP DOWN LEFT RIGHT RECALL INFO MENU CANCEL PVR SKIP_FWD SCAN_REV PAUSE SCAN_FWD STOP
      PLAY NUMBER_1 NUMBER_2 NUMBER_3 NUMBER_4 NUMBER_6 NUMBER_7 NUMBER_8 NUMBER_9 STAR POUND CH_DOWN ENTER SKIP_REV
      RECORD NUMBER_5 NUMBER_0]],
  }
  local opens = { WATCH = true, LISTEN = true, DISPLAY = true, CONTROL4 = true }
  for model, names in pairs(expected) do
    local got
    local radio = require("c4.remote_radio").new(function(event)
      got = event.key or got
    end, function() end, function() end)
    radio.is(model)
    local code = 0
    for name in names:gmatch("%S+") do
      got = nil
      radio.received(("0t0001 sa c4.zr.bb %02x 0000 0000%s\r\n"):format(code, model == "SR-260" and " 00000000" or ""))
      assert(opens[name] and not got or got == name, model .. " " .. code .. " " .. tostring(got))
      local sent
      require("c4.remote_keys")
        .new(function(command)
          sent = command
        end)
        .used(name, "press")
      assert(opens[name] or sent, name .. " has no command")
      code = code + 1
    end
    radio.stop()
  end
end
assert(#clock.errors == 0, clock.errors[1])
