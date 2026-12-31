<img alt="Extend for Control4" src="./images/header.png" width="500"/>

______________________________________________________________________

# <span style="color:#109EFF">C4 Extend Connector</span>

> DISCLAIMER: This software is neither affiliated with nor endorsed by Control4.

Use lights, keypads, blinds, fans, relays and handheld remotes from one Control4
project in another. Install **C4 Extend Connector** in both projects and pair
them. Its **Quick Setup** then lists the devices in the **original** project and
adds the ones you choose to the **destination** project. The original devices
stay where they are and keep working on their own. The connection is encrypted
and stays on your network.

New to C4 Extend? Start with the **C4 Extend Quick Start**, a PDF with each
release: two projects paired and a first light working in about ten minutes.

<!-- #ifndef DRIVERCENTRAL -->

> [!NOTE]
> These drivers are in beta. Install the **Latest** release. Pre-releases are
> for testing.

These drivers are free and open source. If they save you time, a coffee is much
appreciated and helps support the work. Thank you!

[![Buy me a coffee](https://img.buymeacoffee.com/button-api/?text=Buy%20me%20a%20coffee&emoji=&slug=Jeff.Heller&button_colour=FFDD00&font_colour=000000&font_family=Cookie&outline_colour=000000&coffee_colour=ffffff)](https://buymeacoffee.com/jeff.heller)

<!-- #endif -->

# <span style="color:#109EFF">Index</span>

<div style="font-size: small">

- [System Requirements](#system-requirements)
- [Supported Devices](#supported-devices)
- [Tested Hardware](#tested-hardware)
- [Installer Setup](#installer-setup): [install](#driver-installation),
  [pair](#pair-the-projects), [add devices](#add-devices),
  [add a remote](#add-a-remote),
  [replace legacy devices](#replace-legacy-devices),
  [change an original](#change-an-original),
  [link more projects](#link-more-projects), [stop sharing](#stop-sharing)
- [Troubleshooting](#troubleshooting)
- [Updating the Drivers](#updating-the-drivers)
- [Properties and Actions](#properties-and-actions)
- [Custom Certificates](#custom-certificates)
- [Documentation](#documentation)
- [Support](#support)

</div>

# <span style="color:#109EFF">System Requirements</span>

- Composer Pro for both projects
- Original project: Control4 OS 3.3.0 or later
- Destination project: Control4 OS 3.4.3 or later
- Both controllers on the same local network, each with a reserved IP address.
  Pairing saves both addresses. If one changes, the projects disconnect until
  you pair them again

# <span style="color:#109EFF">Supported Devices</span>

| Original device                                                            | Driver added                                        | In the destination project                                                    |
| -------------------------------------------------------------------------- | --------------------------------------------------- | ----------------------------------------------------------------------------- |
| LDZ-101 or LDZ-102 dimmer                                                  | Extend Light                                        | A dimmable light with its button events                                       |
| LDZ-5S1 switch                                                             | Extend Light or Extend Switch                       | An on/off light, or an on/off button outside Lighting, with its button events |
| LDZ-5D1 dimmable outlet                                                    | Extend Light                                        | A dimmable light for each outlet                                              |
| Any other dimmer, switch or color light, any brand                         | Extend Light, or Extend Switch for an on/off switch | A light with its level and color, if it has them, without button events       |
| KPZ-11, KPZ-31 or KPZ-61 keypad                                            | Extend Keypad                                       | Button events, button links and button lights                                 |
| Most other keypads, any brand, such as a configurable, wired or Lux keypad | Extend Keypad                                       | The same, with the original's buttons and their names                         |
| Blind or shade, any brand                                                  | Extend Blind                                        | A blind with its level and stop, if it has them                               |
| Fan with one to seven speeds, any brand                                    | Extend Fan                                          | A fan with its speeds, preset speed and direction, if it can reverse          |
| Contact device, such as Contact Switch                                     | Extend Relay                                        | A contact with its events and button links                                    |
| Single relay, such as a Fireplace Switch                                   | Extend Relay or Extend Switch                       | Relay and contact connections with an optional Navigator button               |
| Card Access WCS10-R relay module                                           | Extend Relay                                        | Two relays, a contact and a temperature                                       |
| Control4 CXZ-RCR1-B contact/relay extender                                 | Extend Relay                                        | Four relays and four contacts                                                 |
| Control4 C4-Z2IO                                                           | Extend Relay                                        | Its relays, contacts, IR outputs, temperature and humidity                    |
| SR-250 or SR-260 remote                                                    | Extend Remote                                       | Its buttons control a room, and its screen shows that room's menus            |

# <span style="color:#109EFF">Tested Hardware</span>

| Original device                   | Real hardware                                                                                                           | Simulated only                                                              |
| --------------------------------- | ----------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------- |
| LDZ-101 dimmer                    | On, off, dimming and taps                                                                                               |                                                                             |
| LDZ-102 dimmer                    | On, off, dimming and taps                                                                                               |                                                                             |
| LDZ-5S1 switch                    | On, off and taps                                                                                                        |                                                                             |
| LDZ-5D1 dimmable outlet           | On, off and dimming                                                                                                     |                                                                             |
| KPZ-11 and KPZ-61 keypads         | Buttons and button lights                                                                                               |                                                                             |
| KPZ-31 keypad                     |                                                                                                                         | Everything                                                                  |
| Other keypads                     |                                                                                                                         | Everything                                                                  |
| Card Access WCS10-R               | Relays and temperature                                                                                                  | Contact                                                                     |
| Control4 CXZ-RCR1-B               |                                                                                                                         | Everything                                                                  |
| Control4 C4-Z2IO                  |                                                                                                                         | Everything                                                                  |
| Blinds and shades                 |                                                                                                                         | Everything                                                                  |
| Fans                              |                                                                                                                         | Everything, including direction                                             |
| Color and adjustable white lights |                                                                                                                         | Everything                                                                  |
| Other dimmers and switches        |                                                                                                                         | Everything                                                                  |
| Single relays and contact sensors |                                                                                                                         | Everything                                                                  |
| SR-250 remote                     | Buttons, sources, volume, lights and comfort                                                                            | Music menus, sharing music, Custom Buttons, shades, doors, locks and relays |
| SR-260 remote                     | Buttons, sources, volume, lights, comfort, locks, music, sharing, Custom Buttons, its settings and beeping while asleep | Shades and relays                                                           |

**Have you used C4 Extend with real hardware?** Tell us what worked and what did
not, even if everything worked. Reports for hardware in the last column help the
most. Choose **Hardware report** here:

https://github.com/skialpine/Control4-Extend-C4/issues/new/choose

# <span style="color:#109EFF">Installer Setup</span>

## Driver Installation

> [!IMPORTANT]
> **C4 Extend Connector is the only Extend driver you load.** It contains all
> the others. Quick Setup adds the ones you choose, and updates come with the
> Connector.

1. In Composer Pro, save a backup of each project.

<!-- #ifdef DRIVERCENTRAL -->

1. Add the
   [DriverCentral Cloud driver](https://drivercentral.io/platforms/control4-drivers/utility/drivercentral-cloud-driver/)
   to both projects. It manages licensing and updates.
1. Download **C4 Extend Connector** from
   [DriverCentral](https://drivercentral.io).

<!-- #else -->

1. Download `Extend.ProjectConnector.c4z` from the latest
   [release](https://github.com/skialpine/Control4-Extend-C4/releases/latest).

<!-- #endif -->

1. In each project,
   [install](https://docs.control4.com/help/c4/software/cpro/dealer-composer-help/content/composerpro_userguide/adding_drivers_manually.htm)
   the file and add **C4 Extend Connector**.

## Pair the Projects

Start in either project. You don't need to do anything in the other one.

1. Open **Quick Setup** on C4 Extend Connector.
1. Under **This project**, choose **Use lights from another project** in the
   destination project, or **Share original lights** in the original project.
   Either choice covers every supported device.
1. Under **Other controller**, choose the other project's controller. If it
   isn't listed, choose **Enter an address…**. If that project has several
   controllers, use its main one.
1. Choose **Pair**. It can take up to two minutes.

> [!IMPORTANT]
> Pairing lets the destination project control every supported device in the
> original project. Until it is paired, a Connector accepts pairing from any
> Control4 controller it can see on the network, so pair it soon after you
> install it.

## Add Devices

1. In the destination project, open **Quick Setup**. Search by name or room, or
   choose a **Device type**.
1. Select the devices you want, and check the name and room on each row. **Fill
   empty rooms** sets one room for every selected device that has none.
1. For an on/off switch, keep **Lighting switch** to show it in Lighting, or
   choose **Experience Button** for something else, such as a fan or a pump.
1. For a single relay, keep **Relay** for connections only, or choose
   **Experience Button** to add a Navigator button as well. Make the button
   visible in the room and refresh Navigators after adding it.
1. Choose **Review devices**, check the list, and choose **Add 1 device**, or
   the number you selected. Composer may jump to a new device while others are
   still being added. Go back to C4 Extend Connector to see the progress and the
   result.
1. Try each new device in the Control4 app, then add its Programming. For a
   relay or contact, follow Extend Relay's guide first.

Leave the original devices, their connections and their Programming in place.

If adding was interrupted, select the same device again with the same name, room
and type. Quick Setup offers to finish it instead of adding a second one.

> [!WARNING]
> Relays switch real equipment. Quick Setup lists every relay device in the
> original project, which can include door locks, gates and heaters. Add only
> what should be controlled from this project, and read Extend Relay's guide
> first.

## Add a Remote

An SR-250 or SR-260 remote can join the original project's wireless network and
control a room in the destination project.

1. In the original project, open **Quick Setup**. Under **Add a remote**, choose
   a room, enter a name and choose **Add remote**.
1. In that project's **Connections**, choose **Network**, identify the new
   driver's **Remote Control** connection, and press the red **4** button on the
   remote four times.
1. In the destination project, open **Quick Setup**, choose **Refresh**, and add
   the remote to the room it should control.

Extend Remote's guide explains the menus. **Add a remote** appears once both
projects are paired and on this release or later.

## Replace Legacy Devices

Quick Setup can replace lights, blinds, fans, keypads, relays and contact
sensors that use a legacy link driver. It offers **Replace legacy devices** when
it finds any. Pair the projects first. With several Connectors, use the one
paired with the project the devices came from.

1. Back up the destination project.
1. Choose **Replace legacy devices**. Devices with a clear match are already
   selected. Choose the original for each keypad, and check any other device
   that is not selected.
1. Tick **I have a current backup of this project** and choose **Replace
   selected**. The page says how long it takes. Composer may stop responding for
   short periods. Leave it open and wait, then go back to C4 Extend Connector to
   see the result.
1. Finish what the page lists in Composer: move the listed Programming to the
   new device, and reconnect the buttons, groups and scenes it names. Choose
   **Refresh** to update the list.
1. When **Remove old devices** appears, make sure the backup box is ticked, then
   choose it. It removes only devices that no Programming, connection or
   lighting scene uses. Check favorites, schedules and apps such as HomeKit
   yourself first.

Each new device takes the old one's name and room. A light also takes its scenes
and its On, Off and Toggle button links. A blind, fan, relay or contact takes
its button links, and a relay or contact also takes the devices connected to it.
A fan also takes its power-on speed. A relay with **Invert Relay Input** set to
**Invert** isn't replaced for you. Add the original from the device list, set
**Invert Relay** there if it needs it, and test it. Then move the connections
and Programming to it, and delete the old one in Composer. The old device stays,
with "(old driver" and its ID after its name, until you remove it. A device that
can't be replaced is listed with the reason.

When nothing is left, delete the legacy link client in Composer, then its server
devices in the original project.

## Change an Original

**If the original was deleted**, keep the Extend device. In **Quick Setup**,
choose **Refresh**, then **Review missing source**, and select an original of
the same type that no Extend device uses yet. A keypad needs one with the same
buttons in the same places. The device keeps its room, connections and
Programming.

**To use a different original**, replace the Extend device:

1. Back up the project. Note the device's name, room, settings, connections,
   scenes and Programming, and any favorites, schedules or apps such as HomeKit
   that use it. Deleting the device removes it from all of them.
1. Delete the device in Composer.
1. In **Quick Setup**, choose **Refresh** and add the new original with the same
   name and room.
1. Set it up again from your notes.

**If you changed a keypad's buttons**, choose **Refresh** in **Quick Setup** in
the destination project. The Extend Keypad takes the same change. A button that
you removed goes here too, with its Programming and connection. A button that
you resized loses its Programming here. If you added or removed a button, check
the colors in **Properties**, because they are numbered from top to bottom.

## Link More Projects

Each Connector pairs with one other controller, and two projects can share in
one direction only. To link another project, add a second C4 Extend Connector to
the project and pair it the same way. Update the Connector in every project
first, and pair one at a time.

If two projects use the same original keypad, link its buttons in only one of
them. Both would set the same button lights.

## Stop Sharing

In **Quick Setup**, open **Advanced** and choose **Forget pairing…**. Repeat it
in the other project. Control stops, but the devices and their Programming stay,
and work again after you pair the same projects again. Custom certificates are
removed and must be entered again.

# <span style="color:#109EFF">Troubleshooting</span>

Start with **Driver Status** on C4 Extend Connector.

| What you see                                        | What to do                                                                                                                                                                                                                   |
| --------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| No answer when pairing                              | Check that both projects have the same release of C4 Extend Connector and that the other one is not paired. Then choose **Pair** in both projects within two minutes, one to use lights and one to share.                    |
| Adding devices here needs OS 3.4.1 or later         | This controller can only share its devices. Update it to OS 3.4.3 or later, or choose **Share original lights**.                                                                                                             |
| Reconnecting, Waiting for connector or Disconnected | Check that both controllers are on. If an address changed, choose **Forget pairing…** in both projects and pair them again. Your devices stay.                                                                               |
| A device is missing from the list                   | Check that both projects have the same release of C4 Extend Connector, then choose **Refresh**. Choose **Show all devices** to include devices you already added. Check that it is a [supported device](#supported-devices). |
| Some Extend devices could not be updated            | Choose **Try again** in Quick Setup. It takes about 5 minutes. Then choose **Refresh**. If the message comes back, the update failed.                                                                                        |
| A new device does not respond                       | Read **Driver Status** on the device. Its own guide says what each message means.                                                                                                                                            |
| Quick Setup is slow or says the controller is busy  | Wait. Anything already started goes on in the driver.                                                                                                                                                                        |

While the projects are disconnected, commands are not sent and are not repeated
later. Lights and fans go offline, blinds keep their last position, an Extend
Switch shows **Unavailable**, and devices connected to an Extend Relay keep
their last state.

# <span style="color:#109EFF">Updating the Drivers</span>

<!-- #ifdef DRIVERCENTRAL -->

With **Automatic Updates** on, DriverCentral keeps the drivers current. Changing
it on any Extend driver changes it on all of them. **Cloud Status** shows the
license.

<!-- #else -->

With **Automatic Updates** on, C4 Extend Connector checks GitHub every 30
minutes and updates itself and every Extend device in its project. **Update
Channel** chooses stable releases only (**Production**) or pre-releases too
(**Prerelease**). To update now, choose **Update Drivers** under **Actions**.
Set **Log Mode** to **Print** first: the Lua tab then says **Updated driver(s)**
or **No driver updates available**. **Driver Version** shows the installed
release.

An update takes about 10 minutes: 5 for C4 Extend Connector, then 5 for the
Extend devices. The wait lets Control4 save settings you just changed. Don't
change settings until it finishes, because an update can undo a very recent
change.

<!-- #endif -->

Each project updates itself. Keep both on the same release.

# <span style="color:#109EFF">Properties and Actions</span>

| Property                                 | What it does                                                                                                              |
| ---------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| Driver Status                            | What the connection is doing, or what to check                                                                            |
| Certificate Mode and the fields below it | Leave on **Automatic** unless the site has its own certificate authority. See [Custom Certificates](#custom-certificates) |
| Log Mode                                 | **Print** sends logs to the Lua tab and **Log** to the controller's log. It goes back to **Off** after three hours        |
| Log Level                                | How much to log. **3 - Info** is the default                                                                              |
| Latency Diagnostics                      | Records timing samples. **Print timing summary to Lua** shows them and **Reset timing samples** clears them               |

# <span style="color:#109EFF">Custom Certificates</span>

Most installations never need this. The Connectors make and renew their own
certificates. If the site has its own certificate authority, pair the projects
first, then expect a short interruption.

1. In both projects, choose the same **Certificate Mode**: **Custom server** to
   verify the destination project only, or **Mutual TLS** to verify both.
1. In both, enter the same **CA Certificate**. It must have signed the local
   certificates directly.
1. In the destination project, enter the **Local Certificate**, issued for its
   IP address, and its **Local Private Key**. For Mutual TLS, enter the original
   project's own pair there too.
1. Choose **Apply certificates** in the destination project, then in the
   original project within three minutes. **Certificate Status** shows the
   result.

Paste PEM text, or enter the name of a file in the driver's folder. Use a file
for a private key, because the controller's log can keep pasted text. Keys must
be unencrypted.

Nothing is saved until the other project answers, so a failed attempt keeps the
earlier certificates. The projects then stay disconnected until you apply again.
To return to the earlier certificates, choose **Reconnect with saved
certificates** in the destination project, then in the original one.

Replace custom certificates before they expire. To stop using them, choose
**Automatic** and apply in the same order.

# <span style="color:#109EFF">Documentation</span>

Each driver has its own guide, on its **Documentation** tab in Composer and as a
PDF with each release.

<!-- #ifndef DRIVERCENTRAL -->

Download the PDFs from the
[release](https://github.com/skialpine/Control4-Extend-C4/releases/latest). The
[changelog](https://github.com/skialpine/Control4-Extend-C4/blob/main/CHANGELOG.md)
lists what changed.

<!-- #endif -->

# <span style="color:#109EFF">Support</span>

If you have a question or an idea, start a discussion on GitHub:

https://github.com/skialpine/Control4-Extend-C4/discussions

If something does not work, file an issue:

https://github.com/skialpine/Control4-Extend-C4/issues/new

For a question or a problem, include the release, the Control4 OS of both
projects and the exact **Driver Status**. Leave out addresses, certificates and
keys.
