-- Reusable isolated catalog fixture. No network, discovery or load commands.
local foundation = require("extend.foundation")
local Catalog = require("c4.catalog")
local Imports = require("c4.imports")
local Setup = require("c4.setup")
local server
local function channel(room, dims)
  return {
    origin = "local",
    name = "Reading lamp",
    dims = dims,
    labels = { room = room, device = "Reading lamp" },
    watch = function()
      return function() end, function()
        return 0
      end
    end,
  }
end
local states, listeners = { [100] = false, [101] = false, [202] = true }, {}
local module = {
  kind = "relay",
  origin = "local",
  name = "Test module",
  labels = { room = "Workshop", device = "Test module" },
  watch = function(port, emit)
    listeners[port] = emit
    return function()
      listeners[port] = nil
    end, function()
      return states[port]
    end
  end,
  command = function(port, action)
    states[port] = action == "close" or (action == "toggle" and not states[port])
    listeners[port](states[port])
    return true
  end,
}
local function start()
  Imports.install()
  local function paired()
    return true
  end
  Setup.install({
    client = { paired = paired },
    paired = function()
      return false
    end,
  })
  server = Catalog.server(function()
    return { module = module, study = channel("Study", true), office = channel("Office", false) }
  end, "fixture", Imports.receive)
  Imports.open("fixture", nil, server.receive, "fixture", "abcd")
end
foundation.install({
  start = start,
  destroy = function()
    Imports.close()
    if server then
      server.close()
    end
  end,
})
