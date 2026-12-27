# Tasks

See `documentation/qualification.md` for observation records, limitations and timing distributions. Completed trials apply only to the tested configurations.

For every task, check Finite Labs first. Land any missing reusable behavior and its tests in Control4-Extend-Template, then consume its pin here. Review the local diff for source-specific code only.

## 1. Qualify the source before committing to transport

- [x] 1.1 Review pinned Finite Labs examples and extension points and the relevant Snap One DriverWorks and proxy references in full. Record expected signals, bindings and version dependencies.
- [x] 1.2 Inventory installer and homeowner tasks across native editors, setup, Properties, Actions, Navigator, scenes and Programming. Use synthetic fixtures in public records.
- [ ] 1.3 With permission, observe both paddles on each LDZ-101, LDZ-102 and LDZ-5S1. Record one, two and three taps, hold and release at unchanged and changing output. Compare remote commands and local bindings. Require evidence for every paddle model before signing off gesture support.
- [x] 1.3a Verify the standard two-, three- and six-button keypad definitions and simulate classified delivery and duplicate rejection on all eleven positions.
- [x] 1.4a Observe both single taps on a linked physical KPZ-11 and replay the callback timing through the event link.
- [x] 1.4b Capture double taps, triple taps and holds on both KPZ-11 buttons. Replay recorded timing and verify independent, classified events.
- [x] 1.4c Map saved single, double and triple tap Programming IDs for both KPZ-11 buttons. Verify that simulated native events and edges together produce one tap per gesture.
- [x] 1.4d Verify physical delivery and ordering of the six native KPZ-11 taps with existing links intact.
- [x] 1.4e At the next lab connection, use unbound standard KPZ-31 and KPZ-61 examples. Compare each physical position with the native Programming editor. Have the installer save distinct comment-only scripts for every offered Single, Double and Triple Tap (9 and 18 possible mappings). Read back the event owner and ID for each. Record unavailable gestures explicitly. Verify Press, Release and button links, including the unused KPZ-31 positions. Do not execute scripts or infer missing IDs.
- [x] 1.4f Compare the verified originals and the Extend Keypad runtime events in both the Programming UI and automation interface. Correct any missing or mislabelled events, exclude unused positions, and verify saved scripts reopen on the correct button. Remove temporary examples and confirm cleanup after collecting all mappings.
- [x] 1.4g Press all six buttons of a physical KPZ-61. Compare every event with its copy and set each button light from the copy.
- [x] 1.4 Verify all gestures, event order, timing and button lights on the KPZ-11 and KPZ-61. At the owner's decision the KPZ-31 is supported but not physically tested, because no unit is available. The documentation tells installers to check its buttons.
- [x] 1.5a Switch both relays of a physical WCS10-R through their own consumers and compare each port's feedback.
- [ ] 1.5 Verify WCS10-R contact and temperature semantics. Relay addressing and feedback are covered by 1.5a. Record reported units and unavailable states.
- [ ] 1.6 Prove automatic encrypted pairing without installer-supplied certificates on OS 3.3.0 and 4.3.0. Test first use, incorrect secrets, revocation, restart and resource use before choosing transport.
- [x] 1.7 Qualify optional server verification, custom CA trust and mutual authentication separately. Test invalid credentials and rejection without downgrade in both directions.
- [x] 1.8 Record native paddle event IDs and observed tap sequences on sampled legacy lights. Compare unchanged output and remote commands in the qualification record.
- [x] 1.9 Rehearse automatic TLS pairing, persistence across independent driver reloads, revocation and late listener recovery. Record the tested OS combinations separately.

## 2. Build the first working path

- [x] 2.1 Render both pinned Copier templates with separate answers. Start from the closest base examples and enable shared endpoint and button modules. Verify a clean package build without Copier or sibling checkouts.
- [x] 2.1a Build the standalone development snapshot with separate answers and verify the four embedded child packages against their standalone builds. The tagged extension pin remains part of 2.1.
- [x] 2.1b Simulate all eleven light events through the source and destination, check replay rejection and run the light conformance suite. Native Programming verification remains part of 2.5.
- [x] 2.1c Allow several Connectors, one per remote controller, each receiving one on its own port. Simulate pairing, refusal by address and by identity, restart, renewal and a pairing saved without a port.
- [ ] 2.1d Verify two receiving Connectors in one project on controllers.
- [ ] 2.2 Verify simultaneous source and destination roles and rejection of unauthorized access and re-export in both directions.
- [x] 2.3 Restart each project independently with active mappings. Verify fresh feedback and no stale actions after a local change during the outage.
- [x] 2.4 Connect a dimmer, a binary switch and a keypad. Verify native controls, ramps, stop, scenes and local operation during loss.
- [ ] 2.5 Publish classified physical events through the shared contract. Verify the full paddle and keypad matrix, configurable timing, no single before double, no false taps and no replay.
- [ ] 2.6 Verify supported LED feedback and linked button actions independently of local load changes.
- [x] 2.7a Integrate optional server and mutual TLS settings through the shared credential library. Rehearse pasted PEM, file input, replacement, restart and local expiry with synthetic identities.
- [ ] 2.7 Verify native certificate settings, protected key storage, update persistence, explicit mode changes and preservation of mappings and Programming on both controllers.
- [x] 2.8a Verify certificate purpose before replacement. Expose confirmed local revocation in Quick Setup and simulate both roles rejecting stale requests, forgetting custom credentials and retaining a mapping across reload.
- [x] 2.8b Stage replacement credentials until the authorized project responds. Verify explicit recovery after refusal, stale session, timeout and reload. Rehearse packaged peers exchanging a catalog over local mutual TLS.
- [ ] 2.8 Qualify expiry reporting on each OS, replacement with rollback, isolation of working files and cleanup. Test expired and revoked credentials on active links and after restart.
- [x] 2.9 Render the two development templates and build Connector, Light and Relay packages. Verify combo identity, light proxy and relay bindings with test/test_driver_definitions.py.
- [x] 2.10 Authenticate the catalog, exclude imported lights and make every supported original light controllable after pairing. Compare the paired list against the eligible inventory.
- [x] 2.11 Deliver native paddle occurrences and state separately. Verify all eleven destination events, duplicate rejection, saved Programming and fresh state on reconnect.
- [x] 2.12 Exercise native dimmer and switch commands and verify matching feedback. Record ramp and stop results separately by direction.

## 3. Complete setup and additional channels

- [x] 3.0 Verify CXZ-RCR1-B read-only discovery, embedded package installation, duplicate prevention and all eight port definitions. Exercise independent feedback with simulated consumers.
- [ ] 3.0a Qualify bound CXZ-RCR1-B consumers, physical relay commands with isolated loads, contact transitions, repair and latency.
- [x] 3.1a Share the WCS10-R and enable outputs on both modules through their source consumers. Simulate a refused command, a late first state, reconnect without commands and a read-only source.
- [x] 3.1b Share the WCS10-R's temperature variables. Simulate a module that has not reported, zero and negative readings, a reconnect and a foreign stream, and repeat with driver variables on the lab controller.
- [x] 3.1c Add a temperature sensor binding to Extend Relay with a selectable scale. Simulate binding, a request, a scale change and no reading, and repeat with a display driver on the lab controller.
- [x] 3.1d Share the C4-Z2IO. Simulate relays, contacts, readings, IR codes, a held button, a lost link and an older Connector. Repeat IR and readings with Control4's own driver, without a module, on the lab controller.
- [ ] 3.1e Qualify a physical C4-Z2IO: IR at an attached device including a held button, both relays with isolated loads, contacts, readings and each IO Option.
- [ ] 3.1 Qualify physical relay, contact and temperature channels independently on isolated loads. Verify units, Programming, bindings, isolation and no output commands at startup or reconnect.
- [x] 3.2 Complete missing-target repair in Quick Setup. Have an independent reviewer repeat discovery, room assignment and missing-target recovery at normal and constrained sizes.
- [x] 3.3a Simulate missing packages, load refusal with a stored package, repeat setup, interrupted adds across Connector restart, preserved edits and reassignment. Recheck the destination before resuming.
- [ ] 3.3 Verify native registration of a stored but unregistered package and recovery after a Connector restart in Composer. Confirm assignment, device identity and Programming survive.
- [ ] 3.4 Recheck keyboard access, errors, focus and native setup with the installer. Record results per task and repeat affected checks after fixes.
- [x] 3.5 Verify both relay outputs and the contact with virtual consumers. Check independent commands, live transitions, silent baselines and zero relay dispatches across three reconnects.
- [x] 3.6 Verify source names in Properties, automatic room suggestions, filtering, hidden assignments, duplicate rejection and partial retry using the shared picker and a registered package.
- [x] 3.7 Deliver Light, Switch and Relay inside the client Connector. Verify a Connector-only update preserves local IDs, assignments and working Programming.
- [x] 3.8 Offer Lighting switch and Experience Button for a binary source. Keep one mapping across both choices and verify selection, review and retry at both widths.
- [x] 3.9a Bundle the keypad preview with the Connector. Simulate two, three and six buttons, verify independent Programming and proxy actions, reject repeated frames and retain the original names offline.
- [x] 3.9b Adopt Extend Template v0.0.3 and require each Press and Release in the keypad replay.
- [x] 3.9c Set an original keypad's button lights from its copy's links. Rehearse colors, a competing link, unlinking, disconnection, restart and deletion on the lab controller.
- [x] 3.9e Set an original dimmer's or switch's button lights from its copy's control links, in the original's own colors. Simulate a load that stays on, unlinking, a short and a long disconnection, deletion and a read-only original.
- [ ] 3.9f Confirm at a physical switch that both button lights follow a linked light on and off and return after unlinking.
- [x] 3.9d List the KPZ-31 and KPZ-61 in Quick Setup at the owner's request, before physical presses. State in the documentation that only the KPZ-11 has been pressed.
- [ ] 3.9 Verify the native keypad layout, physical button identity, independent gestures, links, LEDs and replacement on the KPZ-11 and KPZ-61. The KPZ-31 is excluded as in 1.4.
- [x] 3.10 Share blinds, fans and color lights of any brand. Simulate each, then add them through Quick Setup on the lab controller and compare every command and report with its original.
- [ ] 3.10a Verify a physical blind, fan and color light.
- [x] 3.11 Share sensors, relays, plain dimmers and switches of any brand, and a fan's direction, as a second change.
- [x] 3.12 Share keypads of any brand that use Control4's keypad proxy, with their buttons, names, taps, links and lights. Simulate them, then press every kind of button on the lab controller.
- [ ] 3.12a Verify a physical keypad that uses the keypad proxy.

## 4. Migrate and qualify

- [x] 4.1a Preview explicit staged device mappings, supported light settings, bindings, scene members and Programming in a backup. Withhold the proposal for unresolved references and verify both Light V2 parent bindings after transfer.
- [x] 4.1b Replace legacy link lights and keypads from Quick Setup. Match originals, move scenes and light button links, list remaining work and remove unused old devices. Test against synthetic devices and both page widths.
- [x] 4.1c Rehearse the replacement on the lab controller with stand-in devices, including an interrupted move, a refused scene change and removal from the page in Composer.
- [x] 4.1d Replace legacy blinds, fans and color lights, with their button links. Rehearse a blind and a fan on the lab controller with the legacy drivers.
- [x] 4.1e Replace legacy relays and sensors, with 3.11.
- [x] 4.1 Replace one light in an authorized installation.
- [x] 4.2 Exercise transfer, readback and rollback against synthetic projects including a missing keypad. Verify originals remain usable on failure.
- [ ] 4.3 Complete remaining timing coverage for source gesture classification, physical feedback, scenes, LEDs, discovery, provisioning, startup and full outage recovery. Report sample counts, distributions, clocks and logging with bounded opt-in instrumentation.
- [ ] 4.4 Run regression checks, privacy and provenance review and final audit. Prepare a staged pilot with rollback instructions. Obtain separate authorization before changing an installation.
- [x] 4.5 Record opt-in latency distributions for simulated dimmer, switch, paddle events, both relay ports, contact, catalog transfer and subscription recovery. Compare rapid and paced commands and repeat without background project reads.

## 5. Verify installer experience

- [x] 5.1 Rehearse managed trust exchange on release builds. Verify independent pairing approval, mismatch, cancellation and timeout before granting access.
- [x] 5.2 Review the paired project, connection health, encryption state, client count and next action at normal and constrained widths. Verify diagnostic details remain available in Advanced.
