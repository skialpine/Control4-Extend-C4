# Proposal

Repository `Control4-Extend-C4`

## Why

Handheld SR-250 and SR-260 remotes need a dense wireless mesh. Where the mesh stays with the original project's dimmers and switches, a remote that moves to the destination project becomes unreliable. Owners need the remote on the original mesh and in control of a destination room, with its screen working.

## What Changes

- **Extend Remote Link** joins the remote to the original project's mesh and carries its keys and screen.
- **Extend Remote** in a destination room runs that room's commands and supplies its menus.
- Quick Setup in the original project adds the link driver. Quick Setup in the destination project lists the remote.

## Capabilities

### New Capabilities

- `extended-remote` — A handheld remote on one project's mesh that controls a room in the other.

### Modified Capabilities

None.

## Impact

Pairing protocol 7. Two new packages inside C4 Extend Connector. No placeholder devices in either project.
