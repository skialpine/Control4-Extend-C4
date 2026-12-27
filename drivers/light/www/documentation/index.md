<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Light</span>

<!-- #embed ../../../../documentation/from-connector.md -->

A light in this project that controls a dimmer, switch, outlet or color light in
another Control4 project and follows its state. Add it with **Quick Setup** on
C4 Extend Connector.

Use it like any other Control4 light, in the app, scenes and Programming. The
original keeps running its own Programming.

## Settings

Change them in the light's own editor. **Default On** is also the level the
original turns on to when someone presses it. A new light starts with the
original's level. Change it here from then on, because a change in the original
project is replaced the next time the projects connect.

A color light or adjustable white light offers the same colors and whites as the
original. This has been tested with a simulated light, not with a real one.

## Program the Buttons

In Composer **Programming**, select this light under Device Events. Under
**Buttons Events**, choose **Top** or **Bottom**, then **Pressed**,
**Released**, **Single Tap**, **Double Tap** or **Triple Tap**. Only LDZ-101,
LDZ-102 and LDZ-5S1 originals have these events.

<!-- #embed ../../../../documentation/control-another-light.md -->

## When Something Is Wrong

<!-- #embed ../../../../documentation/device-status.md -->
