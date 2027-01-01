-- A music service's menus on a remote, from the menus its driver declares.
require("c4_shim")
require("lib.utils")
local clock = require("c4_fixtures").virtualClock({ start = 1e12 })
os.time = function()
  return math.floor(clock.now() / 1000)
end
local json = require("JSON")

local ROOM, SERVICE, PLAIN = 10, 24, 25
local function param(name, kind, value)
  return ("<Param><Name>%s</Name><Type>%s</Type><Value>%s</Value></Param>"):format(name, kind, value or "")
end
local function action(id, name, extra, params)
  return ("<Action><Id>%s</Id><Name>%s</Name><Command><Name>%s</Name><Params>%s</Params></Command>%s</Action>"):format(
    id,
    name,
    id,
    params or param("song", "FIRST_SELECTED", "key"),
    extra or ""
  )
end
local LIST = [[<List><ItemDefaultActionProperty>default</ItemDefaultActionProperty>
  <ItemActionIdsProperty>actions</ItemActionIdsProperty><TitleProperty>title</TitleProperty>
  <IsLink><Property>link</Property><ValidValues><Value>true</Value></ValidValues></IsLink>
  <IsHeader><Property>header</Property><ValidValues><Value>true</Value></ValidValues></IsHeader></List>]]
local UI = '<UI proxybindingid="5001"><!-- menus --><Tabs><Command><Name>GetTabs</Name></Command></Tabs><Screens>'
  .. '<Screen xsi:type="ListScreenType"><Id>Browse</Id><DataCommand><Name>Browse</Name><Params>'
  .. param("tab", "SYSTEM", "tabId")
  .. param("depth", "SYSTEM", "screenDepth")
  .. param("key", "FIRST_SELECTED", "key")
  .. param("start", "DATA_OFFSET")
  .. param("search", "SEARCH")
  .. param("empty", "DEFAULT")
  .. "</Params></DataCommand>"
  .. LIST
  .. '</Screen><Screen xsi:type="SettingsScreenType"><Id>Account</Id><DataCommand><Name>GetAccount</Name></DataCommand>'
  .. '<Item><HeaderTxt>Account</HeaderTxt></Item><Item><Label>Status:</Label><Text propertyName="status"/></Item>'
  .. '<Item><Label>Password:</Label><TextField propertyName="password"/></Item></Screen></Screens>'
  .. "<NowPlaying><ActionIds>Love Unlove</ActionIds>"
  .. LIST
  .. "</NowPlaying><Actions>"
  .. action("Play", "Play Song")
  .. action("Open", "Open")
  .. action("Tune", "Select Station")
  .. action("Show", "Show Album")
  .. action("Drop", "Remove From Queue")
  .. action("Pin", "Favorite To Room", "<GeneratesRoomFavorite>true</GeneratesRoomFavorite>")
  .. action(
    "Love",
    "Love",
    "<Filters><Filter><Type>Disable</Type><Property>loved</Property><ValidValues><Value>true</Value></ValidValues></Filter></Filters>"
  )
  .. action(
    "Unlove",
    "Unlove",
    "<Filters><Filter><Type>Disable</Type><Property>loved</Property><ValidValues><Value>false</Value></ValidValues></Filter></Filters>"
  )
  .. "</Actions></UI>"
local declared = { [SERVICE] = UI, [26] = "<hide_in_list_nav>True</hide_in_list_nav>" }
local looked = 0
function C4:GetDeviceData(id)
  looked = looked + 1
  return declared[id] or ""
end
local names = { [ROOM] = "Study", [SERVICE] = "Tunes", [PLAIN] = "Radio", [26] = "Hidden" }
function C4:GetDeviceDisplayName(id)
  return names[id]
end
function C4:GetProjectItems()
  return ""
end
function C4:GetDevicesByC4iName()
  return {}
end
function C4:RoomGetId()
  return ROOM
end
Properties["Driver Status"] = ""
local variables = {}
local PLAYER, settings = 100002, nil
function C4:GetVariable(device, id)
  if device == PLAYER then
    return id == 1003 and settings or nil
  end
  return variables[id]
end
function SendUIRequest(_, command)
  return command == "GET_LISTEN_DEVICES"
      and "<source><id>4294966299</id><type>SPECIAL_AUDIO</type></source><source><id>24</id><type>A</type></source>" .. "<source><id>25</id><type>A</type></source><source><id>26</id><type>A</type></source>"
    or ""
end

-- The service. An answer comes in a system event, and names who asked.
local function encode(text)
  return XMLEncode(text)
end
local function event(kind, body)
  OnSystemEvent(
    ('<c4soap async="1" name="OnDataToUI"><param name="iddevice" type="number">%d</param><param name="data" type="xml"><%s>%s</%s></param></c4soap>'):format(
      SERVICE,
      kind,
      body,
      kind
    )
  )
end
local function item(properties)
  local xml = ""
  for name, value in pairs(properties) do
    xml = xml .. ("<%s>%s</%s>"):format(name, encode(value), name)
  end
  return "<item>" .. xml .. "</item>"
end
local requests, loved = {}, "false"
local function queue()
  event(
    "EVENT",
    "<ROOMS>10</ROOMS><NAME>QueueChanged</NAME><ARGS>"
      .. encode(
        "<NowPlaying><loved>"
          .. loved
          .. "</loved><key>k1</key></NowPlaying><List>"
          .. item({ title = "Next" })
          .. item({ title = "Later", key = "k2", default = "Play", actions = "Drop Play" })
          .. "</List><NowPlayingIndex>1</NowPlayingIndex>"
      )
      .. "</ARGS>"
  )
end
local answers = {
  GetTabs = "<Tabs><Tab><Name>Library</Name><ScreenId>Browse</ScreenId><Id>Lib</Id></Tab>"
    .. "<Tab><Name>Settings</Name><ScreenId>Account</ScreenId><Id>Set</Id></Tab></Tabs>",
  Browse = "<List>"
    .. item({ title = "Songs", header = "true" })
    .. item({ title = "Rock & Roll", key = "a&b", default = "Play", actions = "Play Pin Love Show" })
    .. item({ title = "Albums", key = "al", default = "Open", link = "true" })
    .. "<item><title><![CDATA[Só <one>]]></title><key>s</key><default>Play</default></item>"
    .. item({ title = '#!"{S} {n}";S="Jazz";n="24"', key = "j", default = "Tune", actions = "Tune Pin" })
    .. "</List>",
  Tune = "<NextScreen>#home</NextScreen>",
  Open = "<NextScreen>Browse</NextScreen>",
  Show = "<NextScreen>Browse</NextScreen>",
  Play = "<NextScreen>#nowplaying</NextScreen>",
  GetAccount = "<status>Signed in</status><password>secret</password>",
}
local silent, sequence = false, nil
local played = {}
function C4:SendToDevice(device, command, params)
  if device == PLAYER then
    played[#played + 1] = command .. " " .. params.ROOM_ID .. " " .. (params[command] or "")
  end
  if device ~= SERVICE then
    return
  end
  requests[#requests + 1], sequence = command .. " " .. params.ARGS, params.SEQ
  if command == "Unlove" or command == "Love" then
    loved = command == "Love" and "true" or "false"
  end
  if command == "Play" then
    variables[1031] = "<mediainfo><deviceid>99</deviceid><medSrcDev>24</medSrcDev><title>Rock &amp; Roll</title>"
      .. "<album>Hits</album><artist/></mediainfo>"
  end
  if not silent then
    event("RESPONSE", "<NAVID>someone</NAVID><SEQ>" .. params.SEQ .. "</SEQ><DATA>" .. encode("<List/>") .. "</DATA>")
    event(
      "RESPONSE",
      "<NAVID>"
        .. params.NAVID
        .. "</NAVID><SEQ>"
        .. params.SEQ
        .. "</SEQ><DATA>"
        .. encode(answers[command] or "")
        .. "</DATA>"
    )
    if command == "GetQueue" or command:match("ove$") then
      queue()
    end
  end
end
local function sent()
  local result = table.concat(requests, "\n")
  requests = {}
  return result
end

local shown = {}
local remote = require("c4.remote").new()
remote.start()
local receive = remote.connectPorts("r1", function(frame)
  shown[#shown + 1] = json:decode(frame:match("^show r1 (.+)\n$"))
end)
local function tell(message)
  shown = {}
  assert(receive("remote r1 " .. json:encode(message) .. "\n"))
  clock.run(400)
  return shown[#shown]
end
local function read(menu)
  local texts = {}
  for _, entry in ipairs(menu.entries) do
    texts[#texts + 1] = entry[2] .. (entry[3] and ">" or "")
  end
  return menu.title .. ": " .. table.concat(texts, "|")
end

tell({ ready = true })
local listen
for _, change in ipairs(shown) do
  listen = change.menu == "LISTEN" and change or listen
end
assert(read(listen) == "Listen: Now Playing>|Tunes>|Radio")
assert(sent() == "", "nothing is asked of a service until it is opened")

-- Tabs, a screen, and the actions of an item. A touch screen's favorites are left out.
looked = 0
local tabs = tell({ open = "music/24" })
assert(looked == 1, "opening a service reads only its own menus, not those of every source")
assert(read(tabs) == "Tunes: Library>|Settings>" and sent() == "GetTabs <args/>")
local library = tell({ open = tabs.entries[1][3] })
assert(read(library) == "Library: Songs|Rock & Roll>|Albums>|Só <one>|Jazz 24>", read(library))
assert(sent() == 'Browse <args><arg name="tab">Lib</arg><arg name="depth">1</arg><arg name="start">0</arg></args>')
assert(read(tell({ menu = library.menu, pick = 1 })) == read(library), "a header does nothing")
sent()
local song = tell({ open = library.entries[2][3] })
assert(read(song) == "Rock & Roll: Play Song|Love|Show Album" and sent() == "")
-- An action can lead to a screen, whose entries work as on any other.
local album = tell({ menu = song.menu, pick = 3 })
assert(read(album) == "Show Album: Songs|Rock & Roll>|Albums>|Só <one>|Jazz 24>", read(album))
assert(read(tell({ open = album.entries[2][3] })) == "Rock & Roll: Play Song|Love|Show Album")
tell({ open = library.menu })
tell({ open = song.menu })
sent()

-- A link asks its driver which screen comes next. Back asks for that screen again, not for the link.
local albums = tell({ open = library.entries[3][3] })
assert(albums.title == "Albums" and albums.menu == library.menu .. "/3")
local browse = '\nBrowse <args><arg name="tab">Lib</arg><arg name="depth">2</arg><arg name="key">al</arg>'
assert(sent() == 'Open <args><arg name="song">al</arg></args>' .. browse .. '<arg name="start">0</arg></args>')
tell({ open = albums.menu })
assert(sent() == browse:sub(2) .. '<arg name="start">0</arg></args>')

-- Playing opens Now Playing, with the actions that apply to it now.
tell({ open = library.menu })
sent()
song = tell({ open = library.entries[2][3] })
local playing = tell({ menu = song.menu, pick = 1 })
assert(playing.menu == "PLAYING" and shown[1].menu == "PLAYING" and shown[1].asked == song.menu)
assert(sent() == 'Play <args><arg name="song">a&amp;b</arg></args>\nGetQueue <args/>')
assert(read(playing) == "Now Playing: Rock & Roll>|Queue>|Love", read(playing))
playing = tell({ menu = "PLAYING", pick = 3 })
assert(read(playing) == "Now Playing: Rock & Roll>|Queue>|Unlove", read(playing))
-- What plays has its album and artist, as far as the service tells them.
local facts = tell({ open = playing.entries[1][3] })
assert(read(facts) == "Rock & Roll: Rock & Roll|Hits", read(facts))
assert(read(tell({ menu = facts.menu, pick = 2 })) == read(facts))
do
  local before = variables[1031]
  variables[1031] = before:gsub("Rock &amp; Roll", "Second Song")
  shown = {}
  queue()
  clock.run(400)
  assert(read(shown[#shown]) == "Second Song: Second Song|Hits", "the page follows what plays")
  variables[1031] = before
end
local waiting = tell({ open = playing.entries[2][3] })
assert(read(waiting) == "Queue: Next|\226\153\171 Later>", read(waiting))
-- After one of a song's actions comes the queue again.
local later = tell({ open = waiting.entries[2][3] })
assert(read(later) == "Later: Remove From Queue|Play Song", read(later))
sent()
assert(tell({ menu = later.menu, pick = 1 }).menu == waiting.menu)
assert(sent() == 'Drop <args><arg name="song">k2</arg></args>')
-- Back to the song that was opened before that.
assert(read(tell({ open = song.menu })) == "Rock & Roll: Play Song|Love|Show Album")
-- What played while it was closed is asked for when it opens again.
tell({ closed = true })
loved = "false"
sent()
playing = tell({ open = "PLAYING" })
assert(sent() == "GetQueue <args/>" and read(playing) == "Now Playing: Rock & Roll>|Queue>|Love", read(playing))

-- An item with one action opens a menu too. The menu closes when the service says it is done.
library = tell({ open = library.menu })
local station = tell({ open = library.entries[5][3] })
assert(read(station) == "Jazz 24: Select Station", read(station))
assert(tell({ menu = station.menu, pick = 1 }).gone)

-- An account's page isn't for a remote.
tabs = tell({ open = "music/24" })
sent()
local account = read(tell({ open = tabs.entries[2][3] }))
assert(account:find("^Unsupported: This screen is not|") and sent() == "", account)

-- An answer that comes after the menu was closed isn't shown.
local function answer(number)
  local asked = "<NAVID>extend" .. C4:GetDeviceID() .. "</NAVID><SEQ>" .. number .. "</SEQ>"
  event("RESPONSE", asked .. "<DATA>" .. encode(answers.GetTabs) .. "</DATA>")
end
silent = true
tell({ open = "music/24" })
tell({ closed = true })
silent = false
answer(sequence)
assert(#shown == 0)
-- Nor one to an earlier question, and the log names what the service didn't answer.
do
  local logged, log = {}, require("lib.logging")
  local info = log.info
  log.info = function(_, text, ...)
    logged[#logged + 1] = text:format(...)
  end
  silent = true
  tell({ open = "music/24" })
  local first = sequence
  tell({ open = "music/24" })
  silent = false
  answer(first)
  assert(#shown == 0 and logged[#logged] == "Tunes had not answered GetTabs when the remote moved on.", logged[#logged])
  answer(sequence)
  assert(#shown == 1 and shown[1].title == "Tunes")
  log.info = info
end

-- While nothing plays Now Playing is the own player's, until music starts.
do
  local before = variables[1031]
  tell({ closed = true })
  variables[1031] = ""
  local function room(id, shuffle, again)
    return ("<room_info><repeat>%d</repeat><roomid>%d</roomid><shuffle>%d</shuffle></room_info>"):format(
      again,
      id,
      shuffle
    )
  end
  local function set(shuffle, again)
    settings = "<room_queue_settings>" .. room(1, 1, 1) .. room(ROOM, shuffle, again) .. "</room_queue_settings>"
    shown = {}
    OnWatchedVariableChanged(PLAYER, 1003, settings)
    clock.run(400)
    return shown[#shown]
  end
  local function marked(menu)
    local texts = {}
    for _, entry in ipairs(menu.entries) do
      texts[#texts + 1] = entry[2] .. (entry[4] and "=" .. entry[4] or "")
    end
    return table.concat(texts, "|")
  end
  local function did()
    local result = table.concat(played, ",")
    played = {}
    return result
  end
  local own = tell({ open = "PLAYING" })
  assert(read(own) == "Now Playing: Queue>|Shuffle|Repeat|Clear" and marked(own) == "Queue|Shuffle|Repeat|Clear")
  assert(marked(tell({ menu = "PLAYING", pick = 2 })) == "Queue|Shuffle|Repeat|Clear" and did() == "SHUFFLE 10 1")
  assert(marked(set(1, 0)) == "Queue|Shuffle=current|Repeat|Clear")
  tell({ menu = "PLAYING", pick = 2 })
  tell({ menu = "PLAYING", pick = 3 })
  assert(did() == "SHUFFLE 10 ,REPEAT 10 1", "with only the room it turns off")
  assert(marked(set(0, 1)) == "Queue|Shuffle|Repeat=current|Clear")
  assert(#tell({ open = own.entries[1][3] }).entries == 0)
  tell({ open = "PLAYING" })
  local cleared = tell({ menu = "PLAYING", pick = 4 })
  assert(did() == "REMOVE_QUEUE 10 " and cleared.open and cleared.menu == "LISTEN" and not cleared.entries)
  assert(set(0, 0) == nil)
  local unregister, stopped = UnregisterVariableListener, 0
  UnregisterVariableListener = function(device, id)
    stopped = stopped + (device == PLAYER and id == 1003 and 1 or 0)
    return unregister(device, id)
  end
  tell({ open = "PLAYING" })
  tell({ closed = true })
  assert(stopped == 1, "its settings are followed only while the menu is open")
  tell({ open = "PLAYING" })
  variables[1031], variables[1000] = before, "24"
  shown = {}
  OnWatchedVariableChanged(ROOM, 1000, "24")
  clock.run(400)
  assert(read(shown[#shown]):find("Now Playing: Rock & Roll>|Queue>", 1, true))
  assert(stopped == 2, "nor while a service plays")
  UnregisterVariableListener = unregister
  -- What another room plays isn't for this one.
  clock.run(400)
  shown = {}
  event("EVENT", "<ROOMS>11</ROOMS><NAME>QueueChanged</NAME><ARGS>" .. encode("<NowPlaying/>") .. "</ARGS>")
  clock.run(400)
  assert(#shown == 0)
  tell({ closed = true })
end

-- Only the services of the room's own menus open.
sent()
assert(tell({ open = "music/25" }).gone and tell({ open = "music/24/9/9" }).gone and sent() == "")
-- Its deeper pages are gone with it. What a source declares is read again when the menus are.
tabs = tell({ open = "music/24" })
declared[SERVICE] = ""
tell({ ready = true })
sent()
assert(tell({ open = tabs.entries[1][3] }).gone and sent() == "")
assert(#clock.errors == 0, clock.errors[1])
