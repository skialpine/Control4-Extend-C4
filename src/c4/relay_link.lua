-- One project subscription per module, with independent sequences per port.
local Binary = require("extend.binary")
local Relay = require("extend.relay")
local Link = require("c4.binary_link")
local IO = require("c4.wireless_io")
local metrics = require("c4.performance")
local values = require("lib.values")
local M = {}
local THERMOMETER = 300
local actions = { OPEN = "open", CLOSE = "close", TOGGLE = "toggle" }

function M.open(channel, tag, write)
  local stops, stopReadings = {}
  local ports = channel.ports or IO.wireless
  local function offer()
    for port in pairs(ports) do
      stops[port] = Binary.stream(function(emit, refresh)
        return channel.watch(port, emit, refresh)
      end, Link.sender(tag, port, write))
    end
    if channel.readings then
      stopReadings = channel.readings(function(id, value)
        write(table.concat({ "temp", tag, id, value }, " ") .. "\n")
      end)
    end
  end
  local function receive(frame)
    local stream, id, action = frame:match("^relay (%S+) (%d+) (%a+)\n$")
    local port = tonumber(id)
    if stream ~= tag or not stops[port] or ports[port] ~= "RELAY" or not channel.command then
      return false
    end
    if action ~= "open" and action ~= "close" and action ~= "toggle" then
      return false
    end
    return channel.command(port, action)
  end
  local function close()
    for port, stop in pairs(stops) do
      stop()
      stops[port] = nil
    end
    if stopReadings then
      stopReadings()
      stopReadings = nil
    end
  end
  return { offer = offer, receive = receive, close = close }
end

-- The original names no unit, so the installer chooses the scale. Its variables stay as reported.
local function publish()
  local reading = values:getValue("TEMPERATURE")
  local value = reading and tonumber(reading.value)
  if value then
    local params = SensorValueParams(value, Properties["Temperature Scale"]:upper())
    C4:SendToProxy(THERMOMETER, "VALUE_CHANGED", params, "NOTIFY")
  end
end

local function thermometer()
  OPC.Temperature_Scale = publish
  OBC[THERMOMETER] = function(_, _, connected)
    if connected then
      publish()
    end
  end
  RFP[THERMOMETER] = function(_, command)
    if command == "GET_VALUE" then
      publish()
    end
  end
end

-- The last reading stays while the link is down, as a relay's state does.
local function temperature(tag, frame)
  local stream, id, value = frame:match("^temp (%S+) (%d+) (%-?%d+%.?%d*)\n$")
  local name = stream == tag and IO.temperatures[tonumber(id)]
  if name then
    values:update(name, value, "NUMBER")
    if name == "TEMPERATURE" then
      publish()
    end
  end
  return name and true or false
end

function M.new(kind)
  local ports = kind == "extender" and IO.profiles[IO.extender] or IO.wireless
  local targets, retire, dispatch = {}
  if kind ~= "extender" then
    thermometer()
  end
  for port in pairs(ports) do
    local target = Binary.new(port)
    targets[port] = target
    OBC[port] = function(_, _, connected)
      if connected then
        Relay.notify(port, target.endpoint.observation, false)
      end
    end
    if ports[port] == "RELAY" then
      RFP[port] = Relay.handler(actions, function(action)
        if not dispatch then
          return false
        end
        return target.endpoint:request(function()
          local started = metrics:start("relay.dispatch")
          dispatch(port, action)
          metrics:finish(started, "ok")
          return true
        end, action)
      end)
    end
  end
  local function disconnect()
    if retire then
      retire()
    end
    retire, dispatch = nil, nil
  end
  local function connect(tag, write, control)
    disconnect()
    local receive
    receive, retire = Link.receiver(tag, targets)
    UpdateProperty("Driver Status", "Waiting for feedback")
    if control then
      dispatch = function(port, action)
        write(table.concat({ "relay", tag, port, action }, " ") .. "\n")
      end
    end
    return function(frame)
      local started = metrics:start("relay.feedback")
      local accepted = receive(frame) or (kind ~= "extender" and temperature(tag, frame))
      metrics:finish(started, accepted and "ok" or "rejected")
      if accepted then
        UpdateProperty("Driver Status", control and "Connected" or "Connected. Outputs are read only")
      end
      return accepted
    end
  end
  return { kind = kind or "relay", connectPorts = connect, disconnect = disconnect }
end
return M
