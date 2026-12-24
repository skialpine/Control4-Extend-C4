# Building Extend

Use `make init`, then run `make check`, `make test`, `make build` and
`make verify` from the project root. The generated files are included. A build
needs neither Copier nor a checkout of either template.

The two Copier answers files select separate sets of outputs. The Finite Labs
[v0.10.30 release](https://github.com/finitelabs/control4-driver-template/tree/v0.10.30)
includes the embedded package API. The
[Control4-Extend-Template v0.0.16](https://github.com/skialpine/Control4-Extend-Template/tree/v0.0.16)
has SHA-256 `2e58601c9cad905096634eb185aa5df8870058686cde89acf958fe01e208c6fb`.

To reproduce the hash, sort the relative paths of `copier.yml` and every file
under `template/` by path component, as Python sorts `PurePosixPath` objects.
For each file, feed its UTF-8 path, a zero byte and its binary SHA-256 digest
into the outer SHA-256 hash.

## Inspect a migration before changing a project

Run the preview locally on a trusted Control4 project backup. Supply the
original device or proxy IDs you want to inspect. For example, to inspect two
devices in a sample project, run

```sh
python3 scripts/preview_migration.py example.c4p 12 34
```

The command reads only the backup and prints JSON. Keep the output private. It
includes room and device names, bindings, selected Light V2 minimum, maximum and
cold-start settings, Advanced Lighting scene memberships and Programming on or
referring to those IDs. Include proxy IDs when scenes or actions refer to the
proxy.

Find a script by its owner and event. On supported legacy light proxies, 5002
means Top Double Tap and 5102 means Bottom Double Tap. An action path of
`[1, 2]` identifies the second step inside the first block. Disabled actions
stay in the report. Check each target ID against the device list.

An unbound outlet can have a same-name candidate in the same room. Follow the
bindings to the outlet provider and verify the physical connection before
choosing a replacement. Missing IDs and unbound outlets require review even when
a candidate exists. The preview never picks a replacement, combines actions or
authorizes a transfer. It omits command arguments and private driver settings.
Verify current project data separately before cutover.

### Preview a staged replacement

Use a backup containing both the originals and the intended replacements before
moving any references. Match IDs by position. This example maps 2 to 12 and 6 to
16\.

```sh
python3 scripts/preview_migration.py staged.c4p 2 6 --destination 12 16
```

Check the device names, rooms and supported settings in each mapping. A null
settings value means the preview could not show settings for that device.
Compare the current bindings, scene members and Programming with the proposed
references. The preview assumes unchanged port and event IDs. Verify device
compatibility and any unlisted settings separately.

Light V2 proxies keep their own parent bindings. Missing devices, unbound outlet
actions and other existing destination references suppress the proposal and
return exit code 1. Inspect the problems and the destination references. A
proposal only describes the expected references. It never changes the project or
approves a transfer.

### Compare a staged replacement

Use the staged backup as the baseline so both parent bindings can be checked.
Keep the originals in the second backup. List original IDs first and the
corresponding destination IDs in the same order. This example checks a transfer
from 2 to 12 and from 6 to 16.

```sh
python3 scripts/preview_migration.py staged.c4p 2 6 --after current.c4p --destination 12 16
```

This check assumes unchanged port, scene and event IDs. It compares the light
settings listed above, the selected devices' bindings, scene members and
Programming. It compares saved action arguments and scene details locally
without printing them. Differences in saved XML can require manual review even
when the commands have the same effect.

A match exits with 0. Missing devices, unbound outlet targets or differences
exit with 1. Invalid arguments or unreadable input exit with 2. Keep the
originals available until you have checked the live project. The command cannot
transfer or restore a project.

## Rehearse Quick Setup

Run these checks against a trusted local build. The page checks require
Playwright and Chromium. The Lua checks run the packaged Connector under the
simulator with its actual embedded package list.

```sh
package=dist/oss/c4z/Extend.ProjectConnector.c4z
python3 test/provision.py "$package"
python3 test/picker.py "$package"
(
  cd test || exit 1
  export LUA_PATH='./?.lua;../src/?.lua;../vendor/?.lua;;'
  for case in setup project child_repair; do
    unzip -p "../$package" driver.lua | luajit -e '
      require("c4_shim")
      function C4:GetDriverFileName() return "Extend.ProjectConnector.c4z" end
      assert(loadfile())()
      assert(package.preload["c4.setup"])
    ' "c4/test_$case.lua" || exit 1
  done
)
```

Run `make verify-keypad` to repeat the keypad checks from `make verify`. Each
layout starts in a fresh simulator using the archived driver definition and
bundled Lua.

The keypad replay in `make test` requires the individual Press and Release
events introduced in Extend Template v0.0.3.
