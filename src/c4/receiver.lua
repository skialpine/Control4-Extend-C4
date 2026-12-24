local tls = require("c4.certificates")
local Pairing = require("c4.pairing")
local Links = require("c4.links")
local Controllers = require("c4.controllers")
local Peer = require("c4.peer")
local peer
-- The source project serves events over its outbound connection.
-- This single-light preview owns one listener on the newer controller.
local Imports = require("c4.imports")
local Child = require("c4.child")
local Commands = {}
local Link = require("c4.light_link")
local issue = require("c4.identity")
local persist = require("lib.persist")
local Source = require("extend.source")
local Frames = require("extend.frames")
local readState
local slot = "LightIdentity"
local function saved()
  return Pairing.read(slot)
end
Source.register(function()
  return saved() or persist:get("ImportedTarget")
end)
local port, setup = Links.first, 48363
local identity, active, enrolling, idle, checking
local companion, listener, deliver, control, access, incoming

local renewalWarning, trial
local function status(value)
  UpdateProperty("Driver Status", renewalWarning and (value .. " " .. renewalWarning) or value)
end

local function retire()
  if listener then
    listener, deliver, control, access, incoming = nil, nil, nil, nil, nil
    readState, peer = nil, nil
    Imports.close()
    if companion then
      companion:disconnect()
    end
  end
end

function OnServerConnectionStatusChanged(handle, _, state)
  if state == "OFFLINE" and handle == listener then
    retire()
    status("Waiting for connector")
  end
end

local function close()
  if trial then
    trial()
    trial = nil
  end
  CancelTimer("Deadline")
  CancelTimer("Renew")
  CancelTimer("CustomExpiry")
  CancelTimer("Restore")
  retire()
  identity, renewalWarning = nil, nil
  if enrolling then
    enrolling = false
    C4:DestroyServer(setup)
  end
  if active then
    active = false
    C4:DestroyServer(port)
  end
end

local function timeout()
  close()
  status(Pairing.unanswered)
end

function Commands.Enroll(p)
  if active or enrolling or saved() or persist:get("ImportedTarget") then
    return
  end
  local free = Links.port()
  if not free then
    status("Connection port unavailable. Check the other Connectors.")
    return
  end
  local ok, new = pcall(issue, p.LOCAL_ADDRESS)
  if not ok then
    -- Issuing needs the OpenSSL interface that drivers get in OS 3.4.1.
    status(
      pcall(require, "openssl") and "Could not create certificate" or "Adding devices here needs OS 3.4.1 or later"
    )
    return
  end
  identity = new
  identity.peer = p.ADDRESS
  identity.target = p.KEY
  identity.port = free
  enrolling, idle = idle or C4:CreateServer(setup, "\n", false), nil
  if not enrolling then
    close()
    status("Another Connector here is ready to pair. Use that Connector")
    return
  end
  SetTimer("Deadline", Pairing.window, timeout)
  status("Pairing")
end

-- An unpaired Connector waits here, so that pairing can start in either project. Another Connector
-- in this project can hold the port.
local function rest(open)
  open = open and not (companion or active or enrolling or saved())
  if open and not idle then
    idle = C4:CreateServer(setup, "\n", false) or nil
  elseif idle and not open then
    idle = nil
    C4:DestroyServer(setup)
  end
end

-- Only a controller that Director has discovered can start pairing from outside. The sender repeats
-- its message until it is answered.
local function asked(handle, data, address)
  local invited = data == Pairing.invite
  if checking or not (invited or data:match("^" .. Pairing.prefix .. "%x+\n$")) then
    return
  end
  checking = true
  Controllers.find(function(list)
    checking = nil
    for _, controller in ipairs(idle and list or {}) do
      if controller.address == address and not Links.problem(address) then
        if invited then
          return EC.Request({ ADDRESS = address })
        end
        Commands.Enroll({ LOCAL_ADDRESS = C4:GetControllerNetworkAddress(), ADDRESS = address })
        return enrolling and OnServerDataIn(handle, data, address)
      end
    end
  end)
end

local function digest(data)
  return C4:Hash("SHA256", data, { return_encoding = "HEX" })
end

-- One message from the paired source.
local function received(data)
  if Imports.receive(data) then
    return
  end
  local waiting = companion and companion.endpoint.observation == nil
  local accepted, mode = deliver(data)
  if mode then
    access = Link.connected[mode]
  elseif accepted and waiting then
    if companion.endpoint.observation ~= nil then
      status(access)
    elseif data:match("^base ") then
      status("Receiving events. Waiting for brightness")
    end
  end
end

local server = { read = saved }
local function accept(handle)
  local stream = assert(C4:UUID("RANDOM"))
  listener = handle
  local origin
  -- A new Quick Setup pairing accepts the one grant explicitly selected
  -- on the source. Later sessions must offer the same key.
  deliver = function(frame)
    local session, fingerprint = frame:match("^origin (%S+) (%x+)\n$")
    if session == stream then
      if identity.origin and identity.origin ~= fingerprint then
        return false
      end
      origin = fingerprint
      if not companion then
        identity.origin = origin
        local fresh = not saved()
        -- The address may have changed since another Connector paired with this controller.
        local problem = fresh and Links.problem(identity.peer, origin)
        if problem then
          close()
          status(problem .. " In the original project, forget this pairing.")
          return false
        end
        if trial then
          local confirm = trial
          trial = nil
          if not confirm(slot, identity) then
            close()
            status("Certificate update failed. Check Properties.")
            return false
          end
        else
          Pairing.save(slot, identity)
        end
        if enrolling then
          enrolling = false
          C4:DestroyServer(setup)
        end
        if fresh then
          require("c4.certificate_settings")(server)
        end
        CancelTimer("Deadline")
        status("Connected.")
        C4:ServerSend(handle, Peer.frame(stream))
      end
      Imports.open(stream, identity.target, function(message)
        C4:ServerSend(handle, message)
      end, identity.peer, origin)
      return true
    end
    if origin and frame:match("^info ") then
      peer = Peer.read(stream, frame)
      return true
    end
    if not companion then
      return false
    end
    local mode, tag, key = frame:match("^(%a+) (%S+) (%S+)\n$")
    if tag ~= stream or (mode ~= "available" and mode ~= "writable") then
      return false
    end
    if (identity.target and key ~= identity.target) or (identity.origin and origin ~= identity.origin) then
      status("Check the original light in Quick Setup")
      return false
    end
    local current = saved()
    if not current or not current.target then
      local free, owner = Imports.available(identity.peer, origin, key)
      if not free then
        close()
        status(owner and ("Already paired with " .. owner) or "Check other Extend Lights before pairing")
        return false
      end
    end
    identity.target, identity.origin = key, origin
    Pairing.save(slot, identity)
    CancelTimer("Deadline")
    Source.wait()
    deliver, control, readState = Link.receiver(stream, companion, key, function(message)
      C4:ServerSend(handle, message)
    end)
    return deliver(frame)
  end
  incoming = Frames.reader(function(frame)
    if listener == handle then
      received(frame)
    end
  end)
  status("Waiting for light")
  C4:ServerSend(handle, "confirmed " .. stream .. "\n")
end

local listen
function OnServerDataIn(handle, data, address)
  if idle then
    return asked(handle, data, address)
  end
  if not identity or address ~= identity.peer then
    return
  end
  local request = enrolling and data:match("^" .. Pairing.prefix .. "(%x+)\n$")
  if request and #request == 64 then
    identity.expected = request
    if active or listen() then
      -- Leave out the usual port, as earlier Connectors expect.
      local root = identity.trust:gsub("\n", "|") .. (identity.port ~= Links.first and identity.port or "")
      C4:ServerSend(handle, Pairing.prefix .. root .. "\n")
      status("Pairing")
    end
  elseif active and listener == handle then
    incoming(data)
  elseif active and not listener and #data < 128 and digest(data) == identity.expected then
    accept(handle)
  end
end

local function renew()
  if identity.expiry - os.time() <= 86400 then
    close()
    SetTimer("Restore", 1000, Commands.Resume)
  else
    SetTimer("Renew", 86400000, renew)
  end
end

function listen(recovering, profile)
  local material = profile or identity
  local verify = identity.mode == tls.mutual and 0x06 or 0x01
  port = identity.port or Links.first
  active = C4:CreateTLSServer(
    port,
    "\n",
    0x3F,
    verify,
    "",
    material.cert,
    material.key or identity.secret,
    "",
    material.ca or identity.trust
  )
  if not active then
    close()
    status("Connection port unavailable")
    return false
  end
  if profile then
    tls.watch(profile.expiry, function()
      close()
      status("Certificate expired. Apply replacement certificates in Actions.")
    end)
  elseif recovering then
    -- The current identity is inside the renewal window. Avoid immediately
    -- restarting it again, but never let the fallback outlive the certificate.
    renewalWarning = "Renewal failed. Using the previous certificate until expiry. Reload this driver to retry."
    SetTimer("Renew", math.max(1, identity.expiry - os.time()) * 1000, renew)
  else
    renew()
  end
  status("Waiting for connector.")
  return true
end

local function replacement(prior)
  local ok, new = pcall(issue, prior.address, prior)
  if ok and new.trust == prior.trust then
    new.peer, new.target, new.expected = prior.peer, prior.target, prior.expected
    new.origin, new.port = prior.origin, prior.port
    return new
  end
end

function Commands.Resume()
  if active or enrolling then
    return
  end
  identity = saved()
  if not identity then
    status("Not paired")
    return
  end
  if identity.mode then
    local profile, reason = tls.profile(identity.mode, identity.address)
    if not profile then
      status(reason)
      return
    end
    listen(false, profile)
    return
  end
  if identity.expiry - os.time() > 86400 then
    listen()
    return
  end
  local prior = identity
  identity = replacement(prior)
  if identity and listen() then
    Pairing.save(slot, identity)
    return
  end
  if prior.expiry > os.time() then
    identity = prior
    listen(true)
  else
    close()
    status("Certificate expired. Control is offline. Check the controller clock, then reload this driver to retry.")
  end
end

function server.reconnect()
  close()
  Commands.Resume()
end

function server.apply(record, profile, complete)
  close()
  identity = record
  if not record.mode and record.expiry - os.time() <= 86400 then
    identity = replacement(record)
    if not identity then
      complete()
      Commands.Resume()
      return
    end
  end
  if not listen(false, record.mode and profile or nil) then
    complete()
    Commands.Resume()
    return
  end
  trial = complete
  SetTimer("Deadline", 180000, function()
    close()
    status("Certificate check timed out. Check both projects and apply again.")
  end)
end

function Commands.Forget()
  if not companion then
    require("c4.certificate_settings")(nil)
  end
  close()
  persist:delete(slot)
  if companion then
    Source.clear()
  end
  status("Not paired")
  return tls.save(nil)
end

local function destroy()
  rest(false)
  close()
end

local function start(light)
  companion = light
  Imports.install()
  if light then
    for name, fn in pairs(Commands) do
      EC[name] = fn
    end
    if Child.start(light) then
      return
    end
  else
    slot = "ProjectIdentity"
    if not saved() then
      return
    end
  end
  Commands.Resume()
end

local function send(_, command)
  if control then
    control(command)
  else
    Child.send(command)
  end
end

local function read()
  if readState then
    readState()
  else
    Child.read()
  end
end

return {
  busy = function()
    return active or enrolling
  end,
  commands = Commands,
  rest = rest,
  -- Whether the other project still has to be asked for its request.
  waiting = function()
    return enrolling and not active
  end,
  link = function()
    local record = identity or saved()
    return record and { address = record.peer, origin = record.origin, port = record.port or Links.first }
  end,
  certificates = server,
  cancel = function()
    close()
    status("Not paired")
  end,
  paired = saved,
  connection = function()
    local stored = saved()
    return {
      reference = Pairing.reference(stored),
      server = stored.address,
      address = stored.peer,
      port = stored.port or Links.first,
      online = listener ~= nil,
      peer = peer,
    }
  end,
  destroy = destroy,
  start = start,
  send = send,
  readState = read,
}
