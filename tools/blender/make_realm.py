"""Il plastico della mappa del regno: strati di legno e pietra, con i fondali a curve di livello sotto l'acqua.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_realm.py -- [realm_relief]
La mappa è larga 60 e profonda 34, con il centro nell'origine: gli stessi numeri di ui/realm_map.gd.
"""
import math
import sys
from pathlib import Path

from mathutils import Vector, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stone_kit import *  # noqa: E402,F403

CELL = 0.78
REACH = (-46.0, 46.0, -27.0, 21.0)
# (altezza della cima, colori). Sotto zero c'è il mare.
LEVELS = [
    (-2.6, hexes("1d2450 202858")), (-1.8, hexes("263268 2a366c")), (-1.1, hexes("34467e 384a82")), (-0.5, hexes("4d6a96 527099")),
    (0.35, hexes("8f8496 978a98 887f95")), (0.85, hexes("565f6a 5c6670 525a69")), (1.45, hexes("4f5c60 566364 4a565e")),
    (2.2, hexes("5a5468 625a6c 544e64")), (3.1, hexes("6c6478 746a7c 645d72")), (4.1, hexes("8d879c 968fa2")),
]
# Isole: (x, z, raggio x, raggio z, altezza).
LAND = [
    (-20, 4, 13, 9.5, 1.7), (-26, -8, 12, 8, 2.4), (-11.5, -4.5, 7, 5, 1.3), (-31, -12, 6, 4.5, 3.4), (-25, -13.5, 4, 3, 3.2),
    (-36, 4, 8, 10, 2.2), (-38, -5, 5, 6, 3.6), (-9.5, 5.5, 4.5, 3.6, 0.9),
    (7.2, -2.0, 3.4, 2.7, 2.0), (3.2, 0.4, 1.3, 0.9, 0.6), (-0.4, 1.3, 1.0, 0.7, 0.5), (10.9, -4.4, 1.3, 0.9, 0.9),
    (-2.4, -11.5, 4.6, 2.6, 1.5), (22.0, -8.8, 6.4, 3.6, 2.5), (25.5, -10.2, 3.0, 2.2, 3.8),
    (18.0, 7.6, 5.0, 3.2, 1.5), (15.0, 9.4, 2.4, 1.6, 0.9), (0.5, 11.0, 3.4, 2.0, 1.2), (36, 1.0, 6, 5, 2.4),
]


def tall(x, z):
    """Quanto è alto il terreno in un punto."""
    warp = Vector((x * 0.16, 0.0, z * 0.16))
    x += noise.noise(warp + Vector((3, 0, 0))) * 2.6
    z += noise.noise(warp + Vector((0, 7, 9))) * 2.6
    best = -3.4
    for cx, cz, rx, rz, h in LAND:
        d = math.hypot((x - cx) / rx, (z - cz) / rz)
        rise = h - (h + 0.4) * d ** 1.7 if d < 1 else -0.4 - (d - 1) * min(rx, rz) * 0.52
        best = max(best, rise)
    return best + noise.fractal(Vector((x * 0.34, 0.5, z * 0.34)), 1.0, 2.0, 3) * (0.55 if best > 0 else 0.28)


def cut(corners, values, level):
    """La parte di un quadrato più alta di `level`, e i tratti di costa che la chiudono."""
    inside, coast = [], []
    for i in range(4):
        a, b, va, vb = corners[i], corners[(i + 1) % 4], values[i] - level, values[(i + 1) % 4] - level
        if va >= 0:
            inside.append(a)
        if (va >= 0) != (vb >= 0):
            t = va / (va - vb)
            at = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
            inside.append(at)
            coast.append((at, va >= 0))
    walls = []
    if len(coast) == 2:
        # Chi esce prima, chi rientra dopo: la parete guarda verso il basso.
        out = next(p for p, leaving in coast if leaving)
        back = next(p for p, leaving in coast if not leaving)
        walls.append((out, back))
    return inside, walls


def realm_relief():
    p = Piece("realm_relief", 91, "world")
    p.moss = 0.0
    x0, x1, z0, z1 = REACH
    nx, nz = int((x1 - x0) / CELL), int((z1 - z0) / CELL)
    h = [[tall(x0 + i * CELL, z0 + j * CELL) for i in range(nx + 1)] for j in range(nz + 1)]
    for j in range(nz):
        for i in range(nx):
            corners = [(x0 + (i + a) * CELL, z0 + (j + b) * CELL) for a, b in ((0, 0), (0, 1), (1, 1), (1, 0))]
            values = [h[j][i], h[j + 1][i], h[j + 1][i + 1], h[j][i + 1]]
            for k, (level, colors) in enumerate(LEVELS):
                if max(values) < level:
                    break
                covered = k + 1 < len(LEVELS) and min(values) >= LEVELS[k + 1][0]
                top, walls = cut(corners, values, level)
                if not covered and len(top) >= 3:
                    p.add([Vector((x, level, z)) for x, z in top], p.pick(colors, 0.05))
                low = LEVELS[k - 1][0] if k else level - 1.0
                for (ax, az), (bx, bz) in walls:
                    side = [Vector((ax, level, az)), Vector((ax, low, az)), Vector((bx, low, bz)), Vector((bx, level, bz))]
                    rim = level - min(0.09, (level - low) * 0.3)
                    p.add([side[0], Vector((ax, rim, az)), Vector((bx, rim, bz)), side[3]], lighten(p.pick(colors), 0.3))
                    p.add([Vector((ax, rim, az)), side[1], side[2], Vector((bx, rim, bz))], darken(p.pick(colors), 0.12))
    # La strada dal castello al mare: pietre chiare, una dopo l'altra.
    road = [(-24.5, 1.5), (-20, 3.4), (-15.6, 4.6), (-11, 4.2), (-7.4, 3.6)]
    for a, b in zip(road, road[1:]):
        steps = int(math.dist(a, b) / 0.62)
        for s in range(steps):
            t = s / steps
            x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + math.sin((a[0] + t) * 2.0) * 0.25
            ground = max((level for level, _ in LEVELS if tall(x, z) >= level), default=0.35)
            p.box((x, ground + 0.03, z), (0.36, 0.1, 0.26), p.pick(PALE), 0.03, rough=0.03)
    p.build(ground=False)
    for name, x, z in (("castello", -26.5, -1.5), ("bosco", -15.6, 4.1), ("faro", 7.2, -2.0), ("isola1", -2.4, -11.5), ("isola2", 22, -8.8), ("isola3", 18, 7.6), ("isola4", 0.5, 11.0)):
        print("QUOTA", name, max((level for level, _ in LEVELS if tall(x, z) >= level), default=-9))


realm_relief()
