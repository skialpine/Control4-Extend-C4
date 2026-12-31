-- A single output has the same programming and connections with or without an app icon.
local log = require("lib.logging")
local Experience = require("extend.experience")
local Binary = require("extend.binary")
local Relay = require("extend.relay")
local Button = {}
local actions = { on = "close", off = "open", toggle = "toggle" }
Button.links = { top = 300, toggle = 301, bottom = 302 }

function Button.new(icon, send)
  local ids = { proxy = icon, relay = icon and 2 or 11, links = Button.links }
  local state = Binary.new(ids.relay)
  local target = { endpoint = state.endpoint }
  if not icon then
    for key, id in pairs(Button.links) do
      local name = ({ top = "On", toggle = "Toggle", bottom = "Off" })[key]
      C4:AddDynamicBinding(id, "CONTROL", true, name .. " Button Link", "BUTTON_LINK", false, false)
    end
  end
  function target:showing()
    return state:showing()
  end
  function target:confirmed()
    local on = self:showing()
    if on ~= nil then
      return on and "on" or "off"
    end
  end
  function target:command(action)
    if action and self.endpoint.observation == nil then
      log:trace("Relay rejected %s without confirmed state", action)
    end
    if not action then
      return false
    end
    return self.endpoint:request(function(port)
      return send(port, state:asks(actions[action]))
    end)
  end
  Experience.bind(target, ids, function(handlers, key, handler)
    if handlers == RFP or handlers == EC then
      handlers[key] = function(first, command, params)
        log:trace(
          "Relay input %s %s %s state=%s inverted=%s",
          handlers == RFP and "binding" or "Programming",
          tostring(key),
          handlers == RFP and tostring(command) or "",
          target:confirmed() or "unknown",
          tostring(state.inverted)
        )
        return handler(first, command, params)
      end
    else
      handlers[key] = handler
    end
  end)
  OBC[ids.relay] = function(_, _, connected)
    if connected then
      Relay.notify(ids.relay, target:showing(), false)
    end
  end
  local function publish(event)
    log:trace(
      "Relay output binding=%d state=%s event=%s",
      ids.relay,
      target:confirmed() or "unknown",
      tostring(event or "snapshot")
    )
    Experience.publish(ids, target:confirmed() or "unavailable", event)
  end
  function target:invert(value)
    state.inverted = value
    publish()
  end
  function target:snapshot(session, sequence, closed)
    local known = self.endpoint.observation ~= nil
    if not self.endpoint:observe(session, closed, sequence) then
      return false
    end
    publish(known and closed == nil and 1002 or nil)
    return true
  end
  function target:transition(session, sequence, closed)
    if closed == nil or not self.endpoint:acceptOccurrence(session, sequence) then
      return false
    end
    self.endpoint:observe(session, closed)
    local on = self:showing()
    publish(icon and (on and 1000 or 1001) or (on and 2 or 1))
    return true
  end
  function target:lost(offline)
    local known = self.endpoint.observation ~= nil
    self.endpoint:disconnect()
    publish(offline and known and 1002 or nil)
  end
  return target
end
return Button
