"""Builds "Vengeance.rbxlx" from the scripts in src/.
Run: python3 build.py   (the GitHub publish workflow runs this for you)

Layout:
  src/ReplicatedStorage/*.lua                      -> ModuleScripts in ReplicatedStorage
  src/ServerScriptService/X.server.lua             -> Script X, with src/ServerScriptService/X/*.lua inside it
  src/StarterPlayerScripts/X.client.lua            -> LocalScript X, with src/StarterPlayerScripts/X/*.lua inside it
"""
import itertools
import os
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "src")
OUT = os.path.join(ROOT, "Vengeance.rbxlx")

_ref = itertools.count(1)


def ref():
    return "RBX%08X" % next(_ref)


def cdata(text):
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def item(cls, name, source=None, children="", extra=""):
    props = '<string name="Name">%s</string>' % escape(name) + extra
    if source is not None:
        props += '<ProtectedString name="Source">%s</ProtectedString>' % cdata(source)
    return '<Item class="%s" referent="%s"><Properties>%s</Properties>%s</Item>' % (cls, ref(), props, children)


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def modules_in(folder):
    out = ""
    if os.path.isdir(folder):
        for fn in sorted(os.listdir(folder)):
            if fn.endswith(".lua"):
                out += item("ModuleScript", fn[:-4], read(os.path.join(folder, fn)))
    return out


def scripts_in(folder, suffix, cls):
    out = ""
    for fn in sorted(os.listdir(folder)):
        if fn.endswith(suffix):
            name = fn[: -len(suffix)]
            out += item(cls, name, read(os.path.join(folder, fn)), modules_in(os.path.join(folder, name)))
    return out


def main():
    rs = modules_in(os.path.join(SRC, "ReplicatedStorage"))
    sss = scripts_in(os.path.join(SRC, "ServerScriptService"), ".server.lua", "Script")
    sps = scripts_in(os.path.join(SRC, "StarterPlayerScripts"), ".client.lua", "LocalScript")
    rf_dir = os.path.join(SRC, "ReplicatedFirst")
    rf = scripts_in(rf_dir, ".client.lua", "LocalScript") if os.path.isdir(rf_dir) else ""
    body = (
        item("Workspace", "Workspace", extra='<bool name="StreamingEnabled">false</bool><float name="FallenPartsDestroyHeight">-150</float>')
        + item("ReplicatedFirst", "ReplicatedFirst", children=rf)
        + item("ReplicatedStorage", "ReplicatedStorage", children=rs)
        + item("Lighting", "Lighting", extra='<token name="Technology">3</token><bool name="GlobalShadows">true</bool><float name="ShadowSoftness">0.25</float><float name="EnvironmentDiffuseScale">0.5</float><float name="EnvironmentSpecularScale">0.5</float>')
        + item("ServerScriptService", "ServerScriptService", children=sss)
        + item("StarterPlayer", "StarterPlayer", children=item("StarterPlayerScripts", "StarterPlayerScripts", children=sps))
    )
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">' + body + "</roblox>"
    )
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(xml)
    print("Built", OUT, len(xml), "bytes")


if __name__ == "__main__":
    main()
