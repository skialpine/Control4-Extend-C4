-- A custom profile is applied only to an already authorized project pair.
local credentials = require("extend.credentials")
local reader = require("extend.certificate")
local fields = {
  ca = { key = "Extend.Authority", file = "extend-authority.pem", label = "CA Certificate" },
  cert = { key = "Extend.Certificate", file = "extend-local.pem", label = "Local Certificate" },
  key = { key = "Extend.PrivateKey", file = "extend-local-key.pem", label = "Local Private Key", private = true },
}
local id = tostring(C4:GetDeviceID())
for _, spec in pairs(fields) do
  spec.file = id .. "-" .. spec.file
end
local store = credentials(fields)
local M = { automatic = "Automatic", custom = "Custom server", mutual = "Mutual TLS", fields = fields }

function M.required(mode, server, kind)
  return mode ~= M.automatic and (kind == "ca" or server or mode == M.mutual)
end

function M.input(value, kind)
  if value:find("-----BEGIN", 1, true) then
    return store.normalize(value, kind)
  end
  if not store.managed(value) then
    return store.readFile(value, kind)
  end
end

local reasons = {
  dates = "A certificate has expired or isn't valid yet. Check its dates and the controller clock.",
  ca = "Enter a CA certificate in CA Certificate.",
  authority = "The local certificate must be signed by the selected CA.",
  purpose = "Enter a %s certificate. This one is for another purpose.",
  key = "Enter the private key matching the local certificate.",
  address = "The server certificate must include the destination IP address.",
}

local function check(profile, address)
  local role = address and "server" or "client"
  local problem, expiry = reader.problem({
    ca = profile.ca,
    cert = profile.cert,
    key = profile.key,
    role = role,
    address = address,
  }, os.time())
  if problem then
    return nil, reasons[problem]:format(role)
  end
  -- Before OS 3.4.1 a driver has no OpenSSL. The connection then checks the signature.
  local available, ssl = pcall(require, "openssl")
  if available and profile.cert then
    local cert, trust = assert(ssl.x509.read(profile.cert)), ssl.x509.store.new()
    assert(trust:add(assert(ssl.x509.read(profile.ca))))
    if not cert:check(trust, nil, "ssl" .. role) then
      return nil, "Enter a valid " .. role .. " certificate signed by the selected CA."
    end
    if not cert:check(assert(ssl.pkey.read(profile.key, true))) then
      return nil, reasons.key
    end
  end
  return expiry
end

function M.profile(mode, address, draft)
  if mode ~= M.automatic and mode ~= M.mutual and mode ~= M.custom then
    return nil, "Choose a certificate mode."
  end
  local profile = {}
  for _, kind in ipairs({ "ca", "cert", "key" }) do
    if M.required(mode, address ~= nil, kind) then
      if draft and draft[kind] ~= nil then
        profile[kind] = draft[kind]
      else
        profile[kind] = store.stored(kind)
      end
      if not profile[kind] then
        return nil, "Enter " .. fields[kind].label .. "."
      end
    end
  end
  if profile.ca then
    local ok, expiry, reason = pcall(check, profile, address)
    if not ok or not expiry then
      return nil, ok and reason or "Check the certificate and unencrypted key format."
    end
    profile.expiry = expiry
  end
  return profile
end

function M.cleanup()
  assert(C4:FileSetDir("C4Z") ~= false)
  for _, spec in pairs(fields) do
    if C4:FileExists(spec.file) then
      C4:FileDelete(spec.file)
      assert(not C4:FileExists(spec.file))
    end
  end
end

-- Keep the verified session's working files. On revocation remove every
-- stored value even when a working file cannot be deleted.
function M.save(profile)
  local saved = true
  for kind in pairs(fields) do
    if not store.save(profile and profile[kind] or "", kind) then
      saved = false
    end
  end
  return saved
end

function M.options(profile, testing)
  local function path(kind)
    if not testing then
      return assert(store.path(kind))
    end
    -- NetPortOptions requires files. The template's path() reads persistent
    -- values, so a trial writes only the disposable working copies.
    local file = fields[kind].file
    assert(C4:FileSetDir("C4Z") ~= false)
    FileWrite(file, profile[kind], true)
    assert(FileRead(file) == profile[kind])
    return "./" .. file
  end
  local options = { CACERTFILE = path("ca") }
  if profile.cert then
    options.CERTIFICATE = path("cert")
    options.PRIVATE_KEY = path("key")
  end
  return options
end

function M.watch(expiry, expired)
  local remaining = expiry - os.time()
  if remaining <= 0 then
    expired()
  else
    SetTimer("CustomExpiry", math.min(86400, remaining) * 1000, function()
      M.watch(expiry, expired)
    end)
  end
end

return M
