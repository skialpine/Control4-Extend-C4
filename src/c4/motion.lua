-- Blinds and fans of any brand in the original project. The shared modules read and drive them.
local Observed = require("extend.observed_motion")
local Source = require("extend.source")
local Link = require("c4.light_link")
-- The package for each kind. A fan's speed count is fixed in its driver, so each count has its own.
local Motion = { packages = { blind = "Extend.Blind.c4z" } }
for speeds = 1, 7 do
  Motion.packages["fan-" .. speeds] = ("Extend.Fan.%d-speed.c4z"):format(speeds)
end

-- Adds them to the channels of the other originals.
function Motion.discover(channels)
  Observed.each(function(found)
    local kind = found.speeds and "fan-" .. found.speeds or found.kind
    local key = Motion.packages[kind] and Link.key(kind, found.file, found.owner, found.proxy)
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
