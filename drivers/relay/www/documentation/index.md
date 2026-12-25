<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# Extend Relay

This device switches the relays of a Card Access WCS10-R in another project.

Use C4 Extend Connector in the destination project to add one module. In
Connections, bind **SPST Relay Port 1** and **SPST Relay Port 2** to separate
local consumers. Use **Internal Magnetic Contact** for a contact sensor. Open
the bound device for Programming.

## Temperature

**TEMPERATURE** and **LOCAL_TEMPERATURE** are read-only variables with the
original module's readings. Use them in Programming. They appear once the
original has reported a temperature, and both Connectors must be updated. While
the link is down they keep the last reading, so check **Driver Status** before
relying on them. The reading is taken at the module and can differ from the air
around it.

The original names no unit, so compare it with a thermometer before using a
threshold. A reading of exactly 0 is not shared until the temperature has
changed since the projects connected.

The **Temperature** connection sends **TEMPERATURE** to a driver that accepts a
temperature sensor. It sends nothing until **TEMPERATURE** appears. To show it
in the Control4 app, add Control4's **Temperature Display Driver** to the room
and connect its **Temperature In** here. Control4 can also connect that display
to other rooms that have no thermostat. In Connections, open the display driver
and disconnect any room that should not show this temperature.

**Temperature Scale** starts at Fahrenheit. If the app's temperature is far from
a thermometer's, select the other unit. This does not change the variables. The
connection also keeps the last reading while the link is down, so check **Driver
Status** if it looks old, and do not control heating or cooling with it.

## Status and diagnostics

Source Room and Source Device identify the original module. A restored state
updates the consumer silently. A live event applies only to its own port. A
relay report describes the output, not the attached equipment.

Enable Latency Diagnostics to time local command dispatch and feedback
processing. Print the timing summary under Actions and turn diagnostics off when
finished.

**SkiAlpine Labs** · Control4 Extend
