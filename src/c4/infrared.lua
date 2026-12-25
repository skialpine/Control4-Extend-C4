local bindings = require("lib.bindings")
local Infrared = {}

-- Director forgets a dynamic connection when the driver restarts.
function Infrared.restore()
  bindings:restoreBindings()
end

-- An IR port has no consumer to go through, so the Connector becomes one. The
-- module takes its IR settings from a bound device, so bind only on first use.
function Infrared.send(provider, port, name, verb, data)
  local entry = bindings:getOrAddDynamicBinding("Infrared", provider .. "/" .. port, "CONTROL", false, name, "IR_OUT")
  if not entry then
    return false
  end
  Bind(provider, port, C4:GetDeviceID(), entry.bindingId, "IR_OUT")
  C4:SendToProxy(entry.bindingId, verb, { data = data })
  return true
end

return Infrared
