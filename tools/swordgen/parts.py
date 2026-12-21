"""Blades, guards, grips and pommels. Each returns meshes in sword space."""
import math, numpy as np
from geom import *

GUARD_Z = -0.88
GRIP_TOP, GRIP_BOT = -0.95, -2.05

# ------------------------------------------------------------------ blades -> (blade, edge, length)
def bl_long(w=0.2, L=3.15, th=0.045):
    p = path_straight(L)
    W = lambda t: w * (1 - 0.22 * t) * tip_taper(t, 0.84, 1.7)
    T = lambda t: th * (1 - 0.5 * t) * (0.4 + 0.6 * tip_taper(t, 0.84, 1.7))
    b = blade(p, W, W, T)
    e = strip_on_faces(p, lambda t: -w * 0.12, lambda t: w * 0.12, lambda t: T(t) * 0.9, 0.02, 0.72)
    return b, e, L

def bl_broad(w=0.34, L=3.25, th=0.055):
    p = path_straight(L)
    W = lambda t: w * (1 - 0.15 * t) * tip_taper(t, 0.86, 1.5)
    T = lambda t: th * (1 - 0.4 * t)
    b = blade(p, W, W, T)
    e = merge(strip_on_faces(p, lambda t: -w * 0.32, lambda t: -w * 0.18, lambda t: T(t) * 0.9, 0.02, 0.75),
              strip_on_faces(p, lambda t: w * 0.18, lambda t: w * 0.32, lambda t: T(t) * 0.9, 0.02, 0.75))
    return b, e, L

def bl_leaf(w=0.2, L=3.1, th=0.045):
    p = path_straight(L)
    W = lambda t: w * (0.75 + 0.55 * math.sin(math.pi * min(t / 0.95, 1)) ** 1.5) * tip_taper(t, 0.8, 1.4)
    T = lambda t: th * (1 - 0.4 * t)
    b = blade(p, W, W, T)
    e = strip_on_faces(p, lambda t: -W(t) * 0.12, lambda t: W(t) * 0.12, lambda t: T(t) * 0.9, 0.02, 0.8)
    return b, e, L

def bl_flamberge(w=0.19, L=3.2, th=0.045, waves=7):
    p = path_straight(L)
    W = lambda t: w * (1 + 0.22 * math.sin(t * waves * 2 * math.pi)) * (1 - 0.15 * t) * tip_taper(t, 0.86, 1.6)
    T = lambda t: th * (1 - 0.45 * t)
    b = blade(p, W, W, T, n=140)
    e = strip_on_faces(p, lambda t: -0.03, lambda t: 0.03, lambda t: T(t) * 0.9, 0.02, 0.8, n=80)
    return b, e, L

def _saw(x):
    return x - math.floor(x)

def bl_serrated(w=0.21, L=3.1, th=0.05, both=False, teeth=9):
    p = path_straight(L)
    base = lambda t: w * (1 - 0.15 * t) * tip_taper(t, 0.85, 1.6)
    teethf = lambda t: (1 + 0.32 * (1 - _saw(t * teeth))) if t < 0.8 else 1.0
    WR = lambda t: base(t) * teethf(t)
    WL = (lambda t: base(t) * teethf(t + 0.5 / teeth)) if both else base
    T = lambda t: th * (1 - 0.4 * t)
    b = blade(p, WL, WR, T, n=200)
    e = strip_on_faces(p, lambda t: -0.035, lambda t: 0.035, lambda t: T(t) * 0.9, 0.03, 0.78, n=80)
    return b, e, L

def bl_katana(L=3.45, bend=0.3, w=0.1, th=0.042):
    p = path_curved(L, bend, power=1.6)
    WR = lambda t: w * (1 - 0.18 * t) * tip_taper(t, 0.9, 1.3)
    WL = lambda t: w * (1 - 0.18 * t) * (1 if t < 0.9 else max(0.05, 1 - (t - 0.9) / 0.1 * 0.6))
    T = lambda t: th * (1 - 0.35 * t) * (0.5 + 0.5 * tip_taper(t, 0.9, 1.3))
    b = blade(p, WL, WR, T, kind="single", n=110)
    e = strip_on_faces(p, lambda t: WR(t) * 0.25, lambda t: WR(t) * 0.7, lambda t: T(t) * 0.55, 0.04, 0.9, n=110,
                       wave=lambda t: 0.018 * math.sin(t * 46))
    return b, e, L

def bl_scimitar(L=3.1, bend=0.6, w=0.12, th=0.045):
    p = path_curved(L, bend, power=2.2)
    WR = lambda t: w * (0.8 + 0.9 * t ** 1.5) * tip_taper(t, 0.83, 1.2)
    WL = lambda t: w * 0.8 * (1 if t < 0.85 else max(0.05, 1 - (t - 0.85) / 0.15))
    T = lambda t: th * (1 - 0.4 * t)
    b = blade(p, WL, WR, T, kind="single", n=100)
    e = strip_on_faces(p, lambda t: -WL(t) * 0.7, lambda t: -WL(t) * 0.35, lambda t: T(t) * 0.6, 0.03, 0.8)
    return b, e, L

def bl_falchion(L=3.0, w=0.13, th=0.05):
    p = path_straight(L)
    WR = lambda t: w * (0.9 + 1.0 * t) * tip_taper(t, 0.82, 1.0)
    WL = lambda t: w * 0.8 * (1 if t < 0.88 else max(0.08, 1 - (t - 0.88) / 0.12))
    T = lambda t: th * (1 - 0.3 * t)
    b = blade(p, WL, WR, T, kind="single", n=80)
    e = strip_on_faces(p, lambda t: -WL(t) * 0.75, lambda t: -WL(t) * 0.4, lambda t: T(t) * 0.6, 0.03, 0.8)
    return b, e, L

def bl_rapier(L=3.8, w=0.06, th=0.035):
    p = path_straight(L)
    W = lambda t: w * (1 - 0.5 * t) * tip_taper(t, 0.9, 1.2)
    T = lambda t: th * (1 - 0.5 * t)
    b = blade(p, W, W, T)
    e = strip_on_faces(p, lambda t: -0.012, lambda t: 0.012, lambda t: T(t) * 0.92, 0.01, 0.6)
    return b, e, L

def bl_greatblade(w=0.42, L=3.45, th=0.06):
    p = path_straight(L)
    def W(t):
        # narrow ricasso at the base, then two sharp flares, then the full blade
        if t < 0.07:
            k = 0.5
        elif t < 0.12:
            k = 0.5 + (t - 0.07) / 0.05 * 0.85
        elif t < 0.15:
            k = 1.35 - (t - 0.12) / 0.03 * 0.4
        else:
            k = 0.95 + 0.05 * min(1, (t - 0.15) / 0.1)
        return w * k * (1 - 0.18 * t) * tip_taper(t, 0.84, 1.4)
    T = lambda t: th * (1 - 0.4 * t)
    b = blade(p, W, W, T, n=120)
    e = strip_on_faces(p, lambda t: -w * 0.1, lambda t: w * 0.1, lambda t: T(t) * 0.9, 0.2, 0.86)
    return b, e, L

def bl_runeblade(w=0.26, L=3.3, th=0.05):
    p = path_straight(L)
    W = lambda t: w * (1 - 0.18 * t) * tip_taper(t, 0.85, 1.5)
    T = lambda t: th * (1 - 0.4 * t)
    b = blade(p, W, W, T)
    runes = []
    for k in range(6):
        t0 = 0.08 + k * 0.12
        runes.append(strip_on_faces(p, lambda t: -w * 0.16, lambda t: w * 0.16, lambda t: T(t) * 0.92, t0, t0 + 0.05, n=4))
    runes.append(strip_on_faces(p, lambda t: -0.02, lambda t: 0.02, lambda t: T(t) * 0.92, 0.04, 0.8))
    return b, merge(*runes), L

def bl_crystal(L=3.1, k=1.0):
    shards = []
    sizes = [x * k for x in (0.16, 0.2, 0.22, 0.2, 0.18, 0.15, 0.12, 0.09)]
    for i, s in enumerate(sizes):
        z = -0.75 + i * 0.36
        shards.append(bipyramid((0, 0, z), s, s * 0.45, 0.42 + s, 0.22, sides=4, rot=math.radians(45 * (i % 2))))
    shards.append(bipyramid((0, 0, -0.75 + len(sizes) * 0.36), 0.08, 0.04, 0.5, 0.1))
    core = cylinder_z(-0.85, 2.0, 0.035, 0.02, sides=8)
    return merge(*shards), core, L

def bl_energy(L=3.3, r=0.075, bend=0.0):
    pts, radii = [], []
    for i in range(41):
        t = i / 40
        x = bend * t ** 1.6
        pts.append((x, 0, -0.85 + t * L)); radii.append(r * (1 if t < 0.92 else max(0.15, 1 - (t - 0.92) / 0.08 * 0.85)))
    shell = tube(pts, radii, sides=14)
    core = tube([(p[0], p[1], p[2]) for p in pts], [rr * 0.45 for rr in radii], sides=8)
    return shell, core, L

def bl_forked(w=0.22, L=3.15, th=0.045):
    p = path_straight(L * 0.55)
    W = lambda t: w * (1 - 0.1 * t)
    T = lambda t: th
    base = blade(p, W, W, T)
    prongs = []
    for side in (1, -1):
        pp = lambda t, s=side: (np.array([s * (0.1 + 0.06 * t), -0.85 + L * 0.53 + t * L * 0.47]), np.array([0.06 * s, 1.0]) / np.linalg.norm([0.06, 1]))
        Wp = lambda t: 0.075 * tip_taper(t, 0.7, 1.3)
        prongs.append(blade(pp, Wp, Wp, lambda t: th * 0.9))
    e = strip_on_faces(p, lambda t: -w * 0.12, lambda t: w * 0.12, lambda t: T(t) * 0.9, 0.03, 0.95)
    return merge(base, *prongs), e, L

def bl_hooked(w=0.18, L=3.1, th=0.045):
    b, e, L = bl_long(w, L, th)
    hooks = []
    for k in range(3):
        z = -0.85 + L * (0.3 + k * 0.17)
        pts = bezier((-w * 0.9, 0, z), (-w * 1.6, 0, z + 0.02), (-w * 2.0, 0, z + 0.12), (-w * 1.9, 0, z + 0.3), n=10)
        hooks.append(tube(pts, [0.04 * (1 - i / 11) + 0.005 for i in range(11)], sides=8))
    return merge(b, *hooks), e, L

BLADES = {
    "long": bl_long, "broad": bl_broad, "leaf": bl_leaf, "flamberge": bl_flamberge, "serrated": bl_serrated,
    "katana": bl_katana, "scimitar": bl_scimitar, "falchion": bl_falchion, "rapier": bl_rapier,
    "greatblade": bl_greatblade, "runeblade": bl_runeblade, "crystal": bl_crystal, "energy": bl_energy,
    "forked": bl_forked, "hooked": bl_hooked,
}

# ------------------------------------------------------------------ guards -> (guard, gem or None)
def gd_cross(span=0.62, curl=0.14, r=0.05):
    pts = bezier((-span, 0, GUARD_Z + curl), (-span * 0.5, 0, GUARD_Z - 0.03), (span * 0.5, 0, GUARD_Z - 0.03), (span, 0, GUARD_Z + curl), n=24)
    radii = [r * (0.8 + 0.4 * math.sin(math.pi * i / 24)) for i in range(25)]
    g = merge(tube(pts, radii), ellipsoid((-span, 0, GUARD_Z + curl), (r * 1.4,) * 3, 10), ellipsoid((span, 0, GUARD_Z + curl), (r * 1.4,) * 3, 10),
              ellipsoid((0, 0, GUARD_Z), (0.1, 0.075, 0.08), 12))
    return g, None

def gd_tsuba(rx=0.27, ry=0.22):
    disc = cylinder_z(GUARD_Z - 0.035, GUARD_Z + 0.035, rx, sides=28, ry_scale=ry / rx)
    habaki = cylinder_z(GUARD_Z + 0.035, GUARD_Z + 0.14, 0.09, 0.08, sides=10, ry_scale=0.5)
    rim = torus_z(GUARD_Z, rx * 0.98, 0.025, sx=1, sy=ry / rx)
    return merge(disc, habaki, rim), None

def gd_wings(span=0.7, rise=0.42):
    outline = [(0.06, -0.05), (span * 0.55, -0.08), (span, rise * 0.55), (span * 0.92, rise), (span * 0.6, rise * 0.45), (span * 0.35, rise * 0.25), (0.06, 0.12)]
    w = extrude_xz([(x, GUARD_Z + z) for x, z in outline], 0.09)
    block = ellipsoid((0, 0, GUARD_Z + 0.02), (0.13, 0.09, 0.11), 12)
    gem = merge(bipyramid((0, 0.08, GUARD_Z + 0.02), 0.06, 0.06, 0.05, 0.05, sides=6), bipyramid((0, -0.08, GUARD_Z + 0.02), 0.06, 0.06, 0.05, 0.05, sides=6))
    gem = transform(gem, rotX(math.pi / 2), (0, 0, 0))
    gem = merge(*[transform(bipyramid((0, 0, 0), 0.06, 0.06, 0.07, 0.07, sides=6), rotX(math.pi / 2), (0, s * 0.085, GUARD_Z + 0.02)) for s in (1, -1)])
    return merge(w, mirrorX(w), block), gem

def gd_crescent(span=0.55, rise=0.32, r=0.045):
    pts = []
    for i in range(29):
        a = math.pi * i / 28
        pts.append((-math.cos(a) * span, 0, GUARD_Z + rise - math.sin(a) * rise))
    radii = [r * (0.5 + 0.9 * math.sin(math.pi * i / 28)) for i in range(29)]
    return merge(tube(pts, radii), ellipsoid((0, 0, GUARD_Z), (0.09, 0.07, 0.07), 10)), None

def gd_spiked(span=0.5):
    g, _ = gd_cross(span, 0.02, 0.05)
    spikes = []
    for s in (1, -1):
        spikes.append(transform(bipyramid((0, 0, 0), 0.045, 0.045, 0.32, 0.02, sides=6), rotY(s * math.radians(70)), (s * span, 0, GUARD_Z + 0.03)))
    spikes.append(bipyramid((0, 0, GUARD_Z + 0.06), 0.05, 0.04, 0.22, 0.02, sides=6))
    gem = merge(*[transform(bipyramid((0, 0, 0), 0.05, 0.05, 0.06, 0.06, sides=4), rotX(math.pi / 2), (0, s * 0.07, GUARD_Z)) for s in (1, -1)])
    return merge(g, *spikes), gem

def gd_disc():
    ring = torus_z(GUARD_Z + 0.02, 0.26, 0.04)
    inner = cylinder_z(GUARD_Z - 0.04, GUARD_Z + 0.06, 0.12, 0.1, sides=16)
    gem = merge(*[transform(bipyramid((0, 0, 0), 0.05, 0.05, 0.06, 0.06, sides=8), rotX(math.pi / 2), (0, s * 0.11, GUARD_Z + 0.01)) for s in (1, -1)])
    return merge(ring, inner), gem

def gd_basket():
    cup = torus_z(GUARD_Z - 0.04, 0.24, 0.03)
    shell = cylinder_z(GUARD_Z - 0.12, GUARD_Z + 0.02, 0.22, 0.1, sides=20)
    bow = tube(bezier((0.24, 0, GUARD_Z - 0.05), (0.42, 0, -1.2), (0.38, 0, -1.9), (0.08, 0, GRIP_BOT + 0.02), n=20), [0.025] * 21, sides=8)
    return merge(cup, shell, bow), None

def gd_emitter():
    parts = [cylinder_z(GUARD_Z - 0.06, GUARD_Z + 0.05, 0.12, 0.11, sides=16), torus_z(GUARD_Z - 0.02, 0.12, 0.02)]
    gem = cylinder_z(GUARD_Z + 0.05, GUARD_Z + 0.08, 0.09, sides=16)
    return merge(*parts), gem

GUARDS = {"cross": gd_cross, "tsuba": gd_tsuba, "wings": gd_wings, "crescent": gd_crescent, "spiked": gd_spiked, "disc": gd_disc, "basket": gd_basket, "emitter": gd_emitter}

# ------------------------------------------------------------------ grip -> (grip, wrap)
def grip(style="wrap"):
    if style == "katana":
        g = cylinder_z(GRIP_BOT + 0.05, GRIP_TOP, 0.1, 0.105, sides=14, ry_scale=0.72)
        wraps = [torus_z(GRIP_BOT + 0.15 + k * 0.12, 0.1, 0.018, sx=1.02, sy=0.74) for k in range(8)]
        return g, merge(*wraps)
    if style == "tech":
        g = cylinder_z(GRIP_BOT + 0.05, GRIP_TOP, 0.09, sides=16)
        wraps = [cylinder_z(GRIP_BOT + 0.12 + k * 0.2, GRIP_BOT + 0.2 + k * 0.2, 0.1, sides=16) for k in range(5)]
        return g, merge(*wraps)
    g = cylinder_z(GRIP_BOT + 0.05, GRIP_TOP, 0.085, 0.095, sides=14)
    wraps = [torus_z(GRIP_BOT + 0.15 + k * 0.17, 0.09, 0.018) for k in range(6)]
    return g, merge(*wraps)

# ------------------------------------------------------------------ pommels -> (pommel, gem or None)
def pommel(style="ball"):
    z = GRIP_BOT
    if style == "ball":
        return ellipsoid((0, 0, z - 0.02), (0.13, 0.13, 0.12), 14), None
    if style == "gem":
        cap = cylinder_z(z - 0.05, z + 0.06, 0.1, 0.11, sides=12)
        return cap, bipyramid((0, 0, z - 0.08), 0.1, 0.1, 0.06, 0.16, sides=6)
    if style == "kashira":
        return cylinder_z(z - 0.06, z + 0.06, 0.11, 0.105, sides=14, ry_scale=0.74), None
    if style == "spike":
        cap = cylinder_z(z - 0.02, z + 0.06, 0.1, sides=12)
        return merge(cap, bipyramid((0, 0, z - 0.02), 0.08, 0.08, 0.02, 0.26, sides=6)), None
    if style == "ring":
        r = transform(torus_z(0, 0.11, 0.028), rotX(math.pi / 2), (0, 0, z - 0.12))
        return merge(r, cylinder_z(z - 0.02, z + 0.06, 0.08, sides=10)), None
    if style == "tech":
        return merge(cylinder_z(z - 0.08, z + 0.05, 0.1, 0.09, sides=16), torus_z(z - 0.03, 0.1, 0.015)), None
    return ellipsoid((0, 0, z), (0.12,) * 3, 12), None
