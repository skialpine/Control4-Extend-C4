-- The authenticated project link carries a compact inventory. A separate
-- subscription per mapped light keeps state and gesture sequences independent.
local Pages = require("extend.catalog")
local Observed = require("extend.observed_light")
local Stream = require("extend.state_stream")
local Exports = require("extend.exports")
local Server = require("c4.light_server")
local Relay = require("c4.relay_link")
local IO = require("c4.wireless_io")
local Motion = require("c4.motion")
local Keypad = require("c4.keypad")
local Remote = require("c4.remote_link")
local Catalog = {}
function Catalog.packageFor(kind)
  if Motion.packages[kind] then
    return Motion.packages[kind]
  end
  if kind == "keypad" then
    return "Extend.Keypad.c4z"
  end
  if kind == "remote" then
    return "Extend.Remote.c4z"
  end
  if IO.layouts[kind] then
    return "Extend.Relay.c4z"
  end
  if kind == "experience" then
    return "Extend.Switch.c4z"
  end
  return "Extend.Light.c4z"
end

Catalog.profiles = {
  ["light_ip_control4_ldz-101-w.c4i"] = { proxy = "light.c4i", dims = true, stop = "position" },
  ["light_ip_control4_ldz-102-w.c4i"] = { proxy = "light.c4i", dims = true, stop = "position" },
  ["light_ip_control4_ldz-5s1-w.c4i"] = { proxy = "light.c4i", dims = false },
  -- One load of an LDZ-5D1. The outlet module holds the wireless address.
  ["outlet_dimmable_light.c4i"] = { proxy = "light_v2.c4i", dims = true, stop = "position", module = 5555 },
}

function Catalog.server(discover, stream, write)
  local sessions, tags, channels = {}, {}, {}
  local function browse(known)
    channels = discover()
    for key, tag in pairs(tags) do
      if not channels[key] or channels[key].origin ~= "local" then
        sessions[tag].close()
        sessions[tag], tags[key] = nil, nil
      end
    end
    local rows = {}
    for key, item in pairs(channels) do
      if item.origin == "local" then
        rows[#rows + 1] = {
          key,
          item.labels.room,
          item.name,
          item.dims or false,
          type(item.command) == "function",
          item.kind,
          item.shows,
        }
      end
    end
    table.sort(rows, function(a, b)
      return a[1] < b[1]
    end)
    return Pages.publish(rows, known, function(data)
      write("catalog " .. stream .. " " .. data .. "\n")
    end)
  end
  local function receive(frame)
    local root, known = frame:match("^browse (%S+) (%S+)\n$")
    if root == stream then
      return browse(known)
    end
    local tag, key = frame:match("^open (%S+) (%S+)\n$")
    if tag then
      if tag == stream or sessions[tag] or not channels[key] or channels[key].origin ~= "local" then
        return false
      end
      local old = tags[key]
      if old then
        sessions[old].close()
        sessions[old] = nil
      end
      local channel, child = channels[key]
      if IO.layouts[channel.kind] then
        child = Relay.open(channel, tag, write)
      elseif Motion.packages[channel.kind] then
        child = Stream.source(channel, tag, write)
      elseif channel.kind == "remote" then
        child = Remote.open(channel, tag, write)
      else
        local grant = { [key] = true }
        child =
          Server.open(Exports.new(channels), grant, tag, write, (channel.command or channel.indicate) and grant or nil)
      end
      sessions[tag], tags[key] = child, tag
      child.offer()
      return true
    end
    tag = frame:match("^close (%S+)\n$")
    if tag and sessions[tag] then
      sessions[tag].close()
      sessions[tag] = nil
      for opened, by in pairs(tags) do
        if by == tag then
          tags[opened] = nil
        end
      end
      return true
    end
    tag = frame:match("^%a+ (%S+)")
    return sessions[tag] and sessions[tag].receive(frame) or false
  end
  local function close()
    for _, child in pairs(sessions) do
      child.close()
    end
    sessions, tags, channels = {}, {}, {}
  end
  return { receive = receive, close = close }
end

-- The kind of an original that is no longer listed, from its key.
function Catalog.kindOf(key)
  return key:match("^([%w-]+):")
end

function Catalog.key(row)
  if
    type(row) == "table"
    and type(row[1]) == "string"
    and row[1]:match("^%S+$")
    and type(row[2]) == "string"
    and type(row[3]) == "string"
    and type(row[4]) == "boolean"
    and type(row[5]) == "boolean"
    and (
      row[6] == nil
      or row[6] == "remote"
      or (row[6] == "keypad" and (row[7] == nil or Keypad.parse(row[7]) ~= nil))
      or IO.layouts[row[6]] ~= nil
      or Motion.packages[row[6]] ~= nil
      or (row[6] == "color" and Observed.parse(row[7]) ~= nil)
    )
  then
    return row[1]
  end
end

return Catalog
