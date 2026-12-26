Commands go through the device in the original project, so its events, timers
and Programming still run. While the projects are disconnected, commands are not
sent, **including Off**, and are not repeated later. If the network fails
without the Connector noticing, a command can be lost or arrive late.

Your devices keep showing the last state until the projects reconnect. That
restores each state without switching anything or running an event.
