require("c4_shim")
require("lib.utils")
local ioAdapter = require("c4.wireless_io")
local Binary = require("extend.binary")
local Link = require("c4.binary_link")
local sent = {}
function C4:SendToProxy(binding, notification, _, kind)
  assert(kind == "NOTIFY")
  sent[#sent + 1] = { binding, notification }
end

local consumers = {
  [100] = { id = 51, driver = "relaysingle_gasfireplace_c4.c4i" },
  [101] = { id = 52, driver = "relaysingle_gasfireplace_c4.c4i" },
  [202] = { id = 53, driver = "contactsingle_contactswitch_c4.c4i" },
}
function C4:GetBoundConsumerDevices(provider, binding)
  if provider == 50 then
    return { [consumers[binding].id] = "Fixture" }
  end
end
assert(not ioAdapter.subscribe(ioAdapter.wireless, 50, 202, nil, error))
assert(not ioAdapter.subscribe(ioAdapter.wireless, 50, 100, consumers[101], error))
assert(not ioAdapter.subscribe(ioAdapter.wireless, 49, 202, consumers[202], error))
assert(not ioAdapter.subscribe(ioAdapter.wireless, 50, 100, { id = 51, driver = "unknown" }, error))

function C4:GetVariable(id, variable)
  if variable == 1002 then
    return id == 53 and "False" or "1"
  end
  assert(variable == 1000)
  return id == 51 and "1" or "0"
end

local ports = ioAdapter.wireless
local targets = {}
for binding in pairs(ports) do
  targets[binding] = Binary.new(binding)
end
local receive, retire = Link.receiver("first", targets)
local last
local function connect(binding, stream)
  return Binary.stream(
    function(emit)
      return ioAdapter.subscribe(ioAdapter.wireless, 50, binding, consumers[binding], emit)
    end,
    Link.sender(stream, binding, function(frame)
      assert(receive(frame))
      assert(not receive(frame))
      last = frame
    end)
  )
end

assert(not receive("live first 999 1 1\n"))
local first = connect(100, "first")
local second = connect(101, "first")
local contact = connect(202, "first")
assert(#sent == 2)
assert(sent[1][1] == 100 and sent[1][2] == "STATE_CLOSED")
assert(sent[2][1] == 101 and sent[2][2] == "STATE_OPENED")
OnDeviceEvent(52, 2)
OnDeviceEvent(51, 1)
OnDeviceEvent(53, 2)
first()
OnDeviceEvent(51, 2)
OnDeviceEvent(52, 1)
second()
contact()
assert(#sent == 6)
assert(sent[3][1] == 101 and sent[3][2] == "CLOSED")
assert(sent[4][1] == 100 and sent[4][2] == "OPENED")
assert(sent[5][1] == 202 and sent[5][2] == "CLOSED")
assert(sent[6][1] == 101 and sent[6][2] == "OPENED")

local old = receive
local stale = last
retire()
assert(not old("live first 101 3 1\n"))
receive, retire = Link.receiver("fresh", targets)
assert(not receive(stale))
assert(not old("live first 101 3 1\n"))
assert(not receive("live fresh 101 1 1\n"))
local stop = connect(101, "fresh")
assert(#sent == 7 and sent[7][2] == "STATE_OPENED")
OnDeviceEvent(52, 2)
assert(#sent == 8 and sent[8][2] == "CLOSED")
stop()
retire()

-- The two native consumers remain the only command targets.
local module =
  ioAdapter.channel("cardaccess_wirelessrelay.c4i", 50, { room = "Workshop", device = "Test module" }, consumers)
local outputs = {}
function C4:SendToDevice(device, verb)
  outputs[#outputs + 1] = device .. " " .. verb
end
assert(module.command(100, "open") and outputs[1] == "51 OPEN")
assert(module.command(101, "close") and outputs[2] == "52 CLOSE")
assert(module.command(101, "toggle") and outputs[3] == "52 TOGGLE")
assert(not module.command(202, "open") and not module.command(100, "trigger"))
function C4:GetBoundConsumerDevices()
  return { [54] = "Replacement" }
end
assert(not module.command(100, "close") and #outputs == 3)

-- Exercise all eight bindings through the same project link as the wireless module.
local Relay = require("c4.relay_link")
local extender = "control4_contactrelayextender.c4i"
Properties["Driver Status"] = ""
local inputs = {}
local states = {}
function C4:GetBoundConsumerDevices(provider, binding)
  assert(provider == 60)
  return { [inputs[binding].id] = "Fixture" }
end
function C4:GetVariable(id, variable)
  if variable == 1002 then
    return "1"
  end
  return "0"
end
function C4:SendToProxy(binding, notification)
  states[binding] = notification
end
for i = 0, 3 do
  inputs[100 + i] = { id = 71 + i, driver = consumers[100].driver }
  inputs[200 + i] = { id = 81 + i, driver = consumers[202].driver }
end
local channel = ioAdapter.channel(extender, 60, { room = "Workshop", device = "Extender" }, inputs)
local child = Relay.new(channel.kind)
local server
local deliver = child.connectPorts("module", function(frame)
  assert(server.receive(frame))
end)
server = Relay.open(channel, "module", deliver)
server.offer()
assert(#outputs == 3)
for port, input in pairs(inputs) do
  assert(states[port] == "STATE_OPENED")
  OnDeviceEvent(input.id, 2)
  assert(states[port] == "CLOSED")
  if port < 200 then
    local before = #outputs
    assert(not RFP[port](port, "OPEN"))
    assert(server.receive("relay module " .. port .. " open\n"))
    assert(#outputs == before + 1 and outputs[#outputs] == input.id .. " OPEN")
  else
    assert(not RFP[port] and not server.receive("relay module " .. port .. " close\n"))
  end
end
assert(#outputs == 7)
child.disconnect()
server.close()

-- A discovered physical provider is read only, including with a known consumer.
function C4:GetDevices(query)
  if query.C4iNames == extender then
    return { [60] = { driverFileName = extender, deviceName = "Module", roomName = "Studio" } }
  end
  local id = tonumber(query.DeviceIds)
  return { [id] = { driverFileName = id < 80 and consumers[100].driver or consumers[202].driver } }
end
C4.GetRoomID = nil
local physical = ioAdapter.discover({})[extender .. "/60"]
assert(physical.kind == "extender" and not physical.command)
local snapshots = 0
server = Relay.open(physical, "safe", function(frame)
  assert(frame:match("^base safe %d+ 0 0\n$"))
  snapshots = snapshots + 1
end)
server.offer()
assert(snapshots == 8 and not server.receive("relay safe 100 close\n") and #outputs == 7)
server.close()
