<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Blind</span>

<!-- #embed ../../../../documentation/from-connector.md -->

A blind or shade in this project that controls one in another Control4 project
and follows its state. Add it with **Quick Setup** on C4 Extend Connector.

Use it like any other Control4 blind, in the app, scenes and Programming. It
offers what the original has: a level, a stop, or open and close only. It can
control any brand of blind that has a Control4 driver.

> [!NOTE]
> This has been tested with simulated blinds, not with a real motor. Watch the
> blind while you test open, close, stop and a level.

## Settings

A new blind takes the original's type and movement, such as a shade or a
curtain. Change them here in the blind's own editor. Travel limits, speed and
other motor settings stay on the original.

## Buttons

In Composer **Connections**, connect a keypad button to one of the blind's own
button links. To use one button for everything, connect **Step-by-Step Button
Link**. A press stops a moving blind, opens a closed one, closes an open one,
and otherwise reverses the last direction. If the blind is partway and its last
direction isn't known, a press does nothing: use open or close first.

## When Something Is Wrong

While the projects are disconnected, commands are not sent and are not repeated
later.

<!-- #embed ../../../../documentation/device-status.md -->
