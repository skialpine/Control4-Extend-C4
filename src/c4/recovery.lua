-- A Director add can outlive this paired Connector. Only offer devices
-- created since the request, and require explicit confirmation on retry.
local persist = require("lib.persist")
local Recovery = {}

function Recovery.slot(origin, key)
  return "PendingImport/" .. origin .. "/" .. key
end

local function inventory(file)
  return C4:GetDevices({ C4iNames = file })
end

function Recovery.begin(slot, need)
  local devices = inventory(need.file)
  if not devices then
    return false
  end
  local prior = {}
  for id, row in pairs(devices) do
    if row.driverFileName == need.file then
      prior[tostring(id)] = true
    end
  end
  persist:set(slot, { family = need.family, file = need.file, room = need.room, name = need.name, prior = prior })
  return persist:get(slot) ~= nil
end

local function candidate(saved, assigned)
  local devices = inventory(saved.file)
  if not devices then
    return nil
  end
  local match = 0
  for raw, row in pairs(devices) do
    if
      row.driverFileName == saved.file
      and not saved.prior[tostring(raw)]
      and row.deviceName == saved.name
      and tonumber(row.roomId or row.roomID) == saved.room
    then
      if match ~= 0 then
        return nil
      end
      match = tonumber(raw)
    end
  end
  if match == 0 then
    return 0
  end
  for _, id in pairs(assigned) do
    if id == match then
      return nil
    end
  end
  local ok, answer = pcall(SendUIRequest, match, "EXTEND_UNUSED", {})
  if ok and answer == "<unused>yes</unused>" then
    return match
  end
end

function Recovery.review(slot, assigned)
  local saved = persist:get(slot)
  if saved then
    return {
      family = saved.family,
      name = saved.name,
      room = saved.room,
      file = saved.file,
      id = candidate(saved, assigned),
    }
  end
end

return Recovery
