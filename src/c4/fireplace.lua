-- The FS1 has one relay proxy. Its physical driver owns the four LED settings.
local log = require("lib.logging")
local values = require("lib.values")
local constants = require("constants")
local Lights = require("extend.link_lights")
local M = { model = "C4-FS1-Z" }
local slots = {}
for _, side in ipairs({ "Top", "Bottom" }) do
  for _, state in ipairs({ "On", "Off" }) do
    slots[#slots + 1] = {
      name = side .. " LED " .. state .. " Color",
      variable = side:upper() .. "_BUTTON_" .. state:upper() .. "_COLOR",
      command = "SET_" .. side:upper() .. "_LED_" .. state:upper(),
    }
  end
end

function M.owner(device)
  if device.driverFileName ~= "relaysingle_gasfireplaceswitch_c4.c4i" then
    return
  end
  for id, driver in pairs(device.protocol or {}) do
    if driver.driverFileName == "fireplace_control4.c4i" then
      return tonumber(id)
    end
  end
end

local function color(value)
  return type(value) == "string" and value:match("^#?(%x%x%x%x%x%x)$")
end

-- Only a local variable that the original reports can be programmed by its copy.
function M.source(device, tag, write)
  local active = {}
  local function watch(index, id, current)
    local last
    local function publish(_, _, rgb)
      if color(rgb) and last ~= rgb then
        last = rgb
        log:trace("Relay %s FS1 reports %s=%s", tag:sub(1, 8), slots[index].name, rgb)
        write(("led %s %d %s\n"):format(tag, index, color(rgb)))
      end
    end
    active[index] = id
    RegisterVariableListener(device, id, publish)
    publish(nil, nil, current)
  end
  for id, variable in pairs(C4:GetDeviceVariables(device) or {}) do
    for index, slot in ipairs(slots) do
      if variable.name == slot.variable then
        watch(index, tonumber(id), variable.value)
      end
    end
  end
  local function receive(frame)
    local stream, index, rgb = frame:match("^led (%S+) ([1-4]) (%x%x%x%x%x%x)\n$")
    index = tonumber(index)
    if stream ~= tag or not active[index] then
      return false
    end
    log:trace("Relay %s FS1 sending %s=%s", tag:sub(1, 8), slots[index].command, rgb)
    C4:SendToDevice(device, slots[index].command, { RGB = rgb })
    return true
  end
  local function stop()
    for _, id in pairs(active) do
      UnregisterVariableListener(device, id)
    end
    active = {}
  end
  return receive, stop
end

local function selector(rgb)
  return ("%d,%d,%d"):format(tonumber(rgb:sub(1, 2), 16), tonumber(rgb:sub(3, 4), 16), tonumber(rgb:sub(5, 6), 16))
end

function M.hide()
  for _, slot in ipairs(slots) do
    C4:SetPropertyAttribs(slot.name, constants.HIDE_PROPERTY)
    OPC[slot.name:gsub(" ", "_")] = nil
    if values:getValue(slot.name) then
      values:setCallback(slot.name, function() end)
    end
  end
end

function M.client(tag, write)
  return function(frame)
    local stream, index, rgb = frame:match("^led (%S+) ([1-4]) (%x%x%x%x%x%x)\n$")
    if stream ~= tag then
      return false
    end
    local name = slots[tonumber(index)].name
    local confirmed = selector(rgb)
    local function show()
      values:update(name, rgb, "STRING", nil, nil, { property = false })
      UpdateProperty(name, confirmed)
    end
    local function change(requested)
      if requested and requested:lower() == rgb:lower() then
        return
      end
      if requested then
        log:trace("Relay %s requesting %s=%s", tag:sub(1, 8), name, requested)
        write(("led %s %s %s\n"):format(tag, index, requested))
      end
      show()
    end
    values:setCallback(name, function(value)
      change(color(value))
    end)
    OPC[name:gsub(" ", "_")] = function(value)
      change(Lights.color(value))
    end
    show()
    C4:SetPropertyAttribs(name, constants.SHOW_PROPERTY)
    return true
  end
end
return M
