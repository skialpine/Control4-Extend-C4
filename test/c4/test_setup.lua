require("c4_shim")
require("lib.utils")
local project = require("extend.project")
local packages = {
  dimmer = "Extend.Light.c4z",
  experience = "Extend.Switch.c4z",
  relay = "Extend.Relay.c4z",
  extender = "Extend.Extender.c4z",
  z2io = "Extend.Z2IO.c4z",
  keypad = "Extend.Keypad.c4z",
}
if package.preload["c4.setup"] then
  function C4:GetDriverFileName()
    return "Extend.ProjectConnector.c4z"
  end
else
  -- Source runs have no rendered manifest. Packaged runs use the real one.
  local files = {}
  for _, name in pairs(packages) do
    files[#files + 1] = string.format("%q", name)
  end
  package.loaded["lib.embedded"] =
    require("c4_fixtures").builtEmbedded('["example.c4z"] = { ' .. table.concat(files, ", ") .. " },")
end
local page = require("lib.ui.page")
local response, params, sent, requested, invited
function C4:GetControllerNetworkAddress()
  return "192.0.2.1"
end
function C4:GetDevices()
  return {
    [1] = { driverFileName = "Extend.Light.c4z", roomName = "Study", deviceName = "Desk" },
    [2] = { driverFileName = "Other.c4z" },
  }
end
local status = "Not paired"
function GetDeviceProperties(id)
  assert(id == 1)
  return { ["Driver Status"] = status, ["Source Room"] = "Library", ["Source Device"] = "Lamp" }
end
local hasCatalog = false
function SendUIRequest()
  return hasCatalog and "<catalog>yes</catalog>" or "<catalog>no</catalog>"
end
function UpdateProperty(name, value)
  Properties[name] = value
end
function EC.Request(p)
  requested = p
end
function C4:Base64Decode()
  return JSON:encode(params)
end
function page.send(_, data)
  response = data
end
Properties["Driver Status"] = status
local owner = {
  rest = function() end,
  client = { paired = function() end, commands = {
    Enroll = function(p)
      sent = p
    end,
  } },
  paired = function()
    return false
  end,
  invite = function(address)
    invited = address
  end,
}
require("c4.setup").install(owner)
local function request(share, action, check, showAll)
  params =
    { request = "fixture", showAll = showAll, share = share, action = action, address = "192.0.2.2", check = check }
  response = nil
  UIR.EXTEND_SETUP({})
  return assert(response)
end
for _, value in pairs(require("c4.light_link").connected) do
  status = value
  local filtered = request(false)
  assert(filtered.connected == 1 and #filtered.lights == 0)
  assert(request(false, nil, nil, true).lights[1].status == value)
  assert(request(false, "enroll").error and not sent)
end
status = "Waiting for connector"
assert(#request(false).lights == 1 and not sent)
status = "Not paired"
assert(request(false, "enroll").sent and sent.LOCAL_ADDRESS)
request(true, "request")
assert(requested.ADDRESS == "192.0.2.2" and not requested.KEY and not requested.CONTROL)
assert(invited == "192.0.2.2" and request(true, "approve").error)

hasCatalog = true
Properties["Driver Status"] = "Not paired"
local paired = request(false)
assert(paired.host == 1 and paired.status == "Paired through Extend Light")
assert(require("c4.setup").initialStatus() == paired.status)
assert(request(true, "request").error)

local metrics = require("c4.performance")
assert(not metrics:report().enabled)
Properties["Latency Diagnostics"] = "On"
OPC.Latency_Diagnostics()
local store, bundle = ShimFiles("C4Z_ROOT"), ShimFiles("C4Z/c4z")
local function prepare(family)
  params = { request = "fixture", action = "prepare", family = family }
  response = nil
  UIR.EXTEND_SETUP({})
  assert(ShimPendingAdds() == 0)
  return assert(response)
end
local updates = require("c4_fixtures").captureTcpClient()
for family, file in pairs(packages) do
  assert(prepare(family).error:find(file, 1, true))
  bundle[file] = "current"
  assert(request(false).host == 1 and not store[file])
  assert(prepare(family).ready and store[file] == "current")
  -- An unused store copy without an unpacked version needs refreshing.
  store[file] = "old"
  assert(prepare(family).ready and store[file] == "current")
  -- A file in the store does not establish that Director can load it.
  local add, refused = C4.AddDevice, false
  function C4:AddDevice(packageName, _, _, callback)
    assert(packageName == file and store[file] == "current")
    callback(0, { Value = "Unable to load driver " .. file })
  end
  project:addSelected({ file = file, room = 8, name = "Desk" }, error):next(function(receipt)
    refused = receipt == nil
  end)
  C4.AddDevice = add
  assert(refused and not next(C4:GetDevicesByC4iName(file) or {}))
  assert(prepare(family).ready)
  local id
  project:addSelected({ file = file, room = 8, name = "Desk" }, error):next(function(receipt)
    id = receipt.id
  end)
  assert(not id and ShimPendingAdds() == 1)
  ShimAnswerAdds()
  assert(C4:GetDevicesByC4iName(file)[id] == "Desk")
  -- A running item can outlive a missing store file.
  store[file] = nil
  assert(prepare(family).ready and store[file] == "current")
  -- A running child with no readable version keeps its store copy.
  bundle[file] = "newer"
  assert(prepare(family).ready and store[file] == "current")
end
assert(#updates.writes == 6)
updates.restore()

-- A failed device update stays on the page until one succeeds.
local light, attempts, failing = packages.dimmer, 0, true
local client = C4.CreateTCPClient
function C4:CreateTCPClient()
  local handlers = {}
  return {
    OnConnect = function(self)
      return self
    end,
    OnRead = function(self, callback)
      handlers.read = callback
      return self
    end,
    OnError = function(self, callback)
      handlers.error = callback
      return self
    end,
    Close = function() end,
    Connect = function(self)
      attempts = attempts + 1
      if failing then
        handlers.error(self, 61, "refused")
      else
        handlers.read(self)
      end
    end,
  }
end
local function start()
  store[light], attempts = nil, 0
  require("c4.setup").install(owner)
end
start()
assert(attempts == 1 and request(false).outdated == true)
-- One automatic retry, then only when asked.
store[light] = nil
ShimFireTimers("DeviceUpdate")
assert(attempts == 2 and request(false).outdated)
store[light] = nil
ShimFireTimers("DeviceUpdate")
assert(attempts == 2)
assert(request(false, "update").sent and attempts == 3 and request(false).outdated)
store[light], failing = nil, false
assert(request(false, "update").sent and attempts == 4 and not request(false).outdated)
-- The automatic retry clears it too.
failing = true
start()
assert(request(false).outdated)
store[light], failing = nil, false
ShimFireTimers("DeviceUpdate")
assert(attempts == 2 and not request(false).outdated)
C4.CreateTCPClient = client

local install = metrics:report().operations["commissioning.package_install"]
assert(install.count == 36 and install.outcomes.ok == 30 and install.outcomes.failed == 6)

-- The connector's local start ends before any scheduled reconnect.
local connector = require("c4.connector")
connector.start()
assert(metrics:report().operations["connector.start"].count == 1)
connector.destroy()

-- Without a DriverCentral license nothing can start the connection again until the license is back.
params = { request = "stopped" }
connector.licensed(false)
UIR.EXTEND_SETUP({ DATA = "x" })
assert(response.error:find("unavailable") and not response.address)
connector.licensed(true)
UIR.EXTEND_SETUP({ DATA = "x" })
assert(not response.error and response.address == "192.0.2.1")
connector.destroy()
