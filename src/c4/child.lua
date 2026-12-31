-- The host owns the selection. A child gets only its own data and command
-- channel. Credentials stay with the paired host.
local persist = require("lib.persist")
local Link = require("c4.light_link")
local Observed = require("extend.observed_light")
local Child = {}
local target, companion, session, receive, control, refresh, access

local function send(command, frame)
  C4:SendToDevice(target.host, command, {
    KEY = target.key,
    DEVICE = tostring(C4:GetDeviceID()),
    TAG = session,
    DATA = frame and C4:Base64Encode(frame),
  })
end

function Child.start(adapter)
  companion = adapter
  target = persist:get("ImportedTarget")
  if target then
    UpdateProperty("Driver Status", companion.waiting or "Waiting for connector")
    send("ExtendReady")
  end
  return target ~= nil
end

local function matches(p)
  return target and target.host == tonumber(p.HOST) and session == p.TAG
end

function UIR.EXTEND_UNUSED()
  return companion and not target and "<unused>yes</unused>" or "<unused>no</unused>"
end

function UIR.EXTEND_SELECTED(p)
  local saved = getmetatable(persist):new():get("ImportedTarget")
  if saved and saved.host == tonumber(p.HOST) and saved.origin == p.ORIGIN and saved.key == p.KEY then
    return "<selected>yes</selected>"
  end
  return "<selected>no</selected>"
end

function EC.ExtendAttach(p)
  local host = tonumber(p.HOST)
  if not companion or not host or not p.KEY or not p.TAG then
    return
  end
  local known = p.KIND == companion.kind or (companion.choose and p.KIND == "single-relay")
  if companion.kinds then
    known = p.KIND ~= nil and companion.kinds[p.KIND] ~= nil
  end
  local shows = p.SHOWS and (companion.parse or Observed.parse)(p.SHOWS)
  if not known or (companion.accepts and not companion:accepts(p.KEY, shows)) then
    return
  end
  if target and (target.host ~= host or target.origin ~= p.ORIGIN) then
    return
  end
  if not target or target.key ~= p.KEY then
    if
      SendUIRequest(host, "EXTEND_OWNS", { DEVICE = tostring(C4:GetDeviceID()), KEY = p.KEY }) ~= "<owned>yes</owned>"
    then
      return
    end
    target = { host = host, key = p.KEY, target = p.KEY, peer = p.PEER, origin = p.ORIGIN }
    persist:set("ImportedTarget", target)
  end
  if companion.choose then
    companion = companion.choose(p.KIND)
  end
  session, access = p.TAG, nil
  local function write(frame)
    send("ExtendWrite", frame)
  end
  if companion.connectPorts then
    require("extend.source").show({ room = p.ROOM, device = p.NAME })
    receive = companion.connectPorts(session, write, p.CONTROL == "yes", target.key)
  else
    companion.dims, companion.colored = p.DIMS == "yes", shows ~= nil
    receive, control, refresh = Link.receiver(session, companion, target.key, write, shows)
  end
  send("ExtendWrite", "open " .. session .. " " .. target.key .. "\n")
end

function EC.ExtendFrame(p)
  if not matches(p) or not receive then
    return
  end
  local ok, mode = receive(C4:Base64Decode(p.DATA))
  if mode then
    access = companion.eventStatus
      or (companion.colored and Link.color or companion.dims and Link.connected or Link.binary)[mode]
  end
  if ok and access and companion.endpoint.observation ~= nil then
    UpdateProperty("Driver Status", access)
  end
end

function EC.ExtendOffline(p)
  if not matches(p) then
    return
  end
  session, receive, control, refresh, access = nil, nil, nil, nil, nil
  companion:disconnect()
  UpdateProperty("Driver Status", companion.waiting or "Waiting for connector")
end

-- The device was deleted. Its original stops working for it, and can be used again.
function OnDriverRemovedFromProject()
  if target and session then
    send("ExtendWrite", "close " .. session .. "\n")
  end
end

function Child.send(command)
  if control then
    return control(command)
  end
end
function Child.read()
  if refresh then
    refresh()
  end
end
return Child
