-- The controllers offered for pairing come from Director's own discovery list.
require("c4_shim")
require("lib.utils")
local Controllers = require("c4.controllers")
function C4:GetControllerNetworkAddress()
  return "192.0.2.1"
end
-- 40 is a second controller of this project. 41 is a driver that connects to the original one.
function C4:GetDevices(filter)
  local files = { ["40"] = "control4_ea1.c4i", ["41"] = "example.c4z" }
  local file = files[filter.DeviceIds]
  return file and { [tonumber(filter.DeviceIds)] = { driverFileName = file } } or {}
end
local function entry(address, kind, model, id)
  return "<sddpdevice><address>"
    .. address
    .. "</address><deviceid>"
    .. (id or 0)
    .. "</deviceid><devicetype>c4:"
    .. kind
    .. "</devicetype><driver>"
    .. kind
    .. ".c4i</driver><model>"
    .. model
    .. "</model></sddpdevice>"
end
local answer = '<c4soap name="GetSDDPDevices" result="1"><sddpdevices>'
  .. entry("192.0.2.1", "control4_core5", "C4-CORE5", 9)
  .. entry("192.0.2.4", "control4_hc800_homecontroller", "C4-HC800", 41)
  .. entry("192.0.2.3", "control4_core1", "C4-CORE1")
  .. entry("192.0.2.5", "control4_ea1", "C4-EA1", 40)
  .. entry("192.0.2.6", "control4_sr260", "C4-SR260")
  .. entry("192.0.2.7", "example_tv", "TV")
  .. entry("not an address", "control4_ca1", "C4-CA1")
  .. "</sddpdevices></c4soap>\0"

local client, closed
function C4:CreateTCPClient()
  client, closed = { handlers = {} }, 0
  for _, name in ipairs({ "OnConnect", "OnRead", "OnError" }) do
    client[name] = function(self, callback)
      self.handlers[name] = callback
      return self
    end
  end
  function client:Write(data)
    self.sent = data
  end
  function client:ReadUntil(mark)
    assert(mark == "\0")
  end
  function client:Close()
    closed = closed + 1
  end
  function client:Connect(address, port)
    assert(address == "127.0.0.1" and port == 5020)
  end
  return client
end
local answers
local function find()
  answers = {}
  Controllers.find(function(list)
    answers[#answers + 1] = list
  end)
end

find()
client.handlers.OnConnect(client)
assert(client.sent:find('name="GetSDDPDevices"', 1, true) and client.sent:sub(-1) == "\0")
client.handlers.OnRead(client, answer)
local list = assert(answers[1])
assert(#list == 2, #list)
assert(list[1].model == "CORE1" and list[1].address == "192.0.2.3")
assert(list[2].model == "HC800" and list[2].address == "192.0.2.4")
-- A late timeout or error adds nothing.
ShimFireTimers("Controllers " .. tostring(client))
client.handlers.OnError(client, 1, "late")
assert(#answers == 1 and closed == 1)

-- Without an answer the page still gets an empty list, so an address can be typed.
find()
ShimFireTimers("Controllers " .. tostring(client))
assert(#answers == 1 and #answers[1] == 0 and closed == 1)
find()
client.handlers.OnError(client, 61, "refused")
assert(#answers == 1 and #answers[1] == 0)
find()
client.handlers.OnRead(client, '<c4soap name="GetSDDPDevices" result="0"/>\0')
assert(#answers[1] == 0)

-- Two pages can ask at once, and each request keeps its own time limit.
find()
local first = client
find()
client.handlers.OnError(client, 61, "refused")
ShimFireTimers("Controllers " .. tostring(first))
assert(#answers == 2)
