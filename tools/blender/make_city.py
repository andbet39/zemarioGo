"""La città sommersa: campane, zattere e i pezzi dei suoi quartieri.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_city.py -- [pezzi]
Tutti insieme, con importazione in Godot: tools/blender/build.sh
"""
import math
import re
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stone_kit import *  # noqa: E402,F403

PIECES = {}
#: Acqua alta, media, bassa: gli stessi colori di Water.COLORS.
SIGN = [hexes("f0b43c ffcf62 d99a2c"), hexes("35a8e0 5cc4f0 2587c4"), hexes("e0483c f26a52 c0342f")]
WOOD = hexes("7a5240 8a6049 6a4638 966c50")
#: Legno sbiancato dal lago: gli appoggi devono vedersi anche nell'ombra blu.
PALE = hexes("f0dcb4 e6cda0 f6e6c6")
ROPE = hexes("c9a873 b89562")
IRON = hexes("4a5068 59607a")
SAIL = hexes("cfbd9d b9a585")
LIME = hexes("d9c7a8 cdb795 e4d6bb c4ad8e d3bfa6 dccab4")
ROSE = hexes("b9705f a86252 c57f6a")
IVORY = hexes("ece0c8 e2d3b6 f0e7d4")
COPPER = hexes("4c9c8b 3f8a82 5cad97 47938a")
GOLDEN = hexes("e0ab4e c98f3a edc06a")
TILE = hexes("2f9fa6 2b6f9e 58c0b4 e9b85a d9604c 23507f")
CORAL = hexes("e8664f f0866a d44e64 f2a65e")
KELP = hexes("2f7d63 3c9470 276a5c")
STRIPE = hexes("b5463f a13b39")
DEEP = hexes("16324a")[0]
WARM = hexes("ffb04a")[0]
FAR = (0.10, 0.29, 0.36)
#: Le quote di Water.HEIGHTS.
HEIGHTS = [-0.6, -5.6, -10.6]


def piece(function):
    PIECES[function.__name__] = function
    return function


def new(name, seed, moss=0.0):
    p = Piece(name, seed, "city")
    p.moss = moss
    return p


def plank(p, a, b, width, thick=0.09, wood=WOOD):
    a, b = Vector(a), Vector(b)
    d, middle = b - a, (a + b) / 2
    with p.at(middle.x, middle.y, middle.z, rz=math.degrees(math.atan2(d.y, d.x)), rx=p.random.uniform(-2, 2)):
        p.box((0, 0, 0), (d.length, thick, width), p.pick(wood, 0.08), 0.025, 0.12, 0.015)


def waves(p, x, y, z, level, size=1.0):
    """Il segno del livello: tre onde per l'acqua alta, due per la media, una per la bassa."""
    count = 3 - level
    for k in range(count):
        at = y + (k - (count - 1) / 2) * 0.24 * size
        path = [(x + (i / 8 - 0.5) * 1.1 * size, at + math.sin(i / 8 * math.tau * 1.5) * 0.07 * size, z) for i in range(9)]
        p.tube(path, 0.036 * size, lighten(SIGN[level][1], 0.25), 4, layer="glow")


def bell(p, level, metal):
    """La campana di un livello. L'origine è il perno."""
    body = hexes(metal)
    p.lathe([(0.98, -0.02), (1.02, 0.10), (0.88, 0.28), (0.70, 0.75), (0.62, 1.25), (0.50, 1.55), (0.22, 1.70)],
            [lighten(p.pick(body), 0.14)] + [p.pick(body, 0.03)] * 6, 18, (0, -1.95, 0))
    for y, r in ((-1.60, 0.84), (-0.75, 0.655)):
        p.lathe([(r, y), (r + 0.045, y + 0.05), (r - 0.01, y + 0.10)], p.pick(SIGN[level]), 18)
    waves(p, 0, -1.18, 0.80, level, 0.86)
    p.tube([(0, -0.3, 0), (0, -1.9, 0)], 0.05, p.pick(IRON), 6)
    p.lathe([(0.05, -2.22), (0.17, -2.1), (0.05, -1.95)], p.pick(IRON), 8)
    p.tube([(0, -0.28, 0), (0, 0.05, 0)], 0.09, p.pick(IRON), 6)
    p.build(ground=False)


@piece
def bell_gold():
    bell(new("bell_gold", 22), 0, "d9a53e c8932f")


@piece
def bell_azure():
    bell(new("bell_azure", 23), 1, "3c86b4 2f749f")


@piece
def bell_red():
    bell(new("bell_red", 24), 2, "b04a3a 9c3c30")


@piece
def gag():
    """Il bavaglio dei goblin: una vela rattoppata legata attorno a una campana. L'origine è lo stesso perno."""
    p = new("gag", 25)
    rnd = p.random
    sides = 18
    rows = [(0.16, -0.16), (0.60, -0.30), (0.82, -0.72), (0.95, -1.2), (1.05, -1.62), (1.16, -2.0), (1.06, -2.3)]
    folds = [rnd.uniform(-0.05, 0.05) for _ in range(sides)]
    rings = [[Vector((math.cos(math.tau * i / sides) * (r + folds[i]), y + (rnd.uniform(-0.12, 0.05) if k == len(rows) - 1 else 0), math.sin(math.tau * i / sides) * (r + folds[i])))
              for i in range(sides)] for k, (r, y) in enumerate(rows)]
    p.loft(rings, [p.pick(SAIL, 0.06) for _ in rows])
    # Due giri di corda, un nodo e una toppa: si capisce che qualcuno l'ha legata.
    for r, y in ((0.90, -0.88), (1.12, -1.72)):
        p.tube([(math.cos(math.tau * i / 16) * r, y + 0.03 * math.sin(i * 2.1), math.sin(math.tau * i / 16) * r) for i in range(17)], 0.055, p.pick(ROPE), 5)
    p.lathe([(0.02, -0.14), (0.15, -0.03), (0.12, 0.10), (0.02, 0.15)], p.pick(ROPE), 7, (0.12, -1.72, 1.15))
    for s in (-1, 1):
        p.tube([(0.12, -1.74, 1.17), (0.12 + s * 0.16, -1.95, 1.26), (0.12 + s * 0.12, -2.25, 1.24)], [0.045, 0.04, 0.03], p.pick(ROPE), 5)
    with p.at(-0.36, -1.32, 0.95, rz=14, rx=-14, ry=-20):
        p.box((0, 0, 0), (0.42, 0.36, 0.05), hexes("a13b39")[0], 0.015, 0.1)
    p.build(ground=False)


@piece
def raft():
    """Assi su quattro barili. L'origine è al centro della superficie."""
    p = new("raft", 43)
    for i in range(6):
        z = -1.05 + i * 0.42
        plank(p, (-1.5, -0.06, z), (1.5, -0.06 + p.random.uniform(-0.02, 0.02), z), 0.38, 0.11)
    for x in (-1.0, 1.0):
        for z in (-0.6, 0.6):
            with p.at(x, -0.42, z, rx=90):
                p.lathe([(0.24, -0.5), (0.31, -0.2), (0.31, 0.2), (0.24, 0.5)], p.pick(WOOD), 9)
                for y in (-0.25, 0.2):
                    p.lathe([(0.315, y), (0.325, y + 0.04), (0.315, y + 0.08)], p.pick(IRON), 9)
        p.tube([(x, 0.0, -1.2), (x, 0.02, 0), (x, 0.0, 1.2)], 0.035, p.pick(ROPE), 5)
    p.build(ground=False)


@piece
def bomb():
    """La bomba dei goblin, con la miccia accesa. L'origine è al centro della palla."""
    p = new("bomb", 51)
    iron = hexes("33364c 3c4058 2b2d42")
    rows = [(0.02, -0.30), (0.17, -0.25), (0.27, -0.13), (0.30, 0.0), (0.27, 0.13), (0.17, 0.25)]
    p.lathe(rows, [p.pick(iron, 0.03) for _ in rows], 12)
    p.lathe([(0.12, 0.23), (0.13, 0.34), (0.02, 0.35)], hexes("d49742")[0], 9)
    p.tube([(0, 0.33, 0), (0.03, 0.43, 0), (0.12, 0.50, 0)], 0.028, p.pick(ROPE), 5)
    p.lathe([(0.02, -0.07), (0.075, 0.0), (0.05, 0.07), (0.01, 0.13)], hexes("ffc45a")[0], 7, (0.13, 0.52, 0), layer="glow")
    p.build(ground=False)



def finish(p, haze=0.0, wet=False):
    """Chiude un pezzo: `haze` lo allontana nella foschia, `wet` lo tinge d'alghe sotto l'acqua alta."""
    done = []
    for face, color in p.faces["stone"]:
        middle = sum(face, Vector()) / len(face)
        if wet:
            t = smooth((HEIGHTS[0] + 0.6 - middle.y + 0.35 * noise.noise(middle * 0.7)) / 0.7)
            green = max(0, noise.noise(middle * 0.45 + Vector((3, 9, 1))))
            color = mix(color, mix(mix(color, (0.13, 0.36, 0.36), 0.62), (0.24, 0.52, 0.36), green * 0.7), t)
        done.append((face, mix(color, FAR, haze)))
    p.faces["stone"] = done
    p.faces["glow"] = [(f, mix(c, FAR, haze * 0.4)) for f, c in p.faces["glow"]]
    p.build(ground=False)


def smooth(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def round_cut(x, spring, r):
    """Foro ad arco tondo per masonry()."""
    def hole(low, high):
        y = max(low - spring, 0)
        if y >= r:
            return None
        half = math.sqrt(r * r - y * y)
        return x - half, x + half
    return hole


def band(p, x0, x1, level, z, tall=0.5):
    x = x0
    while x < x1 - 0.02:
        wide = min(p.random.uniform(0.3, 0.52), x1 - x)
        for row in range(2):
            y = HEIGHTS[level] - tall / 2 + tall / 2 * (row + 0.5)
            p.box((x + wide / 2, y, z + p.random.uniform(0, 0.03)), (wide - 0.04, tall / 2 - 0.04, 0.12), p.pick(SIGN[level], 0.08), 0.02, 0.12, keep=lambda n: n.z > 0.2)
        x += wide


def ring(p, x, spring, width, thick, z, depth, n=11, colors=(IVORY, ROSE)):
    """Conci a righe di un arco tondo."""
    for i in range(n):
        corners = {}
        for s, a in ((-1, math.pi * (1 - i / n) - 0.012), (1, math.pi * (1 - (i + 1) / n) + 0.012)):
            for t in (-1, 1):
                r = width / 2 + (thick if t > 0 else 0)
                for d in (-1, 1):
                    corners[(s, t, d)] = Vector((x + math.cos(a) * r, spring + math.sin(a) * r, z + d * depth / 2))
        p.hexa(corners, p.pick(colors[i % 2], 0.05), 0.05, 0.12)


def pillar(p, x, y, z, h, r=0.26, gold=True):
    p.box((x, y + 0.14, z), (r * 3.1, 0.28, r * 3.1), p.pick(LIME), 0.06)
    p.lathe([(r * 1.4, 0.28), (r * 1.45, 0.38), (r * 1.1, 0.48)], p.pick(IVORY), 12, (x, y, z))
    p.lathe([(r * 1.05, 0.48), (r * 1.08, h * 0.4), (r * 0.92, h - 0.62)], p.pick(IVORY), 12, (x, y, z))
    if gold:
        for k in (0.55, h - 0.72):
            p.lathe([(r * 1.12, k), (r * 1.2, k + 0.05), (r * 1.1, k + 0.10)], p.pick(GOLDEN), 12, (x, y, z))
    p.lathe([(r * 0.95, h - 0.62), (r * 1.15, h - 0.5), (r * 1.75, h - 0.22)], p.pick(LIME), 8, (x, y, z))
    p.box((x, y + h - 0.11, z), (r * 3.6, 0.22, r * 3.6), p.pick(LIME), 0.05)


def cupola(p, x, y, z, r, n=16, onion=1.0, finial=True):
    prof = [(r * 0.98, 0), (r * 1.06 * onion, r * 0.22), (r * 1.05 * onion, r * 0.45), (r * 0.92, r * 0.70), (r * 0.68, r * 0.93), (r * 0.38, r * 1.12),
            (r * 0.14, r * 1.30), (r * 0.05, r * 1.42)]
    p.inside = 0.6
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        color = p.pick(COPPER, 0.10)
        # Dietro non si vede mai.
        if math.sin((a0 + a1) / 2) < -0.35:
            continue
        for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
            quad = [Vector((x + math.cos(a) * rr, y + yy, z + math.sin(a) * rr)) for a, rr, yy in ((a0, r0, y0), (a0, r1, y1), (a1, r1, y1), (a1, r0, y0))]
            p.add(quad, mix(color, (0.80, 0.55, 0.33), max(0, noise.noise(quad[0] * 0.8)) * 0.8))
        p.tube([Vector((x + math.cos(a0) * rr * 1.01, y + yy, z + math.sin(a0) * rr * 1.01)) for rr, yy in prof], [r * 0.028] * len(prof), lighten(p.pick(COPPER), 0.12), 4)
    if finial:
        p.lathe([(r * 0.10, r * 1.38), (r * 0.13, r * 1.46), (r * 0.05, r * 1.54), (r * 0.11, r * 1.64), (r * 0.03, r * 1.74), (r * 0.004, r * 2.05)], p.pick(GOLDEN), 8, (x, y, z))
    p.lathe([(r * 1.10, -0.22), (r * 1.14, -0.12), (r * 1.04, 0.03)], p.pick(IVORY), n * 2, (x, y, z))


def lamp(p, x, y, z, s=1.0, hang=0.0):
    if hang:
        p.tube([(x, y + hang, z), (x, y + 0.42 * s, z)], 0.018, p.pick(ROPE), 4)
    p.lathe([(0.05 * s, 0.40 * s), (0.20 * s, 0.30 * s), (0.17 * s, 0.26 * s)], p.pick(IRON), 6, (x, y, z))
    p.lathe([(0.12 * s, 0.02), (0.16 * s, 0.13 * s), (0.12 * s, 0.27 * s)], hexes("ff8f2e")[0], 6, (x, y, z), layer="glow")
    p.lathe([(0.17 * s, -0.04 * s), (0.15 * s, 0.03 * s)], p.pick(IRON), 6, (x, y, z))
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        p.tube([(x + math.cos(a) * 0.165 * s, y, z + math.sin(a) * 0.165 * s), (x + math.cos(a) * 0.175 * s, y + 0.29 * s, z + math.sin(a) * 0.175 * s)], 0.014 * s, p.pick(IRON), 4)


def crate(p, x, y, z, ry=0, size=0.8):
    with p.at(x, y, z, ry=ry, scale=size / 0.8):
        p.box((0, 0.4, 0), (0.8, 0.78, 0.8), p.pick(WOOD), 0.03, 0.14)
        for a in (-1, 1):
            p.box((a * 0.36, 0.4, 0.41), (0.12, 0.80, 0.05), p.pick(WOOD), 0.02)
            p.box((0, 0.4 + a * 0.34, 0.41), (0.8, 0.12, 0.05), p.pick(WOOD), 0.02)


def cask(p, x, y, z, r=0.46, tall=1.0):
    p.lathe([(r * 0.78, 0), (r, tall * 0.35), (r, tall * 0.65), (r * 0.82, tall)], p.pick(WOOD), 12, (x, y, z))
    for k in (0.22, 0.75):
        p.lathe([(r, tall * k), (r * 1.035, tall * k + 0.05), (r, tall * k + 0.1)], p.pick(IRON), 12, (x, y, z))


def links(p, x, top, z, count, size=1.0):
    """Anelli di catena alternati, dall'alto in basso."""
    for i in range(count):
        y = top - (i + 0.5) * 1.05 * size
        turn = i % 2
        path = []
        for k in range(13):
            a = math.tau * k / 12
            u, v = math.cos(a) * 0.36 * size, math.sin(a) * 0.68 * size
            path.append((x + (0 if turn else u), y + v, z + (u if turn else 0)))
        p.tube(path, 0.13 * size, p.pick(IRON, 0.08), 6)


# --- architettura
@piece
def column():
    p = new("column", 61)
    pillar(p, 0, 0, 0, 3.7, 0.28)
    finish(p)


@piece
def striped_arch():
    """Un arco a righe largo 3,6, con le sue colonne. L'origine è a terra, al centro."""
    p = new("striped_arch", 62)
    for s in (-1, 1):
        pillar(p, s * 1.95, 0, 0, 3.7, 0.28)
    ring(p, 0, 3.7, 3.4, 0.5, 0, 0.8, 11)
    finish(p)


@piece
def bell_frame():
    """L'arco sotto cui pende una campana. L'origine è a terra, al centro; il perno è a 3,72."""
    p = new("bell_frame", 21)
    for s in (-1, 1):
        pillar(p, s * 1.55, 0, 0, 3.6, 0.24)
    ring(p, 0, 3.6, 2.7, 0.42, 0, 0.62, 11)
    p.box((0, 5.62, 0), (1.0, 0.35, 0.8), p.pick(IVORY), 0.06)
    p.lathe([(0.16, 5.8), (0.22, 5.95), (0.06, 6.1), (0.16, 6.25), (0.01, 6.6)], p.pick(GOLDEN), 8)
    p.box((0, 3.72, 0), (2.75, 0.16, 0.16), p.pick(WOOD), 0.03)
    finish(p)


@piece
def dome():
    """Una cupola di rame sul suo tamburo, larga 3,6. L'origine è alla base."""
    p = new("dome", 63)
    p.lathe([(1.62, 0), (1.62, 1.5)], p.pick(LIME), 16)
    # La torre su cui sta: quando l'acqua scende si vede.
    p.lathe([(1.45, -14), (1.45, 0)], p.pick(LIME), 16)
    for i in range(10):
        a = math.tau * (i + 0.5) / 10
        if math.sin(a) > -0.2:
            with p.at(math.cos(a) * 1.6, 0.8, math.sin(a) * 1.6, ry=90 - math.degrees(a)):
                p.box((0, 0, 0), (0.5, 0.9, 0.14), DEEP if i % 3 else WARM, 0.05, layer="stone" if i % 3 else "glow")
    cupola(p, 0, 1.6, 0, 1.7, 16, 1.05)
    finish(p)


@piece
def balustrade():
    p = new("balustrade", 64)
    for x in (-1.9, 1.9):
        p.box((x, 0.55, 0), (0.36, 1.1, 0.4), p.pick(LIME), 0.05)
        p.lathe([(0.05, 1.1), (0.17, 1.22), (0.12, 1.36), (0.02, 1.42)], p.pick(GOLDEN), 8, (x, 0, 0))
    for i in range(7):
        p.lathe([(0.10, 0.1), (0.16, 0.36), (0.08, 0.62), (0.12, 0.78)], p.pick(IVORY), 6, (-1.5 + i * 0.5, 0, 0))
    p.box((0, 0.06, 0), (3.5, 0.14, 0.42), p.pick(LIME), 0.03)
    p.box((0, 0.87, 0), (3.5, 0.18, 0.42), p.pick(IVORY), 0.04)
    finish(p)


@piece
def steps():
    """Una scalinata di fondo, larga 5 e alta 2,5, che sale allontanandosi."""
    p = new("steps", 65)
    for k in range(8):
        y = 0.31 * k
        x = -2.5
        while x < 2.48:
            wide = min(p.random.uniform(0.9, 1.6), 2.5 - x)
            wide = 2.5 - x if 2.5 - x - wide < 0.5 else wide
            p.box((x + wide / 2, y + 0.155, -0.34 * k), (wide - 0.04, 0.31, 0.44), p.pick(IVORY if k % 3 == 2 else LIME), 0.04)
            x += wide
    finish(p)


@piece
def sunken_door():
    """Un portale: arco a righe, buio dentro, due battenti di rame socchiusi. Alto 5, l'origine è sulla soglia."""
    p = new("sunken_door", 66)
    p.box((0, 2.1, -0.75), (3.0, 4.2, 0.1), hexes("0c1826")[0], 0.02, 0)
    for s in (-1, 1):
        for k in range(5):
            p.box((s * 1.72, 0.32 + k * 0.62, 0), (0.62 if k % 2 else 0.5, 0.58, 0.9), p.pick(IVORY if k % 2 else ROSE), 0.06)
        with p.at(s * 1.42, 0, -0.35, ry=-s * 62):
            p.box((-s * 0.66, 1.62, 0), (1.3, 3.2, 0.12), p.pick(COPPER), 0.03)
            for k in range(3):
                p.box((-s * 0.66, 0.6 + k, 0.08), (1.26, 0.12, 0.06), p.pick(GOLDEN), 0.02)
    ring(p, 0, 3.15, 2.9, 0.55, 0, 0.9, 11)
    p.box((0, 5.3, 0), (0.9, 0.5, 1.0), p.pick(IVORY), 0.07)
    p.lathe([(0.2, 0), (0.24, 0.12), (0.08, 0.3), (0.01, 0.6)], p.pick(GOLDEN), 8, (0, 5.5, 0))
    finish(p)


@piece
def arcade_row():
    """Un portico lungo 24, da mettere in fila sullo sfondo. L'origine è a terra, all'inizio."""
    p = new("arcade_row", 11)
    for i in range(6):
        pillar(p, i * 4.0, 0, 0, 3.7, 0.28)
        ring(p, 2 + i * 4.0, 3.7, 3.3, 0.5, 0, 0.8, 11)
    p.masonry(0, 24, 3.75, 6.3, 0.32, 0.45, pale=0, holes=tuple(round_cut(2 + i * 4.0, 3.7, 2.15) for i in range(6)), colors=LIME, course=(0.55, 0.8))
    for i in range(16):
        p.box((0.75 + i * 1.5, 6.42, 0.1), (1.44, 0.26, 1.0), p.pick(IVORY), 0.05)
    for i in range(23):
        if i % 11 not in (4, 7, 8):
            p.lathe([(0.10, 6.55), (0.16, 6.85), (0.08, 7.1), (0.12, 7.25)], p.pick(IVORY), 5, (0.45 + i * 1.05, 0, 0.25))
    for a, b in ((0, 4.6), (9.0, 16.2), (20.6, 24)):
        p.box(((a + b) / 2, 7.34, 0.25), (b - a, 0.18, 0.42), p.pick(LIME), 0.04)
    finish(p, haze=0.10)


@piece
def palace_wall():
    """La facciata dietro il portico, lunga 24, con tre finestre: due accese."""
    p = new("palace_wall", 12)
    p.masonry(0, 24, 0, 7.2, 0, 0.5, holes=tuple(opening(4 + i * 8, 1.0, 2.7, 1.5, 0.8) for i in range(3)), colors=[darken(c, 0.10) for c in LIME], course=(0.8, 1.2), pale=0)
    for i in range(3):
        x, lit = 4 + i * 8, i != 1
        p.box((x, 2.2, -0.4), (1.7, 3.0, 0.2), WARM if lit else DEEP, 0.02, layer="glow" if lit else "stone")
        ring(p, x, 2.7, 1.55, 0.4, 0.25, 0.4, 9)
        for side in (-1, 1):
            for k in range(3):
                p.box((x + side * 0.97, 1.25 + k * 0.5, 0.25), (0.40, 0.46, 0.4), p.pick(IVORY if k % 2 else ROSE), 0.05)
    finish(p, haze=0.16)


@piece
def basin_wall():
    """Il muro dietro le vasche, lungo 24: da mettere a quota 0. Le fasce dei tre livelli si vedono sempre tutte."""
    p = new("basin_wall", 9)
    p.masonry(0, 24, -10.6, -0.35, 0, 0.55, colors=[darken(c, 0.06) for c in LIME], course=(0.95, 1.35), pale=0)
    for i in range(20):
        p.box((0.6 + i * 1.2, -0.18, -0.05), (1.14, 0.34, 0.7), p.pick(IVORY), 0.05)
    for level in (0, 1):
        band(p, 0, 24, level, 0.28, 0.6)
    for level in range(3):
        for x in (5.0, 17.0):
            waves(p, x, (HEIGHTS[level] - 0.85) if level < 2 else -9.6, 0.4, level, 1.5)
    finish(p, wet=True)


def campanile(p, x, z):
    """Il campanile visto da lontano, alto 22."""
    p.box((x, 6, z), (3.6, 16, 3.6), p.pick(LIME), 0.12)
    p.box((x, -13, z), (3.5, 18, 3.5), p.pick(LIME), 0.12)
    for k in range(9):
        p.box((x, 1 + k * 1.45, z), (3.72, 0.5, 3.72), p.pick(ROSE if k % 2 else IVORY), 0.06)
    p.box((x, 9.6, z + 1.85), (0.7, 1.5, 0.2), WARM, 0.05, layer="glow")
    p.box((x, 14.2, z), (4.4, 0.5, 4.4), p.pick(IVORY), 0.1)
    for a in (-1, 1):
        for b in (-1, 1):
            p.box((x + a * 1.6, 15.8, z + b * 1.6), (0.7, 2.8, 0.7), p.pick(LIME), 0.07)
    p.box((x, 17.4, z), (4.4, 0.5, 4.4), p.pick(IVORY), 0.1)
    cupola(p, x, 17.7, z, 2.0, 12, 1.05)


@piece
def campanile_far():
    """Il campanile da solo, per la mappa del regno. L'origine è a pelo d'acqua."""
    p = new("campanile_far", 14)
    campanile(p, 0, 0)
    finish(p)


@piece
def skyline():
    """Le cupole dietro i tetti, larghe 46, e il campanile in cima al quale si andrà alla fine."""
    p = new("skyline", 13)
    p.lathe([(3.5, -20), (3.5, 7.6)], p.pick(LIME), 20, (23, 0, -2))
    for i in range(18):
        a = math.tau * (i + 0.5) / 18
        if math.sin(a) > -0.2:
            with p.at(23 + math.cos(a) * 3.5, 6.9, -2 + math.sin(a) * 3.5, ry=90 - math.degrees(a)):
                p.box((0, 0, 0), (0.55, 1.0, 0.16), DEEP if i % 3 else WARM, 0.05, layer="stone" if i % 3 else "glow")
    cupola(p, 23, 7.7, -2, 3.7, 18)
    for x, r, b in ((15.6, 1.5, 7.0), (30.4, 1.6, 6.9), (6.0, 1.3, 6.8), (41.0, 1.9, 7.0)):
        p.lathe([(r * 0.95, -20), (r * 0.95, b + 0.7)], p.pick(LIME), 12, (x, 0, 0))
        cupola(p, x, b + 0.8, 0, r, 12, 1.06)
    campanile(p, 35.6, -5.0)
    finish(p, haze=0.30)


@piece
def far_city():
    p = new("far_city", 15)
    rnd = p.random
    for i in range(9):
        x, z = 3 + i * 7.0 + rnd.uniform(-2, 2), -rnd.uniform(0, 10)
        w, h = rnd.uniform(3, 5), rnd.uniform(5, 11)
        p.box((x, h / 2 - 10, z), (w, h + 20, w), p.pick(LIME), 0.1)
        if rnd.random() < 0.75:
            cupola(p, x, h + 0.1, z, w * 0.52, 10, 1.05, rnd.random() < 0.7)
        p.box((x + rnd.uniform(-0.8, 0.8), h * 0.62, z + w / 2 + 0.05), (0.5, 1.0, 0.12), hexes("ffa845")[0], 0.03, layer="glow")
    finish(p, haze=0.62)


# --- barche, macchine, cose dei predoni
@piece
def boat():
    """La barca che galleggia, lunga 5,5. L'origine è al centro del ponte, dove si cammina."""
    p = new("boat", 41)
    n = 9

    def hull(t, k):
        return (1.25 * math.sqrt(max(0, 1 - abs(t) ** 3.0)) + 0.06) * (0.55 + 0.45 * k)

    with p.at(0, -0.55, 0, scale=(0.94, 1, 1)):
        rings = []
        for i in range(n):
            t = -1 + 2 * i / (n - 1)
            x, w0, w1, up = t * 2.75, hull(t, 0), hull(t, 1), 0.32 * t * t
            rings.append([Vector((x * 0.94, -0.75 + up * 0.6, -w0 * 0.55)), Vector((x * 0.94, -0.75 + up * 0.6, w0 * 0.55)), Vector((x, -0.2 + up, w1 * 0.96)),
                          Vector((x, 0.42 + up, w1)), Vector((x, 0.42 + up, -w1)), Vector((x, -0.2 + up, -w1 * 0.96))])
        p.loft(rings, [p.pick(WOOD, 0.08) for _ in range(n)])
        for s in (-1, 1):
            for y in (0.05, 0.42):
                p.tube([(-2.8 + 5.6 * i / 12, y + 0.32 * (-1 + 2 * i / 12) ** 2, s * (hull(-1 + 2 * i / 12, 1) + 0.03)) for i in range(13)], [0.075] * 13, p.pick(WOOD), 5)
        for i in range(9):
            x = -2.2 + i * 0.55
            p.box((x, 0.50, 0), (0.50, 0.09, hull(x / 2.75, 1) * 2 + 0.1), p.pick(WOOD, 0.09), 0.025, 0.14, 0.012)
        p.tube([(1.7, 0.5, -0.8), (1.9, 2.6, -0.85)], [0.13, 0.10], p.pick(WOOD), 7)
        lamp(p, 1.86, 1.35, -0.6, 0.85, 0.36)
        cask(p, -1.7, 0.52, -0.85, 0.40, 0.7)
    finish(p)


@piece
def barrel():
    """Una botte che galleggia in piedi, con un coperchio di assi largo 2. L'origine è al centro del coperchio."""
    p = new("barrel", 44)
    p.lathe([(0.62, -1.15), (0.86, -0.75), (0.88, -0.45), (0.76, -0.1)], p.pick(WOOD), 14)
    for k in (-0.95, -0.35):
        p.lathe([(0.84, k), (0.905, k + 0.06), (0.84, k + 0.14)], p.pick(IRON), 14)
    for i in range(4):
        z = -0.78 + i * 0.52
        plank(p, (-1.0, -0.06, z), (1.0, -0.06, z), 0.48, 0.12)
    p.tube([(-0.7, 0.0, -1.0), (-0.7, 0.02, 0), (-0.7, 0.0, 1.0)], 0.035, p.pick(ROPE), 5)
    finish(p)


@piece
def winch():
    """Un argano con la sua leva: si colpisce e scatta. L'origine è a terra."""
    p = new("winch", 67)
    for s in (-1, 1):
        p.tube([(-0.7, 0, s * 0.5), (0, 1.35, s * 0.5), (0.7, 0, s * 0.5)], [0.11, 0.10, 0.11], p.pick(WOOD), 6)
    with p.at(0, 1.2, 0, rx=90):
        p.lathe([(0.55, -0.42), (0.55, -0.34), (0.34, -0.32), (0.34, 0.32), (0.55, 0.34), (0.55, 0.42)], p.pick(WOOD), 14)
        for k in range(5):
            p.lathe([(0.35, -0.28 + k * 0.115), (0.41, -0.23 + k * 0.115), (0.35, -0.18 + k * 0.115)], p.pick(ROPE), 12)
    p.tube([(0, 1.2, 0.6), (-0.5, 2.35, 0.62)], [0.07, 0.06], p.pick(IRON), 6)
    p.lathe([(0.05, -0.16), (0.17, -0.05), (0.17, 0.05), (0.05, 0.16)], SIGN[2][1], 8, (-0.52, 2.4, 0.62))
    finish(p)


@piece
def giant_chain():
    """Una delle tre catene del cancello, lunga 9,5. L'origine è l'aggancio in alto."""
    p = new("giant_chain", 68)
    links(p, 0, 0, 0, 9)
    finish(p)


@piece
def ladder_plank():
    """Un'asse appesa a due corde che salgono: la scala dei Tetti. L'origine è al centro della superficie."""
    p = new("ladder_plank", 69)
    for z in (-0.5, 0.0, 0.5):
        plank(p, (-1.2, -0.07, z), (1.2, -0.07, z), 0.46, 0.13, PALE)
    for x in (-1.0, 1.0):
        p.tube([(x, -0.2, -0.75), (x, 0.03, -0.72), (x * 0.96, 2.6, -0.9)], 0.045, p.pick(ROPE), 5)
        p.lathe([(0.02, -0.1), (0.11, 0), (0.02, 0.1)], p.pick(ROPE), 6, (x, -0.2, -0.75))
        p.tube([(x, -0.17, -0.7), (x, -0.17, 0.7)], 0.05, p.pick(ROPE), 5)
    finish(p)


@piece
def raider_tent():
    """La tenda dei predoni, larga 4,6. L'origine è a terra, all'angolo sinistro."""
    p = new("raider_tent", 31)
    for x, z, tall in ((0.2, -2.6, 3.4), (4.4, -2.6, 3.6), (0.5, -1.2, 2.6), (4.2, -1.2, 2.7)):
        p.tube([(x, 0, z), (x + p.random.uniform(-0.1, 0.1), tall, z)], [0.09, 0.07], p.pick(WOOD), 6)
    nx, nz = 10, 6
    grid = [[Vector((4.6 * i / nx, 3.5 - 1.05 * j / nz - 0.42 * math.sin(math.pi * i / nx) * (0.5 + 0.5 * math.sin(math.pi * j / nz)) - (0.32 * (i % 2) if j == nz else 0)
                     + p.random.uniform(-0.02, 0.02), -2.7 + 1.8 * j / nz)) for i in range(nx + 1)] for j in range(nz + 1)]
    for j in range(nz):
        for i in range(nx):
            color = p.pick(STRIPE if (i // 2) % 2 else SAIL, 0.05)
            quad = [grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]]
            p.add(quad, color)
            p.add([v - Vector((0, 0.03, 0)) for v in reversed(quad)], darken(color, 0.3))
    crate(p, 1.2, 0, -2.2, 10)
    crate(p, 2.1, 0, -2.3, -14)
    cask(p, 3.4, 0, -2.2)
    lamp(p, 0.5, 1.95, -0.95, 1.1, 0.5)
    lamp(p, 4.2, 1.9, -0.95, 1.0, 0.6)
    finish(p)


@piece
def crates():
    p = new("crates", 32)
    crate(p, -0.45, 0, 0, 10)
    crate(p, 0.5, 0, -0.1, -14)
    crate(p, 0.05, 0.8, -0.05, 30, 0.7)
    cask(p, 1.35, 0, 0.05)
    finish(p)


@piece
def banner():
    """La bandiera dei predoni: una faccia di goblin con le orecchie larghe. Alta 5."""
    p = new("banner", 33)
    p.tube([(0, 0, 0), (0, 5.2, 0)], [0.09, 0.05], p.pick(WOOD), 6)

    def cloth(u, v):
        return Vector((-u * 2.3, 4.95 - v * 1.45 - u * 0.12, 0.12 * math.sin(u * 7 + v * 1.2)))

    def mark(u, v):
        x, y = (u - 0.5) * 1.6, v - 0.5
        if (abs(abs(x) - 0.09) < 0.045 and -0.10 < y < -0.02) or (abs(x) < 0.17 and 0.06 < y < 0.11):
            return False
        ear = 0.18 < abs(x) < 0.62 and abs(y + 0.09 + (abs(x) - 0.2) * 0.25) < 0.13 * (1 - (abs(x) - 0.18) / 0.46)
        return (x / 0.25) ** 2 + (y / 0.27) ** 2 < 1 or ear

    nu, nv = 44, 28
    for i in range(nu):
        for j in range(nv):
            color = hexes("9dbb4c")[0] if mark((i + 0.5) / nu, (j + 0.5) / nv) else hexes("2a2342")[0]
            quad = [cloth(i / nu, j / nv), cloth((i + 1) / nu, j / nv), cloth((i + 1) / nu, (j + 1) / nv), cloth(i / nu, (j + 1) / nv)]
            p.add(quad, color)
            p.add(list(reversed(quad)), color)
    finish(p)


@piece
def lantern():
    """Una lanterna appesa. L'origine è l'aggancio, un metro sopra il lume."""
    p = new("lantern", 34)
    lamp(p, 0, -1.4, 0, 1.2, 1.4)
    finish(p)


@piece
def clapper():
    """Il battaglio con cui combatte il Campanaro, posato. L'origine è a terra."""
    p = new("clapper", 35)
    p.tube([(-1.6, 0.35, 0), (1.0, 0.5, 0)], [0.10, 0.12], p.pick(IRON), 7)
    with p.at(1.35, 0.52, 0, rz=93):
        p.lathe([(0.12, -0.55), (0.48, -0.2), (0.52, 0.1), (0.3, 0.45), (0.05, 0.55)], p.pick(hexes("b0793a 9a6632")), 12)
    finish(p)


# --- mare
@piece
def coral():
    """Un ventaglio di rami con le punte accese, alto circa 1,6."""
    p = new("coral", 71)
    rnd, color = p.random, p.pick(CORAL, 0.06)

    def branch(a, angle, length, r, n):
        d = Vector((math.sin(angle), math.cos(angle), rnd.uniform(-0.28, 0.28))).normalized()
        b = a + d * length
        p.tube([a - d * r * 0.4, a.lerp(b, 0.5) + Vector((rnd.uniform(-0.05, 0.05) * length, 0, 0)), b], [r, r * 0.88, r * 0.76], mix(color, (1, 0.85, 0.75), 0.10 * (3 - n)), 6)
        if n == 0:
            p.lathe([(r * 0.5, -r * 0.5), (r, r * 0.2), (r * 0.8, r * 0.9), (r * 0.15, r * 1.2)], lighten(color, 0.35), 6, tuple(b), layer="glow")
            return
        for k in (-1, 1) if n < 3 or rnd.random() < 0.4 else (-1, 0, 1):
            branch(b, angle * 0.75 + k * rnd.uniform(0.38, 0.62), length * rnd.uniform(0.66, 0.86), r * 0.76, n - 1)

    h = 1.7
    p.lathe([(h * 0.16, -0.05), (h * 0.13, h * 0.05), (h * 0.07, h * 0.10)], darken(color, 0.2), 8)
    branch(Vector((0, h * 0.06, 0)), rnd.uniform(-0.12, 0.12), h * 0.26, h * 0.062, 3)
    finish(p)


@piece
def seaweed():
    p = new("seaweed", 72)
    for x, z, h in ((-0.35, 0, 2.2), (0.0, -0.15, 2.9), (0.4, 0.05, 1.8), (0.7, -0.1, 1.2)):
        start, color = p.random.uniform(0, 6), p.pick(KELP, 0.1)
        points = [(x + math.sin(start + k * 0.9) * 0.14 * k / 4, h * k / 6, z + math.cos(start + k) * 0.06) for k in range(7)]
        p.loft([[Vector((q[0] + a * w, q[1], q[2] + d * 0.02)) for a, d in ((-1, 0), (0, 1), (1, 0), (0, -1))]
                for q, w in zip(points, (0.05, 0.11, 0.13, 0.12, 0.10, 0.07, 0.01))], [lighten(color, 0.04 * k) for k in range(7)])
    finish(p)


@piece
def anemone_body():
    """Il piede dell'anemone che lancia in alto, alto 1. L'origine è alla base."""
    p = new("anemone_body", 73)
    p.lathe([(1.0, 0), (0.72, 0.18), (0.6, 0.5), (0.72, 0.86), (0.86, 1.0), (0.3, 0.98)], [p.pick(hexes("6a3f86 7a4a96 58346f")) for _ in range(6)], 14)
    for i in range(7):
        a = math.tau * i / 7
        p.tube([(math.cos(a) * 0.98, 0.04, math.sin(a) * 0.98), (math.cos(a) * 0.62, 0.45, math.sin(a) * 0.62), (math.cos(a) * 0.84, 0.95, math.sin(a) * 0.84)], 0.05, hexes("b07ad0")[0], 5)
    finish(p)


@piece
def anemone_crown():
    """La corolla, larga 2,4: si apre quando il piede è nell'acqua. L'origine è la sua base."""
    p = new("anemone_crown", 74)
    for turn, count, reach, up, color in ((0.0, 13, 1.2, 0.5, "8affea"), (0.2, 10, 0.8, 0.75, "c58bff")):
        for i in range(count):
            a = math.tau * i / count + turn
            c, s, k = math.cos(a), math.sin(a), p.random.uniform(0.85, 1.0)
            p.tube([(c * 0.35, 0, s * 0.35), (c * reach * 0.68 * k, up * 0.62, s * reach * 0.68 * k), (c * reach * k, up * k, s * reach * k)], [0.12, 0.10, 0.05], hexes(color)[0], 5, layer="glow")
            p.lathe([(0.03, -0.07), (0.09, 0), (0.03, 0.08)], lighten(hexes(color)[0], 0.4), 5, (c * reach * k, up * k, s * reach * k), layer="glow")
    finish(p)


@piece
def barnacles():
    p = new("barnacles", 75)
    for i in range(16):
        a, d = p.random.uniform(0, math.tau), p.random.uniform(0, 0.75)
        r = p.random.uniform(0.08, 0.19)
        p.lathe([(r, 0), (r * 0.8, r * 1.1), (r * 0.5, r * 1.5), (r * 0.36, r * 1.2)], p.pick(hexes("cfc6b4 b7b0a6 dcd2be")), 7, (math.cos(a) * d, 0, math.sin(a) * d * 0.5))
    finish(p)


@piece
def broken_mosaic():
    """Un tratto di pavimento a tessere, rotto ai bordi. Largo 4, l'origine è al centro."""
    p = new("broken_mosaic", 76)
    for i in range(20):
        for j in range(7):
            edge = max(abs(i - 9.5) / 10, abs(j - 3) / 3.6)
            if p.random.random() < edge ** 3:
                continue
            wave = 3 + 1.8 * math.sin(i * 0.6)
            color = TILE[0] if j < wave - 1 else TILE[1] if j < wave else p.random.choice(TILE[2:5])
            p.box((-1.9 + i * 0.2, 0.02, -0.6 + j * 0.2), (0.17, 0.07, 0.17), p.pick([color], 0.08), 0.012, 0.1)
    finish(p)


@piece
def glow_creature():
    """Una medusa che fa luce: la lampada delle Cisterne. L'origine è al centro dell'ombrello."""
    p = new("glow_creature", 77)
    color = hexes("6ff5e6")[0]
    p.lathe([(0.52, -0.12), (0.56, 0.0), (0.46, 0.24), (0.24, 0.40), (0.02, 0.45)], [mix(color, hexes("8a6cff")[0], k / 6) for k in range(5)], 12, layer="glow")
    for i in range(8):
        a = math.tau * i / 8
        c, s, h = math.cos(a) * 0.4, math.sin(a) * 0.4, p.random.uniform(0.7, 1.3)
        p.tube([(c, -0.1, s), (c * 1.1 + 0.06, -0.1 - h * 0.5, s), (c * 0.8 - 0.05, -0.1 - h, s)], [0.04, 0.03, 0.01], mix(color, hexes("8a6cff")[0], 0.5), 4, layer="glow")
    finish(p)


# --- relitti
def ship(p, length=16.0, tall=6.0):
    """Mezza nave vista di fianco: fasciame, costole e murata. La prua è a destra, l'origine sotto la chiglia al centro."""
    n = 14

    def side(t, k):
        return tall * k, 2.0 * math.sqrt(max(0, 1 - abs(t) ** 2.6)) * (0.35 + 0.65 * math.sqrt(k)) + 0.08

    rows = 7
    for r in range(rows):
        for i in range(n):
            if p.random.random() < 0.10 and r > 1:
                continue
            t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
            corners = {}
            for s, t in ((-1, t0), (1, t1)):
                lift = 1.5 * abs(t) ** 2.4
                for b, k in ((-1, r / rows + 0.01), (1, (r + 1) / rows - 0.01)):
                    y, z = side(t, k)
                    for d in (-1, 1):
                        corners[(s, b, d)] = Vector((t * length / 2 * (0.86 + 0.14 * k) + (0.02 if s < 0 else -0.02), y + lift * (0.5 + 0.5 * k), z + d * 0.07))
            p.hexa(corners, p.pick(WOOD, 0.10), 0.03, 0.13)
    for i in range(1, n):
        t = -1 + 2 * i / n
        lift = 1.5 * abs(t) ** 2.4
        path = [(t * length / 2 * (0.86 + 0.14 * k), side(t, k)[0] + lift * (0.5 + 0.5 * k), side(t, k)[1] - 0.18) for k in (0.0, 0.3, 0.65, 1.12)]
        p.tube(path, [0.16, 0.16, 0.14, 0.10], p.pick(hexes("5a3a34 6a4638")), 5)
    p.tube([(-length * 0.43, 0.9, 0.1), (-length * 0.25, 0.1, 0.2), (length * 0.25, 0.1, 0.2), (length * 0.46, 1.6, 0.1), (length * 0.56, tall + 2.0, 0.05)], 0.24, p.pick(hexes("5a3a34 6a4638")), 7)
    rail = [(t * length / 2, tall + 1.5 * abs(t) ** 2.4 + 0.1, side(t, 1)[1] + 0.05) for t in (-1 + 2 * i / 12 for i in range(13))]
    p.tube(rail, 0.13, p.pick(WOOD), 6)
    for i in range(3):
        cx = -length * 0.22 + i * length * 0.2
        p.box((cx, tall * 0.62, 2.0), (0.9, 0.8, 0.2), hexes("1a1426")[0], 0.04, 0)
        p.box((cx, tall * 0.62 + 0.52, 2.2), (1.05, 0.12, 0.2), p.pick(GOLDEN), 0.03)


@piece
def ship_upright():
    p = new("ship_upright", 81)
    ship(p)
    finish(p)


@piece
def ship_tilted():
    """La stessa nave, coricata: la prua in alto. L'origine è dove tocca il fondo."""
    p = new("ship_tilted", 82)
    with p.at(0, 0.6, 0, rz=17):
        ship(p, 18.0, 5.4)
    finish(p)


@piece
def mast():
    """Un albero con la vela a brandelli, alto 11."""
    p = new("mast", 83)
    p.tube([(0, 0, 0), (0.2, 11, 0)], [0.26, 0.14], p.pick(WOOD), 8)
    p.tube([(-2.8, 8.6, 0.25), (3.0, 8.9, 0.25)], [0.09, 0.09], p.pick(WOOD), 6)
    for i in range(9):
        x0, x1 = -2.6 + i * 0.6, -2.6 + (i + 1) * 0.6
        drop0, drop1 = p.random.uniform(1.4, 4.2), p.random.uniform(1.4, 4.2)
        a, b = Vector((x0, 8.6 + 0.05 * i / 2, 0.3)), Vector((x1, 8.62 + 0.05 * i / 2, 0.3))
        quad = [a, a + Vector((0.05, -drop0, 0.35)), b + Vector((-0.05, -drop1, 0.35)), b]
        color = p.pick(SAIL, 0.08)
        p.add(quad, color)
        p.add(list(reversed(quad)), darken(color, 0.25))
    for x in (-3.2, 3.4):
        p.tube([(0.18, 10.4, 0), (x, 0, 0)], 0.035, p.pick(ROPE), 4)
    finish(p)


# --- cisterne e archivio
@piece
def cistern_column():
    p = new("cistern_column", 84)
    p.box((0, 0.3, 0), (1.5, 0.6, 1.5), p.pick(LIME), 0.08)
    for k in range(6):
        p.lathe([(0.52, 0.6 + k * 0.95), (0.56, 0.66 + k * 0.95), (0.55, 1.48 + k * 0.95), (0.52, 1.54 + k * 0.95)], p.pick(LIME), 12)
    p.lathe([(0.55, 6.3), (0.62, 6.5), (0.95, 7.0)], p.pick(IVORY), 8)
    p.box((0, 7.15, 0), (1.9, 0.32, 1.9), p.pick(LIME), 0.06)
    finish(p, haze=0.06)


@piece
def cistern_vault():
    """Una campata delle Cisterne, larga 8 e alta 10: due colonne, l'arco e il muro dietro. L'origine è a terra, all'inizio."""
    p = new("cistern_vault", 85)
    dark = [darken(c, 0.28) for c in LIME]
    p.masonry(0, 8, 0, 10.4, -3.0, 0.5, colors=dark, course=(0.9, 1.2), pale=0)
    for x in (0, 8):
        p.box((x, 0.3, 0), (1.3, 0.6, 1.3), p.pick(LIME), 0.08)
        for k in range(5):
            p.lathe([(0.46, 0.6 + k), (0.5, 0.67 + k), (0.49, 1.52 + k), (0.46, 1.6 + k)], p.pick(LIME), 10, (x, 0, 0))
        p.box((x, 5.8, 0), (1.5, 0.4, 1.4), p.pick(IVORY), 0.06)
    ring(p, 4, 6.0, 6.8, 0.6, 0, 1.0, 13)
    p.masonry(0, 8, 6.1, 10.4, 0.3, 0.45, holes=(round_cut(4, 6.0, 4.0),), colors=[darken(c, 0.12) for c in LIME], course=(0.7, 1.0), pale=0)
    finish(p, haze=0.12, wet=False)


@piece
def book_shelf():
    """Uno scaffale gonfio d'acqua, largo 4 e alto 4,6."""
    p = new("book_shelf", 86)
    dark = hexes("5a3f3a 6a4a40 503632")
    p.box((0, 2.3, -0.55), (4.0, 4.6, 0.12), p.pick(dark), 0.02)
    for x in (-1.95, 0, 1.95):
        p.box((x, 2.3, 0), (0.16, 4.6, 1.0), p.pick(dark), 0.03)
    for k in range(5):
        p.box((0, 0.1 + k * 1.1, 0), (4.0, 0.14, 1.05), p.pick(dark), 0.03)
    books = hexes("a13b39 2b6f9e 2f7d63 c98f3a 6a3f86 cfbd9d 3f5a78")
    for k in range(4):
        x = -1.82
        while x < 1.7:
            w, h = p.random.uniform(0.11, 0.24), p.random.uniform(0.55, 0.88)
            if -0.16 < x < 0.1 or p.random.random() < 0.16:
                x += 0.3
                continue
            with p.at(x + w / 2, 0.18 + k * 1.1, 0.12, rz=p.random.choice((0, 0, 0, -7, 9))):
                p.box((0, h / 2, 0), (w, h, 0.66), p.pick(books, 0.10), 0.02, 0.14)
                p.box((0, h * 0.72, 0.335), (w * 0.9, 0.05, 0.02), p.pick(GOLDEN), 0.005)
            x += w + 0.02
    finish(p)


#: Le costellazioni come le conosce il gioco: nome -> stelle e linee.
SKY = (ROOT / "core/star_sky.gd").read_text()


def ceiling_mosaic(p, constellation, sign):
    """Un pannello del soffitto: la costellazione d'oro sul blu, incorniciata nel colore di una campana. Largo 3,4."""
    text = SKY.split(f'"{constellation}": {{', 1)[1].split('"lines": ', 1)
    spots = [(float(a), float(b)) for a, b in re.findall(r'"spot": Vector2\(([-\d.]+), ([-\d.]+)\)', text[0])]
    lines = eval(text[1].split("]],", 1)[0] + "]]")  # noqa: S307 - è un nostro file
    rnd = p.random
    for i in range(12):
        for j in range(12):
            t = noise.noise(Vector((i * 0.35, j * 0.35, sign)))
            p.box((-1.43 + i * 0.26, -1.43 + j * 0.26, 0), (0.24, 0.24, 0.1), p.pick([mix(hexes("1d2f5e")[0], hexes("2b6f9e")[0], max(0, t))], 0.12), 0.012, 0.08, keep=lambda n: n.z > 0.2)
    for s in (-1, 1):
        for k in range(9):
            at = -1.6 + k * 0.4
            p.box((at, s * 1.68, 0.04), (0.37, 0.24, 0.2), p.pick(SIGN[sign], 0.06), 0.03)
            p.box((s * 1.68, at, 0.04), (0.24, 0.37, 0.2), p.pick(SIGN[sign], 0.06), 0.03)
    at = [Vector((x * 1.15, y * 1.15, 0.09)) for x, y in spots]
    for a, b in lines:
        p.tube([at[a], at[b]], 0.022, p.pick(GOLDEN), 4)
        p.tube([at[a] + Vector((0, 0, 0.03)), at[b] + Vector((0, 0, 0.03))], 0.026, hexes("ffe9a8")[0], 4, layer="glow")
    for q in at:
        for layer, color, r, z in (("stone", p.pick(IVORY), 0.10, 0.0), ("glow", hexes("fff6d0")[0], 0.12, 0.04)):
            with p.at(q.x, q.y, q.z + z, rz=rnd.uniform(-10, 10)):
                for turn in (0, 45):
                    with p.at(rz=turn):
                        p.box((0, 0, 0), (r * 1.3, r * 1.3, 0.05), color, 0.01, 0.1, layer=layer)
    finish(p)


@piece
def mosaic_spada():
    ceiling_mosaic(new("mosaic_spada", 91), "spada", 0)


@piece
def mosaic_corona():
    ceiling_mosaic(new("mosaic_corona", 92), "corona", 1)


@piece
def mosaic_torre():
    ceiling_mosaic(new("mosaic_torre", 93), "torre", 0)


@piece
def mosaic_lanterna():
    ceiling_mosaic(new("mosaic_lanterna", 94), "lanterna", 2)


@piece
def mosaic_campana():
    ceiling_mosaic(new("mosaic_campana", 95), "campana", 1)


# --- tetti e campanile
@piece
def gutter():
    """Una gronda di rame che sporge dal muro, lunga 3."""
    p = new("gutter", 87)
    p.box((0, -0.12, 0), (3.0, 0.24, 0.5), p.pick(COPPER), 0.05)
    p.box((0, 0.06, 0.24), (3.0, 0.2, 0.08), lighten(p.pick(COPPER), 0.12), 0.02)
    for x in (-1.2, 0, 1.2):
        p.tube([(x, -0.2, 0.1), (x, -0.55, -0.2)], 0.05, p.pick(IRON), 5)
    p.lathe([(0.09, -2.4), (0.12, -0.2)], p.pick(COPPER), 8, (1.3, 0, 0))
    finish(p)


@piece
def copper_roof():
    """Una falda di tegole di rame, larga 6, che scende verso chi guarda. L'origine è il colmo, al centro."""
    p = new("copper_roof", 88)
    for r in range(6):
        for i in range(12):
            with p.at(-2.75 + i * 0.5 + (0.12 if r % 2 else 0), -0.18 - r * 0.24, 0.2 + r * 0.42, rx=30):
                p.box((0, 0, 0), (0.46, 0.09, 0.56), mix(p.pick(COPPER, 0.10), (0.80, 0.55, 0.33), 0.5 if p.random.random() < 0.14 else 0), 0.03, 0.14)
    p.box((0, 0.02, 0), (6.1, 0.24, 0.3), p.pick(GOLDEN), 0.06)
    finish(p)


@piece
def tower_wall():
    """L'interno del campanile, largo 28 e alto 12: conci a fasce, nicchie e finestre strette. L'origine è a terra, all'inizio."""
    p = new("tower_wall", 89)
    p.masonry(0, 28, 0, 12, 0, 0.5, holes=tuple(opening(x, y, y + 1.6, 1.3, 0.8) for x, y in ((6, 2.4), (14, 7.0), (22, 2.4))), colors=[darken(c, 0.12) for c in LIME],
              course=(0.95, 1.3), pale=0)
    for x, y in ((6, 2.4), (14, 7.0), (22, 2.4)):
        p.box((x, y + 1.2, -0.5), (1.5, 2.6, 0.2), hexes("7fb4ff")[0], 0.02, layer="glow")
        ring(p, x, y + 1.6, 1.35, 0.4, 0.2, 0.4, 9)
    for i in range(20):
        p.box((0.7 + i * 1.4, 11.7, 0.1), (1.34, 0.5, 0.6), p.pick(ROSE if i % 2 else IVORY), 0.05)
    finish(p, haze=0.10)


def bronze(p, size, y, sides=26):
    """Il corpo di una campana grande, con le fasce e le lettere. `y` è il labbro."""
    body = hexes("b0793a 9a6632 c48c48")
    rows = [(0.98, -0.02), (1.03, 0.10), (0.90, 0.28), (0.74, 0.70), (0.64, 1.20), (0.54, 1.50), (0.28, 1.66), (0.05, 1.70)]
    p.lathe([(r * size, y + h * size) for r, h in rows], [lighten(p.pick(body), 0.14)] + [p.pick(body, 0.03)] * 7, sides)
    for h, r in ((0.36, 0.86), (1.12, 0.665)):
        p.lathe([(r * size, y + h * size), ((r + 0.04) * size, y + (h + 0.04) * size), (r * size, y + (h + 0.09) * size)], p.pick(GOLDEN), sides)
    for i in range(14):
        a = math.tau * i / 14
        with p.at(math.cos(a) * 0.76 * size, y + 0.74 * size, math.sin(a) * 0.76 * size, ry=90 - math.degrees(a), rx=-9):
            p.box((0, 0, 0), (0.05 * size, 0.2 * size, 0.04 * size), hexes("6ff5e6")[0], 0.01, layer="glow")
            p.box((0, 0, 0), (0.14 * size, 0.04 * size, 0.04 * size), hexes("6ff5e6")[0], 0.01, layer="glow")


@piece
def fallen_bell():
    """La campana caduta al centro dell'arena, alta 2,6, un po' affondata e storta. L'origine è a terra."""
    p = new("fallen_bell", 96)
    with p.at(0, -0.12, 0, rz=5):
        bronze(p, 1.5, 0.0)
    for i in range(9):
        a = math.tau * i / 9 + 0.2
        p.box((math.cos(a) * 1.7, 0.06, math.sin(a) * 1.3), (p.random.uniform(0.3, 0.6), 0.2, 0.35), p.pick(LIME), 0.05, 0.12, 0.04)
    finish(p)


@piece
def great_bell():
    """La campana grande, alta 4,2, con il giogo. L'origine è il perno."""
    p = new("great_bell", 97)
    bronze(p, 2.3, -4.3, 30)
    p.box((0, -0.1, 0), (2.9, 0.5, 0.6), p.pick(WOOD), 0.06)
    for x in (-0.9, 0, 0.9):
        p.box((x, -0.2, 0), (0.16, 0.72, 0.72), p.pick(IRON), 0.03)
    p.tube([(0, -0.6, 0), (0, -4.3, 0)], 0.10, p.pick(IRON), 6)
    p.lathe([(0.1, -4.95), (0.36, -4.65), (0.1, -4.3)], p.pick(IRON), 10)
    finish(p)


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for name in names or PIECES:
    PIECES[name]()
