-- The messages to an SR-250 or SR-260 remote. It sleeps between uses and loses some of them, so each goes out
-- once the one before it was answered, and is repeated when it isn't.
local metrics = require("c4.performance")
local Messages = {
  -- The longest message that arrives whole, with its line end.
  LONGEST = 62,
}

local PROFILE, CLUSTER = 0xC25C, 1
-- Control4's network messages, and their endpoint.
local NETWORK, NODE = 0xC25D, 0xC4
local ANSWER, TRIES, AWAKE = 1500, 3, 30

--- @param lost fun(slots: string[], asleep: boolean) The remote didn't answer the messages of these slots. It isn't
--- asleep if it said something meanwhile: it reads all of a menu before it answers, and a long one takes a while.
function Messages.new(lost)
  local messages = {}
  local queue, waiting, left, sequence, orders, heard = {}, nil, nil, 0, 0, 0

  function messages.raw(text)
    C4:SendZigbeePacket(text .. "\r\n", PROFILE, CLUSTER, 0, 1, 1)
  end

  -- Tells the remote that nothing more is coming, as Control4's driver does each time its last message is
  -- answered or lost. The remote goes to sleep some seconds later, and wakes with its next key.
  local function rest()
    orders = (orders + 1) % 256
    C4:SendZigbeePacket(string.char(1, orders, 4), NETWORK, CLUSTER, 0, NODE, NODE)
  end

  function messages.stop()
    queue, waiting = {}, nil
    CancelTimer("RemoteAnswer")
  end

  local function transmit()
    waiting.tries, waiting.heard = waiting.tries + 1, false
    SetTimer("RemoteAnswer", ANSWER, function()
      if waiting.tries < TRIES then
        return transmit()
      end
      metrics:finish(waiting.span, "lost")
      local slots, asleep = { waiting.slot }, not waiting.heard
      for _, message in ipairs(queue) do
        slots[#slots + 1] = message.slot
      end
      messages.stop()
      lost(slots, asleep)
      rest()
    end)
    messages.raw(waiting.text)
  end
  local function number()
    sequence = sequence % 0xFFFF + 1
    return ("%04x"):format(sequence)
  end
  local function pump()
    if not waiting and #queue > 0 then
      waiting = table.remove(queue, 1)
      waiting.id = number()
      waiting.text = "0" .. waiting.kind .. waiting.id .. " " .. waiting.text
      waiting.span = metrics:start("remote.answer")
      transmit()
    end
  end

  --- Sends a message. A newer one of the same slot replaces one that hasn't gone out.
  --- @param kind string "s" sets something, "i" asks for something to be done and "g" gets a value.
  --- @param reply? fun(value: string|nil) Gets the value that the remote answers with.
  function messages.send(kind, text, slot, reply)
    local entry = { kind = kind, text = text, slot = slot, tries = 0, reply = reply }
    for index, queued in ipairs(queue) do
      if queued.slot == slot then
        queue[index] = entry
        return
      end
    end
    queue[#queue + 1] = entry
    pump()
  end

  --- Sends a message once to a remote that is asleep. The controller keeps it until the remote looks for one, which
  --- it does about once a minute.
  function messages.leave(kind, text)
    left = number()
    messages.raw("0" .. kind .. left .. " " .. text)
  end

  --- Drops the messages that haven't gone out, of the slots that start with this.
  function messages.withdraw(slots)
    for index = #queue, 1, -1 do
      if queue[index].slot:sub(1, #slots) == slots then
        table.remove(queue, index)
      end
    end
  end

  function messages.answered(id, value)
    if waiting and waiting.id == id then
      CancelTimer("RemoteAnswer")
      metrics:finish(waiting.span, "ok")
      local reply = waiting.reply
      waiting = nil
      if reply then
        reply(value)
      end
      if #queue > 0 then
        pump()
      elseif not waiting then
        rest()
      end
    elseif id == left and not waiting then
      rest()
    end
  end

  --- @return boolean pending Whether the remote still has to answer something.
  function messages.pending()
    return waiting ~= nil
  end

  --- The remote said something, so it is awake for a while.
  function messages.heard()
    heard = os.time()
    if waiting then
      waiting.heard = true
    end
  end
  function messages.awake()
    return os.time() - heard <= AWAKE
  end
  return messages
end

return Messages
