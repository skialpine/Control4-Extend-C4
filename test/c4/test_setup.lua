require("c4_shim")
require("lib.utils")
local project = require("extend.project")
local packages = {
  dimmer = "Extend.Light.c4z",
  experience = "Extend.Switch.c4z",
  relay = "Extend.Relay.c4z",
  keypad = "Extend.Keypad.c4z",
}
if package.preload["c4.setup"] then
  function C4:GetDriverFileName()
    return "Extend.ProjectConnector.c4z"
  end
else
  -- Source runs have no rendered manifest. Packaged runs use the real one.
  local files = { '"Extend.RemoteLink.c4z"' }
  for _, name in pairs(packages) do
    files[#files + 1] = string.format("%q", name)
  end
  package.loaded["lib.embedded"] =
    require("c4_fixtures").builtEmbedded('["example.c4z"] = { ' .. table.concat(files, ", ") .. " },")
end
local page = require("lib.ui.page")
local response, params, sent, requested, invited, receiving
function C4:GetControllerNetworkAddress()
  return "192.0.2.1"
end
function C4:GetDevices()
  return { [2] = { driverFileName = "Other.c4z" } }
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
Properties["Driver Status"] = "Not paired"
local owner = {
  rest = function() end,
  client = {
    paired = function()
      return receiving
    end,
    commands = {
      Enroll = function(p)
        sent = p
      end,
    },
  },
  paired = function()
    return false
  end,
  invite = function(address)
    invited = address
  end,
}
require("c4.setup").install(owner)
local function request(share, action, check)
  params = { request = "fixture", share = share, action = action, address = "192.0.2.2", check = check }
  response = nil
  UIR.EXTEND_SETUP({})
  return assert(response)
end
assert(request(false, "enroll").sent and sent.LOCAL_ADDRESS)
request(true, "request")
assert(requested.ADDRESS == "192.0.2.2" and not requested.KEY and not requested.CONTROL)
assert(invited == "192.0.2.2" and request(true, "approve").error)

-- Devices can be added once the paired project has listed its own.
receiving = {}
function UIR.EXTEND_HAS_CATALOG()
  return "<catalog>no</catalog>"
end
assert(request(false).paired and not request(false).ready)
function UIR.EXTEND_HAS_CATALOG()
  return "<catalog>yes</catalog>"
end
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
  assert(request(false).ready and not store[file])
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
-- Preparing a package doesn't wait for the update of the devices that run it.
assert(#updates.writes == 0)
ShimFireTimers()
assert(#updates.writes == 4)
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
  ShimFireTimers()
end
start()
assert(attempts == 1 and request(false).outdated == true)
-- One automatic retry, then only when asked.
store[light] = nil
ShimFireTimers("DeviceUpdate")
ShimFireTimers()
assert(attempts == 2 and request(false).outdated)
store[light] = nil
ShimFireTimers()
assert(attempts == 2)
-- It answers before the update's wait is over, and a failure shows again after it.
assert(request(false, "update").sent and attempts == 2 and not request(false).outdated)
ShimFireTimers()
assert(attempts == 3 and request(false).outdated)
-- A file that can't be written fails at once.
local write = C4.FileWrite
function C4:FileWrite()
  error("no room", 0)
end
store[light] = nil
assert(request(false, "update").sent and attempts == 3 and request(false).outdated)
C4.FileWrite = write
store[light], failing = nil, false
assert(request(false, "update").sent)
ShimFireTimers()
assert(attempts == 4 and not request(false).outdated)
-- The automatic retry clears it too.
failing = true
start()
assert(request(false).outdated)
store[light], failing = nil, false
ShimFireTimers("DeviceUpdate")
ShimFireTimers()
assert(attempts == 2 and not request(false).outdated)
C4.CreateTCPClient = client

local install = metrics:report().operations["commissioning.package_install"]
assert(install.count == 24 and install.outcomes.ok == 20 and install.outcomes.failed == 4)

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

-- A project that shares its devices can add a remote, once the other project knows them.
local protocol = 6
require("c4.setup").install(owner)
owner.paired = function()
  return true
end
owner.connection = function()
  return { online = true, peer = { protocol = protocol } }
end
function C4:GetDevicesByC4iName(name)
  return name == "roomdevice.c4i" and { ["8"] = "Den" } or {}
end
local remote = "Extend.RemoteLink.c4z"
bundle[remote] = "current"
local function add(room, name)
  params = { request = "fixture", share = true, action = "remote", room = room, name = name }
  response = nil
  UIR.EXTEND_SETUP({})
  ShimAnswerAdds()
  return assert(response)
end
assert(not request(true).rooms and add("8", "Sofa").error:find("not connected", 1, true))
protocol = 7
bundle[remote] = nil
assert(add("8", "Sofa").error == "Could not prepare " .. remote .. ". Update C4 Extend Connector and retry.")
bundle[remote] = "current"
assert(request(true).rooms[1].name == "Den")
assert(add("9", "Sofa").error:find("Choose a room", 1, true) and add("8", "  ").error and not store[remote])
assert(add("8", " Sofa ").added and store[remote] == "current")
