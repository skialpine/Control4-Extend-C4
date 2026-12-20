return function(address, previous)
  local expiry, serialNo
  local ssl = require("openssl")
  local x509 = ssl.x509
  local function request(name)
    local csr, public, private = C4:GenerateCSR_RSA("SHA256", 2048, "/CN=" .. name)
    assert(csr and public and private)
    local req = assert(x509.req.read(csr))
    assert(req:verify())
    return req, assert(ssl.pkey.read(private, true))
  end
  local function issue(req, serial, signer, ca)
    local c = assert(x509.new(serial, req))
    local function ext(name, value, critical)
      return assert(x509.extension.new_extension({ object = name, value = value, critical = critical or false }, true))
    end
    local fields = ca
        and {
          ext("basicConstraints", "CA:FALSE", true),
          ext("keyUsage", "digitalSignature,keyEncipherment", true),
          ext("extendedKeyUsage", "serverAuth"),
          ext("subjectAltName", "IP:" .. address),
        }
      or {
        ext("basicConstraints", "CA:TRUE,pathlen:0", true),
        ext("keyUsage", "keyCertSign,cRLSign", true),
      }
    -- RFC 7093 method 4. Hash the authority's public SubjectPublicKeyInfo
    -- so renewals use the same identifier without storing another value.
    local public = assert((ca or c):pubkey():export("der"))
    local id = assert(C4:Hash("SHA256", public, { return_encoding = "NONE" }))
    assert(#id == 32)
    -- The binding has no issuer context for keyid. Supply DER directly:
    -- a [0] keyIdentifier inside a sequence, or a subject octet string.
    fields[#fields + 1] = assert(x509.extension.new_extension({
      object = ca and "authorityKeyIdentifier" or "subjectKeyIdentifier",
      value = (ca and string.char(0x30, 34, 0x80, 32) or string.char(0x04, 32)) .. id,
    }, false))
    assert(c:extensions(fields))
    expiry = os.time() + (ca and 90 or 1825) * 86400
    c:validat(os.time() - 60, expiry)
    assert(c:sign(signer, ca or c, "sha256"))
    local pem = assert(c:export("pem"))
    assert(pem:find("BEGIN CERTIFICATE", 1, true))
    return assert(x509.read(pem))
  end
  local key, root
  if previous then
    root = assert(x509.read(previous.trust))
    key = assert(ssl.pkey.read(previous.caKey, true))
    serialNo = previous.serial + 1
  else
    local authority
    authority, key = request("Extend Root")
    root = issue(authority, 1, key, nil)
    serialNo = 2
  end
  assert(root:check(key))
  local caKey = key:export("pem")
  local server, own = request("extend-light")
  local listener = issue(server, serialNo, key, root)
  assert(listener:verify(root:pubkey()))
  assert(listener:check(own))
  local cert, secret, trust = listener:export("pem"), own:export("pem"), root:export("pem")
  assert(secret:find("PRIVATE KEY", 1, true))
  return {
    cert = cert,
    secret = secret,
    trust = trust,
    caKey = caKey,
    serial = serialNo,
    expiry = expiry,
    address = address,
  }
end
