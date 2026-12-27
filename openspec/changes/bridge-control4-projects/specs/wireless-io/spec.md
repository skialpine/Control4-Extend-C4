# Spec Delta

## Purpose

Expose single relays and contacts, and the channels of Card Access WCS10-R, Control4 CXZ-RCR1-B and Control4 C4-Z2IO, independently across projects.

## ADDED Requirements

### Requirement: One relay driver
Every relay module, single relay and contact SHALL use one destination driver, whose connections match the selected original. It SHALL restore them before the project's saved connections are applied, so an update or a restart keeps what is connected.

#### Scenario: Update an earlier relay device
- **WHEN** a device added by an earlier release starts with this driver
- **THEN** it has the connections of its saved original under the same numbers, and their consumers stay connected

### Requirement: Single relays and contacts
Quick Setup SHALL offer every contact and relay device of the original project that uses Control4's contact or relay device types, whatever it is connected to. The installer decides which to add. The copy SHALL provide a contact on 10, a relay on 11 for a relay device, and button links on 71 and 72 for opened and closed. Commands SHALL go through the original device. The original SHALL be offered only to a Connector that accepts its kind.

#### Scenario: Inverted relay
- **WHEN** the installer inverts the copy of a single relay
- **THEN** its connections, events and button links show the reverse of the original, and it switches the reverse
- **AND** changing the setting runs no event and switches nothing

#### Scenario: The original changes
- **WHEN** the original opens or closes
- **THEN** the copy fires its Opened or Closed event once, presses the matching button link and notifies its consumers

#### Scenario: The projects reconnect
- **WHEN** the current state arrives after a lost connection
- **THEN** the copy shows it without firing an event or pressing a link

### Requirement: Contact/Relay Extender
The CXZ-RCR1-B SHALL provide four relay outputs and four independent contact inputs on one destination device. A physical output SHALL accept commands only through its supported consumer in the source project, after that consumer verifies its state.

#### Scenario: Add a four-port extender
- **WHEN** the installer selects the extender in Quick Setup and confirms the addition
- **THEN** the destination provides relay ports 1–4 on 100–103 and contact sensors 1–4 on 200–203
- **AND** input 202 is Contact Sensor 3 and cannot receive a relay command
- **AND** repair accepts only a replacement with the same layout

### Requirement: Zigbee I/O module
The C4-Z2IO SHALL provide its two relay outputs, five contact inputs, two IR outputs, two temperature sensors and humidity sensor on one destination device, with the original's connection numbers and names. Relays and contacts SHALL follow the same rules as the other modules. The original SHALL be offered only to a Connector that accepts its kind.

#### Scenario: Add a module
- **WHEN** the installer selects the module in Quick Setup and confirms the addition
- **THEN** the destination provides relays on 101 and 102, IR outputs on 201 and 202, contacts on 300–304, temperatures on 500 and 501 and humidity on 600
- **AND** a port that the original's IO Options leave out has no confirmed state

#### Scenario: Send an IR code
- **WHEN** a destination device sends a code to an IR output while the link is up
- **THEN** the original's output with the same number receives the same command and code
- **AND** the source Connector connects itself to that output on first use and keeps the connection after a restart
- **AND** a code sent while the link is down is dropped and never replayed

#### Scenario: Link lost during a held button
- **WHEN** the session ends after a code started repeating and before its stop
- **THEN** the source sends that output one stop

#### Scenario: Readings
- **WHEN** the original reports a temperature or humidity
- **THEN** the destination has it in a variable of the same name and sends it to the matching sensor connection
- **AND** a value the original shows before its first reading, or without a probe, is not shared until another reading follows in the same session

### Requirement: Relay isolation
Both SPST ports SHALL provide separate native relay connections with confirmed feedback or explicit unknown state. Programming SHALL remain on each bound consumer. The driver's own Opened and Closed events belong to single relays and contacts and SHALL NOT fire for a module.

#### Scenario: Add one module
- **WHEN** an installer adds a relay module in Quick Setup
- **THEN** one provider supplies SPST Relay Port 1 on 100, SPST Relay Port 2 on 101 and Internal Magnetic Contact on 202
- **AND** each output accepts its own consumer while unused connections remain unbound

#### Scenario: Source rules still apply
- **WHEN** the destination closes a relay whose source consumer starts a shut-off timer
- **THEN** the command reaches that consumer, its Programming runs and the later shut-off is reported to the destination

#### Scenario: State verified after connecting
- **WHEN** a source consumer verifies its state after the session starts and without an event
- **THEN** the destination receives that state once without firing an event and can then send commands

#### Scenario: State changes without an event
- **WHEN** a source consumer's state changes, or stops being verified, without an event
- **THEN** the destination is corrected without firing an event and sends no commands while the state is unknown

#### Scenario: Recovery after a command
- **WHEN** the session drops before port one confirms
- **THEN** port two remains untouched and reconnect sends no output command

### Requirement: Sensor channels
The internal magnetic contact SHALL be available on its own binding. The WCS10-R's temperature SHALL be available as the original's own read-only variables, `TEMPERATURE` and `LOCAL_TEMPERATURE`, each with the value the original reports and without unit conversion. `TEMPERATURE` SHALL also be available on its own temperature sensor binding, in the scale the installer selects, because the original names no unit.

#### Scenario: Temperature changes
- **WHEN** the original reports a new temperature
- **THEN** the matching variable changes and no relay or contact does

#### Scenario: Link down
- **WHEN** the connection is lost and later restored
- **THEN** the variables keep the last reading until the original's current one arrives
- **AND** a current reading of exactly zero is not sent until another reading follows it, because an original that has not reported also shows zero

#### Scenario: Temperature consumer
- **WHEN** a consumer is bound, asks for the value, or the reading or the selected scale changes
- **THEN** it receives the last reading in the selected scale, and nothing before the first reading

#### Scenario: Temperature unavailable
- **WHEN** the source provides a contact transition before its first temperature reading, when its own variables show zero
- **THEN** the contact updates and missing temperature is never presented as zero

### Requirement: Independent native events
The adapter SHALL subscribe only to supported consumers verified on the selected source binding. The shared binary module SHALL notify the corresponding destination binding so its bound consumer owns Programming. Snapshots SHALL restore state without firing events.

#### Scenario: No consumer on a port
- **WHEN** a source port has no bound consumer
- **THEN** no event subscription is registered for that port and the provider exposes no substitute Programming event

#### Scenario: Two events on one port
- **WHEN** the consumer on the first relay reports the same native event twice with distinct occurrence numbers and no intervening state change
- **THEN** both occurrences are published immediately for the first port and none for the second

#### Scenario: Unverified initial value
- **WHEN** a bound consumer reports a zero value with unverified state
- **THEN** the source sends an unknown baseline and the destination issues no open notification
- **AND** a subsequent live event reaches only the approved destination binding
