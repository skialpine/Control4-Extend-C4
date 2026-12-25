<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# Extend Light

Extend Light shows brightness and forwards paddle events from one light shared
by C4 Extend Connector. Read brightness in the native light editor. When Driver
Status shows “Control enabled” for this dimmer, use the editor to turn it on or
off, set brightness or ramp to a level. On older dimmers a stop holds the
brightness reported by the original light when the connector receives the
request. With read-only access, the original light stays unchanged and its
reported level returns.

Add this device in C4 Extend Connector → Quick Setup. In Properties, **Source
Room** and **Source Device** identify the original light. While disconnected the
names show the last known location. Check Driver Status for current
availability. Switches report on and off. Only dimmers offer intermediate
brightness. Wait for “Receiving events” in Driver Status before checking
Programming. If the status says “Add through C4 Extend Connector”, no original
light is selected yet.

The **Default On** level in this light's editor also sets the level a press on
the original dimmer turns it on to. A new light starts with the original's
level. After that, change it here, because a change in the original project is
replaced the next time the two connect. Both projects need this version.

In Programming, select this light under Device Events. Under **Buttons Events**,
choose **Top** or **Bottom**, then **Pressed**, **Released**, **Single Tap**,
**Double Tap** or **Triple Tap**, as on the original light. The original driver
continues to run its own Programming.

Earlier versions had separate paddle events. Updating removes them, so write
down their actions first and add them here afterwards.

### Control another light

A dimmer or switch with no load of its own can control another light, like a
keypad. Open Composer **Connections** and connect **Top Control Link** to that
light's On Button Link and **Bottom Control Link** to its Off Button Link. A
press turns the light on or off at once. Hold to dim, if the light can. A double
or triple tap also runs its own Programming, as on a keypad. Remove any
Programming that already controls the same light with these buttons.

The original's button lights then show whether the linked light is on, in the
original's own on and off colors, instead of following its own load. Both
Connectors must support this, and the linked light must report its state, as
most Control4 lights do. If the projects lose their connection for more than
half a minute, or you remove the link, the original's lights follow its own load
again. Change the original's colors only while nothing is linked, or the earlier
colors come back.

To check performance, enable **Latency Diagnostics** in Advanced, operate the
light, then choose **Print timing summary to Lua** under Actions. Local
dispatch, time to matching brightness and requested readback are separate
measurements. None measures visible light output. Reset samples between runs and
turn diagnostics off when finished.

**SkiAlpine Labs** · Control4 Extend
