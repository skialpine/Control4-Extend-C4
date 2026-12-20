"""Exercise the backup reader with synthetic Control4 project data."""

from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from xml.etree import ElementTree as ET
from xml.sax.saxutils import escape
from zipfile import ZipFile

from scripts.preview_migration import (
    compare_transfer,
    plan_transfer,
    preview,
    programming,
)


def item(key, name, driver, state=""):
    return f"<item><id>{key}</id><name>{name}</name><c4i>{driver}.c4i</c4i><state>{escape(state)}</state></item>"


def wire(source, target, kind):
    return f"""<boundbinding><deviceid>{source}</deviceid><bindingid>1</bindingid>
      <boundconsumers><bound><deviceid>{target}</deviceid><bindingid>2</bindingid>
      <boundclasses><class>{kind}</class></boundclasses></bound></boundconsumers></boundbinding>"""


def script(event, command, targets):
    steps = "".join(
        f"""<codeitem><id>{slot}</id><device>{target}</device><cmdcond><devicecommand>
        <command>{command}</command></devicecommand></cmdcond></codeitem>"""
        for slot, target in enumerate(targets, 1)
    )
    return f"""<event><deviceid>2</deviceid><eventid>{event}</eventid>
    <codeitem><id>0</id><subitems>{steps}</subitems></codeitem></event>"""


class Preview(unittest.TestCase):
    def test_missing_target_in_a_nested_block(self):
        project = ET.fromstring("""<currentstate><event_mgr><event>
          <deviceid>2</deviceid><eventid>5002</eventid>
          <codeitem><id>0</id><subitems>
            <codeitem><id>10</id><device>2</device><enabled>0</enabled><subitems>
              <codeitem><id>11</id><device>2</device></codeitem>
              <codeitem><id>12</id><device>9</device></codeitem>
            </subitems></codeitem>
          </subitems></codeitem></event></event_mgr></currentstate>""")
        (program,) = programming(project, {2}, {2: {}}, {})
        nested = program["actions"][-1]
        self.assertEqual(nested["path"], (1, 2))
        self.assertEqual(nested["review"], "Missing device")
        self.assertFalse(nested["enabled"])

    def test_review_keeps_both_scripts_and_never_retargets(self):
        scene = """<State><all_scenes><AdvScene><name>Evening</name><scene_id>8</scene_id>
          <all_members><AdvSceneMember><device_id>6</device_id></AdvSceneMember></all_members>
          </AdvScene></all_scenes></State>"""
        project = f"""<currentstate><systemitems><item><id>1</id><name>Study</name>
          <c4i>roomdevice.c4i</c4i><subitems>
          {item(2, "Wall", "light")}
          {item(3, "Lamp", "outlet_light")}
          {item(4, "Module", "outlet_dimmer_module")}
          {item(5, "Lamp", "outlet_dimmable_light")}
          {item(6, "Lamp", "light_v2", "<State><MAX_ON_LEVEL>85</MAX_ON_LEVEL></State>")}
          {item(7, "Scenes", "control4_agent_adv_lighting", scene)}
          </subitems></item></systemitems><bindings>
          {wire(5, 6, "LIGHT_V2")}{wire(4, 5, "OUTLET_DIM_LIGHT")}
          </bindings><event_mgr>
          {script(5002, "ON", [3, 6])}{script(5102, "OFF", [6, 3, 9])}
          </event_mgr></currentstate>"""
        with TemporaryDirectory() as tmp:
            path = Path(tmp) / "fixture.c4p"
            with ZipFile(path, "w") as backup:
                backup.writestr("project.xml", project)
            before = path.read_bytes()
            report = preview(path, {2})
            on, off = report["programming"]
            self.assertEqual([a["target"] for a in on["actions"]], [3, 6])
            self.assertEqual([a["target"] for a in off["actions"]], [6, 3, 9])
            for action in (on["actions"][0], off["actions"][1]):
                self.assertEqual(action["review"], "Unbound outlet")
                self.assertEqual(action["candidates"], [6])
            self.assertNotIn("review", on["actions"][1])
            self.assertEqual(report["missing"], [9])
            plan = plan_transfer(path, {2: 4})
            self.assertIsNone(plan["proposed"])
            self.assertTrue(
                any("unbound outlet 3" in issue for issue in plan["problems"])
            )
            self.assertEqual(plan["current"]["Programming"], report["programming"])
            self.assertEqual(off["actions"][2]["review"], "Missing device")
            self.assertEqual(len(report["bindings"]), 2)
            light = preview(path, {6})
            self.assertEqual(light["programming"], report["programming"])
            self.assertEqual(light["scenes"], [dict(id="8", name="Evening", device=6)])
            self.assertEqual(light["settings"][6], {"MAX_ON_LEVEL": "85"})
            self.assertEqual(before, path.read_bytes())


class TransferRehearsal(unittest.TestCase):
    """Only synthetic projects are writable. Compare independent backup readbacks."""

    def setUp(self):
        workspace = TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.before = Path(workspace.name) / "before.c4p"
        self.current = self.before.with_name("current.c4p")
        self.mapping = {2: 12, 6: 16}
        scene = """<State><all_scenes><AdvScene><name>Evening</name><scene_id>8</scene_id>
          <all_members><AdvSceneMember><device_id>6</device_id>
          <all_elements><element><level>35</level></element></all_elements>
          </AdvSceneMember></all_members></AdvScene></all_scenes></State>"""
        self.project = ET.fromstring(f"""<currentstate><systemitems>
          {item(2, "Wall", "control4_keypad_kpz-11-w")}
          {item(6, "Lamp", "light_v2", "<State><MAX_ON_LEVEL>85</MAX_ON_LEVEL></State>")}
          {item(7, "Scenes", "control4_agent_adv_lighting", scene)}
          </systemitems><bindings>{wire(2,6,"BUTTON_LINK")}</bindings>
          <event_mgr>{script(5002, "ON", [6])}{script(5202, "OFF", [6])}</event_mgr>
          </currentstate>""")
        self.save(self.before)

    def save(self, path):
        with ZipFile(path, "w") as backup:
            backup.writestr("project.xml", ET.tostring(self.project))

    def stage(self, *, keypad=True):
        items = self.project.find("systemitems")
        if keypad:
            items.append(ET.fromstring(item(12, "Wall", "control4_keypad_kpz-11-w")))
        light = ET.fromstring(item(16, "Lamp", "light_v2"))
        light.find("state").text = items.findtext("item[id='6']/state")
        items.append(light)

    def transfer(self, *, keypad=True):
        self.stage(keypad=keypad)
        self.move_references()

    def move_references(self):
        items = self.project.find("systemitems")
        for field in (
            "bindings/boundbinding[1]//deviceid",
            "event_mgr/event/deviceid",
            "event_mgr//device",
        ):
            for ref in self.project.findall(field):
                ref.text = str(self.mapping[int(ref.text)])
        state = items.find("item[id='7']/state")
        scene = ET.fromstring(state.text)
        scene.find(".//device_id").text = "16"
        state.text = ET.tostring(scene, encoding="unicode")
        self.save(self.current)

    def verify_or_restore(self):
        problems = compare_transfer(self.before, self.current, self.mapping)
        if problems:
            with ZipFile(self.before) as saved:
                self.project = ET.fromstring(saved.read("project.xml"))
            self.save(self.current)
        return problems

    def test_plan_matches_the_rehearsed_transfer(self):
        self.stage()
        self.save(self.current)
        before = self.current.read_bytes()
        plan = plan_transfer(self.current, self.mapping)
        self.assertEqual(plan["problems"], [])
        self.assertEqual(
            plan["mappings"][1]["original_settings"], {"MAX_ON_LEVEL": "85"}
        )
        self.assertEqual(plan["current"]["scenes"][0]["device"], 6)
        self.assertEqual(self.current.read_bytes(), before)
        self.move_references()
        actual = preview(self.current, {12, 16})
        for key, rows in plan["proposed"].items():
            self.assertEqual(rows, actual[key.lower()])

    def test_no_proposal_for_missing_or_occupied_destinations(self):
        plan = plan_transfer(self.before, self.mapping)
        self.assertIsNone(plan["proposed"])
        self.assertIn("missing device 12", plan["problems"][0])
        self.transfer()
        plan = plan_transfer(self.current, self.mapping)
        self.assertIsNone(plan["proposed"])
        for group in ("bindings", "scenes", "Programming"):
            self.assertTrue(any(group in problem for problem in plan["problems"]))

    def test_parent_links_stay_with_each_proxy(self):
        self.stage()
        items = self.project.find("systemitems")
        bindings = self.project.find("bindings")
        for proxy in (6, 16):
            items.append(
                ET.fromstring(item(proxy - 1, "Parent", "outlet_dimmable_light"))
            )
            items.append(
                ET.fromstring(item(proxy - 2, "Module", "outlet_dimmer_module"))
            )
            bindings.append(
                ET.fromstring(wire(proxy - 2, proxy - 1, "OUTLET_DIM_LIGHT"))
            )
            bindings.append(ET.fromstring(wire(proxy - 1, proxy, "LIGHT_V2")))
        self.save(self.before)
        plan = plan_transfer(self.before, self.mapping)
        self.assertEqual(plan["problems"], [])
        self.assertEqual(
            [(b["provider"], b["consumer"]) for b in plan["proposed"]["bindings"]],
            [(12, 16), (5, 6), (15, 16)],
        )
        self.move_references()
        self.assertEqual(compare_transfer(self.before, self.current, self.mapping), [])
        bindings.remove(bindings[-1])
        self.save(self.current)
        self.assertTrue(compare_transfer(self.before, self.current, self.mapping))

    def test_transfer_and_readback(self):
        self.transfer()
        self.assertEqual(self.verify_or_restore(), [])
        result = preview(self.current, {12, 16})
        self.assertEqual(result["settings"][16]["MAX_ON_LEVEL"], "85")
        self.assertEqual(result["scenes"][0]["device"], 16)
        self.assertEqual(
            [
                (p["owner"], p["event"], p["actions"][0]["target"])
                for p in result["programming"]
            ],
            [(12, 5002, 16), (12, 5202, 16)],
        )

    def test_reject_and_restore(self):
        original = preview(self.before, set(self.mapping))
        for fault in (
            "missing keypad",
            "scene level",
            "binding",
            "settings",
            "Programming",
        ):
            with self.subTest(fault=fault):
                self.transfer(keypad=fault != "missing keypad")
                if fault == "scene level":
                    state = self.project.find("systemitems/item[id='7']/state")
                    state.text = state.text.replace(">35<", ">50<")
                elif fault == "binding":
                    self.project.find("bindings//bindingid").text = "3"
                elif fault == "settings":
                    self.project.find("systemitems/item[id='16']/state").text = (
                        "<State/>"
                    )
                elif fault == "Programming":
                    self.project.find("event_mgr//command").text = "OFF"
                self.save(self.current)
                problems = self.verify_or_restore()
                self.assertEqual(len(problems), 1)
                self.assertIn(fault.split()[0], problems[0])
                if fault == "missing keypad":
                    self.assertIn("missing device 12", problems[0])
                restored = preview(self.current, set(self.mapping))
                self.assertEqual(restored, original)
                self.assertEqual(
                    [
                        (p["owner"], p["event"], a["command"], a["target"])
                        for p in restored["programming"]
                        for a in p["actions"]
                        if a["enabled"]
                    ],
                    [(2, 5002, "ON", 6), (2, 5202, "OFF", 6)],
                )
