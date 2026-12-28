#!/usr/bin/env python3
"""PROJECT TITAN: Studio's importer hangs all bones of a pack under one RootPart. This moves them into their own monster's MeshPart,
takes the old bone-less mesh of that monster out (its far-away copy _LO stays, lined up with the new one) and drops the importer's leftovers.
usage: python3 -I tools/titan/place.py saved_by_studio.rbxlx out.rbxlx"""
import sys, re, copy
import numpy as np
import lxml.etree as E
src, out = sys.argv[1:3]
t = E.parse(src, E.XMLParser(huge_tree=True, strip_cdata=False, resolve_entities=False, no_network=True)); r = t.getroot()
nm = lambda i: i.findtext("Properties/string[@name='Name']") or ""
KEYS = ["X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"]
def cf(i):
    c = i.find("Properties/CoordinateFrame[@name='CFrame']"); v = [float(c.findtext(k)) for k in KEYS]; M = np.eye(4); M[:3, 3] = v[:3]; M[:3, :3] = np.reshape(v[3:], (3, 3)); return M
def setcf(i, M):
    c = i.find("Properties/CoordinateFrame[@name='CFrame']")
    for k, v in zip(KEYS, [*M[:3, 3], *M[:3, :3].ravel()]): c.find(k).text = repr(float(v))
def basis(m):   # origin, unit and turn an import has, from its three markers
    o, f, u = (cf(m[k])[:3, 3] for k in ("MO", "MF", "MU")); L, U = f - o, u - o; n = np.linalg.norm(L); L, U = L / n, U / np.linalg.norm(U)
    M = np.eye(4); M[:3, 0] = np.cross(L, U); M[:3, 1] = U; M[:3, 2] = -L; M[:3, 3] = o; return M, n
ws = next(i for i in r.findall("Item") if i.get("class") == "Workspace")
def parts(root):
    d = {}
    for i in root.iter("Item"):
        m = i.get("class") == "MeshPart" and re.match(r"SFM_M_(S\d{3})_.+?(?:_(MO|MF|MU|LO))?$", nm(i))
        if m: d.setdefault(m.group(1), {})[m.group(2) or "body"] = i
    return d
packs = [i for i in ws.findall("Item") if i.get("class") == "Model" and i.find("Item[@class='Part']/Item[@class='Bone']") is not None]
old = {}
for i in ws.findall("Item"):
    if i not in packs:
        for s, d in parts(i).items():
            if d.get("body") is not None and d["body"].find(".//Item[@class='Bone']") is None: old[s] = d
done, warn = [], []
for p in packs:
    root = p.find("Item[@class='Part']"); R = cf(root); tops = {nm(b)[:4]: b for b in root.findall("Item") if b.get("class") == "Bone"}; new = parts(p)
    for s, d in sorted(new.items()):
        if s not in tops or set(d) < {"body", "MO", "MF", "MU"}: warn.append(s); continue
        body, bone = d["body"], tops[s]
        for i in d.values():
            for j in i.findall("Item"): i.remove(j)          # Motor6D
            i.find("Properties/bool[@name='Anchored']").text = "true"
        setcf(bone, np.linalg.inv(cf(body)) @ R @ cf(bone)); root.remove(bone); body.append(bone)
        if s in old:
            o = old[s]
            if "LO" in o:
                (Bn, un), (Bo, uo) = basis(d), basis(o); L = np.linalg.inv(Bo) @ cf(o["LO"]); L[:3, 3] *= un / uo; setcf(o["LO"], Bn @ L)
                if abs(un / uo - 1) > 1e-3:
                    for c in o["LO"].find("Properties/Vector3[@name='size']"): c.text = repr(float(c.text) * un / uo)
            for k, i in o.items():
                if k != "LO": i.getparent().remove(i)
        done.append(s)
    for i in p.findall("Item"):
        if i.get("class") != "MeshPart": p.remove(i)
    for x in p.findall("Properties/Ref"): x.text = "null"
    for i in p.iter("Item"):
        for x in i.findall("Properties/Ref"): x.text = "null"
t.write(out, encoding="utf-8", xml_declaration=False)
print(len(done), "monsters with bones:", " ".join(done[:8]), "..." if len(done) > 8 else "", "| not found:", warn, "| without an old copy:", [s for s in done if s not in old])
