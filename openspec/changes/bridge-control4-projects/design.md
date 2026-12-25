# Design

## Context

The legacy bridge exposes dimmable and binary loads, keypad links and scene members. A missing keypad target demonstrates why an installer needs a repair path. Inventory establishes wiring only. The qualification record covers sampled paddle signals, encrypted delivery across OS 3.3.0 and 3.4.3, and simulated relay feedback. The remaining physical models, isolated relay loads and OS 4.3.0 still need verification.

## Goals / Non-Goals

Extend selected devices across two independent Control4 projects while preserving local control. First release requires physical multi-tap and native lighting, keypad and wireless I/O support. Exclude whole-project replication, cloud routing and automatic replacement.

## Decisions

### Prove physical events first

Review the pinned Finite Labs libraries, examples and extension points and read the relevant Snap One DriverWorks and proxy references in full. Record the documented signal expected from each model. Run a bounded passive observation per model with permission. Compare physical taps at unchanged output with remote commands. Preserve local bindings. A level report cannot distinguish these actions.

Prefer native classified events when complete. Otherwise classify documented press and release edges per button on the source clock. Delay only the ambiguous Programming tap until the configured interval closes. Keep native local action and hold handling responsive. Cancel unfinished sequences on loss. Pass one completed gesture to the shared publisher. If the hardware lacks sufficient evidence, stop that release path and report the exact gap.

### Connect projects

Install the same C4 Extend Connector package on each project. Pairing authorizes the full supported original lighting inventory, including control. The destination selects which devices to add. Retain earlier light-hosted sessions and their Programming. The destination connector coordinates new imports. Physical wireless I/O remains excluded until separately qualified. Permit both roles per project, excluding imported endpoints from export. Qualify authenticated encrypted transport and persistent peer identity on OS 3.3.0 and 4.3.0 before selecting a library. Use supported template facilities. Pair explicitly, reject unknown peers and support revocation.

Allow several Connectors in a project but one per remote controller. Each receiving Connector listens on its own port. The first keeps 48362, and a later one takes the lowest port no other Connector uses. The pairing reply carries a port other than 48362. Connectors ask each other for ports and compare hashed addresses and origins before pairing. Refuse to pair if one can't answer.

Discover capabilities per source channel. Subscribe only to selected endpoints. Refresh current state after reconnect before enabling control. Never replay queued commands or gestures. Measure command acceptance separately from observed feedback. Keep source and destination times separate unless their clocks are verified.

### Pair without copying certificates

Use automatic TLS as the candidate default. Every pair includes a newer controller capable of issuing its own server identity. Verify capability during setup. Keep the TLS listener role independent of which project exports devices. An older source can open an outbound link and publish its selected channels over that connection.

The installer chooses the peer in either project. An unpaired Connector accepts the first request from a controller that its Director has discovered, and otherwise only from an address the installer entered there. Exchange public trust material directly during a bounded pairing window and pin it from then on. The owner chose this over comparing codes and approving in both projects, because it is simpler and the projects share a local network. While a Connector is unpaired, a device that takes over or imitates a discovered controller's address could pair in its place. A paired Connector ignores new requests. Use a separate revocable client credential per link, sent only over verified TLS. Keep private keys on the generating controller. OS 3.3.0 does not return the key from the tested signing request API. Do not require a client certificate for automatic pairing.

Require a new pairing after a trust mismatch and never downgrade to plaintext. For managed credentials, test protected persistence, renewal before expiry, rotation of the trust anchor and recovery after an outage.

Follow the HA connection model for optional credentials. In Advanced, let the installer select custom certificates later without changing device identities or Programming. The listener needs its own server certificate and key in this mode. The connecting side verifies the server and can supply a custom CA for private trust. Client authentication by certificate is a separate choice. Require a matching client certificate and key when the listener requires mutual authentication. Preserve project authorization in every mode.

Use pasted PEM before file paths, protect stored private keys, and preserve saved settings through updates. Hide unused empty certificate fields while keeping saved entries editable. Never load an inactive credential. Validate edits before replacing a working configuration. If certificate verification fails, explain what needs correction and keep the link offline. Only an explicit mode change may disable certificate verification.

### Maintain optional certificates

For custom certificates the installer obtains replacements from their own issuing authority. Do not ship an issuer key, silently generate replacements or assume automatic renewal. Track validity separately for the listener, client and custom trust chain. Qualify access to expiry dates on each supported OS before promising advance warnings.

Follow the HA pattern of encrypted persistent storage for pasted material. Recreate any working files required by the connection API after updates. A private key written as a PEM file needs separate protection. Verify file access, separation between links and cleanup after replacement or removal. Keep reusable storage and selection behavior in the shared template and leave peer identities with the integration.

Stage replacement credentials together. Verify the new connection to the same authorized peer before committing the replacement. Keep the previous valid configuration on failure, report the reason and allow retry. When existing credentials expire or are revoked, block that link until corrected. Retain device mappings and Programming throughout.

### Build from both templates

Render the Finite Labs Copier base first, using [Finite Labs v0.10.25](https://github.com/finitelabs/control4-driver-template/tree/v0.10.25). The connector checks active children at startup and prepares selected packages only on confirmation. Choose the closest supported examples. Apply a compatible tagged Control4-Extend-Template release to the same root with endpoint state and button Programming enabled. Keep independent pins in `.copier-answers.yml` and `.copier-answers-extend.yml`. Build checked-in output with the base tools. Update one answers file at a time and verify the other template and project-owned files remain unchanged.

For every feature, use the supported Finite Labs API first. If a capability could serve another source system, implement and test it in Control4-Extend-Template before consuming it here. Extend can be the first consumer. Keep local code limited to Control4 project discovery, peer protocol, physical signal acquisition, legacy project mappings and thin driver wiring.

For example, the source adapter reads paddle signals. Reusable tap classification, event publication and replay handling belong in the shared template wherever the base lacks them. A source that already classifies taps bypasses counting. Apply the same boundary to setup, selection, state recovery, migration and timing. Review new local modules for reusable logic before merging.

### Deliver in slices

Select a keypad layout by the original driver file. Match its declared button count with the press and release descriptions and button links. The two-button keypad skips the middle position and the three-button definition includes unused events. Prefer verified native tap events for each button. Use shared timing at the origin only for gestures that lack a native classification. Never publish both a native and a timed tap for the same gesture. An event-only subscription starts with an empty snapshot and never replays gestures. Keep existing links in place during observation.

Use the shared template's button-programming and endpoint-state contracts. First prove a dimmer, binary switch and keypad end to end. Then qualify scene membership, button links, supported LEDs and independent WCS10-R channels. A relay report describes the output only. Do not infer attached equipment state. Test with an isolated load.

Borrow an original's button light only while its copy is linked to a device that reports a state. Save the original's settings before the first change and keep them until they are returned. The source sends the keypad the same commands Composer does, so its wiring stays in place. Set both of its colors to the one to show, since only the original's own link can switch the light and the driver's reported color does not prove what it shows. Offer the lights as the existing writable grant so an earlier Connector is never asked. Keep both sides of this in the shared template.

### Preserve installations

Quick Setup uses the shared revisioned catalog and searchable picker. Hide mapped devices by default and show their destinations under Show all devices. Reserve each original during creation and refuse duplicate mappings. Keep source room and device names in Properties while offline. Suggest room matches, preserve edits across filters and display unresolved mappings. Keep local identities on repair. Inventory bindings, Programming, scenes and settings before cutover. Prefer a compatible update where supported. Otherwise stage replacements, verify references, switch ownership once and read back the result. Retain originals for rollback until verification succeeds. An unsupported transfer blocks that item.

## Risks / Trade-offs

Legacy hardware may expose different signal detail or transport support. Require observed evidence before claiming compatibility. Parallel drivers can double-trigger actions, so shadow validation observes only. Test rollback with a synthetic project before any production cutover.

### Wireless channel ownership

The WCS10-R provides connections. Resolve each approved source consumer
against its live provider binding. Read verified state from that consumer,
then forward its native events on a separate ordered stream for each port.
A missing consumer leaves the port unsubscribed. An unverified consumer
supplies the initial sequence with unknown state. The peer maps the channel
to its own approved binding and supplies native state or transition feedback.
The bound destination driver owns Programming. Retire the stream and stop
subscriptions before changing the selection or link.

IR outputs have no source consumer to go through. Control4 sends the complete
code with each command, so forward the command and code unchanged. The source
Connector becomes a consumer of the original output through a saved dynamic
connection. Create it on first use, because the module takes its IR settings
from one bound device. The copy cannot carry a device's inverted or no-carrier
IR setting.
