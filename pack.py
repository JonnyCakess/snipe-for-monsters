#!/usr/bin/env python3
"""Pack the Rojo-style src/ tree into a Roblox place file (.rbxlx).
Rules: folder -> Folder (or ModuleScript/Script/LocalScript if it holds init*.luau),
X.server.luau -> Script, X.client.luau -> LocalScript, X.luau -> ModuleScript."""
import os, sys, itertools

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "src")
_ref = itertools.count(1)

def ref():
    return "RBX%08X" % next(_ref)

def cdata(s):
    return "<![CDATA[" + s.replace("]]>", "]]]]><![CDATA[>") + "]]>"

def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;")

def script_class(fname):
    if fname.endswith(".server.luau"): return "Script", fname[:-12]
    if fname.endswith(".client.luau"): return "LocalScript", fname[:-12]
    if fname.endswith(".luau"): return "ModuleScript", fname[:-5]
    return None, None

def item(cls, name, source=None, children="", extra=""):
    props = '<string name="Name">%s</string>' % esc(name)
    if source is not None:
        props += '<ProtectedString name="Source">%s</ProtectedString>' % cdata(source)
    return '<Item class="%s" referent="%s"><Properties>%s%s</Properties>%s</Item>\n' % (cls, ref(), props, extra, children)

def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()

def build_dir(path, name):
    entries = sorted(os.listdir(path))
    init = next((e for e in entries if e in ("init.luau", "init.server.luau", "init.client.luau")), None)
    kids = ""
    for e in entries:
        if e == init or e.startswith("."): continue
        p = os.path.join(path, e)
        if os.path.isdir(p):
            kids += build_dir(p, e)
        else:
            cls, n = script_class(e)
            if cls: kids += item(cls, n, read(p))
    if init:
        cls, _ = script_class(init)
        return item(cls, name, read(os.path.join(path, init)), kids)
    return item("Folder", name, None, kids)

def children_of(path):
    out = ""
    if not os.path.isdir(path): return out
    for e in sorted(os.listdir(path)):
        p = os.path.join(path, e)
        if os.path.isdir(p): out += build_dir(p, e)
        else:
            cls, n = script_class(e)
            if cls: out += item(cls, n, read(p))
    return out

def main(out):
    xml = ['<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n']
    xml.append(item("Workspace", "Workspace", extra='<bool name="StreamingEnabled">false</bool><float name="FallenPartsDestroyHeight">-500</float>'))
    xml.append(item("ReplicatedStorage", "ReplicatedStorage", children=children_of(os.path.join(SRC, "ReplicatedStorage"))))
    xml.append(item("ServerScriptService", "ServerScriptService", children=children_of(os.path.join(SRC, "ServerScriptService"))))
    sps = item("StarterPlayerScripts", "StarterPlayerScripts", children=children_of(os.path.join(SRC, "StarterPlayer", "StarterPlayerScripts")))
    xml.append(item("StarterPlayer", "StarterPlayer", children=sps, extra='<float name="CharacterWalkSpeed">26</float><float name="CharacterJumpPower">50</float>'))
    xml.append(item("Players", "Players", extra='<int name="MaxPlayers">6</int>'))
    xml.append("</roblox>\n")
    with open(out, "w", encoding="utf-8") as f:
        f.write("".join(xml))
    print("wrote", out)

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "SnipeForMonsters.rbxlx"))
