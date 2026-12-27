-- Blinds, fans and color lights from the original's proxy to the copy's, through the catalog and the
-- device drivers' own code.
require("c4_shim")
require("lib.utils")
local clock = require("c4_fixtures").virtualClock()
local Catalog = require("c4.catalog")
local Link = require("c4.light_link")
local Motion = require("c4.motion")

local function row(name, proxy, owner, file)
  return {
    roomName = "Den",
    deviceName = name,
    driverFileName = proxy,
    protocol = { [owner] = { driverFileName = file } },
  }
end
local devices = {
  [11] = row("Shade", "blind.c4i", 10, "some shade.c4z"),
  [21] = row("Fan", "fan.c4i", 20, "fan.c4i"),
  [31] = row("Lamp", "light_v2.c4i", 30, "color.c4z"),
  [41] = row("Plain", "light_v2.c4i", 40, "plain.c4z"),
  [51] = row("Copied shade", "blind.c4i", 50, "Extend.Blind.c4z"),
  [61] = row("Copied lamp", "light_v2.c4i", 60, "Extend.Light.c4z"),
  [71] = row("Fast fan", "fan.c4i", 70, "fast.c4i"),
  [81] = row("Plug", "light.c4i", 80, "old.c4i"),
}
function C4:GetDevices(filter)
  local found = {}
  for id, device in pairs(devices) do
    if filter.C4iNames:find(device.driverFileName, 1, true) then
      found[id] = device
    end
  end
  return found
end
C4.GetRoomID = nil
function C4:GetNetworkBindingsByDevice()
  return {}
end
local color = "<DynamicCapabilities><dimmer>True</dimmer><ramp_level>True</ramp_level><supports_color>True</supports_color>"
  .. "<supports_color_correlated_temperature>True</supports_color_correlated_temperature>"
  .. "<color_correlated_temperature_min>2000</color_correlated_temperature_min>"
  .. "<color_correlated_temperature_max>6500</color_correlated_temperature_max></DynamicCapabilities>"
local vars = {
  [11] = { [1001] = "0", [1002] = "1", [1003] = "0", [1004] = "40", [1005] = "40", [1008] = "0", [1009] = "0" },
  [21] = { [1000] = "1", [1001] = "2" },
  [31] = { [1000] = "1", [1001] = "60", [1006] = "80", [1200] = "0.64,0.33,0", [6661] = color },
  [41] = { [1000] = "1", [1001] = "60", [6661] = "<DynamicCapabilities><dimmer>True</dimmer></DynamicCapabilities>" },
  [61] = { [1000] = "1", [1001] = "60", [6661] = color },
  [81] = { [1000] = "1" },
}
function C4:GetVariable(device, id)
  return vars[device] and vars[device][id]
end
local fan =
  "<fan_setup><speeds_count>%d</speeds_count><can_reverse>False</can_reverse><preset_speed>1</preset_speed></fan_setup>"
function SendUIRequest(device)
  return device == 21 and fan:format(3)
    or device == 71 and fan:format(9)
    or "<blind_setup><has_level>True</has_level><level_discrete_control>True</level_discrete_control>"
      .. "<can_stop>True</can_stop></blind_setup>"
end
Properties["Driver Status"] = ""
function C4:UpdateProperty(name, value)
  Properties[name] = value
end
local sent = {}
function C4:SendToDevice(device, command, params)
  sent[#sent + 1] = { device, command, params }
end
local function discover()
  return Motion.discover(Link.discover(Catalog.profiles, true), true)
end

-- The catalog lists every original of any brand, and no copy.
local blindKey, fanKey, lampKey = "blind:some_shade.c4z/10/11", "fan-3:fan.c4i/20/21", "color:color.c4z/30/31"
local plainKey, plugKey = "dimmer:plain.c4z/40/41", "switch:old.c4i/80/81"
local count = 0
for key, item in pairs(discover()) do
  count = count + 1
  assert(({ [blindKey] = "blind", [fanKey] = "fan-3", [lampKey] = "color" })[key] == item.kind, key)
  if key == plainKey or key == plugKey then
    assert(item.dims == (key == plainKey) and item.command and not item.indicate and not item.shows)
  end
end
assert(count == 5)
assert(not next(Link.discover(Catalog.profiles)), "an earlier Connector is offered no other lights")
for key, kind in pairs({ [blindKey] = "blind", [fanKey] = "fan-3", [lampKey] = "color" }) do
  assert(Catalog.kindOf(key) == kind)
end
-- A fan's direction control is another package, which an earlier Connector doesn't know.
fan = fan:gsub("False", "True")
-- The key stays, so a copy added before keeps its original.
assert(discover()[fanKey].kind == "fan-3-reverse" and Motion.discover({}, false)[fanKey].kind == "fan-3")
assert(Catalog.packageFor("fan-3-reverse") == "Extend.Fan.3-speed-reverse.c4z")
fan = fan:gsub("True", "False")
assert(Catalog.packageFor("fan-3") == "Extend.Fan.3-speed.c4z" and Catalog.packageFor("blind") == "Extend.Blind.c4z")
assert(Catalog.packageFor("color") == "Extend.Light.c4z")
assert(Catalog.key({ lampKey, "Den", "Lamp", true, true, "color", "1 2000 6500 65535" }) == lampKey)
assert(not Catalog.key({ lampKey, "Den", "Lamp", true, true, "color" }))
assert(not Catalog.key({ "fan-9:fast.c4i/70/71", "Den", "Fast fan", false, true, "fan-9" }))

local frames, receive = {}, nil
local server = Catalog.server(discover, "root", function(frame)
  frames[#frames + 1] = frame
  if receive then
    assert(receive(frame), frame)
  end
end)
assert(server.receive("browse root -\n"))

-- The device drivers' code, with the Connector's part of the link in between.
local companion
package.loaded["c4.child"] = {
  start = function(adapter)
    companion = adapter
    return true
  end,
}
local start
require("extend.foundation").install = function(driver)
  start = driver.start
end
local notes = {}
function C4:SendToProxy(binding, command, params)
  assert(binding == 5001)
  notes[#notes + 1] = { command, params }
end
local function last(command, field)
  for index = #notes, 1, -1 do
    if notes[index][1] == command then
      return notes[index][2][field]
    end
  end
end
local function open(tag, key)
  receive = companion.connectPorts(tag, function(frame)
    assert(server.receive(frame), frame)
  end, true, key)
  assert(server.receive("open " .. tag .. " " .. key .. "\n"))
end
local drive = require("c4.motion_driver")

drive(require("extend.blind"), function()
  return "blind"
end)
start()
assert(companion.kind == "blind")
RFP[5001](5001, "UP", {})
assert(#sent == 0, "nothing is sent before the original is known")
open("shade", blindKey)
assert(Properties["Driver Status"] == "Connected" and last("STOPPED", "LEVEL") == 40)
RFP[5001](5001, "SET_LEVEL_TARGET", { LEVEL_TARGET = "75" })
assert(sent[1][1] == 11 and sent[1][2] == "SET_LEVEL_TARGET" and sent[1][3].LEVEL_TARGET == 75)
for id, value in pairs({ [1002] = "0", [1004] = "50", [1005] = "75", [1008] = "1" }) do
  vars[11][id] = value
end
OnWatchedVariableChanged(11, 1004, "50")
clock.run(100)
assert(last("MOVING", "LEVEL_TARGET") == 75)
companion:disconnect()
RFP[5001](5001, "DOWN", {})
assert(#sent == 1, "nothing is sent while the link is down")

ShimSetCapabilities({ discrete_levels = 3 })
drive(require("extend.fan"), function(copy)
  return "fan-" .. copy:speeds()
end)
start()
assert(companion.kind == "fan-3")
sent = {}
RFP[5001](5001, "ON", {})
assert(#sent == 0, "a fan waits for its original too")
open("fan", fanKey)
assert(last("CURRENT_SPEED", "SPEED") == 2 and last("PRESET_SPEED", "SPEED") == 1)
sent = {}
RFP[5001](5001, "SET_SPEED", { SPEED = "3" })
RFP[5001](5001, "DESIGNATE_PRESET", { PRESET = "2" })
assert(sent[1][1] == 21 and sent[1][2] == "SET_SPEED" and sent[1][3].SPEED == 3)
assert(sent[2][2] == "DESIGNATE_PRESET" and sent[2][3].PRESET == 2)
companion:disconnect()

-- A color light is Extend Light, with the color on the light's own link.
local Lighting = require("extend.lighting")
local declared, reports = nil, {}
local lamp = Lighting.new({
  declare = function(_, facts)
    declared = facts
  end,
  lost = function() end,
  report = function(_, report)
    reports[#reports + 1] = report
  end,
}, true)
local control
receive = nil
local shows = require("extend.observed_light").parse(discover()[lampKey].shows)
receive, control = Link.receiver("lamp", lamp, lampKey, function(frame)
  assert(server.receive(frame), frame)
end, shows)
assert(server.receive("open lamp " .. lampKey .. "\n"))
assert(declared.color and declared.cct.minK == 2000 and declared.cct.maxK == 6500)
local report = reports[#reports]
assert(report.on and report.level == 0.6 and report.color.x == 0.64 and report.color.mode == "xy")
sent = {}
assert(control({ kind = "color", setsColor = true, color = { x = 0.15, y = 0.06, mode = "xy" }, transitionMs = 0 }))
assert(#sent == 1 and sent[1][1] == 31 and sent[1][2] == "SET_COLOR_TARGET")
assert(sent[1][3].LIGHT_COLOR_TARGET_X == 0.15 and sent[1][3].LIGHT_COLOR_TARGET_MODE == 0)
assert(control({
  kind = "on",
  on = true,
  level = 0.5,
  setsLevel = true,
  setsColor = true,
  color = { x = 0.4, y = 0.39, mode = "cct" },
  transitionMs = 1000,
}))
assert(#sent == 3 and sent[2][2] == "RAMP_TO_LEVEL" and sent[3][3].LIGHT_COLOR_TARGET_MODE == 1)
vars[31][1200] = "0.4,0.39,1"
OnWatchedVariableChanged(31, 1200, vars[31][1200])
assert(reports[#reports].color.mode == "cct")
assert(not server.receive("color lamp 0.9,0.9,0 0\n"))
for _, frame in ipairs(frames) do
  assert(#frame < 4096)
end
server.close()

-- After the original's controller restarts, a color light reports no color until its driver connects.
local Imports = require("c4.imports")
local persist = require("lib.persist")
local browses, attached, side = 0, 0, nil
local list = C4.GetDevices
function C4:GetDevices(filter)
  return filter.DeviceIds and { [90] = { driverFileName = "Extend.Light.c4z" } } or list(self, filter)
end
function C4:GetDeviceID()
  return 1
end
function C4:SendToDevice(device, command)
  attached = attached + ((device == 90 and command == "ExtendAttach") and 1 or 0)
end
local function connect()
  side = Catalog.server(discover, "again", function(frame)
    Imports.receive(frame)
  end)
  Imports.open("again", function(frame)
    browses = browses + (frame:match("^browse ") and 1 or 0)
    return side.receive(frame)
  end, "peer", "origin")
end
persist:set("ImportedLights/origin", { [lampKey] = 90 })
vars[31][6661] = color:gsub("supports_color>True", "supports_color>False"):gsub("temperature>True", "temperature>False")
connect()
assert(browses == 1 and attached == 0, "the light isn't listed yet")
clock.run(10000)
assert(browses == 2 and attached == 0, "the Connector looks again")
vars[31][6661] = color
clock.run(10000)
assert(browses == 2, "it waits longer each time")
local Batch = require("extend.batch")
local running = Batch.running
Batch.running = function()
  return true
end
clock.run(10000)
assert(browses == 2, "a running list of additions keeps its device list")
Batch.running = running
clock.run(40000)
assert(browses == 3 and attached == 1, "the light connects once it reports color")
clock.run(3600000)
assert(browses == 3, "nothing more is asked")
vars[31][6661] = nil
Imports.close()
side.close()
connect()
Imports.close()
clock.run(3600000)
assert(browses == 4, "a closed link asks nothing")
side.close()

-- So does a keypad whose proxy hasn't said its buttons yet. One of the older keypads is always listed.
for key, looks in pairs({ ["keypad:wired.c4i/95/96"] = 2, ["control4_keypad_kpz-61.c4i/95"] = 1 }) do
  browses = 0
  persist:set("ImportedLights/origin", { [key] = 90 })
  connect()
  clock.run(10000)
  assert(browses == looks, key)
  Imports.close()
  side.close()
end

-- A fan added without its direction keeps following an original that reverses, and so does one added with it.
fan = fan:gsub("False", "True")
for _, file in ipairs({ "Extend.Fan.3-speed.c4z", "Extend.Fan.3-speed-reverse.c4z" }) do
  local kind
  function C4:GetDevices(filter)
    return filter.DeviceIds and { [91] = { driverFileName = file } } or list(self, filter)
  end
  function C4:SendToDevice(device, command, params)
    kind = device == 91 and command == "ExtendAttach" and params.KIND or kind
  end
  persist:set("ImportedLights/origin", { [fanKey] = 91 })
  connect()
  assert(kind == "fan-3", file)
  Imports.close()
  side.close()
end
