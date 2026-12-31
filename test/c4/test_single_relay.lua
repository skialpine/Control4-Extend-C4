-- One contact or relay of any brand, through Extend Relay, which takes its connections from its original.
require("c4_shim")
require("lib.utils")
local IO = require("c4.wireless_io")
local Relay = require("c4.relay_link")
local Catalog = require("c4.catalog")
local Peer = require("c4.peer")
C4.GetRoomID = nil
local devices = {
  [70] = { driverFileName = "relaysingle_some gate.c4i", deviceName = "Gate", roomName = "Yard" },
  [71] = { driverFileName = "contactsingle_doorcontactsensor_c4.c4i", deviceName = "Door", roomName = "Hall" },
  [72] = { driverFileName = "garagedoor_relay_control.c4z", deviceName = "Garage", roomName = "Garage" },
}
function C4:GetDevices()
  return devices
end
local gate, door = "single-relay:relaysingle_some_gate.c4i/70", "sensor:contactsingle_doorcontactsensor_c4.c4i/71"
local found = IO.discover({})
assert(found[gate].name == "Gate" and found[gate].labels.room == "Yard" and found[gate].command)
assert(found[door].kind == "sensor" and not found[door].command)
local count = 0
for key, channel in pairs(found) do
  count = count + 1
  assert(IO.kindOf(key) == channel.kind and Catalog.packageFor(channel.kind) == "Extend.Relay.c4z")
  assert(Catalog.key({ key, "Yard", "x", false, false, channel.kind }) == key)
end
assert(count == 2, "other devices are left out")
-- An earlier Connector rejects a list with a kind it doesn't know.
assert(not next(IO.discover({}, { sensor = true, ["single-relay"] = true })) and not Peer.single({ protocol = 4 }))
assert(IO.kindOf("cardaccess_wirelessrelay.c4i/9") == "relay" and not IO.kindOf("dimmer:x.c4z/1/2"))

local vars = { [70] = { [1000] = "0", [1002] = "1" }, [71] = { [1000] = "1", [1002] = "1" } }
function C4:GetVariable(id, variable)
  return vars[id][variable]
end
local sent, ordered, fired, shown, added = {}, {}, {}, nil, {}
function C4:SendToProxy(port, command)
  sent[#sent + 1] = port .. " " .. command
end
function C4:SendToDevice(id, command)
  ordered[#ordered + 1] = id .. " " .. command
end
function C4:FireEventByID(id)
  fired[#fired + 1] = id
end
function C4:AddDynamicBinding(id, _, provider, name, class)
  added[id] = (provider and "" or "from ") .. name .. " " .. class
end
local scale = {}
function C4:SetPropertyAttribs(name, value)
  scale[name] = value
end
function UpdateProperty(_, value)
  shown = value
end
local function connect(key, tag)
  local child, server = Relay.new(), nil
  local receive = child.connectPorts(tag, function(frame)
    assert(server.receive(frame))
  end, found[key].command ~= nil, key)
  server = Relay.open(found[key], tag, function(frame)
    assert(receive(frame))
  end)
  server.offer()
  return child, server
end

-- The relay's state is on both connections. Connecting switches nothing and runs no event.
local child, server = connect(gate, "one")
assert(added[10] == "Contact Sensor CONTACT_SENSOR" and added[11] == "Relay RELAY" and not added[100])
assert(added[71] == "from Opened Button Link BUTTON_LINK" and added[72] == "from Closed Button Link BUTTON_LINK")
assert(scale["Temperature Scale"] == 1 and scale["Invert Relay"] == 0, "there is no temperature")
table.sort(sent)
assert(table.concat(sent, ",") == "10 STATE_OPENED,11 STATE_OPENED" and #fired == 0 and #ordered == 0)
assert(shown == "Connected")
assert(RFP[11](11, "CLOSE") and RFP[11](11, "TOGGLE") and not RFP[10])
assert(ordered[1] == "70 CLOSE" and ordered[2] == "70 TOGGLE" and not server.receive("relay one 10 close\n"))

-- A change runs its event once and presses its button link.
sent, vars[70][1000] = {}, "1"
OnDeviceEvent(70, 2)
assert(#fired == 1 and fired[1] == 2)
local all = table.concat(sent, ",")
assert(all:find("10 CLOSED", 1, true) and all:find("11 CLOSED", 1, true), all)
assert(all:find("72 DO_PUSH,72 DO_CLICK", 1, true) and not all:find("71 ", 1, true), all)

-- It can be shared by itself and on its module's port. Each keeps its own subscription.
local other, second = connect(gate, "two")
other.disconnect()
assert(table.remove(fired) == 1002)
second.close()
OnDeviceEvent(70, 1)
assert(#fired == 2 and fired[2] == 1)

-- A change of state without an event is corrected, and runs none.
vars[70][1000], sent = "1", {}
OnWatchedVariableChanged(70, 1000, "1")
ShimFireTimers("Relay.Settle.70")
assert(#fired == 2 and table.concat(sent, ","):find("11 STATE_CLOSED", 1, true))
-- Nothing is sent to a relay whose state isn't verified.
vars[70][1002] = "False"
assert(not server.receive("relay one 11 open\n") and #ordered == 2)
child.disconnect()
assert(table.remove(fired) == 1002)
server.close()
OnDeviceEvent(70, 2)
assert(#fired == 2)

-- Inverted, it shows and switches the reverse. Turning that on is not a change of the relay.
vars[70][1002], Properties["Invert Relay"], sent, fired = "1", "On", {}, {}
child, server = connect(gate, "four")
assert(table.concat(sent, ","):find("11 STATE_OPENED", 1, true) and scale["Invert Relay"] == 0)
RFP[11](11, "CLOSE")
assert(ordered[#ordered] == "70 OPEN", ordered[#ordered])
vars[70][1000], sent = "0", {}
OnDeviceEvent(70, 1)
assert(#fired == 1 and fired[1] == 2 and table.concat(sent, ","):find("11 CLOSED", 1, true))
Properties["Invert Relay"], sent = "Off", {}
OPC.Invert_Relay()
assert(#fired == 1 and table.concat(sent, ","):find("11 STATE_OPENED", 1, true))
child.disconnect()
server.close()

-- A contact has no relay, and isn't called read only.
Properties["Invert Relay"] = "On"
added, sent = {}, {}
child, server = connect(door, "three")
assert(
  scale["Invert Relay"] == 1 and added[10] and not added[11] and shown == "Connected" and sent[1] == "10 STATE_CLOSED"
)
assert(child:accepts(door) and not child:accepts(gate) and not child:accepts("dimmer:x.c4z/1/2"))
assert(Relay.new():accepts(gate))
child.disconnect()
server.close()

-- The FS1 shares its proxy with other products. Only its own physical driver owns these LEDs.
local fs = "relaysingle_gasfireplaceswitch_c4.c4i"
local key = "single-relay:" .. fs .. "/70"
local device = devices[70]
device.driverFileName = fs
device.protocol = { [69] = { driverFileName = "other.c4z" } }
assert(not IO.discover({})[key].fireplace)
device.protocol[69].driverFileName = "fireplace_control4.c4i"
local original = IO.discover({})[key]
assert(original.fireplace == 69 and original.shows == "C4-FS1-Z")
function C4:GetDeviceVariables(id)
  assert(id == 69)
  return {
    [1050] = { name = "TOP_BUTTON_ON_COLOR", value = "0000ff" },
    [1051] = { name = "TOP_BUTTON_OFF_COLOR", value = "000000" },
    [1052] = { name = "BOTTOM_BUTTON_ON_COLOR", value = "000000" },
    [1053] = { name = "BOTTOM_BUTTON_OFF_COLOR", value = "ff0000" },
  }
end
function C4:SendToDevice(id, command, params)
  ordered[#ordered + 1] = id .. " " .. command .. (params.RGB and " " .. params.RGB or "")
end
function UpdateProperty(name, value)
  Properties[name] = value
end
Properties["Invert Relay"] = "Off"
for _, port in ipairs({ 11, 2 }) do
  sent, fired, ordered, added = {}, {}, {}, {}
  local tag = "button" .. port
  local copy = Relay.new(port == 2 and 5001 or nil)
  local values = require("lib.values")
  values:update("Available", true, "BOOL")
  copy.addConnections(key)
  copy.show()
  assert(values:getValue("Available").value == false and values:getValue("State").value == "Unavailable")
  local source
  local feedback = copy.connectPorts(tag, function(frame)
    assert(source.receive(frame))
  end, true, key)
  source = Relay.open(original, tag, function(frame)
    assert(feedback(frame))
  end)
  assert(not EC.Turn_On())
  vars[70][1000] = "0"
  source.offer()
  assert(#ordered == 0 and #fired == 0 and TC.IS_OFF() and TC.IS_AVAILABLE())
  assert(added[10] and added[71] and added[72] and (added[11] ~= nil) == (port == 11))
  assert(Properties["Top LED On Color"] == "0,0,255")
  assert(not source.receive("led wrong 1 123456\n") and not source.receive("led " .. tag .. " 5 123456\n"))
  OPC.Top_LED_On_Color("1,2,3")
  assert(ordered[1] == "69 SET_TOP_LED_ON 010203" and Properties["Top LED On Color"] == "0,0,255")
  OnWatchedVariableChanged(69, 1050, "010203")
  assert(Properties["Top LED On Color"] == "1,2,3" and #ordered == 1)
  OVC.Bottom_LED_Off_Color("112233")
  assert(ordered[2] == "69 SET_BOTTOM_LED_OFF 112233")
  assert(EC.Turn_On() and ordered[3] == "70 CLOSE" and TC.IS_OFF())
  OnDeviceEvent(70, 2)
  assert(TC.IS_ON() and #ordered == 3 and #fired == 1)
  assert(not feedback("live " .. tag .. " 11 1 1\n"))
  assert(RFP[port](port, "OPEN") and ordered[4] == "70 OPEN")
  if port == 2 then
    assert(RFP[5001](5001, "SELECT") and ordered[5] == "70 TOGGLE")
  end
  source.close()
  local replacement = copy.connectPorts("fresh", error, true, key)
  assert(#fired == 1 and not TC.IS_AVAILABLE())
  assert(values:getValue("Available").value == false and values:getValue("State").value == "Unavailable")
  assert(replacement("base fresh 11 0 1\n") and TC.IS_ON() and #fired == 1)
  copy.disconnect()
  assert(#fired == 2 and fired[2] == 1002)
  assert(not TC.IS_AVAILABLE() and not EC.Toggle() and not OPC.Top_LED_On_Color)
end
