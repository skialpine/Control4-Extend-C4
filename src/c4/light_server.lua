-- The transport supplies a fresh stream and local grants only after the
-- peer authenticates. One selected light per ordered stream.
local Link = require("c4.light_link")
local Observed = require("extend.observed_light")
local Server = {}

function Server.open(catalog, approved, stream, write, controls)
  local access = catalog:open(approved, controls)
  local selected
  local function receive(frame)
    if selected then
      if frame == "read " .. stream .. "\n" then
        return access.refresh(selected)
      end
      if frame == "stop " .. stream .. "\n" then
        return access.command(selected, "stop")
      end
      local colored, text, fade = frame:match("^color (%S+) (%S+) (%d+)\n$")
      if colored == stream then
        local color = Observed.color(text, true, true)
        return color ~= nil
          and access.command(selected, "color", { x = color.x, y = color.y, mode = color.mode, ms = tonumber(fade) })
      end
      local peer, onLevel = frame:match("^preset (%S+) (%d+)\n$")
      if peer == stream then
        return access.command(selected, "preset", tonumber(onLevel))
      end
      local owner, button, light = frame:match("^light (%S+) (%d+) (.+)\n$")
      if owner == stream then
        local on, off, lit = light:match("^(%x%x%x%x%x%x) (%x%x%x%x%x%x) ([01])$")
        if on then
          return access.indicate(selected, tonumber(button), { on = on, off = off, lit = lit == "1" })
        end
        local state = light:match("^state ([01])$")
        if state then
          return access.indicate(selected, tonumber(button), { lit = state == "1" })
        end
        return light == "original" and access.indicate(selected, tonumber(button))
      end
      local tag, level, ms = frame:match("^set (%S+) (%d+) (%d+)\n$")
      return tag == stream and access.command(selected, tonumber(level), tonumber(ms))
    end
    local tag, key = frame:match("^subscribe (%S+) (%S+)\n$")
    local onLevel = controls and controls[key] == true and catalog.channels[key] and catalog.channels[key].onLevel
    if tag ~= stream or not Link.subscribe(access, key, stream, write, onLevel) then
      return false
    end
    selected = key
    local labels = access.describe(key)
    if labels then
      write(Link.sourceFrame(stream, labels))
    end
    return true
  end
  local function offer()
    for key in pairs(access.list()) do
      local mode = controls and controls[key] == true and "writable" or "available"
      write(mode .. " " .. stream .. " " .. key .. "\n")
    end
  end
  return { list = access.list, offer = offer, receive = receive, close = access.close }
end

return Server
