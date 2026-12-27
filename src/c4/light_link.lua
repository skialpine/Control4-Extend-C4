local Observed = require("extend.observed_light")
-- One approved light per authenticated stream. The selected proxy supplies
-- distinct native events and variable feedback on the same ordered connection.
local paddles = require("c4.paddles")
local lights = require("extend.keypad_lights")
local Source = require("extend.source")
local json = require("JSON")
local metrics = require("c4.performance")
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

Link.color = {
  writable = "Control enabled. Receiving brightness and color",
  available = "Read only. Receiving brightness and color",
}

-- The level a press on the original's own paddle turns it on to.
local function onLevel(proxy, legacy)
  local variable = legacy and 1004 or Observed.ON_LEVEL
  return function()
    return Observed.percent(C4:GetVariable(proxy, variable), true) or 0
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

-- One light's catalog entry. `light` says what extend.observed_light needs to know of it. The peer
-- supplies only a level, time or color. Driver names, device IDs and commands are resolved here.
local function entry(proxy, owner, address, device, light)
  local legacy = device.driverFileName == "light.c4i"
  return {
    origin = "local",
    kind = light.shows and "color" or nil,
    shows = light.shows and Observed.describe(light.shows) or nil,
    name = device.deviceName,
    dims = light.dims,
    labels = Source.describe(proxy, device),
    command = Observed.command(proxy, light),
    onLevel = light.dims and onLevel(proxy, legacy) or nil,
    indicate = light.proxy == "light.c4i" and indicate(owner) or nil,
    watch = function(emit)
      local gestures = legacy
        and light.proxy
        and paddles.subscribe(proxy, function(key)
          emit("event", key)
        end)
      local stop, read = Observed.watch(address, proxy, light, emit)
      return function()
        stop()
        if gestures then
          gestures()
          lights.release(address, GRACE)
        end
      end,
        read
    end,
  }
end

-- The key of an original of any brand, or nil for a copy that these drivers made.
function Link.key(kind, file, owner, proxy)
  return not file:match("^Extend%.") and ("%s:%s/%d/%d"):format(kind, file:gsub("%s", "_"), owner, proxy) or nil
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
-- `others` also offers lights of any other brand.
function Link.discover(profiles, others)
  local scan = metrics:start("catalog.refresh")
  local channels = {}
  Source.each("light.c4i,light_v2.c4i", function(proxy, owner, file, device)
    local profile = profiles[file]
    local address = profile and profile.proxy == device.driverFileName and radio(owner, profile)
    if address then
      channels[table.concat({ file, owner, proxy }, "/")] = entry(proxy, owner, address, device, profile)
    elseif others and not profile then
      local light = Observed.light(proxy)
      local key = light and Link.key(light.shows and "color" or light.dims and "dimmer" or "switch", file, owner, proxy)
      if key then
        channels[key] = entry(proxy, owner, owner, device, light)
      end
    end
  end)
  metrics:finish(scan, "ok")
  return channels
end

function Link.sourceFrame(stream, labels)
  return "source " .. stream .. " " .. json:encode(labels) .. "\n"
end

function Link.subscribe(session, channel, stream, write, onLevel)
  local sequence = 0
  return session.subscribe(channel, function(kind, value, color)
    if kind == "event" then
      sequence = sequence + 1
    elseif kind == "snapshot" then
      kind = "base"
    end
    local forward = kind == "event" and metrics:start(value == "level" and "level.forward" or "gesture.forward")
    -- The color goes first, so the level that follows reports both.
    if color then
      write("color " .. stream .. " " .. Observed.text(color) .. "\n")
    end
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
-- `shows` comes with a light that has color.
function Link.receiver(stream, companion, target, write, shows)
  local session = companion:connect(target, shows)
  local color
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
      if change.percent then
        write(table.concat({ "set", stream, change.percent, change.ms }, " ") .. "\n")
      end
      if change.color then
        write(table.concat({ "color", stream, Observed.text(change.color), change.ms }, " ") .. "\n")
      end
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
    local colored, shown = frame:match("^color (%S+) (%S+)\n$")
    if colored == stream and shows then
      color = Observed.color(shown, shows.color, shows.cct) or color
      return true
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
      local accepted = companion:feedback(session, sequence, level, nil, color)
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
      local accepted = companion:feedback(session, sequence, level, kind ~= "state", color)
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
