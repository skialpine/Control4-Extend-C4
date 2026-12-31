# Spec Delta

## Purpose

Let a handheld remote on one project's wireless mesh control a room in another project.

## ADDED Requirements

### Requirement: Keys control the destination room
Extend Remote SHALL send each key of an SR-250 or SR-260 to the room it is placed in, with the press, hold and release commands of Control4's own remote driver. A hold SHALL end when its release is lost.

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
The menus SHALL have the entries, names, order and symbols that Control4's own remote shows for the same room, as recorded in `native-menus.md`, except Now Playing when no music service plays. List SHALL open Change Rooms, Custom Buttons, Lighting, Shades, Comfort, Security and Settings, as far as the room has them. Back SHALL return to the entry that was chosen. An open page SHALL follow its devices. Locks and relays SHALL need a second choice.

#### Scenario: Light changes while its page is open
- **WHEN** a light on the open page changes
- **THEN** the page shows the new state

#### Scenario: Room with an alarm
- **WHEN** the room has an alarm partition
- **THEN** Security leaves it out, as Control4's own remote does

### Requirement: Pages come from what a device reports
A page SHALL be built from what its device says it can do, so a device needs no support of its own. A thermostat SHALL have the setpoints, modes, holds, fan settings and presets it reports. A music service SHALL have the tabs, screens and actions its driver declares, and nothing SHALL be asked of it until it is opened.

#### Scenario: Thermostat without a fan
- **WHEN** a thermostat reports no fan modes
- **THEN** its page has no Fan entry

#### Scenario: Music service
- **WHEN** the user opens a service, then a tab, then a channel and plays it
- **THEN** each menu is the service's own and Now Playing opens

### Requirement: No placeholder devices
Neither project SHALL need devices that stand in for the other project's sources or rooms.

#### Scenario: Add a remote
- **WHEN** an installer adds a remote
- **THEN** the original project gains one link driver and the destination project one Extend Remote
