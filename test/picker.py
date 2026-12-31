"""Run against the packaged Connector using only synthetic setup replies."""
from pathlib import Path
import sys
import zipfile

from playwright.sync_api import sync_playwright

with zipfile.ZipFile(sys.argv[1]) as package:
    html = package.read("www/html/index.html").decode()

mock = """
const fixture = [
  {id:"ext",name:"Workshop I/O",room:"Workshop",kind:"extender",dims:false,control:true},
  {id:"z2",name:"Theater I/O",room:"Workshop",kind:"z2io",dims:false,control:true},
  {id:"door",name:"Side door",room:"Workshop",kind:"sensor",dims:false,control:false},
  {id:"gate",name:"Fireplace",fireplace:true,room:"Workshop",kind:"single-relay",dims:false,control:true},
  {id:"attic",name:"Attic fan",room:"Workshop",kind:"fan-4-reverse",dims:false,control:true},
  {id:"shade",name:"Window shade",room:"Workshop",kind:"blind",dims:false,control:true},
  {id:"vent",name:"Vent",room:"Workshop",kind:"fan-1",dims:false,control:true},
  {id:"breeze",name:"Ceiling fan",room:"Workshop",kind:"fan-3",dims:false,control:true},
  {id:"strip",name:"Light strip",room:"Workshop",kind:"color",dims:true,control:true},
  {id:"module",name:"Test module",room:"Workshop",kind:"relay",dims:false,control:true},
  {id:"pad",name:"Entry",room:"Porch",kind:"keypad",dims:false,control:false},
  {id:"b", name:"Reading lamp", room:"Office", dims:false, control:true},
  {id:"a", name:"Reading lamp", room:"Library", dims:true, control:true},
  {id:"c", name:"Pendant", room:"Dining", dims:true, destination:"Table", localRoom:"Kitchen", status:"Receiving events"},
  ...Array.from({length:12}, (_,i) => ({id:"d"+i,name:"Ceiling "+(i+1),room:"Study",dims:true}))
];
window.writes = [];
window.old = [
  {device:100,name:"Lamp",room:"Den",id:"x",original:"Lamp",setting:{"Power on speed":"Previous speed"}},
  {device:110,name:"Pad",room:"Hall",issue:"keypad"},
  {device:120,name:"Fan",room:"Den",id:"y",original:"Ceiling fan",issue:"renamed",previous:"Fan",setting:{"Power on speed":"Preset speed"}},
  {device:130,name:"Spare",room:"Den",issue:"unlisted"}
];
window.steps = [];
window.fetch = async (url,options) => {
  steps.push(options.method + " " + url.split("/api")[1]);
  const id = Number(url.split("/").pop());
  old = old.filter(row => row.device !== id);
  return {ok:true,status:200,json:async()=>({status:"Deleted"})};
};
window.replies = {};
window.advance = () => {
  const item = queue[list.index-1], shown = list.items[list.index-1];
  if (list.kind==="add") {
    writes.push(item.id);
    if (writes.length===2) { shown.problem = "Check the driver package and room."; list.failed = 1; list.running = false; return; }
    fixture.find(r=>r.id===item.id).destination=item.name;
  } else {
    steps.push(list.step + " " + item.device + " " + item.id);
    const row = old.find(row => row.device===item.device);
    if (list.step===1) row.stage = "started";
    else Object.assign(row,{stage:"moved",old:row.name + " (old driver " + row.device + ")",online:true,issue:undefined,remaining:item.device===100 ? [] : [
      {kind:"programming",todo:"copy",device:"Pad",event:11302},{kind:"programming",todo:"copy",device:"Pad",event:11303},{kind:"link",name:"Button 1",device:"Wall"},{kind:"scene",name:"Evening"}]});
  }
  shown.steps = list.step;
  if (list.index < list.total) list.index++;
  else if (list.step < list.steps) { list.step++; list.index = 1; }
  else list.running = false;
  list.left = 40;
  list.done = list.items.filter(item => item.steps===list.steps).length;
};
Kit.call = async (cmd,p,reply) => {
  replies[cmd] = reply;
  if (cmd==="EXTEND_CONTROLLERS") return {request:p.request, controllers:window.nearby};
  if (p.action==="prepare") return {request:p.request,ready:true};
  if (cmd==="EXTEND_SETUP") {
    if (p.action==="update") { window.tries = (window.tries||0)+1; window.failedUpdate = tries<2; return {request:p.request,sent:true}; }
    if (p.action==="enroll") { window.enrolled = p.address; return {request:p.request,sent:true}; }
    if (window.refusal) return {request:p.request, address:"192.0.2.1", status:refusal};
    if (window.loseReplies) { loseReplies--; return null; }
    return {request:p.request, ready:true, outdated:!!window.failedUpdate};
  }
  if (p.action==="migration") return {request:p.request,revision:"first",rows:structuredClone(old),keypads:[{id:"pad",name:"Entry",room:"Porch"}]};
  if (p.action==="retire") { steps.push("retire " + p.device); return {request:p.request,ready:true}; }
  // The driver goes through the list by itself.
  if (p.action==="start") {
    window.list = {kind:p.kind,running:true,step:1,steps:p.kind==="add" ? 1 : 2,index:1,total:p.items.length,done:0,left:p.kind==="add" ? 20 : 170,
      items:p.items.map(item => ({id:item.id,name:item.label}))};
    window.queue = p.items;
    // The driver pushes its state after every device.
    const own = list, going = setInterval(() => {
      if (window.list !== own || !own.running) return clearInterval(going);
      if (window.hold) return;
      advance();
      Kit.deliver("EXTEND_BATCH", {batch:structuredClone(own)});
    }, 200);
    return {request:p.request,batch:structuredClone(list)};
  }
  if (p.action==="dismiss") { delete window.list; return {request:p.request,dismissed:true}; }
  if (p.action==="batch") {
    return {request:p.request,batch:structuredClone(list)};
  }
  return {request:p.request,revision:"first",batch:structuredClone(window.list),legacy:old.length,lights:fixture,seconds:{add:10,replace:20},rooms:[{id:1,name:"Library"},{id:2,name:"Study"}]};
};
"""
marker = "Kit.connectDriver({onConnect:"
assert html.count(marker) == 1
with sync_playwright() as pl:
    browser = pl.chromium.launch()
    for width in [355, 690]:
        page = browser.new_page(viewport={"width": width, "height": 430})
        errors = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.set_default_timeout(3000)
        page.route("https://page.test/*", lambda route: route.fulfill(content_type="text/html", body=html.replace(marker, mock + marker)))
        page.goto("https://page.test/")
        page.wait_for_selector("#pick-a")
        assert page.evaluate("new Set(Array.from(document.querySelectorAll('[id]'), e => e.id)).size === document.querySelectorAll('[id]').length")
        def snap(name):
            assert page.evaluate("document.body.scrollWidth <= innerWidth")
            if len(sys.argv) > 2:
                page.screenshot(path=Path(sys.argv[2]) / f"{name}-{width}.png")
        assert page.locator("#choice-rows tr").first.get_attribute("data-choice") == "a"
        snap("list")
        assert page.is_hidden("#outdated")
        page.evaluate("window.failedUpdate = true")
        page.click("#browse")
        page.wait_for_selector("#update-devices:enabled")
        snap("outdated")
        # No reply to any attempt says nothing about the update, so the message stays.
        page.evaluate("window.loseReplies = 4; window.tries = -1")
        page.click("#update-devices")
        page.wait_for_function("document.querySelector('#connection').textContent.startsWith('No reply') && !document.querySelector('#update-devices').disabled")
        assert page.is_visible("#outdated")
        page.evaluate("window.tries = 0")
        for tries in (1, 2):
            page.click("#update-devices")
            page.wait_for_function(f"tries === {tries} && !document.querySelector('#browse').disabled")
            assert page.is_hidden("#outdated") == (tries == 2)
        page.wait_for_selector("#pick-a")
        for kind, names in (("color", ["Color light"]), ("blind", ["Blind"]), ("fan", ["4-speed reversible fan", "3-speed fan", "On/off fan"])):
            page.select_option("#setup-kind", kind)
            rows = page.locator("#choice-rows tr")
            assert rows.count() == len(names)
            for index, name in enumerate(names):
                assert name in rows.nth(index).inner_text(), rows.nth(index).inner_text()
            snap(kind)
        page.select_option("#setup-kind", "relay")
        assert page.locator("#choice-rows tr").count() == 5
        for choice in ("module", "door", "gate"):
            page.check("#pick-" + choice)
            page.select_option(f'#choice-rows tr[data-choice="{choice}"] select[data-field="room_id"]', "2")
        page.check("#pick-ext")
        page.select_option('#choice-rows tr[data-choice="ext"] select[data-field="room_id"]', "2")
        page.check("#pick-z2")
        page.select_option('#choice-rows tr[data-choice="z2"] select[data-field="room_id"]', "2")
        snap("ports")
        page.click("#review")
        assert "4 relay outputs · 4 contact inputs" in page.inner_text("#preview-rows")
        assert "Theater I/O · Z2IO · Up to 2 relay outputs and 5 contact inputs · 2 IR outputs · Temperature and humidity" in page.inner_text("#preview-rows")
        assert "These relays switch real equipment" in page.inner_text("#review-detail")
        assert "Workshop · Test module → Study · Test module · Relay module" in page.inner_text("#preview-rows")
        assert "Study · Side door · Contact sensor · Open or closed" in page.inner_text("#preview-rows")
        assert "Study · Fireplace · Relay · Fireplace Switch · C4-FS1-Z" in page.inner_text("#preview-rows")
        assert "Read only" not in page.inner_text("#preview-rows")
        snap("relay")
        page.click("#edit")
        assert page.locator('#choice-rows select[data-field="family"]').count() == 1
        page.click("#clear")
        page.check("#pick-gate")
        page.select_option('#choice-rows [data-field="room_id"]', "2")
        choice = page.locator('#choice-rows select[data-field="family"]')
        assert choice.input_value() == "single-relay"
        choice.focus()
        choice.press("e")
        assert choice.input_value() == "experience"
        snap("button-choice")
        page.click("#review")
        assert "Experience Button · Fireplace Switch · C4-FS1-Z · Navigator button" in page.inner_text("#preview-rows")
        assert "These relays switch real equipment" in page.inner_text("#review-detail")
        snap("button-review")
        page.click("#edit")
        assert choice.input_value() == "experience"
        page.click("#clear")
        page.select_option("#setup-kind", "keypad")
        assert page.locator("#choice-rows tr").count() == 1
        page.check("#pick-pad")
        page.select_option('#choice-rows select[data-field="room_id"]', "2")
        snap("keypad")
        page.click("#review")
        assert "Porch · Entry → Study · Entry · Keypad" in page.inner_text("#preview-rows")
        assert "These relays" not in page.inner_text("#review-detail")
        snap("keypad-review")
        page.click("#edit")
        page.click("#clear")
        page.select_option("#setup-kind", "")
        page.click("#toggle-existing")
        assert page.is_disabled("#pick-c")
        snap("mapped")
        page.click("#toggle-existing")
        page.fill("#search","lamp")
        page.press("#pick-a","Space")
        page.fill("#name-a","Desk")
        page.select_option("#setup-kind","switch")
        page.check("#pick-b")
        assert page.is_disabled("#review")
        page.select_option("#bulk-room","1")
        page.click("#assign-room")
        page.fill("#name-b","Desk")
        assert page.is_disabled("#review")
        page.fill("#name-b","Lamp")
        page.select_option("#setup-kind","")
        page.click("#browse")
        page.wait_for_selector("#name-a")
        assert page.input_value("#name-a") == "Desk"
        snap("selected")
        page.click("#review")
        assert "Office" in page.inner_text("#preview-rows")
        assert "This takes about a minute for 2 devices." in page.inner_text("#review-detail")
        assert "Read only" not in page.inner_text("#preview-rows")
        snap("review")
        page.click("#edit")
        page.click("#review")
        assert not page.evaluate("writes")
        page.evaluate('document.querySelector("#apply").click();document.querySelector("#apply").click()')
        page.wait_for_selector("#results", timeout=8000)
        snap("partial")
        assert "Could not add · " in page.inner_text("#result-rows")
        assert page.evaluate("writes") == ["a","b"]
        page.click("#back")
        page.wait_for_selector("#name-b")
        assert page.input_value("#name-b")=="Lamp" and not page.is_visible("#pick-a")
        page.click("#review")
        page.click("#apply")
        page.wait_for_selector("#results", timeout=8000)
        assert page.evaluate("writes") == ["a","b","b"]
        page.click("#back")
        # The offer is there only while the project has legacy devices.
        assert page.is_visible("#migrate-offer")
        page.evaluate("window.kept = old; window.old = []")
        page.click("#browse")
        page.wait_for_function("!document.querySelector('#browse').disabled")
        assert page.is_visible("#picker") and page.is_hidden("#migrate-offer")
        page.evaluate("window.old = kept")
        page.click("#browse")
        page.wait_for_selector("#migrate-open")
        page.click("#migrate-open")
        page.wait_for_selector("#migrate-rows li")
        picks = page.locator("#migrate-rows input")
        assert [box.is_checked() for box in picks.all()] == [True, False, False]
        assert page.is_disabled("#migrate-apply")
        assert "The old driver knew it as Fan" in page.inner_text("#migrate-rows")
        assert "Power on speed will be set to Preset speed." in page.inner_text("#migrate-rows")
        page.select_option("#migrate-rows select", "pad")
        page.uncheck("#migrate-rows input >> nth=0")
        page.click("#migrate-refresh")
        page.wait_for_function("!document.querySelector('#migrate-refresh').disabled")
        assert [box.is_checked() for box in picks.all()] == [False, True, False], "a refresh keeps the installer's choices"
        assert page.input_value("#migrate-rows select") == "pad"
        page.check("#migrate-rows input >> nth=0")
        page.check("#migrate-backup")
        assert page.inner_text("#migrate-time").startswith("This takes about a minute for 2 devices. Composer opens each new device as it is added")
        snap("migrate")
        assert page.is_hidden("#migrate-remove")
        page.evaluate("window.hold = true")
        page.click("#migrate-apply")
        page.wait_for_selector("#setup-progress")
        assert page.inner_text("#setup-progress-status") == "Adding 1 of 2: Den · Lamp… About 3 minutes left."
        page.evaluate("advance();advance()")
        # Composer closes the page when it selects a new device. A page that opens later shows the list again.
        page.evaluate("document.querySelector('#browse').onclick()")
        page.wait_for_function("document.querySelector('#setup-progress-status').textContent.startsWith('Moving scenes and links, 1 of 2: Den · Lamp')")
        assert page.is_visible("#setup-progress") and page.is_hidden("#picker") and page.is_hidden("#migrate-offer")
        snap("batch")
        # A push that was lost is made up for by asking.
        page.evaluate("advance()")
        page.wait_for_function("document.querySelector('#setup-progress-status').textContent.startsWith('Moving scenes and links, 2 of 2')", timeout=8000)
        page.evaluate("window.hold = false")
        page.wait_for_function("document.querySelector('#migrate-status').textContent.startsWith('Replaced 2 of 2.')", timeout=8000)
        assert page.evaluate("steps") == ["1 100 x", "1 110 pad", "2 100 x", "2 110 pad"]
        assert "Programming on Pad (old driver 110): copy the script to the new device, or delete it if you don’t need it (2 times)" in page.inner_text("#migrate-rows")
        assert "Power on speed was set to Previous speed." in page.inner_text("#migrate-rows")
        # Without the controller's session the installer deletes the old device in Composer.
        assert page.is_hidden("#migrate-remove") and "Lamp (old driver 100)” in Composer" in page.inner_text("#migrate-rows")
        snap("migrated")
        page.evaluate("history.replaceState(null,'','?apitoken=fixture');Object.defineProperty(Kit,'apiHost',{value:'192.0.2.1'})")
        page.click("#migrate-refresh")
        page.click("#migrate-remove")
        snap("migrate-remove")
        assert "Remove 1 old device?" == page.inner_text("#remove-title")
        page.click("#remove-confirm")
        page.wait_for_function("document.querySelector('#migrate-status').textContent.startsWith('Removed 1 of 1.')")
        assert page.evaluate("steps.slice(4)") == ["retire 100", "DELETE /v1/items/100"]
        # A pairing that was refused says why, above the form to start again.
        page.evaluate("window.refusal = 'Den is already paired with that controller. Use that Connector.'")
        page.click("#migrate-back")
        # Nothing was discovered, so the address is typed.
        page.wait_for_selector("#peer")
        assert page.is_hidden("#peer-found")
        assert page.inner_text("#connection").startswith("Den is already paired with that controller. Use that Connector. The project")
        snap("refused")
        page.evaluate("window.refusal = 'Not paired'")
        page.click("#reload-state")
        page.wait_for_function("document.querySelector('#connection').textContent.startsWith('Install C4 Extend')")
        page.evaluate("window.nearby = [{model:'CORE1',address:'192.0.2.3'},{model:'HC800',address:'192.0.2.4'}]")
        page.click("#reload-state")
        page.wait_for_selector("#peer-list")
        assert page.locator("#peer-list option").all_inner_texts() == ["Choose a controller", "CORE1 · 192.0.2.3", "HC800 · 192.0.2.4", "Enter an address…"]
        assert page.is_hidden("#peer")
        # A reply goes to every request waiting for its name, so the search has its own.
        assert page.evaluate("replies.EXTEND_CONTROLLERS && replies.EXTEND_CONTROLLERS !== replies.EXTEND_SETUP")
        page.select_option("#peer-list", "192.0.2.4")
        snap("controllers")
        page.click("#pair-action")
        page.wait_for_function("window.enrolled === '192.0.2.4' && !document.querySelector('#peer-list').disabled")
        assert page.input_value("#peer-list") == "192.0.2.4"
        page.select_option("#peer-list", "manual")
        page.fill("#peer", "192.0.2.9")
        snap("manual")
        page.click("#pair-action")
        page.wait_for_function("window.enrolled === '192.0.2.9' && !document.querySelector('#peer-list').disabled")
        assert page.input_value("#peer") == "192.0.2.9" and page.is_visible("#peer")
        page.select_option("#peer-list", "192.0.2.3")
        assert page.is_hidden("#peer")
        assert not errors, errors
        page.close()
    # A busy controller: the first answers are lost, then one arrives late. The page says why it waits and shows a
    # running list as soon as the driver pushes it.
    busy = """
      const answer = Kit.call;
      window.asked = [];
      Kit.call = async (cmd,p,reply) => {
        if (cmd !== "EXTEND_SETUP") return answer(cmd,p,reply);
        asked.push(p.request);
        if (asked.length === 1) return null;
        if (asked.length === 2) return {request:"earlier"};
        await new Promise(done => { window.release = done; });
        return answer(cmd,p,reply);
      };
    """
    page = browser.new_page(viewport={"width": 690, "height": 430})
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.route("https://page.test/*", lambda route: route.fulfill(content_type="text/html", body=html.replace(marker, mock + busy + marker)))
    page.goto("https://page.test/")
    page.wait_for_function("document.querySelector('#connection').textContent.startsWith('The controller is busy')", timeout=12000)
    page.wait_for_function("!!window.release")
    assert page.evaluate("asked.length === 3 && new Set(asked).size === 1"), "a read keeps its request ID"
    page.evaluate("""window.list = {kind:"replace",running:true,step:1,steps:2,index:2,total:3,done:0,left:50,items:[{id:1,name:"A"},{id:2,name:"B"},{id:3,name:"C"}]};
      Kit.deliver("EXTEND_BATCH", {batch:structuredClone(list)})""")
    assert page.is_visible("#setup-progress") and page.inner_text("#setup-progress-status").startswith("Adding 2 of 3: B…")
    if len(sys.argv) > 2:
        page.screenshot(path=Path(sys.argv[2]) / "busy.png")
    # The page's own question fails after 5 seconds. A later push still shows.
    page.wait_for_timeout(5500)
    page.evaluate("Object.assign(list,{index:3}); Kit.deliver('EXTEND_BATCH', {batch:structuredClone(list)})")
    assert page.inner_text("#setup-progress-status").startswith("Adding 3 of 3: C…")
    # A list that ends meanwhile waits for the page's own answer.
    page.evaluate("Object.assign(list,{running:false,step:2,done:3}); list.items.forEach(item => { item.steps = 2; }); Kit.deliver('EXTEND_BATCH', {batch:structuredClone(list)})")
    page.evaluate("release()")
    page.wait_for_function("document.querySelector('#migrate-status').textContent.startsWith('Replaced 3 of 3.')")
    assert not errors, errors
    page.close()
