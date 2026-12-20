-- One fixed layout per destination. The proxy owns the native button links.
local Endpoint = require("extend.endpoint")
local Publisher = require("extend.publisher")
local profiles = require("c4.keypad").profiles
local Client = {
  kind = "keypad",
  eventStatus = "Receiving keypad events",
  waiting = "Waiting for Extend Connector. Check the connection in Quick Setup.",
}
Client.__index = Client

-- Press and Release are independent Programming events. Only classified
-- gestures drive the link, so a double tap cannot also operate it twice.
local gestures = {
  { "down", "Press" },
  { "up", "Release" },
  { "press_1", "Single Tap", 2 },
  { "press_2", "Double Tap", 3 },
  { "press_3", "Triple Tap", 4 },
  { "hold_start", "Hold", 1 },
  { "release", "Release after hold", 0 },
}

function Client.new()
  local endpoint = Endpoint.new()
  return setmetatable({ endpoint = endpoint, publisher = Publisher.new(endpoint, "Keypad"), actions = {} }, Client)
end

function Client:accepts(key)
  local layout = profiles[key:match("^[^/]+")]
  return layout and (not self.layout or self.layout == layout)
end

function Client:configure(key)
  if not self:accepts(key) then
    return false
  end
  if self.layout then
    return true
  end
  self.layout = profiles[key:match("^[^/]+")]
  -- Native keypad buttons occupy contiguous slots, starting at zero.
  -- Source event and link IDs are deliberately independent of those slots.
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
    for _, gesture in ipairs(gestures) do
      local event = "Button" .. button .. "/" .. gesture[1]
      self.publisher:declare(event, name .. " " .. gesture[2])
      if gesture[3] then
        self.actions[event] = { BUTTON_ID = id, ACTION = gesture[3] }
      end
    end
  end
  return true
end

function Client:buttonAction(event)
  local action = self.actions[event]
  if action then
    C4:SendToProxy(5001, "KEYPAD_BUTTON_ACTION", action, "NOTIFY")
  end
end

function Client:connect(key)
  assert(self:configure(key))
  return self.endpoint:select(key)
end

function Client:feedback(session, sequence, value)
  -- An event-only baseline establishes readiness without a load state.
  return value == nil and self.endpoint:observe(session, true, sequence)
end

function Client:disconnect()
  self.endpoint:disconnect()
end

return Client
