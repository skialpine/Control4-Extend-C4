local Lighting = require("extend.lighting")
local Range = require("lib.light.range")
-- One approved light per authenticated stream. The selected proxy supplies
-- distinct native events and variable feedback on the same ordered connection.
local paddles = require("c4.paddles")
local lights = require("extend.keypad_lights")
local Source = require("extend.source")
local json = require("JSON")
local metrics = require("c4.performance")
local Settle = require("extend.settle")
local Link = {}
-- How long a lost connection keeps the original's lights before they go back.
local GRACE = 30000
Link.connected = {
  writable = "Control enabled. Receiving events and brightness",
  available = "Read only. Receiving events and brightness",
}

Link.binary = {
  writable = "Control enabled. Receiving events and switch state",
  available = "Read only. Receiving events and switch state",
}

local function percent(value, dims)
  if dims then
    local n = tonumber(value)
    -- Brightness Percent can be fractional during a native ramp.
    if n and n >= 0 and n <= 100 then
      return n == 0 and 0 or Range.percent(n / 100)
    end
  elseif value == "1" or value == "True" then
    return 100
  elseif value == "0" or value == "False" then
    return 0
  end
end

-- The level a press on the original's own paddle turns it on to.
local function onLevel(proxy, kind)
  local variable = kind == "light.c4i" and 1004 or 1006
  return function()
    return percent(C4:GetVariable(proxy, variable), true) or 0
  end
end

-- Local catalog adapter. Only discovery supplies the proxy and capabilities.
local function watch(owner, proxy, dims, legacy)
  local variable = dims and 1001 or 1000
  return function(emit)
    local stop = legacy and paddles.subscribe(proxy, function(key)
      emit("event", key)
    end)
    local function read()
      return percent(C4:GetVariable(proxy, variable), dims)
    end
    local initial = read()
    RegisterVariableListener(proxy, variable, function(device, id, value)
      local level = percent(value, dims)
      -- Director repeats the current value to a new listener, so only a change is a report.
      if device == proxy and id == variable and level and (Settle.ready(proxy) or level ~= initial) then
        Settle.reported(proxy)
        emit("state", level)
      end
    end)
    Settle.wait(owner, proxy, function()
      local level = read()
      if level then
        emit("state", level)
      end
    end)
    return function()
      Settle.cancel(proxy)
      UnregisterVariableListener(proxy, variable)
      if stop then
        stop()
        lights.release(owner, GRACE)
      end
    end, function()
      return Settle.ready(proxy) and read() or nil
    end
  end
end

-- The peer names a side, and only its light. Without a value the original gets its own back.
local function indicate(owner)
  return function(button, value)
    local side = ({ "TOP", "BOTTOM" })[button]
    if not side then
      return false
    end
    if value then
      return lights.show(owner, side, value)
    end
    lights.restore(owner, side)
    return true
  end
end

-- The peer supplies only a percentage and time, or a stop. Driver names,
-- device IDs and the available native operations are resolved here.
local function command(proxy, profile)
  return function(current, level, ms)
    if level == "preset" then
      if not profile.dims or ms < 1 or ms > 100 then
        return false
      end
      C4:SendToDevice(proxy, "SET_PRESET_LEVEL", { LEVEL = ms })
      return true
    end
    if level == "stop" then
      if not profile.dims or not profile.stop then
        return false
      end
      if profile.stop == "position" then
        -- Legacy dimmers have no stop command. Use the source position read
        -- for this authorized request, not an earlier network observation.
        level, ms = current, 0
      else
        C4:SendToDevice(proxy, "SET_BRIGHTNESS_STOP", {})
        return true
      end
    end
    if level > 100 or ms > 65535 or (not profile.dims and level ~= 0 and level ~= 100) then
      return false
    end
    local operation, action, params = Lighting.route(profile.dims, true, level, ms)
    if not operation then
      return false
    end
    C4:SendToDevice(proxy, action, params or {})
    return true
  end
end

-- The device with the wireless address. A load connected to no module has none and can't work.
local function radio(owner, profile)
  if not profile.module then
    return owner
  end
  local module = tonumber(C4:GetBoundProviderDevice(owner, profile.module)) or 0
  return module > 0 and module or nil
end

-- Profiles come from the local adapter, never from the peer. A proxy type
-- alone cannot distinguish an original light from an imported companion.
function Link.discover(profiles)
  local scan = metrics:start("catalog.refresh")
  local channels = {}
  for raw, device in pairs(C4:GetDevices({ C4iNames = "light.c4i,light_v2.c4i" }) or {}) do
    local proxy = tonumber(raw)
    local owners = device.protocol or {}
    local owner, driver = next(owners)
    local profile = driver and profiles[driver.driverFileName]
    local address = profile and tonumber(owner) and radio(tonumber(owner), profile)
    if
      proxy
      and profile
      and address
      and not next(owners, owner)
      and profile.proxy == device.driverFileName
      and type(profile.dims) == "boolean"
    then
      local key = table.concat({ driver.driverFileName, owner, proxy }, "/")
      channels[key] = {
        origin = "local",
        name = device.deviceName,
        dims = profile.dims,
        labels = Source.describe(proxy, device),
        command = command(proxy, profile),
        onLevel = profile.dims and onLevel(proxy, profile.proxy) or nil,
        indicate = profile.proxy == "light.c4i" and indicate(tonumber(owner)) or nil,
        watch = watch(address, proxy, profile.dims, profile.proxy == "light.c4i"),
      }
    end
  end
  metrics:finish(scan, "ok")
  return channels
end

function Link.sourceFrame(stream, labels)
  return "source " .. stream .. " " .. json:encode(labels) .. "\n"
end

function Link.subscribe(session, channel, stream, write, onLevel)
  local sequence = 0
  return session.subscribe(channel, function(kind, value)
    if kind == "event" then
      sequence = sequence + 1
    elseif kind == "snapshot" then
      kind = "base"
    end
    local forward = kind == "event" and metrics:start(value == "level" and "level.forward" or "gesture.forward")
    write(table.concat({ kind, stream, sequence, value or "?" }, " ") .. "\n")
    metrics:finish(forward, "ok")
    -- The original takes settings once its state is known, which is later after a restart.
    if onLevel and value and kind ~= "event" then
      write("preset " .. stream .. " " .. onLevel() .. "\n")
      onLevel = nil
    end
  end)
end

-- Only a current offer for the previously selected channel may start a stream.
function Link.receiver(stream, companion, target, write)
  local session = companion:connect(target)
  local requested, reading, granted = false, false, false
  local subscription, feedback, targetLevel, readback
  local function read()
    reading = true
    readback = metrics:start("light.readback")
    write("read " .. stream .. "\n")
  end
  local function send(_, change)
    reading = false
    CancelTimer("LightStop")
    feedback, targetLevel = nil, change.percent
    if targetLevel and targetLevel ~= companion.endpoint.observation and change.ms == 0 then
      feedback = metrics:start("light.feedback")
    end
    local dispatch = metrics:start("light.dispatch")
    if change.stop then
      write("stop " .. stream .. "\n")
      -- The source may hold at a level it already reported and then says nothing more, so
      -- ask. The light library would keep its estimate of where the ramp was. Wait first: an
      -- earlier Connector loses messages sent together, and the stop must arrive.
      SetTimer("LightStop", 250, function()
        if companion.endpoint.session == session then
          read()
        end
      end)
    else
      write(table.concat({ "set", stream, change.percent, change.ms }, " ") .. "\n")
    end
    metrics:finish(dispatch, "ok")
    return true
  end
  local function receive(frame)
    if not requested then
      local mode, offer, key = frame:match("^(%a+) (%S+) (%S+)\n$")
      if mode ~= "available" and mode ~= "writable" then
        return false
      end
      if offer ~= stream or key ~= target or companion.endpoint.session ~= session then
        return false
      end
      requested, granted = true, mode == "writable"
      subscription = metrics:start("subscription.confirm")
      write("subscribe " .. stream .. " " .. key .. "\n")
      return true, mode
    end
    local origin, payload = frame:match("^source (%S+) (.+)\n$")
    if origin == stream and companion.endpoint.session == session then
      local ok, labels = pcall(json.decode, json, payload)
      return ok and Source.show(labels)
    end
    local owner, onLevel = frame:match("^preset (%S+) (%d+)\n$")
    if owner == stream and companion.endpoint.session == session then
      if granted and companion.onLevel then
        companion.onLevel(tonumber(onLevel), function(level)
          if companion.endpoint.session == session then
            write("preset " .. stream .. " " .. level .. "\n")
          end
        end)
      end
      return true
    end
    local kind, tag, n, value = frame:match("^(%a+) (%S+) (%d+) ([%w_/?]+)\n$")
    if tag ~= stream then
      return false
    end
    local sequence = tonumber(n)
    if kind == "event" then
      local span = metrics:start(value == "level" and "level.publish" or "gesture.publish")
      local published = companion.publisher:publish(session, sequence, value)
      if published and companion.buttonAction then
        companion:buttonAction(value)
      end
      metrics:finish(span, published and "ok" or "rejected")
      return published
    end
    local level = tonumber(value)
    if kind == "base" and sequence == 0 and session.sequence == nil and (level or value == "?") then
      local accepted = companion:feedback(session, sequence, level)
      metrics:finish(subscription, accepted and "ok" or "rejected")
      -- An earlier Connector offers a keypad without control of its lights.
      if accepted and granted and companion.showLights then
        companion:showLights(function(button, light)
          write("light " .. stream .. " " .. button .. " " .. light .. "\n")
        end)
      end
      return accepted
    end
    if kind == "readback" and reading and sequence == session.sequence and level then
      reading = false
      metrics:finish(readback, "ok")
    elseif kind ~= "state" and kind ~= "denied" then
      return false
    end
    if sequence == session.sequence and level then
      local accepted = companion:feedback(session, sequence, level, kind ~= "state")
      if accepted and kind == "denied" then
        feedback = nil
      elseif accepted and level == targetLevel then
        metrics:finish(feedback, "ok")
        feedback = nil
      end
      return accepted
    end
    return false
  end
  return receive,
    function(cmd)
      return companion:command(session, cmd, send)
    end,
    function()
      if requested and companion.endpoint.session == session and session.sequence then
        read()
      end
    end
end

return Link
