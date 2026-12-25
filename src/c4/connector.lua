local tls = require("c4.certificates")
local settings = require("c4.certificate_settings")
local Pairing = require("c4.pairing")
local Links = require("c4.links")
local Peer = require("c4.peer")
local peer
local Receiver = require("c4.receiver")
local Keypad = require("c4.keypad")
local Infrared = require("c4.infrared")
local lights = require("extend.keypad_lights")
local Catalog = require("c4.catalog")
local inventory
local Setup = require("c4.setup")
local metrics = require("c4.performance")
local persist = require("lib.persist")
local slot = "ConnectorIdentity"
local function saved()
  return Pairing.read(slot)
end
local address
local port, active = Links.first, false
-- Director keeps the options of a connection's first use and ignores later ones, but opens the
-- files they name at every connection. So each certificate mode has its own connection.
local bindings = { [tls.automatic] = 6001, [tls.custom] = 6003, [tls.mutual] = 6004 }
local binding = bindings[tls.automatic]
local token, digest, root, joining
local setup = 48363
local certificate = tostring(C4:GetDeviceID()) .. "-extend-connector-root.pem"
local function status(value)
  UpdateProperty("Driver Status", value)
end
local Link = require("c4.light_link")
local Exports = require("extend.exports")
local Server = require("c4.light_server")
local Frames = require("extend.frames")
local ready, stream, source, selected, incoming

local profiles = Catalog.profiles

local client = { read = saved }
local trial
function client.reconnect()
  EC.Clear()
  EC.Resume()
end
function client.apply(_, profile, complete)
  EC.Clear()
  trial = { profile = profile, complete = complete }
  EC.Resume()
end
local function save()
  Pairing.save(slot, { address = address, port = port, token = token, root = root, selected = selected })
end
local function disarm()
  if inventory then
    inventory.close()
    inventory = nil
  end
  if source then
    source.close()
    source = nil
  end
end
local function send(frame)
  C4:SendToNetwork(binding, port, frame)
end
local function identify()
  local origin = C4:Hash("SHA256", C4:GetUniqueMAC(), { return_encoding = "HEX" })
  send("origin " .. stream .. " " .. origin .. "\n")
end
local function subscribe()
  disarm()
  if not ready then
    status("Not paired")
    return
  end
  local channels = selected and Link.discover(profiles) or {}
  local catalog = Exports.new(channels)
  local grant = selected and { [selected] = true } or {}
  inventory = Catalog.server(function()
    local found = require("c4.wireless_io").discover(Link.discover(profiles), not Peer.z2io(peer))
    return Peer.keypads(peer) and Keypad.discover(found) or found
  end, stream, send, selected)
  source = Server.open(catalog, grant, stream, send, grant)
  source.offer()
  status("Connected. Sharing all supported devices")
end
local function clear()
  CancelTimer("CustomExpiry")
  ready, peer, stream = false, nil, nil
  disarm()
  token, digest, root = nil, nil, nil
  if joining then
    joining = false
    C4:NetDisconnect(6002, setup)
  end
  if active then
    active = false
    C4:NetDisconnect(binding, port)
  end
  tls.cleanup()
  if C4:FileExists(certificate) then
    C4:FileDelete(certificate)
  end
  assert(not C4:FileExists(certificate))
end
local retry = require("extend.retry").new("PeerRetry", function()
  EC.Resume()
end)
local function finish(result)
  CancelTimer("PeerRestore")
  CancelTimer("Deadline")
  CancelTimer("Dial")
  if trial then
    trial.complete()
    trial = nil
    if result ~= "Not paired" then
      result = "Certificate check failed. Check trust and apply again."
    end
  end
  local cleared = pcall(clear)
  status(cleared and result or "Cleanup failed")
  local record = cleared and (result == "Timeout" or result == "Offline") and saved()
  if record then
    retry:schedule()
    status(record.mode and "Offline. Check both certificate modes, trust and network access." or "Reconnecting")
  else
    retry:reset()
  end
end
function EC.Clear()
  finish("Stopped")
end
-- An unpaired Connector lets the other project start pairing. Another Connector here can hold the
-- port for a while, so this is repeated.
local function rest()
  Receiver.rest(not (joining or active or saved()))
end
-- Repeat a message to the other project's pairing port until wanted() says that it was answered.
local message
local function dial(target, text, wanted)
  message = text
  C4:CreateNetworkConnection(6002, target, "TCP")
  C4:NetPortOptions(
    6002,
    setup,
    "TCP",
    { DELIMITER = "\n", AUTO_CONNECT = false, MONITOR_CONNECTION = false, KEEP_CONNECTION = false }
  )
  C4:NetConnect(6002, setup)
  SetTimer("Dial", 5000, function()
    C4:NetDisconnect(6002, setup)
    if wanted() then
      dial(target, text, wanted)
    else
      message = nil
    end
  end)
end
local function invite(target)
  if Receiver.waiting() then
    dial(target, Pairing.invite, Receiver.waiting)
  end
end
local stage
local function begin()
  if active then
    return
  end
  clear()
  Receiver.rest(false)
  selected = nil
  stage = "Token"
  token = assert(C4:UUID("RANDOM")) .. assert(C4:UUID("RANDOM")) .. "\n"
  digest = assert(C4:Hash("SHA256", token, { return_encoding = "HEX" })) .. "\n"
  SetTimer("Deadline", Pairing.window, function()
    finish(Pairing.unanswered)
  end)
  stage = "TCP"
  joining = true
  dial(address, Pairing.prefix .. digest, function()
    return joining
  end)
  status("Pairing")
end
function EC.Request(p)
  if active or joining or saved() then
    return
  end
  if not p or not p.ADDRESS or p.ADDRESS == "" then
    return
  end
  address = p.ADDRESS
  retry:reset()
  stage = "Reset"
  if not pcall(begin) then
    finish("Failed " .. stage)
  end
end
local received
local function connect()
  local old = saved()
  if joining then
    joining = false
    CancelTimer("Dial")
    C4:NetDisconnect(6002, setup)
  end
  -- A new pairing keeps the time limit it began with.
  if old then
    SetTimer("Deadline", 8000, function()
      finish("Timeout")
    end)
  end
  local profile, reason
  if trial then
    if trial.profile.ca then
      profile = trial.profile
    end
  elseif old and old.mode then
    profile, reason = tls.profile(old.mode)
    if not profile then
      finish(reason)
      return
    end
  end
  binding = bindings[profile and (profile.cert and tls.mutual or tls.custom) or tls.automatic]
  local ok = pcall(function()
    local options
    if profile then
      options = tls.options(profile, trial ~= nil)
      tls.watch(profile.expiry, function()
        finish("Certificate expired. Apply replacement certificates in Actions.")
      end)
    else
      assert(C4:FileSetDir("C4Z") ~= false)
      local pem = root:gsub("|", "\n")
      FileWrite(certificate, pem, true)
      assert(FileRead(certificate) == pem)
      options = { CACERTFILE = "./" .. certificate }
    end
    options.AUTO_CONNECT, options.MONITOR_CONNECTION, options.KEEP_CONNECTION = false, false, false
    options.DELIMITER, options.VERIFY_MODE, options.VERIFY_METHOD = "\n", "peer", "tlsv12"
    active, incoming = true, Frames.reader(received)
    C4:CreateNetworkConnection(binding, address, "SSL")
    C4:NetPortOptions(binding, port, "SSL", options)
    C4:NetConnect(binding, port)
  end)
  if not ok then
    finish("Setup failed")
  end
end
function OnConnectionStatusChanged(id, p, value)
  if message and id == 6002 and p == setup and value == "ONLINE" then
    C4:SendToNetwork(id, p, message)
  end
  if active and id == binding and p == port then
    if value == "ONLINE" then
      C4:SendToNetwork(binding, port, token)
    elseif not saved() then
      -- An earlier version of the other Connector listens only after approval there.
      SetTimer("Dial", 3000, function()
        C4:NetDisconnect(binding, port)
        C4:NetConnect(binding, port)
      end)
    else
      finish("Offline")
    end
  end
end
-- One message from the paired project.
function received(data)
  if not active or (ready and not source) then
    return
  end
  if ready then
    if data:match("^info ") then
      peer = Peer.read(stream, data)
      if peer then
        send(Peer.frame(stream))
      end
    elseif not inventory.receive(data) then
      source.receive(data)
    end
    return
  end
  if not stream then
    stream = data:match("^confirmed (%S+)\n$")
    if not stream then
      return
    end
    identify()
    -- Only the paired listener replies with this session's project details
    -- after checking the origin. No inventory is offered during a trial.
    if trial then
      return
    end
    if not saved() then
      save()
      settings(client)
    end
  elseif trial then
    peer = Peer.read(stream, data)
    if not peer then
      return
    end
    local complete = trial.complete
    trial = nil
    if not complete(slot) then
      finish("Certificate update failed. Check Properties.")
      return
    end
    send(Peer.frame(stream))
  else
    return
  end
  retry:reset()
  ready = true
  CancelTimer("Deadline")
  subscribe()
end
function ReceivedFromNetwork(id, p, data)
  if
    joining
    and id == 6002
    and p == setup
    and #data < 2600
    and data:match("^" .. Pairing.prefix .. "%-%-%-%-%-BEGIN CERTIFICATE%-%-")
  then
    if not root then
      local reply = data:sub(#Pairing.prefix + 1, -2)
      -- A destination with several Connectors adds the port of this one.
      local authority, own = reply:match("^(.*|)(%d+)$")
      root, port = authority or reply, tonumber(own) or Links.first
      connect()
    end
  end
  if active and id == binding and p == port then
    incoming(data)
  end
end
function EC.Resume()
  local old = saved()
  if not old or active or joining then
    return
  end
  address, token, root, selected = old.address, old.token, old.root, old.selected
  port = old.port or Links.first
  status("Connecting")
  connect()
end
function EC.Forget()
  selected = nil
  persist:delete(slot)
  if not saved() then
    finish("Not paired")
    settings(nil)
    return tls.save(nil)
  end
  return false
end
local function destroy()
  lights.stop()
  trial = nil
  Receiver.destroy()
  CancelTimer("PeerRestore")
  CancelTimer("Deadline")
  CancelTimer("Ready")
  CancelTimer("Dial")
  message = nil
  retry:reset()
  if active or joining or source then
    clear()
  end
end

local function start(reason)
  local span = metrics:start("connector.start")
  Links.register(function()
    local record = (joining or active) and { address = address } or saved()
    return record and { address = record.address } or Receiver.link()
  end)
  Receiver.start()
  require("extend.settle").start(reason)
  -- Give back any keypad light left over from before a restart, unless it is shown again.
  lights.release(nil, 120000)
  settings(Receiver.paired() and Receiver.certificates or client)
  Setup.install({
    client = Receiver,
    rest = rest,
    invite = invite,
    connection = function()
      local stored = saved()
      return {
        reference = Pairing.reference(stored),
        server = stored.address,
        port = port,
        online = ready == true,
        peer = peer,
      }
    end,
    busy = function()
      return joining or active
    end,
    paired = function()
      return saved() ~= nil
    end,
  })
  if not Receiver.paired() then
    if saved() then
      status("Connecting")
      SetTimer("PeerRestore", 1500, EC.Resume)
    else
      status(Setup.initialStatus())
    end
  end
  rest()
  SetTimer("Ready", 30000, rest, true)
  metrics:finish(span, "ok")
end
-- The Extend devices follow: they go offline with their Connector.
local function licensed(allowed)
  if allowed then
    start()
  else
    destroy()
    Setup.close()
    settings(nil)
  end
end
return { init = Infrared.restore, destroy = destroy, start = start, licensed = licensed }
