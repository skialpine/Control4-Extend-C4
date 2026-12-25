<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# Extend Switch

Choose **Experience Button** in C4 Extend Connector for an on/off device outside
Lighting. Check **Source Room** and **Source Device** in Properties. Make the
button visible in the desired Navigator menu and refresh Navigators.

Select the button to toggle the original device. The icon follows confirmed
state. If unavailable, check the Connector before trying again. Use Programming
for On, Off, Toggle and paddle gestures. For a switch that belongs in Lighting,
choose **Lighting switch** when adding it instead.

A switch with no load of its own can control another light, like a keypad. Open
Composer **Connections** and connect **Top Control Link** to that light's On
Button Link and **Bottom Control Link** to its Off Button Link. A press turns
the light on or off at once. Hold to dim, if the light can. A double or triple
tap also runs its own Programming, as on a keypad. Remove any Programming that
already controls the same light with these buttons.

The original's button lights then show whether the linked light is on, in the
original's own on and off colors, instead of following its own load. Both
Connectors must support this, and the linked light must report its state, as
most Control4 lights do. If the projects lose their connection for more than
half a minute, or you remove the link, the original's lights follow its own load
again. Change the original's colors only while nothing is linked, or the earlier
colors come back.
