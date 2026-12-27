local Legacy = require("c4.legacy")
local LIGHT, KEYPAD = "chowmain_link_light.c4z", "chowmain_link_keypad.c4z"
local rows = {
  { "light_ip_control4_ldz-102-w.c4i/30/31", "Den", "Lamp", true, true },
  { "light_ip_control4_ldz-5s1-w.c4i/40/41", "Den", "Fan", false, true },
  { "outlet_dimmable_light.c4i/50/51", "Den", "Outlet", true, true },
  -- A keypad's own ID can never stand in for a light's.
  { "control4_keypad_kpz-11-w.c4i/60", "Den", "Keypad", false, false, "keypad" },
}
local properties, devices = {}, {}
local function add(id, file, source, chosen, proxies)
  properties[id] = { ["Device ID"] = source, ["Device ID Selected"] = chosen }
  devices[tostring(id)] = {
    driverFileName = file,
    deviceName = "Copy " .. id,
    roomName = "Hall",
    roomId = 9,
    proxies = proxies or { [tostring(id + 1)] = { driverFileName = "light_v2.c4i" } },
  }
end
add(100, LIGHT, "31", "[31] Lamp")
add(110, LIGHT, "41", "")
add(120, LIGHT, "51", "[51] Old outlet")
add(130, LIGHT, "99", "[99] Gone")
add(140, LIGHT, "", "")
add(150, LIGHT, "60", "[60] Keypad")
add(160, LIGHT, "31", "[31] Lamp", {})
add(170, KEYPAD, "1950", "[1950] Keypad", {})
add(180, KEYPAD, "", "", {})
function C4:GetDevices(p)
  assert(p.C4iNames:find(LIGHT, 1, true) and p.C4iNames:find(KEYPAD, 1, true))
  assert(p.C4iNames:find("chowmain_link_fan_7.c4z", 1, true) and p.C4iNames:find("chowmain_link_blind.c4z", 1, true))
  return devices
end
function GetDeviceProperties(id)
  return assert(properties[id])
end
-- The proxy carries the name that rooms and Programming show.
function C4:GetDeviceDisplayName(id)
  return id == 101 and "Shown 101" or nil
end
local function issues()
  local parts = {}
  for _, row in ipairs(Legacy.review(rows)) do
    parts[#parts + 1] = row.device .. " " .. (row.issue or "ready")
  end
  return table.concat(parts, ", ")
end
devices["160"] = nil
assert(
  issues()
    == "100 ready, 110 ready, 120 renamed, 130 unlisted, 140 unselected, 150 unlisted, 170 keypad, 180 unselected",
  issues()
)
local first = Legacy.review(rows)[1]
assert(first.id == rows[1][1] and first.proxy == 101 and first.original == "Lamp" and first.dims == true)
assert(first.name == "Shown 101" and first.roomId == 9)

-- Two copies of one original can't both be replaced by its single Extend device.
devices = {}
add(100, LIGHT, "31", "[31] Lamp")
add(190, LIGHT, "31", "[31] Lamp")
add(200, LIGHT, "41", "[41] Fan", {})
assert(issues() == "100 duplicate, 190 duplicate, 200 unknown", issues())
-- Even when the original was renamed since.
add(100, LIGHT, "31", "[31] Before")
add(190, LIGHT, "31", "[31] Before")
assert(issues() == "100 duplicate, 190 duplicate, 200 unknown", issues())
-- Blinds, fans and color lights are matched by ID within their own kind.
devices = {}
rows[#rows + 1] = { "blind:shade.c4z/70/71", "Den", "Shade", false, false, "blind" }
rows[#rows + 1] = { "fan-3:fan.c4z/80/81", "Den", "Ceiling", false, false, "fan-3" }
rows[#rows + 1] = { "color:strip.c4z/90/91", "Den", "Strip", true, true, "color", "1 2000 6500 65535" }
local function proxied(id, file)
  return { [tostring(id + 1)] = { driverFileName = file } }
end
add(210, "chowmain_link_blind.c4z", "71", "[71] Shade", proxied(210, "blind.c4i"))
add(220, "chowmain_link_fan_3.c4z", "81", "[81] Ceiling", proxied(220, "fan.c4i"))
add(230, LIGHT, "91", "[91] Strip")
add(240, "chowmain_link_blind.c4z", "81", "[81] Ceiling", proxied(240, "blind.c4i"))
add(250, "chowmain_link_fan_3.c4z", "", "", proxied(250, "light_v2.c4i"))
assert(issues() == "210 ready, 220 ready, 230 ready, 240 unlisted, 250 unselected", issues())
assert(Legacy.review(rows)[1].family == "blind" and Legacy.review(rows)[2].kind == "fan-3" and Legacy.count() == 5)
-- So are sensors, relays and lights of other brands. An inverted relay isn't replaced.
devices = {}
rows[#rows + 1] = { "sensor:contactsingle_door.c4i/95", "Den", "Door", false, false, "sensor" }
rows[#rows + 1] = { "single-relay:relaysingle_gate.c4i/96", "Den", "Gate", false, true, "single-relay" }
rows[#rows + 1] = { "dimmer:other.c4z/97/98", "Den", "Sconce", true, true }
add(260, "chowmain_link_sensor.c4z", "95", "[95] Door", {})
add(270, "chowmain_link_relay.c4z", "96", "[96] Gate", {})
add(280, "chowmain_link_relay.c4z", "95", "[95] Door", {})
add(290, LIGHT, "98", "[98] Sconce")
assert(issues() == "260 ready, 270 ready, 280 unlisted, 290 ready", issues())
properties[270]["Invert Relay Input"] = "Invert"
assert(issues() == "260 ready, 270 inverted, 280 unlisted, 290 ready", issues())
devices = {}
add(100, LIGHT, "31", "[31] Before")
add(190, LIGHT, "31", "[31] Before")
add(200, LIGHT, "41", "[41] Fan", {})

-- An unreadable device is never matched, nor said to copy nothing.
GetDeviceProperties = function()
  error("busy")
end
assert(issues() == "100 unreadable, 190 unreadable, 200 unreadable", issues())
