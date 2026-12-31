-- Extend Remote Link: the remote on one side, this project's Connector on the other.
require("lib.utils")
local json = require("JSON")
local Radio = require("c4.remote_radio")
local host, tag

local function tell(device, command, event)
  SendSecretToDevice(device, command, {
    DEVICE = tostring(C4:GetDeviceID()),
    TAG = tag,
    DATA = event and C4:Base64Encode(json:encode(event)),
  })
end

local radio = Radio.new(function(event)
  if event.battery then
    UpdateProperty("Battery Level", event.battery .. "%")
  end
  if host then
    tell(host, "ExtendRemoteEvent", event)
  end
end, function(model)
  if Properties["Remote Model"] ~= model then
    UpdateProperty("Remote Model", model)
  end
end, function()
  local known = { address = C4:GetZigbeeEUID() }
  for _, connection in pairs(Select(C4:GetNetworkConnections(), "connections") or {}) do
    if tonumber(connection.deviceid) == C4:GetDeviceID() and (connection.firmware or "") ~= "" then
      known.firmware = connection.firmware
    end
  end
  return known
end)

function EC.ExtendRemoteOpen(p)
  host, tag = tonumber(p.HOST), p.TAG
  UpdateProperty("Driver Status", "Connected")
  tell(host, "ExtendRemoteEvent", { ready = true })
  local battery = tonumber((Properties["Battery Level"] or ""):match("%d+"))
  if battery then
    tell(host, "ExtendRemoteEvent", { battery = battery })
  end
end

function EC.ExtendRemoteShow(p)
  if tonumber(p.HOST) == host and p.TAG == tag then
    radio.show(json:decode(C4:Base64Decode(p.DATA)))
  end
end

local WAITING = "Add it in the other project"
function EC.ExtendRemoteClose(p)
  if tonumber(p.HOST) == host and p.TAG == tag then
    host, tag = nil, nil
    UpdateProperty("Driver Status", WAITING)
    radio.show(nil)
  end
end

function OnZigbeePacketIn(packet)
  radio.received(packet)
end
function OnZigbeePacketSuccess() end
function OnZigbeePacketFailed() end
function OnZigbeeOnlineStatusChanged(status)
  status = tostring(status):upper()
  -- A remote that has gone to sleep has the status UNKNOWN.
  UpdateProperty("Remote Status", status:match("^OFFLINE") and "Offline" or "Paired")
  if status:match("^ONLINE") then
    radio.online()
  end
end

require("extend.foundation").install({
  start = function()
    radio.is(Properties["Remote Model"])
    UpdateProperty("Driver Status", WAITING)
    for id in pairs(C4:GetDevicesByC4iName("Extend.ProjectConnector.c4z") or {}) do
      tell(tonumber(id), "ExtendRemoteReady")
    end
  end,
  destroy = radio.stop,
})
