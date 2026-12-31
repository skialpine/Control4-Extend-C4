## A Single Relay in Either Driver

In Quick Setup, choose **Relays and contacts** and select the original. Keep
**Relay** for a connection-only device or choose **Experience Button** for a
button in Navigator. Both provide a **Relay** output, **Contact Sensor**,
**Opened Button Link**, **Closed Button Link** and **Invert Relay**. Use **On
Button Link**, **Off Button Link** and **Toggle Button Link** for button
commands.

In **Programming**, use **Turn On**, **Turn Off** and **Toggle**. By default
closed is on and open is off. Check availability before relying on the state.
The relay reports its contact position, not whether a flame is present.

### Control4 C4-FS1-Z Fireplace Switch

Update both Connectors. Quick Setup identifies **Fireplace Switch · C4-FS1-Z**.
The top of the rocker turns the fireplace on and the bottom turns it off. The
two indicator lights belong to the same switch. The original project keeps the
physical switch and its internal connections.

When the original reports its colors, use **Top LED On Color**, **Top LED Off
Color**, **Bottom LED On Color** and **Bottom LED Off Color** in Properties. In
Programming, set the corresponding string variable to six RGB digits, such as
`0000FF` for blue. Each color applies to the original switch's on or off state,
even if you invert the copy. The copy displays the last color the original
confirmed. If a change does not stick, check the original switch.

### Collecting a Relay Trace

On both Connectors and the destination driver, set **Log Level** to **5 -
Trace** and **Log Mode** to **Print**. Save the Lua output from each driver for
the same time period. Match the short identifier after “Relay” to follow a
command and its feedback. Set **Log Mode** back to **Off** when done. If a relay
cycles unexpectedly, disconnect the copy and leave the equipment out of service
until the installer checks it. Use an isolated load for testing.
