"""La costa del faro: la torre dei guardiani, la grande lente, il relitto, i basalti, i ripari dal vento.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_faro.py -- [pezzi]
Tutti insieme, con importazione in Godot: tools/blender/build.sh
"""
import math
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stone_kit import *  # noqa: E402,F403
from shapes import chain, crown, robe, rubble  # noqa: E402

PIECES = {}
BASALT = hexes("3f4260 4a4a68 373a56 53506e 444766")
SEA_STONE = hexes("6d7590 7d829a 626a86 8a8ba2 747a96")
WOOD = hexes("5a4650 6b535a 4b3c4c 77605f")
SAIL = hexes("a59db4 8f88a6 b8aec0")
VERDIGRIS = hexes("4f8078 5c8f80 467068 6f9a84")
AMBER = hexes("ff9a3c")[0]
HONEY = hexes("ffc066")[0]
CRYSTAL = hexes("ffd9a0 f2c48c ffe6bd")


def piece(function):
    PIECES[function.__name__] = function
    return function


def new(name, seed, moss=0.3):
    p = Piece(name, seed, "world")
    p.moss = moss
    return p


def spin(angle, r, y=0.0):
    """Punto su un cerchio orizzontale."""
    return Vector((math.cos(angle) * r, y, math.sin(angle) * r))


def columns(p, spots, colors=BASALT, sides=6):
    """Colonne di basalto: spots = [(x, z, raggio, altezza)]. Le cime sono spezzate di sbieco."""
    rnd = p.random
    for x, z, r, tall in spots:
        turn = rnd.uniform(0, 0.4)
        tilt = Vector((rnd.uniform(-0.18, 0.18), 0, rnd.uniform(-0.18, 0.18)))
        color = p.pick(colors, 0.1)
        rings = []
        for y, k in ((-1.2, 1.04), (tall * 0.45, 1.0), (tall - r * 0.22, 0.97), (tall, 0.8)):
            rings.append([Vector((x + math.cos(t) * r * k, y + (tilt.x * math.cos(t) + tilt.z * math.sin(t)) * r * (y > tall * 0.8), z + math.sin(t) * r * k))
                          for t in (math.tau * (i + turn) / sides for i in range(sides))])
        p.loft(rings, [color, color, lighten(color, 0.14), lighten(color, 0.2)])


def ring_stones(p, y, tall, radius, sides, shift, colors, depth=0.6, skip=lambda a, y: False, gap=0.014):
    """Un giro di conci di una torre rotonda."""
    rnd = p.random
    for i in range(sides):
        a0, a1 = math.tau * (i + shift) / sides, math.tau * (i + 1 + shift) / sides
        if skip((a0 + a1) / 2 % math.tau, y):
            continue
        corners = {}
        bump = rnd.uniform(-0.06, 0.07)
        for a, t in ((-1, a0 + gap), (1, a1 - gap)):
            for b in (-1, 1):
                for c in (-1, 1):
                    r = radius(y if b < 0 else y + tall) + (bump if c > 0 else -depth)
                    corners[(a, b, c)] = spin(t, r, y + 0.03 if b < 0 else y + tall - 0.03)
        p.hexa(corners, p.pick(colors, 0.09), 0.09)


def hooded(p, tall, colors=SEA_STONE, lamp=True):
    """Guardiano incappucciato con il lume fra le mani, alto `tall`, rivolto verso z."""
    k = tall / 3.0
    with p.at(scale=k):
        robe(p, [(0.72, 0.6, 0, 0), (0.6, 0.5, 0.7, 0), (0.46, 0.38, 1.6, 0), (0.52, 0.36, 2.05, -0.02), (0.2, 0.18, 2.36, 0)], colors, 9, 0.12)
        # Cappuccio: un guscio aperto davanti, con il buio dentro.
        p.lathe([(0.16, 2.2), (0.36, 2.34), (0.37, 2.62), (0.25, 2.86), (0.03, 3.04)], p.pick(colors), 9, (0, 0, -0.04), squash=1.05)
        p.box((0, 2.53, 0.26), (0.36, 0.44, 0.22), MORTAR, 0.1)
        for s in (-1, 1):
            p.tube([(s * 0.46, 1.98, 0.02), (s * 0.5, 1.5, 0.28), (s * 0.12, 1.42, 0.56)], [0.17, 0.2, 0.12], p.pick(colors), 6)
        if lamp:
            p.lathe([(0.05, 1.42), (0.15, 1.52), (0.15, 1.72), (0.03, 1.86)], HONEY, 6, (0, 0, 0.62), layer="glow")
            p.lathe([(0.19, 1.36), (0.17, 1.44)], p.pick(VERDIGRIS), 6, (0, 0, 0.62))
            p.lathe([(0.18, 1.8), (0.03, 1.98)], p.pick(VERDIGRIS), 6, (0, 0, 0.62))


# ---------------------------------------------------------------- la torre

@piece
def faro_tower():
    """Il faro: torre rastremata con contrafforti, scala esterna spezzata, giro di guardiani e lanterna. Alta 46."""
    p = new("faro_tower", 71, 0.24)
    rnd = p.random
    # Lo scoglio di basalto.
    spots = []
    for ring, (r, tall) in enumerate(((3.0, 6.0), (5.4, 5.0), (7.6, 3.1), (9.8, 1.2))):
        count = 6 + ring * 7
        for i in range(count):
            t = math.tau * (i + rnd.uniform(-0.25, 0.25)) / count
            spots.append((math.cos(t) * r * 1.25, math.sin(t) * r * 0.85, rnd.uniform(1.05, 1.45), tall + rnd.uniform(-1.3, 1.2)))
    columns(p, spots)

    base, top = 4.6, 32.0

    def radius(y):
        t = min(max((y - base) / (top - base), 0), 1)
        return 4.7 - 2.1 * t ** 0.75 + 0.9 * max(0, 1 - (y - base) / 2.6) ** 2

    # Uno squarcio lascia vedere il fuoco che cova dentro.
    def gash(angle, y):
        middle = 1.15 + 0.10 * math.sin(y * 1.1)
        wide = 0.34 * max(0.0, 1 - abs(y - 21.5) / 5.2) ** 0.6
        return abs(angle - middle) < wide

    def window(angle, y):
        for level, turn in ((10.0, 1.95), (15.0, 1.15), (27.2, 1.75)):
            if abs(y - level) < 1.0 and abs(angle - turn) < 0.13:
                return True
        return False

    y, course = base, 0
    while y < top - 0.2:
        tall = min(rnd.uniform(0.85, 1.25), top - y)
        ring_stones(p, y, tall, radius, 20, 0.5 * (course % 2), SEA_STONE if course % 7 else PALE, skip=lambda a, yy: gash(a, yy) or window(a, yy))
        y += tall
        course += 1
    p.lathe([(radius(q) - 0.75, q) for q in (base, 10, 16, 22, 27, top)], MORTAR, 14)
    # Brace nello squarcio e alle finestre.
    for q in range(9):
        yy = 17.4 + q * 1.0
        a = 1.15 + 0.10 * math.sin(yy * 1.1)
        with p.at(*spin(a, radius(yy) - 0.62, yy), ry=90 - math.degrees(a)):
            p.box((0, 0, 0), (1.5 * max(0.25, 1 - abs(yy - 21.5) / 5.4), 1.0, 0.1), mix(AMBER, (0.75, 0.2, 0.1), abs(yy - 21.5) / 7), 0.02, layer="glow")
    for level, turn in ((10.0, 1.95), (15.0, 1.15), (27.2, 1.75)):
        r = radius(level)
        with p.at(*spin(turn, r - 0.4, level + 0.45), ry=90 - math.degrees(turn)):
            p.box((0, 0, 0), (0.9, 1.9, 0.1), HONEY, 0.02, layer="glow")
            for x in (-0.22, 0.22):
                p.box((x, 0, 0.12), (0.07, 1.9, 0.07), p.pick(IRON), 0.01)
            p.arch_stones(0, 0.75, 1.1, 0.8, 0.34, 0.35, 0.6, PALE, 4)
            p.box((0, -1.12, 0.4), (1.7, 0.3, 0.7), p.pick(PALE), 0.07)

    # Contrafforti che salgono e si assottigliano, ognuno chiuso da un pinnacolo.
    for i in range(6):
        a = math.tau * (i + 0.25) / 6
        yy = base - 1.0
        stop = 14.5 + (i % 2) * 4.0
        while yy < stop:
            tall = rnd.uniform(1.0, 1.5)
            t = (yy - base) / (stop - base)
            deep = 1.9 * (1 - t) + 0.45
            with p.at(*spin(a, radius(yy) + deep * 0.4, yy + tall / 2), ry=90 - math.degrees(a)):
                p.box((0, 0, 0), (1.05 - 0.3 * t, tall - 0.05, deep), p.pick(SEA_STONE, 0.09), 0.09, rough=0.03)
            yy += tall
        with p.at(*spin(a, radius(stop) + 0.35, stop), ry=90 - math.degrees(a)):
            p.box((0, 0.2, 0), (1.1, 0.35, 1.1), p.pick(PALE), 0.08)
            p.lathe([(0.45, 0.3), (0.3, 1.4), (0.03, 2.5)], p.pick(PALE), 4)

    # La scala esterna gira attorno alla torre; un tratto è crollato.
    steps = 104
    for i in range(steps):
        t = i / steps
        yy = base + 1.2 + t * 25.0
        a = 2.6 - t * math.tau * 2.35
        if 0.42 < t < 0.50 or rnd.random() < 0.05:
            continue
        r = radius(yy) + 0.62
        with p.at(*spin(a, r, yy), ry=90 - math.degrees(a)):
            p.box((0, 0, 0), (0.95, 0.24, 1.35), p.pick(PALE if i % 9 == 0 else SEA_STONE, 0.08), 0.05, rough=0.02)
            if i % 3 == 0:
                p.box((0, 0.55, 0.55), (0.1, 0.95, 0.1), p.pick(IRON), 0.02)
            if i % 13 == 6:
                p.lathe([(0.02, 1.0), (0.14, 1.12), (0.14, 1.36), (0.02, 1.55)], HONEY, 6, (0, 0, 0.55), layer="glow")

    # Il giro dei guardiani sotto la lanterna.
    for q, (r, tall, colors) in enumerate(((3.1, 0.5, PALE), (3.6, 0.45, SEA_STONE), (4.15, 0.55, PALE))):
        ring_stones(p, top + q * 0.48, tall, lambda _y, r=r: r, 18, 0.5 * (q % 2), colors, 1.6)
    for i in range(18):
        a = math.tau * i / 18
        with p.at(*spin(a, 3.35, top - 0.7), ry=90 - math.degrees(a)):
            p.box((0, 0, 0), (0.42, 1.3, 0.9), p.pick(PALE), 0.08, taper=1.0)
    floor = top + 1.5
    for i in range(9):
        a = math.tau * (i + 0.25) / 9
        with p.at(*spin(a, 3.75, floor), ry=90 - math.degrees(a)):
            hooded(p, 3.3)

    # La lanterna: colonne di bronzo, vetri, lente.
    p.lathe([(2.75, floor), (2.85, floor + 0.5), (2.55, floor + 0.7)], p.pick(PALE), 16)
    low, high = floor + 0.7, floor + 6.4
    for i in range(12):
        a = math.tau * i / 12
        p.tube([spin(a, 2.4, low), spin(a, 2.4, high)], 0.11, p.pick(VERDIGRIS), 5)
        b = math.tau * (i + 1) / 12
        for yy in (low + 1.9, low + 3.8):
            p.tube([spin(a, 2.4, yy), spin(b, 2.4, yy)], 0.06, p.pick(VERDIGRIS), 4)
        if i not in (2, 7):
            for q in range(3):
                if rnd.random() < 0.16:
                    continue
                y0, y1 = low + 1.9 * q + 0.08, low + 1.9 * (q + 1) - 0.08
                p.add([spin(a + 0.03, 2.36, y0), spin(b - 0.03, 2.36, y0), spin(b - 0.03, 2.36, y1), spin(a + 0.03, 2.36, y1)],
                      mix(hexes("6a5a86")[0], AMBER, rnd.uniform(0.0, 0.3)), "glass")
    p.lathe([(0.5, low), (1.0, low + 1.2), (1.2, low + 2.8), (1.0, low + 4.4), (0.45, low + 5.4)], p.pick(VERDIGRIS), 12)
    # Cupola a costole, corona e falce di luna.
    p.lathe([(2.95, high), (3.05, high + 0.35), (2.6, high + 0.5)], p.pick(VERDIGRIS), 16)
    dome = [(2.6 * math.cos(t), high + 0.5 + 2.9 * math.sin(t)) for t in (math.pi / 2 * k / 6 for k in range(6))] + [(0.3, high + 3.4)]
    p.lathe(dome, [p.pick(VERDIGRIS, 0.12) for _ in dome], 12)
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        p.tube([spin(a, r + 0.05, yy) for r, yy in dome], 0.09, p.pick(GOLD), 4)
    crown(p, 0.62, high + 3.25)
    p.tube([(0, high + 3.4, 0), (0, high + 5.2, 0)], 0.09, p.pick(GOLD), 5)
    arc = [math.radians(d) for d in range(-150, 151, 30)]
    p.tube([(math.sin(t) * 0.85, high + 6.1 - math.cos(t) * 0.85, 0) for t in arc], [0.03 + 0.16 * math.cos(t / 2) ** 2 for t in arc], p.pick(GOLD), 5)
    # Catene di navi legate alla torre.
    for a, reach in ((0.3, 7.5), (2.8, 8.5)):
        start, end = spin(a, 3.9, top - 0.3), spin(a, reach + 3.5, 3.0)
        path = [start.lerp(end, t) - Vector((0, 5.0 * math.sin(math.pi * t), 0)) for t in (k / 26 for k in range(27))]
        for k in range(26):
            p.tube([path[k], path[k].lerp(path[k + 1], 0.72)], 0.16 if k % 2 else 0.1, p.pick(IRON), 5)
    p.build(False)


@piece
def faro_lens():
    """La grande lente: anelli di cristallo in una gabbia di bronzo, su un piede a ingranaggi. Alta 5.2."""
    p = new("faro_lens", 73, 0)
    p.lathe([(1.5, 0), (1.55, 0.2), (1.2, 0.34), (0.7, 0.5), (0.55, 0.95), (0.95, 1.1), (1.35, 1.2), (1.35, 1.36)], [p.pick(VERDIGRIS) for _ in range(8)], 20)
    for i in range(20):
        a = math.tau * i / 20
        with p.at(*spin(a, 1.58, 0.12), ry=90 - math.degrees(a)):
            p.box((0, 0, 0), (0.24, 0.24, 0.2), p.pick(GOLD), 0.04)
    middle = 3.05
    for i in range(8):
        a = math.tau * i / 8
        path = [spin(a, 1.52 * math.cos(t) ** 0.7 if math.cos(t) > 0.05 else 0.25, middle + 1.8 * math.sin(t)) for t in (math.radians(d) for d in range(-84, 85, 14))]
        p.tube(path, 0.07, p.pick(GOLD), 5)
    # Ogni anello è un prisma: spigolo in fuori, più stretto verso i poli.
    for k in range(-6, 7):
        t = k / 7.2
        yy = middle + 1.66 * t
        r = 1.42 * math.sqrt(max(1 - t * t, 0.04))
        p.lathe([(r - 0.2, yy - 0.1), (r, yy - 0.02), (r - 0.05, yy + 0.09), (r - 0.24, yy + 0.1)], p.pick(CRYSTAL, 0.1), 24, layer="glass", caps=False)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        with p.at(*spin(a, 1.43, middle), ry=90 - math.degrees(a)):
            for r, color, z in ((0.44, CRYSTAL[1], 0.0), (0.31, CRYSTAL[0], 0.05), (0.17, CRYSTAL[2], 0.1)):
                ring = [Vector((math.cos(q) * r, math.sin(q) * r, z)) for q in (math.tau * j / 14 for j in range(14))]
                p.add(ring, color, "glass")
    p.lathe([(0.75, middle + 1.72), (0.8, middle + 1.85), (0.5, middle + 1.95), (0.12, middle + 2.15)], p.pick(GOLD), 14)
    p.build()


# ---------------------------------------------------------------- la costa

@piece
def sea_brazier():
    """Braciere dei guardiani: tre serpenti di mare reggono la conca. La fiamma sta a y=2.0."""
    p = new("sea_brazier", 75, 0.25)
    for r, y, tall in ((1.25, 0, 0.26), (1.0, 0.26, 0.22)):
        ring_stones(p, y, tall, lambda _y, r=r: r, 9, 0.5 * (y > 0), SEA_STONE, r - 0.1)
    p.lathe([(0.5, 0.4), (0.24, 0.6), (0.2, 1.2), (0.36, 1.5)], p.pick(PALE), 8)
    for s in range(3):
        turn = math.tau * s / 3 + 0.5
        path, radii = [], []
        for k in range(23):
            t = k / 22
            r = 0.78 - 0.42 * math.sin(math.pi * min(t * 1.15, 1)) + 0.42 * max(0, t - 0.72)
            path.append(spin(turn + t * 4.2, r, 0.5 + 1.42 * t))
            radii.append(0.05 + 0.1 * math.sin(math.pi * min(t * 0.9 + 0.08, 1)) ** 0.6)
        color = p.pick(VERDIGRIS, 0.08)
        p.tube(path, radii, color, 7)
        for k in range(3, 20, 2):
            out = Vector((path[k].x, 0, path[k].z)).normalized()
            with p.at(*(path[k] + out * radii[k]), ry=90 - math.degrees(math.atan2(out.z, out.x))):
                p.box((0, 0.04, 0.03), (0.04, 0.16, 0.12), lighten(color, 0.2), 0.015, taper=0.3)
        end = path[-1]
        a = math.atan2(end.z, end.x)
        with p.at(*end, ry=90 - math.degrees(a), rx=-14):
            p.box((0, 0.05, 0.12), (0.26, 0.17, 0.42), lighten(color, 0.08), 0.06, taper=0.7)
            p.box((0, -0.09, 0.1), (0.2, 0.07, 0.34), color, 0.03)
            for q in (-1, 1):
                p.box((q * 0.1, 0.13, 0.12), (0.06, 0.06, 0.07), HONEY, 0.01, layer="glow")
                p.tube([(q * 0.09, 0.14, -0.04), (q * 0.17, 0.3, -0.2)], [0.04, 0.005], p.pick(GOLD), 4)
    p.lathe([(0.25, 1.46), (0.72, 1.62), (0.92, 1.88), (0.98, 1.92), (0.9, 1.98), (0.74, 1.86)], [p.pick(VERDIGRIS) for _ in range(6)], 14, caps=False)
    for i in range(14):
        a = math.tau * i / 14
        with p.at(*spin(a, 0.95, 1.93), ry=90 - math.degrees(a)):
            p.box((0, 0.05, 0), (0.12, 0.2, 0.07), p.pick(GOLD), 0.02, taper=0.3)
    for _ in range(20):
        a, r = p.random.uniform(0, math.tau), p.random.uniform(0, 0.66)
        with p.at(*spin(a, r, 1.82 + 0.1 * (1 - r)), rx=p.random.uniform(0, 90), ry=p.random.uniform(0, 90)):
            hot = p.random.random() < 0.55
            p.box((0, 0, 0), (0.2, 0.16, 0.18), AMBER if hot else p.pick(DARK), 0.04, layer="glow" if hot else "stone")
    p.build()


@piece
def cloak_statue():
    """Riparo dal vento: guardiano in ginocchio che apre il mantello. Ingombro 2 x 2, il mantello sale fino a 2.6."""
    p = new("cloak_statue", 77, 0.4)
    p.box((0, 0.1, 0), (2.0, 0.2, 2.2), p.pick(PALE), 0.08)
    # Il mantello è un'onda di pietra: sale da terra a destra e si chiude sopra chi si ripara a sinistra.
    profile = [(0.86, 0.18), (0.98, 0.75), (0.95, 1.35), (0.74, 1.92), (0.34, 2.38), (-0.2, 2.66), (-0.78, 2.72), (-1.12, 2.56)]
    n, outer, inner = 15, [], []
    for r, (x, y) in enumerate(profile):
        t = r / (len(profile) - 1)
        before, after = profile[max(r - 1, 0)], profile[min(r + 1, len(profile) - 1)]
        along = Vector((after[0] - before[0], after[1] - before[1], 0)).normalized()
        out = Vector((along.y, -along.x, 0))
        line, back = [], []
        for i in range(n):
            u = i / (n - 1) * 2 - 1
            fold = 0.075 * math.cos(i * math.pi) * (1 - 0.35 * t)
            torn = along * (0.16 * math.cos(i * 2.7) - 0.3 * u * u) * t ** 3
            q = Vector((x, y, u * (1.28 - 0.38 * t))) + out * (fold - 0.24 * u * u * (1 - 0.5 * t)) + torn
            line.append(q)
            back.append(q - out * (0.2 - 0.1 * t))
        outer.append(line)
        inner.append(back)
    tones = [p.pick(SEA_STONE, 0.05) for _ in profile]
    p.loft([outer[r] + inner[r][::-1] for r in range(len(profile))], tones)
    # Spalle, cappuccio e lume custodito al riparo.
    p.lathe([(0.42, 0.5), (0.5, 1.1), (0.46, 1.45), (0.2, 1.68)], p.pick(SEA_STONE), 9, (0.2, 0, 0))
    with p.at(0.08, 1.5, 0, ry=-90, rx=18, scale=0.95):
        p.lathe([(0.2, 0), (0.37, 0.12), (0.38, 0.38), (0.24, 0.62), (0.03, 0.78)], p.pick(SEA_STONE), 9)
        p.box((0, 0.3, 0.28), (0.36, 0.42, 0.2), MORTAR, 0.09)
    for s in (-1, 1):
        p.tube([(0.16, 1.42, s * 0.42), (-0.26, 1.06, s * 0.44), (-0.6, 1.0, s * 0.1)], [0.15, 0.16, 0.09], p.pick(SEA_STONE), 6)
    p.box((-0.12, 0.45, 0.34), (1.0, 0.45, 0.42), p.pick(SEA_STONE), 0.12, rough=0.04)
    p.lathe([(0.05, 0.94), (0.13, 1.03), (0.12, 1.18), (0.02, 1.3)], HONEY, 6, (-0.68, 0, 0), layer="glow")
    p.lathe([(0.17, 0.88), (0.15, 0.97)], p.pick(VERDIGRIS), 7, (-0.68, 0, 0))
    rubble(p, 9, 1.1, 1.2, 0.17)
    p.build()


@piece
def wreck():
    """Relitto di un veliero, inclinato sugli scogli: costole, fasciame strappato, albero e vele. Lungo 24, alto 19."""
    p = new("wreck", 79, 0.25)
    rnd = p.random
    with p.at(rx=-9, rz=5):
        length = 11.0

        def section(x):
            """Mezza larghezza, fondo e bordo dello scafo a quella distanza dal centro."""
            t = x / length
            half = 3.1 * max(1 - abs(t) ** 2.6, 0.0) ** 0.6 + 0.1
            return half, 0.4 + 2.4 * max(abs(t) - 0.45, 0) ** 1.7 * 3, 5.0 + 2.6 * t * t + (1.2 if t < -0.62 else 0)

        def side(x, s, h):
            half, low, high = section(x)
            return Vector((x, low + (high - low) * h, s * half * math.sin(min(h * 1.25, 1) * math.pi / 2) ** 0.7))

        p.tube([(x, section(x)[1] - 0.15, 0) for x in range(-11, 12)], 0.32, p.pick(WOOD), 6)
        bow, stern = section(11)[1] - 0.15, section(-11)[1] - 0.15
        p.tube([(10.7, bow - 0.1, 0), (11.6, bow + 1.5, 0), (12.3, bow + 3.4, 0), (12.7, bow + 5.6, 0), (12.3, bow + 7.0, 0), (11.7, bow + 7.2, 0)],
               [0.34, 0.36, 0.34, 0.28, 0.2, 0.1], p.pick(WOOD), 6)
        p.tube([(-10.7, stern - 0.1, 0), (-11.2, stern + 2.4, 0), (-11.4, stern + 5.6, 0)], [0.34, 0.32, 0.26], p.pick(WOOD), 6)
        for k in range(17):
            x = -10.2 + k * 1.27
            for s in (-1, 1):
                stop = 1.0 if s < 0 else rnd.uniform(0.55, 1.05)
                p.tube([side(x, s, h * stop / 7) for h in range(8)], [0.24 - 0.016 * h for h in range(8)], p.pick(WOOD, 0.1), 5)
        # Fasciame: quasi intero dietro, a brandelli davanti.
        for s, keep in ((-1, 0.95), (1, 0.66)):
            for h in range(9):
                x = -10.4
                while x < 10.2:
                    long = rnd.uniform(1.6, 3.6)
                    if rnd.random() < keep * (1.0 if h < 7 or s < 0 else 0.6):
                        a, b = x + 0.04, min(x + long - 0.04, 10.6)
                        h0, h1 = h / 9 + 0.008, (h + 1) / 9 - 0.008
                        q = [side(a, s, h0), side(b, s, h0), side(b, s, h1), side(a, s, h1)]
                        out = Vector((0, 0, s * 0.16))
                        corners = {(-1, -1, -1): q[0], (1, -1, -1): q[1], (1, 1, -1): q[2], (-1, 1, -1): q[3],
                                   (-1, -1, 1): q[0] + out, (1, -1, 1): q[1] + out, (1, 1, 1): q[2] + out, (-1, 1, 1): q[3] + out}
                        p.hexa(corners, p.pick(WOOD, 0.13), 0.04, 0.1)
                    x += long
        # Lanterna di poppa, ancora accesa.
        p.tube([(-11.4, stern + 5.2, 0), (-11.6, 8.8, 0), (-11.9, 9.5, 0)], 0.12, p.pick(IRON), 5)
        p.lathe([(0.12, 9.5), (0.42, 9.8), (0.42, 10.5), (0.1, 10.9)], HONEY, 6, (-11.9, 0, 0), layer="glow")
        p.lathe([(0.52, 10.55), (0.08, 11.2)], p.pick(VERDIGRIS), 6, (-11.9, 0, 0))
        p.lathe([(0.3, 9.4), (0.5, 9.7)], p.pick(VERDIGRIS), 6, (-11.9, 0, 0))
        # Albero maestro spezzato, con il pennone e la vela strappata.
        with p.at(0.5, 1.0, 0, rz=-13):
            p.tube([(0, 0, 0), (0, 9, 0), (0, 17.5, 0)], [0.42, 0.36, 0.22], p.pick(WOOD), 7)
            p.tube([(-4.4, 13.0, 0.4), (4.6, 13.8, 0.4)], [0.16, 0.2], p.pick(WOOD), 6)
            # Una vela sola, gonfia, che si sfrangia verso il basso.
            nx, ny = 16, 9
            hem = [8.2 - 3.4 * abs(math.sin(i * 1.7)) - 2.2 * (i in (4, 5, 11)) + rnd.uniform(-0.4, 0.4) for i in range(nx + 1)]

            def cloth(i, r):
                u, t = i / nx, r / ny
                belly = math.sin(math.pi * u) ** 0.7 * math.sin(math.pi * min(t * 0.8 + 0.02, 1))
                return Vector((-4.2 + 8.6 * u + 0.35 * t * math.sin(u * 5), 13.0 + 0.8 * u - hem[i] * t, 0.45 + 1.5 * belly + 0.1 * math.sin(i * 1.9 + r)))

            for i in range(nx):
                tone = p.pick(SAIL, 0.05)
                for r in range(ny):
                    if (i in (4, 11) and r > 2) or (r > 3 and rnd.random() < 0.10):
                        continue
                    color = darken(tone, 0.32 * (r / ny) ** 2 + 0.12 * (r == 4))
                    quad = [cloth(i, r), cloth(i + 1, r), cloth(i + 1, r + 1), cloth(i, r + 1)]
                    p.add(quad, color)
                    p.add([v - Vector((0, 0, 0.03)) for v in reversed(quad)], darken(color, 0.25))
            for x, foot in ((-4.2, -8.5), (4.4, 8.5)):
                p.tube([(x, 13.3, 0.4), ((x + foot) / 2 - 0.2, 7.6, 1.2), (foot, 3.4, 1.8)], 0.05, p.pick(IRON), 4)
            p.tube([(0, 17.2, 0), (6.5, 11.0, 0), (11.4, 6.5, 0)], 0.05, p.pick(IRON), 4)
    columns(p, [(rnd.uniform(-12, 12), rnd.uniform(-3.4, 3.2), rnd.uniform(0.7, 1.2), rnd.uniform(0.0, 1.7)) for _ in range(26)])
    p.build(False)


@piece
def basalt():
    """Gradinata di colonne di basalto, larga 9: riva e fondali. Alta 6."""
    p = new("basalt", 81, 0.35)
    rnd = p.random
    spots = []
    for row in range(5):
        for k in range(8):
            x = -4.0 + k * 1.16 + 0.58 * (row % 2)
            tall = 6.0 * math.exp(-((x + 0.6) / 2.9) ** 2) * (1 - row * 0.17) + rnd.uniform(-0.45, 0.6)
            spots.append((x, -2.6 + row * 1.0, 0.64, max(tall, 0.15)))
    columns(p, spots)
    p.build()


@piece
def basalt_arch():
    """Arco naturale di basalto, largo 16 e alto 13, con la bandiera di catene e un lume appeso."""
    p = new("basalt_arch", 83, 0.35)
    rnd = p.random
    for s in (-1, 1):
        spots = []
        for row in range(4):
            for k in range(5):
                x = s * (5.2 + k * 1.1 + 0.5 * (row % 2))
                spots.append((x, -1.9 + row * 1.1, 0.68, 11.6 - k * 1.7 - row * 1.0 + rnd.uniform(-0.8, 0.8)))
        columns(p, spots)
    # La volta: colonne sospese, più corte verso il centro.
    for row in range(3):
        for k in range(10):
            x = -5.0 + k * 1.11 + 0.5 * (row % 2)
            low = 11.3 - 0.075 * x * x * 1.6 + rnd.uniform(-0.6, 0.4) + row * 0.5
            top = 13.2 - 0.05 * x * x + rnd.uniform(-0.4, 0.4) - row * 0.5
            color = p.pick(BASALT, 0.1)
            p.lathe([(0.42, low), (0.68, low + 0.35), (0.68, top - 0.2), (0.5, top)], [color, color, lighten(color, 0.1), lighten(color, 0.18)], 6, (x, 0, -1.6 + row * 1.1))
    chain(p, 0.4, 0.2, 7.6, 11.2, 0.2)
    with p.at(0.4, 6.4, 0.2):
        p.lathe([(0.1, 0), (0.46, 0.22), (0.46, 0.92), (0.08, 1.24)], HONEY, 6, layer="glow")
        p.lathe([(0.3, -0.14), (0.56, 0.16)], p.pick(VERDIGRIS), 6)
        p.lathe([(0.6, 0.92), (0.12, 1.42)], p.pick(VERDIGRIS), 6)
        for i in range(6):
            a = math.tau * (i + 0.5) / 6
            p.tube([spin(a, 0.52, 0.1), spin(a, 0.52, 0.98)], 0.04, p.pick(IRON), 4)
    p.build()


@piece
def hidden_slab():
    """Pietra dei guardiani, 4 x 0.6 x 2.6, che esiste solo alla luce del lume. Origine al centro della superficie."""
    p = new("hidden_slab", 111, 0)
    rnd = p.random
    x = -2.0
    for wide in (0.95, 1.05, 1.05, 0.95):
        for z, deep in ((-0.66, 1.28), (0.66, 1.28)):
            p.box((x + wide / 2, -0.19, z), (wide - 0.05, 0.38, deep - 0.04), p.pick(PALE + SEA_STONE, 0.08), 0.05, rough=0.015)
        x += wide
    # Il bordo di bronzo con un solco di luce, e sotto la pietra spezzata che non tocca niente.
    p.box((0, -0.45, 0), (3.6, 0.2, 2.3), p.pick(VERDIGRIS), 0.05)
    p.box((0, -0.40, 1.17), (3.5, 0.05, 0.06), HONEY, 0.01, layer="glow")
    for k in range(11):
        sx, sz = rnd.uniform(-1.6, 1.6), rnd.uniform(-0.8, 0.9)
        r = rnd.uniform(0.16, 0.36)
        tall = rnd.uniform(0.35, 1.05) * (1.15 - abs(sx) / 2.2)
        p.loft([[Vector((sx + math.cos(math.tau * i / 5 + k) * r * w, y, sz + math.sin(math.tau * i / 5 + k) * r * w)) for i in range(5)]
                for y, w in ((-0.5, 1.0), (-0.5 - tall * 0.55, 0.62), (-0.5 - tall, 0.06))], p.pick(BASALT, 0.12))
    # Il segno dei guardiani sul fronte: una falce con il lume dentro.
    with p.at(0, -0.36, 1.24):
        p.lathe([(0.02, -0.17), (0.12, -0.06), (0.12, 0.05), (0.02, 0.17)], HONEY, 6, layer="glow")
        moon = [Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 0.02)) for a in (math.radians(d) for d in range(140, 401, 26))]
        p.tube(moon, [0.02 + 0.05 * math.sin(math.pi * i / (len(moon) - 1)) for i in range(len(moon))], p.pick(BRONZE), 5)
    for s in (-1, 1):
        for y in (0.004,):
            p.box((s * 1.0, y, 0), (0.5, 0.012, 0.05), HONEY, 0.004, layer="glow")
            p.box((s * 1.0, y, 0), (0.05, 0.012, 0.5), HONEY, 0.004, layer="glow")
    p.build(False)


@piece
def sea_lantern():
    """Lume dei naufraghi: palo ricurvo con lanterna e corde. Alto 4.6."""
    p = new("sea_lantern", 85, 0.2)
    rubble(p, 14, 0.8, 0.7, 0.28)
    p.tube([(0, -0.1, 0), (0.05, 1.6, 0), (-0.06, 3.3, 0), (0.18, 4.2, 0), (0.75, 4.6, 0), (1.2, 4.35, 0)], [0.17, 0.15, 0.13, 0.11, 0.09, 0.05], p.pick(WOOD), 6)
    for y in (0.9, 1.05, 2.7, 2.84):
        p.lathe([(0.19, y), (0.21, y + 0.06), (0.19, y + 0.12)], p.pick(SAIL), 7)
    chain(p, 1.18, 0, 3.72, 4.3, 0.08)
    with p.at(1.18, 2.88, 0):
        p.lathe([(0.06, 0), (0.24, 0.14), (0.24, 0.56), (0.05, 0.76)], HONEY, 6, layer="glow")
        p.lathe([(0.16, -0.08), (0.31, 0.1)], p.pick(VERDIGRIS), 6)
        p.lathe([(0.34, 0.56), (0.06, 0.88)], p.pick(VERDIGRIS), 6)
        for i in range(6):
            a = math.tau * (i + 0.5) / 6
            p.tube([spin(a, 0.28, 0.06), spin(a, 0.28, 0.6)], 0.022, p.pick(IRON), 4)
    p.build()


def around(a, r, y, squash):
    """Punto sulla parete di fondo di una torre vista da dentro: a = 0 a destra, pi greco a sinistra."""
    return Vector((math.cos(a) * r, y, -math.sin(a) * r * squash))


@piece
def faro_well():
    """La torre da dentro: mezza canna di pietra alta 20, con due scale a chiocciola, feritoie e nicchie. Si impila."""
    p = new("faro_well", 101, 0.3)
    rnd = p.random
    wide, squash, sides = 23.0, 0.72, 26
    slits = [(0.95, 5.0), (1.57, 12.6), (2.2, 6.2), (1.0, 15.6), (2.15, 16.4)]

    def slit(a, y):
        return any(abs(a - at) < 0.075 and abs(y - mid) < 2.3 for at, mid in slits)

    y, course = 0.0, 0
    while y < 19.9:
        tall = 20.0 - y if 20.0 - y < 2.2 else rnd.uniform(1.25, 1.7)
        for i in range(-1, sides + 1):
            a0, a1 = math.pi * (i + 0.5 * (course % 2)) / sides, math.pi * (i + 1 + 0.5 * (course % 2)) / sides
            if slit((a0 + a1) / 2, y + tall / 2):
                continue
            bump = rnd.uniform(-0.16, 0.2)
            corners = {}
            for a, t in ((-1, a0 + 0.004), (1, a1 - 0.004)):
                for b in (-1, 1):
                    for c in (-1, 1):
                        corners[(a, b, c)] = around(t, wide - bump if c > 0 else wide + 1.0, y + 0.04 if b < 0 else y + tall - 0.04, squash)
            middle = around((a0 + a1) / 2, wide, y, squash)
            inward = Vector((-middle.x, 0, -middle.z)).normalized()
            p.hexa(corners, p.pick(PALE if course % 8 == 0 else SEA_STONE, 0.12), 0.12, keep=lambda n, inward=inward: n.dot(inward) > -0.2)
        y += tall
        course += 1
    # Il buio fra le pietre e la luna dalle feritoie.
    for i in range(sides):
        a0, a1 = math.pi * i / sides, math.pi * (i + 1) / sides
        p.add([around(a0, wide + 0.4, 0, squash), around(a0, wide + 0.4, 20, squash), around(a1, wide + 0.4, 20, squash), around(a1, wide + 0.4, 0, squash)], MORTAR)
    for at, mid in slits:
        with p.at(*around(at, wide + 0.3, mid, squash), ry=90 - math.degrees(-at) + 180):
            p.box((0, 0, 0.1), (1.5, 4.4, 0.1), hexes("9db4e8")[0], 0.02, layer="glass")
            for x in (-0.3, 0.3):
                p.box((x, 0, 0.25), (0.08, 4.4, 0.08), p.pick(IRON), 0.01)
            p.arch_stones(0, 1.7, 1.7, 1.1, 0.45, 0.8, 0.9, PALE, 5)
            for side in (-1, 1):
                yy = -2.6
                while yy < 3.0:
                    tall = rnd.uniform(0.9, 1.3)
                    p.box((side * 1.95, yy + tall / 2, 0.5), (2.2, tall - 0.06, 1.0), p.pick(SEA_STONE, 0.12), 0.1, rough=0.04)
                    yy += tall
            p.box((0, 3.1, 0.4), (5.6, 0.9, 0.9), p.pick(SEA_STONE), 0.1)
            p.box((0, -2.35, 0.8), (2.3, 0.4, 1.2), p.pick(PALE), 0.08)
    # Due scale parallele: ognuna sale di 10 lungo il fondo, da destra a sinistra. Un tratto è crollato.
    steps = 58
    for k, (gap0, gap1) in enumerate(((0.62, 0.72), (0.2, 0.27))):
        for i in range(steps):
            t = i / (steps - 1)
            if gap0 < t < gap1 or rnd.random() < 0.03:
                continue
            a, yy = math.pi * (0.02 + 0.96 * t), k * 10 + t * 10
            with p.at(*around(a, wide - 1.3, yy, squash), ry=math.degrees(a) - 90):
                p.box((0, 0, 0), (1.35, 0.34, 2.9), p.pick(PALE if i % 7 == 0 else SEA_STONE, 0.1), 0.07, rough=0.03)
                p.box((0, -0.55, -0.7), (0.7, 0.8, 1.3), p.pick(SEA_STONE), 0.08, taper=1.3)
                if i % 4 == 0:
                    p.box((0, 0.85, 1.25), (0.12, 1.5, 0.12), p.pick(IRON), 0.02)
                if i % 16 == 9:
                    p.lathe([(0.03, 1.5), (0.2, 1.66), (0.2, 2.0), (0.03, 2.26)], HONEY, 6, (0, 0, 1.25), layer="glow")
    # Guardiani di pietra, ognuno sulla sua mensola.
    for a, yy in ((0.62, 11.6), (2.55, 1.9)):
        with p.at(*around(a, wide - 0.9, yy, squash), ry=math.degrees(a) - 90):
            p.box((0, -0.35, 0), (2.4, 0.6, 2.0), p.pick(PALE), 0.12)
            p.lathe([(0.2, -1.9), (1.0, -0.65)], p.pick(SEA_STONE), 8)
            hooded(p, 4.4)
    p.build(False)


def gear(p, r, thick, teeth, colors, spokes=6):
    """Ruota dentata nel piano x, y, con il centro nell'origine."""
    n = teeth * 2
    ring = lambda radius, z: [Vector((math.cos(math.tau * i / n) * radius, math.sin(math.tau * i / n) * radius, z)) for i in range(n)]
    outer, inner = r, r * 0.78
    for i in range(n):
        j = (i + 1) % n
        color = p.pick(colors, 0.1)
        for z, flip in ((thick / 2, False), (-thick / 2, True)):
            a, b = ring(outer, z), ring(inner, z)
            face = [b[i], a[i], a[j], b[j]]
            p.add(face[::-1] if flip else face, color)
        a0, a1, b0, b1 = ring(outer, -thick / 2), ring(outer, thick / 2), ring(inner, -thick / 2), ring(inner, thick / 2)
        p.add([a0[i], a0[j], a1[j], a1[i]], lighten(color, 0.12))
        p.add([b0[j], b0[i], b1[i], b1[j]], darken(color, 0.2))
        if i % 2 == 0:
            t = math.tau * (i + 0.5) / n
            with p.at(math.cos(t) * r * 1.03, math.sin(t) * r * 1.03, 0, rz=math.degrees(t)):
                p.box((0, 0, 0), (r * 0.13, r * 3.0 / teeth, thick * 0.9), color, 0.05)
    for i in range(spokes):
        t = math.tau * i / spokes
        with p.at(math.cos(t) * r * 0.43, math.sin(t) * r * 0.43, 0, rz=math.degrees(t)):
            p.box((0, 0, 0), (r * 0.76, r * 0.1, thick * 0.6), p.pick(colors), 0.05)
    with p.at(0, 0, 0, rx=90):
        p.lathe([(r * 0.12, -thick), (r * 0.18, -thick * 0.7), (r * 0.18, thick * 0.7), (r * 0.12, thick)], p.pick(GOLD), 12)


@piece
def faro_gear():
    """Ruota del meccanismo che un tempo girava la lente. Raggio 3, si guarda di fronte."""
    p = new("faro_gear", 103, 0.1)
    gear(p, 3.0, 0.5, 18, VERDIGRIS + BRONZE)
    p.build(False)


@piece
def faro_weight():
    """Il contrappeso della lente: una campana di pietra e bronzo appesa a due catene. L'origine è in alto, scende di 16."""
    p = new("faro_weight", 105, 0.15)
    for x in (-0.8, 0.8):
        chain(p, x, 0, -11.2, 0.0, 0.16)
    p.lathe([(0.3, -10.6), (1.1, -11.0), (1.25, -11.6), (1.7, -12.0), (1.9, -14.6), (2.1, -15.0), (1.9, -15.4), (0.9, -16.0)],
            [p.pick(VERDIGRIS), p.pick(GOLD), p.pick(VERDIGRIS), p.pick(SEA_STONE), p.pick(SEA_STONE), p.pick(GOLD), p.pick(VERDIGRIS)], 14)
    for i in range(7):
        a = math.tau * i / 7
        with p.at(*spin(a, 1.86, -13.2), ry=90 - math.degrees(a)):
            p.lathe([(0.02, -0.75), (0.28, -0.2), (0.28, 0.3), (0.02, 0.8)], AMBER if i % 2 else p.pick(GOLD), 6, layer="glow" if i % 2 else "stone")
    p.build(False)


@piece
def wind_window():
    """La finestra da cui entra il vento, vista di taglio: stipiti, architrave, grata sfondata. Alta 6, guarda verso -x."""
    p = new("wind_window", 107, 0.25)
    for z in (-3.1, 1.2):
        yy = 0.0
        while yy < 5.9:
            tall = min(p.random.uniform(0.8, 1.2), 6.0 - yy)
            p.box((0, yy + tall / 2, z), (1.1 + p.random.uniform(-0.1, 0.12), tall - 0.05, 0.9), p.pick(PALE, 0.1), 0.09, rough=0.03)
            yy += tall
    p.box((0, 6.2, -1.0), (1.5, 0.7, 5.6), p.pick(PALE), 0.12)
    p.box((-0.1, 0.05, -1.0), (1.7, 0.3, 5.2), p.pick(PALE), 0.1)
    for z, y0, y1 in ((-2.2, 3.4, 5.9), (-1.4, 4.4, 5.9), (-0.6, 5.0, 5.9), (0.2, 3.9, 5.9), (-2.2, 0.2, 1.3), (0.2, 0.2, 0.9)):
        p.tube([(0, y0, z), (0.1, (y0 + y1) / 2, z), (0, y1, z)], 0.07, p.pick(IRON), 5)
    p.tube([(0, 5.0, -2.7), (0.05, 4.9, -1.0), (0, 5.0, 0.8)], 0.07, p.pick(IRON), 5)
    p.build(False)


@piece
def lantern_bay():
    """Una campata della lanterna in cima al faro: colonne di bronzo, vetri rotti, arco. Larga 8, alta 13."""
    p = new("lantern_bay", 109, 0.12)
    rnd = p.random
    for x in (-4.0, 4.0):
        p.lathe([(0.85, 0), (0.9, 0.5), (0.6, 0.8), (0.42, 1.2), (0.36, 8.6), (0.6, 9.0), (0.75, 9.4)], [p.pick(c) for c in (PALE, PALE, VERDIGRIS, VERDIGRIS, VERDIGRIS, GOLD)], 12, (x, 0, 0))
    p.box((0, 0.45, 0), (7.4, 0.9, 0.9), p.pick(PALE), 0.12)
    for yy in (0.95, 3.6, 6.3, 9.0):
        p.box((0, yy, 0), (7.5, 0.16, 0.2), p.pick(VERDIGRIS), 0.03)
    for x in (-1.35, 1.35):
        p.box((x, 4.95, 0), (0.16, 8.0, 0.2), p.pick(VERDIGRIS), 0.03)
    # I vetri rimasti, con i bordi spezzati.
    for i, x in enumerate((-2.62, 0.0, 2.62)):
        for q in range(3):
            y0 = 1.05 + 2.68 * q
            fate = rnd.random()
            if fate < 0.45:
                continue
            w, h = 1.16, 2.45
            points = [(-w, 0), (w, 0), (w, h), (-w, h)] if fate > 0.78 else [(-w, 0), (w, 0), (w, h * rnd.uniform(0.3, 0.9)), (rnd.uniform(-0.5, 0.6), h * rnd.uniform(0.2, 0.5)), (-w, h * rnd.uniform(0.5, 1.0))]
            p.add([Vector((x + a, y0 + b, 0)) for a, b in points], mix(hexes("7f8fd0")[0], hexes("e8d6b4")[0], rnd.uniform(0, 0.3)), "glass")
    arch = arch_path(8.0, 3.4, 10)
    p.tube([(q.x, 9.4 + q.y, 0) for q, _ in arch], 0.3, p.pick(VERDIGRIS), 6)
    p.tube([(q.x * 0.86, 9.4 + q.y * 0.82, 0) for q, _ in arch], 0.1, p.pick(GOLD), 5)
    crown(p, 0.5, 12.7)
    p.build(False)


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for name in names or PIECES:
    PIECES[name]()
