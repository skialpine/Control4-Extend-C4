-- A layout records protocol event IDs and local button links independently.
-- Never infer either from the number of commands or the button position.
local buttons = require("extend.button_events")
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

-- Event-only exports start a fresh sequence with no state to replay.
function M.watch(device, layout, window, hold)
  -- The longest release-to-press gap in a recorded triple tap was 361 ms.
  window = window or (layout[1].taps and "native" or 400)
  -- A physical KPZ-11 still sent a tap after a 235 ms press. From 320 ms it
  -- sent none and a linked dimmer ramped. The exact limit lies between them.
  hold = hold or 280
  return function(emit)
    local stop = buttons.subscribe(device, layout, window, hold, function(key, kind, count)
      local action = count and "press_" .. count or kind
      emit("event", "Button" .. key .. "/" .. action)
    end, true)
    return stop, function()
      return nil
    end
  end
end

-- Only models proven with physical presses are shared.
local shared = "control4_keypad_kpz-11-w.c4i"

-- Read only. The peer may subscribe to a listed keypad and never presses it.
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
      }
    end
  end
  return channels
end

return M
