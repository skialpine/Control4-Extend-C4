-- Extend Remote: a handheld remote of the other project that controls this device's room. The remote's side keeps
-- the room's menus. It gets them when it connects and each time navigators are refreshed. Pages that show a state,
-- such as the lights, and a music service's menus are asked for as they open.
require("lib.utils")
local json = require("JSON")
local log = require("lib.logging")
local values = require("lib.values")
local Keys = require("c4.remote_keys")
local Pages = require("c4.remote_pages")
local Music = require("c4.remote_music")
local Remote = {}

-- How long after a volume key the room's new volume is for the remote's screen.
local VOLUME_SHOWN = 5
-- A choice changes its device a moment later. Read them together.
local SETTLE = 300
local SELECTED, VOLUME, MUTED = 1000, 1011, 1018

function Remote.new()
  local remote = { kind = "remote" }
  -- The room that it controls, and when a volume key was used.
  local write, room, adjusted = nil, nil, 0
  -- The room chosen on the remote, the room this device was in then, the live page it shows and what that
  -- page shows the state of.
  local chosen, home, page, watched = nil, nil, nil, {}
  -- The menus that the remote keeps, by name.
  local kept = {}
  local music

  local keys = Keys.new(function(name)
    C4:SendToDevice(room, name, { DEVICE_ID = C4:GetDeviceID() })
  end)

  local function show(change)
    if write then
      write(change)
    end
  end

  local renderSoon
  -- What the room plays changed.
  local function played()
    if page and page:match("^PLAYING") then
      renderSoon()
    end
  end

  local function status()
    local source = tonumber((C4:GetVariable(room, SELECTED))) or 0
    show({
      room = C4:GetDeviceDisplayName(room) or "",
      line = source > 0 and C4:GetDeviceDisplayName(source) or "",
    })
    played()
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
        return show({ gone = true })
      elseif type(menu) == "string" then
        leave()
        return show({ open = true, menu = menu })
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
      leave()
      return show({ gone = true })
    end
    menu.open = true
    show(menu)
  end
  function renderSoon()
    SetTimer("RemotePage", SETTLE, render)
  end

  -- Shows a live page, and shows it again when one of its devices changes.
  local function open(name)
    leave()
    if music.owns(name) then
      local service = name:match("^music/%d+")
      if service and not Pages.music(service, room) then
        return show({ gone = true })
      end
      page = name
      return render()
    end
    local menu, variables = Pages.build(name, room)
    if not menu then
      return show({ gone = true })
    end
    page, watched = name, variables
    for _, state in ipairs(watched) do
      if state[2] then
        RegisterVariableListener(state[1], state[2], renderSoon)
      else
        C4:RegisterSystemEvent(C4SystemEvents.OnDataToUI, state[1])
      end
    end
    menu.open = true
    show(menu)
  end

  function remote.refresh(refreshed)
    if not write then
      return
    end
    follow()
    status()
    local menus = Pages.kept(room)
    kept = {}
    show({ forget = true })
    for _, menu in ipairs(menus) do
      kept[menu.menu] = true
      show(menu)
    end
    if refreshed then
      show({ refreshed = true })
    end
  end

  -- Controls another room, until this driver starts again.
  local function choose(id)
    chosen = id
    remote.refresh()
    show({ open = true, menu = "LIST" })
  end

  local function pick(menu, id)
    if menu == page and music.owns(menu) then
      return music.pick(menu, id, room, arrived(page))
    end
    local taken, following, again = Pages.act(menu, id, room)
    if again then
      SetTimer("RemoteAgain", again * ONE_SECOND, function()
        if page and not music.owns(page) then
          renderSoon()
        end
      end)
    end
    if taken and menu:match("^floor/") then
      return choose(id)
    elseif following then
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

  --- Makes the remote beep, so it can be found.
  --- @param seconds number 1 to 254, or 255 until one of its buttons is pressed.
  function remote.beep(seconds)
    if not write then
      return log:warn("The remote can't beep while it isn't connected.")
    end
    show({ beep = seconds })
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
      if event.key and event.menu then
        Pages.key(event.menu, event.entry, event.key, room)
      elseif event.key then
        adjusted = keys.used(event.key, event.action) and os.time() or adjusted
      elseif event.pick then
        pick(event.menu, event.pick)
      elseif event.open then
        open(event.open)
      elseif event.step then
        choose(Pages.beside(room, event.step < 0 and -1 or 1))
      elseif event.closed then
        leave()
      elseif event.battery then
        UpdateProperty("Battery Level", event.battery .. "%")
        values:update("BATTERY_LEVEL", event.battery, "NUMBER")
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
    keys.release()
    leave()
    write = nil
  end

  music = Music.new(played)
  return remote
end

return Remote
