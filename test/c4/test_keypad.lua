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
local events, strokes, down, up = {}, {}
function C4:FireEventByID(id)
  local list = (id == down or id == up) and strokes or events
  list[#list + 1] = id
end

-- Press and release offsets in ms, relative to each first press. Some
-- callbacks arrive together. Hold duration is measured between callbacks.
local recorded = {
  { { 0, 0 }, { 0, 0, 85, 260 }, { 0, 0, 348, 348, 485, 678 }, hold = 2009 },
  { { 0, 85 }, { 0, 0, 111, 275 }, { 0, 0, 139, 300, 661, 661 }, hold = 2403 },
}
local synthetic = { { 0, 40 }, { 0, 40, 120, 160 }, { 0, 40, 120, 160, 240, 280 }, hold = 700 }

local function exercise(layout, target, window)
  local channel = { origin = "local", name = "Entry", watch = keypad.watch(77, layout, window) }
  local client = Client.new()
  local registered, actions = {}, {}
  function C4:SendToProxy(binding, command, p, kind)
    assert(binding == 5001 and kind == "NOTIFY")
    if command == "NEW_KEYPAD_BUTTON" then
      assert(p.BUTTON_ID == #registered * 6 / #layout and p.SLOTS == 6 / #layout)
      registered[#registered + 1] = p.NAME
    else
      assert(command == "KEYPAD_BUTTON_ACTION")
      actions[#actions + 1] = p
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
  assert(#events == 0 and #registered == #layout and #actions == 0)
  local idsByKey = client.publisher.ids
  for button, ids in ipairs(layout) do
    assert(registered[button] == "Button " .. button)
    local prefix = "Button" .. button .. "/"
    down, up = idsByKey[prefix .. "down"], idsByKey[prefix .. "up"]
    assert(down and up and down ~= up)
    local sample = #layout == 2 and recorded[button] or synthetic
    local timer = "Extend.Button.77." .. button
    for count, offsets in ipairs(sample) do
      local start = now
      for i, offset in ipairs(offsets) do
        now = start + offset
        OnDeviceEvent(77, i % 2 == 1 and ids.down or ids.up)
      end
      if ids.taps and not window then
        assert(#events == count - 1)
        OnDeviceEvent(77, (button == 1 and 5000 or 5200) + count)
        assert(#events == count)
      else
        assert(#events == (count == 3 and 3 or count - 1), prefix .. "tap timing")
      end
      now = now + 400
      ShimFireTimers(timer)
      assert(#events == count and events[count] == idsByKey[prefix .. "press_" .. count], prefix .. count)
    end
    OnDeviceEvent(77, ids.down)
    now = now + 600
    ShimFireTimers(timer)
    assert(#events == 4 and events[4] == idsByKey[prefix .. "hold_start"])
    now = now + sample.hold - 600
    OnDeviceEvent(77, ids.up)
    assert(#events == 5 and events[5] == idsByKey[prefix .. "release"])
    assert(#actions == 5)
    for index, code in ipairs({ 2, 3, 4, 1, 0 }) do
      assert(actions[index].BUTTON_ID == (button - 1) * 6 / #layout and actions[index].ACTION == code)
    end
    assert(#strokes == 14)
    for i, event in ipairs(strokes) do
      assert(event == (i % 2 == 1 and down or up))
    end
    events, actions, strokes = {}, {}, {}
  end
  peer.close()
end

-- Compare against the physical links from the standard driver definitions.
for model, links in pairs({ [11] = { 200, 202 }, [31] = { 200, 201, 202 }, [61] = { 200, 201, 202, 203, 204, 205 } }) do
  local file = "control4_keypad_kpz-" .. model .. "-w.c4i"
  local layout = assert(keypad.profiles[file])
  local target = file .. "/1/2"
  assert(#layout == #links)
  for button, link in ipairs(links) do
    local key = layout[button]
    assert(key.link == link and key.down == 2 * (link - 200) + 1 and key.up == key.down + 1)
  end
  exercise(layout, target)
  if model == 11 then
    exercise(layout, target, 400)
  end
end
