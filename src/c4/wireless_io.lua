-- Consumers own Programming on both providers. The same numeric port can
-- have different labels on different modules, so select by driver file.
local subscription = require("extend.subscription")
local wireless = { [100] = "RELAY", [101] = "RELAY", [202] = "CONTACT_SENSOR" }
local extender = "control4_contactrelayextender.c4i"
local profiles = {
  ["cardaccess_wirelessrelay.c4i"] = wireless,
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
local closed = { [1] = false, [2] = true }

local function boundTo(provider, port, id)
  local bound = C4:GetBoundConsumerDevices(provider, port)
  return bound and bound[id]
end

-- Use the approved consumer inventory and verify the current binding after
-- late initialization. Stop and resolve again when the wiring changes.
local function subscribe(ports, provider, binding, consumer, emit)
  if not consumer or not ports[binding] or consumer.driver ~= supported[ports[binding]] then
    return nil
  end
  if not boundTo(provider, binding, consumer.id) then
    return nil
  end
  local function snapshot()
    if C4:GetVariable(consumer.id, 1002) ~= "1" then
      return nil
    end
    local state = C4:GetVariable(consumer.id, 1000)
    if state == "0" or state == "1" then
      return state == "1"
    end
  end
  local function observed(value)
    if boundTo(provider, binding, consumer.id) then
      emit(value)
    end
  end
  return subscription.subscribe(consumer.id, closed, observed), snapshot
end

-- The local adapter supplies the module and its resolved consumers.
-- Never accept a consumer ID or a driver command from the peer.
local function channel(filename, provider, labels, consumers)
  local ports = profiles[filename]
  if not ports then
    return nil
  end
  local function watch(port, emit)
    return subscribe(ports, provider, port, consumers[port], emit)
  end
  local function command(port, action)
    local consumer = consumers[port]
    if not consumer or ports[port] ~= "RELAY" or consumer.driver ~= supported.RELAY then
      return false
    end
    if not boundTo(provider, port, consumer.id) or C4:GetVariable(consumer.id, 1002) ~= "1" then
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
  }
end

-- Only the four-by-four provider is advertised. Physical control remains
-- disabled until the individual outputs are qualified with isolated loads.
local function discover(channels)
  for raw, device in pairs(C4:GetDevices({ C4iNames = extender }) or {}) do
    local id = tonumber(raw)
    if id and device.driverFileName == extender then
      local consumers = {}
      for port in pairs(profiles[extender]) do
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
      local item = channel(extender, id, require("extend.source").describe(id, device), consumers)
      item.command = nil
      channels[extender .. "/" .. id] = item
    end
  end
  return channels
end

return {
  discover = discover,
  extender = extender,
  wireless = wireless,
  profiles = profiles,
  subscribe = subscribe,
  channel = channel,
}
