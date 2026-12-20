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
Only an explicit migration SHALL transfer selected settings, bindings, scenes and Programming with preview, readback and rollback.

#### Scenario: Transfer fails
- **WHEN** a scene reference cannot be verified
- **THEN** the affected cutover is reversed and the result identifies what needs attention

### Requirement: Link status and pairing
Setup SHALL show the paired project name, connection health, encryption status and next action. It SHALL show connected client count and retain access to the server address, port, OS version, protocol version, device identifier and driver version in Advanced. The normal workflow SHALL require no certificate copying.

#### Scenario: Review a connected project
- **WHEN** the installer opens a configured link
- **THEN** the installer can identify the peer, see whether the session is encrypted and find the connected client count without reading a log

#### Scenario: Review a new pairing
- **WHEN** the installer starts pairing
- **THEN** both projects identify the proposed peer and offer a matching verification step before granting access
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
