-- One connection-scoped stream identifier, issued after peer authentication.
-- Channel numbers belong to the approved link. Only the local lookup table
-- determines which binding receives a notification.
local log = require("lib.logging")
local Link = {}
local values = { ["0"] = false, ["1"] = true }

function Link.sender(stream, channel, write)
  return function(kind, sequence, closed)
    local value = closed == nil and "?" or closed and "1" or "0"
    local verb = kind == "snapshot" and "base" or "live"
    log:trace("Relay %s source %s port=%d seq=%d closed=%s", stream:sub(1, 8), verb, channel, sequence, value)
    write(table.concat({ verb, stream, channel, sequence, value }, " ") .. "\n")
  end
end

local function route(target, remote)
  local session = target.endpoint:select(remote)
  return function(verb, sequence, value)
    -- The first snapshot starts the sequence. Later ones correct the state in place.
    if verb == "base" and sequence == (session.sequence or 0) then
      return target:snapshot(session, sequence, values[value])
    end
    if verb == "live" then
      return target:transition(session, sequence, values[value])
    end
    return false
  end
end

function Link.receiver(stream, approved)
  local routes = {}
  for channel, target in pairs(approved) do
    routes[channel] = route(target, channel)
  end
  local function receive(frame)
    local verb, tag, channel, sequence, value = frame:match("^(%a+) (%S+) (%d+) (%d+) ([01?])\n$")
    if tag ~= stream then
      return false
    end
    local deliver = routes[tonumber(channel)]
    return deliver ~= nil and deliver(verb, tonumber(sequence), value)
  end
  local function retire()
    for channel in pairs(routes) do
      approved[channel].endpoint:disconnect()
      routes[channel] = nil
    end
  end
  return receive, retire
end

return Link
