-- The transport supplies a fresh stream and local grants only after the
-- peer authenticates. One selected light per ordered stream.
local Link = require("c4.light_link")
local json = require("JSON")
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
      local tag, level, ms = frame:match("^set (%S+) (%d+) (%d+)\n$")
      return tag == stream and access.command(selected, tonumber(level), tonumber(ms))
    end
    local tag, key = frame:match("^subscribe (%S+) (%S+)\n$")
    if tag ~= stream or not Link.subscribe(access, key, stream, write) then
      return false
    end
    selected = key
    local labels = access.describe(key)
    if labels then
      write("source " .. stream .. " " .. json:encode(labels) .. "\n")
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
