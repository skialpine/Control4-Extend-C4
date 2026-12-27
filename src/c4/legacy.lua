-- Legacy link devices in the receiving project, and the original each one copies. All but a keypad
-- keep the original's ID in the Device ID property, which is the last part of an Extend key.
local Catalog = require("c4.catalog")
local Legacy = {}
local KEYPAD = "chowmain_link_keypad.c4z"
-- Each legacy driver by file: its family, its proxy, and its button links by ID with ours. The proxy
-- of a blind also has links of its own, and Extend Blind has the same ones. A sensor and a relay have no
-- proxy. Extend Relay has their events and connections under the same IDs: `ports` for a contact or relay,
-- and `presses` for the button links that they press. `setting` names one that the new device takes over: the old
-- name, ours, and our value for each of its values.
local light = { family = "light", proxy = "light_v2.c4i", links = { [86] = 300, [91] = 301, [81] = 302 } }
local fan = {
  family = "fan",
  proxy = "fan.c4i",
  links = { [90] = 205, [91] = 203, [92] = 204 },
  setting = {
    "Default Fan Power State",
    "Power on speed",
    { ["Previous State"] = "Previous speed", Preset = "Preset speed" },
  },
}
local ports, presses = { [10] = true, [11] = true }, { [71] = true, [72] = true }
local files = {
  [KEYPAD] = { family = "keypad", links = {} },
  ["chowmain_link_light.c4z"] = light,
  ["chowmain_link_blind.c4z"] = { family = "blind", proxy = "blind.c4i", links = { [90] = 203 }, native = true },
  ["chowmain_link_sensor.c4z"] = { family = "sensor", links = {}, ports = ports, presses = presses },
  ["chowmain_link_relay.c4z"] = {
    family = "relay",
    links = {},
    ports = ports,
    presses = presses,
  },
}
for speeds = 1, 7 do
  files["chowmain_link_fan_" .. speeds .. ".c4z"] = fan
end
-- An on/off fan has no speed to choose.
files["chowmain_link_fan_1.c4z"] = { family = "fan", proxy = fan.proxy, links = fan.links }
local names = {}
for file, driver in pairs(files) do
  names[#names + 1], Legacy[driver.family] = file, driver
end
table.sort(names)

local function each(visit)
  for raw, device in pairs(C4:GetDevices({ C4iNames = table.concat(names, ",") }) or {}) do
    if files[device.driverFileName] then
      visit(tonumber(raw), device, files[device.driverFileName])
    end
  end
end

-- The family of an original in the catalog that a legacy device can copy, or nil.
local function familyOf(row)
  local kind = row[6]
  local named = Catalog.kindOf(row[1])
  if kind == "color" or named == "dimmer" or named == "switch" or Catalog.profiles[row[1]:match("^[^/]+")] then
    return "light"
  elseif kind == "single-relay" then
    return "relay"
  end
  return (kind == "blind" or kind == "sensor") and kind or kind and kind:match("^(fan)%-") or nil
end

local function id(value)
  local n = tonumber(value)
  return n and n > 0 and n == math.floor(n) and n or nil
end

local function sources(rows)
  local found = {}
  for _, row in ipairs(rows) do
    if familyOf(row) then
      local source = id(row[1]:match("/(%d+)$"))
      if source then
        found[source] = row
      end
    end
  end
  return found
end

-- The device's own proxy, which scenes and Programming refer to. More than one is a driver that
-- this doesn't know.
local function proxyOf(device, file)
  local proxies = device.proxies or {}
  local key, entry = next(proxies)
  if key and not next(proxies, key) and type(entry) == "table" and entry.driverFileName == file then
    return id(key)
  end
end

local function read(device)
  local ok, properties = pcall(GetDeviceProperties, device)
  return ok and type(properties) == "table" and next(properties) and properties or nil
end

function Legacy.count()
  local count = 0
  each(function()
    count = count + 1
  end)
  return count
end

-- One row per device, ready or with the reason it isn't:
--   "unselected" it copies nothing          "unlisted" the original isn't shared
--   "renamed"    the original's name differs, so its ID may now belong to another device
--   "duplicate"  another device copies the same original
--   "keypad"     the installer chooses its original          "unknown" an unexpected driver
--   "inverted"   a relay set to Invert. What the old driver reverses isn't known, so the installer tests ours
--   "unreadable" its settings could not be read, so what it copies isn't known
function Legacy.review(rows)
  local originals, result, used = sources(rows), {}, {}
  each(function(own, device, driver)
    if own then
      local properties = read(own)
      local source = id(properties and properties["Device ID"])
      local row = {
        device = own,
        name = device.deviceName,
        room = device.roomName,
        roomId = id(device.roomId),
        family = driver.family,
      }
      result[#result + 1] = row
      if driver.family == "keypad" then
        row.issue = not properties and "unreadable" or source and "keypad" or "unselected"
      else
        row.proxy = driver.proxy and proxyOf(device, driver.proxy)
        -- Rooms, scenes and Programming show the proxy's name, not the driver's.
        row.name = row.proxy and C4:GetDeviceDisplayName(row.proxy) or row.name
        local setting = driver.setting
        local value = setting and properties and setting[3][properties[setting[1]]]
        row.setting = value and { [setting[2]] = value } or nil
        local original = source and originals[source]
        -- A family that doesn't match means that the ID now belongs to another device.
        original = original and familyOf(original) == driver.family and original or nil
        row.issue = not properties and "unreadable"
          or not source and "unselected"
          or driver.proxy and not row.proxy and "unknown"
          or properties["Invert Relay Input"] == "Invert" and "inverted"
          or not original and "unlisted"
          or nil
        if original then
          row.id, row.original, row.dims, row.kind = original[1], original[3], original[4], original[6]
          local chosen = tostring(properties["Device ID Selected"] or ""):match("^%[%d+%]%s*(.-)%s*$")
          if not row.issue and chosen and chosen ~= "" and chosen ~= original[3] then
            row.issue, row.previous = "renamed", chosen
          end
          used[source] = used[source] or {}
          table.insert(used[source], row)
        end
      end
    end
  end)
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
