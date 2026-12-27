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
    def check_ports(self, family, expected):
        xml = definition(family)
        ports = {int(c.findtext("id")): (c.findtext("connectionname"), c.findtext("classes/class/classname"),
                                         c.findtext("consumer")) for c in xml.findall("connections/connection")}
        self.assertEqual(ports, expected)
        self.assertFalse(xml.findall("events/event"))

    def test_relay_bindings(self):
        self.check_ports("relay", {
            100: ("SPST Relay Port 1", "RELAY", "False"),
            101: ("SPST Relay Port 2", "RELAY", "False"),
            202: ("Internal Magnetic Contact", "CONTACT_SENSOR", "False"),
            300: ("Temperature", "TEMPERATURE_VALUE", "False"),
        })

    def test_extender_bindings(self):
        self.check_ports("extender", {
            base + i: (f"{name} {i+1}", kind, "False")
            for base, name, kind in [(100, "Relay Port", "RELAY"), (200, "Contact Sensor", "CONTACT_SENSOR")]
            for i in range(4)
        })

    def test_z2io_bindings(self):
        # The original module's own numbers and names.
        self.check_ports("z2io", {
            101: ("SPST Relay 1", "RELAY", "False"),
            102: ("SPST Relay 2", "RELAY", "False"),
            201: ("IR Output 1", "IR_OUT", "False"),
            202: ("IR Output 2", "IR_OUT", "False"),
            300: ("Internal Contact", "CONTACT_SENSOR", "False"),
            **{300 + i: (f"Contact Input {i}", "CONTACT_SENSOR", "False") for i in range(1, 5)},
            500: ("Temperature Internal", "TEMPERATURE_VALUE", "False"),
            501: ("Temperature External", "TEMPERATURE_VALUE", "False"),
            600: ("Humidity", "HUMIDITY_VALUE", "False"),
        })

    def test_blind_and_fan_bindings(self):
        # The blind proxy has its own links for open, close, toggle and stop.
        self.check_ports("blind", {5001: ("Blind", "BLIND", "False"),
                                   203: ("Step-by-Step Button Link", "BUTTON_LINK", "False")})
        links = ("On", "Off", "Toggle", "Cycle Up", "Cycle Down", "Cycle")
        self.check_ports("fan", {5001: ("Fan", "FAN", "False"), **{
            200 + i: (f"{name} Button Link", "BUTTON_LINK", "False") for i, name in enumerate(links)}})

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
                if folder.name != "connector":
                    self.assertEqual(names[:2], ["Source Room", "Source Device"])
                    self.assertTrue(all(item.findtext("readonly") == "true" for item in fields[:2]))
                if xml.findtext("combo") == "true":
                    self.assertEqual(xml.findtext("proxy"), package)
                    self.assertFalse(xml.findall("proxies/proxy"))
                else:
                    self.assertTrue(xml.findall("proxies/proxy"), "Missing proxy or combo declaration")


if __name__ == "__main__":
    unittest.main()
