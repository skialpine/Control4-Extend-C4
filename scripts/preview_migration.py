"""Inspect selected Control4 devices in a trusted local project backup. Never writes a project."""

import argparse
from collections import Counter
from copy import deepcopy
import json
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import BadZipFile, ZipFile


def driver(item):
    return item.findtext("itemdata/config_data_file") or item.findtext("c4i")


def inventory(project):
    devices = {}

    def visit(item, room):
        key = int(item.findtext("id"))
        if driver(item) == "roomdevice.c4i":
            room = key
        if key in devices:
            raise ValueError("Duplicate device ID")
        devices[key] = dict(
            id=key,
            room_id=room,
            room=devices[room]["name"] if room and room != key else None,
            name=item.findtext("name"),
            driver=driver(item),
        )
        for child in item.findall("subitems/item"):
            visit(child, room)

    for item in project.findall("systemitems/item"):
        visit(item, None)
    return devices


def connections(project):
    for provider in project.findall("bindings/boundbinding"):
        for consumer in provider.findall("boundconsumers/bound"):
            yield dict(
                provider=int(provider.findtext("deviceid")),
                output=int(provider.findtext("bindingid")),
                consumer=int(consumer.findtext("deviceid")),
                input=int(consumer.findtext("bindingid")),
                classes=[c.text for c in consumer.findall("boundclasses/*")],
            )


def outlet_lights(devices, links):
    # A Light V2 proxy alone doesn't show that its parent has an outlet.
    wired = set()
    proxies = {}
    for link in links:
        source, target = link["provider"], link["consumer"]
        if source not in devices or target not in devices:
            continue
        family = devices[target]["driver"]
        classes = link["classes"]
        if family == "outlet_light.c4i" and "LIGHT" in classes:
            wired.add(target)
        elif family == "outlet_dimmable_light.c4i" and "OUTLET_DIM_LIGHT" in classes:
            wired.add(target)
        elif (
            family == "light_v2.c4i"
            and "LIGHT_V2" in classes
            and devices[source]["driver"] == "outlet_dimmable_light.c4i"
        ):
            proxies[target] = source
    outlets = {
        key: key in wired
        for key, item in devices.items()
        if item["driver"] in ("outlet_light.c4i", "outlet_dimmable_light.c4i")
    }
    for proxy, parent in proxies.items():
        outlets.pop(parent, None)
        outlets[proxy] = parent in wired
    return outlets


def actions(container, prefix=(), enabled=True, *, compare=False):
    for index, node in enumerate(container.findall("codeitem"), 1):
        path = prefix + (index,)
        active = enabled and node.findtext("enabled", "1").lower() not in ("false", "0")
        root = container.tag == "event" and node.findtext("id") == "0"
        if not root:
            step = dict(
                path=path,
                enabled=active,
                target=int(node.findtext("device", "0")),
                command=node.findtext("cmdcond/devicecommand/command"),
            )
            if compare:
                # Compare arguments locally. Keep script bodies out of the printed preview.
                command = node.find("cmdcond")
                step["body"] = (
                    ET.tostring(command, encoding="unicode").strip()
                    if command is not None
                    else None
                )
                step["type"] = node.findtext("type")
            yield step
        children = node.find("subitems")
        if children is not None:
            yield from actions(children, () if root else path, active, compare=compare)


def lighting(project, selected, compare):
    settings, scenes = {}, []
    for item in project.findall("systemitems//item"):
        key = int(item.findtext("id"))
        family = driver(item)
        state = item.findtext("state")
        if family == "control4_agent_adv_lighting.c4i":
            for scene in ET.fromstring(state).findall("all_scenes/AdvScene"):
                for member in scene.findall("all_members/AdvSceneMember"):
                    device = int(member.findtext("device_id"))
                    if device in selected:
                        entry = dict(
                            id=scene.findtext("scene_id"),
                            name=scene.findtext("name"),
                            device=device,
                        )
                        if compare:
                            entry["state"] = [
                                ET.tostring(child, encoding="unicode").strip()
                                for child in member
                                if child.tag != "device_id"
                            ]
                        scenes.append(entry)
        elif key in selected and family == "light_v2.c4i" and state:
            values = ET.fromstring(state)
            settings[key] = {
                field: values.findtext(field)
                for field in (
                    "MIN_ON_LEVEL",
                    "MAX_ON_LEVEL",
                    "COLD_START_LEVEL",
                    "COLD_START_TIME",
                )
                if values.find(field) is not None
            }
    return settings, scenes


def programming(project, selected, devices, outlets, compare=False):
    for event in project.findall("event_mgr/event"):
        owner = int(event.findtext("deviceid"))
        steps = list(actions(event, compare=compare))
        if not steps or (
            owner not in selected and not any(a["target"] in selected for a in steps)
        ):
            continue
        for step in steps:
            target = step["target"]
            if target and target not in devices:
                step["review"] = "Missing device"
            elif outlets.get(target) is False:
                step["review"] = "Unbound outlet"
                original = devices[target]
                step["candidates"] = [
                    key
                    for key, wired in outlets.items()
                    if wired
                    and original["name"]
                    and devices[key]["name"] == original["name"]
                    and original["room_id"]
                    and devices[key]["room_id"] == original["room_id"]
                ]
        yield dict(owner=owner, event=int(event.findtext("eventid")), actions=steps)


def preview(path, selected, *, compare=False, staged=()):
    with ZipFile(path) as backup, backup.open("project.xml") as stream:
        project = ET.parse(stream).getroot()
    if any(
        project.find(section) is None
        for section in ("systemitems", "bindings", "event_mgr")
    ):
        raise ValueError("Incomplete project inventory")
    devices = inventory(project)
    links = list(connections(project))
    outlets = outlet_lights(devices, links)
    settings, scenes = lighting(project, selected, compare)
    programs = list(programming(project, selected, devices, outlets, compare))
    referenced = set(selected)
    referenced.update(key for key in staged if key in devices)
    for program in programs:
        referenced.add(program["owner"])
        for step in program["actions"]:
            referenced.add(step["target"])
            referenced.update(step.get("candidates", []))
    # Include the provider behind each referenced outlet proxy for wiring review.
    referenced.update(
        {
            link["provider"]
            for link in links
            if link["consumer"] in referenced and "LIGHT_V2" in link["classes"]
        }
    )
    bindings = [
        link for link in links if {link["provider"], link["consumer"]} & referenced
    ]
    for link in bindings:
        referenced.update((link["provider"], link["consumer"]))
    referenced.discard(0)
    return dict(
        devices=[devices[key] for key in sorted(referenced & devices.keys())],
        missing=sorted(referenced - devices.keys()),
        settings=settings,
        bindings=bindings,
        scenes=scenes,
        programming=programs,
    )


def unresolved(report, side):
    for key in report["missing"]:
        yield f"Check missing device {key} in the {side} backup."
    for program in report["programming"]:
        for step in program["actions"]:
            if step.get("review") == "Unbound outlet":
                path = ".".join(map(str, step["path"]))
                yield (
                    f"Review unbound outlet {step['target']} in the {side} backup "
                    f"on device {program['owner']}, event {program['event']}, action {path}."
                )


def references(report, ids):
    return {
        "bindings": [
            link
            for link in report["bindings"]
            if ids.intersection((link["provider"], link["consumer"]))
        ],
        "scenes": [scene for scene in report["scenes"] if scene["device"] in ids],
        "Programming": [
            event
            for event in report["programming"]
            if event["owner"] in ids
            or any(action["target"] in ids for action in event["actions"])
        ],
    }


def parent_binding(link):
    # A Light V2 proxy stays attached to its own driver on both sides.
    return "LIGHT_V2" in link["classes"]


def projected(report, remap):
    originals = set(remap)
    rows = deepcopy(references(report, originals))
    rows["bindings"].extend(
        link
        for link in report["bindings"]
        if parent_binding(link)
        and link["consumer"] in remap.values()
        and link["provider"] not in originals
    )

    def move(row, field):
        row[field] = remap.get(row[field], row[field])

    for link in rows["bindings"]:
        if parent_binding(link):
            continue
        move(link, "provider")
        move(link, "consumer")
    for scene in rows["scenes"]:
        move(scene, "device")
    for event in rows["Programming"]:
        move(event, "owner")
        for action in event["actions"]:
            move(action, "target")
    return rows


def counts(rows):
    # Order between scripts can change on save. Order and multiplicity inside each script matter.
    return {
        name: Counter(json.dumps(row, sort_keys=True) for row in group)
        for name, group in rows.items()
    }


def selection(mapping):
    original, replacement = set(mapping), set(mapping.values())
    if not original or len(original) != len(replacement) or original & replacement:
        raise ValueError("Expected distinct original and replacement IDs")
    return original, replacement


def plan_transfer(path, mapping):
    """Project the selected references without changing either device or the backup."""
    original, replacement = selection(mapping)
    report = preview(path, original | replacement)
    problems = list(unresolved(report, "staged"))
    current = references(report, original)
    for target in sorted(replacement):
        for group, entries in references(report, {target}).items():
            if group == "bindings":
                entries = [link for link in entries if not parent_binding(link)]
            if entries:
                problems.append(
                    f"Review existing {group} on destination {target} before transfer."
                )
    return dict(
        mappings=[
            dict(
                original=old,
                destination=new,
                original_settings=report["settings"].get(old),
                destination_settings=report["settings"].get(new),
            )
            for old, new in mapping.items()
        ],
        devices=report["devices"],
        current=current,
        destination=references(report, replacement),
        proposed=projected(report, mapping) if not problems else None,
        problems=problems,
    )


def compare_transfer(before, after, mapping):
    """Check a one-to-one transfer with unchanged port and event IDs. No archive writes."""
    original, replacement = selection(mapping)
    expected = preview(before, original, compare=True, staged=replacement)
    problems = list(unresolved(expected, "original"))
    if problems:
        return problems
    # The old items remain in the project for rollback. References must move exactly once.
    actual = preview(after, original | replacement, compare=True)
    problems = list(unresolved(actual, "destination"))
    if problems:
        return problems
    for old, new in mapping.items():
        if expected["settings"].get(old) != actual["settings"].get(new):
            problems.append(f"Check light settings on device {new}.")

    wanted = counts(projected(expected, mapping))
    observed = counts(references(actual, original | replacement))
    for name in wanted:
        if observed[name] != wanted[name]:
            problems.append(f"Check {name} against the original project.")
    return problems


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description=__doc__,
        usage="%(prog)s backup device [device ...] [--after backup] [--destination id [id ...]]",
        epilog="Example: %(prog)s staged.c4p 2 6 --after current.c4p --destination 12 16",
    )
    parser.add_argument("backup", type=Path)
    parser.add_argument(
        "device", type=int, nargs="+", help="Original device or proxy ID"
    )
    parser.add_argument(
        "--after",
        type=Path,
        help="Compare a second backup with the originals still present",
    )
    parser.add_argument(
        "--destination",
        nargs="+",
        type=int,
        help="Preview replacement IDs in original order, or check the transfer with --after",
    )
    args = parser.parse_args()
    if min(args.device) < 1:
        parser.error("Choose positive device IDs")
    try:
        if args.after or args.destination:
            if (
                not args.destination
                or min(args.destination) < 1
                or len(args.destination) != len(args.device)
                or len(set(args.device + args.destination)) != 2 * len(args.device)
            ):
                parser.error(
                    "Supply one distinct replacement ID per original with --destination."
                )
            mapping = dict(zip(args.device, args.destination))
            if not args.after:
                plan = plan_transfer(args.backup, mapping)
                print(json.dumps(plan, indent=2))
                parser.exit(1 if plan["problems"] else 0)
            problems = compare_transfer(args.backup, args.after, mapping)
            if problems:
                parser.exit(1, "\n".join(problems) + "\n")
            print(
                "Compared settings, bindings, scene members and Programming match. Verify the live project separately."
            )
            parser.exit()
        report = preview(args.backup, set(args.device))
    except (BadZipFile, KeyError, OSError, ValueError, TypeError, ET.ParseError):
        parser.error(
            "Cannot read a complete inventory. Check the project backup and device data."
        )
    print(json.dumps(report, indent=2))
