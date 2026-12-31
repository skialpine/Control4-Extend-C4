local persist = require("lib.persist")
local Child = require("c4.child")
local remote = require("c4.remote").new()

require("extend.source").register(function()
  return persist:get("ImportedTarget")
end)
-- The number keys can hold a code for what is on the TV.
EC.suppressDebug.ExtendFrame = true
function EC.Beep(p)
  remote.beep(tointeger(p.Seconds) or 10)
end
function EC.Beep_Until_Button_Pressed()
  remote.beep(255)
end
require("extend.foundation").install({
  start = function()
    remote.start()
    if not Child.start(remote) then
      UpdateProperty("Driver Status", "Add through C4 Extend Connector")
    end
  end,
  destroy = remote.disconnect,
})
