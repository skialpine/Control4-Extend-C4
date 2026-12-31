"""Check that each product has an explicit Composer identity."""
from pathlib import Path
import re
import unittest
from xml.etree import ElementTree as XML


def definition(family):
    """The driver.xml with its shared parts in place, as the build has it."""
    path = Path(__file__).resolve().parents[1] / "drivers" / family / "driver.xml"
    return XML.fromstring(re.sub(r"<!-- #embed (\S+) -->", lambda part: (path.parent / part[1]).read_text(), path.read_text()))


class DriverDefinitions(unittest.TestCase):
    def check_ports(self, family, expected, events=()):
        xml = definition(family)
        ports = {int(c.findtext("id")): (c.findtext("connectionname"), c.findtext("classes/class/classname"),
                                         c.findtext("consumer")) for c in xml.findall("connections/connection")}
        self.assertEqual(ports, expected)
        self.assertEqual(tuple(e.findtext("name") for e in xml.findall("events/event")), events)

    def test_relay_bindings(self):
        # Extend Relay adds its connections from its original. Programming lists only events that are declared.
        self.check_ports("relay", {}, ("Opened", "Closed", "Relay became unavailable"))

    def test_blind_and_fan_bindings(self):
        # The blind proxy has its own links for open, close, toggle and stop.
        self.check_ports("blind", {5001: ("Blind", "BLIND", "False"),
                                   203: ("Step-by-Step Button Link", "BUTTON_LINK", "False")})
        links = ("On", "Off", "Toggle", "Cycle Up", "Cycle Down", "Cycle")
        self.check_ports("fan", {5001: ("Fan", "FAN", "False"), **{
            200 + i: (f"{name} Button Link", "BUTTON_LINK", "False") for i, name in enumerate(links)}})

    def test_remote_bindings(self):
        # Extend Remote has no connections. The remote itself pairs with Extend Remote Link.
        self.check_ports("remote", {})
        self.check_ports("remote_link", {6001: ("Remote Control", "ZIGBEE", "True")})

    def test_keypad_binding(self):
        # Director leaves the proxy unbound, without buttons, unless this class matches its own.
        self.check_ports("keypad", {5001: ("Keypad", "KEYPAD", "False")})

    def test_proxy_or_combo(self):
        for folder in (Path(__file__).resolve().parents[1] / "drivers").iterdir():
            if not folder.is_dir():
                continue
            with self.subTest(driver=folder.name):
                xml = definition(folder.name)
                package = XML.parse(folder / "driver.c4zproj").getroot().attrib["name"]
                self.assertEqual(xml.findtext("manufacturer"), "SkiAlpine Labs")
                fields = xml.findall("config/properties/property")
                names = [item.findtext("name") for item in fields]
                self.assertEqual(fields[names.index("Latency Diagnostics")].findtext("default"), "Off")
                commands = {item.text for item in xml.findall("config/actions/action/command")}
                self.assertTrue({"PrintTiming", "ResetTiming"} <= commands)
                # Longer inline help clipped in the native Properties pane.
                for field in fields:
                    if field.findtext("name") in {"Source Room", "Source Device", "Driver Status", "Latency Diagnostics"}:
                        self.assertLessEqual(len(field.findtext("description")), 44, field.findtext("name"))
                if folder.name not in {"connector", "remote_link"}:
                    self.assertEqual(names[:2], ["Source Room", "Source Device"])
                    self.assertTrue(all(item.findtext("readonly") == "true" for item in fields[:2]))
                if xml.findtext("combo") == "true":
                    self.assertEqual(xml.findtext("proxy"), package)
                    self.assertFalse(xml.findall("proxies/proxy"))
                else:
                    self.assertTrue(xml.findall("proxies/proxy"), "Missing proxy or combo declaration")


if __name__ == "__main__":
    unittest.main()
