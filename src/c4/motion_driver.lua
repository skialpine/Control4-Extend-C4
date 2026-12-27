-- Extend Blind and Extend Fan. The shared Device owns the Control4 side, and this carries its states and
-- requests. kind(device) returns the original's kind in the catalog.
local foundation = require("extend.foundation")
local persist = require("lib.persist")
local log = require("lib.logging")
local Stream = require("extend.state_stream")
local Child = require("c4.child")

-- `options` go to the Device. `ready(device)` runs once it has started.
return function(Device, kind, options, ready)
  local device, copy, current
  local side = {}
  function side.state()
    return current
  end
  function side.request(_, change)
    if not current then
      return side.unready()
    end
    copy.request(change)
    return true
  end
  function side.read()
    if copy then
      copy.read()
    end
  end
  function side.refuse(_, message)
    log:info(message)
    return false
  end
  function side.unready()
    return side.refuse(nil, "The original's state is not known yet, so nothing was sent.")
  end

  local function take(state, key, answer)
    local previous = current
    current = state
    device:publish(state, previous, key, answer)
  end

  local companion = {}
  function companion.connectPorts(stream, write, _, key)
    UpdateProperty("Driver Status", "Waiting for feedback")
    copy = Stream.copy(stream, write, function(state, answer)
      take(state, key, answer)
      UpdateProperty("Driver Status", state and "Connected" or "Waiting for the original to report")
    end)
    return copy.receive
  end
  function companion.disconnect()
    take(nil)
  end

  require("extend.source").register(function()
    return persist:get("ImportedTarget")
  end)
  foundation.install({
    start = function()
      device = Device.new(5001, side, options)
      companion.kind = kind(device)
      device:bind(function(handlers, key, handler)
        handlers[key] = handler
      end)
      if device.start then
        device:start()
      end
      if ready then
        ready(device)
      end
      if not Child.start(companion) then
        UpdateProperty("Driver Status", "Add through C4 Extend Connector")
      end
    end,
  })
end
