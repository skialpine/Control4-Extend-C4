-- The Config menu of an SR-260 remote. The remote keeps these settings itself, so they are read from it and written
-- to it, and the other project has no part in them. An SR-250 has a Config page of its own.
local Config = {}

-- The current value is asked for by a setting's message, and set by the same message with a value.
local COLORS = {
  { "Purple", { { "66", "Royal Purple" }, { "8b", "Blue Violet" }, { "d3", "Wisteria" } } },
  {
    "Orange",
    { { "fc", "Classic Amber" }, { "8c", "Raw Sienna" }, { "f0", "Orange" }, { "f9", "Atomic Tangerine" } },
  },
  { "Blue", { { "02", "Cerulean" }, { "03", "Blue" }, { "7b", "Sky Blue" } } },
  { "Green", { { "10", "Fern" }, { "1c", "Screamin Green" }, { "9e", "Sea Green" } } },
  { "Red", { { "80", "Brick Red" }, { "e0", "Red" }, { "ed", "Wild Watermelon" } } },
  { "Grey", { { "6d", "Shadow" }, { "92", "Manatee" }, { "bb", "White" } } },
}
local SETTINGS = {
  -- The remote shows a bar for these two, and says when it is closed.
  { "Display Brightness", bar = "00" },
  { "Keypad Brightness", bar = "01" },
  {
    "Motion Detect",
    message = "c4.zr.wom",
    values = { { "00", "Off" }, { "03", "Low" }, { "02", "Medium" }, { "01", "High" } },
  },
  { "Light Sensor", message = "c4.zr.ls", values = { { "01", "On" }, { "00", "Off" } } },
  { "Text Color", message = "c4.zr.tc", groups = COLORS },
  { "Battery Level" },
  { "Recharge Station", message = "c4.zr.bt", values = { { "00", "No" }, { "01", "Yes" } } },
  -- The remote starts again after this. It stays joined and keeps its room.
  { "Factory Defaults", reset = "c4.zr.frs", values = { { false, "Cancel" }, { true, "Ok" } } },
}
local BATTERY = "c4.zr.bl"

--- @return boolean owns Whether a page is one of these: CONFIG, CONFIG/<setting> or CONFIG/<setting>/<group>.
function Config.owns(name)
  return name:match("^CONFIG") ~= nil
end

local function parts(name)
  local setting, group = name:match("^CONFIG/(%d+)/?(%d*)$")
  setting = SETTINGS[tonumber(setting)]
  return setting, setting and setting.groups and setting.groups[tonumber(group)]
end

--- Builds a page, and gives it to done(title, entries) once the remote has told the current value.
function Config.page(messages, name, done)
  local setting, group = parts(name)
  local entries = {}
  if not setting then
    for index, each in ipairs(SETTINGS) do
      entries[index] = { index, each[1], (each.values or each.groups) and "CONFIG/" .. index or nil, "opens" }
    end
    return done("Config", entries)
  elseif setting.groups and not group then
    for index, each in ipairs(setting.groups) do
      entries[index] = { index, each[1], name .. "/" .. index }
    end
    return done(setting[1], entries)
  elseif setting.reset then
    for index, value in ipairs(setting.values) do
      entries[index] = { index, value[2] }
    end
    return done(setting[1], entries)
  end
  messages.send("g", setting.message, "setting", function(current)
    for index, value in ipairs(group and group[2] or setting.values) do
      entries[index] = { value[1], value[2], nil, value[1] == current and "current" or nil }
    end
    done(group and group[1] or setting[1], entries)
  end)
end

--- Does what an entry says that opens no page.
--- @param again fun() Shows the page with the value that the remote has now.
--- @param open fun(): boolean Whether the page is still on the screen.
--- @param back fun() Shows the page above.
function Config.act(messages, name, pick, again, open, back)
  local setting = parts(name)
  if setting and setting.reset then
    if setting.values[pick][1] then
      messages.send("i", setting.reset, "value")
    end
    return back()
  elseif setting then
    -- A reading that still waits would go out before this choice, and mark the one before.
    messages.withdraw("setting")
    messages.send("s", setting.message .. " " .. pick, "value")
    return again()
  end
  setting = SETTINGS[pick]
  if setting.bar then
    return messages.send("i", ('c4.ln.slc 04 %s "%s"'):format(setting.bar, setting[1]), "list")
  end
  messages.send("g", BATTERY, "setting", function(level)
    if level and open() then
      messages.send("i", ('c4.ln.sc 64 00 64 %s "%s"'):format(level, setting[1]), "list")
    end
  end)
end

--- Asks for the battery's charge. The answer looks like the message that the remote sends of its own accord.
function Config.battery(messages)
  messages.send("g", BATTERY, "battery")
end

return Config
