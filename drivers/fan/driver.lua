-- One package per speed count, and per fan that reverses or not, all with this code. The package's
-- driver.xml says which.
local constants = require("constants")
local start = "Power on speed"

require("c4.motion_driver")(require("extend.fan"), function(fan)
  return "fan-" .. fan:speeds()
end, {
  startsAtPreset = function()
    return Properties[start] == "Preset speed"
  end,
}, function(fan)
  -- An on/off fan has only one speed.
  C4:SetPropertyAttribs(start, fan:speeds() > 1 and constants.SHOW_PROPERTY or constants.HIDE_PROPERTY)
end)
