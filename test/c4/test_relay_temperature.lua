require("c4_shim")
require("lib.utils")
local IO = require("c4.wireless_io")
local Relay = require("c4.relay_link")
local module = "cardaccess_wirelessrelay.c4i"
function UpdateProperty() end
function C4:GetBoundConsumerDevices() end

local reported, listeners = { [1003] = "0", [1012] = "0" }, {}
function C4:GetVariable(device, variable)
  assert(device == 61)
  return reported[variable]
end
-- Director reports the current value as soon as a listener registers.
function RegisterVariableListener(device, variable, callback)
  listeners[variable] = callback
  callback(device, variable, reported[variable])
end
function UnregisterVariableListener(_, variable)
  listeners[variable] = nil
end
local function report(variable, value)
  reported[variable] = value
  listeners[variable](61, variable, value)
end

local frames = {}
local child = Relay.new("relay")
local function connect(tag)
  local server
  local receive = child.connectPorts(tag, function(frame)
    assert(server.receive(frame))
  end, true)
  server = Relay.open(IO.channel(module, 61, { room = "Workshop", device = "Module" }, {}), tag, function(frame)
    if frame:match("^temp") then
      frames[#frames + 1] = frame
    end
    assert(receive(frame))
  end)
  server.offer()
  return server, receive
end

-- A module that has not reported yet is no reading, not zero degrees.
local server, receive = connect("one")
assert(#frames == 0 and Variables["TEMPERATURE"] == nil and Variables["LOCAL_TEMPERATURE"] == nil)

-- Each reading reaches its own variable, once.
report(1003, "50")
report(1003, "50")
assert(#frames == 1 and frames[1] == "temp one 1003 50\n")
assert(Variables["TEMPERATURE"] == "50" and Variables["LOCAL_TEMPERATURE"] == nil)
report(1012, "10.5")
assert(Variables["LOCAL_TEMPERATURE"] == "10.5" and Variables["TEMPERATURE"] == "50")

-- After a real reading, zero and below are readings too.
report(1003, "0")
assert(Variables["TEMPERATURE"] == "0")
report(1003, "-4")
assert(Variables["TEMPERATURE"] == "-4")
report(1003, "")
assert(Variables["TEMPERATURE"] == "-4" and #frames == 4)

-- Another stream, an unknown variable and other text change nothing.
for _, frame in ipairs({ "temp two 1003 60\n", "temp one 1000 60\n", "temp one 1003 ?\n", "temp one 1003 1 2\n" }) do
  assert(not receive(frame))
end
assert(Variables["TEMPERATURE"] == "-4" and not server.receive("temp one 1003 60\n"))

-- The last reading stays while the link is down, and a new connection brings the current one.
child.disconnect()
server.close()
assert(not next(listeners) and Variables["TEMPERATURE"] == "-4")
reported[1003] = "52"
server = connect("two")
assert(Variables["TEMPERATURE"] == "52")
server.close()

-- The module with eight ports has no temperature.
assert(IO.channel(IO.extender, 61, { room = "Workshop", device = "Extender" }, {}).readings == nil)
assert(not Relay.new("extender").connectPorts("three", error, true)("temp three 1003 60\n"))
