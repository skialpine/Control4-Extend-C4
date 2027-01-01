-- A music service or player: what its driver declares for a remote's menus, and what it is asked and answers.
-- Answers arrive as the system event OnDataToUI.
require("lib.utils")
local log = require("lib.logging")
local Service = {
  -- The most entries of one screen. The remote reads every one before it shows the menu.
  MOST = 250,
}

local function capability(id)
  return tostring(C4:GetDeviceData(id, "capabilities") or "")
end
-- What the menus need of each device. Director takes long to answer, and every page that opens looks at the
-- room's sources. It is asked again when the menus are.
local known = {}
local function listing(id)
  if not known[id] then
    local xml = capability(id)
    known[id] = {
      page = xml:find("<UI[%s>]") and "music/" .. id or nil,
      hidden = xml:lower():match("<hide_in_list_nav[^>]*>%s*(%a+)") == "true",
    }
  end
  return known[id]
end
function Service.forget()
  known = {}
end
--- @return string|nil page The name of the device's own first page, if it has menus.
function Service.page(id)
  return listing(id).page
end
--- @return boolean hidden Whether the device asks to be left out of a list remote's menus.
function Service.hidden(id)
  return listing(id).hidden
end

function Service.all(node)
  if type(node) ~= "table" then
    return node and { node } or {}
  end
  return node[1] ~= nil and node or { node }
end
--- @return string|nil text An element's text. One with attributes keeps it as its first member, and an empty one has none.
function Service.text(node)
  if type(node) == "table" then
    return Service.text(node[1])
  end
  return node and tostring(node)
end
local text = Service.text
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
function Service.fields(xml)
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
    for _, entry in ipairs(Service.all(list)) do
      result[kind][text(entry.Id) or ""] = entry
    end
  end
  return result
end

function Service.matches(filter, item)
  local value = item[text(filter.Property)]
  local function has(list)
    for _, valid in ipairs(Service.all(Select(list, "Value"))) do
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
function Service.offered(action, item)
  if not action or not action.Command or action.GeneratesRoomFavorite then
    return nil
  end
  local name = text(action.Name)
  for _, filter in ipairs(Service.all(Select(action, "Filters", "Filter"))) do
    if Service.matches(filter, item) then
      if text(filter.Type) == "Disable" then
        return nil
      end
      name = text(filter.Name) or name
    end
  end
  return name
end

--- @param changed fun() What is playing changed while its page is open.
function Service.new(changed)
  -- The device that is open, what it declares and what it plays.
  local service = { id = nil, ui = nil, queue = {} }
  local sequence, waiting, listening = 0, nil, nil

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

  local function forgotten()
    if waiting then
      log:info(
        "%s had not answered %s when the remote moved on.",
        C4:GetDeviceDisplayName(waiting.device),
        waiting.command
      )
      waiting = nil
    end
  end

  --- Opens a device: what is asked and received is its own from now on.
  function service.use(id)
    if service.id ~= id then
      service.id, service.ui, service.queue = id, describe(id), {}
    end
    listen(id)
  end

  -- Sends a command that the driver declares. A page has the item it was opened from and its place in the menus.
  function service.request(command, page, room, answered)
    local args = ""
    for _, param in ipairs(Service.all(Select(command, "Params", "Param"))) do
      local kind, value = text(param.Type), text(param.Value)
      if kind == "FIRST_SELECTED" then
        value = page.item and page.item[value]
      elseif kind == "SYSTEM" then
        value = ({ tabId = page.tab, screenId = page.screen, screenDepth = page.depth })[value]
      elseif kind == "DATA_OFFSET" then
        value = 0
      elseif kind == "DATA_COUNT" then
        value = Service.MOST
      elseif kind ~= "DEFAULT" then
        value = nil
      end
      if value then
        args = args .. ('<arg name="%s">%s</arg>'):format(text(param.Name), XMLEncode(tostring(value)))
      end
    end
    sequence = sequence + 1
    forgotten()
    waiting = { sequence = tostring(sequence), device = service.id, command = text(command.Name), answered = answered }
    C4:SendToDevice(service.id, text(command.Name), {
      ARGS = args == "" and "<args/>" or "<args>" .. args .. "</args>",
      LOCALE = "C",
      NAVID = "extend" .. C4:GetDeviceID(),
      ROOMID = room,
      SEQ = sequence,
    })
  end

  --- An answer or a change from a device.
  function service.received(id, event, room)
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
          entries[#entries + 1] = Service.fields(item)
        end
        service.queue = {
          room = room,
          item = Service.fields(args:match("<NowPlaying>(.-)</NowPlaying>") or ""),
          entries = entries,
          -- It counts from 0.
          index = (tonumber(args:match("<NowPlayingIndex>(%d+)<")) or -1) + 1,
        }
        changed()
      end
    end
  end

  --- The menu was closed.
  function service.stop()
    forgotten()
    -- What plays can change while nothing listens.
    service.queue.old = true
    listen(nil)
  end
  return service
end

return Service
