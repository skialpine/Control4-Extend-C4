local tls = require("c4.certificates")
local constants = require("constants")
local Pairing = require("c4.pairing")
local verifying
local staged, mode, owner = {}, tls.automatic
local function show(message)
  local record = owner and owner.read()
  local prefix = record and ((record.mode or tls.automatic) .. " configured. ") or ""
  UpdateProperty("Certificate Status", prefix .. message)
end

local function display()
  local record = owner and owner.read()
  local server = record and record.peer ~= nil
  C4:SetPropertyAttribs("Certificate Mode", verifying and constants.HIDE_PROPERTY or constants.SHOW_PROPERTY)
  for kind, field in pairs(tls.fields) do
    local visible = not verifying and record and tls.required(mode, server, kind)
    C4:SetPropertyAttribs(field.label, visible and constants.SHOW_PROPERTY or constants.HIDE_PROPERTY)
  end
  if verifying then
    show(
      server and "Waiting up to 3 minutes. Apply certificates on the original project now."
        or "Checking the destination connection."
    )
  elseif not record then
    show("Pair in Quick Setup first.")
  elseif mode == tls.automatic then
    show(record.mode and "Choose Apply certificates to restore automatic pairing credentials." or "No files needed.")
  elseif mode == record.mode and not next(staged) then
    show("Check Driver Status and refresh Quick Setup to confirm the connection.")
  else
    local names = {}
    for _, kind in ipairs({ "ca", "cert", "key" }) do
      if staged[kind] then
        names[#names + 1] = tls.fields[kind].label
      end
    end
    local role = server and "Destination server. " or "Original client. "
    show(
      role
        .. (#names > 0 and ("Staged — " .. table.concat(names, ", ") .. ". ") or "")
        .. "Choose Apply certificates in Actions."
    )
  end
end

local function reset()
  staged = {}
  local record = owner and owner.read()
  mode = record and record.mode or tls.automatic
  UpdateProperty("Certificate Mode", mode)
  display()
end

function OPC.Certificate_Mode(value)
  if not gInitialized then
    return
  end
  mode, staged = value, {}
  display()
end

for kind, field in pairs(tls.fields) do
  OPC.suppressDebug[field.label] = true
  OPC[(field.label:gsub(" ", "_"))] = function(value)
    -- Every handler runs once at startup, when there is nothing to stage.
    if value == "" then
      return
    end
    UpdateProperty(field.label, "")
    staged[kind] = tls.input(value, kind) or false
    if not staged[kind] then
      show("Check " .. field.label .. ". Enter PEM text or a readable file path.")
      return
    end
    display()
  end
end

function EC.ReconnectSaved()
  if not owner or not owner.read() then
    show("Pair in Quick Setup first.")
    return
  end
  owner.reconnect()
  reset()
end

function EC.ApplyCertificates()
  if verifying then
    return display()
  end
  local record = owner and owner.read()
  if not record then
    show("Pair in Quick Setup first.")
    return
  end
  local profile, reason = tls.profile(mode, record.peer and record.address, staged)
  if not profile then
    show(reason .. " Other entries are retained. Apply again.")
    return
  end
  record.mode = nil
  if mode ~= tls.automatic then
    record.mode = mode
  end
  verifying = true
  display()
  owner.apply(record, profile, function(slot, verified)
    verifying = nil
    if not slot then
      display()
      show(
        "Edits not saved. Correct them and apply on the destination first, or choose Reconnect with saved certificates."
      )
      return false
    end
    if not tls.save(profile) then
      display()
      show("Check access to the driver folder and apply again.")
      return false
    end
    Pairing.save(slot, verified or record)
    reset()
    return true
  end)
end

return function(adapter)
  if Properties["Certificate Mode"] ~= nil then
    owner, verifying = adapter, nil
    for _, field in pairs(tls.fields) do
      UpdateProperty(field.label, "")
    end
    reset()
  end
end
