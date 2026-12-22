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
  hold = hold or 600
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

return M
