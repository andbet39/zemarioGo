"""La città sommersa: campane, zattere e i pezzi dei suoi quartieri.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_city.py -- [pezzi]
Tutti insieme, con importazione in Godot: tools/blender/build.sh
"""
import math
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stone_kit import *  # noqa: E402,F403

PIECES = {}
#: Acqua alta, media, bassa: gli stessi colori di Water.COLORS.
SIGN = [hexes("f0b43c ffcf62 d99a2c"), hexes("35a8e0 5cc4f0 2587c4"), hexes("e0483c f26a52 c0342f")]
WOOD = hexes("7a5240 8a6049 6a4638 966c50")
ROPE = hexes("c9a873 b89562")
IRON = hexes("4a5068 59607a")
SAIL = hexes("cfbd9d b9a585")


def piece(function):
    PIECES[function.__name__] = function
    return function


def new(name, seed, moss=0.0):
    p = Piece(name, seed, "city")
    p.moss = moss
    return p


def plank(p, a, b, width, thick=0.09):
    a, b = Vector(a), Vector(b)
    d, middle = b - a, (a + b) / 2
    with p.at(middle.x, middle.y, middle.z, rz=math.degrees(math.atan2(d.y, d.x)), rx=p.random.uniform(-2, 2)):
        p.box((0, 0, 0), (d.length, thick, width), p.pick(WOOD, 0.08), 0.025, 0.12, 0.015)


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


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for name in names or PIECES:
    PIECES[name]()
