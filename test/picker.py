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
  {id:"module",name:"Test module",room:"Workshop",kind:"relay",dims:false,control:true},
  {id:"pad",name:"Entry",room:"Porch",kind:"keypad",dims:false,control:false},
  {id:"b", name:"Reading lamp", room:"Office", dims:false, control:true},
  {id:"a", name:"Reading lamp", room:"Library", dims:true, control:true},
  {id:"c", name:"Pendant", room:"Dining", dims:true, destination:"Table", localRoom:"Kitchen", status:"Receiving events"},
  ...Array.from({length:12}, (_,i) => ({id:"d"+i,name:"Ceiling "+(i+1),room:"Study",dims:true}))
];
window.writes = [];
window.old = [
  {device:100,name:"Lamp",room:"Den",id:"x",original:"Lamp"},
  {device:110,name:"Pad",room:"Hall",issue:"keypad"},
  {device:120,name:"Fan",room:"Den",id:"y",original:"Ceiling fan",issue:"renamed",previous:"Fan"},
  {device:130,name:"Spare",room:"Den",issue:"unlisted"}
];
window.steps = [];
window.fetch = async (url,options) => {
  steps.push(options.method + " " + url.split("/api")[1]);
  const id = Number(url.split("/").pop());
  old = old.filter(row => row.device !== id);
  return {ok:true,status:200,json:async()=>({status:"Deleted"})};
};
Kit.call = async (cmd,p) => {
  if (p.action==="prepare") return {request:p.request,ready:true};
  if (cmd==="EXTEND_SETUP") {
    if (p.action==="update") { window.tries = (window.tries||0)+1; window.failedUpdate = tries<2; return {request:p.request,sent:true}; }
    if (window.refusal) return {request:p.request, address:"192.0.2.1", status:refusal};
    if (window.loseReply) { loseReply = false; return null; }
    return {request:p.request, host:42, outdated:!!window.failedUpdate};
  }
  if (p.action==="migration") return {request:p.request,revision:"first",rows:structuredClone(old),keypads:[{id:"pad",name:"Entry",room:"Porch"}]};
  if (p.action==="retire") { steps.push("retire " + p.device); return {request:p.request,ready:true}; }
  if (p.action==="migrate") {
    steps.push(p.device + " " + p.id);
    const row = old.find(row => row.device===p.device);
    if (row.stage !== "started") { row.stage = "started"; return {request:p.request,stage:"added"}; }
    Object.assign(row,{stage:"moved",online:true,issue:undefined,remaining:p.device===100 ? [] : [
      {kind:"programming",todo:"copy",device:"Pad",event:11302},{kind:"programming",todo:"copy",device:"Pad",event:11303},{kind:"link",name:"Button 1",device:"Wall"},{kind:"scene",name:"Evening"}]});
    return {request:p.request,stage:"moved"};
  }
  if (p.action==="add") {
    writes.push(p.id);
    await new Promise(resolve=>setTimeout(resolve,80));
    if (writes.length===2) return {request:p.request,error:"Check the driver package and room."};
    fixture.find(r=>r.id===p.id).destination=p.name;
    return {request:p.request,added:true,name:p.name};
  }
  return {request:p.request,revision:"first",legacy:old.length,lights:fixture,rooms:[{id:1,name:"Library"},{id:2,name:"Study"}]};
};
Kit.follow=()=>({open:async()=>true,call:Kit.call});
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
        # A lost reply says nothing about the update, so the message stays.
        page.evaluate("window.loseReply = true; window.tries = -1")
        page.click("#update-devices")
        page.wait_for_function("document.querySelector('#connection').textContent.startsWith('No reply') && !document.querySelector('#update-devices').disabled")
        assert page.is_visible("#outdated")
        page.evaluate("window.tries = 0")
        for tries in (1, 2):
            page.click("#update-devices")
            page.wait_for_function(f"tries === {tries} && !document.querySelector('#browse').disabled")
            assert page.is_hidden("#outdated") == (tries == 2)
        page.wait_for_selector("#pick-a")
        page.select_option("#setup-kind", "relay")
        assert page.locator("#choice-rows tr").count() == 2
        page.check("#pick-module")
        page.select_option('#choice-rows select[data-field="room_id"]', "2")
        page.check("#pick-ext")
        page.select_option('#choice-rows tr[data-choice="ext"] select[data-field="room_id"]', "2")
        snap("ports")
        page.click("#review")
        assert "4 relay outputs · 4 contact inputs" in page.inner_text("#preview-rows")
        assert "These relays switch real equipment" in page.inner_text("#review-detail")
        assert "Workshop · Test module → Study · Test module · Relay" in page.inner_text("#preview-rows")
        snap("relay")
        page.click("#edit")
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
        assert "Read only" not in page.inner_text("#preview-rows")
        snap("review")
        page.click("#edit")
        page.click("#review")
        assert not page.evaluate("writes")
        page.evaluate('document.querySelector("#apply").click();document.querySelector("#apply").click()')
        page.wait_for_selector("#results")
        snap("partial")
        assert page.evaluate("writes") == ["a","b"]
        page.click("#back")
        page.wait_for_selector("#name-b")
        assert page.input_value("#name-b")=="Lamp" and not page.is_visible("#pick-a")
        page.click("#review")
        page.click("#apply")
        page.wait_for_selector("#results")
        assert page.evaluate("writes") == ["a","b","b"]
        page.click("#back")
        page.click("#migrate-open")
        page.wait_for_selector("#migrate-rows li")
        picks = page.locator("#migrate-rows input")
        assert [box.is_checked() for box in picks.all()] == [True, False, False]
        assert page.is_disabled("#migrate-apply")
        assert "The old driver knew it as Fan" in page.inner_text("#migrate-rows")
        page.select_option("#migrate-rows select", "pad")
        page.uncheck("#migrate-rows input >> nth=0")
        page.click("#migrate-refresh")
        page.wait_for_function("!document.querySelector('#migrate-refresh').disabled")
        assert [box.is_checked() for box in picks.all()] == [False, True, False], "a refresh keeps the installer's choices"
        assert page.input_value("#migrate-rows select") == "pad"
        page.check("#migrate-rows input >> nth=0")
        page.check("#migrate-backup")
        snap("migrate")
        assert page.is_hidden("#migrate-remove")
        page.click("#migrate-apply")
        page.wait_for_function("document.querySelector('#migrate-status').textContent.startsWith('Replaced 2 of 2.')")
        assert page.evaluate("steps") == ["100 x", "100 x", "110 pad", "110 pad"]
        assert "Programming on Pad (old): copy the script to the new device, or delete it if you don’t need it (2 times)" in page.inner_text("#migrate-rows")
        # Without the controller's session the installer deletes the old device in Composer.
        assert page.is_hidden("#migrate-remove") and "Lamp (old)” in Composer" in page.inner_text("#migrate-rows")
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
        page.wait_for_selector("#peer")
        assert page.inner_text("#connection").startswith("Den is already paired with that controller. Use that Connector. Start here")
        snap("refused")
        page.evaluate("window.refusal = 'Not paired'")
        page.click("#reload-state")
        page.wait_for_function("document.querySelector('#connection').textContent.startsWith('Start here')")
        assert not errors, errors
        page.close()
