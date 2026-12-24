-- The property handlers all run once at startup, as in the base's example drivers.
require("c4_shim")
require("lib.utils")
Properties = {
  ["Driver Status"] = "Connected",
  ["Driver Version"] = "",
  ["Log Level"] = "3 - Info",
  ["Log Mode"] = "Off",
  ["Certificate Mode"] = "Custom server",
  ["Certificate Status"] = "",
  ["CA Certificate"] = "",
  ["Local Certificate"] = "",
  ["Local Private Key"] = "",
}
function C4:UpdateProperty(name, value)
  Properties[name] = value
end
function CheckMinimumVersion()
  return true
end
local shown = 0
function C4:SetPropertyAttribs()
  shown = shown + 1
end
require("c4.certificate_settings")
local started
require("extend.foundation").install({
  start = function()
    started = true
    -- Nothing was entered, so nothing is staged or reported.
    assert(Properties["Certificate Status"] == "" and shown == 0)
    assert(Properties["Driver Status"] == "Initializing")
  end,
  destroy = function() end,
})
OnDriverInit()
OnDriverLateInit()
assert(started)

-- An entry made later is still taken, and cleared.
Properties["CA Certificate"] = "not a certificate"
OnPropertyChanged("CA Certificate")
assert(Properties["CA Certificate"] == "" and Properties["Certificate Status"]:match("^Check CA Certificate"))
