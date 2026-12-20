# Extend Light

This preview shows brightness and forwards paddle events from one light shared
by Extend Connector. Read brightness in the native light editor. When Driver
Status shows “Control enabled” for this dimmer, use the editor to turn it on or
off, set brightness or ramp to a level. On older dimmers a stop holds the
brightness reported by the original light when the connector receives the
request. With read-only access, the original light stays unchanged and its
reported level returns.

Add this device in Extend Connector → Quick Setup. In Properties, **Source
Room** and **Source Device** identify the original light. While disconnected the
names show the last known location. Check Driver Status for current
availability. Switches report on and off. Only dimmers offer intermediate
brightness. Wait for “Receiving events” in Driver Status before checking
Programming. If the status says “Waiting for light”, verify the selection on
Extend Connector.

In Programming, select this light under Device Events and choose **Top Double
Tap** to respond to two taps on the upper paddle. Both paddles offer push,
release, single, double and triple tap events. Level Changes is separate. The
original driver continues to run its own Programming.

To check performance, enable **Latency Diagnostics** in Advanced, operate the
light, then choose **Print timing summary to Lua** under Actions. Local
dispatch, time to matching brightness and requested readback are separate
measurements. None measures visible light output. Reset samples between runs and
turn diagnostics off when finished.

**SkiAlpine Labs** · Control4 Extend
