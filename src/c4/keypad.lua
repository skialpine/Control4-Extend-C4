-- A layout records protocol event IDs and local button links independently.
-- Never infer either from the number of commands or the button position.
local buttons = require("extend.button_events")
local lights = require("extend.keypad_lights")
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

-- A linked device must be told whether a press was a click or a hold. The
-- original has no event for that, so time the press. A physical KPZ-11 clicked
-- at 255 ms and held at 320 ms, so split the difference.
local HOLD = 290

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

-- Only models proven with physical presses are shared.
local shared = "control4_keypad_kpz-11-w.c4i"

-- The peer names a button by position, and only its light. Without a value the
-- original gets its own settings back.
function M.indicate(device, layout)
  return function(button, value)
    local source = layout[button]
    if not source then
      return false
    end
    -- The driver numbers its lights as it does its links.
    local number = source.link - 200
    if value then
      return lights.show(device, number, value)
    end
    lights.restore(device, number)
    return true
  end
end

-- The peer may subscribe to a listed keypad and set its lights. It never presses it.
function M.discover(channels)
  for raw, device in pairs(C4:GetDevices({ C4iNames = shared }) or {}) do
    local id, layout = tonumber(raw), M.profiles[device.driverFileName]
    if id and layout and device.driverFileName == shared then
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
  return channels
end

return M
