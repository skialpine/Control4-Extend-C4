-- Relays, contacts and IR outputs of another project: whole modules, and single devices of any brand.
-- Extend Relay takes its connections from the layout of its original. A module's ports are read and
-- switched through the devices connected to them, which own their Programming.
local log = require("lib.logging")
local Fireplace = require("c4.fireplace")
local Source = require("extend.source")
local subscription = require("extend.subscription")
local wireless = { [100] = "RELAY", [101] = "RELAY", [202] = "CONTACT_SENSOR" }
local extender = "control4_contactrelayextender.c4i"
-- One layout per kind: the original's driver file, or how the name of a single device's file starts, its
-- ports with their names, and its own variables, which the copy gives the same names. `unset` is what a
-- variable holds before the first reading or without a probe. `sensors` are the copy's sensor connections.
-- Without a scale there, the installer chooses it. A single device also has events and button links.
local layouts = {
  relay = {
    file = "cardaccess_wirelessrelay.c4i",
    ports = wireless,
    names = { [100] = "SPST Relay Port 1", [101] = "SPST Relay Port 2", [202] = "Internal Magnetic Contact" },
    variables = {
      [1003] = { name = "TEMPERATURE", unset = { [0] = true } },
      [1012] = { name = "LOCAL_TEMPERATURE", unset = { [0] = true } },
    },
    sensors = { [300] = { name = "Temperature", variable = "TEMPERATURE" } },
  },
  extender = {
    file = extender,
    ports = {
      [100] = "RELAY",
      [101] = "RELAY",
      [102] = "RELAY",
      [103] = "RELAY",
      [200] = "CONTACT_SENSOR",
      [201] = "CONTACT_SENSOR",
      [202] = "CONTACT_SENSOR",
      [203] = "CONTACT_SENSOR",
    },
    names = {
      [100] = "Relay Port 1",
      [101] = "Relay Port 2",
      [102] = "Relay Port 3",
      [103] = "Relay Port 4",
      [200] = "Contact Sensor 1",
      [201] = "Contact Sensor 2",
      [202] = "Contact Sensor 3",
      [203] = "Contact Sensor 4",
    },
  },
  z2io = {
    file = "C4-Z2IO.c4z",
    ports = {
      [101] = "RELAY",
      [102] = "RELAY",
      [201] = "IR_OUT",
      [202] = "IR_OUT",
      [300] = "CONTACT_SENSOR",
      [301] = "CONTACT_SENSOR",
      [302] = "CONTACT_SENSOR",
      [303] = "CONTACT_SENSOR",
      [304] = "CONTACT_SENSOR",
    },
    names = {
      [101] = "SPST Relay 1",
      [102] = "SPST Relay 2",
      [201] = "IR Output 1",
      [202] = "IR Output 2",
      [300] = "Internal Contact",
      [301] = "Contact Input 1",
      [302] = "Contact Input 2",
      [303] = "Contact Input 3",
      [304] = "Contact Input 4",
    },
    variables = {
      [1001] = { name = "LOCAL_TEMPERATURE_C", unset = { [0] = true, [-40] = true } },
      [1002] = { name = "LOCAL_TEMPERATURE_F", unset = { [32] = true, [-40] = true } },
      [1003] = { name = "REMOTE_TEMPERATURE_C", unset = { [0] = true, [-40] = true } },
      [1004] = { name = "REMOTE_TEMPERATURE_F", unset = { [32] = true, [-40] = true } },
      [1005] = { name = "LOCAL_HUMIDITY", unset = { [-1] = true } },
    },
    sensors = {
      [500] = { name = "Temperature Internal", variable = "LOCAL_TEMPERATURE_F", scale = "FAHRENHEIT" },
      [501] = { name = "Temperature External", variable = "REMOTE_TEMPERATURE_F", scale = "FAHRENHEIT" },
      [600] = { name = "Humidity", variable = "LOCAL_HUMIDITY", scale = "PERCENT" },
    },
  },
  sensor = {
    prefix = "contactsingle_",
    ports = { [10] = "CONTACT_SENSOR" },
    names = { [10] = "Contact Sensor" },
    reports = 10,
  },
  ["single-relay"] = {
    prefix = "relaysingle_",
    ports = { [10] = "CONTACT_SENSOR", [11] = "RELAY" },
    names = { [10] = "Contact Sensor", [11] = "Relay" },
    reports = 10,
  },
}
local profiles, kinds = {}, {}
for kind, layout in pairs(layouts) do
  if layout.file then
    profiles[layout.file], kinds[layout.file] = layout.ports, kind
  end
end
local supported = {
  RELAY = "relaysingle_gasfireplace_c4.c4i",
  CONTACT_SENSOR = "contactsingle_contactswitch_c4.c4i",
}
local STATE, VERIFIED = 1000, 1002
local SETTLE = 1000
local closed = { [1] = false, [2] = true }
-- One set of handlers per device, which can be shared by itself and on its module's port.
local observed = {}

local function boundTo(provider, port, id)
  local bound = C4:GetBoundConsumerDevices(provider, port)
  return bound and bound[id]
end

local function read(id)
  if C4:GetVariable(id, VERIFIED) ~= "1" then
    return nil
  end
  local state = C4:GetVariable(id, STATE)
  if state == "0" or state == "1" then
    return state == "1"
  end
end

-- emit(closed) gets each change, and refresh() is called when the state may differ without one. Returns
-- the function that stops and the one that reads the state now, or nil while it isn't known.
local function observe(id, emit, refresh)
  local shared = observed[id]
  if not shared then
    shared = { listeners = {} }
    observed[id] = shared
    local function tell(index, ...)
      for _, listener in pairs(shared.listeners) do
        if listener[index] then
          listener[index](...)
        end
      end
    end
    local stop = subscription.subscribe(id, closed, function(value)
      tell(1, value)
    end)
    -- The state can change, be verified or be lost without an event, for example
    -- after a restart. Wait for the variables to settle. An event for the same
    -- change must be sent first, or the destination's Programming would not run.
    local timer = "Relay.Settle." .. id
    local function changed()
      SetTimer(timer, SETTLE, function()
        tell(2)
      end)
    end
    RegisterVariableListener(id, STATE, changed)
    RegisterVariableListener(id, VERIFIED, changed)
    function shared.stop()
      observed[id] = nil
      UnregisterVariableListener(id, STATE)
      UnregisterVariableListener(id, VERIFIED)
      CancelTimer(timer)
      stop()
    end
  end
  local key = {}
  shared.listeners[key] = { emit, refresh }
  return function()
    if shared.listeners[key] then
      shared.listeners[key] = nil
      if not next(shared.listeners) then
        shared.stop()
      end
    end
  end, function()
    return read(id)
  end
end

local verbs = { open = "OPEN", close = "CLOSE", toggle = "TOGGLE" }
local function switch(id, action)
  if not verbs[action] or C4:GetVariable(id, VERIFIED) ~= "1" then
    log:trace("Relay blocked %s (unsupported or unverified state)", tostring(action))
    return false
  end
  C4:SendToDevice(id, verbs[action], {})
  return true
end

-- Use the approved consumer inventory and verify the current binding after
-- late initialization. Stop and resolve again when the wiring changes.
local function subscribe(ports, provider, binding, consumer, emit, refresh)
  if not consumer or not ports[binding] or consumer.driver ~= supported[ports[binding]] then
    return nil
  end
  local function whileBound(run)
    return function(...)
      if run and boundTo(provider, binding, consumer.id) then
        run(...)
      end
    end
  end
  if not boundTo(provider, binding, consumer.id) then
    return nil
  end
  return observe(consumer.id, whileBound(emit), whileBound(refresh))
end

-- An unset value counts only after another reading.
local function readings(provider, variables, emit)
  for id, variable in pairs(variables) do
    local last
    local function changed(_, _, text)
      local value = tonumber(text)
      if value and value ~= last and (last or not variable.unset[value]) then
        last = value
        emit(id, value)
      end
    end
    RegisterVariableListener(provider, id, changed)
    changed(nil, nil, C4:GetVariable(provider, id))
  end
  return function()
    for id in pairs(variables) do
      UnregisterVariableListener(provider, id)
    end
  end
end

-- The local adapter supplies the module and its resolved consumers.
-- Never accept a consumer ID or a driver command from the peer.
local function channel(filename, provider, labels, consumers)
  local ports, kind = profiles[filename], kinds[filename]
  if not ports then
    return nil
  end
  local variables = layouts[kind].variables
  local function watch(port, emit, refresh)
    return subscribe(ports, provider, port, consumers[port], emit, refresh)
  end
  local function command(port, action)
    local consumer = consumers[port]
    if not consumer or ports[port] ~= "RELAY" or consumer.driver ~= supported.RELAY then
      return false
    end
    return boundTo(provider, port, consumer.id) ~= nil and switch(consumer.id, action)
  end
  return {
    ports = ports,
    kind = kind,
    origin = "local",
    labels = labels,
    name = labels.device,
    watch = watch,
    command = command,
    infrared = function(port, verb, data)
      return require("c4.infrared").send(provider, port, labels.device .. " IR Output " .. port - 200, verb, data)
    end,
    readings = variables and function(emit)
      return readings(provider, variables, emit)
    end or nil,
  }
end

-- A door contact, a gate relay or another single device, whatever its brand.
local function single(kind, id, labels, owner)
  local ports = layouts[kind].ports
  return {
    fireplace = owner,
    shows = owner and Fireplace.model,
    ports = ports,
    kind = kind,
    origin = "local",
    labels = labels,
    name = labels.device,
    watch = function(_, emit, refresh)
      return observe(id, emit, refresh)
    end,
    command = kind == "single-relay" and function(port, action)
      return ports[port] == "RELAY" and switch(id, action)
    end or nil,
  }
end

-- The kind of an original, from its key.
local function kindOf(key)
  local kind = kinds[key:match("^[^/]+")] or key:match("^([%w-]+):")
  return layouts[kind] and kind or nil
end

local function consumersOf(id, file)
  local consumers = {}
  for port in pairs(profiles[file]) do
    local bound = C4:GetBoundConsumerDevices(id, port) or {}
    local first = next(bound)
    if first and not next(bound, first) then
      local devices = C4:GetDevices({ DeviceIds = tostring(first) }) or {}
      local row = devices[first] or devices[tostring(first)]
      if row then
        consumers[port] = { id = first, driver = row.driverFileName }
      end
    end
  end
  return consumers
end

-- Adds the modules and single devices to the other channels. `skip` names the kinds to leave out.
local function discover(channels, skip)
  skip = skip or {}
  for raw, device in pairs(C4:GetDevices() or {}) do
    local id, file = tonumber(raw), device.driverFileName or ""
    if id and kinds[file] and not skip[kinds[file]] then
      channels[file .. "/" .. id] = channel(file, id, Source.describe(id, device), consumersOf(id, file))
    end
    for kind, layout in pairs(id and layouts or {}) do
      if layout.prefix and not skip[kind] and file:sub(1, #layout.prefix) == layout.prefix then
        channels[("%s:%s/%d"):format(kind, (file:gsub("%s", "_")), id)] =
          single(kind, id, Source.describe(id, device), Fireplace.owner(device))
      end
    end
  end
  return channels
end

return {
  discover = discover,
  extender = extender,
  wireless = wireless,
  layouts = layouts,
  profiles = profiles,
  kinds = kinds,
  kindOf = kindOf,
  subscribe = subscribe,
  channel = channel,
}
