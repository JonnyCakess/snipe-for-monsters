#!/usr/bin/env python3
"""Carry the 3D models a user already imported in Studio over into a freshly packed place file, so they need no new import.
usage: merge_models.py <fresh.rbxlx> <saved.rbxlx> <out.rbxlx> [species ids to leave out, comma separated]
Models already uploaded to Roblox are plain asset links in the saved file. Only the imported "Scene" models are taken, no scripts."""
import re, sys
import lxml.etree as E

fresh, saved, out = sys.argv[1:4]
skip = {"S%03d" % int(x) for x in sys.argv[4].split(",")} if len(sys.argv) > 4 and sys.argv[4] else set()
P = E.XMLParser(huge_tree=True, strip_cdata=False, remove_blank_text=False, resolve_entities=False, no_network=True)
A, B = E.parse(fresh, P).getroot(), E.parse(saved, P).getroot()
name = lambda i: i.findtext("Properties/string[@name='Name']") or ""
ws = lambda r: next(i for i in r.findall("Item") if i.get("class") == "Workspace")
OK = {"Model", "MeshPart", "SurfaceAppearance", "Bone"}
kept, dropped, used, other = {}, set(), set(), set()
for scene in ws(B).findall("Item"):
    if scene.get("class") != "Model": continue
    for k in scene.findall("Item"):
        m = re.match(r"SFM_([MGDEP])_(S\d+)?", name(k))
        if m and m.group(2) in skip:
            dropped.add(m.group(2)); scene.remove(k); continue
        if m: kept[m.group(1)] = kept.get(m.group(1), 0) + 1
    for i in list(scene.iter("Item")):
        if i.get("class") not in OK:
            other.add(i.get("class")); i.getparent().remove(i)
    for i in list(scene.iter("Item")): # shells left empty
        if i is not scene and i.get("class") == "Model" and i.find("Item") is None: i.getparent().remove(i)
    if not scene.findall("Item"): continue
    for n in scene.iter("Item"): n.set("referent", "IMP" + n.get("referent"))
    for r in scene.iter("Ref"):
        if r.text and r.text != "null": r.text = "IMP" + r.text
    used |= {s.text for s in scene.iter("SharedString") if s.text}
    ws(A).append(scene)
ss = B.find("SharedStrings")
if ss is not None:
    dst = E.SubElement(A, "SharedStrings")
    for s in ss.findall("SharedString"):
        if s.get("md5") in used: dst.append(s)
    assert {s.get("md5") for s in dst} >= used, "missing shared strings"
E.ElementTree(A).write(out, encoding="utf-8", xml_declaration=False)
print("kept", kept, "left out", sorted(dropped), "removed classes", other)
