local foundation = require("extend.foundation")
require("c4.performance")
local connector = require("c4.connector")
--#ifndef DRIVERCENTRAL
connector.updates =
  require("extend.updates").new("skialpine/Control4-Extend-C4", { file = "Extend.ProjectConnector.c4z" })
--#endif
foundation.install(connector)
