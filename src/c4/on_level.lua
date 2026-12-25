-- This project owns the on level: the original dimmer uses it for a press on its own paddles. A new
-- light starts with the original's level, so a level set there before extending it is kept.
local persist = require("lib.persist")
local Settings = require("lib.light.settings")
local OnLevel = {}
local slot, default, on = "OnLevelShared", 100, 1

-- Watch the light's settings. Returns the function that takes the original's level and its writer.
function OnLevel.new(light)
  local original, write
  local function share()
    local mode = persist:get(Settings.P_ON_MODE)
    local level = light.settings:clickLevel()
    -- Previous has no level of its own.
    if not write or level == original or (mode and mode.id == Settings.PREVIOUS_ON_PRESET_ID) then
      return
    end
    original = level
    write(level)
  end
  local setting = light.setting
  function light:setting(...)
    setting(self, ...)
    share()
  end
  return function(level, send)
    original, write = level, nil
    local mode = persist:get(Settings.P_ON_MODE)
    local untouched = light.settings:clickLevel() == default and (not mode or mode.id == on)
    if not persist:get(slot) and untouched and level > 0 and level ~= default then
      light:setting("UPDATE_BRIGHTNESS_PRESET", { ID = on, NAME = "On", LEVEL = level })
      light:setting("SET_PRESET_LEVEL", { LEVEL = level })
    end
    persist:set(slot, true)
    write = send
    share()
  end
end

return OnLevel
