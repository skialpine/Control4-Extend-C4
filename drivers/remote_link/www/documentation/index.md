<img alt="Extend for Control4" src="./images/header.png" width="500"/>

# <span style="color:#109EFF">Extend Remote Link</span>

> [!NOTE]
> C4 Extend Connector contains this driver. Add it with **Add a remote** in
> **Quick Setup** there. Don't load this driver's own file.

Pairs an SR-250 or SR-260 remote with this project's wireless network, for a
room in another Control4 project. It doesn't control anything in this project,
so it can be in any room.

1. In Composer **Connections**, choose **Network**, find this driver by its
   name, and identify its **Remote Control** connection.
1. Press the red **4** button on the remote four times. **Remote Status** shows
   **Paired**.
1. In the other project, open **Quick Setup** on C4 Extend Connector, choose
   **Refresh**, and add the remote to the room it should control.

Extend Remote's guide has the rest.

## When Something Is Wrong

| Property                                   | What to do                                                                                       |
| ------------------------------------------ | ------------------------------------------------------------------------------------------------ |
| Remote Status: Not paired                  | Identify the connection and press the red **4** button four times                                |
| Remote Status: Offline                     | Change the remote's batteries, then press a button. If it stays offline, pair it again           |
| Driver Status: Add it in the other project | Add the remote in the other project's **Quick Setup**, and check that the projects are connected |
| The remote shows **Not connected**         | The projects are disconnected, or the remote isn't added in the other project                    |
