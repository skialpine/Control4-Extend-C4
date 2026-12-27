-- Replaces the legacy link devices of this project with Extend devices. The new device has "(new driver)"
-- after its name until the old one's room, scenes and button links have moved to it. Then it takes the
-- old one's name. A driver can't edit Programming, so what is left is listed for the installer. The old
-- device stays until nothing uses it.
local Legacy = require("c4.legacy")
local Programming = require("extend.programming")
local Project = require("extend.project")
local Scenes = require("extend.scenes")
local codec = require("extend.codec")
local log = require("lib.logging")
local persist = require("lib.persist")
local Migration = {}
Migration.__index = Migration

local LINK, LIGHT = "BUTTON_LINK", require("c4.catalog").packageFor("light")
local CHECKS, INTERVAL, WAITS = 10, 300, 30

-- `host` answers for the paired project: rows, revision, origin, current(), assigned(key),
-- add(request, done) and online(device, key).
function Migration.new(host)
  return setmetatable({ host = host }, Migration)
end

function Migration:slot()
  return "Migration/" .. self.host.origin
end

function Migration:records()
  local records = persist:get(self:slot(), {}) or {}
  for _, record in pairs(records) do
    -- Earlier releases replaced only lights and keypads, and didn't save which.
    record.family = record.family or (record.proxy and "light" or "keypad")
  end
  return records
end

function Migration:save(record)
  local records = self:records()
  records[tostring(record.device)] = record
  persist:set(self:slot(), records)
end

local function proxyOf(id)
  return tointeger((C4:GetProxyDevicesById(id))) or id
end

-- Whether a device is still in the project. A failed lookup isn't an answer.
local function find(id)
  local found = C4:GetDevices({ DeviceIds = tostring(id) })
  if type(found) == "table" then
    return found[id] or found[tostring(id)], next(found) == nil
  end
end

-- The record of a move. One whose new device was deleted is over, so the old device can be
-- replaced again.
function Migration:record(device)
  local records = self:records()
  local record = records[tostring(device)]
  if record and record.stage == "moved" and select(2, find(record.new)) then
    records[tostring(device)] = nil
    persist:set(self:slot(), records)
    return nil
  end
  return record
end

local function replacements(record)
  local new = record.new or true
  local map = { [record.device] = new }
  if record.proxy then
    map[record.proxy] = record.new and proxyOf(record.new) or true
  elseif record.new then
    -- The new keypad's events belong to its proxy.
    map[record.device] = proxyOf(record.new)
  end
  return map
end

-- Every connection of the old device other than its legacy link and its own proxy. Returns nil
-- when they can't be read.
local function connections(record)
  local found = {}
  for _, id in ipairs({ record.device, record.proxy }) do
    local answer = C4:GetBindingsByDevice(id)
    if type(answer) ~= "table" or type(answer.bindings) ~= "table" then
      return nil
    end
    for _, binding in pairs(answer.bindings) do
      local class, legacy
      for _, entry in pairs(binding.bindingclasses or {}) do
        class = class or entry.class
        legacy = legacy or tostring(entry.class):match("^CHOWMAIN")
      end
      local peers = binding.boundconsumers or {}
      local provides = next(peers) ~= nil
      if not provides and type(binding.boundprovider) == "table" then
        peers = { binding.boundprovider.bound }
      end
      for _, peer in pairs(legacy and {} or peers) do
        local other = tointeger(peer.deviceid)
        if other and other ~= record.device and other ~= record.proxy then
          found[#found + 1] = {
            device = id,
            binding = tointeger(binding.bindingid),
            name = binding.name,
            class = class,
            provides = provides,
            peer = other,
            peerBinding = tointeger(peer.bindingid),
          }
        end
      end
    end
  end
  return found
end

-- Where a connection of the old device goes: the new device and its connection, or nil for one
-- that has no match, such as a light's color links.
local function target(record, link)
  local driver = Legacy[record.family]
  if link.device == record.device then
    local same = link.provides and driver.ports or not link.provides and driver.presses
    if same and same[link.binding] then
      return record.new, link.binding
    end
  end
  if not link.provides or link.class ~= LINK then
    return nil
  end
  if link.device == record.device and driver.links[link.binding] then
    return record.new, driver.links[link.binding]
  elseif link.device == record.proxy and driver.native then
    return proxyOf(record.new), link.binding
  end
end

-- Connects the other device to the new one. A button the old one pressed stays connected to both until that is
-- confirmed, so an interrupted move still finds it.
local function move(link, device, binding)
  if link.provides then
    -- That side has one connection, so this also takes it off the old device.
    C4:Bind(device, binding, link.peer, link.peerBinding, link.class)
  else
    C4:Bind(link.peer, link.peerBinding, device, binding, link.class)
  end
end

local function moved(link, device, binding)
  if not link.provides then
    return tointeger(C4:GetBoundProviderDevice(device, binding)) == link.peer
  end
  local bound = C4:GetBoundConsumerDevices(device, binding)
  return bound and bound[link.peer] and tointeger(C4:GetBoundProviderDevice(link.peer, link.peerBinding)) == device
end

local function label(id)
  return C4:GetDeviceDisplayName(id) or ("Device " .. id)
end

-- Scenes and groups of these lights. The project data can lag an edit by minutes, so ask the scene
-- agent for every scene.
local function readLighting(proxies)
  return Scenes.read(proxies, nil, {}, true)
end

-- What the project holds now. A script can act on several legacy devices, so scripts are compared
-- with all of them and their replacements in mind.
function Migration:snapshots(legacy)
  local records, all, lights = self:records(), {}, {}
  for _, row in ipairs(legacy) do
    if row.proxy and row.family == "light" then
      lights[row.proxy] = true
    end
    local record = records[tostring(row.device)]
    for original, new in pairs(replacements({ device = row.device, proxy = row.proxy, new = record and record.new })) do
      all[original] = new
    end
  end
  local programs = Programming.snapshot()
  return { programs = programs, scripts = Programming.read(all, programs), lighting = readLighting(lights) }
end

-- What still uses the old device: its own scripts that aren't on the new one, and whatever acts on
-- it. The installer can also delete a script from the old device to be done with it. Returns nil and
-- a reason when that can't be read, which is never the same as nothing.
function Migration:remaining(record, snapshots)
  local rows, map = {}, replacements(record)
  local scripts = snapshots.scripts and Programming.read(map, snapshots.programs)
  if not scripts then
    return nil, "Programming could not be read. Refresh and try again."
  end
  for key, row in pairs(scripts) do
    row.script = assert(snapshots.scripts[key]).script
  end
  -- The old keypad numbers its events differently, so its script is looked for on any event of
  -- the new one. Two buttons can have the same script, so each copy counts once.
  local claimed = {}
  local function eventFor(device, event)
    if record.family ~= "keypad" then
      return event
    end
    for key, row in pairs(scripts) do
      if
        row.device == map[record.device]
        and not claimed[key]
        and row.script == scripts[device .. ":" .. event].script
      then
        claimed[key] = true
        return row.event
      end
    end
  end
  for _, row in ipairs(Programming.remaining({}, scripts, map, eventFor)) do
    local own = map[row.device] ~= nil
    rows[#rows + 1] = {
      kind = "programming",
      todo = row.todo == "event" and "copy" or row.todo,
      device = own and record.name or label(row.device),
      event = row.event,
    }
  end
  local wired = connections(record)
  if not wired then
    return nil, "Connections could not be read. Refresh and try again."
  end
  for _, link in ipairs(wired) do
    rows[#rows + 1] = { kind = "link", name = link.name, device = label(link.peer) }
  end
  if record.family == "light" then
    local lighting = snapshots.lighting
    if not Scenes.complete(lighting) then
      return nil, "Lighting scenes could not be read. Refresh and try again."
    end
    for _, kind in ipairs({ "scenes", "groups" }) do
      for _, reference in pairs(lighting[kind][record.proxy] or {}) do
        rows[#rows + 1] = { kind = kind == "scenes" and "scene" or "group", name = reference.name }
      end
    end
  end
  table.sort(rows, function(a, b)
    local left, right = a.kind .. (a.device or "") .. (a.name or ""), b.kind .. (b.device or "") .. (b.name or "")
    return left == right and (a.event or 0) < (b.event or 0) or left < right
  end)
  return rows
end

function Migration:view()
  local records, present = nil, {}
  local rows = Legacy.review(self.host.rows)
  local snapshots
  local result = { rows = rows, revision = self.host.revision, keypads = {} }
  for _, row in ipairs(rows) do
    local record = self:record(row.device)
    present[tostring(row.device)] = true
    if record then
      row.name, row.id, row.stage, row.issue = record.name, record.id, record.stage, nil
      row.original = record.original or row.original
      row.new = record.new and label(proxyOf(record.new))
      row.old = label(record.proxy or record.device)
      if record.stage == "moved" then
        -- Only a setting that was read back lets the move begin.
        row.setting = record.setting
        snapshots = snapshots or self:snapshots(rows)
        row.remaining, row.problem = self:remaining(record, snapshots)
        row.online = self.host.online(record.new, record.id)
      end
    end
  end
  for _, row in ipairs(self.host.rows) do
    if row[6] == "keypad" and not self.host.assigned(row[1]) then
      result.keypads[#result.keypads + 1] = { id = row[1], name = row[3], room = row[2] }
    end
  end
  -- A removed device needs no record. One lookup by ID confirms that it is gone.
  local changed = false
  records = self:records()
  for key in pairs(records) do
    if not present[key] and select(2, find(key)) then
      records[key], changed = nil, true
    end
  end
  if changed then
    persist:set(self:slot(), records)
  end
  return result
end

-- An original that was already added keeps its device, which must be able to take the old one's place.
local function unsuitable(new, light, room)
  local device = find(new)
  if not device then
    return "The new device could not be read. Refresh and try again."
  elseif light and device.driverFileName ~= LIGHT then
    return "This original was already added as an Experience Button. Delete that button in Composer, then refresh."
  elseif tointeger(device.roomId) ~= room then
    return "This original was already added in "
      .. tostring(device.roomName or "another room")
      .. ". Move that device to the old one’s room in Composer, then refresh."
  end
end

function Migration:begin(p)
  if p.confirmed ~= true or p.revision ~= self.host.revision then
    return nil, "The device list changed. Refresh and review it again."
  end
  local reviewed
  for _, row in ipairs(Legacy.review(self.host.rows)) do
    reviewed = row.device == p.device and row or reviewed
  end
  local source
  for _, row in ipairs(self.host.rows) do
    source = row[1] == p.id and row or source
  end
  if not reviewed or not source then
    return nil, "The device list changed. Refresh and review it again."
  end
  local keypad = reviewed.issue == "keypad"
  local matched = keypad and source[6] == "keypad" and not self.host.assigned(p.id)
    or not keypad and reviewed.id == p.id and (not reviewed.issue or reviewed.issue == "renamed")
  if not matched then
    return nil, "Check this device’s original and refresh."
  end
  if not reviewed.roomId then
    return nil, "Put the old device in a room in Composer, then refresh."
  end
  local existing = self.host.assigned(p.id)
  local problem = existing and unsuitable(existing, reviewed.family == "light", reviewed.roomId)
  if problem then
    return nil, problem
  end
  local record = {
    device = reviewed.device,
    proxy = reviewed.proxy,
    family = reviewed.family,
    id = p.id,
    original = source[3],
    -- A device that was replaced before still has the ending.
    name = Project.originalName(reviewed.name, reviewed.device),
    room = reviewed.roomId,
    setting = reviewed.setting,
    stage = "started",
  }
  -- Check that everything can be read before the first change.
  if not Programming.read(replacements(record)) then
    return nil, "Programming could not be read, so nothing was changed. Refresh and try again."
  end
  if record.family == "light" and not Scenes.complete(readLighting({ [record.proxy] = true })) then
    return nil, "Lighting scenes could not be read, so nothing was changed. Refresh and try again."
  end
  self:save(record)
  return record
end

function Migration:moveScenes(record, done)
  -- Keep the first reading only once the scenes may have changed. Until then, others can edit them.
  if not record.lighting then
    local lighting = readLighting({ [record.proxy] = true })
    if not Scenes.complete(lighting) then
      return done("Lighting scenes could not be read. Refresh and try again.")
    end
    record.lighting = codec.encode(Scenes.checkpoint(lighting))
    self:save(record)
  end
  -- Another light of the same scene may have been replaced since.
  local approved = {}
  for _, other in pairs(self:records()) do
    if other.stage == "moved" and other.family == "light" then
      approved[other.proxy] = proxyOf(other.new)
    end
  end
  local plans = Scenes.directScenePlan(codec.decode(record.lighting), record.proxy, approved, true)
  -- Groups and scenes that can't be copied are left on the installer's list.
  if not plans then
    return done()
  end
  local new = record.new
  Scenes.moveDirectScenes(
    plans,
    record.proxy,
    proxyOf(new),
    function()
      return self.host.current()
    end,
    -- A light added here has no scenes of its own, so an unfinished one is this move's.
    record.added and "own" or true,
    function() end,
    function()
      return self.host.online(new, record.id)
    end
  ):next(function(result)
    if result.moved then
      return done()
    end
    if result.originalScenesVerified and not result.stagedAddition then
      record.lighting = nil
      self:save(record)
    end
    log:warn(
      "Lighting scene %s of %s was not moved: %s (%s)",
      tostring(result.scene),
      record.name,
      tostring(result.reason),
      tostring(result.fields or "no settings differ")
    )
    -- Other devices can share a scene that is in an unknown state.
    done(
      "Lighting scenes were not moved"
        .. (result.scene and (" (" .. tostring(result.scene) .. ")") or "")
        .. (
          result.originalScenesVerified and ". The old device is still in all of them." or ". Check them in Composer."
        ),
      not result.originalScenesVerified
    )
  end, function()
    done("Lighting scenes were not moved. Check them in Composer.", true)
  end)
end

function Migration:moveLinks(record, done, guard)
  local before = connections(record)
  if not before then
    return done("Connections could not be read. Refresh and try again.")
  end
  local moving = false
  for _, link in ipairs(before) do
    local device, binding = target(record, link)
    if binding then
      moving = true
      move(link, device, binding)
    end
  end
  if not moving then
    return done()
  end
  local checks = 0
  local function check()
    if not self.host.current() then
      return done()
    end
    checks = checks + 1
    local left
    for _, link in ipairs(before) do
      local device, binding = target(record, link)
      left = left or binding and not moved(link, device, binding)
    end
    if not left then
      for _, link in ipairs(before) do
        if not link.provides and target(record, link) then
          C4:Unbind(record.device, link.binding)
        end
      end
      return done()
    end
    if checks >= CHECKS then
      return done("Connections could not be confirmed. Check them in Composer Connections.")
    end
    SetTimer("Extend.Migration.Links", INTERVAL, guard(check))
  end
  check()
end

-- One call does one step, so an interrupted move can continue. With `only`, it stops at the new device.
function Migration:step(p, done, only)
  local record = self:record(p.device)
  if not record then
    local problem
    record, problem = self:begin(p)
    if not record then
      return done({ error = problem })
    end
  end
  if record.stage == "moved" then
    return done({ stage = "moved" })
  end
  if self.busy then
    return done({ error = "Another device is being moved. Wait for it to finish." })
  end
  record.new = self.host.assigned(record.id)
  if not record.new then
    self.busy, record.added = true, true
    self:save(record)
    return self.host.add({
      id = record.id,
      name = Project.newName(record.name),
      room = record.room,
      revision = self.host.revision,
    }, function(result)
      self.busy = false
      if result.error then
        return done({ error = result.error })
      end
      done({ stage = "added" })
    end)
  end
  if only then
    return done({ stage = "added" })
  end
  if not self.host.online(record.new, record.id) then
    return done({ stage = "added", waiting = true })
  end
  local unfit = unsuitable(record.new, record.family == "light", record.room)
  if unfit then
    return done({ error = unfit })
  end
  -- Before anything is connected to it, so that nothing switches the wrong way.
  if record.setting then
    SetDeviceProperties(record.new, record.setting, true)
    local now = GetDeviceProperties(record.new)
    for name, value in pairs(record.setting) do
      if now[name] ~= value then
        return done({
          stage = "added",
          waiting = "The new device did not take its "
            .. name
            .. " setting. Update its driver, then replace this one again.",
        })
      end
    end
  end
  self.busy = true
  local over = false
  local function finish(problem, stop)
    if over then
      return
    end
    over, self.busy = true, false
    -- A new connection starts its own move, so an interrupted one must not record or rename.
    if not problem and not self.host.current() then
      problem = "The connection to the other project was interrupted. Replace this one again to continue."
    end
    if problem then
      return done({ error = problem, stop = stop })
    end
    record.stage = "moved"
    self:save(record)
    RenameDevice(record.proxy or record.device, Project.oldName(record.name, record.device, record.family))
    RenameDevice(proxyOf(record.new), record.name)
    done({ stage = "moved" })
  end
  -- Without this, an unexpected error would leave every later replacement waiting.
  local function guard(run)
    return function(...)
      local ok, reason = pcall(run, ...)
      if not ok then
        log:error("Replacing a legacy device stopped: %s", tostring(reason))
        finish("Replacing this device stopped unexpectedly. Refresh, then replace it again.")
      end
    end
  end
  local wire = guard(function(problem, stop)
    if problem then
      return finish(problem, stop)
    end
    self:moveLinks(record, finish, guard)
  end)
  guard(function()
    if record.family == "light" then
      return self:moveScenes(record, wire)
    end
    wire()
  end)()
end

-- The two steps of a batch: every new device is there before anything moves to one.
function Migration:create(p, done)
  local added = self:record(p.device)
  added = added and self.host.assigned(added.id)
  self:step(p, function(result)
    if result.error or added then
      return done(result.error)
    end
    Project:afterAdd():next(function()
      done()
    end)
  end, true)
end

function Migration:finish(p, done)
  local waits = 0
  local function try()
    self:step(p, function(result)
      if not result.waiting then
        return done(result.error, nil, result.stop)
      end
      waits = waits + 1
      if waits >= WAITS then
        return done(
          type(result.waiting) == "string" and result.waiting
            or "The new device did not connect to its original. Check it in Composer, then replace this one again."
        )
      end
      SetTimer("Extend.Migration.Online", 1000, try)
    end)
  end
  try()
end

-- The page deletes the device, so check again right before it does.
function Migration:retire(p, done)
  local record = self:record(p.device)
  if not record or record.stage ~= "moved" or p.confirmed ~= true then
    return done({ error = "Refresh and review the old device again." })
  end
  if not self.host.online(record.new, record.id) then
    return done({ error = "The new device is not connected to its original. Check it before removing the old one." })
  end
  local rows, problem = self:remaining(record, self:snapshots(Legacy.review(self.host.rows)))
  if not rows then
    return done({ error = problem })
  end
  if #rows > 0 then
    return done({ error = "Something still uses the old device. Refresh to see what is left." })
  end
  done({ ready = true })
end

function Migration:receive(p, done)
  if p.action == "migration" then
    return done(self:view())
  end
  self:retire(p, done)
end

return Migration
