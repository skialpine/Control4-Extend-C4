local metrics = require("extend.performance")({
  ["relay.dispatch"] = true,
  ["relay.feedback"] = true,
  ["light.dispatch"] = true,
  ["light.feedback"] = true,
  ["light.readback"] = true,
  ["level.publish"] = true,
  ["level.forward"] = true,
  ["gesture.publish"] = true,
  ["gesture.forward"] = true,
  ["subscription.confirm"] = true,
  ["catalog.refresh"] = true,
  ["catalog.transfer"] = true,
  ["commissioning.catalog_matches"] = true,
  ["commissioning.package_install"] = true,
  ["commissioning.add"] = true,
  ["connector.start"] = true,
  ["remote.answer"] = true,
}).shared

local json = require("JSON")
require("extend.foundation").diagnostics(metrics, "Extend", function(report)
  return json:encode(report)
end)

return metrics
