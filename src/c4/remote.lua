-- Extend Remote: a handheld remote of the other project that controls this device's room. The remote's side keeps
-- the room's menus. It gets them when it connects and each time navigators are refreshed. Pages that show a state,
-- such as the lights, and a music service's menus are asked for as they open.
require("lib.utils")
local json = require("JSON")
local log = require("lib.logging")
local Pages = require("c4.remote_pages")
local Music = require("c4.remote_music")
local Remote = {}

-- A held key reports itself twice a second. Its release can be lost.
local LOST_RELEASE = 1500
-- How long after a volume key the room's new volume is for the remote's screen.
local VOLUME_SHOWN = 5
-- A choice changes its device a moment later. Read them together.
local SETTLE = 300
local SELECTED, VOLUME, MUTED = 1000, 1011, 1018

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

function Remote.new()
  local remote = { kind = "remote" }
  -- The key pressed last until it is released, and the one that is held.
  local write, room, pressed, held, adjusted = nil, nil, nil, nil, 0
  -- The room chosen on the remote, the room this device was in then, the live page it shows and what that
  -- page shows the state of.
  local chosen, home, page, watched = nil, nil, nil, {}
  -- The menus that the remote keeps, by name.
  local kept = {}
  local music

  local function command(name)
    C4:SendToDevice(room, name, { DEVICE_ID = C4:GetDeviceID() })
  end

  local function show(change)
    if write then
      write(change)
    end
  end

  local function status()
    local source = tonumber((C4:GetVariable(room, SELECTED))) or 0
    show({
      room = C4:GetDeviceDisplayName(room) or "",
      line = source > 0 and C4:GetDeviceDisplayName(source) or "",
    })
  end

  local function volume()
    if os.time() - adjusted <= VOLUME_SHOWN then
      local muted = C4:GetVariable(room, MUTED) == "1"
      show({ volume = muted and "Muted" or tonumber((C4:GetVariable(room, VOLUME))) })
    end
  end

  -- The device can be moved to another room at any time, and then controls that one.
  local function follow()
    local placed = tointeger(C4:RoomGetId())
    if placed ~= home then
      home, chosen = placed, nil
    end
    local current = chosen or placed
    if current == room then
      return false
    end
    local changes = { [SELECTED] = status, [VOLUME] = volume, [MUTED] = volume }
    for id, changed in pairs(changes) do
      if room then
        UnregisterVariableListener(room, id)
      end
      RegisterVariableListener(current, id, changed)
    end
    room = current
    return true
  end

  local function leave()
    CancelTimer("RemotePage")
    for _, state in ipairs(watched) do
      if state[2] then
        UnregisterVariableListener(state[1], state[2])
      else
        C4:UnregisterSystemEvent(C4SystemEvents.OnDataToUI, state[1])
      end
    end
    music.stop()
    page, watched = nil, {}
  end

  -- A music page comes later, and can turn out to be another one.
  local function arrived(asked)
    return function(menu)
      if page ~= asked then
        return
      elseif not menu then
        page = nil
        return show({ open = true, gone = true, menu = asked })
      end
      page, menu.open, menu.asked = menu.menu, true, asked
      show(menu)
    end
  end

  local function render()
    if music.owns(page) then
      return music.show(page, room, arrived(page))
    end
    local menu = Pages.build(page, room)
    if not menu then
      -- What it was about has ended, such as a room's music.
      local ended = page
      leave()
      return show({ open = true, gone = true, menu = ended })
    end
    menu.open = true
    show(menu)
  end
  local function renderSoon()
    SetTimer("RemotePage", SETTLE, render)
  end

  -- Shows a live page, and shows it again when one of its devices changes.
  local function open(name)
    leave()
    if music.owns(name) then
      local service = name:match("^music/%d+$")
      if not service or Pages.music(service, room) then
        page = name
        return render()
      end
      return show({ open = true, gone = true, menu = name })
    end
    local menu, variables = Pages.build(name, room)
    if not menu then
      return show({ open = true, gone = true, menu = name })
    end
    page, watched = name, variables
    for _, state in ipairs(watched) do
      if state[2] then
        RegisterVariableListener(state[1], state[2], renderSoon)
      else
        C4:RegisterSystemEvent(C4SystemEvents.OnDataToUI, state[1])
      end
    end
    render()
  end

  function remote.refresh(refreshed)
    if not write then
      return
    end
    follow()
    status()
    kept = {}
    show({ forget = true })
    for _, menu in ipairs(Pages.kept(room)) do
      kept[menu.menu] = true
      show(menu)
    end
    if refreshed then
      show({ refreshed = true })
    end
  end

  local function release()
    CancelTimer("RemoteHold")
    if held then
      command(held.stop)
    end
    pressed, held = nil, nil
  end

  local function key(name, action)
    local known = KEYS[name]
    if not known then
      return
    end
    adjusted = known.volume and os.time() or adjusted
    if action == "press" then
      release()
      command(known.press)
      pressed = known
    elseif action == "hold" and known.start then
      if held ~= known then
        release()
      end
      if not held or known.volume then
        command(known.start)
      end
      held = known
      SetTimer("RemoteHold", LOST_RELEASE, release)
    elseif action == "release" then
      if pressed == known and not held and known.tap then
        command(known.tap)
      end
      release()
    end
  end

  local function pick(menu, id)
    if menu == page and music.owns(menu) then
      return music.pick(menu, id, room, arrived(page))
    end
    if menu:match("^floor/") and Pages.act(menu, id, room) then
      chosen = id
      remote.refresh()
      return show({ open = true, menu = "LIST" })
    end
    local taken, following = Pages.act(menu, id, room)
    if following then
      return open(following)
    elseif not taken and menu ~= page then
      log:info("What was chosen on the remote is no longer in this room.")
      remote.refresh()
    end
    if page then
      renderSoon()
    elseif kept[menu] then
      show({ open = true, menu = menu })
    end
  end

  function remote.connectPorts(stream, send)
    UpdateProperty("Driver Status", "Waiting for the remote")
    write = function(change)
      send("show " .. stream .. " " .. json:encode(change) .. "\n")
    end
    return function(frame)
      local tag, payload = frame:match("^remote (%S+) (.+)\n$")
      local ok, event = pcall(json.decode, json, payload or "")
      if tag ~= stream or not ok or type(event) ~= "table" then
        return false
      end
      if event.ready then
        leave()
      end
      if event.ready or follow() then
        remote.refresh()
        UpdateProperty("Driver Status", "Connected")
      end
      if event.key then
        key(event.key, event.action)
      elseif event.pick then
        pick(event.menu, event.pick)
      elseif event.open then
        open(event.open)
      elseif event.closed then
        leave()
      end
      return true
    end
  end

  -- Control4 sends its own remotes their menus at the same moment.
  function remote.start()
    OSE.OnPIP = remote.refresh
    C4:RegisterSystemEvent(C4SystemEvents.OnPIP, 0)
    -- A service tells how far a song is every second.
    OSE.suppressDebug.OnDataToUI = true
    OSE.OnDataToUI = function(event)
      local id = tonumber(event:match('name="iddevice"[^>]*>(%d+)<'))
      for _, state in ipairs(watched) do
        if state[1] == id and not state[2] then
          renderSoon()
        end
      end
      music.received(id, event, room)
    end
  end

  function remote.disconnect()
    release()
    leave()
    write = nil
  end

  music = Music.new(function()
    if page and page:match("^PLAYING") then
      renderSoon()
    end
  end)
  return remote
end

return Remote
