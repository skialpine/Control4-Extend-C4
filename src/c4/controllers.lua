-- The other Control4 controllers that Director has discovered on the network, to choose from when
-- pairing. The list can miss one, so an address can still be typed.
local Controllers = {}
-- Discovery also lists remotes, touchscreens and speakers.
local kinds = { "hc%d", "ea%d", "core", "ca%d" }
local TIMEOUT = 3000

local function isController(kind)
  for _, name in ipairs(kinds) do
    if kind:find("^c4:control4_" .. name) then
      return true
    end
  end
  return false
end

-- A controller this project already contains has no project of its own to pair with. Director also
-- names a device that only connects to a controller, such as this driver, so compare the drivers.
local function here(id, driver)
  if not id or id == 0 then
    return false
  end
  local found = C4:GetDevices({ DeviceIds = tostring(id) }) or {}
  local device = found[id] or found[tostring(id)]
  return device ~= nil and device.driverFileName == driver
end

local function read(answer)
  local result, own = {}, C4:GetControllerNetworkAddress()
  for item in answer:gmatch("<sddpdevice>(.-)</sddpdevice>") do
    local function field(name)
      return XMLDecode(item:match("<" .. name .. ">([^<]*)</" .. name .. ">") or "")
    end
    local address = field("address")
    if
      address:find("^%d+%.%d+%.%d+%.%d+$")
      and address ~= own
      and isController(field("devicetype"))
      and not here(tonumber(field("deviceid")), field("driver"))
    then
      result[#result + 1] = { address = address, model = (field("model"):gsub("^C4%-", "")) }
    end
  end
  table.sort(result, function(a, b)
    return a.model .. a.address < b.model .. b.address
  end)
  return result
end

-- done(list) runs once. The list is empty when Director doesn't answer.
function Controllers.find(done)
  local client = C4:CreateTCPClient()
  -- Two open pages can ask at once.
  local timer = "Controllers " .. tostring(client)
  local function finish(list)
    if client then
      CancelTimer(timer)
      client:Close()
      client = nil
      done(list)
    end
  end
  SetTimer(timer, TIMEOUT, function()
    finish({})
  end)
  client
    :OnConnect(function(connection)
      connection:Write('<c4soap name="GetSDDPDevices" session="0" operation="RWX" category="composer" async="0"/>\0')
      connection:ReadUntil("\0")
    end)
    :OnRead(function(_, answer)
      finish(read(answer))
    end)
    :OnError(function()
      finish({})
    end)
    :Connect("127.0.0.1", 5020)
end

return Controllers
