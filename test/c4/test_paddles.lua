require("c4_shim")
require("lib.utils")
local paddles = require("c4.paddles")
local received = {}
local stop = paddles.subscribe(41, function(key)
  received[#received + 1] = key
end)
local function check(id, key)
  local before = #received
  OnDeviceEvent(41, id)
  assert(#received == before + 1 and received[#received] == key, tostring(id))
end

check(1, "Top/down")
check(2, "Top/up")
check(3, "Bottom/down")
check(4, "Bottom/up")
check(5, "level")
check(5001, "Top/press_1")
check(5002, "Top/press_2")
check(5003, "Top/press_3")
check(5101, "Bottom/press_1")
check(5102, "Bottom/press_2")
check(5103, "Bottom/press_3")
OnDeviceEvent(42, 5102)
stop()
OnDeviceEvent(41, 5102)
assert(#received == 11)
