# extended-remote Specification

## Purpose

Let a handheld remote on one project's wireless mesh control a room in another project. `native-menus.md` is in `openspec/changes/archive/2027-01-01-add-extend-remote/`.

## Requirements

### Requirement: Keys control the destination room
Extend Remote SHALL send each key of an SR-250 or SR-260 to the room it is placed in, with the press, hold and release commands of Control4's own remote driver. A hold SHALL end when its release is lost. A number key SHALL NOT reach the room while a menu is open.

#### Scenario: Lost release
- **WHEN** a held key stops reporting without a release
- **THEN** the hold ends within two seconds

### Requirement: Screen shows the destination room
The remote SHALL show the room's name and selected source, volume changes made with its keys, and the room's own menus. Menus SHALL hold only what the room has. They SHALL be sent on connection and after each navigator refresh.

#### Scenario: Source chosen on the screen
- **WHEN** the user opens Watch and picks a source
- **THEN** the room selects it and the screen shows its name

#### Scenario: Source removed
- **WHEN** the user picks an entry the room no longer has
- **THEN** nothing is selected and the menus are sent again

### Requirement: Menus match Control4's own remote
The menus SHALL have the entries, names, order and symbols that Control4's own remote shows for the same room, as recorded in `native-menus.md`, except the songs in the queue of Control4's own player and Settings at the end of Listen. List SHALL open Change Rooms, Custom Buttons, Lighting, Shades, Comfort, Security and Settings, as far as the room has them. Back SHALL return to the entry that was chosen. An open page SHALL follow its devices. Locks and relays SHALL need a second choice.

#### Scenario: Light changes while its page is open
- **WHEN** a light on the open page changes
- **THEN** the page shows the new state

#### Scenario: Number pressed on a light
- **WHEN** Lighting is open and the user presses a number from 1 to 9
- **THEN** the highlighted light dims to 10% to 90%, and the room does not get the key

#### Scenario: Zero pressed on a light
- **WHEN** Lighting is open and the user presses 0
- **THEN** the highlighted light switches on or off

#### Scenario: Remote wakes
- **WHEN** a remote wakes and nothing has changed since it went to sleep
- **THEN** it gets the time and the room's lines again

#### Scenario: Lost remote
- **WHEN** programming makes the remote beep while it is asleep
- **THEN** it gets the beep once, when it next looks for messages, without being picked up

#### Scenario: Room with an alarm
- **WHEN** the room has an alarm partition
- **THEN** Security leaves it out, as Control4's own remote does

#### Scenario: Door lock wired through a relay
- **WHEN** the user opens a locked one and chooses Lock or Unlock
- **THEN** its page says Locked, and the choice does what it says

#### Scenario: Next room on an SR-260
- **WHEN** the user presses Right or Left on the first line of List
- **THEN** the remote controls the next or previous room that isn't hidden and shows its List

#### Scenario: SR-260 setting
- **WHEN** the user opens Config, then a setting, and chooses a value
- **THEN** the remote gets it, and the page marks the value that the remote then reports

### Requirement: Battery level
Both drivers SHALL show the battery charge that the remote last reported, and Extend Remote SHALL offer it to programming as BATTERY_LEVEL.

#### Scenario: Low battery
- **WHEN** the remote reports 20%
- **THEN** BATTERY_LEVEL changes to 20 in the destination project

### Requirement: Pages come from what a device reports
A page SHALL be built from what its device says it can do, so a device needs no support of its own. A thermostat SHALL have the setpoints, modes, holds, fan settings and presets it reports. A music service SHALL have the tabs, screens and actions its driver declares, and nothing SHALL be asked of it until it is opened.

#### Scenario: Thermostat without a fan
- **WHEN** a thermostat reports no fan modes
- **THEN** its page has no Fan entry

#### Scenario: Thermostat that reports late
- **WHEN** the user raises a setpoint several times before the thermostat reports the first change
- **THEN** each press adds a step to the setpoint that was asked for, and the menu shows it
- **AND** if the thermostat has not reported it 15 seconds after the last press, the menu shows the thermostat's own setpoint again

#### Scenario: Music service
- **WHEN** the user opens a service, then a tab, then a channel and plays it
- **THEN** each menu is the service's own and Now Playing opens

#### Scenario: Shade that moves
- **WHEN** the user opens a shade that reports its level and chooses Open
- **THEN** the menu shows the position it moves to, with Stop if the shade can stop
- **AND** when it stops, the menu shows its position and what it can do from there

#### Scenario: Shuffle and Repeat of Control4's own player
- **WHEN** no music service plays and the user chooses Shuffle or Repeat in Now Playing
- **THEN** it changes for the room, from off to on or back, and the menu shows which are on

### Requirement: No placeholder devices
Neither project SHALL need devices that stand in for the other project's sources or rooms.

#### Scenario: Add a remote
- **WHEN** an installer adds a remote
- **THEN** the original project gains one link driver and the destination project one Extend Remote
