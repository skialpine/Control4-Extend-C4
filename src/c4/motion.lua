-- Blinds and fans of any brand in the original project. The shared modules read and drive them.
local Observed = require("extend.observed_motion")
local Source = require("extend.source")
local Link = require("c4.light_link")
-- The package for each kind. A fan's speed count and direction control are fixed in its driver, so each
-- combination has its own.
local Motion = { packages = { blind = "Extend.Blind.c4z" } }
for speeds = 1, 7 do
  for _, turns in ipairs({ "", "-reverse" }) do
    Motion.packages["fan-" .. speeds .. turns] = ("Extend.Fan.%d-speed%s.c4z"):format(speeds, turns)
  end
end

-- A kind or package without the fan's direction. A copy without it can follow a fan that reverses.
function Motion.plain(name)
  return name and (name:gsub("%-reverse", ""))
end

-- Adds them to the channels of the other originals. An earlier Connector has no fans with a direction. The key
-- leaves the direction out, so copies added without it keep their original.
function Motion.discover(channels, directions)
  Observed.each(function(found)
    local turns = found.reverses and directions and "-reverse" or ""
    local kind = found.speeds and "fan-" .. found.speeds .. turns or found.kind
    local key = Motion.packages[kind] and Link.key(Motion.plain(kind), found.file, found.owner, found.proxy)
    if key then
      channels[key] = {
        origin = "local",
        kind = kind,
        name = found.row.deviceName,
        labels = Source.describe(found.proxy, found.row),
        watch = found.watch,
        command = found.command,
      }
    end
  end)
  return channels
end

return Motion
