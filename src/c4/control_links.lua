-- The connections a dimmer or switch controls other lights with, like a keypad.
local PaddleLinks = require("extend.paddle_links")
local Lights = require("extend.link_lights")

-- A linked device must be told whether a press was a click or a hold. The
-- original has no event for that, so time the press. A physical KPZ-11 clicked
-- at 255 ms and held at 320 ms, so split the difference.
local HOLD = 290

local TOP, BOTTOM = 203, 204
local buttons = { [TOP] = 1, [BOTTOM] = 2 }

-- The original's button lights follow its own load. A linked side instead shows
-- whether the linked light is on, in the original's own colors.
local function attach(companion)
  companion.links = PaddleLinks.new({ top = TOP, bottom = BOTTOM }, HOLD)
  local lights, write
  local function send(link)
    if write and companion.endpoint.session then
      local light = lights:value(link)
      write(buttons[link], light and "state " .. (light.lit and 1 or 0) or "original")
    end
  end
  lights = Lights.new(send)
  for link in pairs(buttons) do
    lights:add(link, {})
  end
  lights:start()
  -- The original accepts these only after it confirms this session.
  function companion:showLights(writer)
    write = writer
    for link in pairs(buttons) do
      send(link)
    end
  end
  -- Call this when the driver is deleted, while it can still reach the original.
  function companion:returnLights()
    for _, button in pairs(buttons) do
      if write and self.endpoint.session then
        write(button, "original")
      end
    end
  end
end

return { HOLD = HOLD, attach = attach }
