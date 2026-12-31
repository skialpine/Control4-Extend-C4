-- Browsing only reads installed devices. Never trust an ID from the page
-- without finding that same driver again in the current project.
local commands = require("extend.setup").commands
local Catalog = require("c4.catalog")
local Links = require("c4.links")
local Controllers = require("c4.controllers")
local Peer = require("c4.peer")
local Project = require("extend.project")
local Remote = require("c4.remote_link")
local embedded = require("lib.embedded")
local metrics = require("c4.performance")
local Setup = {}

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
-- succeeds or is tried again. The one at startup is tried again once, since Director can still be busy then.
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

-- Adds the driver that a handheld remote of this project pairs with.
local function addRemote(rooms, p, done)
  local room, name = nil, type(p.name) == "string" and p.name:match("^%s*(.-)%s*$") or ""
  for _, entry in ipairs(rooms or {}) do
    room = entry.id == tonumber(p.room) and entry.id or room
  end
  if not rooms then
    return done({ error = "The other project is not connected. Refresh and try again." })
  elseif not room or name == "" or name:find("%c") or #name > 128 then
    return done({ error = "Choose a room and enter a name for the remote." })
  end
  embedded
    :prepare({ Remote.package })
    :next(function()
      return Project:addSelected({ file = Remote.package, name = name, room = room }, function() end)
        :next(function(added)
          done(added and { added = true } or { error = "The controller could not add the remote's driver." })
        end)
    end, function()
      done({ error = "Could not prepare " .. Remote.package .. ". Update C4 Extend Connector and retry." })
    end)
    :next(nil, function()
      done({ error = "The remote's driver was not confirmed. Check the room in Composer before you try again." })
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
    view.ready = receiving and UIR.EXTEND_HAS_CATALOG() == "<catalog>yes</catalog>"
    view.paired = source or receiving
    view.pairing = not view.paired and (sending or accepting) or false
    view.share = source or sending or (not view.paired and not accepting and p.share == true)
    view.outdated = outdated
    -- Only a project that shares its devices adds a driver for a remote, once the other project knows them.
    if source and view.link and Peer.remotes(view.link.peer) then
      view.rooms = Project.rooms()
    end
    if p.action == "update" then
      -- The update takes minutes, so the page hears only that it started. A failure shows there again.
      outdated = false
      updateDevices(false)
      return done({ sent = true })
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
    if p.action == "prepare" and view.ready and not view.share then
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
    if p.action == "remote" then
      return addRemote(view.rooms, p, done)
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
