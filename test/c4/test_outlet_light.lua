-- An outlet dimmer's load has no wireless address. Its module does, so after a
-- restart the load's state stays unknown until the module has stayed online.
local Link = require("c4.light_link")
local Settle = require("extend.settle")
local clock = require("c4_fixtures").virtualClock()
local profiles = require("c4.catalog").profiles
local key = "outlet_dimmable_light.c4i/31/41"
local bound, status, level, sent = 30, "offline", "0", {}
local owner = { [31] = { driverFileName = "outlet_dimmable_light.c4i" } }
function C4:GetDevices()
  return {
    [41] = { roomName = "Den", deviceName = "Lamp", driverFileName = "light_v2.c4i", protocol = owner },
  }
end
C4.GetRoomID = nil
function C4:GetVariable(device, id)
  assert(device == 41 and id == 1001)
  return level
end
function C4:GetBoundProviderDevice(device, binding)
  assert(device == 31 and binding == 5555)
  return bound
end
function C4:GetNetworkBindingsByDevice(device)
  assert(device == 30, "asked the load, not its module")
  return { networkbindings = { { deviceid = 30, status = status } } }
end
function C4:SendToDevice(device, name, params)
  sent[#sent + 1] = ("%d %s %s %s"):format(device, name, tostring(params.LEVEL), tostring(params.TIME))
end

-- A load connected to no module isn't offered.
bound = 0
assert(not Link.discover(profiles)[key])
bound = 30
local channel = assert(Link.discover(profiles)[key])
assert(channel.dims == true and channel.name == "Lamp")

Settle.start("DIT_STARTUP")
local seen = {}
local stop, read = channel.watch(function(kind, value)
  seen[#seen + 1] = kind .. " " .. tostring(value)
end)
OnWatchedVariableChanged(41, 1001, level)
clock.run(60000)
assert(read() == nil and #seen == 0)
status = "online"
clock.run(34000)
assert(read() == 0 and table.concat(seen, ", ") == "state 0", table.concat(seen, ", "))
level = "42"
OnWatchedVariableChanged(41, 1001, level)
assert(read() == 42 and seen[2] == "state 42")

-- A stop holds the position that was just read.
assert(channel.command(42, 60, 0) and channel.command(42, 80, 1500) and channel.command(42, "stop"))
assert(
  table.concat(sent, ", ") == "41 SET_LEVEL 60 nil, 41 RAMP_TO_LEVEL 80 1500, 41 SET_LEVEL 42 nil",
  table.concat(sent, ", ")
)
stop()
assert(#clock.errors == 0)
clock.restore()
