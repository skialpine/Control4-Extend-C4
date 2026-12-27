-- One package per speed count, all with this code. The count comes from the package's driver.xml.
require("c4.motion_driver")(require("extend.fan"), function(fan)
  return "fan-" .. fan:speeds()
end)
