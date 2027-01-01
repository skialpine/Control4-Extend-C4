# Finite Labs v0.10.33

`lib.variable-listeners` follows a device's variables again after its driver
updates. It is for `thermostatV2` and `tv` proxies and for drivers that delete
their own variables.
[Pull request 381](https://github.com/finitelabs/control4-driver-template/pull/381)
measured that light, fan, blind, lock, relay, contact and room variables are
still heard, and those are most of what this project follows. Extend Remote
listens anew each time a page opens. A wireless module's temperature and
humidity and the C4-FS1-Z's colors come from other drivers' own variables and
weren't measured. No listener here is known to stop, so none moves to the
library yet. The library's own users, expressions and the thermostat library,
aren't part of this project.

A directive can now be a row of a Markdown table. No guide here needs one. The
examples did not change.

# Finite Labs v0.10.30

`embedded:install()` now reports a failed install. The Connector shows it in
Quick Setup until an update succeeds or is tried again, tries once more a minute
after a failure at startup and offers **Try again**. This project keeps the
default Sketch icon source.

# Finite Labs v0.10.25

The example light is unchanged from v0.10.23. The base light library handles
holds during fades, repeated ramps and synchronized group toggles. The upstream
light behavior and group tests cover these fixes.

Quick Setup uses the template's installer-selected path. The Connector awaits
`embedded:prepare(files)` before adding a device. It records the returned device
ID against the origin and source key. The child verifies that assignment with
the host before saving it. This link uses direct messages.

`companions:setupNew` identifies a companion by its provider binding. In a
simulation with two distinct source keys on one binding, it added one device and
kept that same device for the second key. Dedicated bindings created two
devices. Extend has no such binding per source, so it uses the add receipt to
identify each child.

# Finite Labs v0.10.23

The diff from `bed9260` under `example-driver/drivers/example_light` was empty.
Extend Light continues to use the base light library unchanged. The selected
modules omit crypto and noiseprotocol. This OSS distribution has no
DriverCentral listing.

The Connector prepares selected packages through `lib.embedded`. The automatic
companion fix applies to dedicated bindings. The project link uses the selected
device receipt and explicit ownership checks. The setup and project tests cover
preparation, late receipts and interrupted adds.

The base package checks now run startup with the driver definition and default
properties. The keypad package test uses the same fixtures for all three layouts
and runs with `make verify`.

## Integration review from v0.10.17 through v0.10.25

- PRs 348 and 355 supply package installation. At startup the lowest-numbered
  Connector updates the active children. Confirmed additions await preparation
  even if an active child has lost its store file. The setup test verifies
  missing, stale and active copies for all five packages. An interrupted add
  with an existing receipt reuses that device.
- PRs 339, 341, 342, 344, 346, 347, 349, 353, 358 and 366 cover companion setup.
  A fresh receipt uses ShowInRoom and RefreshNavs. The project test checks late
  completion and recovery. Children have no update settings. Project identity
  and selected sources govern ownership. Automatic creation, spare matching,
  room guesses from names and automatic renaming would bypass installer choices.
- PRs 340, 352, 354, 356, 357, 359 and 360 cover documentation, shim APIs,
  packaging and vendor updates. The build uses the upstream document titles,
  module discovery and startup checks. The changelog follows the new headings.
  The commercial listing and optional crypto modules do not apply.
- PRs 343, 362 and 363 apply through the native light library. Color retention
  applies to color lights only. The light example has no changes to port. The
  thermostat changes in PRs 350, 351, 362, 364 and 365 have no matching proxy
  here.

## Extend Template v0.0.4

The extension now tests against Finite Labs v0.10.25. Copier changed only the
extension version in the answers file. The generated modules, tests and Finite
Labs base are unchanged. The example light has no changes to import.

## Extend Template v0.0.5

The keypad's button link code moved into `extend.button_links`. The keypad now
adds its links in the new `init` phase of `extend.foundation.install`. Keypad
models, link IDs and the 290 ms hold limit stay in `src/c4/keypad.lua`.

## Extend Template v0.0.6

Button lights use two new shared modules. `extend.link_lights` hears what a
linked device wants a button to show. `extend.keypad_lights` shows it on the
original keypad and returns the keypad's own settings. The frames between the
projects, the 30 second wait and the driver's Properties stay in `src/c4`.

Three Finite Labs files differ from v0.10.25. `src/lib/light/proxy.lua`,
`test/light_proxy_fake.lua` and `test/light_conformance.lua` carry the fix in
[control4-driver-template#375](https://github.com/finitelabs/control4-driver-template/pull/375),
which makes a linked keypad button follow a light on and off. Take the upstream
version once a release includes it.

## Extend Template v0.0.7

`extend.keypad_lights` now keeps a separate wait for each release. Before, a
connection lost within two minutes of a Connector start could return a button
light early.

## Extend Template v0.0.8

`extend.keypad_lights` now shows a color by setting both On Color and Off Color.
Before, it switched the light through a variable that the keypad's driver does
not pass on, so a physical keypad kept showing the off color.

## Extend Template v0.0.10

The Connector uses two new shared modules. `extend.frames` splits what a
connection delivers into its messages on both ends of a link, because a
controller can deliver several as one chunk. `extend.settle` treats a wireless
light's state as unknown after a controller restart until the light has
reported. `extend.foundation` now passes on Director's reason for the start,
which `extend.settle` needs.

## Extend Template v0.0.12 through v0.0.16

The Connector uses `extend.scenes` to move a light's scenes to its replacement
and `extend.programming` to list the Programming left to move. Version 0.0.13
lets an interrupted scene move continue when this driver created the
replacement. Version 0.0.14 counts a keypad press that follows a lost release.
Version 0.0.15 lets a light's ordinary scenes move when others can't be copied.
Version 0.0.16 sends a relay state that changes without an event.

## Extend Template v0.0.17 to v0.0.20

The project gives up its own versions of these for the shared ones, which
started in Control4-HA:

- `extend.foundation` runs the driver lifecycle of the Finite Labs examples.
- `extend.updates` updates the drivers from this project's GitHub releases.
- `extend.batch` and `ask.js` run a list of devices and keep its page current.
- `extend.project` names a replacement and the device it replaces.
- `extend.paddles` fires the light proxy's own button events.

Version 0.0.18 adds `extend.paddle_links`. Extend Light and Extend Switch use it
for their Top and Bottom Control Links.

Version 0.0.19 extends `extend.keypad_lights` to older dimmers and switches. The
Connector uses it to show a linked light's state on the original's buttons. It
also keeps a button's saved colors for five seconds after returning them.

Version 0.0.20 updates from the Connector's file only, and `connector-only.mk`
lists only that file on a release. The other drivers are still built, and are
inside the Connector's package.

## Extend Template v0.0.21

The answers add `motion: true`, and the Finite Labs answers add `blind`.

- `extend.fan` and `extend.blind` run Extend Fan's and Extend Blind's proxies
  and button links. They came from Control4-Extend-HA, which uses the same ones.
- `extend.observed_motion` and `extend.observed_light` find, watch and command
  the original blinds, fans and color lights.
- `extend.state_stream` carries a blind's or fan's state and requests.
  `c4.motion` maps them to the catalog and packages.
- `extend.lighting` now carries color. It also no longer stops the light library
  when the transport's `send` returns `true`.

## Extend Template v0.0.22

- `extend.fan` and `extend.observed_motion` carry a fan's direction. `c4.motion`
  adds a package for each speed count with it.
- `Observed.light` replaces `Observed.colored`, so `c4.light_link` finds dimmers
  and switches of any brand too.
- `extend.binary` reports each change through `changed`, which Extend Relay's
  events and button links use.

## Extend Template v0.0.23

- `extend.fan` takes `startsAtPreset`, which Extend Fan answers from **Power on
  speed**.
- `extend.binary` can show and switch the reverse of its original. Extend Relay
  uses it for **Invert Relay**.

## Extend Template v0.0.24

- `extend.observed_keypad` finds the keypads of other models and brands, with
  their buttons and event IDs. `c4.keypad` adds them to the catalog.
- `extend.keypad_lights` borrows the button lights of those keypads too.
- `extend.button_links` and `extend.link_lights` can remove a link. Extend
  Keypad uses it when the original's buttons change.

## Extend Template v0.0.25

`extend.scenes` takes only the scene IDs from the saved project when every scene
is read live, as `c4.migration` does before it moves lights. Saved members that
it can't read no longer stop the move. At the Trace log level it names the rows
it didn't expect, without their values. No caller changes.

## Extend Template v0.0.26

`extend.scenes` follows Default Off Toggle references to their parent scene.
Full verification combines the saved scene IDs with the lighting agent's live
list so a recently added scene is included. The example drivers did not change.
The Connector already requests full verification.

## Extend Template v0.0.27

`extend.frames` takes no longer per byte for a long message than for a short
one. The Connector uses it for everything it receives. No caller changes, and
the example drivers did not change.

## Pending in the Finite Labs template

`src/lib/light/caps.lua` and `types.lua` carry
[pull request 376](https://github.com/finitelabs/control4-driver-template/pull/376),
which lets a driver declare `multi_click`. Without it the library rejects the
setting that makes Composer offer a light's taps. Take both files as delivered
once that request is released.

`src/lib/utils.lua`, `src/lib/embedded.lua`, `CONTRIBUTING.md` and
`test/test_companions.lua`, `test_embedded_drivers.lua` and
`test_github_updater.lua` carry
[pull request 380](https://github.com/finitelabs/control4-driver-template/pull/380)
at `d8b8df4`. A driver update puts back the properties Director last saved, so
`InstallDrivers` now writes the files at once and asks Director to update the
devices five minutes later. `embedded:prepare` doesn't wait, so Quick Setup
stays quick. `GetDriverVersion` gives the oldest version a device runs, so an
interrupted update is still tried again after a device was added. Take the six
files as delivered once that request merges or closes.
