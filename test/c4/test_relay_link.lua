require("c4_shim")
require("lib.utils")
local Relay = require("c4.relay_link")
local sent, writes, emit = {}, {}, {}
function UpdateProperty() end
function C4:SendToProxy(port, value)
  sent[#sent + 1] = port .. " " .. value
end
local channel = {
  watch = function(port, callback)
    emit[port] = callback
    return function()
      emit[port] = nil
    end, function()
      if port ~= 202 then
        return port == 101
      end
    end
  end,
  command = function(port, action)
    writes[#writes + 1] = port .. " " .. action
    return true
  end,
}
local child = Relay.new()
local function connect(tag)
  local server
  local receive = child.connectPorts(tag, function(frame)
    assert(server.receive(frame))
  end)
  server = Relay.open(channel, tag, receive)
  server.offer()
  return server
end
local server = connect("one")
assert(#writes == 0 and #sent == 2)
assert(RFP[100](100, "CLOSE") and writes[1] == "100 close")
assert(RFP[101](101, "OPEN") and writes[2] == "101 open")
assert(#sent == 2 and not RFP[100](100, "TRIGGER") and not RFP[202])
assert(not server.receive("relay one 202 close\n"))
emit[100](true)
emit[100](true)
emit[202](false)
assert(sent[3] == "100 CLOSED" and sent[4] == sent[3] and sent[5] == "202 OPENED")
OBC[100](100, "RELAY", true)
assert(sent[6] == "100 STATE_CLOSED")
child.disconnect()
server.close()
assert(not RFP[101](101, "CLOSE") and not next(emit))
server = connect("two")
assert(#writes == 2 and #sent == 8 and not server.receive("relay one 101 close\n"))
child.disconnect()
server.close()
