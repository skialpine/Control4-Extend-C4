-- One light and one keypad moved between synthetic devices. Scene edits have their own tests.
require("c4_shim")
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
function C4:GetDevices(p)
  if p.DeviceIds then
    return { [p.DeviceIds] = devices[p.DeviceIds] }
  end
  return devices
end
function GetDeviceProperties(id)
  return properties[id]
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
function C4:Bind(provider, binding, consumer, consumerBinding)
  if not stuck then
    wires[consumer .. ":" .. consumerBinding] = { provider, binding }
  end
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

local member, outcome, moves, adopted = 101, { moved = true }, 0, nil
function Scenes.snapshot()
  return {}
end
function Scenes.read(members)
  local scenes = {}
  if members[member] then
    scenes[member] = { [0] = { id = 0, name = "Evening", saved = "{}" } }
  end
  return { version = 2, scenes = scenes, groups = {}, members = { scenes = {}, groups = {} } }
end
function Scenes.directScenePlan(saved, proxy)
  assert(saved.scenes[tostring(proxy)]["0"].name == "Evening")
  return { {} }
end
function Scenes.moveDirectScenes(_, old, new, active, adopt, _, mayRemove)
  assert(old == 101 and new == 201 and active() and adopt and mayRemove())
  moves, adopted = moves + 1, adopt
  if outcome.moved then
    member = new
  end
  local d = deferred.new()
  d:resolve(outcome)
  return d
end

local assigned, online, added = {}, true, {}
local Migration = require("c4.migration")
local host = {
  rows = { { lamp, "Den", "Lamp", true, true }, { pad, "Hall", "Entry", false, false, "keypad" } },
  revision = "r1",
  origin = "abcd",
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
  return call({
    action = "migrate",
    device = device,
    id = key,
    revision = revision or "r1",
    confirmed = confirmed ~= false,
  })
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

assert(migrate(100, lamp).stage == "added" and added[1] == "Lamp@9")
online = false
assert(migrate(100, lamp).waiting and moves == 0)
online = true

-- A failed scene move leaves the names and links alone and can be repeated.
outcome = { moved = false, originalScenesVerified = true }
assert(migrate(100, lamp).error:match("still in all of them"))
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
assert(answer.error:match("Button links") and row(100).stage == "started")
stuck = false

assert(migrate(100, lamp).stage == "moved" and #added == 1)
assert(wires["400:7"][1] == 200 and wires["400:7"][2] == 300, "the On link follows")
assert(names[101] == "Lamp (old)" and names[201] == "Lamp")
local moved = row(100)
assert(moved.name == "Lamp" and moved.online and #moved.remaining == 2)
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
