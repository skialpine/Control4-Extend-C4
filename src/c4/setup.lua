-- Browsing only reads installed devices. Never trust an ID from the page
-- without finding that same driver again in the current project.
local commands = require("extend.setup").commands
local Link = require("c4.light_link")
local Catalog = require("c4.catalog")
local Links = require("c4.links")
local Controllers = require("c4.controllers")
local embedded = require("lib.embedded")
local metrics = require("c4.performance")
local Setup = {}
local function targets(showAll)
  local list, count, host = {}, 0, nil
  for raw, row in pairs(C4:GetDevices({ C4iNames = "Extend.Light.c4z" }) or {}) do
    if tonumber(raw) and row.driverFileName == "Extend.Light.c4z" then
      if SendUIRequest(tonumber(raw), "EXTEND_HAS_CATALOG", {}) == "<catalog>yes</catalog>" then
        host = tonumber(raw)
      end
      local ok, props = pcall(GetDeviceProperties, tonumber(raw))
      props = ok and props or {}
      local status = props["Driver Status"]
      local online = status == Link.connected.writable
        or status == Link.connected.available
        or status == Link.binary.writable
        or status == Link.binary.available
      if online then
        count = count + 1
      end
      if showAll or not online then
        list[#list + 1] = {
          id = tostring(raw),
          name = row.deviceName,
          room = row.roomName,
          original = props["Source Device"],
          origin = props["Source Room"],
          status = status or "Check the light in Properties",
        }
      end
    end
  end
  if not host and Links.receiving() then
    -- These belong to another Connector. This one can still pair.
    return {}, 0
  end
  table.sort(list, function(a, b)
    return a.name < b.name
  end)
  return list, count, host
end

local hosted = "Paired through Extend Light"
function Setup.initialStatus()
  local _, count, host = targets(false)
  return (host or count > 0) and hosted or "Not paired"
end

local function address(value)
  if type(value) ~= "string" or not value:match("^%d+%.%d+%.%d+%.%d+$") then
    return false
  end
  for part in value:gmatch("%d+") do
    if #part > 3 or tonumber(part) > 255 then
      return false
    end
  end
  return value ~= C4:GetControllerNetworkAddress()
end

-- Updates the Extend devices this package embeds. A failure stays on the setup page until an update
-- succeeds. The one at startup is tried again once, since Director can still be busy then.
local outdated = false
local function updateDevices(retry)
  CancelTimer("DeviceUpdate")
  return embedded:install():next(function()
    outdated = false
  end, function()
    outdated = true
    if retry then
      SetTimer("DeviceUpdate", 60000, function()
        updateDevices(false)
      end)
    end
  end)
end

-- Without a connector the page says that setup is unavailable.
local current
function Setup.close()
  current = nil
end

function Setup.install(connector)
  current = connector
  updateDevices(true)
  local register = commands(function()
    return current
  end)
  -- Its own reply name: the page gives a reply to every request waiting for that name.
  register("EXTEND_CONTROLLERS", "EXTEND_CONTROLLERS_RESULT", function(_, _, done)
    Controllers.find(function(list)
      done({ controllers = list })
    end)
  end)
  register("EXTEND_SETUP", "EXTEND_RESULT", function(owner, p, done)
    local view = { address = C4:GetControllerNetworkAddress(), status = Properties["Driver Status"] }
    local client = owner.client
    owner.rest()
    local source = owner.paired()
    local receiving = client.paired() ~= nil
    local sending = owner.busy and owner.busy()
    local accepting = client.busy and client.busy()
    if source and owner.connection then
      view.link = owner.connection()
    elseif receiving and client.connection then
      view.link = client.connection()
    end
    if receiving then
      view.host = UIR.EXTEND_HAS_CATALOG() == "<catalog>yes</catalog>" and C4:GetDeviceID() or nil
    elseif not source and not sending and not accepting then
      view.lights, view.connected, view.host = targets(p.showAll == true)
      if view.host or view.connected > 0 then
        if view.status ~= hosted then
          UpdateProperty("Driver Status", hosted)
        end
      elseif view.status == hosted then
        UpdateProperty("Driver Status", "Not paired")
      end
    end
    view.paired = source or receiving or view.host ~= nil or (view.connected or 0) > 0
    view.pairing = not view.paired and (sending or accepting) or false
    view.share = source or sending or (not view.paired and not accepting and p.share == true)
    view.outdated = outdated
    if p.action == "update" then
      return updateDevices(false):next(function()
        done({ sent = true })
      end)
    end
    if p.action == "forget" then
      if not view.link or not view.link.reference or p.check ~= view.link.reference or p.share ~= source then
        return done({ error = "Pairing changed. Refresh before choosing a project to disconnect." })
      end
      local revoke = source and EC.Forget or client.commands.Forget
      if not revoke() then
        return done({ error = "Check Driver Status and certificate file cleanup before pairing again." })
      end
      return done({ sent = true })
    end
    if p.action == "prepare" and view.host and not view.share then
      local file = Catalog.packageFor(p.family)
      local span = metrics:start("commissioning.package_install")
      local function failed()
        metrics:finish(span, "failed")
        done({ error = "Could not prepare " .. file .. ". Update C4 Extend Connector and retry." })
      end
      return embedded:prepare({ file }):next(function()
        metrics:finish(span, "ok")
        done({ ready = true })
      end, failed)
    end
    if p.action then
      local starting = p.action == "request" or p.action == "enroll"
      local problem = starting and address(p.address) and Links.problem(p.address)
      if view.paired then
        return done({ error = "This project is already paired. Refresh to view it." })
      end
      if p.action == "cancel" then
        if not view.pairing or p.share ~= view.share then
          return done({ error = "Pairing changed. Refresh to check the current status." })
        end
        if sending then
          EC.Clear()
        else
          client.cancel()
        end
      elseif accepting or sending then
        return done({ error = "Pairing is already in progress. Refresh to see it." })
      elseif not address(p.address) then
        return done({ error = "Enter the address of the other controller." })
      elseif problem then
        return done({ error = problem })
      elseif p.action == "request" and view.share then
        EC.Request({ ADDRESS = p.address })
      elseif p.action == "enroll" and not view.share then
        client.commands.Enroll({ LOCAL_ADDRESS = view.address, ADDRESS = p.address })
        owner.invite(p.address)
      else
        return done({ error = "Pairing changed. Refresh to check the current status." })
      end
      return done({ sent = true })
    end
    view.status = Properties["Driver Status"]
    done(view)
  end)
end

return Setup
