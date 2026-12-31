<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Switch</span>

<!-- #embed ../../../../documentation/from-connector.md -->

An on/off button in this project that controls a switch or single relay in
another Control4 project and follows its state. Use it for something outside
Lighting, such as a fan or a pump. For a lamp, choose **Lighting switch**
instead, which adds an Extend Light.

1. In **Quick Setup** on C4 Extend Connector, select the switch or single relay
   and choose **Experience Button**.
1. In Composer, make the button visible in the room's Navigator menu where you
   want it, then refresh Navigators.

Select the button to turn the original on or off. The icon shows the original's
confirmed state.

> [!WARNING]
> Test with the equipment in view. Keep a shut-off timer in the original project
> for fireplaces and heaters.

## Program It

In Composer **Programming**, use **Turn On**, **Turn Off** and **Toggle**, and
the events for an LDZ-5S1's **Top** and **Bottom** buttons.

The next section applies only to lighting switches. For a single relay, use
**Opened Button Link** and **Closed Button Link** instead.

<!-- #embed ../../../../documentation/control-another-light.md -->

<!-- #embed ../../../../documentation/single-relay.md -->

## When Something Is Wrong

<!-- #embed ../../../../documentation/device-status.md -->
