require("c4_shim")
require("lib.utils")
local IO = require("c4.wireless_io")
local Relay = require("c4.relay_link")
local Peer = require("c4.peer")
local file = "C4-Z2IO.c4z"
local shown
function UpdateProperty(_, value)
  shown = value
end

-- The module reports nothing yet, and has no external probe.
local reported = { [1001] = "0", [1002] = "32", [1003] = "-40", [1004] = "-40", [1005] = "-1" }
local listeners = {}
function C4:GetVariable(device, variable)
  assert(device == 61)
  return reported[variable]
end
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
local bound, binds = {}, 0
function C4:GetBoundConsumerDevices(_, port)
  return bound[port] and { [C4:GetDeviceID()] = "Connector" }
end
function C4:GetBoundProviderDevice(_, binding)
  for _, own in pairs(bound) do
    if own == binding then
      return 61
    end
  end
end
function C4:Bind(provider, port, consumer, binding, class)
  assert(provider == 61 and consumer == C4:GetDeviceID() and class == "IR_OUT")
  bound[port], binds = binding, binds + 1
end
local codes, sent = {}, {}
function C4:SendToProxy(binding, command, params, kind)
  if kind == "NOTIFY" then
    sent[#sent + 1] = { binding, command, params }
  else
    codes[#codes + 1] = { binding, command, params.data }
  end
end

local channel = IO.channel(file, 61, { room = "Workshop", device = "Module" }, {})
assert(channel.kind == "z2io")
local child = Relay.new()
child.addConnections(file .. "/61")
local function connect(tag, control)
  local server
  local receive = child.connectPorts(tag, function(frame)
    assert(server.receive(frame))
  end, control)
  server = Relay.open(channel, tag, function(frame)
    assert(receive(frame))
  end)
  server.offer()
  return server, receive
end

-- Values that stand for no reading are not shared. Later ones are, on the matching connection.
local server, receive = connect("one", true)
OBC[500](500, "TEMPERATURE_VALUE", true)
assert(#sent == 0 and Variables["LOCAL_TEMPERATURE_F"] == nil and binds == 0)
report(1001, "20")
report(1002, "68")
report(1005, "44")
assert(Variables["LOCAL_TEMPERATURE_C"] == "20" and Variables["LOCAL_TEMPERATURE_F"] == "68")
assert(Variables["LOCAL_HUMIDITY"] == "44" and Variables["REMOTE_TEMPERATURE_F"] == nil)
assert(#sent == 2 and sent[1][1] == 500 and sent[1][3].CELSIUS == 20 and sent[1][3].FAHRENHEIT == 68)
assert(sent[2][1] == 600 and sent[2][3].VALUE == 44 and sent[2][3].SCALE == "PERCENT")
RFP[600](600, "GET_VALUE")
RFP[501](501, "GET_VALUE")
assert(#sent == 3 and sent[3][1] == 600 and not OPC.Temperature_Scale)
report(1002, "32")
assert(Variables["LOCAL_TEMPERATURE_F"] == "32")

-- A code reaches the same port of the original unchanged. The first one connects that port only.
local code = "<codes><ircode><pattern>0000 006f\n0000</pattern></ircode></codes>"
RFP[202](202, "PULSE", { data = code })
assert(binds == 1 and bound[202] and not bound[201])
assert(#codes == 1 and codes[1][1] == bound[202] and codes[1][2] == "PULSE" and codes[1][3] == code)
RFP[202](202, "GET_IR_SETTING", { data = code })
RFP[202](202, "PULSE", {})
assert(#codes == 1)
RFP[201](201, "START", { data = code })
RFP[201](201, "STOP", { data = code })
assert(binds == 2 and #codes == 3 and codes[3][1] == bound[201] and codes[3][2] == "STOP")

-- The connections survive a driver restart.
local restored = {}
local add = C4.AddDynamicBinding
function C4:AddDynamicBinding(binding, kind, provider, _, class)
  assert(kind == "CONTROL" and not provider and class == "IR_OUT")
  restored[binding] = true
end
require("c4.infrared").restore()
assert(restored[bound[201]] and restored[bound[202]])
C4.AddDynamicBinding = add

-- Other ports, commands and streams send nothing.
local data = C4:Base64Encode(code)
for _, frame in ipairs({
  "ir two 202 PULSE " .. data .. "\n",
  "ir one 101 PULSE " .. data .. "\n",
  "ir one 999 PULSE " .. data .. "\n",
  "ir one 202 OPEN " .. data .. "\n",
  "ir one 202 PULSE\n",
  "relay one 202 close\n",
}) do
  assert(not server.receive(frame))
end
assert(#codes == 3)

-- Losing the link during a held button stops it once. Nothing is sent or replayed offline.
RFP[202](202, "START", { data = code })
child.disconnect()
server.close()
server.close()
assert(#codes == 5 and codes[5][1] == bound[202] and codes[5][2] == "STOP" and codes[5][3] == code)
RFP[202](202, "PULSE", { data = code })
assert(not server.receive("ir one 202 START " .. data .. "\n"))
server = connect("two", true)
assert(#codes == 5 and binds == 2)
server.close()

-- A read-only original sends no codes.
server, receive = connect("three", false)
RFP[202](202, "PULSE", { data = code })
assert(#codes == 5 and shown == "Connected. Outputs are read only")
server.close()

-- Relays and contacts go through their consumers on the original, by the module's own numbers.
local devices, state, acted, notified = {}, {}, {}, {}
for port, class in pairs(IO.layouts.z2io.ports) do
  if class ~= "IR_OUT" then
    local relay = class == "RELAY"
    devices[port] = {
      id = port + 1000,
      driver = relay and "relaysingle_gasfireplace_c4.c4i" or "contactsingle_contactswitch_c4.c4i",
    }
    state[port + 1000] = "0"
  end
end
local direct, bindings = C4.GetVariable, C4.GetBoundConsumerDevices
function C4:GetVariable(device, variable)
  if device == 61 then
    return direct(self, device, variable)
  end
  return variable == 1002 and "1" or state[device]
end
function C4:GetBoundConsumerDevices(_, port)
  return { [devices[port].id] = "Consumer" }
end
function C4:SendToDevice(device, command)
  acted[#acted + 1] = device .. " " .. command
end
function C4:SendToProxy(port, value)
  notified[port] = value
end
channel = IO.channel(file, 61, { room = "Workshop", device = "Module" }, devices)
server = connect("five", true)
for port, device in pairs(devices) do
  assert(notified[port] == "STATE_OPENED")
  OnDeviceEvent(device.id, 2)
  assert(notified[port] == "CLOSED")
end
assert(#acted == 0 and RFP[101](101, "CLOSE") and RFP[102](102, "OPEN"))
assert(#acted == 2 and acted[1] == "1101 CLOSE" and acted[2] == "1102 OPEN")
assert(not RFP[300] and not server.receive("relay five 301 close\n") and #acted == 2)
child.disconnect()
server.close()
C4.GetVariable, C4.GetBoundConsumerDevices = direct, bindings

-- The modules without IR outputs accept no codes, and older Connectors don't get a kind they reject.
local other = Relay.open(IO.channel(IO.extender, 61, { room = "Workshop", device = "Extender" }, {}), "four", error)
assert(not other.receive("ir four 202 PULSE " .. data .. "\n") and #codes == 5)
assert(Peer.z2io({ protocol = 3 }) and not Peer.z2io({ protocol = 2 }) and not Peer.z2io(nil))
function C4:GetDevices()
  return { [61] = { driverFileName = file, deviceName = "Module", roomName = "Den" } }
end
C4.GetRoomID = nil
assert(IO.discover({})[file .. "/61"].kind == "z2io" and not next(IO.discover({}, { z2io = true })))
