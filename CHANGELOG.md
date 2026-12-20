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

### Added

- Added a keypad preview to the Connector package, with discovery disabled
  pending hardware checks.
- Added a backup preview for device replacements and conflicting assignments.
- Added the paired project, encryption status and connected client count to
  Quick Setup.
- Added a way to cancel pairing when the codes differ.
- Added a way to stop sharing while keeping mapped devices and Programming.
- Added automatic, custom server and mutual TLS certificate options in Advanced
  with an action to apply changes.
- Added latency measurements for Connector startup, device lists, package
  installation and device creation.

### Changed

- Changed Extend Light to use the same paddle press, release and tap events as
  Home Assistant lights.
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
- Fixed dimming when a button is held during a fade or a ramp starts twice.
- Fixed Toggle switching a synchronized group of lights twice on one press.
- Fixed duplicate devices when resuming an interrupted add after the Connector
  restarts.
- Fixed acceptance of a server certificate as a client identity or a client
  certificate as a server identity.
- Fixed renewal failures by keeping the previous certificate until it expires
  and showing how to retry.
