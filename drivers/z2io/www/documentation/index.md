<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Z2IO</span>

<!-- #embed ../../../../documentation/from-connector.md -->

The relays, contacts, IR outputs, temperature and humidity of a Control4 C4-Z2IO
in another Control4 project.

> [!IMPORTANT]
> This has not been tested with a real module. Test every port before you rely
> on it.

## Set It Up

<!-- #embed ../../../../documentation/relay-wiring.md -->

The original's **IO Options** decide which relays and contacts exist. Change
them, and the sensor offsets, on the original.

## IR Outputs

Connect a TV or other IR device to **IR Output 1** or **IR Output 2**. Its codes
go out through the original's port with the same number, and it needs no device
in the original project. The original project's Connector connects itself to
that port when it sends the first code. Leave that connection in place.

Connect each IR device in one project only, or both can send at once. Devices
that need an inverted or no-carrier IR setting are not supported.

## Temperature and Humidity

Connect **Temperature Internal**, **Temperature External** or **Humidity** to a
driver that accepts the sensor, such as Control4's **Temperature Display
Driver**. Control4 may connect the display to other rooms too. Disconnect any
room that should not show it. The external reading needs a probe on the
original.

In Programming, use the original's variables: **LOCAL_TEMPERATURE_F**,
**LOCAL_TEMPERATURE_C**, **REMOTE_TEMPERATURE_F**, **REMOTE_TEMPERATURE_C** and
**LOCAL_HUMIDITY**. Each appears after its first reading. Do not control heating
or cooling with them.

## When the Projects Are Disconnected

<!-- #embed ../../../../documentation/relay-offline.md -->

IR codes are not sent either. If the connection drops while an IR button is
held, the original stops repeating the code.

## When Something Is Wrong

<!-- #embed ../../../../documentation/device-status.md -->
