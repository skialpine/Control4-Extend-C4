-- One light and one keypad moved between synthetic devices. Scene edits have their own tests.
require("c4_shim")
-- Names the timer of the base's delay().
function C4:UUID()
  return "Pause"
end
require("lib.utils")
local Scenes = require("extend.scenes")
local deferred = require("deferred")
local LIGHT, KEYPAD = "chowmain_link_light.c4z", "chowmain_link_keypad.c4z"
local lamp, pad = "light_ip_control4_ldz-102-w.c4i/30/31", "control4_keypad_kpz-11-w.c4i/60"
local names = { [101] = "Lamp", [110] = "Pad", [201] = "New", [301] = "New pad", [400] = "Wall", [500] = "Fan" }
local proxies = { [200] = 201, [300] = 301 }
local devices = {
  ["100"] = {
    driverFileName = LIGHT,
    deviceName = "Link Client",
    roomName = "Den",
    roomId = 9,
    proxies = { ["101"] = { driverFileName = "light_v2.c4i" } },
  },
  ["110"] = { driverFileName = KEYPAD, deviceName = "Pad", roomName = "Den", roomId = 9 },
}
local properties = {
  [100] = { ["Device ID"] = "31", ["Device ID Selected"] = "[31] Lamp" },
  [110] = { ["Device ID"] = "1950", ["Device ID Selected"] = "[1950] Pad" },
}
local created = {
  ["200"] = { driverFileName = "Extend.Light.c4z", roomName = "Den", roomId = 9 },
  ["210"] = { driverFileName = "Extend.Light.c4z", roomName = "Den", roomId = 9 },
  ["300"] = { driverFileName = "Extend.Keypad.c4z", roomName = "Den", roomId = 9 },
}
function C4:GetDevices(p)
  if p.DeviceIds then
    return { [p.DeviceIds] = devices[p.DeviceIds] or created[p.DeviceIds] }
  end
  return devices
end
function GetDeviceProperties(id)
  return properties[id] or {}
end
-- Another device takes a setting a moment after it is sent.
local settling = {}
function SetDeviceProperties(id, values)
  settling[id] = values
end
function C4:GetProxyDevicesById(id)
  return proxies[id]
end
function C4:GetDeviceDisplayName(id)
  return names[id]
end
function C4:RenameDevice(id, name)
  names[id] = name
end

-- Connections: consumer "device:binding" to its provider.
local wires, stuck =
  { ["400:7"] = { 100, 86 }, ["110:11"] = { 500, 300 }, ["100:1"] = { 700, 1, "CHOWMAIN_LINK" } }, false
local unreadable = false
function C4:GetBindingsByDevice(id)
  if unreadable then
    return nil
  end
  local rows = {}
  for consumer, wire in pairs(wires) do
    local device, binding = consumer:match("(%d+):(%d+)")
    local class = { { class = wire[3] or "BUTTON_LINK" } }
    if tonumber(device) == id then
      rows[#rows + 1] = {
        bindingid = binding,
        name = "Button",
        bindingclasses = class,
        boundprovider = { bound = { deviceid = wire[1], bindingid = wire[2] } },
      }
    elseif wire[1] == id then
      rows[#rows + 1] = {
        bindingid = wire[2],
        name = "On",
        bindingclasses = class,
        boundconsumers = { { deviceid = device, bindingid = binding } },
      }
    end
  end
  return { bindings = rows }
end
function C4:Bind(provider, binding, consumer, consumerBinding, class)
  if not stuck then
    wires[consumer .. ":" .. consumerBinding] = { provider, binding, class }
  end
end
function C4:Unbind(consumer, binding)
  wires[consumer .. ":" .. binding] = nil
end
function C4:GetBoundConsumerDevices(provider, binding)
  for consumer, wire in pairs(wires) do
    if wire[1] == provider and wire[2] == binding then
      return { [tonumber(consumer:match("%d+"))] = "x" }
    end
  end
end
function C4:GetBoundProviderDevice(consumer, binding)
  return (wires[consumer .. ":" .. binding] or { 0 })[1]
end

local function script(device, event, target)
  return {
    deviceid = device,
    eventid = event,
    codeitem = {
      type = 0,
      device = device,
      subitems = { [1] = { type = 1, device = target, cmdcond = { xml = "on" } } },
    },
  }
end
local programs = { event_mgr = { script(101, 5004, 500), script(500, 1, 101), script(110, 11302, 500) } }
function C4:GetAllCodeItems()
  return programs
end

local member, outcome, moves, adopted, reads, plannedWith = 101, { moved = true }, 0, nil, 0, nil
function Scenes.read(members, snapshot, saved, every)
  assert(not snapshot and saved and every, "the scene agent answers, not the lagging project data")
  local scenes = {}
  reads = reads + 1
  if members[member] then
    scenes[member] = { [0] = { id = 0, name = "Evening", saved = "{}" } }
  end
  return { version = 2, scenes = scenes, groups = {}, members = { scenes = {}, groups = {} } }
end
function Scenes.directScenePlan(saved, proxy, approved, partial)
  assert(partial, "scenes that can't be copied stay on the list")
  plannedWith = approved
  if not saved.scenes[tostring(proxy)] then
    return nil
  end
  return { {} }
end
function Scenes.moveDirectScenes(_, old, new, active, adopt, _, mayRemove)
  assert(active() and adopt and mayRemove())
  moves, adopted = moves + 1, adopt
  if outcome.moved then
    member = new
  end
  local d = deferred.new()
  d:resolve(outcome)
  return d
end

local assigned, online, added, current = {}, true, {}, true
local Migration = require("c4.migration")
local host = {
  rows = { { lamp, "Den", "Lamp", true, true }, { pad, "Hall", "Entry", false, false, "keypad" } },
  revision = "r1",
  origin = "abcd",
  current = function()
    return current
  end,
  assigned = function(key)
    return assigned[key]
  end,
  online = function()
    return online
  end,
  add = function(p, done)
    added[#added + 1] = p.name .. "@" .. p.room
    assigned[p.id] = p.id == lamp and 200 or 300
    done({ added = true })
  end,
}
local migration = Migration.new(host)
local function call(p)
  local answer
  migration:receive(p, function(value)
    answer = value
  end)
  return answer
end
local function migrate(device, key, revision, confirmed)
  local answer
  migration:step(
    { device = device, id = key, revision = revision or "r1", confirmed = confirmed ~= false },
    function(value)
      answer = value
    end
  )
  return answer
end
local function row(device)
  for _, entry in ipairs(call({ action = "migration" }).rows) do
    if entry.device == device then
      return entry
    end
  end
end
local function retire(device)
  return call({ action = "retire", device = device, confirmed = true })
end

local view = call({ action = "migration" })
assert(#view.rows == 2 and view.rows[1].name == "Lamp" and view.rows[2].issue == "keypad")
assert(#view.keypads == 1 and view.keypads[1].id == pad)

-- Nothing starts without a current review, a known original and readable references.
assert(migrate(100, lamp, "old").error and migrate(100, lamp, nil, false).error)
assert(migrate(100, pad).error and migrate(110, lamp).error and migrate(999, lamp).error)
local readable = programs
programs = nil
assert(migrate(100, lamp).error:match("nothing was changed"))
programs = readable
assert(#added == 0 and retire(100).error)

assert(migrate(100, lamp).stage == "added" and added[1] == "Lamp (new driver)@9")
online = false
assert(migrate(100, lamp).waiting and moves == 0)
online = true

-- A failed scene move leaves the names and links alone and can be repeated.
outcome = { moved = false, originalScenesVerified = true }
local kept = migrate(100, lamp)
assert(kept.error:match("still in all of them") and not kept.stop, "the other devices can go on")
outcome = { moved = false }
assert(migrate(100, lamp).stop, "a scene in an unknown state stops the list")
outcome = { moved = false, originalScenesVerified = true }
assert(adopted == "own", "an unfinished scene of a light added here can be finished")
assert(wires["400:7"][1] == 100 and names[101] == "Lamp" and row(100).stage == "started")
outcome = { moved = true }

-- A link that Director doesn't confirm is reported.
stuck = true
local answer
migration:step({ device = 100 }, function(value)
  answer = value
end)
for _ = 1, 10 do
  if not answer then
    ShimFireTimers("Extend.Migration.Links")
  end
end
assert(answer.error:match("Connections could not") and row(100).stage == "started")
stuck = false

assert(migrate(100, lamp).stage == "moved" and #added == 1)
assert(wires["400:7"][1] == 200 and wires["400:7"][2] == 300, "the On link follows")
assert(names[101] == "Lamp (old driver 100)" and names[201] == "Lamp")
local moved = row(100)
assert(moved.name == "Lamp" and moved.old == "Lamp (old driver 100)" and moved.online and #moved.remaining == 2)
assert(moved.remaining[1].todo == "action" and moved.remaining[1].device == "Fan")
assert(moved.remaining[2].todo == "copy" and moved.remaining[2].event == 5004)
assert(retire(100).error)

-- The installer moves both scripts.
programs =
  { event_mgr = { script(101, 5004, 500), script(201, 5004, 500), script(500, 1, 201), script(110, 11302, 500) } }
assert(#row(100).remaining == 0)
unreadable = true
assert(row(100).problem and retire(100).error, "unknown is not the same as unused")
unreadable = false
online = false
assert(retire(100).error)
online = true
assert(retire(100).ready)

-- A keypad's links stay on the list, and its script may land on any event of the new keypad.
assert(migrate(110, pad).stage == "added" and migrate(110, pad).stage == "moved")
local keypad = row(110)
assert(#keypad.remaining == 2 and keypad.remaining[1].kind == "link" and keypad.remaining[1].device == "Fan")
assert(keypad.remaining[2].todo == "copy")
wires["110:11"] = nil
programs.event_mgr[#programs.event_mgr + 1] = script(301, 5002, 500)
assert(#row(110).remaining == 0 and retire(110).ready)

-- Records of removed devices go. A failed lookup removes none.
local lookup = C4.GetDevices
C4.GetDevices = function() end
call({ action = "migration" })
C4.GetDevices = lookup
assert(row(100).stage == "moved")
local old = devices["100"]
devices["100"] = nil
assert(#call({ action = "migration" }).rows == 1 and not migration:records()["100"] and migration:records()["110"])

-- A light that was here before may have scenes of its own.
devices["100"], member = old, 101
assert(migrate(100, lamp).stage == "moved" and adopted == true)

-- What follows starts from two lights and a keypad that nothing replaced yet.
local lamp2 = "light_ip_control4_ldz-102-w.c4i/40/41"
local function reset()
  require("lib.persist"):set(migration:slot(), {})
  devices["100"] = {
    driverFileName = LIGHT,
    deviceName = "Link Client",
    roomName = "Den",
    roomId = 9,
    proxies = { ["101"] = { driverFileName = "light_v2.c4i" } },
  }
  devices["120"] = {
    driverFileName = LIGHT,
    deviceName = "Link Client 2",
    roomName = "Den",
    roomId = 9,
    proxies = { ["121"] = { driverFileName = "light_v2.c4i" } },
  }
  properties[120] = { ["Device ID"] = "41", ["Device ID Selected"] = "[41] Spot" }
  names[101], names[121], names[211], proxies[210] = "Lamp", "Spot", "New spot", 211
  host.rows = {
    { lamp, "Den", "Lamp", true, true },
    { lamp2, "Den", "Spot", true, true },
    { pad, "Hall", "Entry", false, false, "keypad" },
  }
  assigned, member, wires, programs = {}, 101, {}, { event_mgr = {} }
  outcome, online, current = { moved = true }, true, true
  migration = Migration.new(host)
end
function host.add(p, done)
  assigned[p.id] = p.id == lamp and 200 or p.id == lamp2 and 210 or 300
  done({ added = true })
end
local function replace(device, key)
  assert(migrate(device, key).stage == "added")
  return migrate(device, key)
end

-- One script that acts on both lights is done once it acts on both new ones, whatever else changed.
reset()
local function both(first, second, extra)
  local entry = script(500, 1, first)
  entry.codeitem.subitems[2] = { type = 1, device = second, cmdcond = { xml = "off" } }
  entry.codeitem.subitems[3] = extra
  return entry
end
programs = { event_mgr = { both(101, 121) } }
assert(replace(100, lamp).stage == "moved" and replace(120, lamp2).stage == "moved")
assert(plannedWith[101] == 201, "a light replaced earlier counts as the same scene member")
programs = { event_mgr = { both(201, 121) } }
assert(#row(100).remaining == 0 and #row(120).remaining == 1)
programs = { event_mgr = { both(201, 211, { type = 1, device = 500 }) } }
assert(retire(100).ready and retire(120).ready)
-- A light's own script counts as copied when its copy uses the other new light.
programs = { event_mgr = { script(101, 5004, 121), script(201, 5004, 211) } }
assert(retire(100).ready)
-- A different script there is reported. Deleting the old one settles it.
programs = { event_mgr = { script(101, 5004, 500), script(201, 5004, 211) } }
assert(row(100).remaining[1].todo == "changed")
programs = { event_mgr = { script(201, 5004, 211) } }
assert(retire(100).ready)

-- Two buttons with the same script need two copies.
reset()
assert(replace(110, pad).stage == "moved")
programs = { event_mgr = { script(110, 11302, 500), script(110, 11312, 500), script(301, 5002, 500) } }
assert(#row(110).remaining == 1 and row(110).remaining[1].todo == "copy" and retire(110).error)
programs.event_mgr[4] = script(301, 5102, 500)
assert(retire(110).ready)

-- Scenes are read again until this move may have changed them.
reset()
assert(migrate(100, lamp).stage == "added")
outcome = { moved = false, originalScenesVerified = true }
assert(migrate(100, lamp).error and not migration:records()["100"].lighting)
outcome = { moved = false, originalScenesVerified = true, stagedAddition = true }
assert(migrate(100, lamp).error and migration:records()["100"].lighting)
local before = reads
outcome = { moved = true }
assert(migrate(100, lamp).stage == "moved" and reads == before, "a started scene keeps its first reading")

-- Deleting the new device starts over, under the first name.
created["200"], assigned[lamp] = nil, nil
assert(names[101] == "Lamp (old driver 100)" and row(100).stage == nil)
created["200"] = { driverFileName = "Extend.Light.c4z", roomName = "Den", roomId = 9 }
member = 101
assert(replace(100, lamp).stage == "moved" and names[101] == "Lamp (old driver 100)" and names[201] == "Lamp")

-- An original that was added before must be a light in the same room.
reset()
assigned[lamp] = 200
created["200"].roomId, created["200"].roomName = 12, "Test"
assert(migrate(100, lamp).error:match("already added in Test") and not migration:records()["100"])
created["200"].roomId, created["200"].driverFileName = 9, "Extend.Switch.c4z"
assert(migrate(100, lamp).error:match("Experience Button") and not migration:records()["100"])
created["200"].driverFileName = "Extend.Light.c4z"

-- A lost connection records nothing, and an error leaves the next replacement possible.
assert(migrate(100, lamp).stage == "moved")
reset()
assert(migrate(100, lamp).stage == "added")
local transfer = Scenes.moveDirectScenes
function Scenes.moveDirectScenes(...)
  local result = transfer(...)
  current = false
  return result
end
assert(migrate(100, lamp).error:match("interrupted") and row(100).stage == "started" and names[101] == "Lamp")
Scenes.moveDirectScenes, current = transfer, true
local bindings = C4.GetBindingsByDevice
function C4:GetBindingsByDevice()
  error("not now")
end
assert(migrate(100, lamp).error:match("unexpectedly") and not migration.busy)
C4.GetBindingsByDevice = bindings
assert(migrate(100, lamp).stage == "moved")

-- A batch creates every device first. Only then does anything move, once the new device is connected.
reset()
local problem = "none"
local function result(value)
  problem = value
end
local first = { device = 100, id = lamp, revision = "r1", confirmed = true }
migration:create(first, result)
assert(problem == "none", "Director gets a pause after each add")
ShimFireTimers("Pause")
assert(problem == nil and names[101] == "Lamp")
migration:create({ device = 120, id = lamp2, revision = "r1", confirmed = true }, result)
ShimFireTimers("Pause")
problem = "none"
migration:create(first, result)
assert(problem == nil and assigned[lamp2] == 210 and names[101] == "Lamp" and row(100).stage == "started")
online, problem = false, "none"
migration:finish(first, result)
ShimFireTimers("Extend.Migration.Online")
assert(problem == "none")
online = true
ShimFireTimers("Extend.Migration.Online")
assert(problem == nil and row(100).stage == "moved" and names[101] == "Lamp (old driver 100)")
online, problem = false, "none"
migration:finish({ device = 120 }, result)
for _ = 1, 40 do
  ShimFireTimers("Extend.Migration.Online")
end
assert(problem:find("did not connect") and row(120).stage == "started")

-- A blind and a fan have no scenes. The links of a blind's own proxy move with it.
reset()
local shade, ceiling = "blind:shade.c4z/70/71", "fan-3:fan.c4z/80/81"
local function legacy(id, file, proxy, source)
  devices[tostring(id)] = {
    driverFileName = file,
    deviceName = "Link",
    roomName = "Den",
    roomId = 9,
    proxies = { [tostring(id + 1)] = { driverFileName = proxy } },
  }
  properties[id] = { ["Device ID"] = source }
end
legacy(130, "chowmain_link_blind.c4z", "blind.c4i", "71")
legacy(140, "chowmain_link_fan_3.c4z", "fan.c4i", "81")
names[131], names[141], proxies[220], proxies[230] = "Shade", "Ceiling", 221, 231
created["220"] = { driverFileName = "Extend.Blind.c4z", roomName = "Den", roomId = 9 }
created["230"] = { driverFileName = "Extend.Fan.3-speed.c4z", roomName = "Den", roomId = 9 }
host.rows = {
  { shade, "Den", "Shade", false, false, "blind" },
  { ceiling, "Den", "Ceiling", false, false, "fan-3" },
}
function host.add(p, done)
  assigned[p.id] = p.id == shade and 220 or 230
  done({ added = true })
end
wires = { ["400:7"] = { 130, 90 }, ["400:8"] = { 131, 300 }, ["400:9"] = { 140, 90 }, ["400:10"] = { 140, 92 } }
local scenesMoved = moves
properties[140]["Default Fan Power State"] = "Preset"
assert(replace(130, shade).stage == "moved")
-- A setting is on the new device before anything is connected to it.
assert(replace(140, ceiling).waiting and wires["400:9"][1] == 140)
properties[230] = settling[230]
assert(properties[230]["Power on speed"] == "Preset speed" and migrate(140, ceiling).stage == "moved")
assert(row(140).setting["Power on speed"] == "Preset speed" and not row(130).setting)
local function at(consumer)
  return wires[consumer][1] .. ":" .. wires[consumer][2]
end
assert(at("400:7") == "220:203" and at("400:8") == "221:300", at("400:7") .. " " .. at("400:8"))
assert(at("400:9") == "230:205" and at("400:10") == "230:204" and moves == scenesMoved)
assert(names[131] == "Shade (old driver 130)" and names[221] == "Shade" and names[231] == "Ceiling")
assert(retire(130).ready and retire(140).ready)

-- A record of an earlier release doesn't say what it replaced.
local saved = migration:records()
saved["130"].family = nil
require("lib.persist"):set(migration:slot(), saved)
assert(migration:records()["130"].family == "light")

-- A relay keeps its contact, its relay and the lights it presses, on the same connections. Its events have
-- the same IDs, so a script counts once it is on the same event of the new device.
reset()
local gate = "single-relay:relaysingle_gate.c4i/70"
devices =
  { ["130"] = { driverFileName = "chowmain_link_relay.c4z", deviceName = "Gate", roomName = "Den", roomId = 9 } }
properties[130] = { ["Device ID"] = "70", ["Device ID Selected"] = "[70] Gate", ["Invert Relay Input"] = "Normal" }
created["240"] = { driverFileName = "Extend.Relay.c4z", roomName = "Den", roomId = 9 }
names[130], names[240] = "Gate", "New gate"
host.rows = { { gate, "Yard", "Gate", false, true, "single-relay" } }
assigned[gate], created["240"].driverFileName = 240, "Extend.Switch.c4z"
assert(migrate(130, gate).error:match("Experience Button") and not migration:records()["130"])
assigned[gate], created["240"].driverFileName = nil, "Extend.Relay.c4z"
function host.add(p, done)
  assigned[p.id] = 240
  done({ added = true })
end
wires = {
  ["600:1"] = { 130, 10, "CONTACT_SENSOR" },
  ["601:1"] = { 130, 11, "RELAY" },
  ["130:71"] = { 602, 300, "BUTTON_LINK" },
  ["130:1"] = { 700, 1, "CHOWMAIN_LINK" },
}
programs = { event_mgr = { script(130, 1, 500) } }
-- A button link that doesn't take stays on the old device, so another try moves it.
local bind = C4.Bind
function C4:Bind(provider, ...)
  return provider ~= 602 and bind(self, provider, ...) or nil
end
assert(not replace(130, gate), "it is still being checked")
for _ = 1, 10 do
  ShimFireTimers("Extend.Migration.Links")
end
assert(wires["130:71"] and row(130).stage ~= "moved")
C4.Bind = bind
assert(migrate(130, gate).stage == "moved")
assert(wires["600:1"][1] == 240 and wires["600:1"][2] == 10 and wires["600:1"][3] == "CONTACT_SENSOR")
assert(wires["601:1"][1] == 240 and wires["601:1"][2] == 11 and wires["601:1"][3] == "RELAY")
assert(wires["240:71"][1] == 602 and wires["240:71"][2] == 300 and wires["130:71"] == nil and wires["130:1"])
assert(names[240] == "Gate" and #row(130).remaining == 1 and row(130).remaining[1].todo == "copy")
programs = { event_mgr = { script(130, 1, 500), script(240, 2, 500) } }
assert(#row(130).remaining == 1, "the same script on another event isn't a copy")
programs = { event_mgr = { script(130, 1, 500), script(240, 1, 500) } }
assert(#row(130).remaining == 0 and retire(130).ready)
