-- After a controller restart a light's level is unknown until the light has reported.
require("c4_shim")
require("lib.utils")
local Link = require("c4.light_link")
local Settle = require("extend.settle")
local clock = require("c4_fixtures").virtualClock()
local file = "light_ip_control4_ldz-5s1-w.c4i"
local key = file .. "/31/41"
local status, state = "offline", "0"
function C4:GetDevices()
  return {
    [41] = {
      roomName = "Den",
      deviceName = "Lamp",
      driverFileName = "light.c4i",
      protocol = { [31] = { driverFileName = file } },
    },
  }
end
C4.GetRoomID = nil
function C4:GetVariable()
  return state
end
function C4:GetNetworkBindingsByDevice(device)
  assert(device == 31)
  return { networkbindings = status and { { deviceid = 31, status = status } } or {} }
end
local seen, stop, read
local function subscribe(reason)
  if stop then
    stop()
  end
  if reason then
    Settle.start(reason)
  end
  seen = {}
  local channel = Link.discover(require("c4.catalog").profiles)[key]
  stop, read = channel.watch(function(kind, value)
    seen[#seen + 1] = kind .. " " .. tostring(value)
  end)
  -- Director repeats the current value to a new listener.
  OnWatchedVariableChanged(41, 1000, state)
end
local function expect(level, text)
  assert(read() == level, tostring(read()))
  assert(table.concat(seen, ", ") == text, table.concat(seen, ", "))
end

-- The light was on all along: it is never reported off, and its own report counts at once.
subscribe("DIT_STARTUP")
clock.run(170000)
expect(nil, "")
status = "online"
clock.run(8000)
expect(nil, "")
state = "1"
OnWatchedVariableChanged(41, 1000, state)
expect(100, "state 100")
clock.run(60000)
expect(100, "state 100")
-- A later subscription in the same run doesn't wait again.
subscribe()
expect(100, "state 100")

-- The light was off: nothing changes, so its level counts once it has stayed online.
status, state = "online", "0"
subscribe("DIT_STARTUP")
clock.run(10000)
status = "offline"
clock.run(20000)
status = "online"
clock.run(26000)
expect(nil, "")
clock.run(8000)
expect(0, "state 0")

-- Closing the subscription ends the wait, and the next one starts it again.
subscribe("DIT_STARTUP")
stop()
clock.run(60000)
assert(#seen == 0)
stop = nil
subscribe()
expect(nil, "")
clock.run(34000)
expect(0, "state 0")

-- A driver update leaves the lights as they are, and so does a light with no address.
status = "offline"
subscribe("DIT_UPDATING")
expect(0, "state 0")
status = nil
subscribe("DIT_STARTUP")
clock.run(34000)
expect(0, "state 0")
assert(#clock.errors == 0)
clock.restore()
