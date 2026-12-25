local foundation = require("extend.foundation")
require("c4.performance")
local receiver = require("c4.receiver")
local Lighting = require("extend.lighting")
local ControlLinks = require("c4.control_links")
local OnLevel = require("c4.on_level")
local light = Lighting.proxy(receiver, { links = { top = 300, toggle = 301, bottom = 302 } })

local companion

local function start()
  companion = Lighting.new(light, true, 5001)
  ControlLinks.attach(companion)
  companion.onLevel = OnLevel.new(light)
  light:start()
  receiver.start(companion)
end

foundation.install({
  start = start,
  destroy = function()
    if companion then
      companion:returnLights()
    end
    receiver.destroy()
  end,
})
