-- The buttons of a copy are those of its original.
local Endpoint = require("extend.endpoint")
local Links = require("extend.button_links")
local Lights = require("extend.link_lights")
local constants = require("constants")
local Keypad = require("c4.keypad")
local persist = require("lib.persist")
-- How many buttons have settings in driver.xml. Any others use the linked device's colors.
local SETTINGS = 10
local Client = {
  kind = "keypad",
  parse = Keypad.parse,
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
  for button = 1, SETTINGS do
    for name in pairs(settings) do
      C4:SetPropertyAttribs(
        "Button " .. button .. " " .. name:gsub("_", " "),
        button <= count and constants.SHOW_PROPERTY or constants.HIDE_PROPERTY
      )
    end
  end
end

-- Another original can take over only if its buttons are in the same places. The same original may have been
-- given other buttons.
function Client:accepts(key, buttons)
  local layout = Keypad.layout(key, buttons)
  if not layout or not self.layout or key == self.key then
    return layout ~= nil
  end
  for i, button in ipairs(layout) do
    local own = self.layout[i]
    if not own or own.id ~= button.id or own.slots ~= button.slots or own.link ~= button.link then
      return false
    end
  end
  return #layout == #self.layout
end

-- Call this from OnDriverInit with the saved original. Links keep the IDs of the original's own.
function Client:addLinks(key, buttons)
  for i, button in ipairs(Keypad.layout(key, buttons or self.saved()) or {}) do
    self.links:add(button.link, button.linkName)
    self.lights:add(button.link, { follow = setting(i, "Follow_Bound_Color"), on = "0000ff", off = "000000" })
    for name, field in pairs(settings) do
      local function apply()
        self.lights:set(button.link, field, setting(i, name))
      end
      apply()
      OPC["Button_" .. i .. "_" .. name] = apply
    end
  end
end

-- The buttons of the saved original, if its driver doesn't say them.
function Client.saved()
  return persist:get("KeypadButtons")
end

-- A copy starts with the original's colors.
local function takeColors(layout)
  for i, button in ipairs(layout) do
    for name, value in pairs({ On = button.on, Off = button.off }) do
      local red, green, blue = value:match("^(%x%x)(%x%x)(%x%x)$")
      local property = "Button " .. i .. " " .. name .. " Color"
      if i <= SETTINGS and Properties[property] then
        UpdateProperty(property, ("%d,%d,%d"):format(tonumber(red, 16), tonumber(green, 16), tonumber(blue, 16)))
      end
    end
  end
end

-- Gives the proxy the original's buttons. It keeps them, with their Programming, and ignores one that it has.
-- A button that was removed from the original, or made another size, goes here too.
function Client:configure(key, buttons)
  if not self:accepts(key, buttons) then
    return false
  end
  local layout, before, kept, has = Keypad.layout(key, buttons), self.layout, {}, {}
  self.key, self.layout, self.actions = key, layout, {}
  for _, button in ipairs(layout) do
    kept[button.id] = button
  end
  for _, old in ipairs(before or {}) do
    local now = kept[old.id]
    if not now then
      self.links:remove(old.link)
      self.lights:remove(old.link)
    end
    if not now or now.slots ~= old.slots then
      C4:SendToProxy(5001, "DELETE_KEYPAD_BUTTON", { BUTTON_ID = old.id }, "NOTIFY")
    else
      has[old.id] = true
      if now.name ~= old.name then
        C4:SendToProxy(5001, "KEYPAD_BUTTON_INFO", { BUTTON_ID = old.id, NAME = now.name }, "NOTIFY")
      end
    end
  end
  self:addLinks(key, buttons)
  if not before then
    self.lights:start()
  end
  Client.showSettings(#layout)
  for i, button in ipairs(layout) do
    if not has[button.id] then
      C4:SendToProxy(5001, "NEW_KEYPAD_BUTTON", {
        BUTTON_ID = button.id,
        NAME = button.name,
        SLOTS = button.slots,
        BUTTON_BEHAVIOR = 3,
        LED_BEHAVIOR = 2,
        ON_COLOR = "0000ff",
        OFF_COLOR = "000000",
        LOCK_COLORS = true,
      }, "NOTIFY")
    end
    for gesture, action in pairs(native) do
      self.actions["Button" .. i .. "/" .. gesture] = {
        command = action[1],
        args = { BUTTON_ID = button.id, [action[2]] = action[3] },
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
  local button, gesture = event:match("^Button(%d+)/([%w_]+)$")
  local source = button and self.layout[tonumber(button)]
  if source then
    self.links:event(source.link, gesture)
  end
end

function Client:connect(key, buttons)
  -- Before a changed keypad loses a link, so that nothing linked keeps ramping.
  self.links:release()
  if buttons and not self.layout then
    takeColors(buttons)
  end
  assert(self:configure(key, buttons))
  if buttons then
    persist:set("KeypadButtons", buttons)
  end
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
