# Adapter tests

From the extension template checkout, run the following with the paths to
the Finite Labs template and this project.

```sh
python3 tests/render.py --base ../control4-driver-template --consumer ../Control4-Extend-C4
```

The full render runs the paddle and wireless I/O tests against the pinned
base and working extension template. These use simulated callbacks and local
message delivery. They require no controller or credentials.

The light test supplies a trusted profile table indexed by protocol file.
Use `Link.discover(profiles)` to build a shared `Exports` catalog. Each
profile specifies the exact light proxy file and whether the source dims.
Keep imported drivers out of this table.

After authentication, open one `Server.open(catalog, approved, stream, write, controls)`
per selected stream. Use local grants only. Install the receiver for the
saved channel on the destination before calling `offer()` on the source.
Route subscription requests to `receive(frame)`. On withdrawal or link
loss, close the source session and disconnect the companion. Negotiate a
fresh stream before restoring access. The destination waits for a matching
offer and fresh baseline before accepting occurrences.

The optional controls table grants writes by channel key. Route the second
return value from Link.receiver to the light command callback. A profile
must explicitly enable stop support. A rejected write with a known source
value corrects the requesting display. Report moving levels as positions
so a stop remains available until the ramp ends.

The legacy dimmer profile uses `stop = "position"`. The adapter receives
the current local reading immediately before dispatch. A stop holds that
position with SET_LEVEL. A profile with native stop support uses
SET_BRIGHTNESS_STOP. The installed preview supports one dimmer.

Use the base template's `light` and `ui` selections. The shared contracts run
through `make test` in a rendered checkout. The C4 adapter suite additionally
checks setup browsing and approval, read-only grants, fresh state reads and
identical ordered traffic with diagnostics on and off. The active connector
package is `Extend.ProjectConnector.c4z`.

The project test runs both sides of catalog transfer and receipt handling.
The isolated catalog fixture replaces the network and discovery with two
read-only originals. It uses the real setup and add paths. Run it only in a
test project. Remove its synthetic destinations before removing the fixture.

Use Python with Playwright and Chromium to exercise the packaged selection,
review and partial retry flow without a project. Pass the Connector package
as the first argument and optionally an existing preview directory as the
second.

```sh
python3 test/picker.py dist/oss/c4z/Extend.ProjectConnector.c4z
```

### Latency Diagnostics with simulated devices

Use a disposable rendered tree with the current project drivers and libraries.
Run `python3 test/fixtures/performance/build.py PATH_TO_TREE`. Keep both test
packages out of release builds. Pair Test Origin and Test Client separately
from any existing connections. Check that the catalog contains exactly
the fixture dimmer, switch and module. Add those with the regular destination
drivers. Bind only new virtual consumers to the module's two outputs and input.

Enable Latency Diagnostics on the two test connectors and the three imported
drivers. Reset timing samples before each run. Exercise immediate brightness,
on/off and both virtual outputs through their normal controls. On Test Origin,
`Simulate` with `KEY` set to `dimmer` or `switch` emits all ten paddle events
and one level event. With `contact` it flips the input. A simulated ramp
reports a fixed midpoint and stop holds it. Refresh the test catalog separately.

Use **Print timing summary to Lua** on each driver. Check outcome counts
against commands and returned states. Only one immediate level target is
tracked per light, so allow feedback between commands for individual samples.
Isolate each output and the contact in separate runs for per-port results.
Disable diagnostics, forget both test peers and remove the temporary consumers,
imported devices and test connectors.

### Client provisioning

Run `python test/provision.py PATH/Extend.ProjectConnector.c4z` and
`python test/picker.py PATH/Extend.ProjectConnector.c4z` with Playwright
and Chromium, on the package a build leaves in `dist/oss/c4z`. The first test
compares the bundled files with `dist/oss/carried`, selects a non-lighting
switch and rehearses a preparation failure. The second checks batch retry.

Run `python test/fixtures/provisioning/build.py RENDER` only in a disposable
full render. It replaces the entry point and renames the fixture packages.
Install only the fixture Connector in an isolated test project. Confirm
the child files are present before adding any devices. Select the dimmer,
a lighting switch, an outlet as an Experience Button and the virtual module.
Use ReplaceFixture to remove the dimmer source, then refresh and review
the replacement. Program the outlet's Top Double Tap to turn on the lighting
switch. Build with a higher DRIVER_VERSION and update only the fixture
Connector. Verify all four child versions, assignments and the saved script.
Simulate with KEY set to outlet and check the lighting switch. Remove the
fixture script, devices and packages afterward.
