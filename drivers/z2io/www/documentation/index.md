<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# Extend Z2IO

Extend Z2IO goes in the destination project. It uses the relays, contacts,
sensors and IR outputs of a Control4 C4-Z2IO that stays in the original project.
Update both Connectors, then add it once through C4 Extend Connector in the
destination project.

**This has not been tested with a real module.** Relays and contacts were only
simulated, and no IR signal has been checked at a device. Test every port you
use before relying on it.

In Connections, use the ports with the same names as on the original module. The
original's **IO Options** decide which relays and contact inputs exist. Ports it
does not have show no state here. Change that setting and the sensor offsets on
the original.

## Relays and contacts

In the original project, each relay port you use needs its own **Generic Gas
Fireplace** device, and each contact its own **Contact Switch**. Without one,
the port shows no state and can't be switched. In the destination project,
connect your own device to the port and use it for Programming. Reconnecting
restores known states without triggering a new event.

**Test with the equipment in view.** Keep a shut-off timer in the original
project for fireplaces, heaters and similar equipment.

## IR outputs

In the destination project, connect a TV or other IR device to **IR Output 1**
or **IR Output 2**. Its codes go out through the original's port with the same
number, so it needs no device in the original project. The original project's
Connector connects itself to that port when it sends the first code. Leave that
connection in place.

Connect each IR device in one project only, or both can send at once. Devices
that need an inverted or no-carrier IR setting are not supported.

## Temperature and humidity

The original's variables, **LOCAL_TEMPERATURE_F**, **LOCAL_TEMPERATURE_C**,
**REMOTE_TEMPERATURE_F**, **REMOTE_TEMPERATURE_C** and **LOCAL_HUMIDITY**, are
here as read-only variables. Each appears after its first reading. The remote
ones need an external probe. A reading of exactly 32 °F, 0 °C or -40° is not
shared until the value has changed since the projects connected, because the
original also shows those values when it has no reading.

**Temperature Internal** sends the local reading, **Temperature External** the
remote one and **Humidity** the humidity to drivers that accept these sensors,
such as Control4's **Temperature Display Driver**. Control4 can also connect
that display to other rooms. In Connections, disconnect any room that should not
show it. Readings are whole degrees Fahrenheit and whole percent. Do not control
heating or cooling with them.

## When the link is down

Commands, including Off, and IR codes are not sent and not repeated later. Your
devices keep showing the last state and reading, so check **Driver Status**. If
the link drops while an IR button is held, the original stops repeating the
code. If the network fails without the Connector noticing, a command or code can
be lost or arrive late, and a held button can keep repeating until it notices.

## Status and diagnostics

Check Source Room and Source Device in Properties. Enable Latency Diagnostics to
measure local feedback processing and print the summary under Actions.

**SkiAlpine Labs** · Control4 Extend
