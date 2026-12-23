-- Certificate checks on an OS that gives drivers no OpenSSL. Runs in a folder of test certificates.
require("c4_shim")
package.loaded.openssl = nil
package.preload.openssl = function()
  error("module 'openssl' not found")
end
local tls = require("c4.certificates")
local function read(name)
  local file = assert(io.open(name))
  local text = file:read("*a")
  file:close()
  return text
end
local function check(address, cert, key, authority)
  local profile, reason = tls.profile(tls.mutual, address, {
    ca = read((authority or "ca") .. ".pem"),
    cert = read(cert .. ".pem"),
    key = read((key or cert) .. ".key"),
  })
  return profile and "ok" or reason
end
local function refused(text, ...)
  local reason = check(...)
  assert(reason:find(text, 1, true), reason)
end
local here = "192.0.2.2"
assert(check(here, "server") == "ok")
assert(check(nil, "client") == "ok")
refused("signed by the selected CA", here, "server", nil, "other")
refused("destination IP address", "192.0.2.3", "server")
refused("matching the local certificate", here, "server", "client")
refused("server certificate", here, "client")
refused("client certificate", nil, "server")
local custom = assert(tls.profile(tls.custom, nil, { ca = read("ca.pem") }))
local now = os.time
os.time = function()
  return now() + 86400
end
refused("expired", here, "server")
os.time = now
assert(custom.expiry > os.time() and not custom.cert)
assert(select(2, tls.profile(tls.custom, nil, { ca = "-----BEGIN CERTIFICATE-----\nAAAA\n-----END CERTIFICATE-----" })))
-- Issuing the automatic certificates needs OpenSSL, so this project can't add another's devices.
local status
function UpdateProperty(name, value)
  status = name == "Driver Status" and value or status
end
require("c4.receiver").commands.Enroll({ LOCAL_ADDRESS = here, ADDRESS = "192.0.2.9" })
assert(status and status:find("3.4.1", 1, true), status)
