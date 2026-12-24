-- Several Connectors in one project: each has its own port and its own remote controller.
-- One process plays both ends of a pairing. The neighbors are simulated answers.
require("c4_shim")
require("lib.utils")
local client, listener = "192.0.2.1", "192.0.2.2"
local setup = 48363
local servers, responses = ShimServers()
local frames = ShimSentFrames()
local status
function UpdateProperty(name, value)
  Properties[name] = value
  if name == "Driver Status" then
    status = value
  end
end
function C4:GetUniqueMAC()
  return "fixture"
end
local origin = C4:Hash("SHA256", "fixture", { return_encoding = "HEX" })
local pem = "-----BEGIN CERTIFICATE-----\nfixture\n-----END CERTIFICATE-----\n"
package.loaded["c4.identity"] = function(address)
  return { address = address, trust = pem, cert = "listener", secret = "fixture", expiry = os.time() + 172800 }
end
function C4:CreateTLSServer(port, delimiter)
  return self:CreateServer(port, delimiter, false)
end
local authority
local options = C4.NetPortOptions
function C4:NetPortOptions(id, port, protocol, config)
  if protocol == "SSL" then
    authority = FileRead((config.CACERTFILE:gsub("^%./", "")))
  end
  options(self, id, port, protocol, config)
end

-- Neighbors by device ID: { address, origin, port }, or false when one can't be asked.
local file = "Extend.ProjectConnector.c4z"
local neighbors = {}
local devices = C4.GetDevices
function C4:GetDevices(filter)
  if filter.C4iNames == "Extend.Light.c4z" then
    return { [70] = { driverFileName = "Extend.Light.c4z", deviceName = "Lamp" } }
  end
  if filter.C4iNames ~= file then
    return devices(self, filter)
  end
  local found = { [self:GetDeviceID()] = { driverFileName = file, deviceName = "This one" } }
  for id in pairs(neighbors) do
    found[id] = { driverFileName = file, deviceName = "Connector " .. id }
  end
  return found
end
function GetDeviceProperties()
  return { ["Driver Status"] = require("c4.light_link").connected.writable }
end
local Links = require("c4.links")
function SendUIRequest(id, request, params)
  local neighbor = neighbors[id]
  if request ~= "EXTEND_LINK" or not neighbor then
    return ""
  end
  local own = UIR.EXTEND_LINK
  Links.register(function()
    return neighbor
  end)
  local answer = UIR.EXTEND_LINK(params)
  UIR.EXTEND_LINK = own
  return answer
end

local connector = require("c4.connector")
local receiver = require("c4.receiver")
local store = require("lib.persist")
local page = require("lib.ui.page")
local request, response
function C4:Base64Decode()
  return JSON:encode(request)
end
function page.send(_, data)
  response = data
end
local function ask(share, action, address, check)
  request = { request = "fixture", share = share, action = action, address = address, check = check }
  response = nil
  UIR.EXTEND_SETUP({})
  return assert(response)
end
connector.start()

-- An unpaired Connector does not claim lights that another Connector receives.
assert(ask(false).paired)
neighbors[900] = { address = "192.0.2.9", origin = "other", port = 48362 }
assert(not ask(false).paired and not ask(false).host)
assert(Links.receiving())

-- One Connector per remote controller, whichever way that link shares.
neighbors[900].address = client
assert(ask(false, "enroll", client).error:find("Connector 900 is already paired", 1, true))
assert(ask(true, "request", client).error:find("Connector 900 is already paired", 1, true))
neighbors[900] = { address = client }
assert(not Links.receiving() and ask(false, "enroll", client).error)
neighbors[900] = false
assert(ask(false, "enroll", client).error:find("Could not check", 1, true) and not servers[setup])

-- Ports: skip the neighbors' and the pairing port.
neighbors = { [900] = { address = "192.0.2.9", port = 48362 }, [901] = { address = "192.0.2.8", port = 48364 } }
assert(Links.port() == 48365)
neighbors[901] = nil
local port = 48364
local function pair(tampered)
  receiver.commands.Enroll({ LOCAL_ADDRESS = listener, ADDRESS = client })
  assert(servers[setup], status)
  EC.Request({ ADDRESS = listener })
  OnConnectionStatusChanged(6002, setup, "ONLINE")
  OnServerDataIn(1, frames[#frames].data, client)
  local check = assert(status:match("^Compare (%x+)$"))
  local reply = responses[#responses].data
  if tampered then
    reply = reply:gsub(port .. "\n$", (port + 1) .. "\n")
  end
  ReceivedFromNetwork(6002, setup, reply)
  -- Both ends show the same code only if the port arrived unchanged.
  assert(status:match("^Compare %x+$") and (status == "Compare " .. check) == not tampered)
  if tampered then
    receiver.cancel()
    return EC.Clear()
  end
  receiver.commands.Approve({ CHECK = check })
  EC.Approve({ CHECK = check })
end
local function authenticate()
  OnConnectionStatusChanged(6001, port, "ONLINE")
  assert(frames[#frames].port == port)
  OnServerDataIn(2, frames[#frames].data, client)
  ReceivedFromNetwork(6001, port, responses[#responses].data)
  OnServerDataIn(2, frames[#frames].data, client)
end
pair(true)
pair()
assert(servers[port] and not servers[48362] and authority == pem)

-- The controller's identity is checked too, since its address can change.
neighbors[900].origin = origin
authenticate()
assert(status:find("Connector 900 is already paired", 1, true) and not servers[port] and not receiver.paired())
neighbors[900].origin = "other"
EC.Forget()
ShimPersistLand()

pair()
authenticate()
assert(receiver.paired().port == port and receiver.connection().port == port and receiver.connection().online)
ShimPersistLand()
assert(store:get("ConnectorIdentity", nil, true).port == port)

-- A neighbor asking this one learns its port, and that the controller is taken by address or origin.
local function hash(value)
  return C4:Hash("SHA256", value, { return_encoding = "HEX" })
end
assert(UIR.EXTEND_LINK({ ADDRESS = hash("192.0.2.7"), ORIGIN = "" }):find("other", 1, true))
assert(UIR.EXTEND_LINK({ ADDRESS = hash(listener), ORIGIN = "" }):find("same", 1, true))

-- Both ends keep the port across a restart and a renewed certificate.
connector.destroy()
assert(not servers[port])
connector.start()
EC.Resume()
assert(servers[port] and not servers[48362])
authenticate()
assert(receiver.connection().online)
local now, boundary = os.time, receiver.paired().expiry - 86400
os.time = function()
  return boundary
end
ShimFireTimers("Renew")
ShimFireTimers("Restore")
os.time = now
assert(servers[port] and receiver.paired().port == port)
connector.destroy()

-- A pairing saved before ports were recorded keeps the usual one.
local record = store:get("ProjectIdentity", nil, true)
record.port = nil
store:set("ProjectIdentity", record, true)
ShimPersistLand()
connector.start()
assert(servers[48362] and not servers[port])
connector.destroy()
