-- Run the shipped light and link adapter with a simulated original dimmer.
local D = require("light_drivers")
local Link = require("c4.light_link")
local rig = { name = "Extend dimmer", settleMs = 1500 }

function rig.load(h, initial)
  local level = initial and initial.on and initial.level or 0
  local motion, companion, receive, send, read
  local function current()
    if not motion then
      return level
    end
    local fraction = math.min(1, (h.clock.now() - motion.start) / motion.duration)
    return level + (motion.target - level) * fraction
  end

  local function report(kind)
    if receive then
      receive(string.format("%s link 0 %d\n", kind, math.floor(current() * 100 + 0.5)))
    end
  end

  local function write(frame)
    if frame == "read link\n" then
      h.clock.at(1, function()
        report("readback")
      end)
    elseif frame == "stop link\n" then
      level, motion = current(), nil
      report("state")
    elseif frame:match("^set ") then
      local percent, ms = frame:match("^set link (%d+) (%d+)\n$")
      local target, duration = tonumber(percent) / 100, tonumber(ms)
      level = current()
      local ramp = { start = h.clock.now(), target = target, duration = duration }
      motion = duration > 0 and ramp or nil
      if not motion then
        level = target
      end
      h.clock.at(math.max(1, duration), function()
        if motion == ramp then
          level, motion = target, nil
        end
        report("state")
      end)
    end
  end

  local function connect()
    receive, send, read = Link.receiver("link", companion, "lamp", write)
    assert(receive("writable link lamp\n"))
    report("base")
  end

  local previous = package.loaded["c4.receiver"]
  package.loaded["c4.receiver"] = {
    start = function(child)
      companion = child
      connect()
    end,
    send = function(_, command)
      if send then
        send(command)
      end
    end,
    readState = function()
      if read then
        read()
      end
    end,
    destroy = function() end,
  }
  local light, err = D.load(D.root(), "light")
  package.loaded["c4.receiver"] = previous
  h.light = assert(light, err)
  OnDriverInit()
  OnDriverLateInit()
  return {
    state = function()
      return { on = current() > 0, level = current() }
    end,
    set = function(value)
      level, motion = value.on and (value.level or current()) or 0, nil
      report("state")
    end,
    drop = function()
      receive, send, read = nil, nil, nil
      companion:disconnect()
    end,
    back = connect,
  }
end

return { version = require("light_rig").VERSION, rigs = { light = { rig } } }
