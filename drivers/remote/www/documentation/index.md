<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Remote</span>

<!-- #embed ../../../../documentation/from-connector.md -->

Lets an SR-250 or SR-260 remote that is paired with another Control4 project
control a room in this one. The remote uses the other project's wireless
network. Its screen shows this project's room, sources and devices.

Shades and relays have not been tested from a real remote yet. Locks, music
services' menus, sharing music between rooms and Custom Buttons have only been
tested on an SR-260. Try these before you rely on them.

The remote controls the room this driver is in. To change that, move the driver
to another room.

## Add a Remote

Install C4 Extend Connector in both projects and pair them first. Both need this
release or later.

1. In the **original** project, open **Quick Setup** on C4 Extend Connector.
   Under **Add a remote**, choose any room, enter a name and choose **Add
   remote**. This adds Extend Remote Link.
1. In that project's Composer, open **Connections**, choose **Network**, then
   find the new driver by its name and identify its **Remote Control**
   connection. Press the red **4** button on the remote four times. A remote
   that belonged to another driver or project leaves it.
1. In the **destination** project, open **Quick Setup**, choose **Refresh**, and
   add the remote to the room it should control.
1. Press **List** on the remote. The room's name and menu appear.

Add one Extend Remote Link for each remote.

## Use the Remote

Buttons do what they do on a Control4 remote in that room. The red **4** button
opens the menu on the remote's screen, the same as **List**.

| Button or menu entry | What it does                                                                                                                                                                                                                       |
| -------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Watch, Listen        | Choose a source for the room. A music service opens its own menus                                                                                                                                                                  |
| Share                | Under Listen. Add a room to what is playing, remove one, mute it or turn it off                                                                                                                                                    |
| Now Playing          | Under Listen. See what is playing, its queue and what the service offers for it                                                                                                                                                    |
| Change Rooms         | Control another room. On an SR-260 this is the first line, with the room's name: press Left or Right there to change rooms, or Select for the list. The remote returns to its own when you choose it, or when this driver restarts |
| Custom Buttons       | Press a button of the Custom Buttons agent                                                                                                                                                                                         |
| Lighting             | See which lights are on, and turn one on or off. Press 1 to 9 to dim the highlighted light to 10% to 90%, or 0 to switch it                                                                                                        |
| Shades               | Open, close and stop a shade                                                                                                                                                                                                       |
| Comfort              | Change a thermostat's set temperature, mode, hold, fan or preset. Press an experience button                                                                                                                                       |
| Security             | Press an experience button, such as a door's                                                                                                                                                                                       |
| Locks & Sensors      | Under Security. See each one, lock or unlock a lock, and open or close a relay                                                                                                                                                     |
| Settings             | The remote's own settings, such as its brightness, under **Config**, and its firmware version                                                                                                                                      |
| PAGE ▲ and ▼         | Move a page in a menu                                                                                                                                                                                                              |

The menus are those of a Control4 remote. They show only what the room and its
devices have. Hide a device from a menu in this project's Navigator settings for
the room. The alarm, weather, cameras and pools don't appear on the remote. Now
Playing is empty unless a music service is playing.

After you add, rename or hide a device, choose **Refresh Navigators** in
Composer. That also sends the new menus to the remote.

## Program the Buttons

The remote's buttons have no events of their own here. Buttons such as the three
custom buttons and the colored ones go to the room, so use the room's events in
**Programming**.

## Battery

**Battery Level** shows the charge that an SR-260 last reported. In
**Programming**, use the variable **BATTERY_LEVEL**, for example to send a
notification when it drops below 20. A single report can be far too low. If the
level drops suddenly, open **Config** and **Battery Level** on the remote to
check it. An SR-250 has not reported its charge in our tests.

## Find a Lost Remote

In **Programming**, use this driver's **Beep** or **Beep Until Button Pressed**
command, for example under a Custom Button. A remote that is asleep can take
about a minute to start.

## When Something Is Wrong

<!-- #embed ../../../../documentation/device-status.md -->

**Waiting for the remote** means Extend Remote Link has not answered. Check its
**Driver Status** in the original project.

If this driver is connected but nothing happens, check **Remote Status** on
Extend Remote Link. If it is **Offline**, change the batteries, or press the red
**4** button four times again.
