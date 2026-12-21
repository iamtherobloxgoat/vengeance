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
    "Starter_Common": ('long', {'w': 0.16}, 'cross', {'span': 0.42}, 'wrap', 'ball'),
    "Starter_Uncommon": ('falchion', {'w': 0.11}, 'cross', {'span': 0.4, 'curl': 0.18}, 'wrap', 'kashira'),
    "Starter_Rare": ('katana', {'bend': 0.2, 'w': 0.09}, 'tsuba', {'rx': 0.2, 'ry': 0.17}, 'katana', 'kashira'),
    "Starter_Legendary": ('scimitar', {'bend': 0.35, 'w': 0.1}, 'crescent', {'span': 0.36, 'rise': 0.18}, 'wrap', 'gem'),
    "Starter_Godly": ('katana', {'bend': 0.32, 'L': 3.5, 'w': 0.095}, 'tsuba', {'rx': 0.22, 'ry': 0.18}, 'katana', 'kashira'),
    "Forest_Common": ('long', {'w': 0.15}, 'cross', {'span': 0.4, 'curl': 0.06}, 'wrap', 'ball'),
    "Forest_Uncommon": ('leaf', {'w': 0.15}, 'crescent', {'span': 0.34, 'rise': 0.16}, 'wrap', 'ring'),
    "Forest_Rare": ('scimitar', {'bend': 0.4, 'w': 0.1}, 'cross', {'span': 0.38, 'curl': 0.16}, 'wrap', 'spike'),
    "Forest_Legendary": ('katana', {'bend': 0.25, 'w': 0.09}, 'tsuba', {'rx': 0.2, 'ry': 0.2}, 'katana', 'kashira'),
    "Forest_Godly": ('katana', {'bend': 0.38, 'L': 3.6, 'w': 0.095}, 'tsuba', {'rx': 0.23, 'ry': 0.19}, 'katana', 'kashira'),
    "Ocean_Common": ('falchion', {'w': 0.11}, 'cross', {'span': 0.4}, 'wrap', 'ball'),
    "Ocean_Uncommon": ('katana', {'bend': 0.22, 'L': 3.3, 'w': 0.09}, 'tsuba', {'rx': 0.2, 'ry': 0.17}, 'katana', 'kashira'),
    "Ocean_Rare": ('rapier', {}, 'basket', {}, 'wrap', 'ball'),
    "Ocean_Legendary": ('scimitar', {'bend': 0.5, 'w': 0.1}, 'crescent', {'span': 0.36, 'rise': 0.2}, 'wrap', 'gem'),
    "Ocean_Godly": ('energy', {'bend': 0.2, 'r': 0.06}, 'emitter', {}, 'tech', 'tech'),
    "Inferno_Common": ('long', {'w': 0.16}, 'cross', {'span': 0.42, 'curl': 0.04}, 'wrap', 'kashira'),
    "Inferno_Uncommon": ('scimitar', {'bend': 0.45, 'w': 0.11}, 'cross', {'span': 0.38, 'curl': 0.2}, 'wrap', 'gem'),
    "Inferno_Rare": ('katana', {'bend': 0.3, 'w': 0.09}, 'tsuba', {'rx': 0.2, 'ry': 0.17}, 'katana', 'kashira'),
    "Inferno_Legendary": ('long', {'w': 0.17, 'L': 3.4}, 'wings', {'span': 0.42, 'rise': 0.24}, 'wrap', 'gem'),
    "Inferno_Godly": ('katana', {'bend': 0.36, 'L': 3.6, 'w': 0.095}, 'tsuba', {'rx': 0.23, 'ry': 0.19}, 'katana', 'kashira'),
    "Frost_Common": ('rapier', {}, 'basket', {}, 'wrap', 'ball'),
    "Frost_Uncommon": ('katana', {'bend': 0.26, 'w': 0.09}, 'tsuba', {'rx': 0.2, 'ry': 0.17}, 'katana', 'kashira'),
    "Frost_Rare": ('long', {'w': 0.15, 'L': 3.4}, 'cross', {'span': 0.42, 'curl': 0.12}, 'wrap', 'gem'),
    "Frost_Legendary": ('rapier', {'L': 3.9}, 'disc', {}, 'wrap', 'gem'),
    "Frost_Godly": ('energy', {'r': 0.06}, 'emitter', {}, 'tech', 'tech'),
    "Shadow_Common": ('falchion', {'w': 0.11}, 'cross', {'span': 0.38, 'curl': -0.04}, 'wrap', 'ball'),
    "Shadow_Uncommon": ('energy', {'r': 0.06}, 'emitter', {}, 'tech', 'tech'),
    "Shadow_Rare": ('katana', {'bend': 0.4, 'w': 0.09}, 'tsuba', {'rx': 0.2, 'ry': 0.17}, 'katana', 'kashira'),
    "Shadow_Legendary": ('scimitar', {'bend': 0.6, 'w': 0.11}, 'crescent', {'span': 0.36, 'rise': 0.22}, 'wrap', 'spike'),
    "Shadow_Godly": ('katana', {'bend': 0.42, 'L': 3.6, 'w': 0.095}, 'tsuba', {'rx': 0.24, 'ry': 0.2}, 'katana', 'kashira'),
    "Celestial_Common": ('scimitar', {'bend': 0.5, 'w': 0.1}, 'crescent', {'span': 0.34, 'rise': 0.16}, 'wrap', 'ball'),
    "Celestial_Uncommon": ('rapier', {'L': 3.6}, 'disc', {}, 'wrap', 'gem'),
    "Celestial_Rare": ('energy', {'bend': 0.28, 'r': 0.06}, 'emitter', {}, 'tech', 'tech'),
    "Celestial_Legendary": ('long', {'w': 0.15, 'L': 3.5}, 'wings', {'span': 0.42, 'rise': 0.24}, 'wrap', 'gem'),
    "Celestial_Godly": ('katana', {'bend': 0.3, 'L': 3.6, 'w': 0.095}, 'tsuba', {'rx': 0.23, 'ry': 0.19}, 'katana', 'kashira'),
    "Divine_Common": ('long', {'w': 0.16}, 'cross', {'span': 0.42, 'curl': 0.16}, 'wrap', 'gem'),
    "Divine_Uncommon": ('leaf', {'w': 0.15}, 'disc', {}, 'wrap', 'gem'),
    "Divine_Rare": ('scimitar', {'bend': 0.4, 'w': 0.11}, 'cross', {'span': 0.4, 'curl': 0.18}, 'wrap', 'gem'),
    "Divine_Legendary": ('long', {'w': 0.17, 'L': 3.5}, 'wings', {'span': 0.44, 'rise': 0.26}, 'wrap', 'gem'),
    "Divine_Godly": ('katana', {'bend': 0.34, 'L': 3.6, 'w': 0.095}, 'tsuba', {'rx': 0.23, 'ry': 0.19}, 'katana', 'kashira'),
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
