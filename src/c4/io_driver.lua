return function(kind)
  local foundation = require("extend.foundation")
  local persist = require("lib.persist")
  local Child = require("c4.child")
  local RelayLink = require("c4.relay_link")
  local Source = require("extend.source")

  Source.register(function()
    return persist:get("ImportedTarget")
  end)
  local relay = RelayLink.new(kind)
  foundation.install({
    start = function()
      if not Child.start(relay) then
        UpdateProperty("Driver Status", "Add through C4 Extend Connector")
      end
    end,
    destroy = relay.disconnect,
  })
end
