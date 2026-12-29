"""Forme usate da più pezzi: corone, vesti, spade, macerie, radici, catene."""
import math

from mathutils import Vector
from stone_kit import BRONZE, DARK, GOLD, IRON, PALE, STONE


def crown(p, r, y=0.0, colors=GOLD, points=8, squash=1.0):
    p.lathe([(r * 1.02, y), (r * 1.1, y + 0.04), (r * 1.08, y + r * 0.42), (r * 0.98, y + r * 0.44), (r * 0.96, y)], p.pick(colors), 16, squash=squash, caps=False)
    for i in range(points):
        t = math.tau * (i + 0.5) / points
        tall = r * (0.95 if i % 2 else 0.6)
        with p.at(math.cos(t) * r * 1.03, y + r * 0.36, math.sin(t) * r * 1.03 * squash, ry=90 - math.degrees(t), rx=8):
            p.box((0, tall / 2, 0), (r * 0.42, tall, r * 0.12), p.pick(colors), r * 0.03, taper=0.12)


def robe(p, stations, colors, folds=11, depth=0.09):
    """Veste a pieghe: stations = [(raggio x, raggio z, y, z)]."""
    n = folds * 2
    rings = []
    for k, (rx, rz, y, z) in enumerate(stations):
        fade = 1 - k / (len(stations) - 1) * 0.8
        rings.append([Vector((math.cos(t) * rx * (1 + depth * fade * (-1) ** i), y, z + math.sin(t) * rz * (1 + depth * fade * (-1) ** i)))
                      for i, t in enumerate(math.tau * i / n for i in range(n))])
    p.loft(rings, [p.pick(colors, 0.06) for _ in rings])


def sword(p, length, width, blade, metal):
    """Spada con la punta a y=0 e la lama lungo y."""
    half = width / 2
    p.loft([[Vector((x * k, y, z * k)) for x, z in ((-half, 0), (0, half * 0.4), (half, 0), (0, -half * 0.4))]
            for y, k in ((0, 0.05), (width * 1.3, 0.85), (length * 0.72, 1.0))], blade)
    p.box((0, length * 0.74, 0), (width * 4.2, width * 0.55, width * 0.8), p.pick(metal), width * 0.15)
    for s in (-1, 1):
        p.box((s * width * 2.1, length * 0.725, 0), (width * 0.6, width * 0.9, width * 0.9), p.pick(metal), width * 0.18)
    p.lathe([(width * 0.24, length * 0.75), (width * 0.3, length * 0.85), (width * 0.22, length * 0.95)], p.pick(metal), 6)
    p.lathe([(width * 0.2, length * 0.94), (width * 0.5, length * 0.97), (width * 0.5, length), (width * 0.2, length * 1.03)], p.pick(metal), 8)


def rubble(p, count, wide, deep, size, tall=0.0):
    rnd = p.random
    for _ in range(count):
        t, r = rnd.uniform(0, math.tau), math.sqrt(rnd.random())
        x, z = math.cos(t) * r * wide, math.sin(t) * r * deep
        s = size * rnd.uniform(0.35, 1.3) * (1.2 - 0.5 * r)
        with p.at(x, s * 0.35 + tall * (1 - r) ** 1.3 * rnd.uniform(0.6, 1), z, rx=rnd.uniform(-35, 35), ry=rnd.uniform(0, 360), rz=rnd.uniform(-35, 35)):
            p.box((0, 0, 0), (s * rnd.uniform(1, 1.8), s, s * rnd.uniform(0.8, 1.4)), p.pick(STONE + PALE[:1], 0.12), 0.07, rough=s * 0.12)


def wander(p, start, end, count, sway):
    a, b = Vector(start), Vector(end)
    return [a.lerp(b, i / (count - 1)) + Vector([p.random.uniform(-sway, sway) * math.sin(math.pi * min(i / (count - 1) * 1.2, 1)) for _ in range(3)]) for i in range(count)]


def chain(p, x, z, y0, y1, r=0.13):
    y, k = y0, 0
    while y < y1:
        ring = [(x + (r * 0.62 * math.cos(t) if k % 2 else 0), y + r * 1.2 * math.sin(t), z + (0 if k % 2 else r * 0.62 * math.cos(t))) for t in (math.tau * i / 6 for i in range(7))]
        p.tube(ring, 0.032, p.pick(IRON), 4)
        y, k = y + r * 1.75, k + 1
