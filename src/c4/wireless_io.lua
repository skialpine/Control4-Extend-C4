-- Consumers own Programming on both providers. The same numeric port can
-- have different labels on different modules, so select by driver file.
local subscription = require("extend.subscription")
local wireless = { [100] = "RELAY", [101] = "RELAY", [202] = "CONTACT_SENSOR" }
local module = "cardaccess_wirelessrelay.c4i"
local extender = "control4_contactrelayextender.c4i"
-- The wireless module's own variables. The copy gives them the same names.
local temperatures = { [1003] = "TEMPERATURE", [1012] = "LOCAL_TEMPERATURE" }
local profiles = {
  [module] = wireless,
  [extender] = {
    [100] = "RELAY",
    [101] = "RELAY",
    [102] = "RELAY",
    [103] = "RELAY",
    [200] = "CONTACT_SENSOR",
    [201] = "CONTACT_SENSOR",
    [202] = "CONTACT_SENSOR",
    [203] = "CONTACT_SENSOR",
  },
}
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

-- A module that has not reported yet shows zero, so zero counts only after another reading.
local function readings(provider, emit)
  for id in pairs(temperatures) do
    local last
    local function changed(_, _, text)
      local value = tonumber(text)
      if value and value ~= last and (value ~= 0 or last) then
        last = value
        emit(id, value)
      end
    end
    RegisterVariableListener(provider, id, changed)
    changed(nil, nil, C4:GetVariable(provider, id))
  end
  return function()
    for id in pairs(temperatures) do
      UnregisterVariableListener(provider, id)
    end
  end
end

-- The local adapter supplies the module and its resolved consumers.
-- Never accept a consumer ID or a driver command from the peer.
local function channel(filename, provider, labels, consumers)
  local ports = profiles[filename]
  if not ports then
    return nil
  end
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
    kind = filename == extender and "extender" or "relay",
    origin = "local",
    labels = labels,
    name = labels.device,
    watch = watch,
    command = command,
    readings = filename == module and function(emit)
      return readings(provider, emit)
    end or nil,
  }
end

-- Commands go through the consumer on the original module, so its own events,
-- timers and Programming still apply.
local function discover(channels)
  local files = {}
  for file in pairs(profiles) do
    files[#files + 1] = file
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
  temperatures = temperatures,
  profiles = profiles,
  subscribe = subscribe,
  channel = channel,
}
