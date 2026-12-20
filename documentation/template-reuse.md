# Finite Labs v0.10.25

The example light is unchanged from v0.10.23. The base light library handles
holds during fades, repeated ramps and synchronized group toggles. The upstream
light behavior and group tests cover these fixes. The updated companion binding
checks apply to dedicated bindings. Quick Setup keeps its existing shared
binding and device selection path.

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
