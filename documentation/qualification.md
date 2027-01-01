# Physical input qualification

## Evidence so far

Sampled LDZ-101 and LDZ-102 dimmers and an LDZ-5S1 switch each expose top,
bottom and toggle links. Saved driver definitions mark those links as providers
and the KPZ-11 keypad buttons as consumers. A matching link class alone cannot
establish that the paddle sends physical presses. Preserve every existing
binding.

Saved light proxy definitions for all three models identify five events. The
first four correspond to upper press, upper release, lower press and lower
release, respectively. The fifth reports a level change. The KPZ-11 declares the
first button on events 1 and 2 and the second on 5 and 6. Verify each source
independently.

Some saved definitions also advertise double and triple taps on both paddles.
The installer’s native Programming view shows separate single, double and triple
choices per paddle. Several entries appear disabled. Record availability and
saved action execution independently of visibility. Do not assign additional
event numbers from screen order or Light V2 action codes.

## Programming parity

Match the native order for each imported light. Retain the following functions
independently of hold detection.

| Position | Function                             | Source evidence            |
| -------- | ------------------------------------ | -------------------------- |
| 1–2      | Top button pushed and released       | Declared proxy events      |
| 3–4      | Bottom button pushed and released    | Declared proxy events      |
| 5        | Level changes                        | Declared proxy event       |
| 6–8      | Top single, double and triple tap    | Native Programming choices |
| 9–11     | Bottom single, double and triple tap | Native Programming choices |

For every row, create an isolated action, reopen it and verify its execution
count. Check the native selection rules before combining actions. A double tap
may also produce two press/release pairs. It must produce only one classified
double tap. Prefer confirmed native classifications. If only raw edges are
available, verify lossless delivery before using shared classification. Never
publish both versions of the same gesture.

The WCS10-R inventory includes two relay channels, an internal contact and
temperature variables. Output feedback, temperature units and independent
operation await isolated verification.

## Documentation and implementation boundary

- [DriverWorks API](https://snap-one.github.io/docs-driverworks-api/) documents
  device event registration by known device and event, with a callback
  identifying both. Check the installed event definitions before interpreting
  observations. Use the supplied common handlers for registration and teardown
  if needed.
- [Keypad](https://snap-one.github.io/docs-driverworks-proxyprotocol-keypad/)
  describes linked button traffic.
  [Light V2](https://snap-one.github.io/docs-driverworks-proxyprotocol-lightv2/)
  describes handling incoming button actions. Neither establishes a physical
  paddle event contract for a legacy light. Verify the original light interface
  separately.
- [Relay](https://snap-one.github.io/docs-driverworks-proxyprotocol-relay/) and
  [contact](https://snap-one.github.io/docs-driverworks-proxyprotocol-contact/)
  are separate qualification paths. Distinguish current state from transitions.
- [Finite Labs example](https://github.com/finitelabs/control4-driver-template/tree/v0.10.25/example-driver/drivers/example_light)
  supplies destination light wiring and startup. Keep native link handling with
  the library. Feed verified physical input into shared gesture handling
  separately.

## First supervised observation

Hypothesis: an individual paddle press produces a distinct occurrence even when
the load stays unchanged. Evidence must distinguish upper from lower and local
from remote actions.

1. Rehearse observation and teardown on a synthetic source. Verify event
   capture, timeout, disconnect cleanup and zero output commands. A
   variable-only trace cannot establish event absence.
1. Agree on one ordinary, accessible dimmer and a quiet time with the installer.
   Review its existing Programming and scene participation for side effects.
   Exclude critical loads. Confirm the device, proxy and current state
   privately. Use an already fully lit dimmer.
1. Prefer an existing passive event stream. If observation requires a package,
   subscription change or project edit, stop and present the exact change,
   duration, rollback and verification for approval. Never rebind a paddle to
   investigate it.
1. Limit the first capture to 30 seconds. Collect a quiet baseline, one upper
   tap, then a distinct upper double tap on cue. Record relative times, source
   role, occurrence order and whether output changed. Stop on unexpected action,
   delay, loss of monitoring or installer request. Do not retry automatically.
1. End observation, verify zero remaining listeners and compare output, bindings
   and Programming with the baseline. Confirm ordinary control with the
   installer. Report ambiguous evidence as inconclusive.
1. Only after review, schedule separate lower-at-off and remote-only controls.
   Then test both paddles at changing output, single through triple taps, hold
   and release on each model. Repeat independently for keypad buttons and LED
   feedback. Keep relay testing separate with isolated loads. No automatic
   command replay or relay cycling.

## Task inventory

Synthetic names below identify fixtures. Every task awaits native verification.
Record demonstrated or failed outcomes per row against a candidate. Preserve
previous results for comparison.

| Surface and starting state            | User action                                           | Observable result                                                      |
| ------------------------------------- | ----------------------------------------------------- | ---------------------------------------------------------------------- |
| Native editor, Hall dimmer at half    | Ramp and stop                                         | Confirmed level settles and local control still works                  |
| Native editor, Entry switch off       | Switch on                                             | Confirmed power with no brightness control                             |
| Device Setup, empty project           | Find Hall, change destination room, filter and return | Preview retains edits and creates nothing until confirmation           |
| Properties, installed Hall            | Edit an applicable setting and reopen                 | Saved value and downstream behavior agree                              |
| Actions, missing Entry source         | Inspect status and start repair                       | Missing target is clear and no replacement occurs without confirmation |
| Navigator, mixed room                 | Operate dimmer and switch                             | Correct device responds and shows confirmed state                      |
| Programming, existing paddle action   | Trigger each supported gesture independently          | One matching action per gesture, none on recovery                      |
| Physical keypad, linked load          | Hold and release then check LED                       | Ramp stops and supported indicator follows configured behavior         |
| Scenes, mixed members                 | Recall scene and inspect membership after migration   | Levels and switch states match and references survive                  |
| Existing installation, missing keypad | Review and cancel migration                           | Original settings, links, scenes and Programming remain intact         |
| Wireless I/O, isolated fixture        | Operate one port and observe contact and temperature  | Other port stays unchanged and unavailable readings remain explicit    |

## 2026-12-16 synthetic rehearsal

Two unbound test devices exercised the event callback path on OS 3.4.3. The
source scheduled upper press, upper release, upper press, upper release, lower
press, lower release and level change at 100 ms spacing. The observer used
relative controller ticks with diagnostic logging off and a 30-second automatic
stop.

| Observation                         | Trials | Delivered per trial | Timing                                                                    |
| ----------------------------------- | -----: | ------------------- | ------------------------------------------------------------------------- |
| Read results after capture          |      5 | 7 of 7 in order     | Four retained 100 ms intervals. One delivered several callbacks together. |
| Read driver status during the burst |      3 | 5 of 7              | Each distinct event arrived once with the same recorded tick.             |

Manual stop and timeout both completed. A separate three-event test verified
that further input after either stop left the recorded sequence unchanged. All
temporary instances were removed.

The experiment cannot separate source timer delays from callback delivery
delays. These results establish neither physical tap reliability nor a safe tap
threshold. Avoid concurrent reads during the supervised window. Compare with
independent native Programming evidence before relying on callback counts. No
physical gesture or device latency was measured.

## 2026-12-16 physical observation, run 1

A 30-second observation of the LDZ-102 light proxy ended by timeout with zero
callbacks for events 1 through 5. The load was off before and after. The planned
sequence was a lower single tap and a lower double tap with no level transition.
The installer missed this window. Exclude the run from gesture results. It does
not establish absence of paddle support.

The temporary instance was removed. Binding and Programming counts on the device
and proxy matched the baseline. A follow-up needs a positive control to
distinguish a silent subscription from an unchanged load.

## 2026-12-16 physical observation, run 2

The installer confirmed completion during the repeat window. The proxy observer
timed out normally with no callbacks from events 1 through 5. The level read
zero before and after. Individual tap times were not measured independently.
Only the light proxy was observed. This does not rule out physical driver events
or native Programming. Remove the ambiguity with a supervised on/off control
comparing both event sources and independent level feedback.

The temporary instance was removed and the device and proxy binding and
Programming counts matched baseline.

## 2026-12-16 dual-source rehearsal

Two independent observers each subscribed to a different isolated synthetic
source. Each recorded its own seven events in order, including repeated upper
presses, with no crossover. Manual stop and removal of all four instances were
verified. This setup allows a physical driver and its proxy to be compared
without guessing which owns the event. Elapsed times start independently for
each observer.

## 2026-12-16 physical observation, run 3

The installer confirmed a physical on/off cycle. Independent feedback rose from
zero to full and returned to zero. The physical driver delivered no callbacks.
The light proxy reported a level change, lower press, lower release and another
level change in that order. The press and release carried the same tick. The
first recorded callback was only 331 ticks after arming. An upper press before
registration cannot be excluded. Do not interpret callback spacing as physical
hold duration.

Both timed observations ended, both instances were removed and the original
bindings, Programming counts and off state were verified. Next, arm the proxy
before the first press and repeat an unchanged-load gesture with a level
transition as a control.

## 2026-12-16 physical observation, run 4

The LDZ-102 light proxy delivered six press/release pairs and four level
notifications. An upper single brought the load to full. Two further upper
presses arrived 306 ms apart at full output. A lower single turned the load off.
Two further lower presses arrived 361 ms apart at zero. The installer confirmed
the additional lower double tap. Level history showed one on/off cycle. No level
change was needed for either repeated pair. These are callback intervals from
one sample per paddle, not a classification threshold. The observer was removed
and baseline checks passed.

## 2026-12-16 physical observation, run 5

The installer attempted triple taps on both paddles and repeated the lower
sequence. The capture could not be retrieved. After reconnect, the event history
cursor had reset and the observer reported its initial status. This does not
establish the cause of the interruption or the number of taps received. Exclude
this run from gesture results.

The light reported off. The temporary instance was removed, the device and proxy
bindings and Programming counts matched baseline and the bridge server reported
a connected client. Pause production trials pending lab investigation. Rehearse
the capture limit with synthetic input before further use. The planned eight
presses with releases plus four level notifications could reach the 20-event
limit even without a repeat.

## 2026-12-16 capture limit rehearsal

The original observer stopped and removed its subscriptions inside the callback
that filled its 20-record buffer. A 14-event control with manual stop succeeded.
A 21-event synthetic sequence interrupted the controller connection. The service
refused connections briefly, then returned with a reset history cursor and fresh
driver status. This reproduced the interruption pattern independently of any
physical tap. It does not establish which cleanup call caused the interruption
or prove the cause of run 5.

The corrected observer stops appending at capacity. Only manual stop, timer
expiry or unload performs cleanup outside event delivery. A full trace is marked
incomplete. Local tests covered 14, 20, 21 and 28 events and rejected cleanup
during dispatch.

| Synthetic input        | End condition     | Result                             |
| ---------------------- | ----------------- | ---------------------------------- |
| 21 events              | Manual stop       | First 20 in order, limit indicated |
| 28 events              | 30-second timeout | First 20 in order, limit indicated |
| 7 events after timeout | Manual stop       | Seven in order, no duplicates      |

The session remained available throughout the corrected tests. Use only the
corrected observer for further qualification. Test each paddle separately with
one controlled transition and one triple tap. Do not repeat within the same
window. A full buffer or a missing control makes the result inconclusive.

## 2026-12-16 physical observation, run 6

The corrected observer timed out normally. One upper tap switched the LDZ-102 to
full brightness. The installer then triple-tapped the upper paddle. The proxy
delivered three further press/release pairs with inter-press intervals of 219
and 282 ms and no intervening level event. Independent feedback showed full
brightness. This demonstrates raw occurrences for one physical upper triple tap.
It does not establish native classified-event delivery or a universal timing
threshold.

The observer instance was removed and original bindings and Programming counts
verified. The load was left on for the separate lower-paddle test.

## 2026-12-16 physical observation, run 7

One lower tap turned the LDZ-102 off. A lower triple tap then produced three
further press/release pairs at zero with 327 and 390 ms between press callbacks.
Independent level feedback confirmed the transition to zero. No additional level
notification accompanied the triple tap. The observer timed out normally and was
removed. The original bindings and Programming counts matched baseline.

Both paddles have now delivered distinct raw events for single, double and
triple taps on this dimmer. A fixed window measured from the first tap would
need to accommodate the observed 717 ms span of this lower triple. Test the
interval between successive presses during classification. Hold behavior,
remote-only controls and destination Programming remain unverified.

## 2026-12-16 physical observation, run 8

One sustained upper press on the LDZ-102 produced separate press and release
callbacks 4,648 ms apart on the controller clock. This is the callback interval,
not an independently timed physical hold. The first level event preceded the
press callback. Independent level reports progressed through 6, 15, 30, 46, 70,
85 and 100 percent. The installer observed gradual brightening and a stop on
release. Because the final level was full, this sample cannot isolate a mid-ramp
stop from reaching the endpoint.

The observer timed out and was removed. Bindings and Programming counts matched
baseline. Test a shorter lower hold from full brightness to check for a distinct
release and a stable intermediate level.

## 2026-12-16 physical observation, run 9

Starting at full brightness, one sustained lower press on the LDZ-102 produced
distinct press and release callbacks 3,671 ms apart on the controller clock.
Reported levels fell through 97, 88, 67, 47, 28 and 17 percent. The last level
event arrived 59 ms after the release callback. The reported level stayed at 17
percent for the rest of the window and on readback after cleanup. This
demonstrates a mid-ramp stop in controller feedback. Callback spacing does not
measure physical hold duration or latency.

The observer timed out and was removed. Bindings and Programming counts matched
baseline. This model has now produced raw signals for single, double and triple
taps and sustained presses with releases on both paddles. Destination
Programming, remote-only control discrimination and other models remain
unverified.

## 2026-12-16 remote control, run 10

Two remote SET_LEVEL commands changed the LDZ-102 between distinct nonzero
levels and restored the starting level. Independent feedback confirmed both
targets. The same light proxy used for the physical trials delivered two level
callbacks and zero upper or lower press or release callbacks. Both level
callbacks provide a positive control for the observation window. This result
covers direct level commands only. Scene recall and remote power commands remain
untested.

The observer was stopped and removed. Final level, bindings and Programming
counts matched baseline.

## 2026-12-16 physical LED identification

On an LDZ-5S1 with LED attachment enabled, a temporary change to the upper
indicator's on color was visible at the wall and confirmed in device readback.
Readback after restoration matched all four starting colors. The switch reported
on before, during and after. This establishes a physical source capability. The
Extend path through both projects still needs qualification.

## LED control acceptance tasks

- [ ] Give installers independent top and bottom On and Off colors in Extend
  setup and Programming. Reuse the shared indicator behavior and vocabulary from
  Control4-HA. Offer current color, all indicators, brightness and behavior only
  where the source supports them.
- [ ] Keep LED attachment independent of button attachment, color edits and load
  control. Preserve the existing settings unless explicitly changed. Show how to
  enable visible feedback when attachment is known to be off.
- [ ] Verify each color through the destination driver, source readback,
  reopening setup and a physical check in the corresponding load state. Confirm
  the other colors, attachment, load and Programming remain unchanged by the
  color command. Check recovery after reconnect and restore the original
  settings.

## 2026-12-16 switch observation

With an LDZ-5S1 already on, an upper single followed by an upper double produced
three ordered event 1 and 2 pairs on the light proxy. Each release arrived at
the same tick as its press. Successive presses were separated by 3,074 and 368
ms. There was no event 5 and the switch reported on at both checks.

The installer confirmed that the saved on and off action groups belong to Top
Double Tap (5002) and Bottom Double Tap (5102) respectively. The native editor
also showed both double-tap selections and their matching actions. Two
identically named targets had distinct identities. Resolve each by identity and
flag missing bindings for review. Only events 1 through 5 were observed. Saved
Programming does not establish callback delivery. Test native double taps
alongside raw edges before choosing one publication path. Do not infer single or
triple IDs by arithmetic.

The observer timed out and was removed. All pre-existing event definitions
compared byte for byte equal before addition and before removal. Five empty
entries for the subscribed events appeared and remained visible after removal.
They contain no actions. Existing lamp actions and binding counts matched after
cleanup.

## 2026-12-16 native tap Programming

On an unbound LDZ-5S1, separate upper and lower triple-tap scripts saved through
the native editor appeared on the light proxy as 5003 and 5103. Upper and lower
double-tap scripts used 5002 and 5102. The light proxy reports each capability
independently. Retain declared events and restrict these supplementary mappings
to supported paddles. These are saved script identities. Physical delivery to a
subscriber remains unverified.

A separate review of two paired double-tap scripts found a stale outlet target.
One pair also referenced a wired target of the same name. The other lacked that
wired target. Verify active bindings before proposing repair, then compare
actions and order after transfer. A deleted target may still appear in saved
room metadata even when absent from every live menu.

## 2026-12-16 single-tap Programming and combined check

The native editor saved Top Single Tap as 5001 and Bottom Single Tap as 5101.
The saved actions targeted the new unbound switch but the event owner still
referenced the previous test device. Verify both identities after replacing a
device. Remove stale test actions before repeating the check.

A fresh test on the current LDZ-5S1 proxy saved and read back all six events
together. Each contained one enabled action targeting that same proxy.

| Paddle | Single | Double | Triple | Action |
| ------ | ------ | ------ | ------ | ------ |
| Top    | 5001   | 5002   | 5003   | On     |
| Bottom | 5101   | 5102   | 5103   | Off    |

The proxy reported double and triple capabilities per paddle without a separate
single-tap flag. The catalog treats either multi-tap capability as evidence of
single-tap support on that paddle. The temporary switch and test actions were
removed. This check establishes Programming identity and editing only. Verify
physical classified event delivery separately.

## 2026-12-16 combined callback rehearsal

An isolated source fired eleven distinct events in the order 1, 2, 5001, 5002,
5003, 3, 4, 5101, 5102, 5103, 5. A separate observer received all eleven in
order with manual stop and again with a 30-second timeout. After expiry another
sequence left the recorded result unchanged. Both test instances were removed.
This verifies a subscription path with explicitly declared synthetic events. It
does not establish delivery of capability-based classifications on physical
devices.

For a physical trial compare raw press and release pairs with classified
occurrences in the same window. Test one upper tap, then a separated upper
double tap. Count an upper single followed by one upper double as a match only
with corresponding raw input. A missing classified event in a valid trace is
evidence for this sample only. Do not publish a raw-derived tap and a native tap
for the same physical gesture.

## 2026-12-16 combined physical observation, run 1

An LDZ-5S1 light proxy reported three upper press/release pairs. Each pair
shared a callback tick. Relative to the first pair, the others arrived at 1,714
ms and 2,217 ms. The only classification was Top Triple Tap (5003) at 3,884 ms,
1,667 ms after the final pair. The requested sequence was a single followed by a
double. The callback trace does not establish elapsed finger contact time, the
cause of grouping or a universal interval. The switch reported on before and
after with no level callback.

This confirms native classified delivery for one upper triple on this model. A
short raw classifier can disagree with the native result. Do not enable both
publication paths. Test isolated singles and doubles in separate quiet windows
before choosing the default. Preserve the configurable timing option for raw
input.

After timeout and removal, all prior Programming definitions, devices, bindings
and variables matched the baseline. Four additional empty event entries remained
for the subscribed single and triple taps. The existing double-tap actions were
unchanged.

## 2026-12-16 combined physical observation, run 2

With a longer pause, the LDZ-5S1 light proxy delivered exactly one Top Single
Tap (5001) and one Top Double Tap (5002). The first pair preceded the single by
1,667 ms. The next pair arrived 6,310 ms after the first pair. Two pairs 470 ms
apart preceded the double, which arrived 1,680 ms after the last pair. There was
no extra single, triple or level event. The switch reported on before and after.
These are controller callback intervals, not physical response or transport
latency.

The observer timed out and was removed. Device IDs, bindings, variables and
Programming matched the pre-test backup. The upper paddle has now delivered all
three classified event IDs. An intentional upper triple and lower
classifications still need separate qualification. The sample double exceeds the
450 ms synthetic raw classifier example. Keep that interval configurable and
avoid applying it to native classifications.

## 2026-12-16 combined physical observation, run 3

The LDZ-5S1 lower paddle produced one pair, two pairs and three pairs. Each
group ended in exactly one matching classification, respectively Bottom Single
Tap (5101), Bottom Double Tap (5102) and Bottom Triple Tap (5103). No extra
single or double occurred. The double's presses were 372 ms apart. Triple gaps
were 332 and 452 ms. Classified callbacks followed the final pair by 1,668,
1,668 and 1,670 ms respectively. These are callback intervals on the same
controller clock.

There was no local level event and the switch remained on. Both programmed
targets reported off after starting on, consistent with the existing lower
double action and the installer's observation. Neither the local load state nor
the target state alone identifies a physical gesture. All six native tap IDs
have now been observed on this model. Intentional upper triple testing remains
separate from the first mixed sequence.

After removal, device identities, bindings, variables and Programming matched
the pre-test backup.

## 2026-12-16 combined physical observation, runs 4–6

The LDZ-102 light proxy delivered all eleven event types across two successful
windows. Each paddle produced six press/release pairs grouped as one, two and
three taps. Each group produced exactly one matching native classification. The
single changed the output on each paddle and generated one level callback.
Repeated taps at the endpoint needed no further level changes. An intervening
empty window had no input or control signal and is excluded.

| Paddle | Native IDs in order | Double gap (ms) | Triple gaps (ms) | Final release to classification for single, double, triple (ms) |
| ------ | ------------------- | --------------- | ---------------- | --------------------------------------------------------------- |
| Bottom | 5101, 5102, 5103    | 323             | 293, 390         | 1654, 1666, 1669                                                |
| Top    | 5001, 5002, 5003    | 366             | 303, 475         | 1718, 1725, 1671                                                |

These are same-clock callback intervals, one sample per gesture. They do not
measure wall response or transport latency. The final upper triple gap exceeds
the synthetic 450 ms example. Use native classifications for parity on this
tested model. Keep press, release and level feedback independent, and test
faster configurable raw counting separately without publishing both.

The original level was restored and confirmed. The observer was removed. Device
IDs, bindings, variables and all existing Programming matched baseline. Six
empty event entries remained for the newly subscribed tap IDs. Replay the
recorded sequences in the destination test before requesting additional physical
input.

## 2026-12-16 destination replay

The shared template's paddle example replayed the dimmer intervals from runs 4–6
against the Finite Labs v0.10.17 event library with a Lua shim. Both renders
with buttons enabled passed with and without indicators. Each produced 32
ordered occurrences across 11 event names, comprising 12 pushes, 12 releases,
six native taps and two level changes. The 475 ms gap in the upper triple
produced no intermediate single or double.

The example supplies the native counts explicitly. Group spacing, same-tick
edges and the placement of level changes are synthetic. This checks destination
event publication only. Live subscription, transport, reconnect behavior and
Programming execution across projects remain unverified.

## 2026-12-16 duplicate delivery and reconnect simulation

Delivering a classified tap twice to the original example produced an extra
Programming event. The updated example checks the shared endpoint subscription
and sequence before dispatch. It delivers each of the 32 original occurrences
twice, including level changes, then tests one new triple per paddle after
reconnect. Each button-enabled render fired exactly 34 events. The old callback,
input before a fresh snapshot and the snapshot's previous triple fired nothing.
All four render combinations passed the endpoint tests.

This exercise assumes ordered delivery and a snapshot carrying the latest
occurrence number. It uses a local shim. Verify those assumptions with a paired
source and destination before qualifying live recovery.

## 2026-12-16 encrypted transport rehearsal

Two temporary drivers exchanged a fixed request and reply across projects. An OS
3.3.0 client initiated the connection to an OS 3.4.3 listener. The listener
reported TLS 1.3 with TLS_AES_256_GCM_SHA384 and the expected client certificate
name. Its accepted message count increased by one. The client reported the
expected reply. The trial sent no device commands or inventory.

The listener used CreateTLSServer with peer verification and a required client
certificate. The client used a dynamic SSL connection with peer verification.
Both used disposable credentials under a test authority. Do not ship shared
keys. The trial supplied identities in advance and did not test provisioning.

On OS 3.4.3 an anonymous client failed the handshake. Director continued
retrying when the original client cleared its active flag on disconnection
without calling NetDisconnect. The revised client explicitly disconnected on
failure, success or an eight-second deadline. With the listener closed,
connection attempts stopped at the deadline in the observed log. A subsequent
request with the listener available received a reply.

This qualifies one direction and one synthetic exchange. Verify rejection of an
untrusted server and an unrelated client certificate, persistent per-peer
identity, revocation, resource use, reversed roles and OS 4.3.0 before selecting
a transport. Live button delivery and recovery remain separate tests.

## 2026-12-16 local certificate issuance and replacement

One controller running OS 3.4.3 exercised both roles in memory. The requester
used GenerateCSR_RSA with SHA-256 and a 2048-bit key, an API available on OS
3.3.0. The issuer verified the request signature, created a temporary authority
and signed two server certificates with distinct serial numbers for the same
public key. The driver checked each certificate against the requesting key and
rejected the issuer key as a match. Only public certificates left the driver.

The first signed chain failed independent validation. ASN.1 inspection showed
that the request's textual extension values had been copied literally into
certificate fields requiring encoded values. The passing trial omitted request
extensions. The issuer used the X.509 extension builder for CA constraints, key
usage, server authentication and the synthetic DNS name. A production issuer
must derive names and permissions from authorized pairing data.

Independent verification accepted the root signature, both chains, the server
purpose and expected hostname. A wrong hostname and client purpose failed. At a
simulated time ten minutes after issuance, the five-minute certificate failed as
expired and its thirty-minute replacement passed. Controller clocks were
unchanged.

This demonstrates local signing and reissuance only. It leaves authenticated
initial pairing, an actual remote request from OS 3.3.0, protected storage,
scheduled renewal, revocation and live TLS replacement to qualify. No default
connection mode changed as a result of this trial.

## 2026-12-16 automatic trust exchange

The requester on OS 3.3.0 returned an RSA signing request with no public or
private key return values. OS 3.4.3 returned all three. The DriverWorks API
release notes document this change in 3.3.1. The earlier local issuance test
therefore does not establish usable client key generation on OS 3.3.0.

A second trial placed the TLS listener on OS 3.4.3. The older controller
initiated pairing. The drivers transferred a temporary public trust anchor and a
digest of a one-time client token over a bounded setup connection. The test
compared full SHA-256 fingerprints through independent trusted sessions and
approved only a match. The client then used the received CA with peer
verification and sent the token over TLS. The listener accepted TLS 1.3 with
TLS_AES_256_GCM_SHA384, matched the token and replied. The client confirmed the
reply and removal of its temporary trust file. No certificate copying, client
certificate or project device commands were needed.

A separate local mismatch trial produced no TLS listener or successful reply.
Both temporary instances and packages were removed from each test project as
applicable. This demonstrates a single exchange. Installer confirmation,
negative trust checks, credential storage, renewal, reconnect and persistent
authorization still require qualification.

## 2026-12-16 managed identity persistence and renewal

Two temporary drivers on one OS 3.4.3 controller paired once using independent
fingerprint confirmation. Both requested encrypted storage through the pinned
persistence library. The listener saved its authority, server identity, expiry
and client token digest. The outbound driver saved its trust anchor and token
after the first confirmed reply. The drivers exchanged no project inventory or
device commands.

The listener and client were updated separately. The listener restored the
original identity and the client automatically authenticated without another
pairing confirmation. The reloaded listener scheduled one renewal for a minute
before the original two-minute certificate expired. It stopped listening,
generated a new server key and certificate and resumed listening under the same
authority. The recorded offline and online callbacks were two seconds apart in
this single sample. This trial interrupted the listener and did not test an
established session during renewal.

Independent verification checked both certificates against the same root, server
purpose and address during overlapping validity. Their public keys differed. A
second listener update restored the replacement identity.

After the original expired on the normal clock, independent verification
rejected it as expired and accepted the replacement. The second client update
then restored the same pairing and authenticated against the replacement. The
client confirmed removal of its temporary CA file after each exchange.

Forgetting the listener identity and updating the driver again left no saved
pairing. The client still had its original token and trust anchor. Its attempt
ended at the eight-second deadline with the temporary file removed. This checks
removal of the only identity on a listener. Selective revocation on a running
listener with other authorized peers remains untested.

This is one accelerated renewal after a driver reload. It does not qualify
recurring renewal, controller reboot, trust anchor rotation, failed renewal
rollback, cross-version persistence or event delivery during an interruption.

## 2026-12-16 pairing across OS versions and late listener recovery

An OS 3.3.0 client and OS 3.4.3 listener paired once. Each temporary driver
received an update with unchanged Lua code. The listener restored the saved
identity, renewed its server certificate on a timer and stopped at the end of
its bounded test window. The client restored its token and trust anchor after
its update. Its initial connection timed out in eight seconds because the
listener was already offline. The trial required an explicit retry.

After reopening the listener and requesting a retry, the client authenticated
without pairing again. At the successful exchange time, independent verification
rejected the original certificate as expired and accepted the replacement under
the same authority for the expected address and server purpose. Both drivers
reported removal of the test credentials. The client confirmed removal of its
temporary trust file. Both packages and instances were removed. The comparison
showed no device, binding or Programming changes. Two unrelated property fields
differed, including a masked value that could not be compared directly.

This establishes persistence across driver updates and recovery with a requested
retry. It leaves automatic cross-version retry and controller restart
unverified.

## 2026-12-16 late listener retry

Two temporary drivers on OS 3.4.3 paired once. After closing the listener, the
client attempted to restore the saved connection. The attempt timed out after
eight seconds. The adapter retired the connection, removed the temporary trust
file and scheduled a one-second retry through the shared retry module. The
listener returned during that interval. The scheduled attempt received a
confirmed reply without a second request to connect or another pairing. This
trial allowed at most three retries. Only one was needed.

The exercise used the v0.10.17 persistence and timer libraries unchanged. The
raw TLS trial uses DriverWorks socket APIs directly. The base WebSocket module
handles WebSocket framing and does not provide a TLS listener or a reconnect
policy for this exchange. The shared extension owns retry timing, while the
transport decides which failures are transient. Credentials and messages never
enter the scheduler. The OS 3.3.0 client did not run this revised module.

## 2026-12-16 encrypted paddle delivery on one controller

A synthetic source used Director events. The sender subscribed with the base
device event helpers and transmitted each callback twice through a paired TLS
connection. The receiver mapped the authenticated connection to a fresh stream,
checked the stream identity and sequence, and published the semantic key through
the shared paddle module and Finite Labs event library. An independent listener
counted Director callbacks using the destination's assigned IDs.

In the first run, 32 independently scheduled source events yielded 28 callbacks.
The source log showed the last three push and release pairs compressed into 19
ms after a scheduling gap. Director queued only one push and one release for
that burst. All 28 observed callbacks arrived exactly once. This run does not
establish reliable delivery of repeated edges in the same dispatch burst.

In a second run, each synthetic timer started after the preceding event.
Inter-pair intervals and classification delays followed the recorded dimmer
samples. Press duration, gaps between groups and placement of level changes were
synthetic. All 32 source callbacks, 32 publications and 32 independently
observed destination callbacks matched in order across 11 names. All 32 extra
deliveries were rejected. A separate reconnect rejected a frame from the prior
stream and delivered a fresh lower double tap exactly once.

This trial exercised event occurrence delivery only. It did not synchronize
light state or exercise an installed Programming action.

## 2026-12-16 encrypted physical double tap

A lower double tap on a physical dimmer produced two push and release pairs and
one classified double tap. The remote receiver issued all five events in order
over a paired connection. The independent listener recorded only one pair and
one double tap. The light remained off. This run used the trial sender's inline
mapping. The extracted source adapter has separate unit coverage.

A local control removed the network and bridge from the path and counted
callbacks in memory. Firing two identical push and release pairs followed by one
double tap yielded three callbacks with no gap (twice) or a requested 1 ms gap.
Requested gaps of 20, 100 and 300 ms each yielded all five. These samples show
repeated IDs can coalesce during local dispatch. They do not establish an exact
timing threshold or measure network latency.

An experimental 50 ms delay delivered 50 of 50 callbacks in ten synthetic
bursts. The selected design removes that delay. It immediately publishes each
accepted occurrence and relies on the source's native tap classification. Rapid
repeated raw callbacks can still coalesce in Director.

## 2026-12-16 direct publication over TLS

A synthetic source, the extracted Control4 adapter, a paired TLS connection and
the shared family publisher ran on one controller. The source emitted push and
release pairs, level events and native single, double and triple taps on both
paddles. Each frame was sent twice. The independent listener received all 32
expected callbacks in order across 11 event names, including each of the six
classified gestures exactly once. The receiver rejected all 32 duplicate frames.
This run used the chained timing fixture. It did not exercise physical relay
channels or establish cross-controller performance.

## 2026-12-16 wireless I/O binding qualification

The WCS10-R provides relay outputs 100 and 101 and magnetic contact output 202.
It declares no Programming events. The Generic Gas Fireplace consumer owns off
and on events. The generic Contact Switch owns open and closed events. The
destination provider sends native binding notifications only.

Two virtual Generic Gas Fireplace consumers and one virtual Contact Switch were
connected to an isolated synthetic provider. On each channel, two snapshots
updated verified state without an event. Two distinct open reports and one
closed report yielded events 1, 1 and 2. A duplicate sequence was rejected.
Other channels retained their state. With all three subscriptions active the
adapter received six correctly routed callbacks. After unsubscribe three further
transitions produced no callbacks. The later inventory and binding checks have
simulated coverage only.

This confirms local consumer behavior. Physical relay operation, unbound contact
sensing, temperature units and cross-project delivery remain unverified. Relay
feedback says nothing about the attached equipment's actual operation.

## 2026-12-16 encrypted binding feedback

Two separate temporary drivers on one controller exchanged feedback over a
paired TLS connection. Each side had two virtual Generic Gas Fireplace consumers
and a Contact Switch. The source checked the selected binding against the
current consumer and read the consumer's verification flag before using the
reported state. The receiver routed approved channel numbers to local bindings.
Only the bound consumers emitted Programming events.

An initial failure exposed a missing stream baseline. With no verified contact
value, the sender skipped the snapshot. The destination then discarded the first
live report because it lacked a starting sequence. A snapshot now carries the
sequence even when the value is unknown. This updates neither the native contact
nor the relay state.

A fresh run using the extracted shared and project modules produced 12 ordered
consumer callbacks for 12 live reports, including the first verified contact
event and a repeated relay event with unchanged output. All 12 retransmissions
and two frames from retired streams were rejected. Nine channel snapshots across
initial connection and two deliberate reconnects produced no callbacks. In each
outage both virtual relay states changed and the destination retained its prior
readings until reconnection. Fresh verified snapshots restored those states
without issuing output commands.

This demonstrates local encrypted feedback and explicit reconnects. The test
used temporary pairing and network wiring. Independent controllers, automatic
recovery after a network outage, physical loads and temperature units remain
separate qualification steps.

### Physical relay qualification sequence

1. Confirm both outputs have isolated test loads and record starting conditions,
   local Programming and the expected consumer on each binding. Do not proceed
   on an in-service load.
1. Establish a receive-only session. Compare each verified consumer reading with
   the corresponding destination and verify that startup fires no event. An
   unbound source must remain unsubscribed.
1. With the installer, exercise one isolated output at a time. Compare the
   independently observed output, local consumer state and event, encrypted
   channel and remote consumer callback. Stop on a mismatch or a change on the
   other port. Restore the starting condition after each test.
1. Disconnect the peer, change one isolated output locally, then reconnect.
   Verify silent state restoration, rejection of old frames and no relay
   commands. Verify the next live event once on the correct consumer.
1. Verify the magnetic contact with a supported bound contact driver. Record
   temperature units only with independent evidence. Keep an unknown reading
   unavailable. Restore the fixture and verify the project comparison.

## 2026-12-16 virtual lighting and gesture comparison

A virtual Light V2 source and mirror communicated over paired TLS on one
controller. Changing brightness to 37 percent updated the mirror. With the
listener stopped, the source moved to 61 percent while the mirror retained 37
percent. After the listener returned, the client retried automatically, restored
its pairing, subscribed again and the mirror reported 61 percent. No physical
light was used. The test covered feedback in one direction, using temporary
connection and retry wiring.

A separate test used the HA Light adapter's notification mapping on a virtual
Light V2 proxy. An independent event listener recorded these callback IDs.

| Paddle | Push | Release | Single | Double | Triple |
| ------ | ---- | ------- | ------ | ------ | ------ |
| Top    | 5002 | 5001    | 5001   | 5004   | 5005   |
| Bottom | 5007 | 5006    | 5006   | 5009   | 5010   |

The same callback pattern occurred with multi-click disabled, enabled after
update and enabled on a new device. A push followed by a single also yielded the
release callback. Light V2 and legacy lights use different event maps.

On a virtual light, 24 saved logging actions covered five generic button events,
eight native paddle events and eleven explicit Extend events. All 24 were read
back. Each native input ran the action in the table. Single taps ran the release
action on both paddles. None of the five generic actions ran. See
[HA Light issue 113](https://github.com/skialpine/Control4-HA/issues/113) for
the scope of the reproduction.

Each explicit Extend event ran its own action once. Repeating the same delivery
produced no additional action. A separate driver reload preserved all eleven
saved Extend actions and the same duplicate rejection behavior.

Retain the eleven distinct Extend Programming events. A source review found that
HA Gesture Bridge 0.1.4 already supplies button identity, gesture type, count,
session, sequence, event identity and time. The shared example feeds synthetic
messages through HA's own contract parser and verifies the six top and bottom
tap outcomes without replay.

An independent source review confirmed that the explicit path keeps the paddles
distinct and does not also send a native button notification. Native Composer
checks remain for competing proxy choices, keyboard access, saved actions on
each paddle and behavior after reopening the project.

## 2026-12-16 Finite Labs v0.10.18 compatibility

The extension rendered all eight module combinations over the
[v0.10.18 base](https://github.com/finitelabs/control4-driver-template/tree/e893703902d9e391c56c2071540a2498f3a26dde).
The render checks verified that the base files kept their original hashes. The
full combination passed the HA gesture example and the C4 light link, paddle and
wireless I/O adapter tests with simulated input. These checks used no physical
loads. The upstream Light example was unchanged from v0.10.17. This run
qualifies the working extension template against the tagged base. The C4 project
has no released extension pin yet.

## 2026-12-16 Shared light subscriptions

The base event helper stores one callback per source and event ID. A second
direct registration would replace the first. Use one shared catalog with one key
per local channel. Use `Link.discover(profiles)` to create local watches.
Resolve incoming requests by approved key only. Each link receives its own
baseline and counts live events independently.

Simulated subscriptions verified that a second peer can join without replaying a
previous tap. Closing the first session denied resubscription and left the
second receiving feedback and classified events. Closing the last session
stopped delivery. Tests also rejected unknown, unapproved and imported channels.
These tests supplied the origin and permissions locally. Live inventory
discovery, authentication and persistent revocation still need to be connected
and tested together.

All eight extension renders passed against Finite Labs v0.10.18. A separate full
render produced trial sender, mirror and virtual light packages with separate
base and extension answers. The package checks used the working extension source
and temporary driver fixtures. This does not establish a released extension pin
or a deployed link.

## 2026-12-16 Light discovery, authorization and recovery

The [DriverWorks API](https://snap-one.github.io/docs-driverworks-api/)
documents the protocol owner returned for a proxy by `GetDevices`. A light and
its imported mirror may use the same proxy file. Match the local protocol file
and proxy type against a trusted profile, and include the owner and proxy IDs in
the channel key. A name match grants nothing. Reject ambiguous owners. Use
legacy paddle IDs only on the legacy proxy.

Two trials used a virtual source and mirror on one controller over verified TLS
with independent fingerprint comparison. The driver fixtures supplied the
pairing, permission storage and a profile for the virtual source. Neither trial
used a physical load.

- The first trial denied a request before approval and excluded the imported
  mirror even when its key was requested. The approved mirror caught up to 37
  percent and followed a change to 61 percent. After access was withdrawn,
  changing the source to 18 percent left the mirror at 61 percent. A manual
  subscription was still needed after restoring access in this trial.
- In the second trial the destination responded automatically to an offer
  matching the saved channel. It caught up to 28 percent on approval. The source
  and destination reloaded independently. After each reload the destination
  subscribed again and received a new baseline. The next changes reached 47 and
  69 percent respectively.
- With the grant withdrawn, the authenticated source offered no channels.
  Changes to 14 percent and then 31 percent across another source reload left
  the mirror at its last known 69 percent. Reapproval restored 31 percent
  without another selection. Both ends reported credential removal.

These trials verified source-to-mirror feedback. They do not qualify reverse
commands, two independent projects, physical source profiles or release pairing.
The same-name replacement check ran with simulated data.

## Virtual control and Programming

Two paired drivers ran on one controller with isolated virtual sources. A denied
change originally left the mirror showing the requested 77 percent. Returning
the source reading to the requester restored 36 percent on both. A fractional
reading during a fade also prevented a stop. After rounding nonzero positions to
at least one percent and reporting them as positions, downward and upward fades
stopped at 44 and 60 percent respectively. Both endpoints held those readings
past the original deadlines. A request for 93 percent while disconnected did not
replay. Both resumed at the source's new 23 percent.

A binary switch without a brightness variable followed on and off commands in
both directions. Two mixed scenes paired the mirrored switch with a local
reference dimmer. Both reached active status with the switch off and dimmer at
48 percent, then on and at 72 percent.

For gesture delivery, a fixture supplied classified legacy events on its own
protocol device, separate from the virtual switch proxy. Each of the 11
destination events had one saved marker action. A sequence of 35 pushes,
releases, classified taps and a level event produced 35 markers in exact order.
A state change, two disconnected taps and a stale frame after reconnect produced
none. Two new identical double taps produced two markers. After a mirror reload
all 11 scripts remained and each ran once. Across these runs the receiver
accepted 48 live occurrences and rejected 48 injected duplicates plus the stale
frame.

These checks exercise transport and saved Programming. Physical recognition,
direct legacy proxy subscription across projects and production hardware still
need separate verification.

## Source connector coexistence

Install C4 Extend Connector separately. Keep the original Zigbee light driver,
its Programming and its bindings in place. The connector serves the project’s
events over an outbound connection to a newer peer. It opens no listening port.
This preview grants no control and starts with no pairing or selection. Once a
light is explicitly shared, the connector observes the existing light proxy.
Keep destination actions isolated while a legacy route remains active to avoid
running the same automation twice.

A rehearsal confirmed unpaired startup, pairing without grants, rejection of an
unknown selection and return to the unpaired state after revocation. A separate
installation beside a legacy server left its reported client count unchanged.
The new connector remained unpaired with no bindings or child devices. The
project comparison showed the new item and a property on an unrelated driver
that also varied between consecutive unchanged backups. No existing Programming
or bindings changed. Simultaneous active event delivery through both routes
remains unverified.

## Paired light preview

A source connector on OS 3.3.0 and an Extend Light on OS 3.4.3 paired after
independent comparison of the two fingerprints. Only the selected existing
LDZ-102 proxy was granted. The source confirmed sharing and the receiver
accepted the initial brightness report. Both proxies reported off at zero
percent. The destination exposed all eleven Programming events. The legacy
server retained its connected client. The source project retained its existing
drivers, bindings and Programming.

This run confirms the subscription and initial state. It did not operate the
load or exercise a physical gesture through this installed pair. The preview
hosts one light per listener and grants observation only. The native editor can
display controls even when the source denies writes.

### Physical paddle delivery to saved Programming

A separate marker action on each of the eleven destination events recorded the
following results for an LDZ-102 over the installed connection.

- With the light off, lower single, double and triple taps each ran the matching
  action once without a level change. The double tap produced one recorded
  push/release pair instead of two. Five pairs were recorded in total.
- One upper attempt produced no markers. Its source could not be confirmed.
- On the repeat, upper single, double and triple taps each ran the matching
  action once, with one, two and three push/release pairs respectively. A final
  lower single tap ran once. Two level changes were recorded, and both projects
  ended at zero percent.

All eleven event types ran saved actions. The classified gestures arrived
without relying on a count of raw edges. The missing lower pair remains
unattributed because only the destination actions were counted.

## Connector, setup and light feedback

The original package lacked an explicit proxy or combo declaration and Composer
warned that its definition was malformed. A fresh combo package with its own
identity replaced it. The installer confirmed that the warning cleared on the
receiving project. The original Zigbee device stayed in place.

In the subsequent trial the source connected on OS 3.3.0. Direct room lookup was
unavailable there. Discovery supplied the original room and device to both the
destination properties and Quick Setup. The existing pairing and eleven
programmed event entries survived the update. The installed source used
discovery. The newer conditional room lookup has synthetic coverage.

With logging off at level 3, diagnostics enabled, and C4:GetTickCount on the
receiving controller, the first run gave the following results. Each
distribution includes every sample in that run.

| Measurement                              | Samples |    Min | Median |    p95 |    Max |
| ---------------------------------------- | ------: | -----: | -----: | -----: | -----: |
| Local light dispatch                     |       9 |   0 ms |   0 ms |   1 ms |   1 ms |
| Immediate command to matching brightness |       7 | 179 ms | 451 ms | 562 ms | 562 ms |
| Local publication of level events        |      14 |   0 ms |   1 ms |   1 ms |   1 ms |

Six level changes and the final Off matched on both projects. The two ramps
reached their targets before a mid-ramp stop could be established. There was no
readback sample. The run did not measure physical response, gesture latency or
comparative performance against Home Assistant. Level events used the gesture
counter during this run. Subsequent code separates them. The synthetic replay
verified identical frame order with diagnostics on and off. A virtual dimmer
test verified one recovery read after a stop with no final feedback. Diagnostics
were restored to Off.

The rendered pairing screen showed the original and destination distinctly at
both tested widths. Review found that the selected source could change during
approval. Recheck confirmed the pending light and its permission stay locked,
the complete comparison code fits, and initial focus stays at the top. A native
installer check of pairing and focus remains outstanding.

### Follow-up with longer ramps

With the same clock and logging settings, the upward stop finished at 7% on both
projects after the original briefly reported 13%. The destination requested one
fresh read, which returned in 1 ms. The sample count is one and cannot establish
typical network latency. The downward test ended at zero on both projects and
did not establish a mid-ramp stop. The longer run recorded five local dispatches
(median and p95 0 ms at tick resolution) and six local level publications
(median 0 ms, p95 1 ms). There were no gesture samples. Both projects finished
off and capture was disabled.

### Project light catalog

A synthetic 300-light catalog used 18,090 bytes of JSON on first load and 139
bytes on an unchanged refresh. These are payload sizes, excluding framing and
encryption. They are not latency measurements. Mixed revisions and out-of-order
pages did not replace the current snapshot.

| Task                                                                            | Result                                                                   |
| ------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| Find same-name devices by original room and type                                | Demonstrated with two read-only lights on a controller                   |
| Choose a destination, add a switch and a dimmer, and inspect the original names | Demonstrated with the light package registered                           |
| Hide assigned lights and inspect them with Show all devices                     | Demonstrated before and after reloading the catalog host                 |
| Add the same original twice                                                     | Rejected on the controller and while pending in simulation               |
| Refresh after a failed save and keep edits                                      | Demonstrated by keyboard at 355 and 740 pixels wide in the rendered page |
| Retain a previous single-light pairing and Programming                          | Demonstrated with the earlier source version and eleven scripts          |
| Verify native scrolling, focus and switch editor                                | Awaiting installer observation                                           |
| Add when the light package is absent or unregistered                            | Absent verified below. Unregistered still needs a controller check       |

A subsequent authenticated two-project check matched every eligible original
against an independent inventory. Only the existing destination retained
control. The connector reported the light-hosted pairing, and all eleven
Programming scripts remained in place. No original was operated or added. Seven
consecutive unchanged setup refreshes returned the same revision. Elapsed wall
time from sending each setup request to receiving the complete reply was 215–222
ms, median 220 ms and nearest-rank p95 222 ms. Timing used the requesting
client's millisecond clock with driver diagnostics off and without enabling
verbose logging. This includes the setup request overhead. It does not isolate
network time or measure light response.

### Shared Quick Setup task inventory

Before replacing the single-light dropdown, the following tasks define the
review for both the previous page and the shared picker.

| Starting point     | Action and expected result                                                                                                                                         |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Unpaired connector | Choose a role, enter the peer and compare codes before approval.                                                                                                   |
| Paired connector   | Search by source room or name. Choose a destination and edit its name. Browsing makes no changes.                                                                  |
| Existing mapping   | Show all devices, check original, destination and permission. A second addition is unavailable.                                                                    |
| Interrupted add    | Refresh, check completed destinations and retain outstanding edits.                                                                                                |
| HA Coordinator     | Filter types, select multiple devices, fill empty rooms, review, edit and confirm. Keep migration separate.                                                        |
| Installed light    | Inspect original names and status in Properties. Use native level controls and Navigator subject to permission. Programming and diagnostic Actions stay available. |

### Shared picker results

The packaged pages were rendered at 355 and 690 pixels wide with 430 pixels of
height. Independent review confirmed that both pages show the local room heading
and the action footer. An existing mapping now groups its room and name. Partial
results distinguish a failed addition from unattempted ones.

| Task                                               | Result                                                                                                                               |
| -------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| Filter and edit same-name devices                  | Demonstrated with keyboard selection, type change, search and refresh                                                                |
| Fill empty rooms and correct identical local names | Demonstrated with two original rooms and one destination room                                                                        |
| Inspect a mapping without selecting it             | Demonstrated in the browser and verified by reading the installed catalog                                                            |
| Review, return to edit and confirm                 | Demonstrated with simulated replies. No write preceded confirmation.                                                                 |
| Retry a partial addition                           | Demonstrated with a simulated failure. Only the unfinished device was submitted again.                                               |
| Preserve existing installations                    | Verified active pairing, unchanged sole control grant and eleven scripts after connector update                                      |
| HA Coordinator                                     | Rendered type selection and room suggestion. Automated setup and migration checks passed.                                            |
| Pairing and native surfaces                        | No pairing, proxy, Programming or Navigator changes requested. Native scrolling, focus and landing page verification remain pending. |

### Relay provider tasks

An installer selects one original module, checks the destination and adds a
provider. In Connections they bind separate consumers to Relay 1, Relay 2 and
Magnetic Contact. Each bound consumer owns its Programming and native controls.
Properties identify the source module. A restored state updates the
corresponding consumer silently. Reopening setup, adding a binding and
reconnecting must never send an output command.

### Relay provider results

The isolated catalog added one module. A second request for that module was
refused. Properties showed the source room and name. Connection names, classes
and numbers matched the original on readback, with no Programming events on the
provider. Two Generic Gas Fireplace consumers and one Contact Switch reported
verified initial values. The first relay closed, the second closed, the first
opened and the second toggled open. Only the addressed consumer changed in each
step. The contact was unchanged. Both relay consumers retained their last action
times through a provider reload. After the contact check the temporary contact
consumer was removed.

In this virtual test CLOSE operated the native consumer. ON did not. Use OPEN,
CLOSE and TOGGLE only for the supported relay consumers. Reject writes to the
contact, unverified states and changed bindings. Physical relay discovery and
operation remain disabled. Neither temperature variable has verified units. A
virtual relay state is not evidence of physical operation.

### 2026-12-16 simulated device latency

Two controllers ran the project link with an in-memory source, real destination
drivers and virtual consumers. All timings below come from Latency Diagnostics
with C4:GetTickCount, Log Mode Off and level 3. Units are milliseconds. A zero
falls within one clock tick. Percentiles use the most recent 64 samples at most.
Maxima cover the full run.

| Mixed run                             |  Samples | Median | p95 | Max |
| ------------------------------------- | -------: | -----: | --: | --: |
| Dimmer dispatch                       |       20 |      1 |   1 |   2 |
| Dimmer to matching feedback           |       20 |     14 |  21 | 192 |
| Switch dispatch                       |       20 |      1 |   1 |   2 |
| Switch to matching feedback           |       20 |     13 |  19 |  61 |
| Paddle forwarding at source           |      200 |      0 |   0 |   1 |
| Paddle publication per destination    | 100 each |      0 |   1 |   1 |
| Level forwarding at source            |       20 |      0 |   1 |   1 |
| Level publication per destination     |  10 each |      0 |   1 |   1 |
| Relay dispatch across both ports      |       40 |      1 |   1 |   1 |
| Relay and contact feedback processing |       60 |      3 |   4 |   6 |
| Catalog transfer                      |       11 |      2 |   2 |   2 |

Each light published ten sets of both paddles' push, release, single, double and
triple events. Only the immediate light feedback intervals span a command
through its matching return. Catalog transfer times a request through
collection. All other rows measure local processing. No physical load, radio
delay or end-to-end gesture time was measured.

| Separate runs                |  Samples | Median | p95 | Max |
| ---------------------------- | -------: | -----: | --: | --: |
| Relay 1 feedback processing  |       40 |      2 |   3 |   4 |
| Relay 2 feedback processing  |       20 |      2 |   3 |   3 |
| Contact feedback processing  |       20 |      3 |   4 |   5 |
| Repeated catalog refresh     |       20 |      2 |   3 | 412 |
| Back-to-back dimmer feedback | 38 of 40 |     12 |  17 |  18 |
| Back-to-back switch feedback | 38 of 40 |     13 |  19 |  20 |
| Paced dimmer feedback        | 20 of 20 |     12 |  18 | 373 |
| Paced switch feedback        | 20 of 20 |     13 |  17 | 360 |

Each light dispatch replaces the previous timing target. The fast run ended with
both lights off, but four dispatches lacked individual feedback samples. The
reports alone cannot determine whether those states arrived. With a 550 ms pause
and individual state checks all 40 changes matched. The switch recorded one
fresh read in each run (90 ms and 26 ms). A simulated ramp and stop reached the
fixed midpoint on later inspection after an early check missed it. Only the
return to off produced a matching feedback sample (15 ms). No ramp completion
time is inferred.

Across three test link reconnects, dimmer subscription confirmation took 66 ms
median and 69 ms p95, and switch confirmation took 26 ms median and 28 ms p95.
Catalog transfer took 3 ms median and 4 ms p95. Processing nine restored binary
values took 1 ms median and 2 ms p95. All three consumers reported verified
inactive states and there were no relay dispatches during recovery. These
intervals begin after link establishment and exclude authentication.

### 2026-12-16 repeat without periodic project reads

Repeated the simulated tests with the same packages, clock, logging and Latency
Diagnostics settings. Each light feedback distribution fits within the 64-sample
window. Values are milliseconds. All 280 immediate light commands in the four
runs below returned matching feedback.

| Run                     | Samples per light | Dimmer median / p95 / max | Switch median / p95 / max |
| ----------------------- | ----------------: | ------------------------: | ------------------------: |
| Mixed devices           |                20 |              11 / 15 / 16 |              13 / 19 / 21 |
| Back-to-back            |                40 |              12 / 16 / 18 |              13 / 18 / 19 |
| Paced with state checks |                20 |              13 / 19 / 20 |              13 / 20 / 27 |
| Extended run            |                60 |              12 / 19 / 23 |              13 / 17 / 20 |

The extended run alternated levels and switched one virtual output for 71
seconds with 1.1 seconds between sets. Neither controller logged a project
upload during the command sequence. The next requested project read occurred at
report collection. The switch recorded 30 fresh reads (median 3, p95 4, max 5).
The earlier spikes did not recur. These runs cannot establish which controller
or operation caused the original delays.

| Local processing unless indicated     |  Samples | Median | p95 | Max |
| ------------------------------------- | -------: | -----: | --: | --: |
| Paddle publication per light          | 100 each |      0 |   1 |   1 |
| Level publication per light           |  10 each |      0 |   1 |   1 |
| Relay 1 feedback                      |       40 |      2 |   3 |   5 |
| Relay 2 feedback                      |       20 |      3 |   5 |   5 |
| Contact feedback                      |       20 |      3 |   4 |   4 |
| Repeated catalog transfer, round trip |       20 |      2 |   3 |   4 |

Paddle percentiles cover the latest 64 events per light. All 200 paddle events
and 20 level events were published. All 20 contact changes matched. The
simulated ramp held its fixed midpoint after stop. Only the return to off
yielded a matching feedback time (16 ms). Across three reconnects, subscription
confirmation took 66 / 69 / 69 for the dimmer and 26 / 29 / 29 for the switch
(median / p95 / max). No output commands ran during recovery.

### Project access and recovery checks

After the change to project-wide lighting access, the authenticated catalog
reported control for every eligible original. The existing mapping and its
eleven Programming scripts remained intact. This supersedes the earlier
single-grant result. Catalog inspection did not exercise the outputs.

The two-project simulation in `test/c4/test_project.lua` restarts the source and
destination adapters separately. A switch changed locally during each outage.
Both reconnects delivered the latest level and source names, rejected the old
session's event and command, and published the next double tap once. A failed
add callback left the original assignment intact and a retry succeeded.

The later first-use trial below verified an absent package. Restarting actual
projects and adding with a package present but unregistered remain open. The
simulator treats every package in the store as available to add.

### Reviewed source repair

Quick Setup offers replacement for an imported device after a complete catalog
confirms the saved source is missing. Review the local device and room, previous
source and replacement before confirming. A conflict requires a refresh and a
new review.

The shared picker test and independent review covered discovery, changing the
proposed room and name, cancelling with the keyboard, a conflict and a
successful retry at 355 and 690 pixels wide. The draft survived, focus returned
to Cancel after a conflict and the assigned source disappeared from available
choices. The HA picker passed the same scenarios.

An independent review repeated the flow with v0.0.1 at both widths. Room search
and device type filtering located the light. Both edits survived the conflict
and refresh. Cancellation sent no write. Keyboard focus stayed above the footer
and moved to the confirmation after replacement.

The simulated switch rejected a changed or occupied source. A failed save left
the old assignment intact. Retry retained the local device, and the child
fixture checked reload and rejected old feedback. A controller update preserved
all 17 existing Programming entries. This checks the update only. Live
reassignment with Programming, a missing keypad and replacement of the original
light hosting the pairing remain unverified. The repair flow covers imported
devices only.

### Native Quick Setup list

Installer screenshots confirmed the connected landing page in Composer. The
default list showed all 18 unassigned lights and switches and omitted the one
mapped light. Destination rooms appeared for the 12 matching rows. The other six
showed a dash because the local project lacked a matching room. The review
footer stayed visible through the final row and remained disabled with no
selection. These observations cover browsing and scrolling. The screenshots do
not exercise saving, keyboard focus or source repair.

### Bundled client drivers and binary presentation

An installer can deploy C4 Extend Connector alone. The build embeds Light,
Switch, Relay and Contact/Relay Extender. A lighting switch uses the same Light
V2 package as a dimmer. An Experience Button uses the Switch package and the
same source identity. The declared type is fixed after addition. The paired
project does not export these imported devices.

On a controller, a separately named fixture started without the child package.
Preparing the unused package and adding the first dimmer succeeded. A duplicate
request was refused. When the simulated original disappeared, reviewed
replacement kept the local ID and resumed feedback. Later Connector-only updates
upgraded the dimmer, lighting switch, Experience Button and virtual relay in
place. Names, IDs and mappings survived. A saved Top Double Tap action on the
Experience Button still switched on the simulated lighting switch after the
update. Selecting the Experience Button twice changed confirmed state from off
to on and back. Attempting to add the same original as a lighting switch failed.

The native controller reported Light V2 for both lighting devices and UI Button
for the other switch. Only the dimmer reported raw brightness and ramp target
variables. Native app layout and menu visibility still need observation. The
fixture used no physical output. After removal of the test script, devices and
packages, the original Programming matched. A separate Connector-only update
matched all four package hashes and retained the existing paired inventory.

The packaged page at 355 and 690 pixels defaulted to Lighting switch. Keyboard
selection of Experience Button remained visible above the footer. The name, type
and room survived review, editing and simulated failure followed by retry. An
independent review checked labels, icons, reachability and focus. A delayed add
receipt was simulated. It blocked a second add and resolved to the original
receipt. A driver restart during an unanswered add remains a separate check.

### Legacy keypad input

The standard driver definitions declare the following physical positions. Each
pair lists the press event followed by the release event.

| Model  | Buttons | Event pairs                     | Button links |
| ------ | ------: | ------------------------------- | ------------ |
| KPZ-11 |       2 | 1/2, 5/6                        | 200, 202     |
| KPZ-31 |       3 | 1/2, 3/4, 5/6                   | 200–202      |
| KPZ-61 |       6 | 1/2, 3/4, 5/6, 7/8, 9/10, 11/12 | 200–205      |

Unbound examples confirmed the definitions. KPZ-31 also declares events 7–12 for
buttons outside its physical layout. The adapter ignores them. Simulated input
on all eleven positions produced 55 Programming events across the project link
in memory. Each position delivered one single, double and triple tap, one hold
start and one release. The receiver rejected all 55 repeated frames. Timing
inputs were synthetic.

Saved KPZ-11 Programming confirms ten events across the two buttons. The static
definition omits the six tap choices.

| Button | Press | Release | Single Tap | Double Tap | Triple Tap |
| ------ | ----: | ------: | ---------: | ---------: | ---------: |
| 1      |     1 |       2 |       5001 |       5002 |       5003 |
| 2      |     5 |       6 |       5201 |       5202 |       5203 |

The adapter uses native taps for this model. With both edges and simulated tap
callbacks, the event link delivered each tap once. Edges still support hold and
release. Physical delivery of all six was later
[confirmed on a linked keypad](#physical-kpz-11-taps-on-2026-12-22).

A physical KPZ-11 with both existing links in place reported top press and
release as 1 and 2 in the same clock tick. Bottom press and release arrived as 5
and 6, 85 ms apart. These are callback times, not physical press durations.
Replaying the offsets through the project link produced one single tap for each
corresponding button. The existing links and scripts were unchanged. Director
retained four empty event entries.

The same linked KPZ-11 delivered both edges for every press in one double tap,
one triple tap and one hold per button. The longest gap from release to the next
press was 348 ms on the top triple and 361 ms on the bottom triple. Replaying
the bottom sequence at 350 ms split the gesture. The timing fallback uses a 400
ms window and a 600 ms hold threshold. Replay produced one event per tap
sequence and a hold start and release for each hold. Triples fire on the third
release. Singles and doubles wait for the window after the last release. These
are recorded source callbacks and simulated client results.

Automatic discovery remains disabled pending physical checks of the other
models, link and LED operation and qualification of the packaged client.

### Contact/Relay Extender preview

An isolated source with the standard CXZ-RCR1-B definition exposed four relay
outputs and four contact inputs. A local pairing fixture discovered the unbound
source without granting control. Quick Setup staged the embedded client from an
absent package, added one device, reported its original room and name and
rejected a second add. Both destination instances exposed 100–103 as Relay Port
1–4 and 200–203 as Contact Sensor 1–4. An existing two-output module retained
its three ports. Removing the temporary instances left Programming unchanged.

Simulated consumers verified startup state and independent transitions for each
port. The read-only catalog rejected output commands. Source feedback currently
requires one supported consumer per observed port (generic gas fireplace for
relay feedback or generic contact switch for input feedback). An unbound module
waits for feedback.

Both module layouts were distinguishable together in the packaged picker and
review at 355 and 690 pixels. Native presentation, consumer Programming, repair
with bindings, hardware feedback and latency still need qualification.

A Connector-only upgrade also updated the installed light and two-output relay
in place. The light resumed feedback. Existing Programming matched the
pre-upgrade snapshot and the original extender remained unbound.

## Standalone build and light Programming

The pinned templates in [Building Extend](build.md) were rendered separately.
The base libraries and extension modules matched the generated files. On
2026-12-18 the standalone project with Extend Template v0.0.1 passed
`make check`, `make test`, `make build` and `make verify` in an isolated
project. The connector contained byte-identical copies of the Light, Switch,
Relay and Contact/Relay Extender packages. The build produced five manuals.

The light conformance suite passed 110 checks with a simulated dimmer. The link
test delivered ten paddle events and one level change to distinct Programming
IDs and rejected all eleven replays. The package keeps button events enabled and
disables native multi-click. The shared publisher declares the custom events
independently.

Native verification remains open. After updating a light with existing
Programming, reopen each saved script and trigger its event once. Check that all
eleven entries are available, the scripts still run once, dimmer defaults and
ramp settings persist after editing, and Navigator reflects brightness.

## Migration inventory review on 2026-12-18

The [backup preview](build.md) found an unbound outlet in two double-tap
scripts. Each script retained three actions in the original order. A wired light
with the same name in the same room appeared as a candidate. No target changed
and the backup hash was unchanged. A separate check found a missing target
inside a nested block. Synthetic fixtures verify that the preview preserves the
action path and disabled state.

This checks saved data only. Live binding validation, installer choices,
transfer, readback and rollback remain open.

## Synthetic transfer and rollback on 2026-12-18

The rehearsal transferred a two-button keypad and a dimmer to distinct
replacement IDs in a disposable project. Independent backup readback matched the
dimmer limit, button binding, scene membership and level, and both double-tap
scripts. The original items stayed present during the check.

Five separate trials omitted the replacement keypad, changed the scene level,
changed a binding port, lost a light setting or changed a command. Each failed
comparison identified the affected category or missing device. The fixture
restored the original project after each failure and reopened it. The inventory
matched and both enabled double-tap routes again targeted the original light
with their original on and off commands.

This verifies synthetic data recovery only. Installer confirmation, live
transfer, rollback on a controller and physical button operation remain open.

## Connector rehearsal on 2026-12-18

The packaged Connector ran both roles with simulated certificate issuance,
storage, sockets and timers. A mismatched approval, an incorrect token and an
expired request left the catalog unavailable. Cancelling cleared the pending
request on each side. Approval on the destination alone did not suffice. After
both approvals the authenticated exchange delivered the catalog. A late Cancel
could not break that link. Reload and reconnect recovered the catalog, and
forgetting both identities prevented automatic reconnect.

Independent keyboard review of the packaged page at 355 × 430 and 690 × 430
covered starting either role, comparing the full code, cancelling, retrying,
expiry and approval. Both actions stayed visible. Cancel returned focus to
Refresh, retained the address and unlocked role selection. Native focus, TLS,
protected files and real expiry still need controller verification.

## Timing rehearsal on 2026-12-18

Latency Diagnostics used the LuaJIT process CPU clock in milliseconds through
the simulated tick counter. Logging was off at Info. Each row summarizes 64
samples. These are local costs with immediate simulated responses. They exclude
radio, disk, network and TLS delays.

| Operation                       | Median |   p95 | Maximum |
| ------------------------------- | -----: | ----: | ------: |
| Unpaired startup after Lua load |  0.004 | 0.007 |   0.095 |
| Prepare absent package          |  0.008 | 0.012 |   0.024 |
| Refresh inventory               |  0.005 | 0.011 |   0.030 |
| Transfer unchanged inventory    |  0.032 | 0.036 |   0.042 |
| Match rooms and assignments     |  0.002 | 0.003 |   0.004 |
| Add to receipt                  |  0.006 | 0.009 |   0.015 |
| Confirm subscription            |  0.007 | 0.018 |   0.048 |
| Dispatch light command          |  0.003 | 0.006 |   0.014 |
| Confirm light feedback          |  0.009 | 0.020 |   0.036 |
| Forward level                   |  0.012 | 0.031 |   0.061 |
| Publish level                   |  0.009 | 0.020 |   0.045 |
| Forward gesture                 |  0.011 | 0.029 |   0.071 |
| Publish gesture                 |  0.008 | 0.027 |   0.045 |

Preparation covered four packages equally. Five inventory rows included three
eligible originals and two available additions. Add ended at the receipt, before
persistence. Forwarding included publication. All 64 paired traces matched with
diagnostics on and off.

A separate virtual clock measured intentional gesture waits. For each group the
median, p95 and maximum agreed. Native taps injected at final release added 0 ms
(96 events). Raw singles and doubles waited 400 ms (64 events), triples added 0
ms (32 events) and holds fired at 600 ms (64 events). These measure
classification rules only. Physical response, scene and LED timing and full
outage recovery remain open.

## Link review on 2026-12-18

The packaged simulation exchanged only the project name, OS, protocol, Connector
ID and driver version after authentication. A fixture with a dealer field and an
escaped project name displayed the decoded name without sending dealer data.
Disconnect cleared the session details. The server address comes from the local
pairing. The client count is the single active connection, independent of the
number of imported devices.

An independent keyboard review covered both roles at 355 × 430 and 690 × 430
with a current peer, an older peer and a disconnected link. All twelve cases
showed the expected status and next action. Advanced exposed connection and
version details when available. Closing it restored space for selection and
review. Verify native focus, project root names on each OS and actual TLS state
before installation signoff.

## Staged pilot and rollback

1. Start with disposable projects and simulated originals. Check the candidate
   package hashes, keep the previous packages and verify that both project
   backups reopen. Record the existing driver versions, mappings, settings,
   bindings, scene members, Programming and initial outputs privately. Confirm a
   recovery window with the installer. A package update can restart Director.
1. Rehearse pairing and cancellation. Check the other controller's address
   before choosing Pair. Verify both names, encryption and one connected client.
   Check that browsing creates nothing, add one virtual dimmer, then confirm
   duplicate prevention and fresh state after restarting each side separately.
   Stop if a command or tap replays, a mapping changes or the original no longer
   works locally.
1. Obtain separate approval before any installed project change. Pairing grants
   access to all supported original lights even if only one destination is
   added. Agree on that scope and the exact packages, operations, window and
   rollback first. Keep legacy drivers, original bindings and Programming in
   place. Exclude heaters and physical relay loads. Check the catalog before
   selecting one ordinary light for the supervised procedure above.
1. Stop on unexpected behavior. Prevent new commands and keep local controls
   available. For a pending request cancel on both projects. For an established
   pilot, isolate the pilot link and restore the verified pre-pilot packages and
   project backups in the approved recovery window. Coordinate both sides,
   account for changes since backup and avoid restoring over unrelated edits.
   Confirm the pilot link cannot reconnect before ending isolation.
1. Reopen both projects. Compare the private baseline including existing child
   versions and identifiers. Verify local control and existing Programming with
   the installer, restore the approved starting output and disable diagnostics.
   Keep the pilot isolated if verification fails. Record differences and obtain
   approval before another attempt.

## Managed trust rehearsal on 2026-12-18

A second run used the packaged issuer with local RSA signing requests and the
packaged pairing logic. The listener certificate and key completed an in-memory
TLS 1.2 exchange using the authority delivered through pairing. The initial and
replacement certificates both accepted the expected address and authority,
rejected an unrelated authority and a different address, and failed verification
past expiry. Renewal changed the server key and advanced the serial while
retaining the authority. Two accelerated timer cycles restored the catalog and
preserved the original peer and token digest. The second replacement verified at
the simulated date.

A separate strict X.509 check rejected the missing authority key identifier on
the leaf and subject key identifier on the root. Ordinary peer verification
passed. The controller interface exposes peer verification. The local strict
check does not establish how every controller version handles the chain. No
controller verification settings changed. Check both supported versions before
rollout. Socket callbacks, persistence and time were simulated. Native key
protection, expiration of an active session, failed rotation and resource use
remain unqualified.

## Strict certificate verification on 2026-12-18

The strict check above reproduced both missing identifiers before the fix. The
issuer now hashes the authority public key using
[RFC 7093 method 4](https://www.rfc-editor.org/rfc/rfc7093#section-2) and places
the same identifier on the root and its server certificates. The binding has no
issuer context when building an extension from text, so the issuer supplies the
encoded identifier directly.

With LuaJIT, the Lua OpenSSL module and OpenSSL 3 installed, run
`python3 -m unittest discover -s test -p test_identity.py`. This optional test
generates real keys in memory. It checks the server purpose, address and strict
chain before and after renewal and rejects a different address. Both
certificates passed with the same new root and different server keys.

A separate upgrade rehearsal renewed a certificate under an older authority.
Ordinary verification passed. Strict verification still rejected the original
root because it has no subject key identifier. Renewal deliberately preserves
the trusted root. Replacing it requires a coordinated trust change. The
controller versions of the Lua binding still require native verification.

## Rejected renewal on 2026-12-18

A simulated listener refused the replacement certificate. Before the fix the
saved identity changed despite that failure. The Connector now saves the new
identity only after the listener starts. In the repeated test the prior
certificate reopened the encrypted listener, the client authenticated again and
the catalog returned. The renewal warning remained in Driver Status after
reconnection. At expiry another rejection left the listener closed, removed the
catalog and retained the saved mapping identity. The pairing port stayed closed
throughout. Verify live renewal and reconnection separately.

## Development pairing replacement on 2026-12-18

Both roles ignored stored credentials from before the certificate correction.
Startup opened neither listener. An unversioned request received no response and
an unversioned certificate did not start code comparison. Explicit pairing
replaced the credentials in their existing encrypted slots. The simulation
checked the original project identity and saved destination mapping after
pairing, restart and two renewals. Native device and Programming checks remain
open.

## Staged migration preview on 2026-12-18

A synthetic backup contained both originals and their proposed replacements. The
preview showed the selected settings and projected both ends of a button link,
the scene member, event owners and ordered action targets. The backup remained
byte-for-byte unchanged. The projected references matched an independent
readback after the simulated move.

The first trial with two Light V2 parent links treated the destination parent as
a conflicting assignment. The corrected preview retained both parent links and
moved the button link. Removing a parent link failed readback. Missing devices,
unbound outlet actions and occupied destinations prevented a proposal. The
backup tool cannot confirm live compatibility or perform a cutover.

## Optional certificate rehearsal on 2026-12-18

The certificate suite used generated keys in a temporary directory. Run
`python3 -m unittest discover -s test -p test_identity.py` with the LuaJIT
OpenSSL binding and OpenSSL 3 available. Check for skipped tests.

The shared loader accepted pasted PEM and a driver file, then restored the
working files from simulated encrypted storage after deletion. Real in-memory
TLS 1.2 sessions transferred a test message with verified server trust and again
with a required client identity. An unrelated server authority, an unrelated
client and an absent required client all failed the handshake. These sessions
used local TLS contexts. Controller trust stores and file protection still need
direct verification.

| Installer task                                        | Result                                                                                                                                                                |
| ----------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Keep automatic pairing                                | Simulated pairing and renewal passed without custom entries.                                                                                                          |
| Replace server credentials                            | Simulated mismatched key and wrong destination address rejected. A refused listener restored the prior listener.                                                      |
| Require client credentials                            | Simulated both roles, including reload, restored files, protected key field handling and retained project identity.                                                   |
| Check the result                                      | Independent review found the apply prompt persisted after success. The corrected status directs the installer to Driver Status and Quick Setup after apply or reload. |
| Remove a client key or return to managed certificates | Switching the original project to server verification cleared the client files. The destination returned to its managed identity on explicit selection.               |
| Expire a local identity                               | Simulated expiry stopped both roles. The expired client could not resume.                                                                                             |

The binding's date conversion initially interpreted UTC as local time and
rejected a valid certificate. Direct ASN.1 time differences passed the suite in
UTC and two time zones with opposite offsets. Verify native field visibility,
masking, focus, certificate dates, working file isolation, remote revocation,
interrupted updates and live Programming separately before deployment.

## Replacement and revocation on 2026-12-18

The original certificate checks accepted a valid server certificate and matching
key on the client. The corrected check verifies the certificate chain and
intended TLS role first. A wrong-role certificate, alone or with its key, left
the working client connected. The reverse substitution left the listener
unchanged. A valid replacement survived listener reload.

| Installer task                              | Result                                                                                                                                                                              |
| ------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Identify the pairing before revoking access | The packaged page showed an online peer name or offline address at 355 and 690 pixels wide.                                                                                         |
| Cancel without changing the pairing         | Keep pairing had initial focus. Escape closed the confirmation without a command.                                                                                                   |
| Revoke locally and restart                  | Both roles rejected stale confirmations. A matching request cleared stored credentials and working files. Neither resumed after simulated restart. A saved device mapping remained. |
| Keep existing setup available               | The packaged page checks covered automatic pairing, cancellation, device selection, review, add, repair and retry.                                                                  |

The simulation does not establish physical isolation, native focus or retention
of live Programming. Check these on authorized systems separately.

## Verified certificate replacement on 2026-12-18

The first trial showed that opening a listener saved an unverified replacement.
Both roles now keep their existing settings until the peer responds. The
destination checks the paired credential and original project identity. The
original waits for the destination's project details for the current session
before offering inventory. Each side saves independently. Losing the last
response can leave one side updated. Check Certificate Status on both projects.

Two separate processes loaded the packaged Connector with simulated controller
callbacks. In-memory TLS 1.2 with required client authentication carried the
authorization, session confirmation, origin, project details, browse and catalog
messages. The test checked the candidate material passed to both connection
APIs, both saved modes and the destination catalog. This verifies local TLS and
driver message order. The controller network stack was not involved.

| Installer task          | Result                                                                                                                                                                                                         |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Apply a replacement     | Wrong origin and stale session responses did not save credentials. An authenticated replacement survived reload.                                                                                               |
| Recover after rejection | The original kept the prior key, removed trial files and stayed offline. A pending startup timer initially retried the old profile. The corrected client cancels that timer independently of listener renewal. |
| Retry saved settings    | Reconnect with saved certificates restored the prior listener after timeout and the saved client key during a trial. Reload discarded unconfirmed edits.                                                       |
| Review progress         | Independent review prompted explicit retry guidance. Native field visibility, masking, focus and controller timing still need verification.                                                                    |

Keep the connection offline on a failed peer check until the installer retries.
The recovery action cannot reverse settings already verified and saved.

## Interrupted Quick Setup on 2026-12-18

The simulated destination created a child and lost the add receipt across a
Connector restart. Retrying previously requested a second device. The revised
Connector excluded earlier devices with identical names and offered the new
unassigned child for explicit confirmation. It refused an ambiguous match,
changed name and stale retry. Confirming the unique match restored the event
stream without another add. A separate test delivered the original receipt after
timeout while the Connector was still running.

For each embedded package the simulation prepared a missing store copy, replaced
an outdated unused copy and simulated Director refusing to load a present file.
The refusal returned no device. The next attempt succeeded after the simulated
refusal was removed. Actual registration and interrupted setup still require a
controller check.

The packaged page at 355 and 690 pixels wide offered separate actions to finish
setup or create a device. Escape returned focus to Back to edit without
preparing any packages. In a two-device review the first message omitted which
original needed correction. The revised message showed the original, saved room,
name and type at both widths. Neither device was added. Native Composer focus,
scrolling and recovery remain unverified.

## Packaged keypad preview on 2026-12-18

The destination preview registered seven Programming events per button. The
two-, three- and six-button fixtures registered 14, 21 and 42 events. Each
fixture delivered Button 2 Press, Release and Double Tap in order, discarded a
duplicate double tap and ignored a stale triple tap after disconnect. The last
source room and name remained visible offline.

Extend Template v0.0.3 supplies individual Press and Release events alongside
classified gestures. The source-to-destination replay requires 14 transitions
per button for a single, double, triple and hold sequence. Only classified
gestures produced proxy actions.

The preview uses a six-slot layout and requests equal button heights. The
simulation verifies outgoing notifications only. Native layout, link behavior,
physical LED feedback and additional tap IDs still require observation.
Discovery remains disabled.

## Native keypad tap IDs on 2026-12-21

Unbound KPZ-31 and KPZ-61 examples on OS 3.4.3 supplied saved Programming IDs.
Comments saved in the native editor were read back from each keypad with their
event IDs. No script ran and no button was pressed.

| Button | Press | Release | Single Tap | Double Tap | Triple Tap |
| ------ | ----: | ------: | ---------: | ---------: | ---------: |
| 1      |     1 |       2 |       5001 |       5002 |       5003 |
| 2      |     3 |       4 |       5101 |       5102 |       5103 |
| 3      |     5 |       6 |       5201 |       5202 |       5203 |
| 4      |     7 |       8 |       5301 |       5302 |       5303 |
| 5      |     9 |      10 |       5401 |       5402 |       5403 |
| 6      |    11 |      12 |       5501 |       5502 |       5503 |

The KPZ-31 uses the first three rows and the KPZ-61 uses all six. Every press
and triple tap was saved in the editor on both models, as were release, single
and double tap on the first KPZ-31 button.

The other events were derived from that sequence. Labelled comments were written
to the derived IDs through the automation interface. The installer then
confirmed in the native editor that every comment on both keypads appeared under
the matching button and event. No tap was unavailable.

Button links 200 through 202 on the KPZ-31 and 200 through 205 on the KPZ-61
match the same positions. The KPZ-31 also declares events 7 through 12. They
have no name or button link and are excluded.

IDs follow the physical position. Event 5203 is the second button on a KPZ-11
and the third on a KPZ-31. All three models now use native taps in the preview.
Simulated input delivered each tap once on every position, with native taps and
with the timing fallback. Physical delivery is confirmed on the KPZ-11 only and
discovery stays disabled.

### Extend Keypad on the lab controller

A lab-only fixture assigned sample KPZ-31 and KPZ-61 sources to two Extend
Keypads on OS 3.4.3.

The preview had declared its keypad connection with class `KEYPAD_PROXY`. The
native proxy uses `KEYPAD`, so Director left them unbound and the proxy had no
buttons. With the class corrected, newly added devices bound automatically and
showed three two-slot and six one-slot buttons. Updating the driver did not bind
devices added before the correction.

The first version also declared seven events per button. Composer then showed a
separate list of 42 events under the native keypad panel, where the tap choices
were disabled. The driver now declares click and multiple click support and no
events of its own, so the native panel is the only source. Hold and release
after hold were removed because the original keypads do not offer them.

The installer confirmed in Composer that the native tap choices are enabled and
the separate list is gone.

The native proxy numbers Programming events by slot, unlike the original
drivers: 5000 + 100 x slot, plus 0 for Release, 1 for Press, 2 for Single Tap, 3
for Double Tap and 4 for Triple Tap. The six-button keypad uses slots 0 through
5 and the three-button keypad uses 0, 2 and 4. Comments that the installer saved
under button 4 Double Tap (5303) and button 2 Single Tap (5202) confirmed two of
these. Programming saved under the derived IDs for button 4 Press and Release
also ran. The remaining IDs follow the formula.

Temporary counters under four events observed the resulting Programming. Press
and Release each ran once from KEYPAD_BUTTON_ACTION. Taps sent the same way ran
nothing. After the driver changed to CLICK_COUNT, the double tap on the
six-button keypad and the single tap on the three-button keypad each ran once.
Five other taps, on the same buttons and on neighboring ones, ran neither. Input
was simulated, so physical delivery remains unverified.

The counters and both original keypad examples were removed afterward.

The native proxy does not create button links, so the driver now adds one per
button. Names and IDs match the original definition, which three installed
KPZ-11 keypads on OS 3.3.0 confirmed: Button 1 Link (200) and Button 2 Link
(202), both `BUTTON_LINK` inputs. The larger models use 200 through 202 and 200
through 205. The driver sends a push on press, then a click, or a release once
the hold threshold passes. Losing the source during a press sends the release.

A temporary link joined button 4 to the toggle input of a virtual dimmer. A
short press toggled it once. A hold started its ramp and the release did not
toggle it. The link stayed connected and worked after a driver reload. The
virtual dimmer changes level at once, so stopping a ramp partway was not
observed. Physical input, a Director restart and LED feedback remain unverified.
The test devices and drivers were removed.

## Physical KPZ-11 taps on 2026-12-22

A listen-only observer subscribed to all ten events of a KPZ-11 on OS 3.3.0
while both buttons stayed linked to a dimmer. A lab rehearsal first delivered
all ten simulated events once each, in order.

| Gesture | Button 1                | Button 2                |
| ------- | ----------------------- | ----------------------- |
| Single  | One press pair, 5001    | One press pair, 5201    |
| Double  | Two press pairs, 5002   | Two press pairs, 5202   |
| Triple  | Three press pairs, 5003 | Three press pairs, 5203 |
| Hold    | One press pair, no tap  | One press pair, no tap  |

Every press was followed by its release. Each completed gesture produced exactly
one tap event, after the last release. The delay from that release was 1135 to
1142 ms across seven taps.

The button 1 double and triple taps needed a second run. In the first, the
pauses between gestures were 1117 and 1016 ms. The keypad treated the double,
the triple and the following hold as one sequence and sent no tap event. The
second run left longer pauses after both gestures. Holds lasted 1.8 to 2.6
seconds and the original keypad sent no separate hold event. These are observer
callback times, not physical press durations.

An earlier run recorded no keypad events because the dimmer was pressed instead.
The keypad LED variables still followed the light in that run.

The observer and its driver file were removed. Both button links were intact and
no scripts were added. Director retained ten empty event entries on the keypad.
Extend was not connected during these runs, so physical input through the
project link and the Extend Keypad remains unverified for native taps.

## Physical KPZ-11 through Extend on 2026-12-22

C4 Extend Connector shared a KPZ-11 on OS 3.3.0 with a second project on OS
3.4.3 over an automatically paired, encrypted connection. The source was updated
in place from version 20261216 without a Director restart. Quick Setup listed
three keypads and 19 lights together. Only one keypad was added. The original
stayed linked to its dimmer.

The Director event logs on both controllers were compared after two sets of
physical presses:

| Run    | Original events | Extend Keypad events | Order |
| ------ | --------------- | -------------------- | ----- |
| First  | 33              | 33                   | Same  |
| Second | 22              | 22                   | Same  |

All ten event types crossed: press, release, single, double and triple tap on
both buttons. Nothing was lost, repeated or added. Each event was logged 16 to
19 ms later on the destination. The two clocks were not compared, so this shows
steady delivery and does not measure latency.

The original sends no tap event after a slightly long press. Extend matched it.

| Single press duration        | Tap event |
| ---------------------------- | --------- |
| 147 to 235 ms, seven presses | Sent      |
| 320 to 647 ms, six presses   | None      |

Durations come from logged event times and include presses from the earlier
observer run. A tap was sent whether or not the light changed: one press with
the light already on sent it. The 320 and 339 ms presses dimmed the linked light
to 93 percent instead of turning it off, which is a hold.

Extend had waited 600 ms before treating a press as a hold. Its links would have
clicked where the original ramped. The threshold became 250 ms, between the
longest tap and the shortest hold observed. The link test below raised it. Only
links use this timing. The keypad fallback that derived taps from timing was
removed because all three models send tap events. The link test below followed.

The pairing was removed on both projects and the copied keypad was deleted. The
original's links and Programming were unchanged. The updated Connector remains
installed on the source. The KPZ-31 and KPZ-61, LED feedback and links after a
Director restart remain unverified.

### Button link rehearsal on the lab controller

A lab-only fixture replayed eleven presses with the durations above through a
paired, encrypted connection on one controller running OS 3.4.3. Both links of
the resulting Extend Keypad went to a virtual dimmer with a five second ramp.

| Press duration    | Link messages    | Dimmer                          |
| ----------------- | ---------------- | ------------------------------- |
| 172 to 235 ms, 7  | Push and click   | Turned on or off                |
| 320 to 1800 ms, 4 | Push and release | Ramped, then stopped at release |

Four runs classified all eleven presses correctly. The ramp and stop were
checked in the last run because the first dimmer fixtures did not fade. Ramps
began about 250 ms after the push. This confirms that stopping a ramp partway
works on a virtual dimmer. Input was simulated.

### Physical KPZ-11 button links through Extend

The owner then pressed the same KPZ-11 with its Extend Keypad linked to the
virtual dimmer. The original stayed linked to its own light. The Connector used
the 250 ms threshold.

| Press           | Original's tap event | Link message | Result    |
| --------------- | -------------------- | ------------ | --------- |
| Top, 55 ms      | Sent                 | Click        | Same      |
| Bottom, 255 ms  | Sent                 | Release      | Different |
| Bottom, 231 ms  | Sent                 | Click        | Same      |
| Top, 181 ms     | Sent                 | Click        | Same      |
| Bottom, 393 ms  | None                 | Release      | Same      |
| Top, 163 ms     | Sent                 | Click        | Same      |
| Bottom, 1623 ms | None                 | Release      | Same      |
| Top, 2933 ms    | None                 | Release      | Same      |
| Bottom, 193 ms  | Sent                 | Click        | Same      |

All 24 keypad events crossed in the same order. The 255 ms press turned the
original's light off and left the virtual dimmer on. The 1623 ms hold stopped
the original's light at 66 percent and the virtual dimmer at 73 percent. The two
dimmers have their own ramp rates.

The threshold is now 290 ms, between the 255 ms click and the 320 ms hold. The
original's exact limit in that range is unknown.

The owner then pressed the same keypad 35 times in two rounds with the 290 ms
threshold installed on both controllers. All 98 events crossed in the same
order, and every link message matched the original.

| Press duration | Presses | Original's tap event | Link message |
| -------------- | ------: | -------------------- | ------------ |
| 101 to 241 ms  |      28 | Sent                 | Click        |
| 351 to 1248 ms |       7 | None                 | Release      |

No press lasted between 241 and 351 ms, so these rounds do not separate the old
threshold from the new one. The earlier 255 ms press remains the only physical
evidence between 250 and 290 ms.

### Button links after a controller restart

A paired Extend Keypad with both buttons linked to the virtual dimmer was tested
through two full restarts of the lab controller, one per version. Pairing and
keypad events recovered without help both times.

| Version | Links after the restart | Replayed presses |
| ------- | ----------------------- | ---------------- |
| Before  | Present but unconnected | Not run          |
| Fixed   | Both still connected    | 11 of 11 correct |

The keypad had added its links in OnDriverLateInit. Director had dropped their
saved connections by then. It now adds them in OnDriverInit from the saved
source. The package check covers this order. Connections lost with an earlier
version must be made again. Other drivers declare their connections in
`driver.xml`. LED feedback and the larger keypads remain unverified.

The link code then moved into Extend Template v0.0.5. With that version, both
links stayed connected through a driver update and another full controller
restart. All 11 replayed presses were correct after each.

## Keypad button lights on 2026-12-22

### How the original keypad takes its lights

Checked on OS 3.4.3 with a two-button KPZ-11 that has no hardware. Composer
sends each setting to the keypad itself, and a driver can do the same without a
link:

| Setting            | Command                                        |
| ------------------ | ---------------------------------------------- |
| On and Off Color   | `SET_LED_ON`, `SET_LED_OFF` {COLOR, BUTTON_ID} |
| Follow Bound Color | `SET_FOLLOW_BOUND_COLOR` {FOLLOW, BUTTON_ID}   |

Only the button's own link switches the light on or off. Writing the variable
1000 plus the button number changes the state and color the driver reports, but
sends the keypad nothing. The Zigbee log of a physical keypad showed this. The
keypad's reported color is therefore no evidence of what its light shows.

The keypad's saved item state is the only place a driver can read these
settings. A read took 0.15 seconds on OS 3.3.0.

### Linked lights did not switch a keypad's button

The light library sent `MATCH_LED_STATE` as a NOTIFY. Two genuine drivers were
linked to a test source that sent each form:

| Keypad              | BUTTON_COLORS as NOTIFY | State as NOTIFY | State as COMMAND |
| ------------------- | ----------------------- | --------------- | ---------------- |
| KPZ-11              | Accepted                | Ignored         | Accepted         |
| Configurable Keypad | Accepted                | Ignored         | Accepted         |

The library now sends the state as a COMMAND.

### Button lights through Extend

Two Connectors on the lab controller shared the KPZ-11 with an Extend Keypad
over an encrypted connection. The copy's buttons linked to a virtual dimmer. The
original stayed linked to a separate test source. These results are the colors
the keypad's driver reported, from the version that wrote the variable. They
verify when Extend takes and returns a light, not what a light showed.

| Step                                        | Original's button light              |
| ------------------------------------------- | ------------------------------------ |
| Copy added, nothing linked                  | Unchanged                            |
| Linked, then dimmer on and off              | Followed it in the dimmer's colors   |
| Original's own link sent a state and colors | Stayed with the dimmer               |
| Follow Bound Color set to No                | Chosen colors, still followed on/off |
| Follow Bound Color set back to Yes          | Dimmer's colors                      |
| Link removed                                | Original settings returned           |
| Connection lost                             | Kept, then returned after about 31 s |
| Paired again                                | Followed the dimmer without help     |
| Both Connectors reloaded                    | Followed the dimmer without help     |
| Copy deleted                                | Original settings returned           |

A button that had never been lit showed its own off color after its return.

### Button lights on a physical keypad

An installed two-button KPZ-11 on OS 3.3.0 was shared with the lab controller on
OS 3.4.3. Both buttons of its copy linked to the virtual dimmer. The original
stayed wired to its own dimmer.

The first version set both colors, then wrote the variable. The driver reported
every color correctly, and an earlier edition of this record called that run
confirmed. A repeat with red and green showed that the buttons stayed on the off
color. The log had no on or off message to the keypad when the virtual dimmer
switched. Only the original's own dimmer sent them.

Extend now sends the color to show as both On Color and Off Color. The owner
repeated the test:

| Step                                        | Both buttons, as seen     |
| ------------------------------------------- | ------------------------- |
| Linked, dimmer on                           | Green                     |
| Dimmer off, on, off and on                  | Red, green, red and green |
| Top pressed, own dimmer on, virtual one off | Red                       |
| Bottom pressed, own dimmer off, virtual on  | Green                     |
| Links removed                               | Own lights as before      |

The log had both colors for each button after every change, within about a
second of the press. The original's own dimmer still sent its on and off
messages, which no longer changed what the buttons showed. The keypad's settings
and connections matched those recorded before the test. Its driver kept
reporting the last borrowed color as current after the return.

### Button lights through a controller restart

Both Connectors, the KPZ-11 without hardware, its copy and the virtual dimmer
ran on the lab controller. One button used chosen colors and the other followed
the dimmer. The dimmer was on when the controller restarted. The virtual dimmer
starts off. This run used the version that wrote the variable, so the lights are
those the driver reported.

| Step                            | Result                                       |
| ------------------------------- | -------------------------------------------- |
| First reading after the restart | Reconnected, both links kept, lights correct |
| Over three minutes later        | Unchanged, so the start's wait passed        |
| Dimmer on, off and on           | Both buttons followed                        |
| Links removed                   | Original settings returned                   |
| Linked again, source deleted    | Original settings returned                   |

Controller access was lost for about 90 seconds. A restart with a physical
keypad and the three- and six-button models remain unverified.

## Two-controller control and recovery on 2026-12-22

The source ran OS 3.3.0 and the destination OS 3.4.3. After automatic pairing,
Quick Setup listed 22 devices: every supported light and keypad in the source
project and nothing else. A pairing code that did not match was refused and the
request stayed open. One dimmer, one switch and one keypad were added. Only the
dimmer, an LDZ-102 with the owner's permission, was operated.

| Command on the copy            | Source and copy           |
| ------------------------------ | ------------------------- |
| On, 40 percent, off            | Matched within 0.6 second |
| Three-second ramp to 10        | Both at 10                |
| Ramp up stopped, before a fix  | 69 and 65, not corrected  |
| Ramp down stopped, before      | 34 and 40, not corrected  |
| Ramp up stopped, after the fix | 70 and 70                 |
| Ramp down stopped, after       | 43 and 43                 |

The source holds a stopped light at its last reported level and then reports
nothing. The light library took the earlier report as its answer and kept its
estimate. In the earlier run it was still wrong after 45 seconds. The copy now
asks for the level 250 ms after a stop.

### Messages sent together

After two of seven destination reloads one light stayed at "Waiting for
connector". The destination had sent three requests within 5 ms and the source
answered only the first. Groups of harmless level requests, 20 of each size,
gave the same result:

| Requests sent together | Answered before | Answered after |
| ---------------------- | --------------- | -------------- |
| 1                      | 20 of 20        | 20 of 20       |
| 2                      | 40 of 40        | 40 of 40       |
| 3                      | 20 of 60        | 60 of 60       |
| 5                      | 20 of 100       | 100 of 100     |

The controller delivers the first message alone and the rest as one chunk,
although the connection names a delimiter. The Connector discarded that chunk.
Both sides now split it with `extend.frames`. The source Connector needs this
version for the fix. In five later reloads of the destination, and one of the
source, every device returned.

### Change during an outage

The destination closed its listener for 12 seconds. Meanwhile the source light
was set to 35 percent and the copy was told 90. The link returned after 25
seconds. Both showed 35, and the source never received 90.

### Scenes across projects

Two Advanced Lighting scenes on the destination each held the dimmer's copy and
a virtual light there. Both used one-second fades.

| Step                             | Source and copy | Local light | Active scene |
| -------------------------------- | --------------- | ----------- | ------------ |
| First scene, 45 and 60 percent   | 45 in 0.7 s     | 60          | First        |
| Second scene, off and 25 percent | 0 in 1.2 s      | 25          | Second       |
| First scene again                | 45 in 0.7 s     | 60          | First        |
| Source light set to 70 locally   | 70              | Unchanged   | None         |
| Second scene again               | 0 in 2.3 s      | 25          | Second       |

Times end when both projects report the level.

### Physical switch

With the owner's permission an LDZ-5S1 was switched off and on. On, off and
toggle from its copy, and off and on at the source, each matched on both sides
within 0.7 second.

### Physical taps on two models

The owner tapped both paddles of the LDZ-5S1, whose load stays on and is not
tied to its paddles, and of the LDZ-102. Both controllers' event logs were
compared.

| Model   | Events at the source | Events on the copy | Order     | Median delay |
| ------- | -------------------- | ------------------ | --------- | ------------ |
| LDZ-5S1 | 40                   | 40                 | Identical | 8 ms         |
| LDZ-102 | 29                   | 29                 | Identical | 8 ms         |

- The LDZ-5S1 delivered one, two and three taps, hold and release on both
  paddles. The load did not change and the source's own Programming ran.
- The source reports a tap about 1.7 seconds after the last press. When another
  press came sooner, it reported no tap, and neither did the copy. This happened
  to most of the LDZ-102 sequences, so that model's double and triple taps rest
  on the earlier single-light record.
- One press arrived after 791 ms and its release after 119 ms. The source had
  written the press to the connection within 11 ms. The order was kept.

### Source controller restart

The owner restarted the source controller with seven copies connected. The
source Connector and all seven copies returned without help within about six
seconds of the controller answering again.

The source then reported every light off until its wireless lights rejoined,
about three minutes later. The one shared light that had been on, an LDZ-5S1,
followed that report:

| Time after the controller answered | Source     | Copy                           |
| ---------------------------------- | ---------- | ------------------------------ |
| Start                              | Off, false | Turned off and fired Light Off |
| About three minutes                | On         | Turned on and fired Light On   |

The real load was on when its light reported again, and every copy then matched.
No taps fired and no command was replayed.

The source's own light fired no off event, so Programming on the copy's Light
Off or Light On could run falsely after a source restart.

The source Connector now treats each light as unknown after a restart until the
light reports a change, or has stayed online for 30 seconds. A copy keeps its
last state meanwhile and doesn't send commands. The owner restarted the source
again with three copies connected, two of them on:

| Source controller                       | Time after the source driver started | Copies that were on |
| --------------------------------------- | ------------------------------------ | ------------------- |
| Reported every light off                | 0 s                                  | Stayed on           |
| The two lights that were on came online | 98 s                                 | Stayed on           |
| Those lights reported on                | 108 s                                | Stayed on           |

No copy fired Light Off or Light On. Each copy that was on fired one Level
Changes event when its light reported. The third light stayed off throughout,
and its copy then turned it on and off normally. A driver's own reads on OS
3.3.0 confirmed the offline and online status used here. A light that takes
longer than 30 seconds to report after coming online could still be shown wrong.

### Receiving controller restart

The owner restarted the receiving controller with a copied dimmer at 40% and a
copied switch on. The original dimmer was changed to 60% during the outage. The
copies returned with their last states. The dimmer moved to 60% within five
seconds, and the switch stayed on. Neither copy fired an on or off event, and
the source received no command.

An HA Light with the same restart wait was connected to the copied dimmer. It
reported Unknown, never off, and showed on at 60% about 25 seconds after the
controller answered. It doesn't accept control during that wait.

Other source lights changed only through the owner's own Programming. Physical
taps on an LDZ-101 remain unverified. The source project has that model only
outdoors, and it uses the same profile and events as the LDZ-102.

## Certificate changes on a controller on 2026-12-22

Both roles ran on one controller with OS 3.4.3, paired over its loopback
address. Certificates were generated for the test and deleted afterwards. OS
3.3.0 and 4.3.0 were not tested.

The first change from Automatic to Custom server failed on the original project
with valid certificates. Director's log showed it still using the previous
authority file, which the driver had removed. Director kept the options from the
connection's first use. Each certificate mode now has its own connection. The
certificate suite reproduces the failure without the fix.

| Check                                       | Result after the fix                                                |
| ------------------------------------------- | ------------------------------------------------------------------- |
| Automatic to Custom server to Mutual TLS    | Connected about two seconds after each second apply                 |
| Missing key, wrong address, role or issuer  | Refused before any change, and the link stayed up                   |
| Key that does not match its certificate     | Refused with that reason, and the link stayed up                    |
| Destination applied, original never applied | Timed out at three minutes, then the saved certificates reconnected |
| Mutual TLS on the destination only          | Offline, with no fallback to the earlier mode                       |
| No client certificate, wrong issuer or role | Refused under TLS 1.2 and 1.3                                       |
| New authority on the destination only       | Offline until Reconnect with saved certificates                     |
| New authority on both                       | Connected, and the old client was refused                           |
| Driver reinstall under Mutual TLS           | Same pairing and certificates                                       |
| Expiry on an active link                    | Each side disconnected within three seconds                         |
| Driver reinstall after expiry               | Stayed closed, then accepted replacements                           |
| Return to Automatic                         | Connected after both sides applied                                  |
| Disconnect on the destination               | Port closed, and a repeated request was refused                     |
| Pairing again at another address            | Connected                                                           |

An expired certificate was reported as having the wrong authority. The message
now says that it has expired or is not valid yet.

A separate test driver did not find the certificate files at the relative paths
it tried, and Director refused it the parent folders. This does not rule out
other paths.

With Director logging at Debug, the controller's log contained the private keys
pasted into Properties. Director writes that line before the driver receives the
value, so the driver cannot prevent it. The instructions now recommend a file
path. That route was not repeated in this run.

A controller restart with custom certificates, and mapped devices and
Programming through a mode change were not tested here. Continuous integration
skips the certificate suite because it lacks the Lua OpenSSL module. The suite
passed locally with the module installed.

## Custom certificates on OS 3.3.0 on 2026-12-22

The original project ran OS 3.3.0 and the destination OS 3.4.3, each on its own
controller. Automatic pairing worked and Quick Setup listed 22 devices. The
first change to a custom certificate failed on the original with valid files.
Drivers get OpenSSL in OS 3.4.1, so the certificate check could not run.

The Connector now reads certificates itself. It reports dates, authority,
purpose, address and a key that does not match. It does not check signatures.
The TLS connection does, and OS 3.4.1 and later also check them before applying.
The reader agreed with OpenSSL on 38 combinations of RSA and elliptic curve
certificates.

| Check on the original, OS 3.3.0                 | Result                                    |
| ----------------------------------------------- | ----------------------------------------- |
| Expired, other authority, wrong purpose or key  | Refused with that reason, link stayed up  |
| Automatic, Custom server, Mutual TLS, Automatic | Connected about three seconds after each  |
| Client from an authority the destination lacks  | Offline until the saved settings returned |
| New authority on both                           | Connected                                 |
| Driver reinstall under Mutual TLS               | Same mode, connected                      |
| Expiry on an active link                        | Disconnected within four seconds          |

A copied dimmer, a copied switch and a line of Programming remained and the
copies reconnected after each mode change. No source light was operated.

A private key entered as a file path was accepted on the destination and did not
appear in its log. Keys pasted there did. The original's log had none of the
test keys at its own logging level.

A pure Lua signature check was measured and not used. On OS 3.3.0 it took 130 ms
for RSA and 1.3 seconds for P-256, during which other drivers could wait.

An OS before 3.4.1 cannot issue the automatic certificates, so it can share
devices but not add them from another project. That comes from the code and was
not tested. OS 4.3.0 was not tested.

### Receiving controller restart with custom certificates on 2026-12-23

The owner restarted the destination under Mutual TLS with one copied dimmer. The
original stayed on. Both returned to Connected by themselves, without entering
the certificates again. The copy received events again 68 seconds after the
outage began, and its line of Programming remained. Until then the original
reported the link as offline.

After the restart, an expired set was refused on the destination while the link
stayed up. Returning both to Automatic reconnected in about three seconds. The
light was off throughout and was not operated.

### Original controller restart with custom certificates on 2026-12-23

The owner then restarted the original, on OS 3.3.0, in the same setup. Both
Connectors returned to Connected by themselves about 110 seconds after the
outage began. The copy received events again at 246 seconds. It waits until its
light has rejoined the original and stayed online for 30 seconds. Its line of
Programming remained.

After the restart, an expired set was refused on the original while the link
stayed up, and returning to Automatic worked. The light was off throughout and
was not operated. Certificates that expire or are revoked while a controller is
off were not tested.

### Three- and six-button keypads listed on 2026-12-23

On a lab controller running OS 3.4.3, Quick Setup listed sample KPZ-11, KPZ-31
and KPZ-61 devices. Copies of the KPZ-31 and KPZ-61 were created with three and
six buttons, with links 200 to 202 and 200 to 205. Both reported that they were
receiving events. The samples and their copies were then removed.

The samples were project devices without hardware, so no button was pressed.
Control4's definitions for the three models name the same built-in keypad driver
and version. The event order and button lights of the KPZ-31 and KPZ-61 rest on
those definitions and on simulated events, not on real presses.

### Outlet dimmer on 2026-12-23

With the owner's permission, one load of a physical LDZ-5D1 on OS 3.3.0 was
copied to a lab controller on OS 3.4.3. Quick Setup listed every dimmable outlet
load in the original project, each as its own light, and nothing else new.

On, off, a level of 35% and a three-second fade to 90% from the copy reached the
original. On, off and a level of 60% on the original reached the copy. A stop
four seconds into a ten-second fade held both at 42%. The other load on the same
outlet module did not change. The load began and ended off.

After a controller restart the copy is meant to wait for the outlet module to
come online. That was tested in simulation only.

### Physical KPZ-61 on 2026-12-23

A physical KPZ-61 on OS 3.3.0, without Programming or button links, was copied
to a lab controller on OS 3.4.3. Quick Setup listed it without a driver update.
Its buttons are numbered down the left column, then down the right.

The owner pressed all six buttons, with single, double and triple taps and a
hold on each. Both controllers logged every event. The copy matched each press,
its release and each tap the original reported:

| Tap    | Reported by the original on |
| ------ | --------------------------- |
| Single | Buttons 1, 2 and 5          |
| Double | Button 2                    |
| Triple | Button 1                    |

The original reported no tap for the other sequences, which followed each other
closely. In one triple tap it logged two presses and four releases. The copy
sent each release that followed a press and left out the other two.

Most events reached the copy about 12 ms after the original. The first ones
arrived up to 1.4 seconds late, in order, while Director on the lab controller
paused. Its log shows such pauses every 30 minutes, also before this copy
existed.

The copy then set all six button lights to different colors at once. The owner
saw all six. After the links were removed, the original's saved colors and
Follow Bound Color settings were back, and the owner saw its own color on every
button. No house light was linked or operated.

A lost release was not seen. Its handling was tested in simulation only.

### Replacing legacy devices on 2026-12-23

Stand-ins for the legacy link driver, four lights and one keypad, were replaced
on a lab controller running OS 3.4.3. It was paired with a controller on OS
3.3.0 that supplied real originals. The stand-ins had the legacy driver's file
names, properties and links, but none of its code.

| Check                                        | Result                                            |
| -------------------------------------------- | ------------------------------------------------- |
| Names, rooms, scenes and light button links  | Moved, with the original levels and fades         |
| Connector restart during a move              | Continued and finished                            |
| Refused scene change                         | Undone in every scene, and could be repeated      |
| Stop before a scene's settings were written  | Refused at first. Finished after the v0.0.13 fix  |
| Removal while Programming used an old device | Refused, with the remaining work listed           |
| Removal from the page in Composer            | Removed all five and kept the replacements in use |
| Original without a legacy copy               | Added from the normal device list                 |

A second light in one of the scenes was not changed. No light was operated. The
real legacy driver and an installation in use were not part of this rehearsal.
See
[Replacing legacy devices in an installation](#replacing-legacy-devices-in-an-installation-on-2026-12-24).

### Replacing legacy devices after a code review on 2026-12-23

A review of the code found cases that the first rehearsal had missed. They were
fixed, and new stand-ins were replaced on the same pair of controllers:

| Check                                                      | Result                                                    |
| ---------------------------------------------------------- | --------------------------------------------------------- |
| One light started, then another in the same scene replaced | Both finished with their own levels and fades             |
| One scene with two actions for the light                   | Left on the list. The light's other scenes moved          |
| One script that acts on two old lights                     | Each light was done once its line used the new one        |
| Two keypad buttons with the same script                    | Removal refused until both scripts were copied            |
| A scene edited after the replacement                       | Listed at once, when the light was added and when removed |
| An original already added in another room                  | Refused, then finished after that device was moved        |
| The new device deleted after the replacement               | The old light could be replaced again under its own name  |

The scene check first used Director's project data, which was still out of date
several minutes after an edit. It now asks the scene agent. No light was
operated. Other fixes from the review, such as an interrupted connection, an add
that Director never confirmed and an existing Experience Button, have only
simulated tests.

### Switching relays on 2026-12-24

A lab controller on OS 3.4.3 switched both relays of a real WCS10-R in a project
on OS 3.3.0. Each relay drove an electric heater through its own Generic Gas
Fireplace device. The owner confirmed that both heaters came on and went off.
Times run from the command on the copy until the original reported its new
state.

| Action              | Relay 1            | Relay 2            |
| ------------------- | ------------------ | ------------------ |
| Close from the copy | 0.7 seconds        | 0.4 seconds        |
| Open from the copy  | 0.4 seconds        | 0.4 seconds        |
| Original and copy   | Matched throughout | Matched throughout |

The original project keeps its own shut-off timer for these heaters. Afterwards
the copy and its consumers were removed and the two Connectors were unpaired.
Both relays stayed open.

A code review afterwards found that a relay changing without an event could
leave the copy showing the wrong state. After that fix, both heaters were
switched again from new copies on the same controllers. Both relays closed in
0.6 seconds or less and opened in 0.4 seconds or less, and each copy matched its
original at every check. The owner saw both heaters come on. The fix itself has
only simulated tests, because no relay changed without an event.

Not tested: losing the connection while a relay is closed, a module that
restarts, the internal contact on real hardware, temperature, and the physical
outputs of a CXZ-RCR1-B. The Connector sends no regular check over the link, so
a network failure can go unnoticed until the connection closes.

### Replacing legacy devices in an installation on 2026-12-24

With the owner's authorization, the legacy lights of an installation in use were
replaced from Quick Setup. The originals are on OS 3.3.0 and the copies on OS
4.3.0. The two Connectors paired automatically, without certificates from the
installer. The owner drove the setup in Composer.

| Devices                              | Count | Added by               |
| ------------------------------------ | ----- | ---------------------- |
| Lights                               | 26    | Replace legacy devices |
| Lights                               | 1     | Normal device list     |
| Keypads: three KPZ-11 and one KPZ-61 | 4     | Normal device list     |
| WCS10-R relay module                 | 1     | Normal device list     |

The 27 lights are five LDZ-101 dimmers, nine LDZ-102 dimmers, five LDZ-5S1
switches and eight LDZ-5D1 loads. The project was restored from its backup and
the replacement repeated while problems were fixed. The counts are from the last
run. The remaining Programming was moved separately, as the page lists it, and
the old devices were then removed. Afterwards all 32 devices reported a working
connection.

The owner confirmed taps on an LDZ-102 and an LDZ-5S1, a keypad that controls
another light, and dimming by holding a switch that has no load of its own. The
heater Programming now uses the Extend Relay, and the owner confirmed switching
on and off.

One dimmer's double taps are unreliable. Its original often reports no press or
tap, and its Zigbee failures rise when it is used. Taps that the original
reported ran the copy's Programming. The cause is not established. That dimmer
uses the LDZ-102 driver but identifies itself as an LDZ-101. It is not counted
as evidence for the LDZ-101 driver, whose physical taps remain unverified.

### Shared on level on 2026-12-24

In the same installation, the **Default On** level of all 22 dimmers matched the
original after both projects were updated. Changing one copy to 100% and back to
80% changed its original within about three seconds each time. The paddle of
that dimmer was not pressed afterwards.

### WCS10-R temperature on 2026-12-25

A physical WCS10-R on OS 3.3.0 reported 50 in both of its variables,
`TEMPERATURE` and `LOCAL_TEMPERATURE`. The two had matched through 14 changes
between 50 and 52. The module names no unit. The value fits Fahrenheit and was
not compared with a thermometer. The same module without hardware reports 0 in
both on OS 3.4.3.

Sharing was then tested between the Connector and an Extend Relay on one lab
controller running OS 3.4.3, without a project link. A fixture's changing number
stood in for the temperature.

| Check                                           | Result                                         |
| ----------------------------------------------- | ---------------------------------------------- |
| Module that has not reported                    | No variable created                            |
| Two changes at the original                     | Each reached `TEMPERATURE` and nothing else    |
| Negative value, and one for `LOCAL_TEMPERATURE` | Shown in the matching variable                 |
| Message from another stream                     | Ignored                                        |
| Session closed at the original                  | Later changes not sent                         |
| Extend Relay reloaded                           | Both variables returned with their last values |

On release 2026122501, a physical WCS10-R's first reading crossed the project
link from OS 3.3.0 to OS 4.3.0. Both projects showed 45 in both variables. On
release 2026122502, three later changes between 45 and 46 reached both
variables, and a display on the **Temperature** connection then showed 46°F.

The **Temperature** connection was then tested on the lab controller with
Control4's Temperature Display Driver 13. An Extend Relay already in the project
gained the connection and **Temperature Scale** when its driver was updated.

| Check                                   | Result at the display             |
| --------------------------------------- | --------------------------------- |
| Display connected with -4 stored        | -4°F at once                      |
| `TEMPERATURE` changed to 47, 0 and 21   | Each shown                        |
| Change to `LOCAL_TEMPERATURE` only      | No change                         |
| Scale changed to Celsius with 21 stored | 21°C and 70°F; variable stayed 21 |
| Extend Relay reloaded                   | Last reading stayed               |

Adding the display driver also connected it to other rooms without a thermostat.

### C4-Z2IO on 2026-12-25

No module was attached. Control4's own C4-Z2IO driver 43, without an address,
ran on a lab controller with OS 3.4.3, next to Extend Z2IO and a Control4 IR
television driver. The Connector's source side fed Extend Z2IO directly, without
a project link.

| Check                                                      | Result                                                                          |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------- |
| Television turned off through **IR Output 2** of the copy  | The original driver received the complete codes on its output 2 and queued them |
| First code on an unused output                             | Connected that output and arrived                                               |
| Session closed during a held button                        | The original received one stop                                                  |
| Connector reloaded                                         | Both connections returned, and a new code arrived                               |
| Original's variables changed to 70°F, 21°C and 45%         | Same values in the copy                                                         |
| Original's variables at 0°C, 32°F and -1% before a reading | Not shared                                                                      |

An installed module on OS 4.3.0 confirmed the variable numbers, and -40° without
an external probe. No IR signal, physical relay, contact or IO Option was
tested. Relays and contacts were simulated only. The module's driver logged an
error of its own when the Connector was connected to an output: it could not
read its IR settings file on OS 3.4.3. Codes still arrived.

### Linked button lights on a switch on 2026-12-25

An installed LDZ-5S1 on OS 3.3.0, whose load stays on, took `SET_TOP_LED_ON` and
`SET_BOTTOM_LED_ON` {RGB} at its physical driver. The owner confirmed that its
top button went dark and its bottom button lit while the load stayed on. Its
color variables reported a new color 50 to 100 ms after the command in three
tries, so the Connector keeps the saved colors for five seconds after returning
them.

The owner then confirmed on the released build that the switch's button lights
follow the linked light. Their return after unlinking is simulated only.

### Blinds, fans and color lights on 2026-12-26

A lab controller with OS 3.4.3 held two blinds, a three-speed fan and a color
light whose hardware was simulated. The Connector's source side fed its
receiving side directly, without a project link. Quick Setup listed them and
added the copies.

| Check                                               | Result                                                                |
| --------------------------------------------------- | --------------------------------------------------------------------- |
| Fan speed, off, on and preset, from either side     | Same on both                                                          |
| Blind level, up, stop and down, from either side    | Same on both, with and without levels                                 |
| Color, level, off and on, from either side          | Same on both, after the fix below                                     |
| Link closed and opened again                        | States returned                                                       |
| Legacy blind and three-speed fan replaced           | Names, room and originals kept                                        |
| Button links of a legacy blind and of its own proxy | Moved to the copy that was already there                              |
| Preset speed variable of a new fan copy             | Shows 1 until the preset first changes. On uses the original's preset |

The color light found a fault that also affects dimmers and switches in earlier
releases. The light library read the result of a sent command as the level where
the light rests and stopped with an error. The copy then showed nothing new
until its driver restarted. Commands still reached the original.

After a restart of the controller, the color light first reported no color, then
its color two seconds later, once its own driver had connected. A device list
read in between leaves the light out, so the Connector now looks again, first
after 10 seconds and then less often. That is tested in simulation.

### Taps on an LDZ-101

The owner confirmed on 2026-12-26 that taps on a physical LDZ-101 were tested.
Five of them are in use between two projects, with on, off and dimming.

### Single relays, contacts, plain lights and fan direction on 2026-12-26

The same lab controller held a contact sensor, two Generic Gas Fireplaces on
simulated relay ports, a three-speed fan that reverses, and a dimmer. The
Connector's source side fed its receiving side directly, without a project link.

| Check                                            | Result                                                                  |
| ------------------------------------------------ | ----------------------------------------------------------------------- |
| Extend Relay from an earlier build updated       | Both connected relay devices stayed on their ports                      |
| Contact opened and closed at the original        | A Contact Switch on the copy followed                                   |
| Relay switched from the copy and at the original | A Generic Gas Fireplace on the copy and the original matched            |
| **Opened** and **Closed** in Programming         | Ran once for each change                                                |
| Button links from the copy to a color light      | Turned it on and off                                                    |
| Fan direction and speed, from either side        | Same on both                                                            |
| Legacy relay and contact sensor replaced         | Name, room, button link and connected devices moved. Programming listed |

Programming doesn't list events that a one-part driver adds while it runs, so
**Opened** and **Closed** are in the driver's definition. The dimmer's copy was
added, but its lamp didn't respond, so dimming a plain light is only simulated.

### Invert Relay and Power on speed on 2026-12-26

On the same lab controller, with simulated relay ports and a simulated fan:

| Check                                              | Result                                                     |
| -------------------------------------------------- | ---------------------------------------------------------- |
| **Invert Relay** turned on and off                 | Nothing switched                                           |
| Inverted: Close, Open and Toggle at the copy       | The original opened, closed and changed over               |
| **Previous speed**: fan turned on at the copy      | The original was asked to turn on, and chose its speed     |
| **Preset speed**: fan turned on at the copy        | The original was asked for the preset speed, and ran at it |
| **Preset speed**: Toggle at the copy while running | The original turned off                                    |

What the legacy driver's **Invert Relay Input** reverses was not measured, so
the replacement leaves an inverted relay for the installer.

### Keypads on the keypad proxy on 2026-12-26

On the same lab controller, without a physical keypad. Quick Setup listed a
configurable, a wired and a Lux keypad and a ten-button wall mount of another
brand. The configurable keypad was then copied and its buttons were pressed
through its proxy.

| Check                                              | Result                                                 |
| -------------------------------------------------- | ------------------------------------------------------ |
| Button names, places and sizes                     | Same on the copy                                       |
| Press, release, single, double and triple tap      | Ran once each at the copy, with the same event IDs     |
| Copy's button linked to a light                    | The original's button light followed it on and off     |
| **Follow Bound Color** set to **No**, then **Yes** | Showed the copy's own color, then the light's          |
| Link removed                                       | The original's own color returned                      |
| Original's button renamed, removed and added       | Same on the copy. The other button kept its connection |

`SET_LED_ON` and `SET_LED_OFF` belong to the older drivers. On the proxy,
`KEYPAD_BUTTON_INFO` sets what a light follows. With 10, "programmed", the light
kept the color from `KEYPAD_BUTTON_COLOR` through presses and changes of its own
link. With 0, "follow connection", it took its link's color again at once.

## Extend Remote on a controller on 2026-12-30

Both roles ran on one controller with OS 3.4.3, paired over its loopback
address. The link driver received an SR-260's recorded messages, and its replies
were captured instead of sent. No remote was paired with it, so the radio, the
keys inside an open menu and the delay between two controllers are not covered.

| Check                                          | Result                                                             |
| ---------------------------------------------- | ------------------------------------------------------------------ |
| Add a remote, then add it in the other project | Both drivers connected                                             |
| List, and Rooms to another room                | Opened from the copy in 2 ms. A new room's menus came in 85-120 ms |
| Opening a live page                            | 10-35 ms                                                           |
| A light's level, off and on                    | The light changed, and the page showed it within 0.35 s            |
| Thermostat: heat and cool one step, and mode   | Changed on the thermostat, and the page followed                   |
| Shade: open and close                          | Moved                                                              |
| Relay: open and close                          | Sent. The fixture isn't connected, so it couldn't report           |

A scene started with the same command from a test driver.

## Extend Remote with real remotes on 2026-12-30

An SR-260 (firmware 2.2.50) and an SR-250 (03.26.17) were paired through
Composer with Extend Remote Link on a controller with OS 3.3.0. They controlled
a room on a second controller with OS 3.4.3. Times are from the radio messages
in the link driver.

| Check                                            | SR-260                                      | SR-250                                                    |
| ------------------------------------------------ | ------------------------------------------- | --------------------------------------------------------- |
| List opens, with its whole menu                  | Every press, in under 1 s                   | Every press, in under 1 s                                 |
| A long Rooms menu                                | About 1.5 s                                 | Reads the rest as it scrolls                              |
| Watch and Listen: choose a source                | Second line follows                         | Second line follows                                       |
| Number keys, arrows and Enter outside a menu     | Reached the source in order                 | Reached the source in order                               |
| Volume                                           | Room follows, with a slider                 | Room follows, with a number                               |
| A dimmer's level                                 | Changed, and the page followed in 0.3 s     | Not tried                                                 |
| Thermostat                                       | Heat, cool and mode changed, page in 0.35 s | Heat changed, page in 0.35 s                              |
| Page keys in a menu                              | The remote pages by itself                  | Moved five entries, and stopped at the first and the last |
| Radio messages from the remote lost, in one test | 0 of 67                                     | 1 of 89, the release of a key                             |
| Asleep after the last message                    | About 15 s                                  | About 15 s                                                |

Updating the link driver while a menu was open left the SR-260 waiting. The
driver now closes a menu it doesn't know at the next choice or Back. A test
covers that, but it wasn't repeated on the remote.

These menus were then replaced by ones that match Control4's own remote driver.
Its alarm pages were removed, as that driver doesn't list an alarm.

## Extend Remote's menus after Control4's own on 2026-12-30

The words, order and behavior come from an SR-250 on Control4's driver in OS
4.3. The same model was then used with Extend Remote on the two controllers
above. Commands and pages are from the controllers' logs, the rest from its
screen.

| Check                                             | Result                                                                  |
| ------------------------------------------------- | ----------------------------------------------------------------------- |
| List in two rooms                                 | Only the entries that each room has                                     |
| Change Rooms to another room and back             | The new room's name and menus                                           |
| Lighting: choose a light twice                    | Off, then on, and its mark followed in 0.3-1.1 s                        |
| Comfort: raise and lower the heat setpoint        | Two steps each way, and the page followed                               |
| Settings: Config                                  | The remote's own settings page opened                                   |
| Settings: About                                   | Firmware and MAC address, on a remote paired before the driver's update |
| Watch: choose a source after opening Share        | The room's source name changed. Before a fix, it could stop following   |
| Share: the room that plays, Add Room, Remove Room | Opened. Add Room was empty, as no other room could play the source      |
| Share: Off                                        | The room turned off, its source name cleared and the ended page closed  |

Remove Room was checked without the remote. Control4's own remote names a media
session in that command, which a driver can't read. A lab room that played a
source turned off with the source alone, as Extend Remote sends it.

Not covered: the SR-260 with these menus, a music service's own menus, adding or
removing a room, Mute from Share, shades, doors, locks and relays, whether a
Custom Button ran, and a remote in a real installation.

## Extend Remote on an SR-260 in a real installation on 2026-12-31

An SR-260 on the wireless network of a controller with OS 3.3.0 controlled a
room on a controller with OS 4.3. The menus were compared with recordings of
Control4's own driver for the same model on OS 4.3. Results are from the person
using the remote, and from the controllers' logs where a time is given.

| Check                                                  | Result                                                                                                             |
| ------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------ |
| List: change rooms with Left and Right                 | Worked                                                                                                             |
| Lighting: on, off, and dimming with the number buttons | Worked                                                                                                             |
| Comfort: heat setpoint                                 | Worked after a fix. A thermostat behind a cloud service reports a change 3-10 s later, and quick presses were lost |
| Security: lock and unlock                              | Worked after a fix. A lock connected through a relay did the opposite before                                       |
| Listen: a music service's categories and channels      | Worked, but slow. Menus were made faster after this                                                                |
| Share: Add Room, Remove Room, Mute and Off             | Worked. Add Room did nothing before a fix                                                                          |
| Custom Buttons                                         | Ran                                                                                                                |
| Config: brightness, motion, text color and battery     | Worked                                                                                                             |
| Config: Factory Defaults, on 2027-01-01                | Cancel and Ok worked, with a build made after v2026123112                                                          |
| A patio heater behind a relay                          | On and off. The relay followed in 0.3-0.4 s                                                                        |
| Waking up                                              | The room's lines came back. Before a fix, the screen could stay blank                                              |
| Beep while awake                                       | At once, until a button was pressed                                                                                |
| Beep while asleep                                      | Started by itself in under a minute. Before a fix, only when the remote was picked up                              |

An SR-250 joined the same network and controlled the same installation on the
same day. The logs show it changing rooms and back, switching a light and
dimming it with the number buttons, raising a heat setpoint, locking and
unlocking a door, and pressing a Custom Button. The screen followed a light in
about 0.5 s, and a lock in 5-8 s, when the lock reported its change. Asked once
for its battery level, it answered 100%, as the controller's Zigbee data showed.
A lower level is not tested. The person using it confirmed a music service, and
Add Room, Remove Room and Mute from Share.

Left untouched overnight, the SR-260's battery went from 61% to 60% in 10 h 48
min. Its own screen also showed 60%. A faster drop in use, from 100% to about
60% within a day, is not explained.

Factory Defaults does nothing on an SR-250, with Extend Remote or with
Control4's own driver on another SR-250 (both 03.26.17, 2027-01-01). Its Config
page is the remote's own, and after Ok the remote sent no message in either log.
Sent the SR-260's message for it, `c4.zr.frs`, an SR-250 answered `e00` and kept
its settings. An SR-260 answers `000`.

Both remotes were used on 2027-01-01 with a menu open. In Lighting, 5 dimmed the
light and 0 turned it off. In a list of 250 channels, Page Down and Page Up
moved the highlight, and number keys changed nothing in the room. The original
project's controller took 4.4 s to receive that list, 11.8 KB in one message.
With Extend Template v0.0.27 it took 0.01 s, and the list reached an SR-250's
driver 0.5 s after the press.

Control4's own driver also reaches a sleeping remote: its beep arrived when the
remote looked for messages, 60 s after it fell asleep.

### Shades, Control4's own player and response times on 2027-01-01

The same SR-260, with a build made after v2027010101. The shades were two
simulated ones. Nothing was playing in the room. Results are from the
controllers' logs.

| Check                                                                           | Result                                                                                         |
| ------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| Shade with a position: Open, Close, Stop                                        | Each command arrived. The page showed where the shade was going, then 100%, and 57% after Stop |
| Shade without a position: Toggle, Open, Close                                   | Each command arrived. The menu stayed the same                                                 |
| Now Playing: Shuffle and Repeat, on and off                                     | The setting changed and its mark followed each time                                            |
| Now Playing: Queue                                                              | Opened as empty                                                                                |
| Now Playing: Clear                                                              | The command was sent, and the remote returned to Listen                                        |
| 21 volume presses, one at a time                                                | All arrived. Each passed between the controllers in about 0.01 s or less                       |
| A menu that the other project sends, or an action on a shade without a position | 0.004-0.021 s from the press reaching the remote's controller to the new menu, in all but one  |
| A page that shows a new state after a press                                     | 0.31-0.33 s, in all but one                                                                    |

The two slower menus took 0.7 s and 1.0 s. The first came while the destination
controller was still loading every room's menus after Refresh Navigators. In the
middle of that loading, one key press arrived 6.4 s late. The cause of the
second is not known.

These times leave out the radio, between the button and the remote's controller
and back to the screen. Menus that the link driver keeps, such as List, Watch
and Listen, don't reach the other project. They were not timed here, and took
about 0.002 s in the lab.

Not covered: real shades, a relay of its own under Security, the icon of an open
door, and songs in the queue of Control4's own player.
