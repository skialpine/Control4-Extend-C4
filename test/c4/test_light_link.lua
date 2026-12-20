require("c4_shim")
require("lib.utils")
local Link = require("c4.light_link")
local Server = require("c4.light_server")
local Exports = require("extend.exports")
local Lighting = require("extend.lighting")
local reports, events = {}, {}
local light = {}
function light:declare() end
function light:lost() end
function light:report(report)
  reports[#reports + 1] = report
end
function C4:FireEventByID(id)
  events[#events + 1] = id
end
local position = "37"
function C4:GetVariable(_, variable)
  return variable == 1001 and position or "False"
end

local function row(name, proxy, owner, file)
  return {
    roomName = "Reading room",
    deviceName = name,
    driverFileName = proxy,
    protocol = { [owner] = { driverFileName = file } },
  }
end
local commands = {}
function C4:SendToDevice(id, command, params)
  commands[#commands + 1] = { id = id, command = command, params = params }
end
local devices = {
  [41] = row("Lamp", "light.c4i", 31, "dimmer.c4i"),
  [42] = row("Fan", "light.c4i", 32, "switch.c4i"),
  [43] = row("Lamp", "light_v2.c4i", 33, "mirror.c4z"),
  [44] = row("Virtual", "light_v2.c4i", 34, "virtual.c4z"),
  [45] = row("Mismatched", "light_v2.c4i", 35, "dimmer.c4i"),
}
function C4:GetDevices()
  return devices
end
C4.GetRoomID = nil
function C4:UpdateProperty(name, value)
  Properties[name] = value
end
Properties["Source Room"], Properties["Source Device"] = "", ""
local profiles = {
  ["dimmer.c4i"] = { proxy = "light.c4i", dims = true },
  ["switch.c4i"] = { proxy = "light.c4i", dims = false },
  ["virtual.c4z"] = { proxy = "light_v2.c4i", dims = true, stop = true },
}
local lamp, fan, mirror = "dimmer.c4i/31/41", "switch.c4i/32/42", "mirror.c4z/33/43"
local catalog = Exports.new(Link.discover(profiles))
local dimmer = Lighting.new(light, true)
local peer
local receive, control, refresh = Link.receiver("first", dimmer, lamp, function(frame)
  assert(peer.receive(frame))
end)
local last
local grants = { [lamp] = true, [mirror] = true, ["dimmer.c4i/35/45"] = true }
peer = Server.open(catalog, grants, "first", function(frame)
  last = frame
  assert(receive(frame))
end, { [lamp] = true })
local list = peer.list()
assert(list[lamp] == "Lamp" and not list[mirror] and not list[fan] and not list["dimmer.c4i/35/45"])
local function subscribe(stream, key)
  return peer.receive("subscribe " .. stream .. " " .. key .. "\n")
end
assert(not subscribe("first", mirror) and not subscribe("first", fan))
assert(not subscribe("old", lamp) and #reports == 0)
assert(not receive("available first " .. fan .. "\n"))
assert(not receive("available stale " .. lamp .. "\n"))
assert(not receive("base first 0 43\n"))
local change = { kind = "change", setsLevel = true, on = true, level = 0.53, transitionMs = 0 }
assert(not control(change) and not peer.receive("set first 53 0\n"))
local metrics = require("c4.performance")
metrics:setEnabled(true)
peer.offer()
assert(Properties["Source Room"] == "Reading room" and Properties["Source Device"] == "Lamp")
assert(control(change))
assert(commands[1].id == 41 and commands[1].command == "SET_LEVEL" and commands[1].params.LEVEL == 53)
assert(dimmer.endpoint.observation == 37 and #reports == 1)
change.transitionMs = 1500
assert(control(change))
assert(commands[2].command == "RAMP_TO_LEVEL" and commands[2].params.TIME == 1500)
assert(not peer.receive("set first 101 0\n") and not peer.receive("set first 1 65536\n"))
assert(not peer.receive("stop first\n") and not peer.receive("set stale 40 0\n"))
assert(not peer.receive("set first 42 80 0\n") and #commands == 2)
assert(not subscribe("first", lamp))
assert(reports[1].level == 0.37 and #events == 0)
assert(#reports == 4 and reports[4].kind == "final" and reports[4].level == 0.37)
OnWatchedVariableChanged(41, 1001, "72")
assert(reports[5].level == 0.72 and #events == 0)
local seen = {}
for _, id in ipairs({ 1, 2, 3, 4, 5, 5001, 5002, 5003, 5101, 5102, 5103 }) do
  local before = #events
  OnDeviceEvent(41, id)
  assert(#events == before + 1 and not seen[events[#events]])
  seen[events[#events]] = true
  assert(not receive(last) and #events == before + 1)
end
for _, id in pairs(dimmer.publisher.ids) do
  assert(seen[id])
end
local other = catalog:open({ [lamp] = true, [fan] = true })
local frames = {}
assert(Link.subscribe(other, lamp, "second", function(frame)
  frames[#frames + 1] = frame
end))
assert(frames[1] == "base second 0 37\n")
position = "61"
refresh()
assert(#reports == 6 and reports[6].kind == "final" and reports[6].level == 0.61)
assert(not receive(last) and not peer.receive("read old\n"))
peer.close()
assert(not peer.receive("read first\n"))
local rows = metrics:report().operations
for _, name in ipairs({ "light.readback", "subscription.confirm" }) do
  assert(rows[name].count == 1, name)
end
for kind, count in pairs({ gesture = 10, level = 1 }) do
  assert(rows[kind .. ".forward"].count == count)
  local outcomes = rows[kind .. ".publish"].outcomes
  assert(outcomes.ok == count and outcomes.rejected == count)
end
assert(rows["light.dispatch"].count == 2 and not rows["light.feedback"])
metrics:setEnabled(false)
assert(not peer.receive("set first 12 0\n") and #commands == 2)
assert(not subscribe("first", lamp) and not next(peer.list()))
dimmer:disconnect()
OnWatchedVariableChanged(41, 1001, "0")
OnDeviceEvent(41, 5102)
assert(#reports == 6 and #events == 11)
assert(frames[2] == "state second 0 0\n")
assert(frames[3] == "event second 1 Bottom/press_2\n")
local request
local fresh = Link.receiver("next", dimmer, lamp, function(frame)
  request = frame
end)
assert(fresh("available next " .. lamp .. "\n"))
assert(request == "subscribe next " .. lamp .. "\n")
assert(not fresh("available next " .. lamp .. "\n"))
assert(not control(change))
assert(not fresh(last))
assert(not fresh("event next 1 Bottom/press_2\n"))
assert(fresh("base next 0 ?\n"))
assert(fresh("event next 1 Bottom/press_2\n"))
assert(not fresh("state next 0 80\n"))
assert(#reports == 6 and #events == 12)
local switch = Lighting.new(light, false)
local deliver = Link.receiver("switch", switch, fan, function(frame)
  request = frame
end)
local switchPeer = Server.open(catalog, { [fan] = true }, "switch", function(frame)
  assert(deliver(frame))
end)
switchPeer.offer()
assert(switchPeer.receive(request))
assert(not switchPeer.receive("set switch 100 0\n"))
assert(not switchPeer.receive("stop switch\n"))
assert(reports[#reports].kind == "final" and not reports[#reports].on)
OnWatchedVariableChanged(42, 1000, "1")
assert(reports[#reports].on and reports[#reports].level == nil)
switchPeer.close()
other.close()
OnDeviceEvent(41, 5001)
assert(#frames == 3)

-- A virtual light can provide feedback but its 5001 is not a legacy single tap.
local virtual = "virtual.c4z/34/44"
local trial = catalog:open({ [virtual] = true }, { [virtual] = true })
local log = {}
assert(Link.subscribe(trial, virtual, "v", function(frame)
  log[#log + 1] = frame
end))
OnDeviceEvent(44, 5001)
OnWatchedVariableChanged(44, 1001, "64")
assert(#log == 2 and log[2] == "state v 0 64\n")
position = "55.3319"
OnWatchedVariableChanged(44, 1001, position)
assert(log[3] == "state v 0 55\n")
assert(trial.command(virtual, "stop") and commands[3].command == "SET_BRIGHTNESS_STOP")
trial.close()
local binary = catalog:open({ [fan] = true }, { [fan] = true })
assert(binary.subscribe(fan, function() end))
assert(not binary.command(fan, 40, 0) and not binary.command(fan, 100, 50))
assert(binary.command(fan, 100, 0) and commands[4].command == "ON")
assert(binary.command(fan, 0, 0) and commands[5].command == "OFF")
binary.close()
-- A legacy source can advance beyond the last frame while stop is in flight.
profiles["dimmer.c4i"].stop = "position"
local legacy = Exports.new(Link.discover(profiles)):open({ [lamp] = true }, { [lamp] = true })
position = "25"
assert(legacy.subscribe(lamp, function() end))
position = "13"
assert(legacy.command(lamp, "stop"))
assert(commands[6].id == 41 and commands[6].command == "SET_LEVEL" and commands[6].params.LEVEL == 13)
legacy.close()
devices[41] = row("Lamp", "light.c4i", 36, "dimmer.c4i")
local replaced = Exports.new(Link.discover(profiles)):open({ [lamp] = true })
assert(not next(replaced.list()))

-- The same local command and occurrence stream must leave both peers in
-- the same order regardless of capture. Level changes are not gestures.
local function trace(enabled)
  metrics:reset()
  metrics:setEnabled(enabled)
  local seen = {}
  local function record(frame)
    seen[#seen + 1] = frame
  end
  local send, input
  local load = Lighting.new(light, true)
  local endPoint = Server.open(catalog, grants, "capture", function(frame)
    record(frame)
    assert(input(frame))
  end, grants)
  input, send = Link.receiver("capture", load, lamp, function(frame)
    record(frame)
    assert(endPoint.receive(frame))
  end)
  endPoint.offer()
  change.transitionMs = 0
  assert(send(change))
  OnWatchedVariableChanged(41, 1001, "53")
  OnDeviceEvent(41, 5)
  OnDeviceEvent(41, 5001)
  endPoint.close()
  load:disconnect()
  return table.concat(seen)
end
local quiet = trace(false)
assert(not next(metrics:report().operations))
assert(trace(true) == quiet)
local measured = metrics:report().operations
for _, label in ipairs({ "level.publish", "level.forward", "gesture.publish", "gesture.forward", "light.feedback" }) do
  assert(measured[label].count == 1, label)
end
