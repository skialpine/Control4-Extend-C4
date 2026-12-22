-- A stopped ramp must end on the source's own level. An older dimmer holds at the level it
-- last reported, so nothing changes and it sends no new report.
require("c4_shim")
require("lib.utils")
local Link = require("c4.light_link")
local Server = require("c4.light_server")
local Exports = require("extend.exports")
local Lighting = require("extend.lighting")
local P = require("light_proxy_fake")

local key = "light_ip_control4_ldz-102-w.c4i/31/41"
Properties["Source Room"], Properties["Source Device"] = "", ""
function C4:UpdateProperty(name, value)
  Properties[name] = value
end
function C4:GetDevices()
  return {
    [41] = {
      roomName = "Den",
      deviceName = "Lamp",
      driverFileName = "light.c4i",
      protocol = { [31] = { driverFileName = "light_ip_control4_ldz-102-w.c4i" } },
    },
  }
end
C4.GetRoomID = nil

-- Readings are those of a physical LDZ-102, whose own ramp runs ahead of a straight line.
local function stopped(from, to, readings, held)
  local clock = require("c4_fixtures").virtualClock()
  local caps = { dimmer = "True", color_rate_behavior = "1" }
  ShimSetCapabilities(caps)
  local proxy = P.install(clock, { capabilities = caps })
  local position, sent = from, nil
  function C4:GetVariable()
    return tostring(position)
  end
  local install = C4.SendToDevice
  function C4:SendToDevice(id, command, params)
    if id ~= 41 then
      return install(self, id, command, params)
    end
    sent = { command = command, level = params.LEVEL }
  end
  local companion, control, refresh
  local transport = {}
  function transport:readState()
    if refresh then
      refresh()
    end
  end
  function transport:send(command)
    assert(control(command))
  end
  local engine = Lighting.proxy(transport, { links = P.LINKS, known = true })
  companion = Lighting.new(engine, true)
  engine:start()
  local grant, receive, server = { [key] = true }, nil, nil
  receive, control, refresh = Link.receiver("s", companion, key, function(frame)
    assert(server.receive(frame))
  end)
  local exports = Exports.new(Link.discover(require("c4.catalog").profiles))
  server = Server.open(exports, grant, "s", function(frame)
    assert(receive(frame))
  end, grant)
  server.offer()
  clock.run(5000)
  assert(proxy.level == from)
  proxy:send("RAMP_TO_LEVEL", { LEVEL = to, TIME = 6000 })
  local at = 0
  for _, reading in ipairs(readings) do
    clock.run(reading[1] - at)
    at, position = reading[1], reading[2]
    OnWatchedVariableChanged(41, 1001, tostring(position))
  end
  clock.run(2500 - at)
  proxy:send("SET_BRIGHTNESS_STOP")
  assert(sent.command == "SET_LEVEL" and sent.level == held)
  clock.run(300)
  assert(proxy.level == held, "The copy shows " .. tostring(proxy.level) .. ", the source " .. held)
  clock.run(10000)
  assert(proxy.level == held and #clock.errors == 0)
  -- A light that settles afterwards still shows.
  position = held + 1
  OnWatchedVariableChanged(41, 1001, tostring(position))
  assert(proxy.level == held + 1)
  server.close()
  companion:disconnect()
  C4.SendToDevice = install
  proxy:restore()
  clock.restore()
end
stopped(40, 100, { { 900, 46 }, { 1600, 56 }, { 2400, 69 } }, 69)
stopped(65, 5, { { 700, 63 }, { 1500, 54 }, { 2400, 34 } }, 34)
