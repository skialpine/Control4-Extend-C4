-- Exchange display information once per authenticated project session. Older
-- connectors ignore this optional frame and continue with the usual catalog.
local json = require("JSON")
-- Protocol 2 accepts keypads in the catalog. Earlier receivers reject a list
-- that contains a kind they do not know. Protocol 3 adds the C4-Z2IO.
-- Protocol 4 adds blinds, fans and lights with color. Protocol 5 adds single sensors and relays, and fans
-- that reverse. Protocol 6 adds keypads of any brand, with their buttons.
-- Protocol 7 adds handheld remotes.
local Peer = { protocol = 7 }

local function projectName()
  local locations = C4:GetProjectItems("LOCATIONS", "LIMIT_DEVICE_DATA", "NO_ROOT_TAGS")
  -- Only the project root (type 1) identifies the project. Never transmit
  -- location, site or dealer records.
  for header in locations:gmatch("<item>.-</type>") do
    if header:match("<type>1</type>") then
      return XMLDecode(header:match("<name>(.-)</name>"))
    end
  end
end

function Peer.frame(stream)
  local ok, name = pcall(projectName)
  local details = {
    name = ok and name or nil,
    device = C4:GetDeviceID(),
    os = C4:GetVersionInfo().version,
    driver = Properties["Driver Version"],
    protocol = Peer.protocol,
  }
  return "info " .. stream .. " " .. json:encode(details) .. "\n"
end

function Peer.read(stream, frame)
  local session, payload = frame:match("^info (%S+) (.+)\n$")
  if session == stream and payload then
    local ok, info = pcall(json.decode, json, payload)
    if ok and type(info) == "table" and type(info.device) == "number" then
      return { name = info.name, device = info.device, os = info.os, driver = info.driver, protocol = info.protocol }
    end
  end
end

local function atLeast(protocol)
  return function(info)
    return info ~= nil and type(info.protocol) == "number" and info.protocol >= protocol
  end
end
Peer.keypads, Peer.z2io, Peer.motion, Peer.single = atLeast(2), atLeast(3), atLeast(4), atLeast(5)
Peer.anyKeypad, Peer.remotes = atLeast(6), atLeast(7)

return Peer
