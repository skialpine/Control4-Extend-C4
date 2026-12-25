-- One project subscription per module, with independent sequences per port.
local Binary = require("extend.binary")
local Relay = require("extend.relay")
local Link = require("c4.binary_link")
local IO = require("c4.wireless_io")
local metrics = require("c4.performance")
local values = require("lib.values")
local M = {}
local actions = { OPEN = "open", CLOSE = "close", TOGGLE = "toggle" }
local infrared = { PULSE = true, START = true, FORCE_START = true, STOP = true }

function M.open(channel, tag, write)
  local stops, held, stopReadings = {}, {}
  local ports = channel.ports or IO.wireless
  local function offer()
    for port, class in pairs(ports) do
      if class ~= "IR_OUT" then
        stops[port] = Binary.stream(function(emit, refresh)
          return channel.watch(port, emit, refresh)
        end, Link.sender(tag, port, write))
      end
    end
    if channel.readings then
      stopReadings = channel.readings(function(id, value)
        write(table.concat({ "temp", tag, id, value }, " ") .. "\n")
      end)
    end
  end
  local function transmit(frame)
    local stream, id, verb, data = frame:match("^ir (%S+) (%d+) ([%u_]+) (%S+)\n$")
    local port = tonumber(id)
    if not held or stream ~= tag or ports[port] ~= "IR_OUT" or not infrared[verb] then
      return false
    end
    data = C4:Base64Decode(data)
    -- A held button repeats until its STOP. Keep the code to send that if the link drops.
    held[port] = (verb == "START" or verb == "FORCE_START") and data or nil
    return channel.infrared(port, verb, data)
  end
  local function receive(frame)
    if frame:match("^ir ") then
      return transmit(frame)
    end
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
    for port, data in pairs(held or {}) do
      channel.infrared(port, "STOP", data)
    end
    held = nil
    if stopReadings then
      stopReadings()
      stopReadings = nil
    end
  end
  return { offer = offer, receive = receive, close = close }
end

-- The variables stay as the original reports them.
local function publish(binding, sensor)
  local reading = values:getValue(sensor.variable)
  local value = reading and tonumber(reading.value)
  if value then
    local params = SensorValueParams(value, sensor.scale or Properties["Temperature Scale"]:upper())
    C4:SendToProxy(binding, "VALUE_CHANGED", params, "NOTIFY")
  end
end

local function connectSensors(sensors)
  for binding, sensor in pairs(sensors) do
    if not sensor.scale then
      OPC.Temperature_Scale = function()
        publish(binding, sensor)
      end
    end
    OBC[binding] = function(_, _, connected)
      if connected then
        publish(binding, sensor)
      end
    end
    RFP[binding] = function(_, command)
      if command == "GET_VALUE" then
        publish(binding, sensor)
      end
    end
  end
end

-- The last reading stays while the link is down, as a relay's state does.
local function reading(layout, tag, frame)
  local stream, id, value = frame:match("^temp (%S+) (%d+) (%-?%d+%.?%d*)\n$")
  local variable = stream == tag and layout.variables and layout.variables[tonumber(id)]
  if not variable then
    return false
  end
  values:update(variable.name, value, "NUMBER")
  for binding, sensor in pairs(layout.sensors) do
    if sensor.variable == variable.name then
      publish(binding, sensor)
    end
  end
  return true
end

function M.new(kind)
  kind = kind or "relay"
  local layout = IO.layouts[kind]
  local targets, retire, dispatch, transmit = {}
  connectSensors(layout.sensors or {})
  for port, class in pairs(layout.ports) do
    local target = Binary.new(port)
    if class == "IR_OUT" then
      RFP[port] = function(_, verb, params)
        if transmit and infrared[verb] and params and params.data then
          transmit(port, verb, params.data)
        end
      end
    else
      targets[port] = target
      OBC[port] = function(_, _, connected)
        if connected then
          Relay.notify(port, target.endpoint.observation, false)
        end
      end
    end
    if class == "RELAY" then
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
    retire, dispatch, transmit = nil, nil, nil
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
      transmit = function(port, verb, data)
        write(table.concat({ "ir", tag, port, verb, C4:Base64Encode(data) }, " ") .. "\n")
      end
    end
    return function(frame)
      local started = metrics:start("relay.feedback")
      local accepted = receive(frame) or reading(layout, tag, frame)
      metrics:finish(started, accepted and "ok" or "rejected")
      if accepted then
        UpdateProperty("Driver Status", control and "Connected" or "Connected. Outputs are read only")
      end
      return accepted
    end
  end
  return { kind = kind, connectPorts = connect, disconnect = disconnect }
end
return M
