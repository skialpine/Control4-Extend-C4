-- The original's button lights show whether a light linked to its copy is on.
require("c4_shim")
require("lib.utils")
local persist = require("lib.persist")
local Exports = require("extend.exports")
local Lighting = require("extend.lighting")
local Link = require("c4.light_link")
local Server = require("c4.light_server")
local file = "light_ip_control4_ldz-5s1-w.c4i"
local key = file .. "/31/41"
local bound, asked, painted = { [203] = 70, [204] = 70 }, {}, {}
function UpdateProperty() end
function C4:GetDevices()
  return {
    [41] = {
      roomName = "Den",
      deviceName = "Pad",
      driverFileName = "light.c4i",
      protocol = { [31] = { driverFileName = file } },
    },
    [42] = {
      roomName = "Den",
      deviceName = "Outlet",
      driverFileName = "light_v2.c4i",
      protocol = { [32] = { driverFileName = "outlet_dimmable_light.c4i" } },
    },
  }
end
C4.GetRoomID = nil
-- The load is always on.
function C4:GetVariable()
  return "1"
end
function C4:GetDeviceVariables(device)
  assert(device == 31)
  return {
    { name = "TOP_BUTTON_ON_COLOR", value = "0080ff" },
    { name = "TOP_BUTTON_OFF_COLOR", value = "000000" },
    { name = "BOTTOM_BUTTON_ON_COLOR", value = "000000" },
    { name = "BOTTOM_BUTTON_OFF_COLOR", value = "0080ff" },
  }
end
function C4:GetBoundProviderDevice(_, id)
  return bound[id] or (id == 5555 and 90) or 0
end
function C4:SendToProxy(id, command)
  asked[#asked + 1] = id .. command
end
function C4:SendToDevice(device, command, params)
  assert(device == 31)
  painted[#painted + 1] = command:gsub("^SET_", "") .. "=" .. params.RGB
end
local deliver, server
local queue = {}
local function expect(text)
  deliver()
  table.sort(painted)
  assert(table.concat(painted, " ") == text, table.concat(painted, " "))
  painted = {}
end
local function linked(state)
  RFP[203](203, "MATCH_LED_STATE", { STATE = state })
  RFP[204](204, "MATCH_LED_STATE", { STATE = state })
end

local light = { declare = function() end, report = function() end, lost = function() end }
local copy = Lighting.new(light, false)
require("c4.control_links").attach(copy)
table.sort(asked)
assert(table.concat(asked, ",") == "203REQUEST_BUTTON_COLORS,204REQUEST_BUTTON_COLORS")
RFP[203](203, "BUTTON_COLORS", { ON_COLOR = "ff0000", OFF_COLOR = "00ff00" })
linked("False")

local channels = Link.discover(require("c4.catalog").profiles)
assert(channels["outlet_dimmable_light.c4i/32/42"].indicate == nil)
-- Messages to the original arrive after the current one is handled, as on a real link.
function deliver()
  while queue[1] do
    server.receive(table.remove(queue, 1))
  end
end
local function connect(stream, control)
  local receive = Link.receiver(stream, copy, key, function(frame)
    queue[#queue + 1] = frame
  end)
  server = Server.open(Exports.new(channels), { [key] = true }, stream, function(frame)
    receive(frame)
  end, control and { [key] = true } or nil)
  server.offer()
  deliver()
end

-- The linked light is off, although the load is on. The original's own colors are used.
connect("one", true)
expect("BOTTOM_LED_OFF=0080ff BOTTOM_LED_ON=0080ff TOP_LED_OFF=000000 TOP_LED_ON=000000")
linked("False")
expect("")
linked("True")
expect("BOTTOM_LED_OFF=000000 BOTTOM_LED_ON=000000 TOP_LED_OFF=0080ff TOP_LED_ON=0080ff")

-- Other sides and values change nothing.
for _, frame in ipairs({ "light one 3 state 1\n", "light one 1 state 2\n", "light two 1 state 0\n" }) do
  assert(not server.receive(frame))
end
expect("")

-- An unlinked side gets its own light back.
OBC[204](204, "BUTTON_LINK", false)
expect("BOTTOM_LED_OFF=0080ff BOTTOM_LED_ON=000000")

-- A short disconnection keeps the light, and a longer one gives it back.
local function drop()
  deliver()
  copy:disconnect()
  server.close()
end
drop()
linked("False")
connect("two", true)
ShimFireTimers("Extend.KeypadLights.31")
expect("TOP_LED_OFF=000000 TOP_LED_ON=000000")
drop()
ShimFireTimers("Extend.KeypadLights.31")
expect("TOP_LED_OFF=000000 TOP_LED_ON=0080ff")
ShimFireTimers()
assert(not next(persist:get("KeypadLights")))

-- Deleting the copy gives it back at once. A read-only original is left alone.
connect("three", true)
painted = {}
copy:returnLights()
expect("TOP_LED_OFF=000000 TOP_LED_ON=0080ff")
drop()
connect("four", false)
linked("True")
expect("")
drop()
copy:returnLights()
expect("")
