-- No device discovery, physical bindings or output calls in the test origin.
local listeners, state = {}, { dimmer = 0, switch = 0, outlet = 0, [100] = false, [101] = false, [202] = false }
local function watch(key, emit)
  listeners[key] = emit
  return function()
    listeners[key] = nil
  end, function()
    return state[key]
  end
end
local function light(key)
  return {
    origin = "local",
    dims = key == "dimmer",
    name = key,
    labels = { room = "Fixture", device = key },
    watch = function(emit)
      return watch(key, emit)
    end,
    command = function(_, value, ms)
      if value ~= "stop" then
        state[key] = ms > 0 and 50 or value
      end
      listeners[key]("state", state[key])
      return true
    end,
  }
end
local module = {
  origin = "local",
  name = "Module",
  kind = "relay",
  labels = { room = "Fixture", device = "Module" },
  watch = watch,
  command = function(port, action)
    if port ~= 100 and port ~= 101 then
      return false
    end
    state[port] = action == "close" or (action == "toggle" and not state[port])
    listeners[port](state[port])
    return true
  end,
}
local catalog = { dimmer = light("dimmer"), switch = light("switch"), module = module }
-- Inject only simulated source events. All timing comes from the drivers.
function EC.Simulate(p)
  if p.KEY == "contact" and listeners[202] then
    state[202] = not state[202]
    listeners[202](state[202])
  elseif (p.KEY == "dimmer" or p.KEY == "switch" or p.KEY == "outlet") and listeners[p.KEY] then
    local emit = listeners[p.KEY]
    for _, side in ipairs({ "top", "bottom" }) do
      local label = side == "top" and "Top" or "Bottom"
      emit("event", label .. "/down")
      emit("event", label .. "/up")
      for count = 1, 3 do
        emit("event", require("extend.paddles").tap(side, count))
      end
    end
    emit("event", "level")
  end
end
return {
  light = light,
  discover = function()
    return catalog
  end,
}
