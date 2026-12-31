-- One authenticated project session. The existing first light can continue
-- hosting its saved link. New projects host the link on C4 Extend Connector.
local log = require("lib.logging")
local Catalog = require("c4.catalog")
local Keypad = require("c4.keypad")
local IO = require("c4.wireless_io")
local Motion = require("c4.motion")
local Link = require("c4.light_link")
local Source = require("extend.source")
local Pages = require("extend.catalog")
local Page = require("lib.ui.page")
local Project = require("extend.project")
local Setup = require("extend.setup")
local persist = require("lib.persist")
local metrics = require("c4.performance")
local Recovery = require("c4.recovery")
local Legacy = require("c4.legacy")
local Migration = require("c4.migration")
local Batch = require("extend.batch")
local Keypads = require("c4.keypad_client")
local Imports = {}
local link, snapshot, reading, pending, timing
local routes, assigned, adding = {}, {}, {}
local batch = Batch.new()
local experience = Catalog.packageFor("experience")
local function supportsButton(row)
  return not row[4] and (not row[6] or row[6] == "switch" or row[6] == "single-relay")
end

function Imports.available(peer, origin, key, kind)
  local free, owner = Source.available(Catalog.packageFor(kind), peer, origin, key)
  if free and (not kind or kind == "single-relay") then
    return Source.available(experience, peer, origin, key)
  end
  return free, owner
end

local function device(id, entry)
  if not id then
    return
  end
  local result = C4:GetDevices({ DeviceIds = tostring(id) }) or {}
  local row = result[id] or result[tostring(id)]
  if
    row
    and (
      Motion.plain(row.driverFileName) == Motion.plain(Catalog.packageFor(entry[6]))
      or (supportsButton(entry) and row.driverFileName == experience)
    )
  then
    return row
  end
end

local function notify(id, command, args, secret)
  args.HOST = tostring(C4:GetDeviceID())
  if secret then
    SendSecretToDevice(id, command, args)
  else
    C4:SendToDevice(id, command, args)
  end
end

local function forward(route, frame)
  if route.kind == "single-relay" then
    local verb, port, seq, value = frame:match("^(%a+) %S+ (%d+) (%d+) ([01?])\n$")
    if verb then
      log:trace("Relay %s to child %s port=%s seq=%s closed=%s", route.tag:sub(1, 8), verb, port, seq, value)
    end
  end
  -- The number keys of a remote can hold an alarm code.
  notify(route.id, "ExtendFrame", { TAG = route.tag, DATA = C4:Base64Encode(frame) }, route.kind == "remote")
end

local function attach(key, id)
  local row = snapshot and snapshot.byId[key]
  if not link or not row or assigned[key] ~= id or not device(id, row) then
    return
  end
  local tag = C4:UUID("RANDOM")
  routes[key] = { id = id, tag = tag, kind = row[6] }
  notify(id, "ExtendAttach", {
    KEY = key,
    TAG = tag,
    PEER = link.peer,
    ORIGIN = link.origin,
    ROOM = row[2],
    NAME = row[3],
    -- Extend Light takes a light with color as it takes any other.
    KIND = row[6] ~= "color" and Motion.plain(row[6]) or nil,
    SHOWS = row[7],
    DIMS = row[4] and "yes" or "no",
    CONTROL = row[5] and "yes" or "no",
  })
end

local function family(row)
  return row[6] or (row[4] and "dimmer" or "switch")
end

-- Only the complete authenticated snapshot can establish absence.
local function missing()
  local result = {}
  for key, id in pairs(assigned) do
    if not snapshot.byId[key] then
      local file = key:match("^[^/]+")
      local profile = Catalog.profiles[file]
      local kind = profile and (profile.dims and "dimmer" or "switch")
        or (Keypad.profiles[file] and "keypad")
        or IO.kinds[file]
        or Catalog.kindOf(key)
      local row = device(id, { [6] = kind })
      if row then
        kind = kind .. (row.driverFileName:match("%-reverse") or "")
        local props = GetDeviceProperties(id) or {}
        result[#result + 1] = {
          capability = kind == "single-relay" and "relay" or nil,
          old = key,
          device = id,
          family = row.driverFileName == experience and "experience" or kind,
          name = row.deviceName,
          room = row.roomName,
          previous = props["Source Device"] or row.deviceName,
        }
      end
    end
  end
  return result
end

local function legacy()
  local ok, count = pcall(Legacy.count)
  return ok and count > 0 and count or nil
end

local function view(showAll)
  local span = metrics:start("commissioning.catalog_matches")
  local result =
    { rooms = Project.rooms(), missing = missing(), lights = {}, connected = 0, revision = snapshot.revision }
  result.legacy, result.batch = legacy(), batch:state()
  result.seconds = Imports.seconds()
  for _, row in ipairs(snapshot.rows) do
    local key = row[1]
    local id = assigned[key]
    local mapped = device(id, row)
    if mapped then
      result.connected = result.connected + 1
    end
    if showAll or not mapped then
      local status
      if mapped then
        local props = GetDeviceProperties(id)
        status = props and props["Driver Status"]
      end
      result.lights[#result.lights + 1] = {
        recovery = not mapped and Recovery.review(Recovery.slot(link.origin, key), assigned) or nil,
        id = key,
        room = row[2],
        name = row[3],
        kind = row[6],
        fireplace = row[6] == "single-relay" and row[7] == require("c4.fireplace").model or nil,
        experience = mapped and mapped.driverFileName == experience or nil,
        dims = row[4],
        control = row[5],
        destination = mapped and mapped.deviceName,
        localRoom = mapped and mapped.roomName,
        status = status,
      }
    end
  end
  metrics:finish(span, "ok")
  return result
end

-- The original's name, its room or what a light with color can show.
local function changed(old, row)
  for _, field in ipairs({ 2, 3, 7 }) do
    if old[field] ~= row[field] then
      return true
    end
  end
  return false
end

-- After the original's controller restarts, a light of another brand reports no color, and may report no
-- dimming, until its own driver connects, and a keypad may not say its buttons yet. So the list can leave
-- it out. Look again, less often each time.
local lookAgain, wait = "Extend.LookAgain", nil
local late = { color = true, dimmer = true, switch = true, keypad = true }
local awaitLights
function awaitLights(browse)
  CancelTimer(lookAgain)
  for key in pairs(assigned) do
    if late[Catalog.kindOf(key)] and not snapshot.byId[key] then
      wait = math.min((wait or 5000) * 2, 3600000)
      SetTimer(lookAgain, wait, function()
        -- A new list would end the additions still running from the old one.
        if link and batch:running() then
          awaitLights(browse)
        elseif link then
          browse()
        end
      end)
      return
    end
  end
  wait = nil
end

local function browse(done, all)
  if reading then
    if done then
      pending = { done = done, all = all }
    end
    return
  end
  if done then
    pending = { done = done, all = all }
  end
  timing = metrics:start("catalog.transfer")
  reading = Pages.collect(snapshot, Catalog.key, function(fresh)
    metrics:finish(timing, "ok")
    for key, route in pairs(routes) do
      local old, row = snapshot.byId[key], fresh.byId[key]
      if not row then
        notify(route.id, "ExtendOffline", { TAG = route.tag })
        routes[key] = nil
      elseif changed(old, row) then
        if route.kind then
          -- Port devices receive labels on attachment.
          routes[key] = nil
        else
          -- Preserve the active light subscription and its gesture sequence.
          forward(route, Link.sourceFrame(route.tag, { room = row[2], device = row[3] }))
        end
      end
    end
    snapshot, reading = fresh, nil
    for key, id in pairs(assigned) do
      -- A relay module's port bindings can change without changing its catalog row.
      local kind = routes[key] and routes[key].kind
      if not routes[key] or (IO.layouts[kind] and IO.layouts[kind].file) then
        attach(key, id)
      end
    end
    awaitLights(browse)
    if pending then
      local request = pending
      pending = nil
      request.done(view(request.all))
    end
  end)
  link.send("browse " .. link.stream .. " " .. (snapshot and snapshot.revision or "-") .. "\n")
end

function Imports.open(stream, send, peer, origin)
  link = { stream = stream, send = send, peer = peer, origin = origin }
  assigned = persist:get("ImportedLights/" .. origin, {}) or {}
  browse()
end

function Imports.close()
  for _, route in pairs(routes) do
    notify(route.id, "ExtendOffline", { TAG = route.tag })
  end
  metrics:finish(timing, "disconnected")
  CancelTimer(lookAgain)
  wait = nil
  routes, link, reading, snapshot, pending, timing = {}, nil, nil, nil, nil, nil
end

function Imports.receive(frame)
  local kind, tag, payload = frame:match("^(%a+) (%S+) (.+)\n$")
  if not link or not tag then
    return false
  end
  if tag == link.stream and kind == "catalog" then
    if reading and not reading(payload) then
      metrics:finish(timing, "rejected")
      reading = nil
      if pending then
        pending.done({ error = "Device list changed. Refresh and try again." })
      end
      pending = nil
    end
    return true
  end
  for _, route in pairs(routes) do
    if route.tag == tag then
      forward(route, frame)
      return true
    end
  end
  return false
end

function EC.ExtendReady(p)
  if assigned[p.KEY] == tonumber(p.DEVICE) then
    attach(p.KEY, tonumber(p.DEVICE))
  end
end

function EC.ExtendWrite(p)
  local route = routes[p.KEY]
  if not link or not route or route.id ~= tonumber(p.DEVICE) or route.tag ~= p.TAG then
    if route and route.kind == "single-relay" then
      log:trace("Relay %s dropped write from inactive assignment or session", route.tag:sub(1, 8))
    end
    return
  end
  local frame = C4:Base64Decode(p.DATA)
  if frame == "close " .. route.tag .. "\n" then
    routes[p.KEY] = nil
    return link.send(frame)
  end
  if link.repairing == p.KEY and not (frame:match("^open ") or frame:match("^subscribe ")) then
    return
  end
  if
    frame == "open " .. route.tag .. " " .. p.KEY .. "\n"
    or (
      frame:match("^%a+ (%S+)") == route.tag
      and frame:match("^[^\r\n]+\n$")
      and (
        (IO.layouts[route.kind] and (frame:match("^relay ") or frame:match("^ir ")))
        or (route.kind == "single-relay" and frame:match("^led "))
        or (Motion.packages[route.kind] and (frame:match("^do ") or frame:match("^read ")))
        or (route.kind == "remote" and frame:match("^show "))
        or (route.kind == "keypad" and (frame:match("^subscribe ") or frame:match("^light ")))
        or (
          (not route.kind or route.kind == "color")
          and (
            frame:match("^subscribe ")
            or frame:match("^color ")
            or frame:match("^read ")
            or frame:match("^set ")
            or frame:match("^stop ")
            or frame:match("^preset ")
            or frame:match("^light ")
          )
        )
      )
    )
  then
    if route.kind == "single-relay" then
      local verb, port, action = frame:match("^(%a+) %S+ (%d+) (%a+)\n$")
      log:trace(
        "Relay %s to source %s port=%s action=%s",
        route.tag:sub(1, 8),
        verb or frame:match("^%a+"),
        port or "-",
        action or "-"
      )
    end
    link.send(frame)
  end
end

local function add(p, done)
  local key, room = p.id, tonumber(p.room)
  local name = type(p.name) == "string" and p.name:match("^%s*(.-)%s*$")
  if not snapshot or snapshot.revision ~= p.revision or not snapshot.byId[key] then
    return done({ error = "The device list changed. Refresh before adding." })
  end
  local entry = snapshot.byId[key]
  if p.family and p.family ~= family(entry) and not (p.family == "experience" and supportsButton(entry)) then
    return done({ error = "The device list changed. Refresh before adding." })
  end
  local file = Catalog.packageFor(p.family or entry[6])
  if adding[key] or device(assigned[key], entry) then
    return done({ error = "Already assigned or being added. Choose Show all devices to check." })
  end
  local valid
  for _, entry in ipairs(Project.rooms()) do
    if entry.id == room then
      valid = entry.name
    end
  end
  if not valid or not name or name == "" or name:find("%c") or #name > 128 then
    return done({ error = "Choose a destination room and enter a valid device name." })
  end
  local free, owner = Imports.available(link.peer, link.origin, key, entry[6])
  if not free then
    return done({ error = owner and ("Already assigned to " .. owner) or "Check the other Extend devices and refresh." })
  end
  local origin, destinations = link.origin, assigned
  local slot = Recovery.slot(origin, key)
  local need = { file = file, name = name, room = room, family = p.family or family(entry) }
  local review = Recovery.review(slot, assigned)
  if review then
    if
      not review.id
      or review.id ~= p.recover
      or review.family ~= need.family
      or review.file ~= file
      or review.room ~= room
      or review.name ~= name
    then
      return done({ error = "The unfinished add changed. Check the destination in Composer and refresh." })
    end
  elseif p.recover ~= nil or not Recovery.begin(slot, need) then
    return done({ error = "Could not verify the destination. Refresh before retrying." })
  end
  adding[key] = true
  local span = metrics:start("commissioning.add")
  local function finish(receipt)
    metrics:finish(span, receipt and "ok" or "rejected")
    adding[key] = nil
    if not receipt then
      persist:delete(slot)
      return done({
        error = "Director could not add the package "
          .. file
          .. " to "
          .. valid
          .. ". Check the room and update C4 Extend Connector before retrying.",
      })
    end
    if link and link.origin == origin then
      destinations = assigned
    end
    destinations[key] = receipt.id
    persist:set("ImportedLights/" .. origin, destinations)
    persist:delete(slot)
    if destinations == assigned then
      attach(key, receipt.id)
    end
    local recovered = p.recover and p.recover > 0
    if not recovered then
      ShowInRoom(tointeger((C4:GetProxyDevicesById(receipt.id))) or receipt.id, room)
      -- A running list does this once, at its end.
      if not batch:running() then
        RefreshNavs()
      end
    end
    done({ added = true, recovered = recovered, name = name })
  end
  if p.recover and p.recover > 0 then
    return finish({ id = p.recover })
  end
  local function late(receipt)
    -- A confirmed retry or recovery owns the slot once the first request times out.
    if not adding[key] and persist:get(slot) then
      finish(receipt)
    end
  end
  Project:addSelected(need, late):next(finish, function(reason)
    adding[key] = nil
    metrics:finish(span, tostring(reason):match("^no answer") and "timeout" or "failed")
    done({ error = "Add not confirmed. Refresh and check the destination before retrying." })
  end)
end

local function selected(id, key)
  local ok, answer = pcall(SendUIRequest, id, "EXTEND_SELECTED", {
    HOST = tostring(C4:GetDeviceID()),
    KEY = key,
    ORIGIN = link.origin,
  })
  return ok and answer == "<selected>yes</selected>"
end

local function replaceSource(p, id, done)
  local owner, slot = link, "ImportedLights/" .. link.origin
  local timer = "Extend.Repair." .. id
  local function fail()
    owner.repairing = nil
    assigned[p.old], assigned[p.id] = id, nil
    persist:set(slot, assigned)
    done({ error = "The replacement could not be verified. Cancel and refresh to check the saved source." })
  end
  -- Leave the destination untouched until the host owns the new assignment.
  owner.repairing = p.id
  assigned[p.old], assigned[p.id] = nil, id
  persist:set(slot, assigned)
  SetTimer(timer, 100, function()
    if owner ~= link then
      return
    end
    local saved = getmetatable(persist):new():get(slot, {})
    if saved[p.id] ~= id or saved[p.old] then
      return fail()
    end
    attach(p.id, id)
    SetTimer(timer, 200, function()
      if owner ~= link then
        return
      end
      if selected(id, p.id) then
        owner.repairing = nil
        return done({ repaired = true })
      end
      local route = routes[p.id]
      if route then
        notify(id, "ExtendOffline", { TAG = route.tag })
        routes[p.id] = nil
      end
      if selected(id, p.old) then
        return fail()
      end
      -- Do not overwrite an uncertain child selection. Refresh reattaches it.
      owner.repairing = nil
      done({ error = "Check the destination driver and refresh to verify its source." })
    end)
  end)
end

local function repair(p, done)
  browse(function(current)
    if current.error then
      return done(current)
    end
    local reviewed = Setup.reviewedRepair(p, current.revision, current.missing)
    local row = reviewed and snapshot.byId[p.id]
    if
      not row
      or (family(row) ~= reviewed.family and not (reviewed.family == "experience" and supportsButton(row)))
      or (reviewed.family == "experience" and (reviewed.capability == "relay") ~= (row[6] == "single-relay"))
      or assigned[p.id]
      or adding[p.id]
      or not Imports.available(link.peer, link.origin, p.id, row[6])
    then
      return done({ error = "The source or its assignment changed. Cancel and refresh the list." })
    end
    local id = reviewed.device
    if not selected(id, p.old) then
      return done({ error = "Check the destination driver and refresh before replacing its source." })
    end
    replaceSource(p, id, done)
  end, true)
end

-- Extend Blind and Extend Fan have one status, "Connected".
local connected = { [Keypads.eventStatus] = true, Connected = true }
for _, modes in ipairs({ Link.connected, Link.binary, Link.color }) do
  for _, status in pairs(modes) do
    connected[status] = true
  end
end

-- One migration per link, so a new pairing never continues an old one's work.
local function migration()
  if not link.migration then
    local owner = link
    local host = {
      origin = link.origin,
      -- A reconnection makes a new link, with its own migration.
      current = function()
        return link == owner
      end,
      assigned = function(key)
        local id = assigned[key]
        return device(id, snapshot.byId[key] or {}) and id
      end,
      online = function(id, key)
        local ok, props = pcall(GetDeviceProperties, id)
        return link == owner and ok and selected(id, key) and connected[props["Driver Status"]] == true
      end,
      add = function(p, done)
        -- Replacing again confirms the retry of an interrupted add, whose device is used if found.
        local review = Recovery.review(Recovery.slot(link.origin, p.id), assigned)
        p.recover = review and review.id
        add(p, done)
      end,
    }
    link.migration = Migration.new(host)
  end
  local host = link.migration.host
  host.rows, host.revision = snapshot.rows, snapshot.revision
  return link.migration
end
local migrating = { migration = true, retire = true }

-- The seconds that one device usually takes, measured on a large project.
local ADD_SECONDS, MOVE_SECONDS = 10, 10
local steps = {
  add = {
    {
      run = function(item, finish)
        add(item, function(result)
          if result.error or result.recovered then
            return finish(result.error, result)
          end
          Project:afterAdd():next(function()
            finish(nil, result)
          end)
        end)
      end,
      seconds = ADD_SECONDS,
    },
  },
  -- Every new device is there before anything moves to one.
  replace = {
    {
      run = function(item, finish)
        migration():create(item, finish)
      end,
      seconds = ADD_SECONDS,
    },
    {
      run = function(item, finish)
        migration():finish(item, finish)
      end,
      seconds = MOVE_SECONDS,
    },
  },
}

-- How long one device takes, for the page to show before a list starts.
function Imports.seconds()
  return { add = Batch.estimate(steps.add, 1), replace = Batch.estimate(steps.replace, 1) }
end

-- Adds or replaces the confirmed devices. The driver goes on if Composer closes the page.
local function start(p, done)
  local items = type(p.items) == "table" and p.items or {}
  if p.confirmed ~= true or #items == 0 or not snapshot then
    return done({ error = "The device list changed. Refresh and review it again." })
  end
  for _, item in ipairs(items) do
    if type(item) ~= "table" or item.revision ~= snapshot.revision then
      return done({ error = "The device list changed. Refresh and review it again." })
    end
    item.confirmed = true
  end
  if not steps[p.kind] then
    return done({ error = "Refresh and review the devices again." })
  end
  local owner = link
  batch:start({
    kind = p.kind,
    items = items,
    steps = steps[p.kind],
    active = function()
      return link == owner
    end,
    lost = "The connection to the other project was interrupted. Start the remaining devices again.",
    changed = function(state)
      Page.send("EXTEND_BATCH", { batch = state })
    end,
    finished = RefreshNavs,
  })
  done({ batch = batch:state() })
end

function Imports.install()
  UIR.EXTEND_OWNS = function(p)
    if assigned[p.KEY] and assigned[p.KEY] == tonumber(p.DEVICE) then
      return "<owned>yes</owned>"
    end
    return "<owned>no</owned>"
  end
  UIR.EXTEND_HAS_CATALOG = function()
    return snapshot and "<catalog>yes</catalog>" or "<catalog>no</catalog>"
  end
  local register = Setup.commands(function()
    return link
  end)
  register("EXTEND_PROJECT", "EXTEND_PROJECT_RESULT", function(_, p, done)
    if link.repairing then
      return done({ error = "Wait for the source change to finish, then refresh." })
    end
    if p.action == "batch" then
      return done({ batch = batch:state() })
    end
    if p.action == "dismiss" then
      return done({ dismissed = batch:dismiss() })
    end
    if batch:running() then
      if p.action then
        return done({ error = "Devices are being set up. Refresh to see the progress." })
      end
      p.refresh = nil
    end
    if p.action == "start" then
      return start(p, done)
    end
    if p.action == "repair" then
      return repair(p, done)
    end
    if p.action == "add" then
      return add(p, done)
    end
    if migrating[p.action] then
      if not snapshot then
        return done({ error = "The device list is not loaded yet. Refresh and try again." })
      end
      return migration():receive(p, done)
    end
    if p.refresh or not snapshot then
      return browse(done, p.showAll)
    end
    done(view(p.showAll))
  end)
end

return Imports
