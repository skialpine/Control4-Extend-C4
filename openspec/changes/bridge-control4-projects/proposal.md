# Proposal

Repository `Control4-Extend-C4`

## Why

The legacy bridge leaves physical paddle multi-taps unavailable and can leave an imported device pointing at a missing source. Owners need native controls and reliable physical gestures across projects.

## What Changes

Qualify physical events first. Pair two projects locally, list all supported original lights, provision selected devices and transfer existing work through a reviewed migration.

## Capabilities

### New Capabilities

- `project-link` — Automatic encrypted pairing, optional installer-supplied certificates, source authorization and recovery.
- `extended-lighting` — Native lights, switches, keypad and paddle gestures.
- `wireless-io` — Card Access WCS10-R outputs and sensors.
- `project-setup` — Quick Setup, mapping repair and migration.

### Modified Capabilities

None.

## Impact

Uses the same C4 Extend Connector package on both projects, native endpoint packages and a pinned Control4-Extend-Template release. No Home Assistant runtime dependency. Existing projects remain operational until explicit cutover.
