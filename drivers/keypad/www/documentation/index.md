<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# Extend Keypad

Add this preview from Quick Setup in C4 Extend Connector. Quick Setup lists
two-, three- and six-button keypads (KPZ-11, KPZ-31 and KPZ-61). The two- and
six-button keypads have been tested with real presses. Check every button on a
three-button keypad before you rely on it. Leave the original keypad, its links
and its Programming in place.

**Source Room** and **Source Device** identify the original. The last known
names remain visible if the connection drops. Check **Driver Status** and the
paired project in C4 Extend Connector.

In Programming, choose the button under **Keypad Events**, counting from top to
bottom. **Pressed** and **Released** follow each physical stroke when the
original supplies those events. **Double Tap** runs an action once for the whole
double tap. Single and triple taps have their own choices. These are the same
events the original keypad offers.

Each button has a link in Composer's Connections, named as on the original
keypad, such as **Button 1 Link**. Connect it to a light or another device that
accepts button links. A short press clicks. Holding a dimmer's button ramps it
until you let go.

## Button lights

Link a button to a light and the original button's light follows it on and off.
The settings under **Button Lights** match those on the original keypad:

- **Follow Bound Color**: **Yes** uses the linked light's own button colors.
  **No** uses the two colors below. Either way the button follows the light on
  and off.
- **On Color** and **Off Color**: Used with **No**, or when the linked device
  has no colors. The keypad shows very dark colors a little brighter.

A button that is not linked here, or is linked to a device that does not report
on and off, keeps its original light. While Extend sets a button's light, the
original's own links and settings do not change it. Its color settings return
when you remove the link or delete this driver, or 30 seconds after the projects
lose their connection. Changes made to them in Composer in the meantime are
replaced.

## Diagnostics
