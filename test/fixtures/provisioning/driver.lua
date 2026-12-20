-- Local catalog loopback. Only the simulated source knows about commands.
local foundation = require("extend.foundation")
local Catalog = require("c4.catalog")
local Imports = require("c4.imports")
local Setup = require("c4.setup")
local devices = require("bench.source").discover()
local sample = devices.dimmer
local binary = devices.switch
local server
local function discover()
  return {
    [sample.name] = sample,
    switch = binary,
    outlet = require("bench.source").light("outlet"),
    module = devices.module,
  }
end

local function replace()
  sample.name = "replacement"
  sample.labels.device = sample.name
end

function EC.ReplaceFixture()
  require("lib.persist"):set("Replaced", true)
  replace()
end

foundation.install({
  start = function()
    if require("lib.persist"):get("Replaced") then
      replace()
    end
    Catalog.profiles.switch = { dims = false }
    Catalog.profiles.outlet = { dims = false }
    Catalog.profiles.dimmer = { dims = true }
    Catalog.profiles.replacement = { dims = true }
    Imports.install()
    Setup.install({
      paired = function()
        return false
      end,
      client = {
        paired = function()
          return true
        end,
      },
    })
    server = Catalog.server(discover, "fixture", Imports.receive)
    Imports.open("fixture", nil, server.receive, "fixture", "fixture")
  end,
  destroy = function()
    Imports.close()
    if server then
      server.close()
    end
  end,
})
