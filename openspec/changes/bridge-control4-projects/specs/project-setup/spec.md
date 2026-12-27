# Spec Delta

## Purpose

Provision, repair and transfer selected devices without losing project work.

## ADDED Requirements

### Requirement: Reviewed setup
Quick Setup SHALL list eligible devices automatically, suggest rooms, preserve edits and show what confirmation creates.

#### Scenario: Repeat setup
- **WHEN** the installer confirms an already imported channel
- **THEN** the existing mapping is shown without a duplicate

### Requirement: Missing target
A missing source SHALL disable control and offer reviewed reassignment while retaining local identity.

#### Scenario: Deleted keypad
- **WHEN** the saved target no longer exists
- **THEN** setup identifies the missing target and requires confirmation before mapping another keypad

### Requirement: Guided migration
Quick Setup SHALL offer to replace the legacy link lights, keypads, blinds, fans, relays and contact sensors of the destination project. Each replacement SHALL be selected and confirmed by the installer. It SHALL take the old device's name and room, a light's scenes and button links, and a fan's power-on setting, with readback. A setting SHALL be on the new device before anything is connected to it. An inverted relay SHALL NOT be replaced, because what the old driver reverses is unknown. Programming, keypad links and anything else that cannot be moved SHALL be listed for the installer to finish in Composer.

#### Scenario: Replace a matched light
- **WHEN** the installer selects an old light whose original is shared and confirms a current backup
- **THEN** its replacement is added in the same room and joins the same scenes and button links
- **AND** the old light stays, marked as old, with a list of the Programming that still uses it

#### Scenario: Replace a blind or fan
- **WHEN** the installer replaces a matched legacy blind or fan
- **THEN** the new device takes its name, room and button links, and an original of another kind with the same ID is never offered

#### Scenario: Replace a relay or contact sensor
- **WHEN** the installer replaces a matched legacy relay or contact sensor
- **THEN** the new device takes its name, room, button links and connected devices
- **AND** a relay set to show the reverse of its original is listed as one that can't be replaced

#### Scenario: Replace many devices
- **WHEN** the installer selects several old devices
- **THEN** the page says about how long it takes and that Composer may stop responding before anything starts
- **AND** every replacement is added first, under a name that marks it as new, with a pause after each
- **AND** a device that cannot be replaced is reported while the others go on, unless a scene is left in an unknown state

#### Scenario: Uncertain original
- **WHEN** an old device has no original, shares one with another old device or names a different one
- **THEN** it is not selected and the page says what to check

#### Scenario: Scene transfer fails
- **WHEN** a scene change cannot be verified
- **THEN** the replacement is taken out of the scenes unless removal of the original had begun, the names and links stay unchanged and the result says what to check

#### Scenario: Remove the old device
- **WHEN** nothing in Programming, Connections or lighting scenes uses a replaced device and its replacement is connected
- **THEN** the installer can remove it from Quick Setup after a confirmation
- **AND** removal is refused while any of these cannot be read

### Requirement: Link status and pairing
Setup SHALL show the paired project name, connection health, encryption status and next action. It SHALL show connected client count and retain access to the server address, port, OS version, protocol version, device identifier and driver version in Advanced. The normal workflow SHALL require no certificate copying.

#### Scenario: Review a connected project
- **WHEN** the installer opens a configured link
- **THEN** the installer can identify the peer, see whether the session is encrypted and find the connected client count without reading a log

#### Scenario: Review a new pairing
- **WHEN** the installer starts pairing
- **THEN** it completes without codes or approval in the other project, and both then identify the paired project
- **AND** the drivers exchange public material directly and retain their private keys locally

### Requirement: Identify the original device from Properties
Every extended device including a light, switch or relay SHALL show read-only Source Room and Source Device properties alongside connection status. Display labels SHALL come from the authenticated selection.

#### Scenario: A local name differs from the original
- **WHEN** the installer opens the extended device's Properties without opening Quick Setup
- **THEN** both original names are visible and the local name remains unchanged

#### Scenario: Disconnected device
- **WHEN** the selected source goes offline
- **THEN** Properties retain the last known names and indicate that the link is offline
- **AND** forgetting the selection clears those names

### Requirement: Project light catalog
After authentication Quick Setup SHALL list supported original lights, hide existing assignments by default and allow the paired client to control every supported original light without separate permission settings.

#### Scenario: Choose a second light
- **WHEN** an installer searches by original room and confirms a destination for an unassigned light
- **THEN** only that light is added and existing assignments and Programming are preserved
- **AND** Show all devices identifies mapped destinations without another Add action

#### Scenario: Repeat a pending addition
- **WHEN** the same original is requested again while its addition is pending or already saved
- **THEN** the client refuses a second addition even if the assigned device is offline

### Requirement: Shared device selection and review
Quick Setup SHALL use the shared searchable table and preserve edits across type and search filters. Review SHALL show each original and destination before confirmation.

#### Scenario: Select devices across filters
- **WHEN** the installer selects a dimmer and a switch in different filtered views
- **THEN** both selections are reviewed together and no device is added until confirmation

#### Scenario: An addition fails
- **WHEN** an addition fails after another succeeds
- **THEN** results distinguish completed, failed and unattempted devices
- **AND** the completed selection is excluded from retry
