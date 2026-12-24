-- The connections a dimmer or switch controls other lights with, like a keypad.
local PaddleLinks = require("extend.paddle_links")

-- A linked device must be told whether a press was a click or a hold. The
-- original has no event for that, so time the press. A physical KPZ-11 clicked
-- at 255 ms and held at 320 ms, so split the difference.
local HOLD = 290

local function new()
  return PaddleLinks.new({ top = 203, bottom = 204 }, HOLD)
end

return { HOLD = HOLD, new = new }
