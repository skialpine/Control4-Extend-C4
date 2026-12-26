# C4 Extend Quick Start

Use a light from one Control4 project in another. This takes about ten minutes.
The project with the real light is the **original** project. The one that will
use it is the **destination** project.

## What you need

- Composer Pro for both projects.
- Control4 OS 3.3.0 or later in the original project, and OS 3.4.3 or later in
  the destination project.
- Both controllers on the same local network, each with a reserved IP address.

## 1. Install in both projects

> [!IMPORTANT]
> **C4 Extend Connector is the only Extend driver you load.** It contains all
> the others. Quick Setup adds the ones you choose, and updates come with the
> Connector.

<!-- #ifdef DRIVERCENTRAL -->

1. Download **C4 Extend Connector** from
   [DriverCentral](https://drivercentral.io). The DriverCentral Cloud driver
   must be in both projects.

<!-- #else -->

1. Download `Extend.ProjectConnector.c4z` from the newest
   [release](https://github.com/skialpine/Control4-Extend-C4/releases). Ignore
   any other driver file there.

<!-- #endif -->

1. In Composer, save a backup of the project.
1. Choose **Driver → Add or Update Driver or Agent** and open the file.
1. Add **C4 Extend Connector** to the project.

<!-- #ifndef DRIVERCENTRAL -->

1. In its **Properties**, set **Update Channel** to **Prerelease** while the
   drivers are in beta.

<!-- #endif -->

1. Repeat in the other project.

## 2. Pair the projects

1. In the destination project, select C4 Extend Connector and open its **Quick
   Setup** tab.
1. Under **This project**, choose **Use lights from another project**.
1. Under **Other controller**, choose the original project's controller. If it
   isn't listed, choose **Enter an address…**.
1. Choose **Pair** and wait up to two minutes for the list of devices. You don't
   need to do anything in the original project.

## 3. Add your first light

1. Select a light that is safe to switch. Check its name and room.
1. Choose **Review devices**, then **Add 1 device**.
1. Turn the new light on and off in the Control4 app. The original light follows
   and the app shows its state.

Leave the original light in its project. It still does the work.

## If something stops you

| What you see                   | What to do                                                                                                                                                  |
| ------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| No answer when pairing         | Check that both projects have the same release of C4 Extend Connector. Then choose **Pair** in both within two minutes, one to use lights and one to share. |
| A light is missing             | Choose **Refresh**. Only [supported devices](https://github.com/skialpine/Control4-Extend-C4#supported-devices) are listed.                                 |
| The new light does not respond | Read **Driver Status** on the light, then on C4 Extend Connector.                                                                                           |

## Next steps

- Add the rest of your devices the same way.
- Program the light's **Top** and **Bottom** button events in the destination
  project.
- To replace devices that use a legacy link driver, read **Replace Legacy
  Devices** in the C4 Extend Connector documentation first.
- Each driver has its own guide on its **Documentation** tab in Composer.
