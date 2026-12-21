"""Geometry helpers for the sword generator. Units are studs.
Sword space: blade points +Z, width is X, thickness is Y, the hand holds at z = -1.5."""
import numpy as np, math

def _quads(rings, cap_start=True, cap_end=True):
    rings = [np.asarray(r, float) for r in rings]
    n = len(rings[0])
    verts = np.concatenate(rings)
    faces = []
    for i in range(len(rings) - 1):
        a, b = i * n, (i + 1) * n
        for k in range(n):
            k2 = (k + 1) % n
            faces.append([a + k, a + k2, b + k2])
            faces.append([a + k, b + k2, b + k])
    vlist = [verts]
    off = len(verts)
    if cap_start:
        c = rings[0].mean(0)
        vlist.append(c[None]); ci = off; off += 1
        for k in range(n):
            faces.append([ci, (k + 1) % n, k])
    if cap_end:
        c = rings[-1].mean(0)
        vlist.append(c[None]); ci = off; off += 1
        base = (len(rings) - 1) * n
        for k in range(n):
            faces.append([ci, base + k, base + (k + 1) % n])
    return np.concatenate(vlist), np.array(faces)

def mesh(v, f):
    return {"v": np.asarray(v, float), "f": np.asarray(f, int)}

def merge(*ms):
    vs, fs, off = [], [], 0
    for m in ms:
        if m is None:
            continue
        vs.append(m["v"]); fs.append(m["f"] + off); off += len(m["v"])
    return mesh(np.concatenate(vs), np.concatenate(fs))

def transform(m, R=None, t=(0, 0, 0)):
    v = m["v"]
    if R is not None:
        v = v @ np.asarray(R).T
    return mesh(v + np.asarray(t), m["f"])

def rotY(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])

def rotX(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])

def rotZ(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])

def mirrorX(m):
    v = m["v"].copy(); v[:, 0] *= -1
    return mesh(v, m["f"][:, ::-1])

# --- blades -----------------------------------------------------------------------------------
def path_straight(length, z0=-0.85):
    return lambda t: (np.array([0.0, z0 + t * length]), np.array([0.0, 1.0]))

def path_curved(length, bend, z0=-0.85, power=2.0):
    """bend = sideways offset (x) at the tip; curves toward +x (the spine side is -x)."""
    def f(t):
        x = bend * t ** power
        dx = bend * power * t ** (power - 1) if t > 0 else 0.0
        d = np.array([dx, length]); d /= np.linalg.norm(d)
        return np.array([x, z0 + t * length]), d
    return f

def blade(path, wl, wr, th, kind="double", n=72, t0=0.0, t1=1.0):
    """Loft a blade along path(t) -> (pos(x,z), dir). wl/wr/th are functions of t giving the
    half-width on the -x side, half-width on the +x side and the half-thickness.
    kind 'double' = lens section with bevels, 'single' = katana section (edge on +x)."""
    rings = []
    for i in range(n + 1):
        t = t0 + (t1 - t0) * i / n
        p, d = path(t)
        nx = np.array([d[1], -d[0]])  # sideways in the XZ plane (+x side)
        L, Rr, T = max(wl(t), 1e-3), max(wr(t), 1e-3), max(th(t), 1e-3)
        if kind == "double":
            sec = [(Rr, 0), (Rr * 0.45, T), (-L * 0.45, T), (-L, 0), (-L * 0.45, -T), (Rr * 0.45, -T)]
        else:
            sec = [(Rr, 0), (Rr * 0.1, T), (-L, T * 0.55), (-L, -T * 0.55), (Rr * 0.1, -T)]
        ring = []
        for sx, sy in sec:
            xz = p + nx * sx
            ring.append((xz[0], sy, xz[1]))
        rings.append(ring)
    v, f = _quads(rings, cap_start=True, cap_end=True)
    return mesh(v, f)

def tip_taper(t, start=0.86, shape=1.6):
    if t <= start:
        return 1.0
    u = (t - start) / (1 - start)
    return max(0.0, 1 - u ** shape) ** 0.85

def strip_on_faces(path, x_in, x_out, th, t0, t1, n=60, lift=0.012, wave=None):
    """Thin raised strips on both faces of a blade (fullers, temper lines, runes).
    x_in/x_out: functions of t, sideways offsets of the strip; th: half-thickness function."""
    out = []
    for side in (1, -1):
        rings = []
        for i in range(n + 1):
            t = t0 + (t1 - t0) * i / n
            p, d = path(t)
            nx = np.array([d[1], -d[0]])
            a, b = x_in(t), x_out(t)
            if wave:
                b = b + wave(t)
            y = side * (th(t) + lift)
            ring = []
            for sx, dy in ((a, 0), (b, 0), (b, -side * lift * 1.5), (a, -side * lift * 1.5)):
                xz = p + nx * sx
                ring.append((xz[0], y + dy, xz[1]))
            rings.append(ring)
        v, f = _quads(rings)
        out.append(mesh(v, f))
    return merge(*out)

# --- primitives --------------------------------------------------------------------------------
def tube(points, radii, sides=12):
    """Tube through 3D points with per-point radius."""
    pts = np.asarray(points, float)
    rings = []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        d /= np.linalg.norm(d) + 1e-9
        up = np.array([0, 1.0, 0]) if abs(d[1]) < 0.9 else np.array([1.0, 0, 0])
        a = np.cross(d, up); a /= np.linalg.norm(a)
        b = np.cross(d, a)
        r = radii[i]
        rings.append([p + r * (math.cos(k / sides * 2 * math.pi) * a + math.sin(k / sides * 2 * math.pi) * b) for k in range(sides)])
    v, f = _quads(rings)
    return mesh(v, f)

def ellipsoid(c, r, n=14):
    rings = []
    for i in range(1, n):
        ph = math.pi * i / n
        rings.append([(c[0] + r[0] * math.sin(ph) * math.cos(2 * math.pi * k / n * 1.0),
                       c[1] + r[1] * math.sin(ph) * math.sin(2 * math.pi * k / n * 1.0),
                       c[2] + r[2] * math.cos(ph)) for k in range(n)])
    v, f = _quads(rings[::-1])
    return mesh(v, f)

def bipyramid(c, rx, ry, h1, h2, sides=4, rot=0.0):
    """Gem / crystal: a ring of `sides` points with tips along z (h1 up, h2 down)."""
    ring = [(c[0] + rx * math.cos(rot + 2 * math.pi * k / sides), c[1] + ry * math.sin(rot + 2 * math.pi * k / sides), c[2]) for k in range(sides)]
    top = (c[0], c[1], c[2] + h1); bot = (c[0], c[1], c[2] - h2)
    v = ring + [top, bot]
    f = []
    for k in range(sides):
        k2 = (k + 1) % sides
        f.append([k, k2, sides]); f.append([k2, k, sides + 1])
    return mesh(v, f)

def cylinder_z(z0, z1, r0, r1=None, sides=16, ry_scale=1.0, cx=0.0):
    r1 = r0 if r1 is None else r1
    rings = [[(cx + r * math.cos(2 * math.pi * k / sides), r * ry_scale * math.sin(2 * math.pi * k / sides), z) for k in range(sides)] for z, r in ((z0, r0), (z1, r1))]
    v, f = _quads(rings)
    return mesh(v, f)

def torus_z(z, R, r, n=28, sides=10, sx=1.0, sy=1.0):
    """ring around the z axis (lying in the XY plane)"""
    rings = []
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        c = np.array([R * math.cos(a) * sx, R * math.sin(a) * sy, z])
        rad = np.array([math.cos(a), math.sin(a), 0])
        rings.append([c + r * (math.cos(2 * math.pi * k / sides) * rad + math.sin(2 * math.pi * k / sides) * np.array([0, 0, 1.0])) for k in range(sides)])
    v, f = _quads(rings, False, False)
    return mesh(v, f)

def extrude_xz(outline, thickness, bevel=0.03):
    """Extrude a 2D outline (list of (x,z), counter-clockwise) along Y, with a small bevel."""
    pts = np.asarray(outline, float)
    c = pts.mean(0)
    inner = c + (pts - c) * (1 - bevel / max(np.linalg.norm(pts - c, axis=1).mean(), 1e-3))
    t = thickness / 2
    rings = [[(x, -t * 0.6, z) for x, z in inner], [(x, -t, z) for x, z in pts][::1], [(x, t, z) for x, z in pts], [(x, t * 0.6, z) for x, z in inner]]
    # reorder so the loft goes bottom-inner, bottom, top, top-inner
    rings = [[(x, -t * 0.55, z) for x, z in inner], [(x, -t * 0.85, z) for x, z in pts], [(x, t * 0.85, z) for x, z in pts], [(x, t * 0.55, z) for x, z in inner]]
    v, f = _quads(rings)
    return mesh(v, f)

def bezier(p0, p1, p2, p3, n=20):
    out = []
    for i in range(n + 1):
        t = i / n
        out.append(((1 - t) ** 3) * np.array(p0) + 3 * ((1 - t) ** 2) * t * np.array(p1) + 3 * (1 - t) * t * t * np.array(p2) + t ** 3 * np.array(p3))
    return out
