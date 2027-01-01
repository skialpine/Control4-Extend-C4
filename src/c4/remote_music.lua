-- The menus of a music service or player on a remote. Its driver describes them in its <UI> capability: tabs,
-- screens, the actions of an item and what is playing. This asks the driver for each screen, as Control4's own
-- remote does.
-- A page is named by the way to it: "music/<device>", then the number of each entry chosen. "PLAYING" is what
-- the room plays now. With no service playing that is Control4's own player.
require("lib.utils")
local log = require("lib.logging")
local Service = require("c4.remote_service")
local all, text, fields, matches, offered = Service.all, Service.text, Service.fields, Service.matches, Service.offered
local Music = {}

local MEDIA = 1031
-- In front of the entry of the queue that plays.
local NOTE = "\226\153\171 "
-- Control4's own player, and its variable with each room's shuffle and repeat.
local PLAYER, SETTINGS = 100002, 1003
-- What Control4's own remote shows for a screen without a list, such as an account's settings.
local UNSUPPORTED = { "This screen is not", "supported. Please use", "a touch panel or", "mobile device to", "access." }

--- @param changed fun() What is playing changed while its page is open.
function Music.new(changed)
  local music = {}
  local service = Service.new(changed)
  -- The pages by name, each with its children.
  local pages = {}
  -- Whether the own player's page follows its settings.
  local following = false

  local function follow(wanted)
    if wanted and not following then
      RegisterVariableListener(PLAYER, SETTINGS, changed)
    elseif following and not wanted then
      UnregisterVariableListener(PLAYER, SETTINGS)
    end
    following = wanted
  end

  local show
  local function within(page, child)
    child.device, child.tab, child.depth = service.id, child.tab or page.tab, (page.depth or 0) + 1
    return child
  end

  -- What choosing an item does. An item that isn't a link opens a menu of its actions, also when it has only one.
  local function child(page, list, item)
    local ids = item[text(list.ItemActionIdsProperty)] or text(list.ActionIds) or ""
    local default = service.ui.actions[item[text(list.ItemDefaultActionProperty)] or text(list.DefaultAction)]
    local actions = {}
    for id in ids:gmatch("%S+") do
      if offered(service.ui.actions[id], item) then
        actions[#actions + 1] = service.ui.actions[id]
      end
    end
    local title = item[text(list.TitleProperty)] or ""
    local link = list.IsLink and matches(list.IsLink, item)
    if #actions > 0 and not link then
      return within(page, { title = title, item = item, actions = actions, opens = true })
    end
    local action = default or actions[1]
    return action and within(page, { title = title, item = item, command = action.Command, opens = link })
  end

  -- Gives a page its entries: { title, child, mark }.
  local function fill(name, page, entries, done)
    local menu = { menu = name, title = page.title, entries = {} }
    for other in pairs(pages) do
      if other:sub(1, #name + 1) == name .. "/" then
        pages[other] = nil
      end
    end
    page.children = {}
    for index, entry in ipairs(entries) do
      page.children[index] = entry[2]
      menu.entries[index] = { index, entry[1], entry[2] and entry[2].opens and name .. "/" .. index or nil, entry[3] }
    end
    done(menu)
  end

  local function actionEntries(page, actions, item)
    local entries = {}
    for _, action in ipairs(actions) do
      local title = offered(action, item)
      if title then
        entries[#entries + 1] = { title, within(page, { title = title, item = item, command = action.Command }) }
      end
    end
    return entries
  end

  local function screenPage(name, page, room, done)
    local screen = service.ui.screens[page.screen]
    if not screen then
      log:info("%s has no screen %s.", C4:GetDeviceDisplayName(service.id), tostring(page.screen))
      return done(nil)
    elseif not screen.List or not screen.DataCommand then
      local entries = {}
      for index, line in ipairs(UNSUPPORTED) do
        entries[index] = { line }
      end
      page.title = "Unsupported"
      return fill(name, page, entries, done)
    end
    service.request(screen.DataCommand, page, room, function(answer)
      local list = screen.List
      local entries = {}
      -- A collection, such as an album, has actions of its own.
      local whole = answer:match("<Collection>(.-)</Collection>")
      if whole then
        local item, actions = fields(whole), {}
        for id in (item[text(screen.ActionIdsProperty)] or ""):gmatch("%S+") do
          actions[#actions + 1] = service.ui.actions[id]
        end
        entries = actionEntries(page, actions, item)
      end
      for xml in (answer:match("<List.->(.*)</List>") or ""):gmatch("<item>(.-)</item>") do
        local item = fields(xml)
        local header = list.IsHeader and matches(list.IsHeader, item)
        entries[#entries + 1] = { item[text(list.TitleProperty)] or "", not header and child(page, list, item) or nil }
        if #entries == Service.MOST then
          break
        end
      end
      fill(name, page, entries, done)
    end)
  end

  -- Runs a command and shows the screen that its answer names. "#home" closes the menu.
  local function run(name, page, room, done)
    service.request(page.command, page, room, function(answer)
      local following = answer:match("<NextScreen>(.-)</NextScreen>") or ""
      if following == "#nowplaying" then
        return show("PLAYING", room, done)
      elseif following == "#home" then
        return done(nil)
      elseif following == "" or following:sub(1, 1) == "#" then
        -- After one of an item's actions comes the list with that item.
        local parent = name:match("^(.*)/%d+$")
        return show(Select(pages, parent, "actions") and parent:match("^(.*)/%d+$") or parent, room, done)
      end
      page.screen, pages[name] = following, page
      screenPage(name, page, room, done)
    end)
  end

  local function tabs(name, page, room, done)
    local function ready(list)
      local entries = {}
      for _, tab in ipairs(list) do
        entries[#entries + 1] = {
          text(tab.Name),
          within(page, {
            title = text(tab.Name),
            tab = text(tab.Id),
            screen = text(tab.ScreenId),
            command = tab.ScreenCommand,
            opens = true,
          }),
        }
      end
      fill(name, page, entries, done)
    end
    if not service.ui.tabs.Command then
      return ready(all(service.ui.tabs.Tab))
    end
    service.request(service.ui.tabs.Command, page, room, function(answer)
      ready(all(Select(ParseXml(answer), "Tabs", "Tab")))
    end)
  end

  -- What the room plays, and the service it comes from.
  local function media(room)
    local info = tostring((C4:GetVariable(room, MEDIA)) or "")
    for _, tag in ipairs({ "medSrcDev", "deviceid" }) do
      local id = tonumber(info:match("<" .. tag .. ">(%d+)"))
      if id and Service.page(id) then
        return info, id
      end
    end
  end
  -- The title, album and artist of what plays, as entries.
  local function facts(info)
    local entries = {}
    for _, tag in ipairs({ "title", "album", "artist" }) do
      local fact = XMLDecode(info:match("<" .. tag .. ">(.-)</" .. tag .. ">") or "")
      entries[#entries + 1] = fact ~= "" and { fact } or nil
    end
    return entries
  end
  -- Shuffle and Repeat as they are in the room, or nil when the player doesn't tell.
  local function setting(room, tag)
    local xml = tostring((C4:GetVariable(PLAYER, SETTINGS)) or "")
    for each in xml:gmatch("<room_info>(.-)</room_info>") do
      if each:match("<roomid>(%d+)<") == tostring(room) then
        return each:match("<" .. tag .. ">(%d)<") == "1"
      end
    end
  end
  local function own(name, page, room, done)
    follow(true)
    local entries = { { "Queue", { title = "Queue", empty = true, opens = true } } }
    for index, title in ipairs({ "Shuffle", "Repeat" }) do
      entries[index + 1] = { title, { switch = title }, setting(room, title:lower()) and "current" or nil }
    end
    entries[4] = { "Clear", { clear = true } }
    fill(name, page, entries, done)
  end

  local function playing(name, page, room, done)
    local info, id = media(room)
    if not id then
      return own(name, page, room, done)
    end
    follow(false)
    service.use(id)
    local function ready()
      local entries, item = {}, service.queue.item or {}
      local first = facts(info)[1]
      if first then
        entries[1] = { first[1], within(page, { title = first[1], facts = true, opens = true }) }
      end
      entries[#entries + 1] = { "Queue", within(page, { title = "Queue", queue = true, opens = true }) }
      local actions = {}
      local ids = (text(service.ui.playing.ActionIds) or "")
        .. " "
        .. (item[text(service.ui.playing.ActionIdsProperty)] or "")
      -- Which actions apply isn't known until the service has told what is playing.
      for action in (service.queue.item and ids or ""):gmatch("%S+") do
        actions[#actions + 1] = service.ui.actions[action]
      end
      for _, entry in ipairs(actionEntries(page, actions, item)) do
        entries[#entries + 1] = entry
      end
      fill(name, page, entries, done)
    end
    if service.queue.room == room and not service.queue.old then
      return ready()
    end
    service.request({ Name = "GetQueue" }, page, room, ready)
  end
  local function queued(name, page, done)
    local entries = {}
    for index, item in ipairs(service.queue.entries or {}) do
      local header = service.ui.playing.List.IsHeader and matches(service.ui.playing.List.IsHeader, item)
      entries[index] = {
        (index == service.queue.index and NOTE or "") .. (item[text(service.ui.playing.List.TitleProperty)] or ""),
        not header and child(page, service.ui.playing.List, item) or nil,
      }
    end
    fill(name, page, entries, done)
  end

  --- @return boolean owned Whether the page is one of these.
  function music.owns(name)
    return name:match("^music/") ~= nil or name:match("^PLAYING") ~= nil
  end

  -- done(menu) gets the page, or nil when there is none. It can be another page than the one asked for, and after
  -- Clear it is the name of a menu that the remote keeps.
  function show(name, room, done)
    local id = tonumber(name:match("^music/(%d+)$"))
    if id or name == "PLAYING" then
      pages[name] = { title = id and C4:GetDeviceDisplayName(id) or "Now Playing", device = id }
    elseif not pages[name] then
      local parent, index = name:match("^(.*)/(%d+)$")
      pages[name] = Select(pages, parent, "children", tonumber(index))
    end
    local page = pages[name]
    if not page then
      return done(nil)
    end
    if page.device then
      service.use(page.device)
    end
    if id then
      return tabs(name, page, room, done)
    elseif name == "PLAYING" then
      return playing(name, page, room, done)
    end
    if page.empty then
      -- How the own player lists songs isn't known: no library with songs was there to record.
      fill(name, page, {}, done)
    elseif page.facts then
      local now = facts(media(room) or "")
      page.title = now[1] and now[1][1] or page.title
      fill(name, page, now, done)
    elseif page.queue then
      queued(name, page, done)
    elseif page.actions then
      fill(name, page, actionEntries(page, page.actions, page.item), done)
    elseif page.screen then
      screenPage(name, page, room, done)
    elseif page.command then
      run(name, page, room, done)
    end
  end
  music.show = show

  --- Does what an entry without a page of its own says.
  function music.pick(name, index, room, done)
    local page = Select(pages, name, "children", index)
    if not page then
      return show(name, room, done)
    elseif page.switch then
      local command = page.switch:upper()
      -- With only the room it turns off.
      local on = not setting(room, page.switch:lower()) and 1 or nil
      C4:SendToDevice(PLAYER, command, { ROOM_ID = room, [command] = on })
      return changed()
    elseif page.clear then
      C4:SendToDevice(PLAYER, "REMOVE_QUEUE", { ROOM_ID = room })
      return done("LISTEN")
    end
    run(name .. "/" .. index, page, room, done)
  end

  music.received = service.received
  --- The menu was closed. Its pages stay, because Back can return to them.
  function music.stop()
    follow(false)
    service.stop()
  end
  return music
end

return Music
