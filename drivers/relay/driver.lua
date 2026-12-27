local foundation = require("extend.foundation")
local persist = require("lib.persist")
local Child = require("c4.child")
local relay = require("c4.relay_link").new()

local function saved()
  return persist:get("ImportedTarget")
end
require("extend.source").register(saved)
foundation.install({
  init = function()
    local target = saved()
    if target then
      relay.addConnections(target.key)
    end
  end,
  start = function()
    relay.show()
    if not Child.start(relay) then
      UpdateProperty("Driver Status", "Add through C4 Extend Connector")
    end
  end,
  destroy = relay.disconnect,
})
