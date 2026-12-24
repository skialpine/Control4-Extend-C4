-- A project can hold several Connectors, each paired with a different controller. They ask each
-- other which controller and port they use, so two never share either.
local Links = { first = 48362 }
local file = "Extend.ProjectConnector.c4z"
-- The next port is the pairing port, and only one Connector can pair at a time.
local last = 48380

local function hash(value)
  return value and C4:Hash("SHA256", value, { return_encoding = "HEX" }) or ""
end

-- current() returns this Connector's saved or unfinished pairing: address, and for the project that
-- listens also port and the other project's origin.
function Links.register(current)
  UIR.suppressDebug.EXTEND_LINK = true
  UIR.EXTEND_LINK = function(p)
    local link = current()
    if not link then
      return "<link>none 0</link>"
    end
    local same = hash(link.address) == p.ADDRESS or (link.origin ~= nil and link.origin == p.ORIGIN)
    return "<link>" .. (same and "same " or "other ") .. (link.port or 0) .. "</link>"
  end
end

-- What the other Connectors use: their ports, and the name of one paired with this address or
-- origin. Returns nil if one can't be asked.
local function others(address, origin)
  local ports, owner = {}, nil
  local devices = C4:GetDevices({ C4iNames = file })
  if not devices then
    return nil
  end
  for raw, device in pairs(devices) do
    local id = tonumber(raw)
    if id and id ~= C4:GetDeviceID() and device.driverFileName == file then
      local ok, answer = pcall(SendUIRequest, id, "EXTEND_LINK", { ADDRESS = hash(address), ORIGIN = origin or "" })
      local state, port = tostring(ok and answer):match("^<link>(%a+) (%d+)</link>$")
      if not state then
        return nil
      end
      if port ~= "0" then
        ports[tonumber(port)] = true
      end
      if state == "same" then
        owner = device.deviceName
      end
    end
  end
  return ports, owner
end

-- Why this Connector can't pair with that controller, or nil.
function Links.problem(address, origin)
  local ports, owner = others(address, origin)
  if not ports then
    return "Could not check the other Connectors. Try again."
  end
  return owner and (owner .. " is already paired with that controller. Use that Connector.") or nil
end

-- Extend devices here can belong to another Connector: one receives devices, or can't be asked.
function Links.receiving()
  local ports = others()
  return ports == nil or next(ports) ~= nil
end

function Links.port()
  local ports = others()
  for port = Links.first, ports and last or 0 do
    if port ~= Links.first + 1 and not ports[port] then
      return port
    end
  end
end

return Links
