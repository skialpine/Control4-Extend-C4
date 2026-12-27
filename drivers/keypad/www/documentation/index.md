<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Keypad</span>

<!-- #embed ../../../../documentation/from-connector.md -->

A copy of a keypad in another Control4 project: a KPZ-11, KPZ-31 or KPZ-61, or
any keypad that uses Control4's keypad proxy, such as a configurable, wired or
Lux keypad. It receives each press, release and tap. Add it with **Quick Setup**
on C4 Extend Connector, and leave the original keypad, its links and its
Programming in place.

Only the KPZ-11 and KPZ-61 have been tested with real presses. Check every
button of any other keypad before you rely on it.

## Program the Buttons

In Composer **Programming**, choose the button under **Keypad Events**, counting
from top to bottom. The events are the same as on the original. A keypad on
Control4's keypad proxy also keeps its button names. If you change its buttons
in the original project, choose **Refresh** in **Quick Setup** here.

To control a light without Programming, open **Connections** and connect the
button's link, such as **Button 1 Link** or **Lamp Button Link**, to the light.
A short press switches it. Holding dims it until you let go.

## Button Lights

When you link a button to a light, the original button's light follows it on and
off. Set each button's colors in **Properties** under **Button Lights**, where
the buttons are numbered from top to bottom:

- **Follow Bound Color**: **Yes** uses the linked light's own button colors.
  **No** uses the two colors below.
- **On Color** and **Off Color**: used with **No**, or when the linked device
  has no colors. The keypad shows very dark colors a little brighter.

A button with no link here keeps its original light. The original's colors come
back when you remove the link or delete this driver, or half a minute after the
projects lose their connection. Changes made to them in the original project in
the meantime are replaced.

## When Something Is Wrong

| Driver Status                    | What to do                                                                                                                                                                                                                |
| -------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Unassigned keypad. Preview only. | Nothing is connected yet. Delete this device and add the original in **Quick Setup** on C4 Extend Connector.                                                                                                              |
| Waiting for C4 Extend Connector  | Check **Driver Status** on C4 Extend Connector. If the projects are disconnected, this device reconnects with them. If they are connected, the original may be gone: choose **Review missing source** in **Quick Setup**. |
