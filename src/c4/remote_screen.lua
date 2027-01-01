-- What a remote shows: its status lines and its menus. The remote asks again and again for the items of a menu it
-- doesn't understand. This side keeps the menus, so they open without waiting for the other project.
require("lib.utils")
local json = require("JSON")
local Models = require("c4.remote_models")
local Config = require("c4.remote_config")
local LONGEST = require("c4.remote_messages").LONGEST
local Screen = {}

local NOTICE = 3000
-- How many menus back the remote can still read.
local KEEP = 8
-- The number of List on an SR-260, which draws the arrows for the rooms on the first line of this menu only.
local FIRST = 1

-- messages sends to the remote, and emit and about are those of the radio. The radio sets screen.model.
function Screen.new(messages, emit, about)
  local screen = { model = Models["SR-260"] }
  local menus, room, line, offline = {}, "", "", true
  -- The menu on the screen: its number, name, title, entries, the menus above it and the selected entry. Then
  -- the page asked for, with the menus above that. Each menu above has its name and selected entry.
  local current, menuNumber, wanted = nil, FIRST, nil
  -- The entries of the last menus by number. The remote reads all of a menu before it answers, and by then
  -- another key may have asked for the next one.
  local sent = {}
  -- The status lines sent last, and whether a notice covers them.
  local shown, noticed

  local function lines(second)
    local first = Models.clean(screen.model, room, 22)
    second = Models.clean(screen.model, second, LONGEST - #'0s0000 c4.ln.ri "" ""\r\n' - #first)
    messages.send("s", ('c4.ln.ri "%s" "%s"'):format(first, second), "lines")
  end

  --- Sends the status lines, unless the remote has them or is asleep.
  local function refresh()
    local second = offline and "Not connected" or line
    local both = room .. "\n" .. second
    if not noticed and shown ~= both and messages.awake() then
      shown = both
      lines(second)
    end
  end

  -- Shows something on the second line for a moment.
  local function notice(text)
    noticed, shown = true, nil
    lines(text)
    SetTimer("RemoteNotice", NOTICE, function()
      noticed = false
      refresh()
    end)
  end

  -- A page of the other project follows its devices until it is closed.
  local function left()
    if wanted or (current and not menus[current.name]) then
      emit({ closed = true })
    end
    wanted = nil
  end

  -- Closes the menu on the remote, which may be one from before this driver restarted.
  local function dismiss()
    left()
    current, shown = nil, nil
    messages.send("i", "c4.ln.le", "list")
    refresh()
  end

  function screen.close()
    if current then
      return dismiss()
    end
    left()
    refresh()
  end

  local function display(menu, above, selected)
    local entries, number = menu.entries, FIRST
    if menu.menu == "LIST" and screen.model.steps and entries[1][1] == "ROOMS" then
      entries = { { "ROOMS", menu.title, "ROOMS" }, unpack(entries, 2) }
      selected = selected or 1
    else
      menuNumber = menuNumber < 0x7FF0 and menuNumber + 1 or FIRST + 1
      number = menuNumber
    end
    current = { number = number, name = menu.menu, title = menu.title, entries = entries, above = above }
    sent[number], sent[number - KEEP] = entries, nil
    -- The entry to return to stays, also while the menu is shorter. A label can't be selected.
    current.selected = math.max(selected or 0, entries[1][4] == "label" and 1 or 0)
    local text = 'c4.ln.sl %04x %04x %04x "%s%s"'
    local sign = #above > 0 and screen.model.submenu or screen.model.title
    -- Changes of the entries that the menu replaces.
    messages.withdraw("entry")
    messages.send(
      "i",
      text:format(
        number,
        #entries,
        math.min(current.selected, #entries - 1),
        sign,
        Models.clean(screen.model, menu.title, 23)
      ),
      "list"
    )
  end

  -- Sends the open menu again.
  local function redraw(selected)
    display({ menu = current.name, title = current.title, entries = current.entries }, current.above, selected)
  end

  local arrived
  -- The remote tells what its setting is now, and then the page is shown if it is still asked for.
  local function configure(name)
    Config.page(messages, name, function(title, entries)
      arrived({ menu = name, asked = name, title = title, entries = entries })
    end)
  end

  --- Opens a menu by its name. One that isn't kept here is asked for, and needs the menus above it.
  function screen.open(name, above, selected)
    local menu = menus[name]
    if offline or (not menu and not above) then
      screen.close()
      return notice("Not connected")
    end
    left()
    if menu and name == "ABOUT" then
      -- Each of these has a line for its name, then one for itself.
      local facts = about()
      for index, entry in ipairs(menu.entries) do
        if facts[entry[1]] and index % 2 == 0 then
          entry[2] = "  " .. facts[entry[1]]
        end
      end
    end
    if menu then
      return display(menu, above or {}, selected)
    end
    wanted = { name = name, above = above, selected = selected }
    if Config.owns(name) then
      return configure(name)
    end
    emit({ open = name })
  end

  local function within(menu)
    local above = { unpack(menu.above) }
    above[#above + 1] = { menu.name, menu.selected }
    return above
  end

  -- Controls the next room, or the one before.
  local function step(by)
    current.selected, current.picked = 0, true
    messages.send("i", 'c4.ln.dm 5a "Loading Room..."', "list")
    emit({ step = by })
  end
  local function roomLine(number, index)
    local entry = current and current.number == number and current.name == "LIST" and current.entries[index + 1]
    return screen.model.steps and entry and entry[1] == "ROOMS"
  end

  --- Back, which is also the left arrow.
  function screen.back(number, index)
    if roomLine(number, index) then
      return step(-1)
    end
    local above = current and { unpack(current.above) } or {}
    local last = table.remove(above)
    if last then
      return screen.open(last[1], above, last[2])
    end
    dismiss()
  end

  -- Only entries changed: the remote keeps its place in the menu.
  local function update(menu)
    if menu.title ~= current.title or #menu.entries ~= #current.entries then
      return display(menu, current.above, current.selected)
    end
    for index, entry in ipairs(menu.entries) do
      local text = Models.entry(screen.model, entry)
      if text ~= Models.entry(screen.model, current.entries[index]) then
        messages.send("s", ("c4.ln.si %04x %04x %s"):format(current.number, index - 1, text), "entry" .. index)
      end
    end
    current.entries, sent[current.number] = menu.entries, menu.entries
  end

  -- A page arrived. It is shown only if it was asked for, or follows from the one on the screen.
  function arrived(menu)
    if wanted and wanted.name == menu.asked then
      local asked = wanted
      wanted = nil
      return display(menu, asked.above, asked.selected)
    elseif not current or wanted then
      return
    elseif current.name == menu.menu then
      if current.picked then
        display(menu, current.above, current.selected)
      elseif json:encode(current.entries) ~= json:encode(menu.entries) or current.title ~= menu.title then
        update(menu)
      end
    elseif current.picked then
      -- The choice led back to a page above, or on to another.
      local above = {}
      for _, last in ipairs(current.above) do
        if last[1] == menu.menu then
          return display(menu, above, last[2])
        end
        above[#above + 1] = last
      end
      display(menu, within(current))
    end
  end

  --- Answers the remote's request for some entries of a menu.
  function screen.items(request, number, first, count)
    local entries = sent[number] or {}
    local found, size = {}, #"0r0000 000 0000\r\n"
    for index = first + 1, math.min(first + count, #entries) do
      local text = Models.entry(screen.model, entries[index])
      size = size + #text + 1
      if #found > 0 and size > LONGEST then
        break
      end
      found[#found + 1] = text
    end
    local answer = screen.model.counts and ("%04x "):format(#found) or ""
    messages.raw("0r" .. request .. " 000 " .. answer .. table.concat(found, " "))
    if not current then
      -- A menu from before this driver restarted.
      messages.send("i", "c4.ln.le", "list")
    end
  end

  --- An entry was chosen, on an SR-260 with the right arrow or with Select.
  function screen.picked(number, index, arrow)
    if arrow and roomLine(number, index) then
      return step(1)
    end
    local menu = current and current.number == number and current
    if current and not menu and messages.pending() then
      -- From a menu that another key has replaced, and the new one is still on its way.
      return
    end
    local entry = menu and menu.entries[index + 1]
    if not entry then
      return dismiss()
    end
    menu.selected = index
    if not entry[1] then
      -- "Empty". The remote waits for an answer to every choice.
      return redraw(index)
    elseif entry[3] == "CONFIG" and not screen.model.config then
      -- The remote's own page. It says when that is closed.
      return messages.send("i", 'c4.ln.sc 0e 0 0 0 ""', "list")
    elseif entry[3] then
      return screen.open(entry[3], within(menu))
    elseif Config.owns(menu.name) then
      return Config.act(messages, menu.name, entry[1], function()
        menu.picked = true
        configure(menu.name)
      end, function()
        return current == menu
      end, function()
        screen.back(number, index)
      end)
    end
    if menu.name == "WATCH" or menu.name == "LISTEN" then
      screen.close()
    else
      menu.picked = true
    end
    emit({ menu = menu.name, pick = entry[1] })
  end

  --- @return string|nil menu The open menu, if it has this number.
  --- @return any entry What identifies its entry at an index.
  function screen.highlighted(number, index)
    local entry = current and current.number == number and current.entries[index + 1]
    if entry and entry[1] then
      return current.name, entry[1]
    end
  end

  --- @return boolean open Whether a menu is open.
  function screen.opened()
    return current ~= nil
  end

  --- Shows the open menu again, after the remote's own Config page or with another entry selected.
  function screen.again(selected)
    redraw(selected and math.min(selected, #current.entries - 1) or current.selected)
  end

  --- The remote's menu is gone without a message: it closed it by itself, or went to sleep.
  function screen.gone()
    left()
    current, shown = nil, nil
  end

  --- The remote didn't answer something. It may not have its status lines, and has no menu open if it is asleep.
  function screen.lost(asleep)
    shown = nil
    if asleep then
      screen.gone()
    end
  end

  --- The remote said something that isn't about a menu.
  function screen.idle()
    if not current then
      refresh()
    end
  end

  --- The remote joined again, perhaps with new batteries, and has forgotten its lines.
  function screen.online()
    shown = nil
    screen.idle()
  end

  --- What the other project shows. nil when it is disconnected.
  function screen.show(change)
    offline = change == nil
    if offline or change.refreshed or change.gone then
      -- After a refresh the menus are new, so an open one closes, as Control4's own remote does then.
      return screen.close()
    elseif change.forget then
      -- A page kept until now can have a state in another room, or after a change of the project.
      menus = {}
      return
    end
    if change.entries and #change.entries == 0 then
      change.entries = { { false, "Empty" } }
    end
    if change.open then
      local menu = change.entries and change or menus[change.menu]
      if menu then
        menu.asked = change.asked or menu.menu
        arrived(menu)
      end
      return
    elseif change.menu then
      menus[change.menu] = change
    end
    local moved = change.room and change.room ~= room
    room, line = change.room or room, change.line or line
    if moved then
      refresh()
    end
    if tonumber(change.volume) and screen.model.bar then
      messages.send("i", ('c4.ln.sc 0a 0 64 %02x "Volume"'):format(change.volume), "volume")
    elseif change.volume then
      notice(tonumber(change.volume) and "Volume " .. change.volume or change.volume)
    else
      screen.idle()
    end
  end

  function screen.stop()
    CancelTimer("RemoteNotice")
  end
  return screen
end

return Screen
