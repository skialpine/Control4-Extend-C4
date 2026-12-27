local foundation = require("extend.foundation")
local persist = require("lib.persist")
local Child = require("c4.child")
local client = require("c4.keypad_client").new()

local function saved()
  return persist:get("ImportedTarget")
end
require("extend.source").register(saved)
foundation.install({
  init = function()
    local target = saved()
    if target then
      client:addLinks(target.key)
    end
  end,
  start = function()
    local target = saved()
    if target then
      client:configure(target.key, client.saved())
    end
    if not Child.start(client) then
      client.showSettings(0)
      UpdateProperty("Driver Status", "Unassigned keypad. Preview only.")
    end
  end,
  destroy = function()
    client:returnLights()
    client:disconnect()
  end,
})
