-- The keys of a handheld remote, as commands of the room it controls.
local Keys = {}

-- A held key reports itself twice a second. Its release can be lost.
local LOST_RELEASE = 1500
-- The room's commands for a key, as Control4's own remote driver sends them. `tap` ends a press and `stop`
-- ends a hold. The room stops a held volume by itself when the holds stop coming, so they are all sent.
local function repeating(name, press, start)
  return { press = press or name, start = start or "START_" .. name, stop = "STOP_" .. name, tap = "END_" .. name }
end
local KEYS = {
  VOL_UP = repeating("VOL_UP", "PULSE_VOL_UP", "START_VOL_UP_LIMITED"),
  VOL_DOWN = repeating("VOL_DOWN", "PULSE_VOL_DOWN", "START_VOL_DOWN_LIMITED"),
  CH_UP = repeating("CH_UP", "PULSE_CH_UP"),
  CH_DOWN = repeating("CH_DOWN", "PULSE_CH_DOWN"),
  MUTE = { press = "MUTE_TOGGLE" },
}
KEYS.VOL_UP.volume, KEYS.VOL_DOWN.volume, KEYS.MUTE.volume = true, true, true
for _, name in ipairs({ "UP", "DOWN", "LEFT", "RIGHT", "SCAN_FWD", "SCAN_REV" }) do
  KEYS[name] = repeating(name)
end
for _, name in ipairs({ "MENU", "PLAY", "PAUSE", "ENTER", "SKIP_REV", "SKIP_FWD", "STOP", "RECORD" }) do
  KEYS[name] = { press = name, tap = "END_" .. name }
end
for name in
  ([[ROOM_OFF CUSTOM_1 CUSTOM_2 CUSTOM_3 GUIDE PAGE_UP PAGE_DOWN RECALL INFO CANCEL PVR PROGRAM_A PROGRAM_B PROGRAM_C PROGRAM_D STAR POUND NUMBER_0 NUMBER_1 NUMBER_2 NUMBER_3 NUMBER_4 NUMBER_5
  NUMBER_6 NUMBER_7 NUMBER_8 NUMBER_9]]):gmatch("%S+")
do
  KEYS[name] = { press = name }
end

--- @param command fun(name: string) Sends a command to the room.
function Keys.new(command)
  local keys = {}
  -- The key pressed last until it is released, and the one that is held.
  local pressed, held

  --- Ends a held key, whose release can be lost.
  function keys.release()
    CancelTimer("RemoteHold")
    if held then
      command(held.stop)
    end
    pressed, held = nil, nil
  end

  --- @return boolean volume Whether it is a volume key.
  function keys.used(name, action)
    local known = KEYS[name]
    if not known then
      return false
    end
    if action == "press" then
      keys.release()
      command(known.press)
      pressed = known
    elseif action == "hold" and known.start then
      if held ~= known then
        keys.release()
      end
      if not held or known.volume then
        command(known.start)
      end
      held = known
      SetTimer("RemoteHold", LOST_RELEASE, keys.release)
    elseif action == "release" then
      if pressed == known and not held and known.tap then
        command(known.tap)
      end
      keys.release()
    end
    return known.volume == true
  end
  return keys
end

return Keys
