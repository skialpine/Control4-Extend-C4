-- Extend Relay and the original it copies: a module, a single relay or a contact. One project subscription
-- per original, with independent sequences per port. The original's layout decides the connections.
local Button = require("c4.relay_button")
local log = require("lib.logging")
local Fireplace = require("c4.fireplace")
local Binary = require("extend.binary")
local Relay = require("extend.relay")
local Link = require("c4.binary_link")
local IO = require("c4.wireless_io")
local metrics = require("c4.performance")
local values = require("lib.values")
local constants = require("constants")
local Buttons = require("extend.button_links")
local M = {}
-- A single device's events in driver.xml, and the button links that are pressed with them.
local OPENED, CLOSED = { event = 1, link = 71, name = "Opened" }, { event = 2, link = 72, name = "Closed" }
local actions = { OPEN = "open", CLOSE = "close", TOGGLE = "toggle" }
local infrared = { PULSE = true, START = true, FORCE_START = true, STOP = true }

function M.open(channel, tag, write)
  local led, stopLED
  local stops, held, stopReadings = {}, {}
  local ports = channel.ports or IO.wireless
  local function offer()
    log:trace("Relay %s source opened %s", tag:sub(1, 8), channel.shows or channel.kind or "module")
    for port, class in pairs(ports) do
      if class ~= "IR_OUT" then
        stops[port] = Binary.stream(function(emit, refresh)
          return channel.watch(port, emit, refresh)
        end, Link.sender(tag, port, write))
      end
    end
    if channel.fireplace then
      led, stopLED = Fireplace.source(channel.fireplace, tag, write)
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
    if led and frame:match("^led ") then
      return led(frame)
    end
    if frame:match("^ir ") then
      return transmit(frame)
    end
    local stream, id, action = frame:match("^relay (%S+) (%d+) (%a+)\n$")
    local port = tonumber(id)
    if stream ~= tag or not stops[port] or ports[port] ~= "RELAY" or not channel.command then
      log:trace("Relay %s rejected invalid route or unavailable control", tag:sub(1, 8))
      return false
    end
    if action ~= "open" and action ~= "close" and action ~= "toggle" then
      return false
    end
    local sent = channel.command(port, action)
    log:trace(
      "Relay %s source port=%d action=%s %s",
      tag:sub(1, 8),
      port,
      action,
      sent and "sent to device" or "rejected"
    )
    return sent
  end
  local function close()
    log:trace("Relay %s source closed", tag:sub(1, 8))
    for port, stop in pairs(stops) do
      stop()
      stops[port] = nil
    end
    for port, data in pairs(held or {}) do
      channel.infrared(port, "STOP", data)
    end
    held = nil
    if stopLED then
      stopLED()
    end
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

-- Fires the event of a single device's change and presses the button linked to it.
local function announce(buttons, change, contact)
  if contact then
    C4:FireEventByID(change.event)
  end
  buttons:event(change.link, "down")
  buttons:event(change.link, "up")
end

local function addConnections(layout, buttons, icon)
  for port, class in pairs(layout.ports) do
    if not icon or class ~= "RELAY" then
      C4:AddDynamicBinding(port, "CONTROL", true, layout.names[port], class, false, false)
    end
  end
  for binding, sensor in pairs(layout.sensors or {}) do
    local class = sensor.scale == "PERCENT" and "HUMIDITY_VALUE" or "TEMPERATURE_VALUE"
    C4:AddDynamicBinding(binding, "CONTROL", true, sensor.name, class, false, false)
  end
  if layout.reports then
    for _, change in ipairs({ OPENED, CLOSED }) do
      buttons:add(change.link, change.name .. " Button Link")
    end
  end
end

function M.new(icon)
  local relay, layout = { kinds = IO.layouts }, nil
  local buttons = Buttons.new()
  local targets, retire, dispatch, transmit = {}, nil, nil, nil

  local function request(port, action)
    if not dispatch then
      log:trace("Relay rejected %s on port %d (read only or offline)", action, port)
      return false
    end
    local started = metrics:start("relay.dispatch")
    dispatch(port, action)
    metrics:finish(started, "ok")
    return true
  end

  local function addPort(port, class)
    if layout == IO.layouts["single-relay"] and class == "RELAY" then
      targets[port] = Button.new(icon, request)
      return
    end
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
          Relay.notify(port, target:showing(), false)
        end
      end
    end
    if class == "RELAY" then
      RFP[port] = Relay.handler(actions, function(action)
        return target.endpoint:request(function()
          return request(port, target:asks(action))
        end)
      end)
    end
    if port == layout.reports then
      target.changed = function(closed)
        announce(buttons, closed and CLOSED or OPENED, layout == IO.layouts.sensor)
      end
    end
  end

  -- Call this from OnDriverInit for a saved original. Director then keeps what is connected.
  function relay.addConnections(key)
    local kind = IO.kindOf(key)
    if layout or not kind then
      return
    end
    layout = IO.layouts[kind]
    addConnections(layout, buttons, icon)
    connectSensors(layout.sensors or {})
    for port, class in pairs(layout.ports) do
      addPort(port, class)
    end
  end

  -- Only a single relay can be inverted: a module's ports would all turn together.
  local function invertible()
    return layout ~= nil and layout == IO.layouts["single-relay"]
  end

  local function invert()
    for _, target in pairs(targets) do
      target:invert(invertible() and Properties["Invert Relay"] == "On")
    end
  end
  OPC.Invert_Relay = invert

  -- What Composer shows besides the connections. It needs a device that has started.
  function relay.show()
    Fireplace.hide()
    C4:SetPropertyAttribs("Invert Relay", invertible() and constants.SHOW_PROPERTY or constants.HIDE_PROPERTY)
    invert()
    local scale = false
    for _, sensor in pairs(layout and layout.sensors or {}) do
      scale = scale or not sensor.scale
    end
    if not icon then
      C4:SetPropertyAttribs("Temperature Scale", scale and constants.SHOW_PROPERTY or constants.HIDE_PROPERTY)
    end
  end

  -- An original of another kind has other connections.
  function relay:accepts(key)
    local kind = IO.kindOf(key)
    return kind ~= nil and (layout == nil or layout == IO.layouts[kind])
  end

  local function detach(offline)
    if retire then
      if invertible() then
        Fireplace.hide()
        targets[11]:lost(offline)
      end
      retire()
    end
    retire, dispatch, transmit = nil, nil, nil
  end

  function relay.disconnect()
    detach(true)
  end

  function relay.connectPorts(tag, write, control, key)
    -- A new subscription (for example after a rename) is not an outage.
    detach(false)
    if not layout then
      relay.addConnections(key)
      relay.show()
    end
    local receive
    receive, retire = Link.receiver(tag, targets)
    log:trace(
      "Relay %s connected control=%s inverted=%s",
      tag:sub(1, 8),
      tostring(control),
      tostring(Properties["Invert Relay"])
    )
    UpdateProperty("Driver Status", "Waiting for feedback")
    if control then
      dispatch = function(port, action)
        log:trace("Relay %s sending port=%d action=%s", tag:sub(1, 8), port, action)
        write(table.concat({ "relay", tag, port, action }, " ") .. "\n")
      end
      transmit = function(port, verb, data)
        write(table.concat({ "ir", tag, port, verb, C4:Base64Encode(data) }, " ") .. "\n")
      end
    end
    local led = control and invertible() and Fireplace.client(tag, write)
    local connected = "Connected"
    for _, class in pairs(control and {} or layout.ports) do
      connected = class == "CONTACT_SENSOR" and connected or "Connected. Outputs are read only"
    end
    return function(frame)
      if led and frame:match("^led ") then
        return led(frame)
      end
      local started = metrics:start("relay.feedback")
      local accepted = receive(frame) or reading(layout, tag, frame)
      metrics:finish(started, accepted and "ok" or "rejected")
      local kind, port, seq, state = frame:match("^(%a+) %S+ (%d+) (%d+) ([01?])\n$")
      if kind then
        log:trace(
          "Relay %s received %s port=%s seq=%s closed=%s %s",
          tag:sub(1, 8),
          kind,
          port,
          seq,
          state,
          accepted and "accepted" or "rejected"
        )
      end
      if accepted then
        UpdateProperty(
          "Driver Status",
          invertible() and targets[11]:showing() == nil and "Waiting for feedback" or connected
        )
      end
      return accepted
    end
  end
  return relay
end
return M
