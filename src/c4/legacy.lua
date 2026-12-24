-- Legacy link devices in the receiving project, and the original each one copies. A light
-- keeps its original's ID in its Device ID property, which is the last part of an Extend key.
local Catalog = require("c4.catalog")
local Legacy = {}
local LIGHT, KEYPAD = "chowmain_link_light.c4z", "chowmain_link_keypad.c4z"

local function id(value)
  local n = tonumber(value)
  return n and n > 0 and n == math.floor(n) and n or nil
end

local function sources(rows)
  local found = {}
  for _, row in ipairs(rows) do
    if Catalog.profiles[row[1]:match("^[^/]+")] then
      local source = id(row[1]:match("/(%d+)$"))
      if source then
        found[source] = row
      end
    end
  end
  return found
end

-- The light's own proxy, which scenes and Programming refer to. More than one is a driver that
-- this doesn't know.
local function proxyOf(device)
  local proxies = device.proxies or {}
  local key, entry = next(proxies)
  if key and not next(proxies, key) and type(entry) == "table" and entry.driverFileName == "light_v2.c4i" then
    return id(key)
  end
end

local function read(device)
  local ok, properties = pcall(GetDeviceProperties, device)
  return ok and type(properties) == "table" and next(properties) and properties or nil
end

function Legacy.count()
  local count = 0
  for _, device in pairs(C4:GetDevices({ C4iNames = LIGHT .. "," .. KEYPAD }) or {}) do
    if device.driverFileName == LIGHT or device.driverFileName == KEYPAD then
      count = count + 1
    end
  end
  return count
end

-- One row per device, ready or with the reason it isn't:
--   "unselected" it copies nothing          "unlisted" the original isn't shared
--   "renamed"    the original's name differs, so its ID may now belong to another device
--   "duplicate"  another device copies the same original
--   "keypad"     the installer chooses its original          "unknown" an unexpected driver
--   "unreadable" its settings could not be read, so what it copies isn't known
function Legacy.review(rows)
  local originals, result, used = sources(rows), {}, {}
  for raw, device in pairs(C4:GetDevices({ C4iNames = LIGHT .. "," .. KEYPAD }) or {}) do
    local own = id(raw)
    if own and (device.driverFileName == LIGHT or device.driverFileName == KEYPAD) then
      local properties = read(own)
      local source = id(properties and properties["Device ID"])
      local row = { device = own, name = device.deviceName, room = device.roomName, roomId = id(device.roomId) }
      result[#result + 1] = row
      if device.driverFileName == KEYPAD then
        row.issue = not properties and "unreadable" or source and "keypad" or "unselected"
      else
        row.proxy = proxyOf(device)
        -- Rooms, scenes and Programming show the proxy's name, not the driver's.
        row.name = row.proxy and C4:GetDeviceDisplayName(row.proxy) or row.name
        local original = source and originals[source]
        row.issue = not properties and "unreadable"
          or not source and "unselected"
          or not row.proxy and "unknown"
          or not original and "unlisted"
          or nil
        if original then
          row.id, row.original, row.dims = original[1], original[3], original[4]
          local chosen = tostring(properties["Device ID Selected"] or ""):match("^%[%d+%]%s*(.-)%s*$")
          if not row.issue and chosen and chosen ~= "" and chosen ~= original[3] then
            row.issue, row.previous = "renamed", chosen
          end
          used[source] = used[source] or {}
          table.insert(used[source], row)
        end
      end
    end
  end
  for _, copies in pairs(used) do
    for _, row in ipairs(#copies > 1 and copies or {}) do
      row.issue = (not row.issue or row.issue == "renamed") and "duplicate" or row.issue
    end
  end
  table.sort(result, function(a, b)
    return a.device < b.device
  end)
  return result
end

return Legacy
