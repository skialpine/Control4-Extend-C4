# Spec Delta

## Purpose

Connect authorized projects directly and restore selected devices after outages.

## ADDED Requirements

### Requirement: Access boundaries
Only paired peers SHALL exchange selected local channels over authenticated encrypted sessions. Imported channels SHALL be excluded from export.

#### Scenario: Reverse direction
- **WHEN** a destination also serves devices back to its source
- **THEN** only approved original channels are listed and revoked peers lose access

### Requirement: One Connector per remote controller
A project SHALL support several Connectors, each paired with a different remote controller. A Connector SHALL NOT pair with a controller that another Connector in the project already uses.

#### Scenario: Receive from two controllers
- **WHEN** a project already receives devices through one Connector and the installer pairs a second with another controller
- **THEN** both listen at the same time, and each keeps its own devices and pairing after a restart

#### Scenario: Refuse a second Connector for one controller
- **WHEN** the installer starts pairing with a controller whose address another Connector uses
- **THEN** the pairing is refused and the message names the Connector to use

#### Scenario: Recognize a controller at a new address
- **WHEN** two Connectors would receive from one controller because its address changed
- **THEN** its authenticated identity is recognized and the second pairing is refused

### Requirement: Automatic pairing and optional custom certificates
New links SHALL use verified TLS without installer-supplied certificates by default. The newer controller SHALL manage the server identity. The connecting driver SHALL authenticate with a revocable per-link credential over verified TLS and support a custom CA and optional client identity. A verification failure SHALL never select a different mode automatically.

#### Scenario: Pair without installer-supplied certificates
- **WHEN** the installer pairs two new projects with valid pairing credentials and all certificate settings empty
- **THEN** the drivers exchange public trust material directly and connect channels without a step in the other project

#### Scenario: Pair from either project
- **WHEN** both projects have an unpaired Connector and the installer starts pairing in one of them
- **THEN** both pair without codes or approval in the other project

#### Scenario: Reject an unknown controller
- **WHEN** a device that Director has not discovered as a Control4 controller asks an unpaired Connector to pair
- **THEN** the request is ignored unless the installer started pairing with that address here

#### Scenario: Reject an unknown project
- **WHEN** an unpaired project attempts to connect to a paired Connector
- **THEN** it cannot read inventory, subscribe or send commands

#### Scenario: Select custom server credentials later
- **WHEN** the installer selects custom certificates with a trusted server identity and no client certificate requirement
- **THEN** the link verifies the server without requiring a client certificate and retains mappings and Programming

#### Scenario: Require a client identity
- **WHEN** the listener requires a client certificate and the connecting project lacks a valid matching certificate and key
- **THEN** the connection fails without exposing channels or retrying in another mode

#### Scenario: Reject an untrusted server
- **WHEN** server certificate verification fails
- **THEN** the link remains offline and identifies the trust problem without disclosing credentials

### Requirement: Certificate continuity
An update SHALL retain opted-in credentials. Replacement SHALL preserve pairing, mapped devices and Programming. Expired or revoked identities SHALL fail closed.

#### Scenario: Restart after an update
- **WHEN** an update removes working files for a previously configured identity
- **THEN** the adapter restores them from protected storage before connecting or reports why it cannot connect

#### Scenario: Renew a managed server certificate
- **WHEN** the managed server certificate approaches expiry and its authority remains trusted
- **THEN** the issuer validates and saves a replacement before expiry and schedules its next renewal
- **AND** the client can reconnect after the previous certificate expires without a new pairing

#### Scenario: Independent driver updates
- **WHEN** each driver reloads separately after pairing or renewal
- **THEN** the listener restores the current verified identity and the client authenticates with its saved credentials without reopening pairing

#### Scenario: Forget a link
- **WHEN** a project revokes a link and reloads
- **THEN** the revoked authorization stays removed and the former peer cannot restore access without a new pairing

#### Scenario: Replace an expiring certificate
- **WHEN** the installer supplies a replacement certificate and key for the same authorized peer
- **THEN** the link verifies the replacement before switching and keeps the prior configuration if validation fails and it remains valid

#### Scenario: Certificate expires without replacement
- **WHEN** an active identity expires
- **THEN** the affected link stops exchanging data and requests replacement without removing its device mappings

### Requirement: Fresh recovery
The coordinator SHALL restore selected state after either side restarts without replaying commands or occurrences.

#### Scenario: Local change during outage
- **WHEN** a switch changes while disconnected
- **THEN** the new state appears after reconnection without triggering historical Programming
