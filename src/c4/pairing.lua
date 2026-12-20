-- The pairing format identifies the authority profile on disk and during setup.
-- Only an explicit code comparison can replace an earlier trust relationship.
local persist = require("lib.persist")
local format = "pair2"
local Pairing = { prefix = format .. " " }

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
