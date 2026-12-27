-- A layout records protocol event IDs and local button links independently.
-- Never infer either from the number of commands or the button position.
local buttons = require("extend.button_events")
local lights = require("extend.keypad_lights")
local Observed = require("extend.observed_keypad")
local Link = require("c4.light_link")
local json = require("JSON")
local HOLD = require("c4.control_links").HOLD
local M = {}

-- The two-button model uses the outer positions of the three-button
-- model. The three-button definition also lists unused events 7 through 12.
-- The native Programming editor confirmed every tap ID on all three models.
local positions = {
  { down = 1, up = 2, link = 200, taps = { 5001, 5002, 5003 } },
  { down = 3, up = 4, link = 201, taps = { 5101, 5102, 5103 } },
  { down = 5, up = 6, link = 202, taps = { 5201, 5202, 5203 } },
  { down = 7, up = 8, link = 203, taps = { 5301, 5302, 5303 } },
  { down = 9, up = 10, link = 204, taps = { 5401, 5402, 5403 } },
  { down = 11, up = 12, link = 205, taps = { 5501, 5502, 5503 } },
}
M.profiles = {
  ["control4_keypad_kpz-11-w.c4i"] = { positions[1], positions[3] },
  ["control4_keypad_kpz-31-w.c4i"] = { positions[1], positions[2], positions[3] },
  ["control4_keypad_kpz-61-w.c4i"] = positions,
}

-- A keypad on Control4's keypad proxy has the buttons that its installer gave it, so the catalog carries
-- them: each one's ID, height in slots, name, and on and off colors.
local function encode(buttons)
  local list = {}
  for i, button in ipairs(buttons) do
    list[i] = { button.id, button.slots, button.name, button.on or "", button.off or "" }
  end
  return json:encode(list)
end

-- The buttons from the catalog, from top to bottom, or nil if they can't be a keypad's.
function M.parse(text)
  local ok, list = pcall(json.decode, json, tostring(text))
  if not ok or type(list) ~= "table" or #list == 0 then
    return nil
  end
  local layout, free = {}, 0
  for i, item in ipairs(list) do
    local id, slots, name, on, off = unpack(type(item) == "table" and item or {})
    if tointeger(id) ~= id or tointeger(slots) ~= slots or type(name) ~= "string" or id < free or slots < 1 then
      return nil
    end
    free = id + slots
    layout[i] = {
      id = id,
      slots = slots,
      name = name,
      on = tostring(on):match("^%x%x%x%x%x%x$"),
      off = tostring(off):match("^%x%x%x%x%x%x$"),
      -- The original's proxy numbers its links the same way.
      link = 300 + 3 * id,
      linkName = name .. " Button Link",
    }
  end
  return layout
end

-- What the copy of an original has: each button's ID, slots, name and link. `buttons` is the catalog's
-- list, which only a keypad on the proxy needs.
function M.layout(key, buttons)
  local profile = M.profiles[key:match("^[^/]+")]
  if not profile then
    return key:match("^keypad:") and buttons or nil
  end
  local layout, slots = {}, 6 / #profile
  for i, source in ipairs(profile) do
    local name = "Button " .. i
    layout[i] = { id = (i - 1) * slots, slots = slots, name = name, link = source.link, linkName = name .. " Link" }
  end
  return layout
end

-- How long a lost connection keeps the original's lights before they go back.
local GRACE = 30000

-- Event-only exports start a fresh sequence with no state to replay. Presses,
-- releases and taps come from the original and are never derived from timing.
function M.watch(device, layout)
  return function(emit)
    local stop = buttons.subscribe(device, layout, "native", HOLD, function(key, kind, count)
      local action = count and "press_" .. count or kind
      emit("event", "Button" .. key .. "/" .. action)
    end, true)
    return function()
      stop()
      lights.release(device, GRACE)
    end, function()
      return nil
    end
  end
end

-- The peer names a button by position, and only its light. Without a value the
-- original gets its own settings back.
function M.indicate(device, layout)
  return function(button, value)
    local source = layout[button]
    if not source then
      return false
    end
    -- An older driver numbers its lights as it does its links.
    local number = source.id or source.link - 200
    if value then
      return lights.show(device, number, value, source.id ~= nil)
    end
    lights.restore(device, number)
    return true
  end
end

-- The peer may subscribe to a listed keypad and set its lights. It never presses it. An earlier Connector
-- can't add a keypad on the proxy.
function M.discover(channels, any)
  local files = {}
  for file in pairs(M.profiles) do
    files[#files + 1] = file
  end
  for raw, device in pairs(C4:GetDevices({ C4iNames = table.concat(files, ",") }) or {}) do
    local id, layout = tonumber(raw), M.profiles[device.driverFileName]
    if id and layout then
      channels[device.driverFileName .. "/" .. id] = {
        origin = "local",
        kind = "keypad",
        name = device.deviceName,
        labels = require("extend.source").describe(id, device),
        watch = M.watch(id, layout),
        indicate = M.indicate(id, layout),
      }
    end
  end
  if any then
    Observed.each(function(found)
      local key, layout = Link.key("keypad", found.file, found.owner, found.proxy), {}
      local shows = encode(found.buttons)
      for i, button in ipairs(found.buttons) do
        layout[i] = Observed.events(button.id)
        layout[i].id = button.id
      end
      if key and M.parse(shows) then
        channels[key] = {
          origin = "local",
          kind = "keypad",
          shows = shows,
          name = found.row.deviceName,
          labels = require("extend.source").describe(found.proxy, found.row),
          watch = M.watch(found.proxy, layout),
          indicate = M.indicate(found.proxy, layout),
        }
      end
    end)
  end
  return channels
end

return M
