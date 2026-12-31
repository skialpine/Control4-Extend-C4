-- A repaired companion keeps its identity and refuses frames from the retired route.
require("c4_shim")
require("lib.utils")
local Child = require("c4.child")
local endpoint = require("extend.endpoint").new()
local light = { endpoint = endpoint }
local frames, owned = {}, "old"
function light:connect(key)
  return self.endpoint:select(key)
end
function light:disconnect()
  self.endpoint:disconnect()
end
function UpdateProperty() end
function SendUIRequest(host, command, p)
  assert(host == 14 and command == "EXTEND_OWNS")
  return p.KEY == owned and "<owned>yes</owned>" or "<owned>no</owned>"
end
function C4:SendToDevice(host, command, p)
  assert(host == 14)
  frames[#frames + 1] = { command, p.KEY, p.TAG, p.DATA and C4:Base64Decode(p.DATA) }
end
local function assignment(key, host)
  return { HOST = tostring(host or 14), KEY = key, ORIGIN = "project", TAG = key .. "Session", DIMS = "yes" }
end
assert(UIR.EXTEND_UNUSED() == "<unused>no</unused>")
assert(not Child.start(light))
assert(UIR.EXTEND_UNUSED() == "<unused>yes</unused>")
EC.ExtendAttach(assignment("old"))
assert(UIR.EXTEND_UNUSED() == "<unused>no</unused>")
ShimPersistLand()
assert(UIR.EXTEND_SELECTED(assignment("old")) == "<selected>yes</selected>")
EC.ExtendOffline(assignment("old"))
EC.ExtendAttach(assignment("replacement"))
assert(#frames == 1 and not endpoint.session)
owned = "replacement"
EC.ExtendAttach(assignment(owned, 15))
assert(#frames == 1 and not endpoint.session)
EC.ExtendAttach(assignment(owned))
assert(#frames == 2 and frames[2][2] == owned and endpoint.target == owned)
local session = endpoint.session
EC.ExtendOffline(assignment("old"))
local stale = assignment("old")
stale.DATA = C4:Base64Encode("event oldSession 1 Top/press_2\n")
EC.ExtendFrame(stale)
assert(endpoint.session == session and not session.sequence and #frames == 2)
ShimPersistLand()
assert(UIR.EXTEND_SELECTED(assignment(owned)) == "<selected>yes</selected>")
-- Deleting the device ends its session, if it has one.
OnDriverRemovedFromProject()
assert(#frames == 3 and frames[3][1] == "ExtendWrite" and frames[3][4] == "close " .. owned .. "Session\n")
EC.ExtendOffline(assignment(owned))
OnDriverRemovedFromProject()
assert(#frames == 3)
package.loaded["c4.child"] = nil
assert(require("c4.child").start(light))
assert(frames[4][1] == "ExtendReady" and frames[4][2] == owned)
