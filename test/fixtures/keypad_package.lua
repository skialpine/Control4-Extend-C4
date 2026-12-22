require("c4_shim")
local count = tonumber(arg[2])
local target = "control4_keypad_kpz-" .. (count == 2 and 11 or count * 10 + 1) .. "-w.c4i/1/2"
local fixtures = require("c4_fixtures")
local xml = io.read("*a")
assert(xml:find("<model>Extend Keypad</model>", 1, true))
fixtures.answerConfig(xml)
fixtures.seedProperties(xml)
function C4:Base64Decode(x)
  return x
end
function C4:Base64Encode(x)
  return x
end
dofile(arg[1])
function SendUIRequest()
  return "<owned>yes</owned>"
end
function UpdateProperty(k, v)
  Properties[k] = v
end
local names = {}
function C4:FireEventByID(id)
  names[#names + 1] = ShimEvents()[id].name
end
local send = C4.SendToProxy
function C4:SendToProxy(binding, command, p, ...)
  if command == "KEYPAD_BUTTON_ACTION" then
    names[#names + 1] = p.BUTTON_ID .. ":" .. p.ACTION
  elseif command == "CLICK_COUNT" then
    names[#names + 1] = p.BUTTON_ID .. ":x" .. p.COUNT
  end
  return send(self, binding, command, p, ...)
end
OnDriverInit()
OnDriverLateInit()
assert(Properties["Driver Status"] == "Unassigned keypad. Preview only.", tostring(Properties["Driver Status"]))
local a = { HOST = "14", KEY = target, TAG = "stream", ORIGIN = "project", KIND = "keypad" }
EC.ExtendAttach(a)
local function frame(data)
  a.DATA = data .. "\n"
  EC.ExtendFrame(a)
end
frame("available stream " .. target)
frame("base stream 0 ?")
frame('source stream {"room":"Study","device":"Entry"}')
frame("event stream 1 Button2/down")
frame("event stream 2 Button2/up")
frame("event stream 3 Button2/press_2")
frame("event stream 3 Button2/press_2")
frame("event stream 4 Button2/hold_start")
local slot = 6 / count
local expected = ("%d:1,%d:0,%d:x2"):format(slot, slot, slot)
assert(table.concat(names, ",") == expected, table.concat(names, ","))
assert(Properties["Driver Status"] == "Receiving keypad events")
EC.ExtendOffline(a)
frame("event stream 5 Button2/press_3")
assert(#names == 3 and Properties["Source Room"] == "Study" and Properties["Source Device"] == "Entry")
local n = 0
for _, e in pairs(ShimEvents()) do
  n = n + 1
end
assert(n == 0, n)
print(count, n, Properties["Driver Status"])
OnDriverDestroyed()
