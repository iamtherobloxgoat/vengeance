"""Renders all sword models into one preview image (shaded, coloured roughly like the game)."""
import os, sys, math, re
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np, cairocffi as cairo
from generate import D, build, ROOT

def colours():
    src = open(os.path.join(ROOT, "src", "ReplicatedStorage", "SwordConfig.lua")).read()
    out = {}
    crate = None
    rar = ["Common", "Uncommon", "Rare", "Legendary", "Godly"]; i = 0
    for line in src.splitlines():
        m = re.search(r'\{ Id = "(\w+)"', line)
        if m and "ProductId" in line:
            crate = m.group(1); i = 0
        m = re.search(r'Name = "([^"]+)", Shape.*Blade = C\((\d+), (\d+), (\d+)\), Edge = C\((\d+), (\d+), (\d+)\), Guard = C\((\d+), (\d+), (\d+)\)', line)
        if m and crate:
            g = [int(x) / 255 for x in m.groups()[1:]]
            out[f"{crate}_{rar[i]}"] = (m.group(1), g[0:3], g[3:6], g[6:9]); i += 1
    return out

def render(path="/tmp/sword_models.png", cols=8, cw=150, ch=330, ids=None):
    cmap = colours()
    ids = ids or list(D)
    rows = math.ceil(len(ids) / cols)
    surf = cairo.ImageSurface(cairo.FORMAT_RGB24, cols * cw, rows * ch); c = cairo.Context(surf)
    c.set_source_rgb(0.12, 0.13, 0.2); c.paint()
    light = np.array([0.3, 0.8, 0.5]); light /= np.linalg.norm(light)
    view = np.array([0.35, 0.85, 0.0]); view /= np.linalg.norm(view)  # look mostly at the blade face
    right = np.array([1.0, 0, 0]); up = np.array([0, 0, 1.0])
    # rotate the camera a bit around Z so blades show their bevels
    for idx, sid in enumerate(ids):
        name, blade, edge, guard = cmap.get(sid, (sid, [0.8] * 3, [1, 1, 1], [0.4] * 3))
        rar = sid.split("_")[1] if "_" in sid else "Godly"
        colmap = {"Blade": blade if rar in ("Rare", "Legendary", "Godly") else [0.75, 0.77, 0.8] if rar == "Common" else [b * 0.6 + 0.3 for b in blade],
                  "Edge": edge, "Guard": guard, "Grip": [0.15, 0.12, 0.12], "Wrap": [g * 0.8 for g in guard], "Pommel": guard, "Gem": edge}
        ox, oy = (idx % cols) * cw + cw / 2, (idx // cols) * ch + ch - 50
        tris = []
        for pname, m in build(sid).items():
            if m is None:
                continue
            v, f = m["v"], m["f"]
            for tri in f:
                p = v[tri]
                n = np.cross(p[1] - p[0], p[2] - p[0]); ln = np.linalg.norm(n)
                if ln < 1e-12:
                    continue
                n /= ln
                depth = -(p.mean(0) @ np.array([0, 1.0, 0]))
                sh = 0.35 + 0.65 * abs(n @ light)
                pts = [(ox + q[0] * 60, oy - (q[2] + 2.1) * 60 + q[1] * 4) for q in p]
                tris.append((depth, pts, [min(1, x * sh) for x in colmap[pname]]))
        for _, pts, col in sorted(tris, key=lambda t: t[0]):
            c.move_to(*pts[0]); c.line_to(*pts[1]); c.line_to(*pts[2]); c.close_path()
            c.set_source_rgb(*col); c.fill_preserve(); c.set_line_width(0.3); c.stroke()
        c.set_source_rgb(1, 1, 1); c.select_font_face("DejaVu Sans", 0, 1); c.set_font_size(11)
        t = f"{name} ({rar[0]})"; xb, yb, w, h, _, _ = c.text_extents(t); c.move_to(ox - w / 2, oy + 30); c.show_text(t)
    surf.write_to_png(path)
    print("preview", path)

if __name__ == "__main__":
    render()
