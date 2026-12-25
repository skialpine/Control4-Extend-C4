<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# C4 Extend Connector

Install C4 Extend Connector in both projects. The destination Connector includes
Extend Light, Extend Switch, Extend Relay, Extend Contact/Relay Extender, Extend
Z2IO and Extend Keypad. Update the Connector to update older installed copies in
place. If a copy can't be updated, Quick Setup says so and offers **Try again**.
Keep the original devices, bindings and Programming in place.

1. In either project open Quick Setup. Under **This project** choose whether it
   uses lights from the other project or shares its own. Choose the other
   controller, then **Pair**. You don't need to do anything in the other
   project. If the controller isn't in the list, choose **Enter an address**. If
   the other project has several controllers, choose its main one. Pairing
   allows control of all supported lights and relays.
1. If there is no answer, check that C4 Extend Connector is installed in the
   other project, up to date and not paired. If it still doesn't answer, choose
   **Pair** in both projects within two minutes, one to use lights and one to
   share. The project that uses the lights needs OS 3.4.1 or later.
1. Open Quick Setup in the project that uses the lights. Search by room or
   device name, or filter by device type. Select one or more originals. Check
   the destination room and name on each selected row. For an on/off source,
   keep **Lighting switch** to show it in Lighting or choose **Experience
   Button** for a device such as an outlet outside Lighting. **Fill empty
   rooms** applies one room to selected devices that still need one, including
   selections hidden by a filter.
1. Choose **Review devices**. Check each original and destination before
   choosing **Add**. Browsing and reviewing leave both projects unchanged. If
   setup stops, check the results before retrying the remaining devices.
   Composer may select a new device while others are still being added. Setup
   goes on. Return to C4 Extend Connector to see its progress and result.
1. Choose **Show all devices** to see where an existing device is connected.
   Each original can have one destination in this project. After an interrupted
   add, refresh and check the destination before trying again.

If the Connector restarted during an add, select the same original, room, name
and type. Review the selection. **Finish setup** connects a matching unassigned
device created since the request. If no match appears, check the room in
Composer before choosing **Create device**. Cancel returns to review with all
edits intact. If several devices match, check their assignments in Composer and
refresh after resolving the duplicate names.

## Use a different original

To connect an Extend device to a different original, replace the device:

1. Back up the project. In Composer, note the device's name, room, settings,
   connections and lighting scenes, its Programming and any Programming that
   controls it. Also check favorites, schedules and apps such as HomeKit.
   Deleting the device removes it from all of them.
1. Delete the device.
1. In Quick Setup, refresh the list and add the new original in the same room
   and under the same name.
1. Set the new device up again from your notes.

If the original was deleted from the other project, keep the device. Refresh
Quick Setup, choose **Review missing source** and select an unused original of
the same type. A keypad needs one with the same buttons. The device keeps its
room, connections and Programming.

## Who can pair

An unpaired Connector accepts pairing from any Control4 controller that its own
controller can see on the network. Install it on a network you trust and pair it
soon, or remove it. Once paired, it ignores other requests and the connection is
encrypted. After **Forget pairing** it can be paired again.

## More than two projects

Each Connector pairs with one other controller. To link another controller, add
another C4 Extend Connector to this project and pair it the same way. Quick
Setup refuses a second Connector for a controller that already has one, even to
share in the other direction. Pair one Connector at a time.

A project can receive devices from several controllers. Update C4 Extend
Connector in every project first. An earlier version can't connect to a second
receiving Connector.

If two projects receive the same original keypad, link its buttons in only one
of them. Both would set the same button lights.

## Replace legacy devices

If the destination project has lights or keypads that use a legacy link driver,
Quick Setup offers **Replace legacy devices**. Pair the projects first and back
up the destination project. With several Connectors, use the one paired with the
project the legacy devices came from. Add an original that has no legacy copy
from the device list instead, at any time.

1. Choose **Replace legacy devices**. Lights with a clear match are selected.
   Choose the original for each keypad. A light whose original has a different
   name now is not selected. Check it before selecting it.
1. Confirm that you have a backup and choose **Replace selected**. Each new
   device takes the old one's name and room. A light also takes its scenes and
   its On, Off and Toggle button links. The page says about how long this takes.
   Composer may stop responding for short periods. Leave it open and wait. All
   new devices are added first, with "(new driver)" after their names. Composer
   may select one of them. The replacement goes on, and C4 Extend Connector
   shows its progress and the time left when you return. Then each new device
   gets the old one's name, and the old device stays with "(old driver" and its
   ID after its name.
1. In Composer, finish what the page lists. Copy the old device's Programming to
   the new one, or delete a script you no longer need. Change scripts that act
   on the old device and reconnect a keypad's buttons. The list also has
   lighting groups, and scenes that have several actions for the light, flash
   it, delay it or don't set its level. Replace the old light in those yourself.
   Choose **Refresh** to update the list.
1. Confirm that you have a backup, then choose **Remove old devices** when it
   appears. The page offers only devices that no Programming, connection or
   lighting scene uses. Check favorites, schedules and apps such as HomeKit
   yourself.

A device that can't be replaced is listed with the reason and the others go on.
Choose **Replace selected** again to continue with it. When nothing is left,
delete the legacy link client in Composer. Then delete its server devices in the
original project.

## Updates

<!-- #ifdef DRIVERCENTRAL -->

**Automatic Updates** is on by default and updates the drivers through
DriverCentral. Changing it on any Extend driver changes it on all of them.

<!-- #else -->

The Connector checks GitHub for new Extend releases every 30 minutes and updates
itself and the Extend devices in this project. To stop that, set **Automatic
Updates** to **Off**. Set **Update Channel** to **Prerelease** to include test
versions. Changing either on one Connector changes it on every Connector in the
project. Choose **Actions** then **Update Drivers** to update now.

The other project has its own settings and updates itself.

<!-- #endif -->

## Updating a development pairing

Update C4 Extend Connector in both projects. If Quick Setup offers **Pair**,
repeat the pairing steps above. Keep existing devices in place. In the
destination project, choose **Show all devices** to verify the saved mappings
before adding anything. Pairing does not transfer Programming. Future server
certificate renewals use the same trusted authority.

## Optional certificates

Leave **Certificate Mode** on **Automatic** for normal pairing and renewal. For
an installation with its own authority, pair automatically first. Schedule a
brief interruption. Apply the change on the destination project (server) first,
then the original project (client). Keep the existing pairing and devices.

1. Open **Properties** and find **Advanced**. Choose the same **Certificate
   Mode** in both projects. Use **Custom server** for server authentication or
   **Mutual TLS** to require each project to present its own certificate.
1. Enter the same **CA Certificate** on both controllers. Use one authority that
   directly signed the local certificates. On the destination enter the server
   certificate with its destination IP address and matching private key. For
   mutual TLS also enter the original project's own client certificate and
   matching private key there. Never copy a project's private key to its peer.
1. For each entry paste PEM text or enter a path to a file in the driver folder.
   Use unencrypted keys. Entries clear after editing. Check **Certificate
   Status** for progress. Changing the mode or reloading before applying
   discards edits. Unedited fields reuse saved values in the selected mode. For
   a private key, use a file path. When Director logging is set to Debug or
   Trace, the controller's log keeps pasted text, including the key.
1. Choose **Actions** then **Apply certificates** on the destination. Apply on
   the original project within three minutes. While verification runs, the
   certificate fields are hidden. Check **Certificate Status** on both projects
   and refresh Quick Setup to confirm the connection.

Each Connector saves its edits only after the paired project responds. If a
check fails, the previous settings stay saved and the edits remain available for
correction. Check the authority, modes, clocks and server address. Correct the
entries and apply again, starting on the destination.

To abandon pending edits and retry the saved connection, choose **Actions** then
**Reconnect with saved certificates** on the destination and then on the
original project. This interrupts the connection. It does not undo a change that
a Connector already verified and saved.

Replace custom certificates before expiry. These are stored encrypted by the
driver and restored after updates. To return to managed renewal, select
**Automatic** and apply on the destination, then repeat on the original. This
removes custom credentials. A connection failure never selects Automatic for
you.

## Relays

Quick Setup lists three relay modules from the original project. Select
**Relays** and add each module once:

- Card Access WCS10-R as **Extend Relay**, with two relay ports and the internal
  magnetic contact. It also has the original's temperature variables and a
  temperature connection.
- Control4 CXZ-RCR1-B as **Extend Contact/Relay Extender**, with four relay
  ports and four contact inputs.
- Control4 C4-Z2IO as **Extend Z2IO**, with its relays, contacts, IR outputs,
  temperature and humidity. It appears once both Connectors support it. It has
  not been tested with a real module yet.

**These relays switch real equipment.** An existing pairing covers them too,
once both Connectors are updated. In the original project, each relay port you
share needs its own **Generic Gas Fireplace** device, and each contact a
**Contact Switch**. IR outputs need no device there. Other devices on a port are
not supported yet, so that port shows no state and can't be switched. In the
destination project, connect your own device to the port with the same number
and use it for Programming.

Commands go through the device in the original project, so its events, timers
and Programming still run. Keep a shut-off timer there for heaters and similar
equipment. While the Connector shows the other project as offline, a command
from the destination, including Off, is not sent and not repeated later. If the
network fails without the Connector noticing, a command can be lost or arrive
late.

Reconnecting restores each relay's state without switching it. A port accepts
commands only after the original has reported its state.

While that state is unknown or the link is down, your own device keeps showing
the last one.

Under Advanced, Latency Diagnostics records local work when enabled. Use Actions
to print a summary to Lua or reset the samples. Turn diagnostics off after
measuring.

## Keypad preview

Two-, three- and six-button keypads (KPZ-11, KPZ-31 and KPZ-61) appear under
**Keypads** in Quick Setup when both projects run a Connector that supports
them. The two- and six-button keypads have been tested with real presses. Check
every button on a three-button keypad before you rely on it. The copy receives
each press, release and tap. It cannot press the original. Leave the original
keypad, its links and its Programming in place.

When a button on the copy is linked to a light, the original button's light
shows that light's state. Remove the link and the original shows its own colors
again. To choose the colors yourself, see the Extend Keypad's documentation.
Both Connectors must support this.

## Check the connection

Refresh Quick Setup to see the other project, encryption and connected client
count. One client means the two Connectors are connected, regardless of the
number of devices. Expand **Advanced** for the server address and port and the
other Connector’s OS, protocol, device ID and driver version. Older peers may
show only their role. If disconnected, check both controllers and refresh.

## Stop sharing between projects

In **Quick Setup**, open **Advanced** under the connection and choose **Forget
pairing**. Check the project name or address. Choose **Keep pairing** or press
Escape to cancel. Confirm only when ready to stop control and feedback.

This removes the local authorization and the Connector's saved custom
certificates and key. Repeat on the other project. Keep any installer-supplied
files secure if you plan to reuse them. Devices, mappings and Programming stay
in place. To resume, pair again and reapply any custom certificates.

**SkiAlpine Labs** · Control4 Extend
