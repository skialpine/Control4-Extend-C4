<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Relay</span>

<!-- #embed ../../../../documentation/from-connector.md -->

The two relays, magnetic contact and temperature of a Card Access WCS10-R in
another Control4 project.

## Set It Up

<!-- #embed ../../../../documentation/relay-wiring.md -->

The ports are **SPST Relay Port 1**, **SPST Relay Port 2** and **Internal
Magnetic Contact**.

## Temperature

To show the temperature in the Control4 app:

1. Add Control4's **Temperature Display Driver** to the room.
1. In **Connections**, connect its **Temperature In** to **Temperature** on this
   device.
1. Control4 may connect the display to other rooms too. Disconnect any room that
   should not show it.
1. If the reading is far from a thermometer's, change **Temperature Scale** in
   Properties.

In Programming, use the **TEMPERATURE** and **LOCAL_TEMPERATURE** variables.
They appear after the original first reports a temperature, and **Temperature
Scale** does not change them. Compare them with a thermometer before you use a
threshold.

The reading is taken at the module, and stays at its last value while the
projects are disconnected. Do not control heating or cooling with it.

## When the Projects Are Disconnected

<!-- #embed ../../../../documentation/relay-offline.md -->

## When Something Is Wrong

<!-- #embed ../../../../documentation/device-status.md -->
