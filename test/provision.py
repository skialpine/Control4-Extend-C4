"""Check a confirmed add and retry against the packaged Connector page."""
import argparse
from pathlib import Path
from zipfile import ZipFile

from playwright.sync_api import sync_playwright

parser = argparse.ArgumentParser()
parser.add_argument("package", type=Path)
parser.add_argument("--screenshots", type=Path)
args = parser.parse_args()
with ZipFile(args.package) as archive:
    html = archive.read("www/html/index.html").decode()
    lua = archive.read("driver.lua").decode()
    for child in ("Extend.Light.c4z", "Extend.Relay.c4z", "Extend.Switch.c4z", "Extend.Keypad.c4z", "Extend.Blind.c4z",
                  "Extend.Remote.c4z", "Extend.RemoteLink.c4z",
                  *(f"Extend.Fan.{n}-speed{turns}.c4z" for n in range(1, 8) for turns in ("", "-reverse"))):
        assert archive.read("c4z/" + child) == (args.package.parent.parent / "carried" / child).read_bytes()
assert "package.preload['lib.embedded']" in lua
pos = html.rindex("Kit.connectDriver({")
mock = """
window.operations = [];
Kit.call = async (cmd,p) => {
  const reply = {request:p.request};
  if (p.action) operations.push(p.action + ":" + (p.items ? p.items[0].family : p.family));
  if (p.action === "prepare") return !window.saved && operations.length === 1 ?
    {...reply,error:"Could not prepare Extend.Switch.c4z. Update C4 Extend Connector and retry."} :
    {...reply,ready:true};
  if (cmd === "EXTEND_SETUP") return {...reply,ready:true,status:window.testStatus,link:{online:true,server:"192.0.2.2",port:48362,
    peer:{name:"Annex & Studio",device:123,os:"3.3",protocol:1,driver:"fixture"}}};
  if (p.action === "start") {
    const item = p.items[0], ok = item.recover === window.saved?.id;
    return {...reply,batch:{kind:"add",running:false,step:1,steps:1,index:1,total:1,done:ok ? 1 : 0,problem:ok ? undefined : "Changed.",
      items:[{id:item.id,name:item.label,steps:ok ? 1 : undefined,problem:ok ? undefined : "Changed.",result:{recovered:item.recover > 0}}]}};
  }
  return {...reply,revision:"fixture",lights:[{recovery:window.saved,id:"a",name:"Pendant",room:"Study",dims:false,control:true}],
    seconds:{add:10,replace:20},rooms:[{id:1,name:"Study"},{id:2,name:"Hall"}]};
};
"""
pairing = """
window.operations = [];
let pending = false;
Kit.call = async (cmd, p) => {
  if (p.action) {
    operations.push(p.action);
    pending = p.action !== "cancel";
  }
  return {request:p.request, share:p.share, pairing:pending, address:"192.0.2.1",
    status:pending ? "Pairing" : "Not paired"};
};
"""
forget = """
window.operations = [];
Kit.call = async (cmd, p) => {
  const reply = {request:p.request, address:"192.0.2.1"};
  if (p.action) operations.push([p.action, p.share, p.check]);
  if (operations.length) return {...reply, status:"Not paired"};
  return {...reply, paired:true, share, status:online ? "Connected" : "Offline",
    link:{online, server:share ? "192.0.2.2" : reply.address, port:48362, reference:"fixture",
      address:share ? undefined : "192.0.2.3", peer:online ? {name:"Annex",os:"3.3",protocol:1,device:123,driver:"fixture"} : null}};
};
"""
remote = """
window.asked = [];
Kit.call = async (cmd, p) => {
  const reply = {request:p.request, address:"192.0.2.1"};
  if (p.action) {
    asked.push([p.action, p.share, p.room, p.name]);
    return asked.length === 1 ? {...reply, error:"The controller could not add the remote's driver."} : {...reply, added:true};
  }
  return {...reply, paired:true, share:true, status:"Connected. Sharing all supported devices",
    link:{online:true, server:"192.0.2.2", port:48362, reference:"fixture", peer:{name:"Annex",protocol:7}},
    rooms:[{id:1,name:"Study"},{id:2,name:"Hall"}]};
};
"""
assert "Could not prepare " in lua
with sync_playwright() as pl:
    browser = pl.chromium.launch()
    for width in (355, 690):
        page = browser.new_page(viewport={"width": width, "height": 430})
        page.set_default_timeout(3000)
        for online, share in ((True, True), (False, False), (True, False), (False, True)):
            setup = f"const online = {str(online).lower()}, share = {str(share).lower()};"
            page.set_content(html[:pos] + setup + forget + html[pos:])
            page.press("#link summary", "Enter")
            assert "undefined" not in page.inner_text("#link-info")
            page.press("#forget", "Enter")
            assert page.inner_text("#forget-title") == "Forget pairing with " + ("Annex" if online else "192.0.2.2" if share else "192.0.2.3") + "?"
            assert page.evaluate('document.activeElement.id === "keep"')
            assert page.evaluate('document.getElementById("confirm-forget").getBoundingClientRect().bottom <= innerHeight')
            if args.screenshots:
                page.screenshot(path=args.screenshots / f"forget-{online}-{share}-{width}.png")
            page.keyboard.press("Escape")
            page.wait_for_selector("#forget-prompt",state="hidden")
            page.press("#forget", "Enter")
            page.press("#keep", "Enter")
            assert page.evaluate('document.activeElement.id === "forget"')
            assert page.evaluate("operations") == []
            page.press("#forget", "Enter")
            page.press("#confirm-forget", "Enter")
            page.wait_for_selector("#pair-action")
            assert page.evaluate("operations") == [["forget",share,"fixture"]]
            assert page.is_hidden("#link") and "removed here" in page.inner_text("#connection")
            page.goto("about:blank")
        page.set_content(html[:pos] + pairing + html[pos:])
        for role in ("receive", "share"):
            page.select_option("#role", role)
            page.fill("#peer", "192.0.2.2")
            page.press("#pair-action", "Enter")
            page.wait_for_selector("#cancel-pair")
            assert page.inner_text("#connection").startswith("Pairing with") and page.is_hidden("#step")
            assert page.is_disabled("#role")
            assert page.evaluate("document.body.scrollWidth <= innerWidth")
            if args.screenshots:
                page.screenshot(path=args.screenshots / f"pairing-{role}-{width}.png")
            page.press("#cancel-pair", "Enter")
            page.wait_for_selector("#peer")
            assert page.is_enabled("#role")
            assert page.is_hidden("#cancel-pair") and page.evaluate("document.activeElement.id") == "reload-state"
        assert page.evaluate("operations") == ["enroll","cancel","request","cancel"]
        assert page.is_hidden("#remote")
        page.goto("about:blank")
        page.set_content(html[:pos] + remote + html[pos:])
        page.wait_for_selector("#remote")
        page.select_option("#remote-room", "2")
        page.fill("#remote-name", "Sofa remote")
        page.press("#remote-add", "Enter")
        page.wait_for_function('document.querySelector("#remote-result").textContent.startsWith("The controller")')
        page.press("#remote-add", "Enter")
        page.wait_for_function('document.querySelector("#remote-result").textContent.startsWith("Added Sofa remote.")')
        assert page.evaluate("asked") == [["remote", True, "2", "Sofa remote"]] * 2
        assert page.input_value("#remote-room") == page.input_value("#remote-name") == ""
        assert page.is_enabled("#remote-add") and page.evaluate("document.body.scrollWidth <= innerWidth")
        if args.screenshots:
            page.locator("#remote").screenshot(path=args.screenshots / f"remote-{width}.png")
        page.close()
        page = browser.new_page(viewport={"width": width, "height": 430})
        page.set_default_timeout(3000)
        page.set_content(html[:pos] + mock + html[pos:])
        page.wait_for_selector("#health")
        assert page.inner_text("#health") == "Annex & Studio · Encrypted · 1 connected client"
        page.press("#link summary", "Enter")
        assert "Connector device ID: 123" in page.inner_text("#link-info")
        assert page.evaluate("document.body.scrollWidth <= innerWidth")
        if args.screenshots:
            page.screenshot(path=args.screenshots / f"connected-{width}.png")
        page.press("#link summary", "Enter")
        page.evaluate('window.testStatus = "Connected. Renewal failed. Using the previous certificate until expiry. Reload this driver to retry."')
        page.press("#browse", "Enter")
        page.wait_for_function('document.querySelector("#connection").textContent.includes("Reload this driver")')
        assert page.is_visible("#pick-a") and page.evaluate("document.body.scrollWidth <= innerWidth")
        if args.screenshots:
            page.screenshot(path=args.screenshots / f"renewal-{width}.png")
        page.check("#pick-a")
        name = page.locator('input[data-field="name"]')
        name.fill("Desk")
        room = page.locator('select[data-field="room_id"]')
        room.select_option("2")
        family = page.locator('select[data-field="family"]')
        assert family.input_value() == "switch"
        family.select_option("experience")
        name.press("Tab")
        page.keyboard.press("Tab")
        page.evaluate("new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)))")
        assert family.evaluate("e => document.activeElement === e && e.getBoundingClientRect().bottom <= document.querySelector('.quick-footer').getBoundingClientRect().top")
        if args.screenshots:
            page.screenshot(path=args.screenshots / f"switch-{width}.png")
        page.press("#review", "Enter")
        assert "Experience Button" in page.inner_text("#preview")
        if args.screenshots:
            page.screenshot(path=args.screenshots / f"review-switch-{width}.png")
        page.press("#edit", "Enter")
        for attempt in range(2):
            assert family.input_value() == "experience"
            assert name.input_value() == "Desk" and room.input_value() == "2"
            page.press("#review", "Enter")
            assert page.evaluate("operations.length") == attempt
            page.press("#apply", "Enter")
            if not attempt:
                page.wait_for_function('document.querySelector("#apply-status").textContent.includes("Update C4 Extend Connector")')
                assert page.evaluate("document.body.scrollWidth <= innerWidth") and page.is_enabled("#apply")
                if args.screenshots:
                    page.screenshot(path=args.screenshots / f"prepare-{width}.png")
                page.press("#edit", "Enter")
            else:
                page.wait_for_selector("#results")
                assert page.evaluate("document.activeElement.id") == "results-title"
                assert page.evaluate("document.body.scrollWidth <= innerWidth")
                assert "Added 1 of 1" in page.inner_text("#results")
        assert page.evaluate("operations") == ["prepare:experience", "prepare:experience", "start:experience"]
        page.close()
        page = browser.new_page(viewport={"width": width, "height": 430})
        page.set_default_timeout(3000)
        batch = mock.replace('lights:[', 'lights:[{id:"b",name:"Desk",room:"Study",dims:true,control:true},')
        saved = 'window.saved = {name:"Wall",room:2,family:"switch",id:42};'
        page.set_content(html[:pos] + saved + batch + html[pos:])
        page.check("#pick-b")
        page.check("#pick-a")
        page.press("#review", "Enter")
        page.press("#apply", "Enter")
        assert "Study · Pendant → Hall · Wall" in page.inner_text("#apply-status")
        assert page.evaluate("operations") == []
        if args.screenshots:
            page.screenshot(path=args.screenshots / f"recover-edit-{width}.png")
        page.close()
        for device in (0, 42):
            page = browser.new_page(viewport={"width": width, "height": 430})
            page.set_default_timeout(3000)
            saved = 'window.saved = {name:"Pendant",room:1,family:"switch",id:%d};' % device
            page.set_content(html[:pos] + saved + mock + html[pos:])
            page.check("#pick-a")
            page.press("#review", "Enter")
            page.press("#apply", "Enter")
            page.wait_for_selector("#recover-prompt")
            assert page.evaluate("document.activeElement.value") == "cancel"
            if args.screenshots:
                page.screenshot(path=args.screenshots / f"recover-{device}-{width}.png")
            page.keyboard.press("Escape")
            page.wait_for_function("document.activeElement.id === 'edit'")
            assert page.evaluate("operations") == []
            page.press("#apply", "Enter")
            page.press("#recover-confirm", "Enter")
            page.wait_for_selector("#results")
            assert ("Setup finished" if device else "Added 1 of 1") in page.inner_text("#results")
            assert page.evaluate("operations") == ([] if device else ["prepare:switch"]) + ["start:switch"]
            page.close()
        print(width, "passed")
