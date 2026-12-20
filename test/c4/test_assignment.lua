-- Run the real receiver with a synthetic authenticated offer. No hardware.
require("c4_shim")
require("lib.utils")
local saved, reply, subscriptions, state
local store = require("lib.persist")
function store:get()
  return saved
end
function store:set(_, value)
  saved = value
end
package.loaded["c4.identity"] = function()
  return { trust = "fixture", expiry = os.time() + 172800 }
end
local receiver = require("c4.receiver")
local token = string.rep("a", 64)
function C4:Hash(_, input)
  if input == "token" then
    return token
  end
  return input
end
function C4:GetDeviceID()
  return 3
end
local packageFile = "Extend.Light.c4z"
function C4:GetDevices()
  return { [2] = { driverFileName = packageFile, deviceName = "Reading lamp" } }
end
function SendUIRequest(_, command, params)
  assert(command == "EXTEND_SOURCE_MATCH" and params.ORIGIN == "abcd/lamp/1/2")
  return reply
end
function C4:UUID()
  return "session"
end
function C4:CreateServer()
  return true
end
function C4:CreateTLSServer()
  return true
end
function C4:DestroyServer() end
function C4:ServerSend(_, frame)
  if frame:match("^subscribe ") then
    subscriptions = subscriptions + 1
  end
end
function UpdateProperty(key, value)
  if key == "Driver Status" then
    state = value
  end
end
local companion = { endpoint = {} }
function companion:disconnect()
  self.endpoint.session = nil
end
function companion:connect()
  self.endpoint.session = {}
  return self.endpoint.session
end
receiver.start(companion)
local function offer(answer)
  reply, subscriptions = answer, 0
  EC.Enroll({ ADDRESS = "peer" })
  OnServerDataIn(1, "pair2 " .. token .. "\n", "peer")
  EC.Approve({ CHECK = state:match("^Compare (.+)") })
  OnServerDataIn(2, "token", "peer")
  OnServerDataIn(2, "origin session abcd\n", "peer")
  OnServerDataIn(2, "writable session lamp/1/2\n", "peer")
end
offer("<assigned>yes</assigned>")
assert(not saved and subscriptions == 0 and state == "Already paired with Reading lamp")
packageFile = "Extend.Switch.c4z"
offer("<assigned>yes</assigned>")
assert(not saved and subscriptions == 0)
offer(nil)
assert(not saved and subscriptions == 0 and state == "Check other Extend Lights before pairing")
offer("<assigned>no</assigned>")
assert(saved.target == "lamp/1/2" and saved.origin == "abcd" and subscriptions == 1)
receiver.destroy()
