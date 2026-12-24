"""Build isolated benchmark variants inside an already rendered staging tree."""

from pathlib import Path
import sys, shutil, subprocess

root = Path(__file__).resolve().parents[3]
fixture = Path(__file__).resolve().parent
dest = Path(sys.argv[1]).resolve()
assert (dest / ".copier-answers-extend.yml").exists() and dest != root
bench = dest / "src/bench"
bench.mkdir(exist_ok=True)
shutil.copy(fixture / "source.lua", bench)
for name in ("connector", "receiver"):
    s = (root / f"src/c4/{name}.lua").read_text()
    s = (
        s.replace("Links.first", "49362")
        .replace("Links.port()", "49362")
        .replace("48363", "49363")
        .replace("extend-connector-root.pem", "extend-benchmark-root.pem")
    )
    assert "49362" in s and "49363" in s
    s = s.replace('"c4.receiver"', '"bench.receiver"')
    if name == "connector":
        s = s.replace(
            'local Link = require("c4.light_link")',
            'local Link = require("bench.source")',
        )
        s = s.replace(
            "Connected. Sharing all supported devices", "Connected to simulated devices"
        )
        s = s.replace(
            'require("c4.wireless_io").discover(Link.discover(profiles))',
            "Link.discover(profiles)",
        )
        assert '"bench.source"' in s and "c4.wireless_io" not in s
    (bench / f"{name}.lua").write_text(s)
for role in ("Origin", "Client"):
    folder = dest / "drivers" / ("bench" + role.lower())
    (folder / "www").mkdir(parents=True, exist_ok=True)
    shutil.copy(root / "NOTICE", folder / "www/NOTICE.txt")
    for name in ("driver.xml", "driver.c4zproj"):
        s = (root / "drivers/connector" / name).read_text()
        s = s.replace("Extend.ProjectConnector", "Extend.Test" + role).replace(
            "C4 Extend Connector", "Extend Test " + role
        )
        if name == "driver.xml":
            s = s[: s.index("    <tabs>")] + s[s.index("    <actions>") :]
            s = s.replace(
                '    <documentation file="www/documentation/index.html"/>', ""
            )
        (folder / name).write_text(s)
    if role == "Origin":
        s = (
            (root / "drivers/connector/driver.lua")
            .read_text()
            .replace('"c4.connector"', '"bench.connector"')
        )
    else:
        s = (fixture / "client.lua").read_text()
    (folder / "driver.lua").write_text(s)
subprocess.run(
    ["make", "preprocess", "docs-html", "gen-squishy", "update-xml", "package"],
    cwd=dest,
    check=True,
)
