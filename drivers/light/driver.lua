local foundation = require("extend.foundation")
require("c4.performance")
local Lighting = require("extend.lighting")
local ControlLinks = require("c4.control_links")
local OnLevel = require("c4.on_level")
local Child = require("c4.child")
local persist = require("lib.persist")
local transport = {}
function transport:send(command)
  return Child.send(command)
end
function transport:readState()
  return Child.read()
end
local light = Lighting.proxy(transport, {
  links = { top = 300, toggle = 301, bottom = 302 },
  color = true,
  cct = true,
})

require("extend.source").register(function()
  return persist:get("ImportedTarget")
end)

local companion

local function start()
  companion = Lighting.new(light, true, 5001)
  ControlLinks.attach(companion)
  companion.onLevel = OnLevel.new(light)
  light:start()
  if not Child.start(companion) then
    UpdateProperty("Driver Status", "Add through C4 Extend Connector")
  end
end

foundation.install({
  start = start,
  destroy = function()
    if companion then
      companion:returnLights()
    end
  end,
})
