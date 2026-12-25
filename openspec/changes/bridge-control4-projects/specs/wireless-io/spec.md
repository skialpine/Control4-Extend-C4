# Spec Delta

## Purpose

Expose Card Access WCS10-R and Control4 CXZ-RCR1-B channels independently across projects.

## ADDED Requirements

### Requirement: Contact/Relay Extender
The CXZ-RCR1-B SHALL provide four relay outputs and four independent contact inputs on one destination device. The Connector SHALL include the matching client package. A physical output SHALL accept commands only through its supported consumer in the source project, after that consumer verifies its state.

#### Scenario: Add a four-port extender
- **WHEN** the installer selects the extender in Quick Setup and confirms the addition
- **THEN** the destination provides relay ports 1–4 on 100–103 and contact sensors 1–4 on 200–203
- **AND** input 202 is Contact Sensor 3 and cannot receive a relay command
- **AND** repair accepts only a replacement with the same layout

### Requirement: Relay isolation
Both SPST ports SHALL provide separate native relay connections with confirmed feedback or explicit unknown state. Programming SHALL remain on each bound consumer. The WCS10-R provider SHALL NOT declare duplicate events.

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
