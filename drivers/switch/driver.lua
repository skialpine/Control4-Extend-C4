local foundation = require("extend.foundation")
local Experience = require("extend.experience")
local Lighting = require("extend.lighting")
local ControlLinks = require("c4.control_links")
local Child = require("c4.child")
local persist = require("lib.persist")
local kindOf = require("c4.wireless_io").kindOf
local ids = { proxy = 5001, relay = 2, links = require("c4.relay_button").links }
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
local relay = require("c4.relay_link").new(ids.proxy)

local function choose(kind)
  if kind == "single-relay" then
    return relay
  end
  Experience.bind(button, ids, function(handlers, key, handler)
    handlers[key] = handler
  end)
  companion = Lighting.new(button, false)
  ControlLinks.attach(companion)
  OBC[ids.relay] = function(_, _, connected)
    if connected and button.state then
      require("extend.relay").notify(ids.relay, button.state == "on", false)
    end
  end
  return companion
end

local function start()
  relay.show()
  local saved = persist:get("ImportedTarget")
  button:declare()
  if not Child.start(saved and choose(kindOf(saved.key)) or { choose = choose }) then
    UpdateProperty("Driver Status", "Add through C4 Extend Connector")
  end
end

foundation.install({
  init = function()
    local saved = persist:get("ImportedTarget")
    if saved and kindOf(saved.key) == "single-relay" then
      relay.addConnections(saved.key)
    end
  end,
  start = start,
  destroy = function()
    relay.disconnect()
    if companion then
      companion:returnLights()
    end
  end,
})
