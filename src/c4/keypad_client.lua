-- One fixed layout per destination.
local Endpoint = require("extend.endpoint")
local Links = require("extend.button_links")
local Lights = require("extend.link_lights")
local constants = require("constants")
local profiles = require("c4.keypad").profiles
local Client = {
  kind = "keypad",
  eventStatus = "Receiving keypad events",
  waiting = "Waiting for C4 Extend Connector. Check the connection in Quick Setup.",
}
Client.__index = Client

-- The proxy supplies the same Programming events as the original keypad, so
-- this driver declares none. A hold has no native event and only ends a link.
-- The proxy fires tap events from CLICK_COUNT. It ignores the click values
-- that KEYPAD_BUTTON_ACTION also documents.
local native = {
  down = { "KEYPAD_BUTTON_ACTION", "ACTION", 1 },
  up = { "KEYPAD_BUTTON_ACTION", "ACTION", 0 },
  press_1 = { "CLICK_COUNT", "COUNT", 1 },
  press_2 = { "CLICK_COUNT", "COUNT", 2 },
  press_3 = { "CLICK_COUNT", "COUNT", 3 },
}

local function layoutFor(key)
  return profiles[key:match("^[^/]+")]
end

function Client.new()
  local endpoint, publisher = Endpoint.new(), {}
  function publisher:publish(session, sequence)
    return endpoint:acceptOccurrence(session, sequence)
  end
  local client = setmetatable({ endpoint = endpoint, publisher = publisher, actions = {}, links = Links.new() }, Client)
  client.lights = Lights.new(function(link)
    client:sendLight(link)
  end)
  return client
end

-- Each button has the same three settings as on the original keypad.
local settings = { Follow_Bound_Color = "follow", On_Color = "on", Off_Color = "off" }

local function setting(button, name)
  local value = Properties["Button " .. button .. " " .. name:gsub("_", " ")]
  if name == "Follow_Bound_Color" then
    return value ~= "No"
  end
  return Lights.color(value)
end

-- An unassigned keypad has no buttons to set.
function Client.showSettings(count)
  for button = 1, 6 do
    for name in pairs(settings) do
      C4:SetPropertyAttribs(
        "Button " .. button .. " " .. name:gsub("_", " "),
        button <= count and constants.SHOW_PROPERTY or constants.HIDE_PROPERTY
      )
    end
  end
end

function Client:accepts(key)
  local layout = layoutFor(key)
  return layout and (not self.layout or self.layout == layout)
end

-- Links keep the original driver's IDs and names, so wiring carries over.
function Client:addLinks(key)
  if self:accepts(key) then
    for button, source in ipairs(layoutFor(key)) do
      self.links:add(source.link, "Button " .. button .. " Link")
      self.lights:add(source.link, {
        follow = setting(button, "Follow_Bound_Color"),
        on = setting(button, "On_Color") or "0000ff",
        off = setting(button, "Off_Color") or "000000",
      })
      for name, field in pairs(settings) do
        OPC["Button_" .. button .. "_" .. name] = function()
          self.lights:set(source.link, field, setting(button, name))
        end
      end
    end
  end
end

function Client:configure(key)
  if not self:accepts(key) then
    return false
  end
  if self.layout then
    return true
  end
  self.layout = layoutFor(key)
  -- Native keypad buttons occupy contiguous slots, starting at zero.
  -- Source event and link IDs are deliberately independent of those slots.
  self:addLinks(key)
  self.lights:start()
  Client.showSettings(#self.layout)
  local slots = 6 / #self.layout
  for button in ipairs(self.layout) do
    local id = (button - 1) * slots
    local name = "Button " .. button
    C4:SendToProxy(5001, "NEW_KEYPAD_BUTTON", {
      BUTTON_ID = id,
      NAME = name,
      SLOTS = slots,
      BUTTON_BEHAVIOR = 3,
      LED_BEHAVIOR = 2,
      ON_COLOR = "0000ff",
      OFF_COLOR = "000000",
      LOCK_COLORS = true,
    }, "NOTIFY")
    for gesture, action in pairs(native) do
      self.actions["Button" .. button .. "/" .. gesture] = {
        command = action[1],
        args = { BUTTON_ID = id, [action[2]] = action[3] },
      }
    end
  end
  return true
end

function Client:buttonAction(event)
  local action = self.actions[event]
  if action then
    C4:SendToProxy(5001, action.command, action.args, "NOTIFY")
  end
  self:link(event)
end

function Client:link(event)
  local button, gesture = event:match("^Button(%d)/([%w_]+)$")
  local source = button and self.layout[tonumber(button)]
  if source then
    self.links:event(source.link, gesture)
  end
end

function Client:connect(key)
  assert(self:configure(key))
  self.links:release()
  return self.endpoint:select(key)
end

function Client:feedback(session, sequence, value)
  -- An event-only baseline establishes readiness without a load state.
  return value == nil and self.endpoint:observe(session, true, sequence)
end

-- A button linked to nothing here keeps its original light.
function Client:sendLight(link)
  for button, source in ipairs(self.write and self.layout or {}) do
    if source.link == link then
      local light = self.lights:value(link)
      self.write(button, light and table.concat({ light.on, light.off, light.lit and 1 or 0 }, " ") or "original")
    end
  end
end

-- The original accepts lights only after it confirms this session.
function Client:showLights(write)
  self.write = write
  for _, source in ipairs(self.layout) do
    self:sendLight(source.link)
  end
end

-- Call this when the driver is deleted, while it can still reach the original.
function Client:returnLights()
  for button in ipairs(self.write and self.layout or {}) do
    self.write(button, "original")
  end
end

function Client:disconnect()
  self.write = nil
  self.links:release()
  self.endpoint:disconnect()
end

return Client
