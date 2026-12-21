"""Builds a 3D model (.glb) for every sword, with named parts the game colours by name:
Blade, Edge (fullers / temper lines / runes / cores), Guard, Grip, Wrap, Pommel, Gem.
Also writes src/ReplicatedStorage/SwordMeshInfo.lua (each part's centre and size in sword space),
which the game uses to line the uploaded models up with the hand.
Run: python3 tools/swordgen/generate.py   (outputs store/swords/<SwordId>.glb)"""
import os, sys, json, hashlib
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np, trimesh
from geom import merge
import parts as P

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "store", "swords")

# sword id -> (blade style, blade args, guard, guard args, grip style, pommel)
D = {
    "Starter_Common": ("long", {}, "cross", {}, "wrap", "ball"),
    "Starter_Uncommon": ("falchion", {}, "cross", {"curl": 0.22}, "wrap", "kashira"),
    "Starter_Rare": ("serrated", {}, "spiked", {}, "wrap", "gem"),
    "Starter_Legendary": ("broad", {}, "wings", {}, "wrap", "gem"),
    "Starter_Godly": ("katana", {"bend": 0.34}, "tsuba", {}, "katana", "kashira"),
    "Forest_Common": ("hooked", {}, "cross", {"curl": -0.05}, "wrap", "ball"),
    "Forest_Uncommon": ("leaf", {}, "crescent", {}, "wrap", "ring"),
    "Forest_Rare": ("flamberge", {"waves": 9, "w": 0.17}, "crescent", {"rise": 0.22}, "wrap", "spike"),
    "Forest_Legendary": ("runeblade", {}, "wings", {"span": 0.62}, "wrap", "gem"),
    "Forest_Godly": ("crystal", {}, "crescent", {"span": 0.6, "rise": 0.4}, "wrap", "gem"),
    "Ocean_Common": ("scimitar", {"bend": 0.45}, "cross", {}, "wrap", "ball"),
    "Ocean_Uncommon": ("katana", {"bend": 0.22, "L": 3.3}, "tsuba", {"rx": 0.24}, "katana", "kashira"),
    "Ocean_Rare": ("serrated", {"both": True, "teeth": 11}, "cross", {"curl": 0.25}, "wrap", "spike"),
    "Ocean_Legendary": ("forked", {}, "spiked", {"span": 0.42}, "wrap", "gem"),
    "Ocean_Godly": ("greatblade", {}, "wings", {"span": 0.8, "rise": 0.5}, "wrap", "gem"),
    "Inferno_Common": ("long", {"w": 0.22}, "cross", {"curl": 0.05}, "wrap", "kashira"),
    "Inferno_Uncommon": ("flamberge", {}, "crescent", {}, "wrap", "gem"),
    "Inferno_Rare": ("hooked", {"w": 0.2}, "spiked", {}, "wrap", "spike"),
    "Inferno_Legendary": ("leaf", {"w": 0.22}, "wings", {"rise": 0.55}, "wrap", "gem"),
    "Inferno_Godly": ("greatblade", {"w": 0.46}, "spiked", {"span": 0.6}, "wrap", "spike"),
    "Frost_Common": ("rapier", {}, "basket", {}, "wrap", "ball"),
    "Frost_Uncommon": ("katana", {"bend": 0.26}, "tsuba", {}, "katana", "kashira"),
    "Frost_Rare": ("crystal", {}, "cross", {"span": 0.5}, "wrap", "gem"),
    "Frost_Legendary": ("forked", {"w": 0.24}, "wings", {"span": 0.6}, "wrap", "gem"),
    "Frost_Godly": ("runeblade", {"w": 0.28}, "wings", {"span": 0.78, "rise": 0.5}, "wrap", "gem"),
    "Shadow_Common": ("falchion", {"w": 0.12}, "cross", {"curl": -0.04}, "wrap", "ball"),
    "Shadow_Uncommon": ("energy", {}, "emitter", {}, "tech", "tech"),
    "Shadow_Rare": ("scimitar", {"bend": 0.75, "L": 3.2}, "crescent", {"rise": 0.38}, "wrap", "spike"),
    "Shadow_Legendary": ("broad", {"w": 0.36}, "spiked", {"span": 0.55}, "wrap", "gem"),
    "Shadow_Godly": ("katana", {"bend": 0.42, "L": 3.6}, "tsuba", {"rx": 0.3, "ry": 0.25}, "katana", "kashira"),
    "Celestial_Common": ("scimitar", {"bend": 0.5, "w": 0.11}, "crescent", {"span": 0.45}, "wrap", "ball"),
    "Celestial_Uncommon": ("rapier", {"L": 3.6}, "disc", {}, "wrap", "gem"),
    "Celestial_Rare": ("energy", {"bend": 0.28, "r": 0.07}, "emitter", {}, "tech", "tech"),
    "Celestial_Legendary": ("crystal", {}, "wings", {"span": 0.55}, "wrap", "gem"),
    "Celestial_Godly": ("runeblade", {"w": 0.3}, "wings", {"span": 0.85, "rise": 0.55}, "wrap", "gem"),
    "Divine_Common": ("long", {"w": 0.19}, "cross", {"curl": 0.18}, "wrap", "gem"),
    "Divine_Uncommon": ("leaf", {"w": 0.18}, "disc", {}, "wrap", "gem"),
    "Divine_Rare": ("flamberge", {"w": 0.2, "waves": 6}, "spiked", {}, "wrap", "gem"),
    "Divine_Legendary": ("broad", {"w": 0.38}, "wings", {"span": 0.9, "rise": 0.6}, "wrap", "gem"),
    "Divine_Godly": ("greatblade", {"w": 0.44, "L": 3.5}, "wings", {"span": 0.95, "rise": 0.65}, "wrap", "gem"),
}

def build(sid):
    bstyle, bargs, gstyle, gargs, gripstyle, pstyle = D[sid]
    blade, edge, L = P.BLADES[bstyle](**bargs)
    guard, ggem = P.GUARDS[gstyle](**gargs)
    grip, wrap = P.grip(gripstyle)
    pom, pgem = P.pommel(pstyle)
    gem = merge(ggem, pgem) if (ggem is not None or pgem is not None) else None
    return {"Blade": blade, "Edge": edge, "Guard": guard, "Grip": grip, "Wrap": wrap, "Pommel": pom, "Gem": gem}

def to_trimesh(m):
    # flat shading: every triangle gets its own vertices so bevels stay crisp
    v, f = m["v"], m["f"]
    tri = v[f].reshape(-1, 3)
    faces = np.arange(len(tri)).reshape(-1, 3)
    return trimesh.Trimesh(vertices=tri, faces=faces, process=False)

def main():
    os.makedirs(OUT, exist_ok=True)
    info = {}
    for sid in D:
        partsd = {k: v for k, v in build(sid).items() if v is not None}
        scene = trimesh.Scene()
        info[sid] = {}
        for name, m in partsd.items():
            tm = to_trimesh(m)
            tm.metadata["name"] = name
            scene.add_geometry(tm, node_name=name, geom_name=name)
            lo, hi = m["v"].min(0), m["v"].max(0)
            info[sid][name] = {"c": ((lo + hi) / 2).round(4).tolist(), "s": (hi - lo).round(4).tolist()}
        scene.export(os.path.join(OUT, sid + ".glb"))
    lines = ["-- Written by tools/swordgen/generate.py. Each sword model's parts: centre and size in sword", "-- space (blade +Z, hand at z = -1.5). Used to line the uploaded models up with the hand.", "return {"]
    for sid, ps in info.items():
        lines.append(f'\t["{sid}"] = {{')
        for name, d in ps.items():
            c, s = d["c"], d["s"]
            lines.append(f'\t\t{name} = {{ c = Vector3.new({c[0]}, {c[1]}, {c[2]}), s = Vector3.new({s[0]}, {s[1]}, {s[2]}) }},')
        lines.append("\t},")
    lines.append("}")
    open(os.path.join(ROOT, "src", "ReplicatedStorage", "SwordMeshInfo.lua"), "w").write("\n".join(lines) + "\n")
    print("built", len(D), "swords")

if __name__ == "__main__":
    main()
