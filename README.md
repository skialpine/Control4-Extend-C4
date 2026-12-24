# Extend Connector

Install Extend Connector in both projects. The destination Connector includes
Extend Light, Extend Switch, Extend Relay, Extend Contact/Relay Extender and
Extend Keypad. Update the Connector to update older installed copies in place.
If a copy can't be updated, Quick Setup says so and offers **Try again**. Keep
the original devices, bindings and Programming in place.

1. In the destination project open Quick Setup. Choose **Use lights from another
   project**, enter the original controller address and choose **Start
   pairing**.
1. In the original project choose **Share original lights**. Enter the
   destination controller address. Pairing allows control of all supported
   lights and relays. Choose **Request pairing**.
1. Refresh both pages. Compare the full codes. If they match, approve the
   destination first and then the original. Certificates are exchanged
   automatically. If the codes differ, choose **Cancel pairing** on both
   projects. Check the addresses before starting again. Cancellation only stops
   the pending request on the current project.
1. Refresh Quick Setup in the destination. Search by room or device name, or
   filter by device type. Select one or more originals. Check the destination
   room and name on each selected row. For an on/off source, keep **Lighting
   switch** to show it in Lighting or choose **Experience Button** for a device
   such as an outlet outside Lighting. **Fill empty rooms** applies one room to
   selected devices that still need one, including selections hidden by a
   filter.
1. Choose **Review devices**. Check each original and destination before
   choosing **Add**. Browsing and reviewing leave both projects unchanged. If
   setup stops, check the results before retrying the remaining devices.
1. Choose **Show all devices** to see where an existing device is connected.
   Each original can have one destination in this project. After an interrupted
   add, refresh and check the destination before trying again.

If the Connector restarted during an add, select the same original, room, name
and type. Review the selection. **Finish setup** connects a matching unassigned
device created since the request. If no match appears, check the room in
Composer before choosing **Create device**. Cancel returns to review with all
edits intact. If several devices match, check their assignments in Composer and
refresh after resolving the duplicate names.

## More than two projects

Each Connector pairs with one other controller. To link another controller, add
another Extend Connector to this project and pair it the same way. Quick Setup
refuses a second Connector for a controller that already has one, even to share
in the other direction. Pair one Connector at a time. If this project is still
paired through an Extend Light from an earlier version, forget that pairing
before adding another Connector.

A project can receive devices from several controllers. Update Extend Connector
in every project first. An earlier version can't connect to a second receiving
Connector.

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
   its On, Off and Toggle button links. The old device stays with "(old)" after
   its name.
1. In Composer, finish what the page lists. Copy the old device's Programming to
   the new one, or delete a script you no longer need. Change scripts that act
   on the old device and reconnect a keypad's buttons. The list also has
   lighting groups, and scenes that have several actions for the light, flash
   it, delay it or don't set its level. Replace the old light in those yourself.
   Choose **Refresh** to update the list.
1. Choose **Remove old devices** when it appears. The page offers only devices
   that no Programming, connection or lighting scene uses. Check favorites,
   schedules and apps such as HomeKit yourself.

If a replacement stops, read the message and choose **Replace selected** again
to continue. When nothing is left, delete the legacy link client in Composer.
Then delete its server devices in the original project.

## Updating a development pairing

Update Extend Connector in both projects. If Quick Setup offers **Start
pairing** or **Request pairing**, repeat the pairing steps above and compare the
new codes. Keep existing devices in place. In the destination project, choose
**Show all devices** to verify the saved mappings before adding anything.
Pairing does not transfer Programming. Future server certificate renewals use
the same trusted authority.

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

Quick Setup lists two relay modules from the original project. Select **Relays**
and add each module once:

- Card Access WCS10-R as **Extend Relay**, with two relay ports and the internal
  magnetic contact. Its temperature is not shared.
- Control4 CXZ-RCR1-B as **Extend Contact/Relay Extender**, with four relay
  ports and four contact inputs.

**These relays switch real equipment.** An existing pairing covers them too,
once both Connectors are updated. In the original project, each relay port you
share needs its own **Generic Gas Fireplace** device, and each contact a
**Contact Switch**. Other devices on a port are not supported yet, so that port
shows no state and can't be switched. In the destination project, connect your
own device to the port with the same number and use it for Programming.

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
