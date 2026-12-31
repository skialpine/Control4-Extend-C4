-- A handheld remote of the original project. Extend Remote Link talks to the remote, and this carries its
-- messages between that driver and the other project.
--   remote <stream> <json>  what the remote's user did, or { ready = true } when it needs its screen
--   show <stream> <json>    what the remote shows
local Source = require("extend.source")
local Link = { package = "Extend.RemoteLink.c4z" }
local sessions = {}

local function notify(device, command, session, payload)
  C4:SendToDevice(device, command, {
    HOST = tostring(C4:GetDeviceID()),
    TAG = session.tag,
    DATA = payload and C4:Base64Encode(payload),
  })
end

function Link.discover(channels)
  for raw, row in pairs(C4:GetDevices({ C4iNames = Link.package }) or {}) do
    local id = tonumber(raw)
    if id and row.driverFileName == Link.package then
      channels["remote:" .. Link.package .. "/" .. id] =
        { origin = "local", kind = "remote", name = row.deviceName, labels = Source.describe(id, row), device = id }
    end
  end
  return channels
end

function Link.open(channel, tag, write)
  local device, session = channel.device, { tag = tag, write = write }
  local source = {}
  function source.offer()
    sessions[device] = session
    notify(device, "ExtendRemoteOpen", session)
  end
  function source.receive(frame)
    local payload = frame:match("^show %S+ (.+)\n$")
    if not payload or sessions[device] ~= session then
      return false
    end
    notify(device, "ExtendRemoteShow", session, payload)
    return true
  end
  function source.close()
    if sessions[device] == session then
      notify(device, "ExtendRemoteClose", session)
      sessions[device] = nil
    end
  end
  return source
end

-- The number keys can hold a code for what is on the TV.
EC.suppressDebug.ExtendRemoteEvent = true
function EC.ExtendRemoteEvent(p)
  local session = sessions[tonumber(p.DEVICE)]
  if session and session.tag == p.TAG then
    session.write("remote " .. session.tag .. " " .. C4:Base64Decode(p.DATA) .. "\n")
  end
end

-- The driver started again, such as after an update.
function EC.ExtendRemoteReady(p)
  local device = tonumber(p.DEVICE)
  if sessions[device] then
    notify(device, "ExtendRemoteOpen", sessions[device])
  end
end

return Link
