<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Relay</span>

<!-- #embed ../../../../documentation/from-connector.md -->

A relay, contact sensor or I/O module in this project that follows the one in
another Control4 project. Its connections match the original you choose:

| Original                                    | Connections                                                                           |
| ------------------------------------------- | ------------------------------------------------------------------------------------- |
| Contact sensor device                       | **Contact Sensor**, **Opened Button Link** and **Closed Button Link**                 |
| Relay device, such as Generic Gas Fireplace | **Relay**, **Contact Sensor**, **Opened Button Link** and **Closed Button Link**      |
| Card Access WCS10-R                         | **SPST Relay Port 1** and **2**, **Internal Magnetic Contact** and **Temperature**    |
| Control4 CXZ-RCR1-B                         | **Relay Port 1** to **4** and **Contact Sensor 1** to **4**                           |
| Control4 C4-Z2IO                            | Its relays and contacts, **IR Output 1** and **2**, two temperatures and **Humidity** |

> [!WARNING]
> Relays switch real equipment. Test with the equipment in view, and keep a
> shut-off timer in the original project for heaters, fireplaces and similar
> equipment.

> [!NOTE]
> The WCS10-R's relays and temperature have been tested with a real module.
> Everything else has been tested with simulated devices only. Test each port
> before you rely on it.

## A Single Relay or Contact

Add it in **Quick Setup** on C4 Extend Connector. Then use it in any of these
ways:

- In **Programming**, use this device's **Opened** and **Closed** events.
- In **Connections**, connect **Opened Button Link** or **Closed Button Link**
  to a light or another device, to press it when the original opens or closes.
- To switch a relay from this project, add a device such as **Generic Gas
  Fireplace** here and connect it to **Relay** in **Connections**. To show a
  contact here, add a **Contact Switch** and connect it to **Contact Sensor**.
  Extend Relay itself does not appear in the Control4 app.

If the relay shows open when the equipment is on, set **Invert Relay** to **On**
in Properties. It then shows and switches the reverse of the original, on its
connections, events and button links. Changing it does not switch the relay.
Check everything that uses it afterwards. Contacts and modules don't have this
setting.

If **Driver Status** stays at **Waiting for feedback**, the original has not
reported its state. Check it in the original project.

## A Module

<!-- #embed ../../../../documentation/relay-wiring.md -->

The **Opened** and **Closed** events of this device are for a single relay or
contact. For a module, use the events of the devices you connect to its ports.

The C4-Z2IO's **IO Options** decide which relays and contacts exist. Change
them, and the sensor offsets, on the original.

## IR Outputs

Connect a TV or other IR device to **IR Output 1** or **IR Output 2**. Its codes
go out through the original's port with the same number, and it needs no device
in the original project. The original project's Connector connects itself to
that port when it sends the first code. Leave that connection in place.

Connect each IR device in one project only, or both can send at once. Devices
that need an inverted or no-carrier IR setting are not supported.

## Temperature and Humidity

To show the temperature in the Control4 app:

1. Add Control4's **Temperature Display Driver** to the room.
1. In **Connections**, connect its **Temperature In** to a temperature on this
   device.
1. Control4 may connect the display to other rooms too. Disconnect any room that
   should not show it.
1. With a WCS10-R, if the reading is far from a thermometer's, change
   **Temperature Scale** in Properties.

In Programming, use the original's variables. Each appears after its first
reading:

- WCS10-R: **TEMPERATURE** and **LOCAL_TEMPERATURE**. **Temperature Scale** does
  not change them. Compare them with a thermometer before you use a threshold.
- C4-Z2IO: **LOCAL_TEMPERATURE_F**, **LOCAL_TEMPERATURE_C**,
  **REMOTE_TEMPERATURE_F**, **REMOTE_TEMPERATURE_C** and **LOCAL_HUMIDITY**. The
  remote ones need a probe on the original.

Readings stay at their last value while the projects are disconnected. Do not
control heating or cooling with them.

## When the Projects Are Disconnected

<!-- #embed ../../../../documentation/relay-offline.md -->

IR codes are not sent either. If the connection drops while an IR button is
held, the original stops repeating the code.

<!-- #embed ../../../../documentation/single-relay.md -->

## When Something Is Wrong

<!-- #embed ../../../../documentation/device-status.md -->
