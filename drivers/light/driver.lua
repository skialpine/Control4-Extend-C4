local foundation = require("extend.foundation")
require("c4.performance")
local receiver = require("c4.receiver")
local Lighting = require("extend.lighting")
local light = Lighting.proxy(receiver, { links = { top = 300, toggle = 301, bottom = 302 } })

local function start()
  local companion = Lighting.new(light, true)
  light:start()
  receiver.start(companion)
end

foundation.install({ start = start, destroy = receiver.destroy })
