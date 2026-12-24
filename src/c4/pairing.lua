-- The pairing format identifies the authority profile on disk and during setup.
-- Only a new pairing can replace an earlier trust relationship.
local persist = require("lib.persist")
local format = "pair2"
local Pairing = {
  prefix = format .. " ",
  -- The project that uses the devices asks the original project to send its request.
  invite = format .. " invite\n",
  window = 120000,
  unanswered = "No answer. Check that C4 Extend Connector in the other project is up to date and not paired. "
    .. "Then choose Pair in both projects within two minutes, one to use lights and one to share",
}

function Pairing.read(slot)
  local record = persist:get(slot, nil, true)
  if record and record.format == format then
    return record
  end
end

-- Bind confirmation to the public authority exchanged for this pairing.
function Pairing.reference(record)
  return C4:Hash("SHA256", record.trust or record.root, { return_encoding = "HEX" })
end

function Pairing.save(slot, record)
  record.format = format
  persist:set(slot, record, true)
end

return Pairing
