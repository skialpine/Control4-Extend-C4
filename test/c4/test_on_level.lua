-- The receiving light owns the on level that the original uses for its own paddles.
local Link = require("c4.light_link")
local Server = require("c4.light_server")
local Exports = require("extend.exports")
local Lighting = require("extend.lighting")
local OnLevel = require("c4.on_level")
local Settings = require("lib.light.settings")
local persist = require("lib.persist")

local levels, state, sent = { [1004] = "75", [1006] = "0" }, "0", {}
C4.GetRoomID = nil
function C4:GetDevices()
  return {
    [41] = {
      roomName = "Den",
      deviceName = "Lamp",
      driverFileName = "light.c4i",
      protocol = { [31] = { driverFileName = "dimmer.c4i" } },
    },
  }
end
function C4:GetVariable(_, id)
  return id == 1001 and state or levels[id]
end
function C4:SendToDevice(_, name, params)
  sent[#sent + 1] = name .. " " .. tostring(params.LEVEL)
  if name == "SET_PRESET_LEVEL" then
    levels[1004] = tostring(params.LEVEL)
  end
end
function C4:UpdateProperty() end
local key = "dimmer.c4i/31/41"
local profiles = { ["dimmer.c4i"] = { proxy = "light.c4i", dims = true } }

local light = { settings = Settings.new({ onModes = true }) }
function light:setting(...)
  self.settings:apply(...)
end
function light:declare() end
function light:lost() end
function light:report() end
local companion = Lighting.new(light, true)
companion.onLevel = OnLevel.new(light)

-- Replies arrive after the message that caused them, as they do over the network.
local queue = {}
local function deliver()
  while queue[1] do
    table.remove(queue, 1)()
  end
end
local function connect(tag, control)
  local receive, peer
  receive = Link.receiver(tag, companion, key, function(frame)
    queue[#queue + 1] = function()
      peer.receive(frame)
    end
  end)
  local catalog = Exports.new(Link.discover(profiles))
  peer = Server.open(catalog, { [key] = true }, tag, function(frame)
    queue[#queue + 1] = function()
      receive(frame)
    end
  end, control and { [key] = true })
  peer.offer()
  deliver()
  return peer
end
local function edit(level)
  light:setting("UPDATE_BRIGHTNESS_PRESET", { ID = 1, NAME = "On", LEVEL = level })
  light:setting("SET_PRESET_LEVEL", { LEVEL = level })
  deliver()
end
light:setting("UPDATE_BRIGHTNESS_ON_MODE", { BRIGHTNESS_PRESET_ID = 1, BRIGHTNESS_PRESET_LEVEL = 100 })

-- Read only shares nothing.
local peer = connect("a", false)
assert(light.settings:clickLevel() == 100 and #sent == 0)
peer.close()

-- The first link takes the original's level and writes nothing.
peer = connect("b", true)
assert(light.settings:clickLevel() == 75 and light.settings:presetLevel() == 75 and #sent == 0)

-- An edit reaches the original once.
edit(60)
assert(table.concat(sent, ",") == "SET_PRESET_LEVEL 60", table.concat(sent, ","))
assert(not peer.receive("preset b 0\n") and not peer.receive("preset b 101\n") and #sent == 1)

-- An edit while offline arrives on the next link, and a change made at the original does not come back.
peer.close()
companion:disconnect()
edit(100)
assert(#sent == 1)
levels[1004] = "30"
peer = connect("c", true)
assert(sent[2] == "SET_PRESET_LEVEL 100" and light.settings:clickLevel() == 100 and #sent == 2)

-- Previous On has no fixed level to share.
light:setting("UPDATE_BRIGHTNESS_ON_MODE", { BRIGHTNESS_PRESET_ID = 10, BRIGHTNESS_PRESET_LEVEL = 40 })
assert(#sent == 2)
peer.close()
companion:disconnect()

-- After a restart the original's state is unknown at first. Its level follows the first known state.
light:setting("UPDATE_BRIGHTNESS_ON_MODE", { BRIGHTNESS_PRESET_ID = 1, BRIGHTNESS_PRESET_LEVEL = 100 })
state, levels[1004] = nil, "30"
peer = connect("d", true)
assert(#sent == 2)
state = "0"
OnWatchedVariableChanged(41, 1001, state)
deliver()
assert(sent[3] == "SET_PRESET_LEVEL 100", tostring(sent[3]))
peer.close()
assert(persist:get("OnLevelShared") == true)
companion:disconnect()

-- An original that reports no on level takes this light's, and never gives a new light 0.
levels[1004] = nil
persist:delete("OnLevelShared")
peer = connect("e", true)
assert(light.settings:clickLevel() == 100 and sent[4] == "SET_PRESET_LEVEL 100")
peer.close()
companion:disconnect()

-- An installer's own preset is a choice, even at the default level.
levels[1004] = "75"
persist:delete("OnLevelShared")
light:setting("UPDATE_BRIGHTNESS_ON_MODE", { BRIGHTNESS_PRESET_ID = 11, BRIGHTNESS_PRESET_LEVEL = 100 })
peer = connect("f", true)
assert(light.settings:presetLevel() == 100 and sent[5] == "SET_PRESET_LEVEL 100")
peer.close()
