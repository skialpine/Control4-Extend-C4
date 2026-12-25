-- Consumers own Programming on both providers. The same numeric port can
-- have different labels on different modules, so select by driver file.
local subscription = require("extend.subscription")
local wireless = { [100] = "RELAY", [101] = "RELAY", [202] = "CONTACT_SENSOR" }
local extender = "control4_contactrelayextender.c4i"
-- One layout per kind: the original's driver file, its ports and its own
-- variables, which the copy gives the same names. `unset` is what a variable
-- holds before the first reading or without a probe. `sensors` are the copy's
-- sensor connections. Without a scale there, the installer chooses it.
local layouts = {
  relay = {
    file = "cardaccess_wirelessrelay.c4i",
    ports = wireless,
    variables = {
      [1003] = { name = "TEMPERATURE", unset = { [0] = true } },
      [1012] = { name = "LOCAL_TEMPERATURE", unset = { [0] = true } },
    },
    sensors = { [300] = { variable = "TEMPERATURE" } },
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
    variables = {
      [1001] = { name = "LOCAL_TEMPERATURE_C", unset = { [0] = true, [-40] = true } },
      [1002] = { name = "LOCAL_TEMPERATURE_F", unset = { [32] = true, [-40] = true } },
      [1003] = { name = "REMOTE_TEMPERATURE_C", unset = { [0] = true, [-40] = true } },
      [1004] = { name = "REMOTE_TEMPERATURE_F", unset = { [32] = true, [-40] = true } },
      [1005] = { name = "LOCAL_HUMIDITY", unset = { [-1] = true } },
    },
    sensors = {
      [500] = { variable = "LOCAL_TEMPERATURE_F", scale = "FAHRENHEIT" },
      [501] = { variable = "REMOTE_TEMPERATURE_F", scale = "FAHRENHEIT" },
      [600] = { variable = "LOCAL_HUMIDITY", scale = "PERCENT" },
    },
  },
}
local profiles, kinds = {}, {}
for kind, layout in pairs(layouts) do
  profiles[layout.file], kinds[layout.file] = layout.ports, kind
end
local supported = {
  RELAY = "relaysingle_gasfireplace_c4.c4i",
  CONTACT_SENSOR = "contactsingle_contactswitch_c4.c4i",
}
local STATE, VERIFIED = 1000, 1002
local SETTLE = 1000
local closed = { [1] = false, [2] = true }
-- Handlers belong to a consumer, which can move from one shared module to another.
local owners = {}

local function boundTo(provider, port, id)
  local bound = C4:GetBoundConsumerDevices(provider, port)
  return bound and bound[id]
end

-- Use the approved consumer inventory and verify the current binding after
-- late initialization. Stop and resolve again when the wiring changes.
local function subscribe(ports, provider, binding, consumer, emit, refresh)
  if not consumer or not ports[binding] or consumer.driver ~= supported[ports[binding]] then
    return nil
  end
  if not boundTo(provider, binding, consumer.id) then
    return nil
  end
  local function snapshot()
    if C4:GetVariable(consumer.id, VERIFIED) ~= "1" then
      return nil
    end
    local state = C4:GetVariable(consumer.id, STATE)
    if state == "0" or state == "1" then
      return state == "1"
    end
  end
  local function observed(value)
    if boundTo(provider, binding, consumer.id) then
      emit(value)
    end
  end
  if owners[consumer.id] then
    owners[consumer.id]()
  end
  local stop = subscription.subscribe(consumer.id, closed, observed)
  -- The state can change, be verified or be lost without an event, for example
  -- after a restart. Wait for the variables to settle. An event for the same
  -- change must be sent first, or the destination's Programming would not run.
  local timer = "Relay.Settle." .. consumer.id
  local function changed()
    SetTimer(timer, SETTLE, function()
      if refresh and boundTo(provider, binding, consumer.id) then
        refresh()
      end
    end)
  end
  RegisterVariableListener(consumer.id, STATE, changed)
  RegisterVariableListener(consumer.id, VERIFIED, changed)
  local function release()
    -- A later subscription has these handlers now.
    if owners[consumer.id] ~= release then
      return
    end
    owners[consumer.id] = nil
    UnregisterVariableListener(consumer.id, STATE)
    UnregisterVariableListener(consumer.id, VERIFIED)
    CancelTimer(timer)
    stop()
  end
  owners[consumer.id] = release
  return release, snapshot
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
    if not boundTo(provider, port, consumer.id) or C4:GetVariable(consumer.id, VERIFIED) ~= "1" then
      return false
    end
    local verb = ({ open = "OPEN", close = "CLOSE", toggle = "TOGGLE" })[action]
    if not verb then
      return false
    end
    C4:SendToDevice(consumer.id, verb, {})
    return true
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

-- Commands go through the consumer on the original module, so its own events,
-- timers and Programming still apply.
local function discover(channels, skipZ2io)
  local files = {}
  for file, kind in pairs(kinds) do
    if kind ~= "z2io" or not skipZ2io then
      files[#files + 1] = file
    end
  end
  table.sort(files)
  for raw, device in pairs(C4:GetDevices({ C4iNames = table.concat(files, ",") }) or {}) do
    local id, file = tonumber(raw), device.driverFileName
    if id and profiles[file] then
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
      channels[file .. "/" .. id] = channel(file, id, require("extend.source").describe(id, device), consumers)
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
  subscribe = subscribe,
  channel = channel,
}
