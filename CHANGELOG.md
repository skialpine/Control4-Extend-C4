# <span style="color:#109EFF">Changelog</span>

<!--
Template for a new release entry (copy below the heading, fill in, uncomment):

## v[Version] - YYYY-MM-DD

### Added
- Added

### Fixed
- Fixed

### Changed
- Changed

### Removed
- Removed
-->

## Unreleased

## v2027010103 - 2027-01-01

Update both projects to use what is new for **Extend Remote**.

### Added

- **Shades** on **Extend Remote** shows a shade's position, and where it is
  going while it moves, and has **Toggle**. Only what the shade can do at that
  moment is listed, as on a Control4 remote.

- **Now Playing** on **Extend Remote** has **Shuffle**, **Repeat** and **Clear**
  for Control4's own player when no music service plays. What is playing opens
  its album and artist, and the queue marks the song that plays.

### Fixed

- After you choose an action for a song of a music service with **Extend
  Remote**, such as removing it from the queue, the list it came from is shown
  again, not the song's menu.

## v2027010101 - 2027-01-01

### Added

- **Config** on an SR-260 with **Extend Remote** has **Factory Defaults**, which
  puts the remote's own settings back. The remote then restarts, and stays
  paired.

### Fixed

- A long list, such as a music service's channels, opens without a delay of
  several seconds with **Extend Remote**. The original project's controller did
  nothing else while it received the list.

## v2026123112 - 2026-12-31

### Fixed

- **Replace Legacy Devices** moves lights in projects with Default Off Toggle
  scenes and checks for newly created scenes before moving a light.

- **Extend Remote** shows the battery level of an SR-250 too. Update both
  projects.

## v2026123111 - 2026-12-31

Update both projects to use what is new for **Extend Remote**.

### Added

- **Extend Remote** dims the highlighted light under **Lighting** with the
  number buttons, as Control4's own remote does. 1 is 10%, 9 is 90%, and 0
  switches it on or off.

- **Extend Remote** shows the battery level of an SR-260, also as a variable for
  programming.

- An SR-260 on **Extend Remote** has its **Config** menu, changes rooms with
  Left and Right on the first line of **List**, and shows Control4's icons for
  lights, locks, sensors and current choices.

- **Extend Remote** has programming commands that make the remote beep, so it
  can be found.

- **Extend Remote** shows a new thermostat setpoint at once and counts every
  press, also with a thermostat that takes seconds to report the change.

### Changed

- **Extend Remote** opens menus faster in a room with many music sources.

### Fixed

- **Lock** and **Unlock** on **Extend Remote** did the opposite for a door lock
  that is connected through a relay, and its state was reversed.
- An SR-260 on **Extend Remote** no longer hangs when you open **Config**.
- A remote on **Extend Remote** no longer stays blank after it wakes up.
- Number buttons on **Extend Remote** no longer reach the room's source while a
  menu is open.
- Deleting an Extend device now tells the other project, so a remote whose
  device was deleted is free at once.
- **Replace Legacy Devices** no longer stops at a light when the saved members
  of a lighting scene can't be read. It asks the scenes themselves.

## v2026123101 - 2026-12-31

### Added

- Choose **Experience Button** for a single relay in Quick Setup to control it
  directly from Navigator with **Extend Switch**.

- Both **Extend Relay** and **Extend Switch** support programming the C4-FS1-Z
  indicator colors. Use **5 - Trace** on the copy and both Connectors to follow
  relay requests and feedback.

## v2026123001 - 2026-12-30

### Added

- Added **Extend Remote**. An SR-250 or SR-260 remote paired with one project
  can control a room in the other. Its buttons work as usual, and its screen
  shows menus like those of a Control4 remote in that room, with music services'
  own menus. Update both projects first, then add it with **Add a remote** in
  Quick Setup of the project whose wireless network it joins. Music services'
  menus, sharing music, Custom Buttons, shades, doors, locks and relays have not
  been tested from a real remote yet, nor the current menus on an SR-260.

### Fixed

- Fixed a setting changed just before a driver update going back to its old
  value. The drivers now wait 5 minutes first, so an update takes about 10
  minutes in all. In the update to this release, C4 Extend Connector itself
  doesn't wait yet.

## v2026122604 - 2026-12-26

### Added

- Added **Invert Relay** to **Extend Relay**, for a relay that shows open when
  its equipment is on.
- Added **Power on speed** to **Extend Fan**. It turns the fan on at its preset
  speed, or lets the original choose.
- **Extend Keypad** now copies most other keypads of any brand, such as a
  configurable, wired or Lux keypad, with their button names, taps, button links
  and button lights. Update **C4 Extend Connector** in both projects. These
  keypads have not been tested with real presses.

### Changed

- **Replace legacy devices** carries over the power-on setting of a fan.

## v2026122603 - 2026-12-26

### Added

Update both projects before you add any of these.

- Added single relays and contact sensors that use Control4's own relay and
  contact drivers, such as a door contact or a fireplace, to **Extend Relay**.
  Each has its own **Opened** and **Closed** events and button links.
- Added dimmers and switches of any brand to **Extend Light**, without button
  events.
- Added direction to **Extend Fan** for originals that can reverse. A fan you
  already added keeps working without it. To get it, delete the fan and add it
  again.
- Added relays and contact sensors to **Replace legacy devices**, with their
  connections and button links.

### Changed

- **Extend Relay** now covers every relay and I/O module, and its connections
  match the original. Devices you already added keep their connections.

### Removed

- Removed **Extend Contact/Relay Extender** and **Extend Z2IO**. Extend Relay
  replaces them, and devices that use them stop working after this update.
  Before you update, note their connections and Programming. Afterwards, delete
  them, add the originals again in Quick Setup, and set them up from your notes.

## v2026122602 - 2026-12-26

### Added

- Added blinds as **Extend Blind**, fans with one to seven speeds as **Extend
  Fan**, and color and adjustable white lights as **Extend Light**, from any
  brand with a Control4 driver. Update both projects, then find them in Quick
  Setup. They have been tested with simulated devices, not real ones yet.
- Added blinds, fans and color lights to **Replace legacy devices**, with their
  button links. Extend Light has no button links for color. Disconnect those
  from the old light and use Programming instead.

### Changed

- Added a **Tested Hardware** chart to the guide, and a form to report how your
  hardware works.
- Changed the **Support** section of the guide: questions and ideas now go to
  GitHub Discussions, and problems still go to Issues.

### Fixed

- Fixed an Extend Light that no longer showed changes made at the original after
  it was first controlled from the destination project, until the controller or
  driver restarted. Commands still reached the original. Update the destination
  project.

## v2026122601 - 2026-12-26

### Removed

- Removed the other drivers' files from the release page and the ZIP. C4 Extend
  Connector contains them and is the only driver to load. If the installed
  release is older than v2026122506, load the new C4 Extend Connector by hand
  once.

## v2026122507 - 2026-12-25

### Changed

- Changed the release from pre-release to stable, the first one for C4 Extend.
  With **Update Channel** on **Production**, the default, the drivers now update
  by themselves. The drivers have not changed since v2026122506.

## v2026122506 - 2026-12-25

### Added

- Added the **C4 Extend Quick Start**, a two-page PDF with each release: two
  projects paired and a first light working.
- Added a troubleshooting table, the supported devices and the requirements to
  C4 Extend Connector's documentation.

### Changed

- Changed the driver documentation to be shorter, with setup steps first.
- Changed updates to need one file, C4 Extend Connector's. It then updates the
  other drivers from the copies it carries. A later release will list only C4
  Extend Connector. A project that skips this release must load that one by hand
  once.

## v2026122505 - 2026-12-25

### Changed

- Changed Extend Light to use less memory. It no longer contains the code to
  pair with another project by itself, which only C4 Extend Connector does.

### Removed

- Removed pairing through a single Extend Light, which only an early preview
  offered. If you still use it, choose **Forget pairing** in the original
  project. Then install C4 Extend Connector in both projects, pair them, and add
  the light again in Quick Setup.

## v2026122504 - 2026-12-25

### Added

- Added button lights that follow a linked light. When **Top Control Link** or
  **Bottom Control Link** on Extend Light or Extend Switch is connected, that
  button on the original shows whether the linked light is on, in the original's
  own colors. Update both projects.

## v2026122503 - 2026-12-25

### Added

- Added the C4-Z2IO as **Extend Z2IO**, with its relays, contacts, IR outputs,
  temperature and humidity. It is listed under **Relays** in Quick Setup. Update
  both projects. It has not been tested with a real module yet.

## v2026122502 - 2026-12-25

### Added

- Added a **Temperature** connection to Extend Relay, so a display driver can
  show the WCS10-R's temperature in the Control4 app. Set **Temperature Scale**
  to the unit the original reports. Update the project with Extend Relay. The
  other one needs v2026122501 or later.

## v2026122501 - 2026-12-25

### Added

- Added the WCS10-R's temperature to Extend Relay, as the variables
  **TEMPERATURE** and **LOCAL_TEMPERATURE** that the original has. They appear
  after its first reading. Update both projects.

## v2026122419 - 2026-12-24

### Fixed

- An Extend Light's **Default On** level now also applies at the original
  dimmer, so its own paddle turns on to the same level. The first connection
  takes the original's level unless you already changed it here. Update both
  projects.

## v2026122418 - 2026-12-24

### Changed

- Renamed Extend Connector to **C4 Extend Connector**. A copy already in a
  project keeps its name until you rename it in Composer.

## v2026122417 - 2026-12-24

### Removed

- **This breaks compatibility:** Removed Extend Light's separate paddle and
  level events. Before updating, back up the project and write down the actions
  on them. After updating, add the actions to the light's own events: under
  **Buttons Events**, **Pressed**, **Released**, **Single Tap**, **Double Tap**
  or **Triple Tap**, and its own level events. Composer shows the taps only
  after the update. Extend Switch keeps its events.

### Added

- Added **Replace legacy devices** to Quick Setup. It adds each replacement with
  the same name and room, moves a light's scenes and button links, lists the
  Programming left to move and removes old devices that nothing uses. It says
  how long a list takes, goes on when Composer closes the page and leaves out a
  device that can't be replaced.
- Added switching for WCS10-R and CXZ-RCR1-B relays. Commands go through the
  device on the original relay port. Existing pairings cover relays too. Update
  both Connectors.
- Changed pairing to start in either project, with nothing to do in the other.
  There are no codes to compare. Update both Connectors.
- Added a list of the controllers found on the network when pairing. An address
  can still be entered.
- Added automatic updates from GitHub releases, with **Automatic Updates** and
  **Update Channel** properties and an **Update Drivers** action on Extend
  Connector.
- Added **Top Control Link** and **Bottom Control Link** to Extend Light and
  Extend Switch. A dimmer or switch with no load of its own can control another
  light, like a keypad.
- Changed Driver Status to show "Initializing" while a driver starts. The Lua
  window accepts commands.
- Added support for several Connectors in a project, each paired with a
  different controller. Quick Setup refuses a second Connector for the same
  controller. Existing pairings are unchanged. Update every Connector before
  adding another.
- Added a Quick Setup message with **Try again** when the Connector can't update
  the Extend devices in the project. It also tries once more by itself.
- Added sharing for LDZ-5D1 outlet dimmers. Each dimmable load is listed as its
  own light. Update both Connectors.
- Added button lights to the keypad preview. An original button's light follows
  what its copy is linked to, with Follow Bound Color, On Color and Off Color
  settings per button. The original's own settings return when the link is
  removed. Update both Connectors.
- Added a keypad preview to the Connector package. Quick Setup lists two-,
  three- and six-button keypads (KPZ-11, KPZ-31 and KPZ-61) once both Connectors
  are updated. The KPZ-11 and KPZ-61 have been tested with real presses.
- Added native tap events for three- and six-button keypads to the preview.
- Changed the keypad preview to use only the native keypad events, matching the
  original keypad. This removes its separate event list, including hold.
- Added button links to the keypad preview, with the original keypad's names.
- Fixed single, double and triple taps in the keypad preview, which did not run
  Programming.
- Fixed the keypad preview's connection to the native keypad proxy, which left
  it without buttons.
- Fixed the keypad preview losing its button link connections when the
  controller restarts.
- Changed the keypad preview to treat a press as a hold after 290 ms for button
  links, close to the original KPZ-11. Taps come only from the original.
- Added a backup preview for device replacements and conflicting assignments.
- Added the paired project, encryption status and connected client count to
  Quick Setup.
- Added a way to cancel pairing.
- Fixed adding or replacing several devices, which stopped when Composer
  selected the first new device. The driver now goes through the whole list, and
  Quick Setup shows its progress when you return.
- Added a way to stop sharing while keeping mapped devices and Programming.
- Added automatic, custom server and mutual TLS certificate options in Advanced
  with an action to apply changes.
- Fixed changing the certificate mode on the original project, which kept using
  the previous certificates and was refused.
- Changed the message for an expired certificate to say that it has expired.
- Fixed custom certificates being refused on controllers before OS 3.4.1, which
  give drivers no OpenSSL.
- Added separate messages for a certificate from another authority or for
  another purpose.
- Changed the pairing status before OS 3.4.1 to say that adding devices from
  another project needs a later OS. Sharing devices works.
- Added latency measurements for Connector startup, device lists, package
  installation and device creation.

### Changed

- Changed pairing to use certificates that pass strict verification, requiring
  both Connectors on earlier development builds to update and pair again.
- Changed certificate replacement to verify the new credentials with the paired
  project before saving them.
- Changed Reconnect with saved certificates to discard pending edits.

### Fixed

- Fixed stale source names in Properties after refreshing Quick Setup.
- Fixed Quick Setup blocking recovery after an unconfirmed device addition.
- Fixed Quick Setup skipping a missing driver file when another device of the
  same type is installed.
- Fixed new devices missing from the selected room in Navigator.
- Fixed automatic reconnection after a longer controller restart.
- Fixed outdated contact readings after changing an extender binding and
  refreshing Quick Setup.
- Fixed the light on a Control4 keypad button linked to an Extend light, which
  took the light's colors but did not follow it on and off.
- Fixed dimming when a button is held during a fade or a ramp starts twice.
- Fixed Toggle switching a synchronized group of lights twice on one press.
- Fixed duplicate devices when resuming an interrupted add after the Connector
  restarts.
- Fixed acceptance of a server certificate as a client identity or a client
  certificate as a server identity.
- Fixed renewal failures by keeping the previous certificate until it expires
  and showing how to retry.
