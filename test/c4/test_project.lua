-- Exercise both ends of a paired project without any physical devices.
require("c4_shim")
require("lib.utils")
local page = require("lib.ui.page")
local Imports = require("c4.imports")
local Catalog = require("c4.catalog")
local devices, callbacks, frames, emit = {}, {}, {}, {}
local params, reply, other, serial, writes = nil, nil, false, 0, 0
function C4:Hash(_, bytes)
  return string.format("%064x", #bytes)
end
function C4:UUID()
  serial = serial + 1
  return "tag" .. serial
end
function C4:GetDeviceID()
  return 1
end
function C4:GetDevices()
  return devices
end
function C4:GetDevicesByC4iName()
  return { [8] = "Study" }
end
function C4:Base64Encode(s)
  return s
end
function C4:Base64Decode(s)
  return s == "e30=" and JSON:encode(params) or s
end
local pushes = {}
function page.send(command, response)
  if command == "EXTEND_BATCH" then
    pushes[#pushes + 1] = response.batch
    return
  end
  reply = response
end
function GetDeviceProperties()
  return { ["Driver Status"] = "Waiting for connector" }
end
local shown, refreshed = 0, 0
function ShowInRoom(proxy, room)
  assert(proxy == 2 and room == 8)
  shown = shown + 1
end
function RefreshNavs()
  refreshed = refreshed + 1
end
local currentKey
function SendUIRequest(id, command, p)
  if command == "EXTEND_UNUSED" then
    assert(id == 3)
    return "<unused>yes</unused>"
  end
  if command == "EXTEND_SELECTED" then
    assert(id == 2 and p.KEY == currentKey and p.HOST == "1" and p.ORIGIN == "abcd")
    return "<selected>yes</selected>"
  end
  if other == "switch" then
    return devices[id].driverFileName == "Extend.Switch.c4z" and "<assigned>yes</assigned>" or "<assigned>no</assigned>"
  end
  return other and "<assigned>yes</assigned>" or "<assigned>no</assigned>"
end
function C4:AddDevice(file, room, name, cb)
  assert(file == "Extend.Light.c4z" and room == 8 and name == "Desk")
  callbacks[#callbacks + 1] = cb
end
local function install(id)
  devices[id] = { driverFileName = "Extend.Light.c4z", roomName = "Study", roomId = 8, deviceName = "Desk" }
end
local ioAdapter = require("c4.wireless_io")
function C4:SendToDevice(id, command, p)
  local function send(data)
    EC.ExtendWrite({ KEY = currentKey, TAG = p.TAG, DEVICE = id, DATA = data })
  end
  if command == "ExtendAttach" then
    currentKey = p.KEY
    assert((p.KEY == "b" or p.KEY == "d" or ioAdapter.layouts[p.KIND] or p.KIND == "keypad") and p.DIMS == "no")
    send("open " .. p.TAG .. " " .. p.KEY .. "\n")
  elseif command == "ExtendFrame" then
    frames[#frames + 1] = p.DATA
    if p.DATA:match("^writable ") or p.DATA:match("^available ") then
      send("subscribe " .. p.TAG .. " " .. currentKey .. "\n")
    end
  else
    assert(command == "ExtendOffline")
  end
end
local levels = {}
local function channel(key, room, dims)
  return {
    origin = "local",
    labels = { room = room, device = "Lamp" },
    name = "Lamp",
    dims = dims,
    watch = function(fn)
      emit[key] = fn
      return function()
        emit[key] = nil
      end, function()
        return levels[key] or 0
      end
    end,
    command = function()
      writes = writes + 1
      return true
    end,
  }
end
Catalog.profiles.b = { dims = false }
local channels = { b = channel("b", "Office", false), c = channel("c", "Hall", true) }
local function request(p)
  reply, params = nil, p or {}
  params.request = "fixture"
  UIR.EXTEND_PROJECT({})
  if not reply and params.action == "repair" then
    ShimPersistLand()
    ShimFireTimers("Extend.Repair.2")
    ShimFireTimers("Extend.Repair.2")
  end
  return assert(reply)
end
install(1)
local function newServer()
  return Catalog.server(
    function()
      return channels
    end,
    "main",
    function(frame)
      assert(Imports.receive(frame))
    end
  )
end
local server = newServer()
Imports.install()
local function open()
  Imports.open("main", function(frame)
    server.receive(frame)
  end, "peer", "abcd")
end
open()
local metrics = require("c4.performance")
assert(not next(metrics:report().operations))
metrics:setEnabled(true)
local first = request()
assert(metrics:report().operations["commissioning.catalog_matches"].count == 1)
assert(#first.lights == 2 and first.connected == 0 and #callbacks == 0)
assert(first.lights[1].id == "b" and first.lights[1].control and first.lights[2].control)
local add = { action = "add", id = "b", name = "Desk", room = 8, revision = first.revision }
assert(
  request({ action = "add", id = "c", family = "experience", room = 8, name = "Desk", revision = first.revision }).error
)
assert(#callbacks == 0)
-- An original that an Extend Switch already uses can't be added as a light too.
devices[9], other = { driverFileName = "Extend.Switch.c4z", deviceName = "Outlet" }, "switch"
assert(request(add).error and #callbacks == 0)
devices[9], other = nil, false
params = add
params.request = "add"
UIR.EXTEND_PROJECT({})
assert(#callbacks == 1 and request(add).error and #callbacks == 1)
-- A failed add must leave the existing assignment and allow retry.
callbacks[1](0)
assert(reply.error:match("package") and reply.error:match("room"))
assert(request().connected == 0 and #frames == 0)
params = add
UIR.EXTEND_PROJECT({})
assert(#callbacks == 2)
ShimFireTimers("Companions.Selected.2")
assert(reply.error:match("not confirmed"))
assert(request(add).error:match("unfinished add") and #callbacks == 2)
install(2)
callbacks[2](2)
assert(shown == 1 and refreshed == 1)
local additions = metrics:report().operations["commissioning.add"]
assert(additions.count == 2 and additions.outcomes.rejected == 1 and additions.outcomes.timeout == 1)
assert(#request().lights == 1 and request({ showAll = true }).lights[1].destination == "Desk")
assert(request(add).error and #callbacks == 2)
assert(frames[2] == "base tag1 0 0\n")
emit.b("event", "Top/press_2")
assert(frames[#frames] == "event tag1 1 Top/press_2\n")
EC.ExtendWrite({ KEY = "b", DEVICE = "2", TAG = "tag1", DATA = "set tag1 100 0\n" })
assert(writes == 1)
-- Restart each adapter independently. A local change during the outage
-- must arrive as a new baseline, without replaying a tap or a command.
local function restart(side, level)
  local prior = "tag" .. serial
  local retired = emit.b
  Imports.close()
  server.close()
  assert(not emit.b)
  levels.b = level
  if side == "source" then
    server = newServer()
  else
    package.loaded["c4.imports"] = nil
    Imports = require("c4.imports")
    Imports.install()
  end
  frames = {}
  open()
  local current = "tag" .. serial
  assert(current ~= prior and #frames == 3)
  assert(frames[1] == "writable " .. current .. " b\n")
  assert(frames[2] == "base " .. current .. " 0 " .. level .. "\n")
  assert(frames[3]:match("^source " .. current .. " "))
  retired("event", "Top/press_2")
  assert(not Imports.receive("event " .. prior .. " 2 Top/press_2\n"))
  EC.ExtendWrite({ KEY = "b", DEVICE = "2", TAG = prior, DATA = "set " .. prior .. " 100 0\n" })
  assert(writes == 1 and #frames == 3)
  assert(request({ refresh = true }).connected == 1 and request(add).error)
  emit.b("event", "Top/press_2")
  assert(#frames == 4 and frames[4] == "event " .. current .. " 1 Top/press_2\n")
end
restart("source", 100)
restart("destination", 0)
-- A catalog refresh updates Properties without restarting the tap sequence.
channels.b = channel("b", "Kitchen", false)
channels.b.name, channels.b.labels.device = "Pendant", "Pendant"
local moved = request({ refresh = true, showAll = true }).lights[1]
assert(moved.room == "Kitchen" and moved.name == "Pendant")
local tag = "tag" .. serial
local labels = JSON:decode(assert(frames[#frames]:match("^source " .. tag .. " (.+)\n$")))
assert(labels.room == moved.room and labels.device == moved.name)
emit.b("event", "Top/press_2")
assert(frames[#frames] == "event " .. tag .. " 2 Top/press_2\n")
add.id, other = "c", true
assert(request(add).error and #callbacks == 2)
channels.b = nil
assert(request({ refresh = true }).connected == 0 and not emit.b)
assert(request(add).error and #callbacks == 2)
channels.d = channel("d", "Hall", false)
local choices = request({ refresh = true })
assert(#choices.missing == 1 and choices.missing[1].name == "Desk")
local fix = { action = "repair", device = 2, old = "b", id = "d", family = "switch", revision = choices.revision }
assert(request(fix).error)
fix.confirmed = true
assert(request(fix).error) -- Another destination owns this source.
other = false
fix.id = "c"
assert(request(fix).error) -- Cannot change a switch into a dimmer.
fix.id = "d"
channels.b = channel("b", "Office", false)
assert(request(fix).error) -- Original returned before confirmation.
channels.b = nil
fix.revision = request({ refresh = true }).revision
local write = C4.PersistSetValue
function C4:PersistSetValue() end
assert(request(fix).error and currentKey == "b" and not emit.d)
C4.PersistSetValue = write
assert(request(fix).repaired)
assert(not emit.b and emit.d and #callbacks == 2 and writes == 1)
assert(request().connected == 1 and #request().missing == 0)
assert(request(fix).error)
Imports.close()
server.close()
open()
assert(emit.d and request().connected == 1 and writes == 1)
Imports.close()
server.close()

-- Director creates the child, but the Connector restarts without the receipt.
channels.b = channel("b", "Office", false)
open()
add.id, add.revision = "b", request().revision
params = add
UIR.EXTEND_PROJECT({})
assert(#callbacks == 3)
Imports.close()
server.close()
ShimPersistLand()
package.loaded["c4.imports"] = nil
Imports = require("c4.imports")
Imports.install()
server = newServer()
open()
local function unfinished()
  for _, row in ipairs(request().lights) do
    if row.id == "b" then
      return row.recovery
    end
  end
end
assert(unfinished().id == 0 and request(add).error)
install(3)
add.recover = 0
assert(request(add).error and unfinished().id == 3)
add.recover = 3
install(4)
assert(not unfinished().id and request(add).error)
devices[4] = nil
add.name = "Edited"
assert(request(add).error)
add.name = "Desk"
assert(request(add).recovered and #callbacks == 3)
assert(shown == 1 and refreshed == 1)
assert(emit.b and emit.d and not unfinished() and request(add).error)
Imports.close()
server.close()

-- Each module keeps the same catalog identity when its contact is rewired.
function C4:GetVariable(id, variable)
  -- The module itself has no readings yet.
  if id ~= 60 then
    return variable == 1002 and "1" or "0"
  end
end
for file, contact in pairs({ [ioAdapter.extender] = 200, ["cardaccess_wirelessrelay.c4i"] = 202, ["C4-Z2IO.c4z"] = 300 }) do
  local module = file .. "/60"
  local kind = ioAdapter.kinds[file]
  devices[5] = { driverFileName = Catalog.packageFor(kind), deviceName = "Inputs", roomName = "Study" }
  require("lib.persist"):set("ImportedLights/abcd", { [module] = 5 })
  local function bind(id)
    function C4:GetBoundConsumerDevices()
      return { [id] = "Contact" }
    end
    channels = {
      [module] = ioAdapter.channel(file, 60, { room = "Office", device = "Inputs" }, {
        [contact] = { id = id, driver = "contactsingle_contactswitch_c4.c4i" },
      }),
    }
    channels[module].command = nil
  end
  bind(81)
  frames = {}
  open()
  assert(#frames == 1 and frames[1]:match("^base %S+ " .. contact .. " 0 0"))
  bind(91)
  OnDeviceEvent(81, 2)
  assert(#frames == 1, "The previous consumer is no longer bound")
  request({ refresh = true })
  assert(#frames == 2 and frames[2]:match("^base %S+ " .. contact .. " 0 0"))
  OnDeviceEvent(81, 2)
  OnDeviceEvent(91, 1)
  assert(#frames == 3 and frames[3]:match("^live %S+ " .. contact .. " 1 0"))
  Imports.close()
  server.close()
end

-- Browsing an unchanged single relay keeps its subscription and its confirmed state.
do
  local key = "single-relay:relaysingle_gasfireplaceswitch_c4.c4i/70"
  devices[5] = { driverFileName = Catalog.packageFor("experience"), deviceName = "Fireplace", roomName = "Study" }
  require("lib.persist"):set("ImportedLights/abcd", { [key] = 5 })
  local original = channel(key, "Hall", false)
  original.kind, original.shows, original.ports = "single-relay", "C4-FS1-Z", ioAdapter.layouts["single-relay"].ports
  channels, frames = { [key] = original }, {}
  open()
  assert(#frames == 2)
  local row = request({ refresh = true, showAll = true }).lights[1]
  assert(row.fireplace and row.experience and #frames == 2)
  Imports.close()
  server.close()
end

-- A listed keypad delivers its events and accepts nothing but a subscription.
local pad = "control4_keypad_kpz-11-w.c4i/70"
devices[6] = { driverFileName = Catalog.packageFor("keypad"), deviceName = "Entry", roomName = "Study" }
require("lib.persist"):set("ImportedLights/abcd", { [pad] = 6 })
local press
channels = {
  [pad] = {
    origin = "local",
    kind = "keypad",
    name = "Entry",
    labels = { room = "Hall", device = "Entry" },
    watch = function(fn)
      press = fn
      return function()
        press = nil
      end, function()
        return nil
      end
    end,
  },
}
frames = {}
open()
assert(frames[1]:match("^available %S+ " .. pad:gsub("%p", "%%%0") .. "\n$"))
assert(frames[2]:match("^base %S+ 0 %?\n$") and frames[3]:match("^source "))
press("event", "Button2/press_3")
assert(#frames == 4 and frames[4]:match("^event %S+ 1 Button2/press_3\n$"))
local tag = frames[4]:match("^event (%S+)")
local relayed = 0
local receive = server.receive
server.receive = function(frame)
  relayed = relayed + 1
  return receive(frame)
end
for _, frame in ipairs({ "set " .. tag .. " 100 0\n", "stop " .. tag .. "\n", "read " .. tag .. "\n" }) do
  EC.ExtendWrite({ KEY = pad, TAG = tag, DEVICE = 6, DATA = frame })
end
assert(relayed == 0)
local listed = request({ showAll = true })
assert(listed.lights[1].kind == "keypad" and listed.lights[1].destination == "Entry" and not listed.lights[1].control)
channels = {}
local gone = request({ refresh = true })
assert(not press and gone.missing[1].family == "keypad" and gone.missing[1].device == 6)
Imports.close()
server.close()

-- A remote's keys can hold a code, so they are passed on without a log. Its driver sends only screens.
do
  local link, linked, hidden = require("c4.remote_link"), {}, {}
  local normal, secret = C4.SendToDevice, SendSecretToDevice
  function C4:SendToDevice(id, command, p)
    if id == 70 then
      linked[#linked + 1] = { command = command, data = p.DATA, tag = p.TAG }
    elseif command == "ExtendAttach" then
      assert(p.KIND == "remote" and id == 7)
      EC.ExtendWrite({ KEY = p.KEY, TAG = p.TAG, DEVICE = id, DATA = "open " .. p.TAG .. " " .. p.KEY .. "\n" })
    else
      assert(command == "ExtendOffline", command)
    end
  end
  SendSecretToDevice = function(id, command, p)
    assert(id == 7 and command == "ExtendFrame" and p.HOST == "1")
    hidden[#hidden + 1] = p.DATA
  end
  devices[70] = { driverFileName = link.package, deviceName = "Sofa", roomName = "Hall" }
  devices[7] = { driverFileName = Catalog.packageFor("remote"), deviceName = "Sofa", roomName = "Study" }
  channels = link.discover({})
  local key = next(channels)
  require("lib.persist"):set("ImportedLights/abcd", { [key] = 7 })
  open()
  assert(linked[1].command == "ExtendRemoteOpen")
  local tag = linked[1].tag
  EC.ExtendRemoteEvent({ DEVICE = "70", TAG = tag, DATA = '{"key":"NUMBER_1"}' })
  EC.ExtendRemoteEvent({ DEVICE = "70", TAG = "old", DATA = '{"key":"NUMBER_2"}' })
  assert(#hidden == 1 and hidden[1] == "remote " .. tag .. ' {"key":"NUMBER_1"}\n', hidden[1])
  for _, frame in ipairs({ 'show %s {"line":"TV"}\n', "set %s 100 0\n", "do %s UP\n", "show %s {}\nset %s 1\n" }) do
    EC.ExtendWrite({ KEY = key, TAG = tag, DEVICE = 7, DATA = (frame:gsub("%%s", tag)) })
  end
  assert(#linked == 2 and linked[2].command == "ExtendRemoteShow" and linked[2].data == '{"line":"TV"}')
  -- Deleting the device frees the remote at once, and nothing more reaches either side.
  EC.ExtendWrite({ KEY = key, TAG = "old", DEVICE = 7, DATA = "close old\n" })
  assert(#linked == 2)
  EC.ExtendWrite({ KEY = key, TAG = tag, DEVICE = 7, DATA = "close " .. tag .. "\n" })
  assert(#linked == 3 and linked[3].command == "ExtendRemoteClose" and linked[3].tag == tag)
  EC.ExtendRemoteEvent({ DEVICE = "70", TAG = tag, DATA = '{"key":"NUMBER_1"}' })
  EC.ExtendWrite({ KEY = key, TAG = tag, DEVICE = 7, DATA = "show " .. tag .. " {}\n" })
  assert(#hidden == 1 and #linked == 3)
  -- The next device for the same remote opens it again.
  EC.ExtendReady({ KEY = key, DEVICE = "7" })
  assert(linked[4].command == "ExtendRemoteOpen" and linked[4].tag ~= tag)
  channels = {}
  assert(request({ refresh = true }).missing[1].family == "remote")
  Imports.close()
  server.close()
  assert(linked[#linked].command == "ExtendRemoteClose")
  devices[7], devices[70] = nil, nil
  C4.SendToDevice, SendSecretToDevice = normal, secret
end

-- What a migration asks of the project it runs in.
local Migration = require("c4.migration")
local create, host = Migration.new, nil
Migration.new = function(given)
  host = given
  return create(given)
end
channels = { d = channel("d", "Study", false), c = channel("c", "Hall", true) }
require("lib.persist"):set("ImportedLights/abcd", { d = 2 })
other, server = false, newServer()
open()
local revision = request({ refresh = true }).revision
assert(not request({ action = "migration" }).error and host.current())
GetDeviceProperties = function()
  return { ["Driver Status"] = require("c4.keypad_client").eventStatus }
end
assert(host.assigned("d") == 2 and host.online(2, "d"))
-- Replacing again retries an add that Director never confirmed.
local sent, result = #callbacks, nil
local function retry()
  result = nil
  host.add({ id = "c", name = "Desk", room = 8, revision = revision }, function(value)
    result = value
  end)
end
retry()
ShimFireTimers("Companions.Selected." .. #callbacks)
assert(#callbacks == sent + 1 and result.error:match("not confirmed"))
retry()
assert(#callbacks == sent + 2 and not result, "the retry is sent")
-- A confirmed list runs in the driver, whatever happens to the page.
assert(request({ action = "start", kind = "add", items = {}, confirmed = true }).error)
local item = { id = "c", name = "Desk", label = "Hall Desk", room = 8, revision = "old", family = "dimmer" }
assert(request({ action = "start", kind = "add", items = { item }, confirmed = true }).error)
item.revision = revision
assert(request({ action = "start", kind = "add", items = { item } }).error)
callbacks[#callbacks](0)
sent = #callbacks
assert(request({ action = "start", kind = "add", items = { item }, confirmed = true }).batch.running)
assert(request({ action = "add", id = "c" }).error:find("being set up"))
ShimFireTimers("Extend.Batch")
assert(#callbacks == sent + 1)
-- A page that opens now finds it, and a finished list waits until it is dismissed.
assert(request().batch.items[1].name == "Hall Desk" and request({ refresh = true }).batch.running)
callbacks[#callbacks](0)
local ended = request({ action = "batch" }).batch
assert(not ended.running and ended.items[1].problem:find("could not add") and ended.done == 0 and ended.failed == 1)
assert(request({ action = "dismiss" }).dismissed and not request().batch)
-- The page can say how long a list takes. The navigators are refreshed once, when it ends.
local usual = request().seconds
assert(usual.add > 0 and usual.replace > usual.add)
local before, showing = refreshed, ShowInRoom
ShowInRoom = function() end
assert(request({ action = "start", kind = "add", items = { item }, confirmed = true }).batch.left == usual.add)
ShimFireTimers("Extend.Batch")
callbacks[#callbacks](4)
assert(request({ action = "batch" }).batch.running and refreshed == before)
ShimFireTimers("tag" .. serial)
assert(request({ action = "batch" }).batch.done == 1 and refreshed == before + 1)
assert(pushes[#pushes].done == 1 and not pushes[#pushes].running, "the page is told without asking")
ShowInRoom = showing
assert(request({ action = "dismiss" }).dismissed)
assert(request({ action = "start", kind = "other", items = { item }, confirmed = true }).error)
-- A new connection ends the earlier migration.
Imports.close()
assert(not host.current() and not host.online(2, "d"))
open()
assert(not host.current())
Imports.close()
server.close()
