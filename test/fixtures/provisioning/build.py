"""Build separately named provisioning fixtures in a disposable full C4 render."""
from pathlib import Path
import shutil
import subprocess
import sys

fixture = Path(__file__).resolve().parent
stage = Path(sys.argv[1]).resolve()
assert stage != fixture.parents[2] and (stage / ".copier-answers-extend.yml").is_file()
bench = stage / "src/bench"
bench.mkdir(exist_ok=True)
shutil.copyfile(fixture.parent / "performance/source.lua", bench / "source.lua")
shutil.copyfile(fixture / "driver.lua", stage / "drivers/connector/driver.lua")
families = ("Connector", "Light", "Relay", "Switch", "Extender", "Z2IO", "Keypad")
paths = [stage / "src/c4/catalog.lua", stage / "src/c4/setup.lua"]
for family in families:
    folder = stage / "drivers" / family.lower()
    paths.extend([folder / "driver.xml", folder / "driver.c4zproj"])
for path in paths:
    text = path.read_text()
    for label in families:
        stem = "ProjectConnector" if label == "Connector" else label
        text = text.replace("Extend." + stem, "Extend.Provision" + stem)
        text = text.replace("Extend " + label, "Provision Fixture " + label)
    path.write_text(text)
subprocess.run(["make", "preprocess", "docs-html", "gen-squishy", "update-xml", "package"], cwd=stage, check=True)
