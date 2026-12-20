-- Use the standard receiver and its built-in Latency Diagnostics.
local foundation = require("extend.foundation")
local receiver = require("bench.receiver")
for name, command in pairs(receiver.commands) do
  EC[name] = command
end
foundation.install({
  start = function()
    receiver.start()
  end,
  destroy = receiver.destroy,
})
