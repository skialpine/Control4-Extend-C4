-- Subscribe only to a selected native light proxy with classified taps.
-- The caller owns selection and stops this subscription before changing sessions.
local Paddles = require("extend.paddles")
local subscription = require("extend.subscription")

local keys = {
  [1] = "Top/down",
  [2] = "Top/up",
  [3] = "Bottom/down",
  [4] = "Bottom/up",
  [5] = "level",
}
for count = 1, 3 do
  keys[5000 + count] = Paddles.tap("top", count)
  keys[5100 + count] = Paddles.tap("bottom", count)
end

local function subscribe(device, emit)
  return subscription.subscribe(device, keys, emit)
end

return { subscribe = subscribe }
