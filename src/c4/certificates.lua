-- A custom profile is applied only to an already authorized project pair.
local credentials = require("extend.credentials")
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

local function check(profile, address)
  local ssl = require("openssl")
  -- The binding's get() passes UTC through local mktime. Compare ASN.1
  -- timestamps directly so changing the project time zone cannot extend trust.
  local function timestamp(value)
    local new = value:type() == ssl.asn1.UTCTIME and ssl.asn1.new_utctime or ssl.asn1.new_generalizedtime
    local epoch = 946684800
    local days, seconds = new(epoch):diff(value)
    return epoch + days * 86400 + seconds
  end
  local authority = assert(ssl.x509.read(profile.ca))
  local start, expiry = timestamp(authority:notbefore()), timestamp(authority:notafter())
  local cert = profile.cert and assert(ssl.x509.read(profile.cert))
  if cert then
    start = math.max(start, timestamp(cert:notbefore()))
    expiry = math.min(expiry, timestamp(cert:notafter()))
  end
  -- Before the chain, which also fails for an expired certificate but can't say why.
  if start > os.time() or expiry <= os.time() then
    return nil, "A certificate has expired or isn't valid yet. Check its dates and the controller clock."
  end
  if cert then
    local trust = ssl.x509.store.new()
    assert(trust:add(authority))
    local role = address and "server" or "client"
    if not cert:check(trust, nil, "ssl" .. role) then
      return nil, "Enter a valid " .. role .. " certificate signed by the selected CA."
    end
    if address and not cert:check_ip_asc(address) then
      return nil, "The server certificate must include the destination IP address."
    end
    local key = assert(ssl.pkey.read(profile.key, true))
    if not cert:check(key) then
      return nil, "Enter the private key matching the local certificate."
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
