-- The menus of a music service or player on a remote. Its driver describes them in its <UI> capability: tabs,
-- screens, the actions of an item and what is playing. This asks the driver for each screen, as Control4's own
-- remote does. Answers arrive as the system event OnDataToUI.
-- A page is named by the way to it: "music/<device>", then the number of each entry chosen. "PLAYING" is what
-- the room plays now.
require("lib.utils")
local log = require("lib.logging")
local Music = {}

-- The most entries of one screen. The remote reads every one before it shows the menu.
local MOST = 250
local MEDIA = 1031
-- What Control4's own remote shows for a screen without a list, such as an account's settings.
local UNSUPPORTED = { "This screen is not", "supported. Please use", "a touch panel or", "mobile device to", "access." }

local function capability(id)
  return tostring(C4:GetDeviceData(id, "capabilities") or "")
end
--- @return string|nil page The name of the device's own first page, if it has menus.
function Music.page(id)
  return capability(id):find("<UI[%s>]") and "music/" .. id or nil
end
--- @return boolean hidden Whether the device asks to be left out of a list remote's menus.
function Music.hidden(id)
  return capability(id):lower():match("<hide_in_list_nav[^>]*>%s*(%a+)") == "true"
end

local function all(node)
  if type(node) ~= "table" then
    return node and { node } or {}
  end
  return node[1] ~= nil and node or { node }
end
-- An element with attributes keeps its text as its first member.
local function text(node)
  return type(node) == "table" and text(node[1]) or (node and tostring(node))
end
-- A text to translate is a pattern with its values: #!"{dev} - {genre}";dev="Radio";genre="Rock".
local function plain(value)
  local pattern, rest = value:match('^#!"(.-)"(.*)$')
  if not pattern then
    return value
  end
  local values = {}
  for name, part in rest:gmatch(';%s*([%w_]+)="(.-)"') do
    values[name] = part
  end
  return (pattern:gsub("{([%w_]+)}", values))
end
-- The fields of an item, or of an answer that is one.
local function fields(xml)
  local result = {}
  for name, value in xml:gmatch("<([%w_:]+)[^>/]*>([^<]*)</%1>") do
    result[name] = result[name] or plain(XMLDecode(value))
  end
  return result
end

-- A document inside a message is escaped once more.
local function unpacked(body, name)
  local xml = XMLDecode(body:match("<" .. name .. ">(.-)</" .. name .. ">") or "")
  return (xml:gsub("<!%[CDATA%[(.-)%]%]>", XMLEncode))
end

-- What the driver declares, by identifier.
local function describe(id)
  local xml = capability(id):match("<UI[%s>].*</UI>") or ""
  local ui = Select(ParseXml((xml:gsub("<!%-%-.-%-%->", ""):gsub("<Icons>.-</Icons>", ""))), "UI") or {}
  local result = { tabs = ui.Tabs or {}, screens = {}, actions = {}, playing = ui.NowPlaying or {} }
  for kind, list in pairs({ screens = Select(ui, "Screens", "Screen"), actions = Select(ui, "Actions", "Action") }) do
    for _, entry in ipairs(all(list)) do
      result[kind][text(entry.Id)] = entry
    end
  end
  return result
end

local function matches(filter, item)
  local value = item[text(filter.Property)]
  local function has(list)
    for _, valid in ipairs(all(Select(list, "Value"))) do
      if text(valid) == value then
        return true
      end
    end
    return false
  end
  if filter.InvalidValues then
    return not has(filter.InvalidValues)
  end
  return has(filter.ValidValues)
end
-- An action's name for this item, or nil where it doesn't apply. Favorites of the room are a touch screen's.
local function offered(action, item)
  if not action or not action.Command or action.GeneratesRoomFavorite then
    return nil
  end
  local name = text(action.Name)
  for _, filter in ipairs(all(Select(action, "Filters", "Filter"))) do
    if matches(filter, item) then
      if text(filter.Type) == "Disable" then
        return nil
      end
      name = text(filter.Name) or name
    end
  end
  return name
end

--- @param changed fun() What is playing changed while its page is open.
function Music.new(changed)
  local music = {}
  -- The device that is open and what it declares. Its pages by name, each with its children.
  local device, ui, pages = nil, nil, {}
  local sequence, waiting, listening, queue = 0, nil, nil, {}

  local function listen(id)
    if listening ~= id then
      if listening then
        C4:UnregisterSystemEvent(C4SystemEvents.OnDataToUI, listening)
      end
      listening = id
      if id then
        C4:RegisterSystemEvent(C4SystemEvents.OnDataToUI, id)
      end
    end
  end

  local function use(id)
    if device ~= id then
      device, ui, queue = id, describe(id), {}
    end
    listen(id)
  end

  -- Sends a command that the driver declares. A page has the item it was opened from and its place in the menus.
  local function request(command, page, room, answered)
    local args = ""
    for _, param in ipairs(all(Select(command, "Params", "Param"))) do
      local kind, value = text(param.Type), text(param.Value)
      if kind == "FIRST_SELECTED" then
        value = page.item and page.item[value]
      elseif kind == "SYSTEM" then
        value = ({ tabId = page.tab, screenId = page.screen, screenDepth = page.depth })[value]
      elseif kind == "DATA_OFFSET" then
        value = 0
      elseif kind == "DATA_COUNT" then
        value = MOST
      elseif kind ~= "DEFAULT" then
        value = nil
      end
      if value then
        args = args .. ('<arg name="%s">%s</arg>'):format(text(param.Name), XMLEncode(tostring(value)))
      end
    end
    sequence = sequence + 1
    waiting = { sequence = tostring(sequence), answered = answered }
    C4:SendToDevice(device, text(command.Name), {
      ARGS = args == "" and "<args/>" or "<args>" .. args .. "</args>",
      LOCALE = "C",
      NAVID = "extend" .. C4:GetDeviceID(),
      ROOMID = room,
      SEQ = sequence,
    })
  end

  local show
  local function within(page, child)
    child.device, child.tab, child.depth = device, child.tab or page.tab, (page.depth or 0) + 1
    return child
  end

  -- What choosing an item does. An item that isn't a link opens a menu of its actions, also when it has only one.
  local function child(page, list, item)
    local ids = item[text(list.ItemActionIdsProperty)] or text(list.ActionIds) or ""
    local default = ui.actions[item[text(list.ItemDefaultActionProperty)] or text(list.DefaultAction)]
    local actions = {}
    for id in ids:gmatch("%S+") do
      if offered(ui.actions[id], item) then
        actions[#actions + 1] = ui.actions[id]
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

  -- Gives a page its entries: { title, child }.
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
      menu.entries[index] = { index, entry[1], entry[2] and entry[2].opens and name .. "/" .. index or nil }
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
    local screen = ui.screens[page.screen]
    if not screen then
      log:info("%s has no screen %s.", C4:GetDeviceDisplayName(device), tostring(page.screen))
      return done(nil)
    elseif not screen.List or not screen.DataCommand then
      local entries = {}
      for index, line in ipairs(UNSUPPORTED) do
        entries[index] = { line }
      end
      page.title = "Unsupported"
      return fill(name, page, entries, done)
    end
    request(screen.DataCommand, page, room, function(answer)
      local list = screen.List
      local entries = {}
      -- A collection, such as an album, has actions of its own.
      local whole = answer:match("<Collection>(.-)</Collection>")
      if whole then
        local item, actions = fields(whole), {}
        for id in (item[text(screen.ActionIdsProperty)] or ""):gmatch("%S+") do
          actions[#actions + 1] = ui.actions[id]
        end
        entries = actionEntries(page, actions, item)
      end
      for xml in (answer:match("<List.->(.*)</List>") or ""):gmatch("<item>(.-)</item>") do
        local item = fields(xml)
        local header = list.IsHeader and matches(list.IsHeader, item)
        entries[#entries + 1] = { item[text(list.TitleProperty)] or "", not header and child(page, list, item) or nil }
        if #entries == MOST then
          break
        end
      end
      fill(name, page, entries, done)
    end)
  end

  -- Runs a command and shows the screen that its answer names. "#home" closes the menu.
  local function run(name, page, room, done)
    request(page.command, page, room, function(answer)
      local following = answer:match("<NextScreen>(.-)</NextScreen>") or ""
      if following == "#nowplaying" then
        return show("PLAYING", room, done)
      elseif following == "#home" then
        return done(nil)
      elseif following == "" or following:sub(1, 1) == "#" then
        return show(name:match("^(.*)/%d+$"), room, done)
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
    if not ui.tabs.Command then
      return ready(all(ui.tabs.Tab))
    end
    request(ui.tabs.Command, page, room, function(answer)
      ready(all(Select(ParseXml(answer), "Tabs", "Tab")))
    end)
  end

  -- What the room plays, and the service it comes from.
  local function media(room)
    local info = tostring((C4:GetVariable(room, MEDIA)) or "")
    for _, tag in ipairs({ "medSrcDev", "deviceid" }) do
      local id = tonumber(info:match("<" .. tag .. ">(%d+)"))
      if id and Music.page(id) then
        return info, id
      end
    end
  end
  local function playing(name, page, room, done)
    local info, id = media(room)
    if not id then
      return fill(name, page, {}, done)
    end
    use(id)
    local function ready()
      local entries, item = {}, queue.item or {}
      local title = XMLDecode(info:match("<title>(.-)</title>") or "")
      if title ~= "" then
        entries[1] = { title }
      end
      entries[#entries + 1] = { "Queue", within(page, { title = "Queue", queue = true, opens = true }) }
      local actions = {}
      local ids = (text(ui.playing.ActionIds) or "") .. " " .. (item[text(ui.playing.ActionIdsProperty)] or "")
      -- Which actions apply isn't known until the service has told what is playing.
      for action in (queue.item and ids or ""):gmatch("%S+") do
        actions[#actions + 1] = ui.actions[action]
      end
      for _, entry in ipairs(actionEntries(page, actions, item)) do
        entries[#entries + 1] = entry
      end
      fill(name, page, entries, done)
    end
    if queue.room == room and not queue.old then
      return ready()
    end
    request({ Name = "GetQueue" }, page, room, ready)
  end
  local function queued(name, page, done)
    local entries = {}
    for _, item in ipairs(queue.entries or {}) do
      local header = ui.playing.List.IsHeader and matches(ui.playing.List.IsHeader, item)
      entries[#entries + 1] = {
        item[text(ui.playing.List.TitleProperty)] or "",
        not header and child(page, ui.playing.List, item) or nil,
      }
    end
    fill(name, page, entries, done)
  end

  --- @return boolean owned Whether the page is one of these.
  function music.owns(name)
    return name:match("^music/") ~= nil or name:match("^PLAYING") ~= nil
  end

  -- done(menu) gets the page, or nil when there is none. It can be another page than the one asked for.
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
      use(page.device)
    end
    if id then
      return tabs(name, page, room, done)
    elseif name == "PLAYING" then
      return playing(name, page, room, done)
    end
    if page.queue then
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
    end
    run(name .. "/" .. index, page, room, done)
  end

  --- An answer or a change from the device that is open.
  function music.received(id, event, room)
    if id ~= listening then
      return
    end
    local kind, body = event:match("<(RESPONSE)>(.-)</RESPONSE>")
    if not kind then
      kind, body = event:match("<(EVENT)>(.-)</EVENT>")
    end
    if kind == "RESPONSE" then
      if
        waiting
        and body:match("<NAVID>(.-)</NAVID>") == "extend" .. C4:GetDeviceID()
        and body:match("<SEQ>(%d+)</SEQ>") == waiting.sequence
      then
        local answered = waiting.answered
        waiting = nil
        answered(unpacked(body, "DATA"))
      end
    elseif kind == "EVENT" and body:match("<NAME>(.-)</NAME>") == "QueueChanged" then
      local rooms, args = body:match("<ROOMS>(.-)</ROOMS>"), unpacked(body, "ARGS")
      if not rooms or ("," .. rooms:gsub("%s", "") .. ","):find("," .. room .. ",", 1, true) then
        local entries = {}
        for item in (args:match("<List.->(.*)</List>") or ""):gmatch("<item>(.-)</item>") do
          entries[#entries + 1] = fields(item)
        end
        queue = { room = room, item = fields(args:match("<NowPlaying>(.-)</NowPlaying>") or ""), entries = entries }
        changed()
      end
    end
  end

  --- The menu was closed. Its pages stay, because Back can return to them.
  function music.stop()
    waiting = nil
    -- What plays can change while nothing listens.
    queue.old = true
    listen(nil)
  end
  return music
end

return Music
