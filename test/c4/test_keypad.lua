require("c4_shim")
require("lib.utils")
local keypad = require("c4.keypad")
local now = 0
function C4:GetTickCount()
  return now
end

local Exports = require("extend.exports")
local Link = require("c4.light_link")
local Server = require("c4.light_server")
local Client = require("c4.keypad_client")
function C4:FireEventByID()
  error("the proxy owns every keypad event")
end

-- Press and release offsets in ms, relative to each first press. Some
-- callbacks arrive together. Hold duration is measured between callbacks.
local recorded = {
  { { 0, 0 }, { 0, 0, 85, 260 }, { 0, 0, 348, 348, 485, 678 }, hold = 2009 },
  { { 0, 85 }, { 0, 0, 111, 275 }, { 0, 0, 139, 300, 661, 661 }, hold = 2403 },
}
local synthetic = { { 0, 40 }, { 0, 40, 120, 160 }, { 0, 40, 120, 160, 240, 280 }, hold = 700 }

local function exercise(layout, target)
  local channel = { origin = "local", name = "Entry", watch = keypad.watch(77, layout) }
  local client = Client.new()
  local registered, taps, strokes, links, bindings = {}, {}, {}, {}, {}
  function C4:AddDynamicBinding(id, kind, provider, name, class)
    assert(kind == "CONTROL" and provider == false and class == "BUTTON_LINK")
    bindings[#bindings + 1] = id .. name
  end
  function C4:SendToProxy(binding, command, p, kind)
    if binding < 1000 then
      assert(kind == "COMMAND")
      links[#links + 1] = binding .. command
      return
    end
    assert(binding == 5001 and kind == "NOTIFY")
    if command == "NEW_KEYPAD_BUTTON" then
      assert(p.BUTTON_ID == #registered * 6 / #layout and p.SLOTS == 6 / #layout)
      registered[#registered + 1] = p.NAME
    elseif command == "CLICK_COUNT" then
      assert(p.ACTION == nil)
      taps[#taps + 1] = p
    else
      assert(command == "KEYPAD_BUTTON_ACTION" and p.ACTION < 2)
      strokes[#strokes + 1] = p
    end
  end
  assert(not client:accepts("unknown/1/2"))
  assert(client:configure(target))
  local peer
  local receive = Link.receiver("test", client, target, function(frame)
    assert(peer.receive(frame))
  end)
  peer = Server.open(Exports.new({ [target] = channel }), { [target] = true }, "test", function(frame)
    assert(receive(frame))
    if frame:match("^event ") then
      assert(not receive(frame))
    end
  end)
  peer.offer()
  assert(#registered == #layout and #taps == 0 and #strokes == 0)
  for button, ids in ipairs(layout) do
    assert(registered[button] == "Button " .. button)
    local link = ids.link
    assert(bindings[button] == link .. "Button " .. button .. " Link")
    local prefix = "Button" .. button .. "/"
    local sample = #layout == 2 and recorded[button] or synthetic
    local timer = "Extend.Button.77." .. button
    for count, offsets in ipairs(sample) do
      local start = now
      for i, offset in ipairs(offsets) do
        now = start + offset
        OnDeviceEvent(77, i % 2 == 1 and ids.down or ids.up)
      end
      assert(#taps == count - 1)
      OnDeviceEvent(77, ids.taps[count])
      now = now + 400
      ShimFireTimers(timer)
      assert(#taps == count and taps[count].COUNT == count, prefix .. count)
    end
    OnDeviceEvent(77, ids.down)
    now = now + 290
    ShimFireTimers(timer)
    assert(#taps == 3)
    now = now + sample.hold - 290
    OnDeviceEvent(77, ids.up)
    assert(#taps == 3 and #strokes == 14)
    for i, stroke in ipairs(strokes) do
      assert(stroke.ACTION == i % 2)
    end
    for _, list in ipairs({ taps, strokes }) do
      for _, action in ipairs(list) do
        assert(action.BUTTON_ID == (button - 1) * 6 / #layout)
      end
    end
    -- Six short presses click. The hold ends in a release instead.
    assert(#links == 14)
    for i, command in ipairs(links) do
      assert(command == link .. (i == 14 and "DO_RELEASE" or i % 2 == 1 and "DO_PUSH" or "DO_CLICK"), command)
    end
    taps, strokes, links = {}, {}, {}
    -- Physical presses of 255 ms clicked and 320 ms ramped a linked dimmer.
    for duration, result in pairs({ [255] = "DO_CLICK", [320] = "DO_RELEASE" }) do
      OnDeviceEvent(77, ids.down)
      now = now + duration
      OnDeviceEvent(77, ids.up)
      assert(links[#links] == link .. result, duration .. links[#links])
      now = now + 2000
      ShimFireTimers(timer)
      assert(#taps == 0, "a tap needs the original's own event")
    end
    taps, strokes, links = {}, {}, {}
  end
  assert(#bindings == #layout)
  -- Losing the source ends a press once. Its late release then does nothing.
  client:buttonAction("Button1/down")
  client:disconnect()
  client:disconnect()
  client:link("Button1/up")
  assert(table.concat(links, ",") == "200DO_PUSH,200DO_RELEASE", table.concat(links, ","))
  peer.close()
end

-- Triple tap IDs saved in the native Programming editor, by button link.
local triples = { [200] = 5003, [201] = 5103, [202] = 5203, [203] = 5303, [204] = 5403, [205] = 5503 }

-- Compare against the physical links from the standard driver definitions.
for model, links in pairs({ [11] = { 200, 202 }, [31] = { 200, 201, 202 }, [61] = { 200, 201, 202, 203, 204, 205 } }) do
  local file = "control4_keypad_kpz-" .. model .. "-w.c4i"
  local layout = assert(keypad.profiles[file])
  local target = file .. "/1/2"
  assert(#layout == #links)
  for button, link in ipairs(links) do
    local key = layout[button]
    assert(key.link == link and key.down == 2 * (link - 200) + 1 and key.up == key.down + 1)
    local triple = triples[link]
    assert(#key.taps == 3 and key.taps[3] == triple and key.taps[2] == triple - 1 and key.taps[1] == triple - 2)
  end
  exercise(layout, target)
end

-- All three models are listed, without any way to press them.
local query
function C4:GetDevices(p)
  query = p.C4iNames
  return {
    ["70"] = { driverFileName = "control4_keypad_kpz-11-w.c4i", deviceName = "Entry", roomName = "Hall" },
    ["71"] = { driverFileName = "control4_keypad_kpz-61-w.c4i", deviceName = "Six", roomName = "Hall" },
    ["72"] = { driverFileName = "control4_keypad_kpz-31-w.c4i", deviceName = "Three", roomName = "Hall" },
    ["73"] = { driverFileName = "control4_keypad_other.c4i", deviceName = "Other", roomName = "Hall" },
  }
end
C4.GetRoomID = nil
local channels = keypad.discover({ existing = true })
local entry = channels["control4_keypad_kpz-11-w.c4i/70"]
local listed = 0
for _ in pairs(channels) do
  listed = listed + 1
end
assert(listed == 4 and channels.existing)
for _, model in ipairs({ "11", "31", "61" }) do
  assert(query:find("control4_keypad_kpz-" .. model .. "-w.c4i", 1, true), query)
end
local Peer = require("c4.peer")
assert(Peer.keypads({ protocol = Peer.protocol }))
assert(not Peer.keypads(nil) and not Peer.keypads({}) and not Peer.keypads({ protocol = 1 }))
assert(entry.kind == "keypad" and entry.origin == "local" and not entry.command and not entry.dims)
assert(entry.labels.room == "Hall" and entry.labels.device == "Entry")
local seen = {}
local stop, read = entry.watch(function(_, name)
  seen[#seen + 1] = name
end)
assert(read() == nil)
OnDeviceEvent(70, 5)
OnDeviceEvent(70, 6)
OnDeviceEvent(70, 5201)
stop()
OnDeviceEvent(70, 5202)
assert(table.concat(seen, ",") == "Button2/down,Button2/up,Button2/press_1", table.concat(seen, ","))
-- The same event is the third button on the larger models. The three-button
-- model declares events for buttons that it does not have.
for key, expected in pairs({
  ["control4_keypad_kpz-31-w.c4i/72"] = "Button2/press_2,Button3/press_1",
  ["control4_keypad_kpz-61-w.c4i/71"] = "Button2/press_2,Button3/press_1,Button6/press_3",
}) do
  local id = tonumber(key:match("%d+$"))
  local larger = channels[key]
  assert(larger.kind == "keypad" and not larger.command and larger.indicate)
  seen = {}
  local halt = larger.watch(function(_, name)
    seen[#seen + 1] = name
  end)
  for _, event in ipairs({ 5102, 5201, 5503 }) do
    OnDeviceEvent(id, event)
  end
  halt()
  assert(table.concat(seen, ",") == expected, key .. table.concat(seen, ","))
end

-- A light linked in the new project sets the original's button light, from the
-- link through both Connectors. The bottom button is the driver's number 2.
local target = "control4_keypad_kpz-11-w.c4i/70"
local function saved(number)
  return "<ButtonInfo><ButtonNum>"
    .. number
    .. "</ButtonNum><LedOnColor>000058</LedOnColor><LedOffColor>000000</LedOffColor><LedCurColor>000058</LedCurColor>"
    .. "<CurState>True</CurState><FollowBoundColor>True</FollowBoundColor></ButtonInfo>"
end
function C4:GetProjectItems()
  local state = "<ButtonSaveData><ButtonsInfo>" .. saved(0) .. saved(2) .. "</ButtonsInfo></ButtonSaveData>"
  return "<item><id>70</id><state>" .. XMLEncode(state) .. "</state></item>"
end
local changes = {}
function C4:SendToDevice(id, command, p)
  changes[#changes + 1] = id .. "/" .. p.BUTTON_ID .. command:gsub("^SET", "") .. "=" .. (p.COLOR or p.FOLLOW)
end
function C4:AddDynamicBinding() end
function C4:SendToProxy() end
function C4:GetBoundProviderDevice()
  return 0
end
local function expect(text)
  local got = table.concat(changes, ", ")
  assert(got == text, got)
  changes = {}
end
local function pair(controls)
  local client, peer = Client.new(), nil
  local receive = Link.receiver("test", client, target, function(frame)
    peer.receive(frame)
  end)
  peer = Server.open(Exports.new(keypad.discover({})), { [target] = true }, "test", function(frame)
    assert(receive(frame))
  end, controls and { [target] = true } or nil)
  peer.offer()
  return client, peer
end

-- An earlier Connector does not offer the lights, so nothing is asked of it.
local earlier, link = pair(false)
OBC[202](202, "BUTTON_LINK", true)
RFP[202](202, "MATCH_LED_STATE", { STATE = "1" })
assert(not earlier.write)
link.close()

Properties["Button 2 Follow Bound Color"], Properties["Button 2 On Color"] = "Yes", "0,255,0"
local client
client, link = pair(true)
expect("")
OBC[202](202, "BUTTON_LINK", true)
RFP[202](202, "BUTTON_COLORS", { ON_COLOR = "ff0000", OFF_COLOR = "110000" })
expect("")
RFP[202](202, "MATCH_LED_STATE", { STATE = true })
expect("70/2_FOLLOW_BOUND_COLOR=False, 70/2_LED_ON=ff0000, 70/2_LED_OFF=ff0000")
RFP[202](202, "MATCH_LED_STATE", { STATE = false })
expect("70/2_LED_ON=110000, 70/2_LED_OFF=110000")

-- The installer picks a color in place of the light's.
Properties["Button 2 Follow Bound Color"] = "No"
OPC.Button_2_Follow_Bound_Color("No")
expect("70/2_LED_ON=000000, 70/2_LED_OFF=000000")
Properties["Button 2 Follow Bound Color"] = "Yes"

-- Removing the link, or the copy, gives the button its own light back.
local original = "70/2_LED_ON=000058, 70/2_LED_OFF=000000, 70/2_FOLLOW_BOUND_COLOR=True"
OBC[202](202, "BUTTON_LINK", false)
expect(original)
OBC[202](202, "BUTTON_LINK", true)
RFP[202](202, "MATCH_LED_STATE", { STATE = true })
changes = {}
client:returnLights()
expect(original)
client:disconnect()
RFP[202](202, "MATCH_LED_STATE", { STATE = false })
expect("")
link.close()

-- A lost connection keeps the light for a while, then gives it back.
client, link = pair(true)
OBC[202](202, "BUTTON_LINK", true)
RFP[202](202, "MATCH_LED_STATE", { STATE = true })
changes = {}
client:disconnect()
link.close()
expect("")
ShimFireTimers("Extend.KeypadLights.70")
expect(original)

-- Only a listed button and a complete setting are accepted.
client, link = pair(true)
for _, bad in ipairs({ "3 ff0000 000000 1", "2 ff0000 000000 2", "2 ff0000", "2 off", "0 original" }) do
  assert(not link.receive("light test " .. bad .. "\n"), bad)
end
assert(not link.receive("light other 2 original\n"))
expect("")
link.close()
