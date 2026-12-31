require("c4_shim")
local ssl = require("openssl")
function C4:GenerateCSR_RSA(hash, bits, subject)
  local name = ssl.x509.name.new({ { CN = assert(subject:match("^/CN=(.+)$")) } })
  local key = ssl.pkey.new("rsa", bits)
  local req = ssl.x509.req.new(name, key, hash:lower())
  return req:export("pem"), req:public():export("pem"), key:export("pem")
end
local issue = require("c4.identity")
local first = issue("192.0.2.2")
local nextIdentity = issue(first.address, first)
assert(first.trust == nextIdentity.trust and first.secret ~= nextIdentity.secret)
local function client(authority)
  local csr, _, key = C4:GenerateCSR_RSA("SHA256", 2048, "/CN=client")
  local cert = assert(ssl.x509.new(4, ssl.x509.req.read(csr)))
  cert:validat(os.time() - 60, os.time() + 3600)
  local function ext(name, value, critical)
    return assert(
      ssl.x509.extension.new_extension({ object = name, value = value, critical = critical or false }, true)
    )
  end
  assert(cert:extensions({
    ext("basicConstraints", "CA:FALSE", true),
    ext("keyUsage", "digitalSignature", true),
    ext("extendedKeyUsage", "clientAuth"),
  }))
  assert(cert:sign(ssl.pkey.read(authority.caKey, true), ssl.x509.read(authority.trust), "sha256"))
  return cert:export("pem"), key
end
local other = issue(first.address)
local good, goodKey = client(first)
local bad, badKey = client(other)
local tls = require("c4.certificates")
C4:FileSetDir("C4Z")
FileWrite("input.pem", goodKey, true)
local profile = assert(tls.profile(tls.mutual, nil, {
  ca = tls.input(first.trust, "ca"),
  cert = tls.input(good, "cert"),
  key = tls.input("input.pem", "key"),
}))
assert(tls.save(profile))
local options = tls.options(profile)
for _, path in pairs(options) do
  C4:FileDelete((path:gsub("^%./", "")))
end
ShimPersistLand()
package.loaded["c4.certificates"] = nil
tls = require("c4.certificates")
local restored = tls.options(assert(tls.profile(tls.mutual)))
assert(not tls.profile(tls.mutual, nil, { key = badKey }))
assert(not tls.profile(tls.mutual, nil, { ca = other.trust }))
local server = { ca = first.trust, cert = first.cert, key = first.secret }
assert(tls.profile(tls.mutual, first.address, server))
assert(not tls.profile(tls.mutual, "192.0.2.3", server))
local function read(path)
  return assert(FileRead((path:gsub("^%./", ""))))
end
for path, pem in pairs({
  root = read(restored.CACERTFILE),
  initial = first.cert,
  renewed = nextIdentity.cert,
  client = read(restored.CERTIFICATE),
  clientKey = read(restored.PRIVATE_KEY),
  serverKey = first.secret,
  other = other.trust,
  foreign = bad,
  foreignKey = badKey,
}) do
  local file = assert(io.open(path, "w"))
  file:write(pem)
  file:close()
end
-- Run the real property and action handlers for each role independently.
local pairing = require("c4.pairing")
local connector = require("c4.connector")
local receiver = require("c4.receiver")
function UpdateProperty(name, value)
  Properties[name] = value
end
Properties["Certificate Mode"] = "Automatic"
local function apply(cert, key)
  OPC.Certificate_Mode(tls.mutual)
  OPC.CA_Certificate(first.trust)
  OPC.Local_Certificate(cert)
  OPC.Local_Private_Key(key)
  assert(Properties["Local Private Key"] == "" and OPC.suppressDebug["Local Private Key"])
  EC.ApplyCertificates()
end
assert(tls.save({}))
local function forget(share)
  local persist = require("lib.persist")
  persist:set("ImportedLights/fixture", { ["lamp/1/2"] = 42 })
  local page = require("lib.ui.page")
  local request, response
  function page.send(_, data)
    response = data
  end
  local decode = C4.Base64Decode
  function C4:Base64Decode()
    return JSON:encode(request)
  end
  local function call(action, check)
    request = { request = "fixture", share = share, action = action, check = check }
    response = nil
    UIR.EXTEND_SETUP({})
    return assert(response)
  end
  local reference = assert(call().link.reference)
  assert(call("forget", "stale").error)
  assert(call("forget", reference).sent)
  assert(call("forget", reference).error)
  connector.destroy()
  ShimPersistLand()
  connector.start()
  assert(not call().paired)
  assert(not pairing.read("ConnectorIdentity") and not receiver.paired())
  assert(persist:get("ImportedLights/fixture")["lamp/1/2"] == 42)
  for kind, field in pairs(tls.fields) do
    assert(not C4:FileExists(field.file) and not persist:get(field.key, nil, true), kind)
  end
  connector.destroy()
  C4.Base64Decode = decode
end
local verifyMode, reject, listening
function C4:CreateTLSServer(port, delim, options, verify, _, cert, key, _, ca)
  local expected = cert == nextIdentity.cert and nextIdentity or first
  assert(cert == expected.cert and key == expected.secret and ca == expected.trust)
  if reject and verify == 6 then
    return false
  end
  verifyMode, listening = verify, cert
  return self:CreateServer(port, delim, false)
end
local token = "fixture"
first.peer, first.origin, first.expected = "192.0.2.1", "abcd", C4:Hash("SHA256", token, { return_encoding = "HEX" })
local function confirmServer(origin)
  OnServerDataIn(1, token, first.peer)
  local responses = select(2, ShimServers())
  local session = assert(responses[#responses].data:match("^confirmed (%S+)"))
  OnServerDataIn(1, "origin " .. session .. " " .. (origin or first.origin) .. "\n", first.peer)
end
pairing.save("ProjectIdentity", first)
local servers = ShimServers()
gInitialized = true -- Match OnDriverLateInit before calling the connector directly.
connector.start()
assert(verifyMode == 1)
apply(good, goodKey)
assert(Properties["Certificate Status"]:find("server certificate", 1, true))
assert(not receiver.paired().mode and verifyMode == 1 and servers[48362])
apply(first.cert, badKey)
assert(
  Properties["Certificate Status"]:find("matching the local certificate", 1, true),
  Properties["Certificate Status"]
)
assert(not receiver.paired().mode and verifyMode == 1 and servers[48362])
OPC.Local_Private_Key(first.secret)
reject = true
EC.ApplyCertificates()
assert(not receiver.paired().mode and verifyMode == 1 and servers[48362])
reject = false
EC.ApplyCertificates()
assert(not receiver.paired().mode, "unverified listener replaced saved settings")
confirmServer("ffff")
assert(not receiver.paired().mode and not tls.profile(tls.mutual, first.address))
ShimFireTimers("Deadline")
assert(not servers[48362] and not receiver.paired().mode)
assert(Properties["Certificate Status"]:find("Reconnect with saved certificates", 1, true))
EC.ReconnectSaved()
assert(servers[48362] and verifyMode == 1 and Properties["Certificate Mode"] == tls.automatic)
apply(first.cert, first.secret)
confirmServer()
assert(verifyMode == 6 and receiver.paired().mode == tls.mutual)
assert(Properties["Certificate Status"]:find("Check Driver Status", 1, true))
apply(nextIdentity.cert, nextIdentity.secret)
assert(listening == nextIdentity.cert)
assert(tls.profile(tls.mutual, first.address).cert == first.cert)
confirmServer()
connector.destroy()
ShimPersistLand()
verifyMode, listening = nil, nil
connector.start()
assert(listening == nextIdentity.cert)
assert(verifyMode == 6 and Properties["Certificate Status"]:find("Check Driver Status", 1, true))
assert(receiver.paired().origin == first.origin and receiver.paired().expected == first.expected)
local now = os.time
os.time = function()
  return nextIdentity.expiry
end
ShimFireTimers("CustomExpiry")
assert(not servers[48362] and receiver.paired().mode == tls.mutual)
os.time = now
OPC.Certificate_Mode(tls.automatic)
EC.ApplyCertificates()
confirmServer()
assert(verifyMode == 1 and servers[48362] and not receiver.paired().mode)
apply(first.cert, first.secret)
forget(false)

local config, link
local kept = {}
function C4:GetUniqueMAC()
  return "fixture"
end
local function confirmClient()
  OnConnectionStatusChanged(link, 48362, "ONLINE")
  ReceivedFromNetwork(link, 48362, "confirmed session\n")
  ReceivedFromNetwork(link, 48362, 'info session {"device":42}\n')
end
-- Director keeps the options from a connection's first use, as observed on OS 3.4.3.
function C4:NetPortOptions(id, _, protocol, options)
  assert(protocol == "SSL" and options.VERIFY_MODE == "peer")
  kept[id] = kept[id] or options
  config, link = kept[id], id
end
pairing.save("ConnectorIdentity", { address = first.address, token = "fixture", root = first.trust:gsub("\n", "|") })
connector.start()
EC.Resume()
assert(config and not config.PRIVATE_KEY)
apply(good, goodKey)
assert(not pairing.read("ConnectorIdentity").mode)
confirmClient()
assert(pairing.read("ConnectorIdentity").mode == tls.mutual)
-- This candidate is valid locally but the peer rejects its issuing authority.
OPC.CA_Certificate(other.trust)
OPC.Local_Certificate(bad)
OPC.Local_Private_Key(badKey)
EC.ApplyCertificates()
assert(read(config.PRIVATE_KEY) == badKey)
assert(tls.profile(tls.mutual).key == goodKey)
OnConnectionStatusChanged(link, 48362, "OFFLINE")
config = nil
ShimFireTimers("PeerRetry", "PeerRestore")
assert(not config and tls.profile(tls.mutual).key == goodKey)
assert(not C4:FileExists(tls.fields.key.file))
EC.ApplyCertificates()
OnConnectionStatusChanged(link, 48362, "ONLINE")
ReceivedFromNetwork(link, 48362, "confirmed new\n")
ReceivedFromNetwork(link, 48362, 'info stale {"device":42}\n')
assert(ShimSentFrames()[#ShimSentFrames()].data:match("^origin new "))
ShimFireTimers("Deadline")
assert(tls.profile(tls.mutual).key == goodKey and not C4:FileExists(tls.fields.key.file))
EC.ApplyCertificates()
assert(read(config.PRIVATE_KEY) == badKey)
EC.ReconnectSaved()
assert(read(config.PRIVATE_KEY) == goodKey and read(config.CERTIFICATE) == good)
apply(bad, badKey)
assert(read(config.PRIVATE_KEY) == goodKey)
OPC.CA_Certificate(other.trust)
EC.ApplyCertificates()
assert(read(config.PRIVATE_KEY) == badKey)
connector.destroy()
ShimPersistLand()
connector.start()
EC.Resume()
assert(read(config.PRIVATE_KEY) == goodKey and read(config.CERTIFICATE) == good)
assert(pairing.read("ConnectorIdentity").token == "fixture")
-- An installer can accidentally paste the destination's certificate and
-- matching key on the client. Keep the working connection and saved client.
local working = config
OPC.Local_Certificate(first.cert)
EC.ApplyCertificates()
assert(Properties["Certificate Status"]:find("client certificate", 1, true))
assert(config == working)
apply(first.cert, first.secret)
assert(Properties["Certificate Status"]:find("client certificate", 1, true))
assert(config == working, "server credentials replaced the client connection")
assert(read(config.CERTIFICATE) == good and read(config.PRIVATE_KEY) == goodKey)
connector.destroy()
assert(not C4:FileExists(tls.fields.key.file))
ShimPersistLand()
connector.start()
EC.Resume()
assert(read(config.PRIVATE_KEY) == goodKey)
os.time = function()
  return now() + 3601
end
ShimFireTimers("CustomExpiry")
assert(Properties["Driver Status"]:find("expired") and not C4:FileExists(tls.fields.key.file))
config = nil
EC.Resume()
assert(not config and pairing.read("ConnectorIdentity").mode == tls.mutual)
-- The status after a restart names the dates, not the authority.
assert(Properties["Driver Status"]:find("has expired", 1, true), Properties["Driver Status"])
os.time = now
OPC.Certificate_Mode("Custom server")
EC.ApplyCertificates()
confirmClient()
assert(not config.PRIVATE_KEY and not config.CERTIFICATE and read(config.CACERTFILE) == first.trust)
assert(not C4:FileExists(tls.fields.key.file))
apply(good, goodKey)
forget(true)
