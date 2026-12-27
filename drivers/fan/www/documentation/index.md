<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Fan</span>

<!-- #embed ../../../../documentation/from-connector.md -->

A fan in this project that controls one in another Control4 project and follows
its state. Add it with **Quick Setup** on C4 Extend Connector. It can control
any brand of fan that has a Control4 driver and one to seven speeds.

Use it like any other Control4 fan, in the app and Programming. In the app it is
in its room's **Lights** menu, as Control4's own fans are.

> [!NOTE]
> This has been tested with a simulated fan, not with a real one. Try every
> speed, and the direction, before you rely on it.

## Speeds

Quick Setup adds the fan with the original's number of speeds. If that number
changes later, delete this fan and add it again. The preset speed is the
original's own, so a change in either project shows in both.

In **Properties**, **Power on speed** chooses what turning the fan on does here.
**Previous speed** lets the original choose, which is usually its last speed.
**Preset speed** starts at the preset. An on/off fan does not have this setting.

## Direction

If the original can reverse, Quick Setup lists it as a reversible fan. Change
the direction in the app or Programming in either project. A fan added before
this was supported has no direction control. Delete it and add it again.

## Buttons

In Composer **Connections**, connect a keypad button to one of these:

| Connection                                                        | A press                                                |
| ----------------------------------------------------------------- | ------------------------------------------------------ |
| **On Button Link**, **Off Button Link** or **Toggle Button Link** | Turns the fan on, off, or the other way                |
| **Cycle Up Button Link** or **Cycle Down Button Link**            | Moves one speed up or down. Below the lowest it is off |
| **Cycle Button Link**                                             | Turns the fan on, steps up, then turns it off          |

## When Something Is Wrong

While the projects are disconnected, commands are not sent, **including Off**,
and are not repeated later.

<!-- #embed ../../../../documentation/device-status.md -->
