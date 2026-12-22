"""Draws the particle textures used by kill effects and sword auras (white on transparent, so the
game tints them with each sword's colours). Output: store/fx/<name>.png (256x256).
Run: python3 tools/fxgen.py"""
import math, os, random
import cairocffi as cairo
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "store", "fx")
S = 256
C = S / 2


def surface():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    return s, cairo.Context(s)


def save(s, name, blur=0, glow=0):
    s.flush()
    a = np.frombuffer(s.get_data(), np.uint8).reshape(S, S, 4)[:, :, 3].copy()
    img = Image.fromarray(a, "L")
    if blur:
        img = img.filter(ImageFilter.GaussianBlur(blur))
    if glow:
        halo = img.filter(ImageFilter.GaussianBlur(glow))
        img = Image.fromarray(np.maximum(np.asarray(img), (np.asarray(halo) * 0.8).astype(np.uint8)))
    alpha = np.asarray(img)
    rgba = np.dstack([np.full((S, S), 255, np.uint8)] * 3 + [alpha])
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name + ".png"))


def radial(name, inner=0.0, power=2.0, edge=1.0):
    y, x = np.mgrid[0:S, 0:S]
    r = np.hypot(x - C + 0.5, y - C + 0.5) / (C * edge)
    a = np.clip(1 - np.clip((r - inner) / (1 - inner), 0, 1), 0, 1) ** power
    rgba = np.dstack([np.full((S, S), 255, np.uint8)] * 3 + [(a * 255).astype(np.uint8)])
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name + ".png"))


def ring(name, radius, width, blur):
    s, c = surface()
    c.set_line_width(width)
    c.arc(C, C, radius, 0, 2 * math.pi)
    c.stroke()
    save(s, name, blur=blur, glow=blur * 2)


def star(name, points, outer, inner, blur=1.5, glow=10):
    s, c = surface()
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = i * math.pi / points - math.pi / 2
        (c.move_to if i == 0 else c.line_to)(C + r * math.cos(a), C + r * math.sin(a))
    c.close_path()
    c.fill()
    save(s, name, blur=blur, glow=glow)


def flare(name):
    # 4-point lens flare: two thin tapered streaks plus a hot centre
    s, c = surface()
    for ang in (0, math.pi / 2):
        c.save()
        c.translate(C, C)
        c.rotate(ang)
        c.move_to(-C + 6, 0)
        c.curve_to(-30, -7, 30, -7, C - 6, 0)
        c.curve_to(30, 7, -30, 7, -C + 6, 0)
        c.fill()
        c.restore()
    c.arc(C, C, 16, 0, 2 * math.pi)
    c.fill()
    save(s, name, blur=1.2, glow=14)


def slash(name):
    # crescent sword slash: thick in the middle, razor thin at both ends
    s, c = surface()
    c.translate(C, C + 40)
    n = 80
    outer = [(math.cos(a) * 118, -math.sin(a) * 118) for a in np.linspace(0.12 * math.pi, 0.88 * math.pi, n)]
    inner = []
    for i, a in enumerate(np.linspace(0.88 * math.pi, 0.12 * math.pi, n)):
        t = i / (n - 1)
        th = 34 * math.sin(math.pi * t) ** 1.4
        inner.append((math.cos(a) * (118 - th), -math.sin(a) * (118 - th)))
    c.move_to(*outer[0])
    for p in outer[1:] + inner:
        c.line_to(*p)
    c.close_path()
    c.fill()
    save(s, name, blur=1.5, glow=8)


def shard(name):
    s, c = surface()
    c.move_to(C, 8)
    c.line_to(C + 26, C - 10)
    c.line_to(C + 6, S - 10)
    c.line_to(C - 22, C + 20)
    c.close_path()
    c.fill()
    save(s, name, blur=1, glow=6)


def streak(name):
    s, c = surface()
    c.move_to(C, 4)
    c.curve_to(C + 14, C - 40, C + 14, C + 40, C, S - 4)
    c.curve_to(C - 14, C + 40, C - 14, C - 40, C, 4)
    c.fill()
    save(s, name, blur=2, glow=10)


def petal(name):
    s, c = surface()
    c.translate(C, C)
    c.move_to(0, 100)
    c.curve_to(-95, 30, -70, -90, -12, -100)
    c.line_to(0, -80)
    c.line_to(12, -100)
    c.curve_to(70, -90, 95, 30, 0, 100)
    c.fill()
    save(s, name, blur=1.5)


def leaf(name):
    s, c = surface()
    c.translate(C, C)
    c.rotate(0.6)
    c.move_to(0, -110)
    c.curve_to(70, -50, 60, 60, 0, 110)
    c.curve_to(-60, 60, -70, -50, 0, -110)
    c.fill()
    c.set_operator(cairo.OPERATOR_CLEAR)
    c.set_line_width(5)
    c.move_to(0, -95)
    c.line_to(0, 100)
    c.stroke()
    save(s, name, blur=1)


def snowflake(name):
    s, c = surface()
    c.translate(C, C)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_width(13)
    for i in range(6):
        c.save()
        c.rotate(i * math.pi / 3)
        c.move_to(0, 0)
        c.line_to(0, -108)
        for d, l in ((-45, 30), (-75, 24)):
            c.move_to(0, d)
            c.line_to(l, d - l * 0.8)
            c.move_to(0, d)
            c.line_to(-l, d - l * 0.8)
        c.stroke()
        c.restore()
    save(s, name, blur=1.5, glow=6)


def bolt(name):
    s, c = surface()
    random.seed(4)
    pts = [(C + random.uniform(-10, 10), 0)]
    for i in range(1, 9):
        pts.append((C + random.uniform(-48, 48), i * S / 8))
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    for w, a in ((22, 0.35), (9, 1)):
        c.set_source_rgba(1, 1, 1, a)
        c.set_line_width(w)
        c.move_to(*pts[0])
        for p in pts[1:]:
            c.line_to(*p)
        c.stroke()
    save(s, name, blur=1.5, glow=10)


def flame(name):
    s, c = surface()
    c.translate(C, C + 30)
    c.move_to(0, -120)
    c.curve_to(30, -60, 80, -10, 70, 40)
    c.curve_to(60, 90, -60, 90, -70, 40)
    c.curve_to(-80, -10, -30, -60, 0, -120)
    c.fill()
    save(s, name, blur=10)


def smoke(name):
    rng = np.random.default_rng(7)
    y, x = np.mgrid[0:S, 0:S]
    a = np.zeros((S, S))
    for _ in range(14):
        cx, cy = C + rng.normal(0, 30), C + rng.normal(0, 30)
        r = rng.uniform(40, 80)
        a += np.clip(1 - np.hypot(x - cx, y - cy) / r, 0, 1) ** 1.5 * rng.uniform(0.3, 0.7)
    edge = np.clip(1 - np.hypot(x - C, y - C) / C, 0, 1) ** 0.8
    a = np.clip(a * edge, 0, 1)
    img = Image.fromarray((a / a.max() * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(4))
    rgba = np.dstack([np.full((S, S), 255, np.uint8)] * 3 + [np.asarray(img)])
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name + ".png"))


def bubble(name):
    s, c = surface()
    c.set_line_width(10)
    c.arc(C, C, 100, 0, 2 * math.pi)
    c.stroke()
    c.arc(C - 40, C - 42, 18, 0, 2 * math.pi)
    c.fill()
    save(s, name, blur=2, glow=4)


def rune(name):
    # magic circle: two rings, ticks and a six-point star
    s, c = surface()
    c.translate(C, C)
    c.set_line_width(6)
    for r in (118, 98):
        c.arc(0, 0, r, 0, 2 * math.pi)
        c.stroke()
    c.set_line_width(4)
    for i in range(24):
        a = i * math.pi / 12
        c.move_to(math.cos(a) * 100, math.sin(a) * 100)
        c.line_to(math.cos(a) * (112 if i % 2 else 116), math.sin(a) * (112 if i % 2 else 116))
    c.stroke()
    c.set_line_width(5)
    for k in (0, 1):
        for i in range(3):
            a = i * 2 * math.pi / 3 + k * math.pi / 3 - math.pi / 2
            p = (math.cos(a) * 96, math.sin(a) * 96)
            (c.move_to if i == 0 else c.line_to)(*p)
        c.close_path()
        c.stroke()
    c.arc(0, 0, 40, 0, 2 * math.pi)
    c.stroke()
    save(s, name, blur=1, glow=6)


def butterfly(name):
    s, c = surface()
    c.translate(C, C)
    for side in (-1, 1):
        c.save()
        c.scale(side, 1)
        # upper wing
        c.move_to(4, -6)
        c.curve_to(40, -110, 120, -100, 110, -40)
        c.curve_to(104, -6, 50, 4, 4, 0)
        c.fill()
        # lower wing
        c.move_to(4, 4)
        c.curve_to(70, 10, 96, 50, 70, 86)
        c.curve_to(48, 112, 14, 70, 4, 14)
        c.fill()
        # cut-out spots so it reads as wings
        c.set_operator(cairo.OPERATOR_CLEAR)
        c.arc(72, -58, 14, 0, 2 * math.pi)
        c.fill()
        c.arc(52, 52, 9, 0, 2 * math.pi)
        c.fill()
        c.set_operator(cairo.OPERATOR_OVER)
        c.restore()
    c.set_line_width(9)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.move_to(0, -30)
    c.line_to(0, 60)
    c.stroke()
    c.set_line_width(3)
    for side in (-1, 1):
        c.move_to(0, -30)
        c.curve_to(side * 10, -60, side * 22, -80, side * 30, -88)
        c.stroke()
    save(s, name, blur=1.2, glow=6)


def crescent(name):
    s, c = surface()
    c.arc(C, C, 104, 0, 2 * math.pi)
    c.fill()
    c.set_operator(cairo.OPERATOR_CLEAR)
    c.arc(C + 42, C - 26, 92, 0, 2 * math.pi)
    c.fill()
    save(s, name, blur=1.5, glow=10)


def halftone(name):
    # comic-book dots: tiny at the top, big at the bottom (tinted and laid over the sword cards)
    s, c = surface()
    step = 16
    for row in range(S // step + 1):
        y = row * step + (step / 2 if row % 2 else 0) * 0
        k = row / (S / step)
        r = 0.6 + (step * 0.46) * k ** 1.3
        for col in range(S // step + 2):
            x = col * step + (step / 2 if row % 2 else 0)
            c.arc(x, y + step / 2, r, 0, math.tau)
            c.fill()
    save(s, name)


def rays(name):
    # sunburst: 14 wedges fading out from the middle (spins behind Godly and Legendary swords)
    s, c = surface()
    n = 14
    for i in range(n):
        a = i * math.tau / n
        w = math.tau / n * 0.28
        c.move_to(C, C)
        c.line_to(C + math.cos(a - w) * C * 1.5, C + math.sin(a - w) * C * 1.5)
        c.line_to(C + math.cos(a + w) * C * 1.5, C + math.sin(a + w) * C * 1.5)
        c.close_path()
    c.fill()
    s.flush()
    a = np.frombuffer(s.get_data(), np.uint8).reshape(S, S, 4)[:, :, 3].astype(np.float32)
    y, x = np.mgrid[0:S, 0:S]
    r = np.hypot(x - C + 0.5, y - C + 0.5) / C
    fade = np.clip(1 - r, 0, 1) ** 0.8 * np.clip(r / 0.12, 0, 1)
    alpha = (a * fade).astype(np.uint8)
    rgba = np.dstack([np.full((S, S), 255, np.uint8)] * 3 + [alpha])
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name + ".png"))


def sigil(name):
    # ritual circle for the ground (1024px): double rings, runes, a 7-point star, thorny spikes
    N = 1024
    h = N / 2
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N)
    c = cairo.Context(surf)
    c.set_source_rgba(1, 1, 1, 1)
    rng = random.Random(7)
    def ring(r, w):
        c.set_line_width(w)
        c.arc(h, h, r, 0, math.tau)
        c.stroke()
    ring(470, 14)
    ring(446, 5)
    ring(330, 10)
    ring(312, 4)
    ring(120, 8)
    # runes between the outer rings
    for i in range(36):
        a = i * math.tau / 36
        cx, cy = h + math.cos(a) * 390, h + math.sin(a) * 390
        c.save()
        c.translate(cx, cy)
        c.rotate(a + math.pi / 2)
        c.set_line_width(5)
        for _ in range(rng.randint(2, 4)):
            x1, y1 = rng.uniform(-18, 18), rng.uniform(-24, 24)
            x2, y2 = rng.uniform(-18, 18), rng.uniform(-24, 24)
            c.move_to(x1, y1)
            c.line_to(x2, y2)
        c.stroke()
        c.restore()
    # 7-point star
    pts = [(h + math.cos(-math.pi / 2 + k * math.tau / 7) * 312, h + math.sin(-math.pi / 2 + k * math.tau / 7) * 312) for k in range(7)]
    c.set_line_width(7)
    for k in range(7):
        x, y = pts[(k * 3) % 7]
        if k == 0:
            c.move_to(x, y)
        else:
            c.line_to(x, y)
    c.close_path()
    c.stroke()
    # thorny tribal spikes curling out of the outer ring
    for i in range(14):
        a = i * math.tau / 14 + 0.1
        c.move_to(h + math.cos(a - 0.09) * 470, h + math.sin(a - 0.09) * 470)
        c.curve_to(h + math.cos(a) * 492, h + math.sin(a) * 492, h + math.cos(a + 0.05) * 505, h + math.sin(a + 0.05) * 505, h + math.cos(a + 0.12) * 510, h + math.sin(a + 0.12) * 510)
        c.curve_to(h + math.cos(a + 0.06) * 495, h + math.sin(a + 0.06) * 495, h + math.cos(a + 0.03) * 482, h + math.sin(a + 0.03) * 482, h + math.cos(a + 0.09) * 470, h + math.sin(a + 0.09) * 470)
        c.close_path()
        c.fill()
    # inner thorns around the middle ring
    for i in range(10):
        a = i * math.tau / 10
        c.move_to(h + math.cos(a - 0.15) * 120, h + math.sin(a - 0.15) * 120)
        c.line_to(h + math.cos(a) * 210, h + math.sin(a) * 210)
        c.line_to(h + math.cos(a + 0.15) * 120, h + math.sin(a + 0.15) * 120)
        c.close_path()
        c.fill()
    surf.flush()
    a = np.frombuffer(surf.get_data(), np.uint8).reshape(N, N, 4)[:, :, 3].copy()
    rgba = np.dstack([np.full((N, N), 255, np.uint8)] * 3 + [a])
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name + ".png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    radial("glow", 0.0, 2.2)
    radial("orb", 0.35, 1.5)
    ring("shock", 112, 10, 3)
    ring("ringthin", 116, 4, 1.5)
    star("star", 5, 116, 46)
    star("spark4", 4, 120, 18, blur=1, glow=10)
    flare("flare")
    slash("slash")
    shard("shard")
    streak("streak")
    petal("petal")
    leaf("leaf")
    snowflake("snowflake")
    bolt("bolt")
    flame("flame")
    smoke("smoke")
    bubble("bubble")
    rune("rune")
    butterfly("butterfly")
    crescent("crescent")
    halftone("halftone")
    rays("rays")
    sigil("sigil")
    print("wrote", len(os.listdir(OUT)), "textures to", OUT)


if __name__ == "__main__":
    main()
