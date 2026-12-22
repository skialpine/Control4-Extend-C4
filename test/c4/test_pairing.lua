-- Exercise both pairing roles with synthetic identity material and no sockets.
-- TLS itself, certificate issuance and controller file protection need hardware.
require("c4_shim")
require("lib.utils")
local client, listener = "192.0.2.1", "192.0.2.2"
local setup, secure = 48363, 48362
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
package.loaded["c4.identity"] = function(address)
  return {
    address = address,
    trust = "-----BEGIN CERTIFICATE-----\nfixture\n-----END CERTIFICATE-----\n",
    cert = "listener",
    secret = "fixture",
    expiry = os.time() + 172800,
  }
end
function C4:CreateTLSServer(port, delimiter, _, _, _, cert, secret)
  assert(port == secure and cert == "listener" and secret == "fixture")
  return self:CreateServer(port, delimiter, false)
end
local options = C4.NetPortOptions
function C4:NetPortOptions(id, port, protocol, config)
  if port == secure then
    assert(protocol == "SSL" and config.VERIFY_MODE == "peer")
    assert(FileRead((config.CACERTFILE:gsub("^%./", ""))) == package.loaded["c4.identity"]().trust)
  end
  options(self, id, port, protocol, config)
end

local connector = require("c4.connector")
local receiver = require("c4.receiver")
local commands = receiver.commands
local store = require("lib.persist")
local originId = C4:Hash("SHA256", "fixture", { return_encoding = "HEX" })
local mappings = "ImportedLights/" .. originId
store:set(mappings, { ["lamp/1/2"] = 42 })
store:set("ConnectorIdentity", { root = "old", address = listener, token = "old" }, true)
store:set("ProjectIdentity", { trust = "old", peer = client, origin = originId }, true)
ShimPersistLand()
connector.start()
EC.Resume()
assert(not receiver.paired() and not servers[secure] and not servers[setup] and status == "Not paired")
local function compare()
  commands.Enroll({ LOCAL_ADDRESS = listener, ADDRESS = client })
  assert(servers[setup] and not servers[secure])
  EC.Request({ ADDRESS = listener })
  OnConnectionStatusChanged(6002, setup, "ONLINE")
  local request = frames[#frames].data
  local raw = assert(request:match("^pair2 (%x+\n)$"))
  assert(#raw == 65)
  local count = #responses
  OnServerDataIn(1, raw, client)
  assert(#responses == count)
  ReceivedFromNetwork(6002, setup, "-----BEGIN CERTIFICATE-----|old|-----END CERTIFICATE-----|\n")
  assert(status == "Waiting for approval")
  OnServerDataIn(1, request, client)
  local check = assert(status:match("^Compare (%x+)$"))
  ReceivedFromNetwork(6002, setup, responses[#responses].data)
  assert(status == "Compare " .. check)
  return { CHECK = check }
end

local page = require("lib.ui.page")
local request, response
function C4:Base64Decode()
  return JSON:encode(request)
end
function page.send(_, data)
  response = data
end
local function cancel(share)
  request = { request = "cancel", action = "cancel", share = share }
  response = nil
  UIR.EXTEND_SETUP({})
  return assert(response)
end

local check = compare()
commands.Approve({ CHECK = "different" })
EC.Approve({ CHECK = "different" })
assert(not servers[secure] and #frames == 1 and not receiver.paired())
assert(cancel(false).error and servers[setup])
assert(cancel(true).sent)
assert(cancel(false).sent)
commands.Approve(check)
EC.Approve(check)
assert(not servers[setup] and not servers[secure] and not receiver.paired())

-- Let the listener expire before a peer arrives.
commands.Enroll({ LOCAL_ADDRESS = listener, ADDRESS = client })
ShimFireTimers("Deadline")
assert(status == "Pairing timed out" and not servers[setup] and not receiver.paired())
EC.Request({ ADDRESS = listener })
ShimFireTimers("Deadline")
assert(status == "Request expired")

check = compare()
commands.Approve(check)
assert(servers[secure] and not servers[setup] and not receiver.paired())
local sent = #responses
OnServerDataIn(2, "incorrect\n", client)
assert(#responses == sent and not receiver.paired())
EC.Approve(check)

local project
function C4:GetProjectItems(filter, limit, tags)
  assert(filter == "LOCATIONS" and limit == "LIMIT_DEVICE_DATA" and tags == "NO_ROOT_TAGS")
  return "<item><id>1</id><name>" .. project .. "</name><type>1</type><dealer>Private</dealer></item>"
end
Properties["Driver Version"] = "fixture"
local function authenticate()
  OnConnectionStatusChanged(6001, secure, "ONLINE")
  local token = frames[#frames]
  assert(token.port == secure)
  OnServerDataIn(2, token.data, client)
  assert(responses[#responses].data:match("^confirmed "))
  ReceivedFromNetwork(6001, secure, responses[#responses].data)
  local origin = frames[#frames].data
  assert(origin:match("^origin "))
  project = "Study &amp; Loft"
  OnServerDataIn(2, origin, client)
  local info = responses[#responses - 1].data
  assert(info:match("^info ") and not info:find("Private"))
  project = "Annex"
  ReceivedFromNetwork(6001, secure, info)
  request = { request = "view" }
  UIR.EXTEND_SETUP({})
  local link = response.link
  assert(link.online and link.server == listener and link.port == secure)
  assert(link.peer.name == "Study & Loft" and link.peer.device == C4:GetDeviceID())
  assert(link.peer.driver == "fixture" and link.peer.protocol == 2 and link.peer.os == C4:GetVersionInfo().version)
  OnServerDataIn(2, frames[#frames].data, client)
  local other = receiver.connection()
  assert(other.online and other.peer.name == "Annex" and other.address == client)
  assert(receiver.paired().origin == originId and store:get(mappings)["lamp/1/2"] == 42)
  assert(receiver.paired() and responses[#responses].data:match("^browse "))
  ReceivedFromNetwork(6001, secure, responses[#responses].data)
  assert(frames[#frames].data:match("^catalog "))
  OnServerDataIn(2, frames[#frames].data, client)
  assert(UIR.EXTEND_HAS_CATALOG() == "<catalog>yes</catalog>")
end
authenticate()
assert(cancel(false).error and cancel(true).error and servers[secure])
OnServerConnectionStatusChanged(2, nil, "OFFLINE")
assert(not receiver.connection().online and not receiver.connection().peer)
-- The destination can take longer than the first few retries to restart.
for _ = 1, 5 do
  OnConnectionStatusChanged(6001, secure, "OFFLINE")
  ShimFireTimers("PeerRetry")
  assert(status == "Connecting", status)
end
authenticate()
ShimPersistLand()
connector.destroy()
assert(not servers[secure])
connector.start()
EC.Resume()
authenticate()

-- A controller can deliver messages sent close together as one chunk, on either side.
OnServerConnectionStatusChanged(2, nil, "OFFLINE")
OnConnectionStatusChanged(6001, secure, "OFFLINE")
ShimFireTimers("PeerRetry")
OnConnectionStatusChanged(6001, secure, "ONLINE")
OnServerDataIn(2, frames[#frames].data, client)
ReceivedFromNetwork(6001, secure, responses[#responses].data)
OnServerDataIn(2, frames[#frames].data, client)
ReceivedFromNetwork(6001, secure, responses[#responses - 1].data .. responses[#responses].data)
assert(frames[#frames - 1].data:match("^info ") and frames[#frames].data:match("^catalog "))
OnServerDataIn(2, frames[#frames - 1].data .. frames[#frames].data, client)
assert(receiver.connection().peer and UIR.EXTEND_HAS_CATALOG() == "<catalog>yes</catalog>")

-- Rehearse two complete renewal cycles. Advance to each scheduled renewal
-- boundary without waiting for the wall clock or issuing any light commands.
local now = os.time
for _ = 1, 2 do
  ShimPersistLand()
  local previous = receiver.paired()
  local boundary = previous.expiry - 86400
  os.time = function()
    return boundary
  end
  ShimFireTimers("Renew")
  assert(not servers[secure] and UIR.EXTEND_HAS_CATALOG() ~= "<catalog>yes</catalog>")
  OnConnectionStatusChanged(6001, secure, "OFFLINE")
  ShimFireTimers("Restore")
  assert(servers[secure] and not servers[setup])
  ShimFireTimers("PeerRetry")
  authenticate()
  ShimPersistLand()
  local current = receiver.paired()
  assert(current.trust == previous.trust and current.expiry > previous.expiry)
  assert(current.expected == previous.expected and current.origin == previous.origin)
end
-- Reject a replacement on startup, then keep the last usable certificate
-- only until its actual expiry. No failed candidate may replace the saved key.
local prior = receiver.paired()
local create = C4.CreateTLSServer
local attempts = 0
function C4:CreateTLSServer(...)
  attempts = attempts + 1
  if attempts ~= 2 then
    return false, "certificate rejected"
  end
  return create(self, ...)
end
local clock = prior.expiry - 86400
os.time = function()
  return clock
end
ShimFireTimers("Renew")
OnConnectionStatusChanged(6001, secure, "OFFLINE")
ShimFireTimers("Restore")
ShimPersistLand()
assert(receiver.paired().expiry == prior.expiry, "rejected identity persisted")
assert(attempts == 2 and servers[secure] and not servers[setup])
assert(status:find("Using the previous certificate", 1, true))
ShimFireTimers("PeerRetry")
authenticate()
assert(status:find("previous certificate", 1, true) and response.status == status, status)
clock = prior.expiry
ShimFireTimers("Renew")
ShimFireTimers("Restore")
assert(attempts == 3 and not servers[secure] and not servers[setup])
assert(status:find("Certificate expired", 1, true) and UIR.EXTEND_HAS_CATALOG() ~= "<catalog>yes</catalog>")
assert(receiver.paired().expiry == prior.expiry)
C4.CreateTLSServer = create
os.time = now
commands.Forget()
EC.Forget()
ShimPersistLand()
connector.destroy()
connector.start()
assert(not receiver.paired() and not servers[secure] and status == "Not paired")
connector.destroy()
