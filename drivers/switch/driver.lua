local foundation = require("extend.foundation")
local Experience = require("extend.experience")
local Lighting = require("extend.lighting")
local ControlLinks = require("c4.control_links")
local Child = require("c4.child")
local persist = require("lib.persist")
local ids = { proxy = 5001, relay = 2, links = { top = 300, toggle = 301, bottom = 302 } }
local button = {}

require("extend.source").register(function()
  return persist:get("ImportedTarget")
end)

function button:confirmed()
  return self.state
end

function button:command(action)
  if not self.state or not action then
    return false
  end
  local on = action == "on" or (action == "toggle" and self.state == "off")
  return Child.send({ setsLevel = true, on = on })
end

function button:report(report)
  local state = report.on and "on" or "off"
  local event = self.state and state ~= self.state and (report.on and 1000 or 1001)
  self.state = state
  Experience.publish(ids, state, event)
end

function button:lost()
  local event = self.state and 1002
  self.state = nil
  Experience.publish(ids, "unavailable", event)
end

function button:declare()
  self.state = nil
  Experience.publish(ids, "unavailable")
end

local companion

local function start()
  Experience.bind(button, ids, function(handlers, key, handler)
    handlers[key] = handler
  end)
  button:declare()
  companion = Lighting.new(button, false)
  ControlLinks.attach(companion)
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
