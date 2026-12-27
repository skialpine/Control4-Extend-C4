-- One package per speed count, and per fan that reverses or not, all with this code. The package's
-- driver.xml says which.
require("c4.motion_driver")(require("extend.fan"), function(fan)
  return "fan-" .. fan:speeds()
end)
