"""La navata dei re: pezzi della cripta, grandi e riutilizzabili.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_crypt.py -- [pezzi]

Senza nomi li crea tutti. Per un pezzo nuovo, dopo la prima importazione in Godot, nel suo file .import
va messo import_script/path="res://world/crypt/crypt_import.gd" (i materiali; tests/test_crypt.gd controlla).
Per vederli: preview.py (foto) o show_crypt.py (nel Blender aperto). Il modulo dell'architettura è BAY: distanza tra due pilastri.
Ogni pezzo ha l'origine a terra, al centro, e guarda verso la telecamera.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stone_kit import *  # noqa: E402,F403

BAY = 11.0
PIER_TOP = 6.8
ARCH_RISE = 4.9
NAVE = 12.0
PIECES = {}


def piece(function):
    PIECES[function.__name__] = function
    return function


# ---------------------------------------------------------------- architettura

def _pier_shaft(p, top, broken=False):
    p.box((0, 0.3, 0), (3.0, 0.6, 3.0), p.pick(STONE), 0.12, rough=0.03)
    p.box((0, 0.78, 0), (2.6, 0.4, 2.6), p.pick(STONE), 0.1, rough=0.02)
    p.lathe([(1.35, 0.95), (1.42, 1.08), (1.3, 1.22), (1.05, 1.3), (1.12, 1.4), (0.95, 1.5)], p.pick(PALE), 12)
    y = 1.5
    while y < top - 0.05:
        tall = min(p.random.uniform(0.75, 1.25), top - y)
        color = p.pick(STONE, 0.1)
        shift = (p.random.uniform(-0.03, 0.03), y, p.random.uniform(-0.03, 0.03))
        r = 0.86
        p.lathe([(r - 0.07, 0.0), (r, 0.06), (r, tall - 0.06), (r - 0.07, tall)],
                [lighten(color, 0.1), color, lighten(color, 0.12)], 8, shift, p.random.uniform(0.44, 0.56))
        y += tall
    for i in range(4):
        t = math.tau * i / 4 + math.pi / 4
        x, z = math.cos(t) * 0.93, math.sin(t) * 0.93
        high = top - (p.random.uniform(0.3, 2.2) if broken else 0)
        tone = p.pick(PALE)
        p.lathe([(0.36, 1.5), (0.27, 1.62), (0.25, 1.75), (0.25, high)], tone, 6, (x, 0, z))
        if not broken or high > 4.4:
            p.lathe([(0.27, 3.9), (0.38, 4.0), (0.38, 4.14), (0.27, 4.24)], p.pick(PALE), 6, (x, 0, z))


@piece
def pier():
    """Pilastro a fascio con capitello di foglie e teschi."""
    p = Piece("pier", 3)
    _pier_shaft(p, 5.2)
    p.lathe([(0.95, 5.15), (1.1, 5.25), (1.1, 5.38), (0.95, 5.46)], p.pick(PALE), 12)
    p.lathe([(0.98, 5.45), (1.05, 5.8), (1.35, 6.2), (1.5, 6.32)], p.pick(STONE), 8)
    for ring, (y, r, n, size) in enumerate(((5.62, 1.05, 8, 0.42), (6.0, 1.28, 8, 0.5))):
        for i in range(n):
            t = math.tau * (i + 0.5 * ring) / n
            with p.at(math.cos(t) * r, y, math.sin(t) * r, ry=90 - math.degrees(t), rx=22):
                p.box((0, 0, 0), (size * 0.62, size, 0.16), p.pick(PALE), 0.05, taper=0.55)
                p.box((0, size * 0.46, 0.12), (size * 0.36, 0.14, 0.2), p.pick(PALE), 0.04)
    p.box((0, 6.55, 0), (3.1, 0.46, 3.1), p.pick(PALE), 0.12, rough=0.02)
    for i in range(4):
        with p.at(ry=90 * i):
            with p.at(0, 6.08, 1.42):
                p.skull(0.62, p.pick(PALE))
    p.build()


@piece
def pier_broken():
    """Lo stesso pilastro, spezzato, con i rocchi caduti accanto."""
    p = Piece("pier_broken", 8)
    _pier_shaft(p, 4.3, True)
    rnd = p.random
    color = p.pick(STONE)
    ring = [(0.86 * math.cos(math.tau * (i + 0.5) / 8), 0.86 * math.sin(math.tau * (i + 0.5) / 8)) for i in range(8)]
    p.loft([[Vector((x, 4.3, z)) for x, z in ring], [Vector((x * 0.96, 4.75 + 0.55 * x + rnd.uniform(-0.2, 0.25), z * 0.96)) for x, z in ring]], color)
    for x, z, ry, rz, s in ((2.5, 0.5, 20, 84, 1.0), (-2.3, 1.0, -35, 78, 0.92), (1.7, 1.9, 60, 12, 0.7)):
        with p.at(x, 0.8 * s if rz > 50 else 0.0, z, ry=ry, rz=rz, scale=s):
            c = p.pick(STONE)
            p.lathe([(0.8, -0.5), (0.86, -0.42), (0.86, 0.42), (0.8, 0.5)], [lighten(c, 0.1), c, lighten(c, 0.1)], 8)
    _rubble(p, 26, 3.2, 1.6, 0.34)
    p.build()


def _rubble(p, count, wide, deep, size, tall=0.0):
    rnd = p.random
    for _ in range(count):
        t, r = rnd.uniform(0, math.tau), math.sqrt(rnd.random())
        x, z = math.cos(t) * r * wide, math.sin(t) * r * deep
        s = size * rnd.uniform(0.35, 1.3) * (1.2 - 0.5 * r)
        with p.at(x, s * 0.35 + tall * (1 - r) ** 1.3 * rnd.uniform(0.6, 1), z, rx=rnd.uniform(-35, 35), ry=rnd.uniform(0, 360), rz=rnd.uniform(-35, 35)):
            p.box((0, 0, 0), (s * rnd.uniform(1, 1.8), s, s * rnd.uniform(0.8, 1.4)), p.pick(STONE + PALE[:1], 0.12), 0.07, rough=s * 0.12)


def _arcade(p, broken=False):
    width = BAY - 2.5
    top = PIER_TOP + ARCH_RISE + 1.9
    hole = opening(0, -1, PIER_TOP, width + 0.7, ARCH_RISE + 0.35)
    holes = [hole]
    if broken:
        # Uno squarcio irregolare in alto a destra, dove è entrata la radice.
        def gap(low, high):
            y = (low + high) / 2 - (PIER_TOP + 3.2)
            if y < 0:
                return None
            wide = 1.0 + 0.55 * y + 0.5 * math.sin(y * 5.0)
            return (1.0 - wide * 0.5, 1.0 + wide + 0.6)
        holes.append(gap)
    p.masonry(-BAY / 2, BAY / 2, PIER_TOP, top, 0.6, 0.45, holes, both=True, back=-0.6)
    skip = (9, 10, 11, 12) if broken else ()
    p.arch_stones(0, PIER_TOP, width, ARCH_RISE, 0.85, 0, 1.75, PALE, 9, skip=skip)
    if not broken:
        rib = [(-0.02, -0.3), (-0.26, -0.14), (-0.26, 0.14), (-0.02, 0.3)]
        p.arch_rib(0, PIER_TOP, width, ARCH_RISE, 0, rib, p.pick(STONE), 10)
        with p.at(0, PIER_TOP + ARCH_RISE + 0.35, 0.95):
            p.box((0, 0, -0.25), (1.3, 1.5, 0.6), p.pick(PALE), 0.12, taper=1.2)
            with p.at(0, 0, 0.3):
                p.skull(1.05, p.pick(PALE))
    # Cornice.
    x = -BAY / 2
    while x < BAY / 2 - 0.01:
        wide = min(p.random.uniform(1.3, 2.4), BAY / 2 - x)
        if not (broken and 0.6 < x + wide / 2 < 4.4):
            p.box((x + wide / 2, top + 0.16, 0), (wide - 0.05, 0.34, 1.75), p.pick(PALE), 0.08, rough=0.015)
            for k in (-0.25, 0.25):
                p.box((x + wide * (0.5 + k), top - 0.14, 0.72), (0.3, 0.26, 0.36), p.pick(STONE), 0.05)
        x += wide


@piece
def arcade():
    """Arco acuto tra due pilastri, con chiave di volta a teschio."""
    p = Piece("arcade", 5)
    _arcade(p)
    p.build(False)


@piece
def arcade_broken():
    """Lo stesso arco sfondato."""
    p = Piece("arcade_broken", 11)
    _arcade(p, True)
    p.build(False)


@piece
def triforium():
    """Galleria di archetti sopra l'arcata."""
    p = Piece("triforium", 6)
    openings = [opening(x, 0.9, 2.3, 1.55, 1.1) for x in (-4.1, -1.38, 1.38, 4.1)]
    p.masonry(-BAY / 2, BAY / 2, 0, 4.6, 0.55, 0.4, openings, both=True, back=-0.55, course=(0.5, 0.75))
    for x in (-4.1, -1.38, 1.38, 4.1):
        p.arch_stones(x, 2.3, 1.55, 1.1, 0.34, 0.1, 1.2, PALE, 4)
        p.box((x, 0.82, 0.1), (2.0, 0.24, 1.4), p.pick(PALE), 0.06)
        for side in (-0.72, 0.72):
            p.lathe([(0.2, 0.94), (0.12, 1.05), (0.12, 2.1), (0.2, 2.28)], p.pick(PALE), 6, (x + side, 0, 0.55))
        if p.random.random() < 0.8:
            for k in range(3):
                p.lathe([(0.07, 0.94), (0.12, 1.1), (0.06, 1.3), (0.09, 1.5)], p.pick(STONE), 6, (x - 0.38 + 0.38 * k, 0, 0.5))
            p.box((x, 1.56, 0.5), (1.4, 0.12, 0.26), p.pick(PALE), 0.03)
    p.build(False)


@piece
def vault():
    """Volta a crociera con costoloni, larga BAY e profonda NAVE."""
    p = Piece("vault", 9)
    spring, rise, n = 8.6, 5.6, 14

    def curve(t):
        a = 1.0
        d = 0.25
        r = a + d
        return (math.sqrt(max(r * r - (abs(t) + d) ** 2, 0)) / math.sqrt(r * r - d * d))

    def height(u, v):
        return spring + rise * max(curve(u), curve(v))
    grid = [[Vector((u * BAY / 2, height(u, v), v * NAVE / 2)) for u in (2 * i / n - 1 for i in range(n + 1))]
            for v in (2 * j / n - 1 for j in range(n + 1))]
    for j in range(n):
        for i in range(n):
            color = p.pick(DARK + STONE[2:3], 0.12)
            a, b, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            for points in ((a, b, c), (a, c, d)):
                points = [q.copy() for q in points]
                if _normal_y(points) > 0:
                    points.reverse()
                p.add(points, color)
    for s in (1, -1):
        path = [(t * BAY / 2, height(t, t) - 0.08, s * t * NAVE / 2) for t in (2 * k / 20 - 1 for k in range(21))]
        p.tube(path, 0.3, p.pick(PALE), 6)
    for v in (-1, 1):
        p.tube([(u * BAY / 2, spring + rise * curve(u) - 0.05, v * NAVE / 2) for u in (2 * k / 20 - 1 for k in range(21))], 0.36, p.pick(STONE), 6)
    for u in (-1, 1):
        p.tube([(u * BAY / 2, spring + rise * curve(v) - 0.05, v * NAVE / 2) for v in (2 * k / 20 - 1 for k in range(21))], 0.36, p.pick(STONE), 6)
    p.lathe([(0.2, -0.75), (0.7, -0.5), (0.85, -0.1), (0.6, 0.2)], p.pick(GOLD), 8, (0, spring + rise, 0))
    # Il tetto: ferma il sole.
    p.box((0, spring + rise + 0.6, 0), (BAY, 0.6, NAVE + 1), MORTAR, 0.01, 0)
    p.build(False)


def _normal_y(points):
    return (points[1] - points[0]).cross(points[2] - points[0]).y


def _tracery(p, x, bottom, spring, width, rise, z, glass=0.7):
    """Finestra a due luci con un occhio in alto, montante e vetri rimasti."""
    bar = [(0.0, -0.1), (-0.12, 0.0), (0.0, 0.1), (0.12, 0.0)]
    tone = p.pick(PALE)
    half = width / 2
    p.box((x, (bottom + spring) / 2 + 0.2, z), (0.2, spring - bottom + 0.4, 0.22), tone, 0.05)
    for s in (-1, 1):
        p.arch_rib(x + s * half / 2, spring - 0.1, half, half * 0.85, z, bar, tone, 4)
    r = half * 0.42
    ring = [((x + r * math.cos(t), spring + rise * 0.55 + r * math.sin(t)), (math.cos(t), math.sin(t))) for t in (math.tau * k / 10 for k in range(10))]
    p.sweep(ring, bar, tone, z, closed=True)
    for y in range(int(bottom) + 2, int(spring) + 1, 2):
        p.box((x, y, z), (width, 0.1, 0.12), p.pick(IRON), 0.02)
    tints = hexes("d8792e c9553a a8476a 7d4a86 d9a441 6f7f5c")
    y = bottom
    while y < spring + rise * 0.3:
        for s in (-1, 1):
            for k in range(2):
                if p.random.random() < glass * (1.1 - 0.5 * (y - bottom) / (spring - bottom)):
                    cx = x + s * (half * (0.27 + 0.46 * k))
                    q = [(cx - half * 0.21, y + 0.04), (cx + half * 0.21, y + 0.04), (cx + half * 0.21, y + 0.92), (cx - half * 0.21, y + 0.92)]
                    if p.random.random() < 0.3:
                        q[2] = (q[2][0] - 0.2, q[2][1] - 0.45)
                    if abs(cx - x) + half * 0.2 < half - max(0, y + 0.9 - spring) * 0.8:
                        p.add([Vector((a, b, z)) for a, b in q], p.pick(tints, 0.2), "glass")
        y += 1.0


def _blind_arcade(p, x0, x1, z, count, skulls=True):
    """Zoccolo di archetti ciechi; dentro, teschi e ombra."""
    wide = (x1 - x0) / count
    p.box(((x0 + x1) / 2, 0.25, z + 0.15), (x1 - x0, 0.5, 0.9), p.pick(STONE), 0.1)
    for i in range(count):
        x = x0 + wide * (i + 0.5)
        p.arch_stones(x, 1.7, wide - 0.55, (wide - 0.55) * 0.62, 0.26, z + 0.12, 0.6, PALE, 3)
        if skulls and p.random.random() < 0.6:
            with p.at(x + p.random.uniform(-0.1, 0.1), 0.78, z + 0.2, ry=p.random.uniform(-25, 25)):
                p.skull(0.6)
    for i in range(count + 1):
        p.lathe([(0.24, 0.5), (0.15, 0.62), (0.15, 1.55), (0.26, 1.72)], p.pick(PALE), 6, (x0 + wide * i, 0, z + 0.25))
    p.box(((x0 + x1) / 2, 2.95, z + 0.1), (x1 - x0, 0.24, 0.7), p.pick(PALE), 0.06)


WALL_TOP = 17.4


@piece
def wall_lancets():
    """Parete di fondo con tre finestre alte e contrafforti sul retro: va bene anche come fianco esterno."""
    p = Piece("wall_lancets", 21)
    windows = [(-3.4, 4.4, 9.2, 1.9, 1.9), (0, 4.4, 10.8, 2.3, 2.3), (3.4, 4.4, 9.2, 1.9, 1.9)]
    p.masonry(-BAY / 2, BAY / 2, 0, WALL_TOP, 0.5, 0.45, [opening(*w) for w in windows], both=True, back=-0.7)
    for x, bottom, spring, width, rise in windows:
        p.arch_stones(x, spring, width, rise, 0.42, 0.05, 1.5, PALE, 5)
        y = bottom
        while y < spring - 0.05:
            tall = min(p.random.uniform(0.6, 1.0), spring - y)
            for s in (-1, 1):
                p.box((x + s * (width / 2 + 0.2), y + tall / 2, 0.05), (0.42, tall - 0.05, 1.45), p.pick(PALE, 0.08), 0.06)
            y += tall
        p.box((x, bottom - 0.12, 0.1), (width + 1.1, 0.3, 1.7), p.pick(PALE), 0.08)
        _tracery(p, x, bottom, spring, width, rise, -0.1)
    _blind_arcade(p, -BAY / 2 + 0.2, BAY / 2 - 0.2, 0.55, 5)
    for x in (-BAY / 2, -1.75, 1.75, BAY / 2):
        for low, high, deep in ((0, 5, 1.6), (5, 10.5, 1.1), (10.5, 14.5, 0.6)):
            p.box((x, (low + high) / 2, -0.7 - deep / 2), (1.0, high - low - 0.05, deep), p.pick(STONE), 0.1, rough=0.03)
            p.box((x, high, -0.7 - deep / 2), (1.15, 0.22, deep + 0.2), p.pick(PALE), 0.05)
    p.build()


@piece
def wall_rose():
    """Parete di fondo con il grande rosone. Larga due moduli."""
    p = Piece("wall_rose", 33)
    cy, r = 8.8, 4.1
    sides = [(-8.2, 4.6, 9.4, 1.9, 2.0), (8.2, 4.6, 9.4, 1.9, 2.0)]
    p.masonry(-BAY, BAY, 0, WALL_TOP, 0.5, 0.45, [round_hole(0, cy, r + 0.3)] + [opening(*w) for w in sides], both=False, back=-0.7)
    for x, bottom, spring, width, rise in sides:
        p.arch_stones(x, spring, width, rise, 0.42, 0.05, 1.4, PALE, 5)
        for s in (-1, 1):
            for k in range(6):
                p.box((x + s * (width / 2 + 0.2), bottom + 0.8 * k + 0.4, 0.05), (0.42, 0.75, 1.35), p.pick(PALE, 0.08), 0.06)
        p.box((x, bottom - 0.12, 0.1), (width + 1.1, 0.3, 1.6), p.pick(PALE), 0.08)
        _tracery(p, x, bottom, spring, width, rise, -0.1)
    # Cerchio di conci e modanature.
    n = 28
    for i in range(n):
        a, b = math.tau * i / n + 0.008, math.tau * (i + 1) / n - 0.008
        corners = {}
        for s, t in ((-1, a), (1, b)):
            for k, rr in ((-1, r), (1, r + (0.95 if i % 2 else 0.8))):
                for d in (-1, 1):
                    corners[(s, k, d)] = Vector((rr * math.cos(t), cy + rr * math.sin(t), 0.1 + d * 0.72))
        p.hexa(corners, p.pick(PALE, 0.1), 0.07)

    def circle(radius, steps=36):
        return [((radius * math.cos(t), cy + radius * math.sin(t)), (math.cos(t), math.sin(t))) for t in (math.tau * k / steps for k in range(steps))]
    bar = [(0.16, 0.0), (0.0, 0.2), (-0.16, 0.0), (0.0, -0.2)]
    tone = p.pick(PALE)
    p.sweep(circle(r - 0.1), bar, tone, 0.0, True)
    p.sweep(circle(1.15, 20), bar, tone, 0.0, True)
    p.sweep(circle(0.42, 12), bar, p.pick(GOLD), 0.0, True)
    petals = 12
    missing = {2, 3, 9}
    tints = hexes("e08a35 d2603c b84c62 8a4d86 e0ac4a 9c5a7c")
    for i in range(petals):
        t = math.tau * i / petals
        gone = i in missing
        end = r - 0.1 if not gone else 2.0 + 0.5 * p.random.random()
        p.tube([(math.cos(t) * q, cy + math.sin(t) * q, 0) for q in (1.15, (1.15 + end) / 2, end)], [0.13, 0.1, 0.13], tone, 6)
        m = t + math.pi / petals
        if not gone and (i + 1) % petals not in missing:
            q = 3.25
            ring = [((math.cos(m) * q + 0.5 * math.cos(k), cy + math.sin(m) * q + 0.5 * math.sin(k)), (math.cos(k), math.sin(k))) for k in (math.tau * j / 9 for j in range(9))]
            p.sweep(ring, [(a * 0.6, b * 0.7) for a, b in bar], tone, 0.0, True)
        if i in missing or p.random.random() < 0.1:
            continue
        color = tints[i % len(tints)]
        for r0, r1, dim in ((1.25, 2.05, 0.0), (2.1, 2.85, 0.12), (2.9, 3.95, -0.1)):
            if r1 > 3 and p.random.random() < 0.25:
                continue
            a, b = t + 0.05, t + math.tau / petals - 0.05
            c = lighten(color, dim) if dim > 0 else mix(color, tints[(i + 2) % 6], -dim * 4)
            p.add([Vector((rr * math.cos(q), cy + rr * math.sin(q), -0.02)) for rr, q in ((r0, a), (r1, a), (r1, (a + b) / 2), (r1, b), (r0, b))], c, "glass")
    for i in range(8):
        t = math.tau * i / 8
        p.tube([(math.cos(t) * q, cy + math.sin(t) * q, 0) for q in (0.42, 1.15)], 0.07, p.pick(GOLD), 5)
    _blind_arcade(p, -BAY + 0.2, BAY - 0.2, 0.55, 10)
    for x in (-5.9, 5.9):
        y = 3.1
        while y < WALL_TOP - 0.1:
            tall = min(p.random.uniform(0.8, 1.3), WALL_TOP - y)
            p.box((x, y + tall / 2, 0.75), (0.95, tall - 0.05, 0.6), p.pick(STONE), 0.12)
            y += tall
    p.build()


@piece
def nave_floor():
    """Pavimento della navata: lastre sconnesse e una corsia centrale consumata. Largo BAY, profondo NAVE."""
    p = Piece("nave_floor", 14)
    p.box((0, -0.6, 0), (BAY, 0.7, NAVE), MORTAR, 0.01, 0)
    z = -NAVE / 2
    while z < NAVE / 2 - 0.01:
        deep = min(p.random.uniform(1.1, 1.8), NAVE / 2 - z)
        x = -BAY / 2
        while x < BAY / 2 - 0.01:
            wide = min(p.random.uniform(1.2, 2.4), BAY / 2 - x)
            if BAY / 2 - x - wide < 0.5:
                wide = BAY / 2 - x
            if p.random.random() > 0.05:
                drop = p.random.uniform(-0.05, 0.05)
                p.box((x + wide / 2, -0.2 + drop, z + deep / 2), (wide - 0.06, 0.4, deep - 0.06), p.pick(STONE + PALE[2:3], 0.1), 0.07, rough=0.03,
                      keep=lambda n: n.y > -0.5)
            x += wide
        z += deep
    p.build(False)


# ---------------------------------------------------------------- re, tombe, ossa

def _crown(p, r, y=0.0, colors=GOLD, points=8, squash=1.0):
    p.lathe([(r * 1.02, y), (r * 1.1, y + 0.04), (r * 1.08, y + r * 0.42), (r * 0.98, y + r * 0.44), (r * 0.96, y)], p.pick(colors), 16, squash=squash, caps=False)
    for i in range(points):
        t = math.tau * (i + 0.5) / points
        tall = r * (0.95 if i % 2 else 0.6)
        with p.at(math.cos(t) * r * 1.03, y + r * 0.36, math.sin(t) * r * 1.03 * squash, ry=90 - math.degrees(t), rx=8):
            p.box((0, tall / 2, 0), (r * 0.42, tall, r * 0.12), p.pick(colors), r * 0.03, taper=0.12)


def _robe(p, stations, colors, folds=11, depth=0.09):
    """Veste a pieghe: stations = [(raggio x, raggio z, y, z)]."""
    n = folds * 2
    rings = []
    for k, (rx, rz, y, z) in enumerate(stations):
        fade = 1 - k / (len(stations) - 1) * 0.8
        rings.append([Vector((math.cos(t) * rx * (1 + depth * fade * (-1) ** i), y, z + math.sin(t) * rz * (1 + depth * fade * (-1) ** i)))
                      for i, t in enumerate(math.tau * i / n for i in range(n))])
    p.loft(rings, [p.pick(colors, 0.06) for _ in rings])


def _sword(p, length, width, blade, metal):
    """Spada con la punta a y=0 e la lama lungo y."""
    half = width / 2
    p.loft([[Vector((x * k, y, z * k)) for x, z in ((-half, 0), (0, half * 0.4), (half, 0), (0, -half * 0.4))]
            for y, k in ((0, 0.05), (width * 1.3, 0.85), (length * 0.72, 1.0))], blade)
    p.box((0, length * 0.74, 0), (width * 4.2, width * 0.55, width * 0.8), p.pick(metal), width * 0.15)
    for s in (-1, 1):
        p.box((s * width * 2.1, length * 0.725, 0), (width * 0.6, width * 0.9, width * 0.9), p.pick(metal), width * 0.18)
    p.lathe([(width * 0.24, length * 0.75), (width * 0.3, length * 0.85), (width * 0.22, length * 0.95)], p.pick(metal), 6)
    p.lathe([(width * 0.2, length * 0.94), (width * 0.5, length * 0.97), (width * 0.5, length), (width * 0.2, length * 1.03)], p.pick(metal), 8)


def _king(p):
    """Re scheletro in armatura, alto circa 8, appoggiato alla spada."""
    _robe(p, [(1.75, 1.15, 0, 0), (1.6, 1.0, 0.5, 0), (1.35, 0.85, 2.2, 0), (1.0, 0.66, 3.6, 0), (0.92, 0.6, 3.9, 0)], STONE)
    # Tunica più corta e placche sui fianchi.
    for s in (-1, 0, 1):
        with p.at(s * 0.62, 3.55, 0.62 - abs(s) * 0.1, ry=s * 28, rx=-9):
            p.box((0, -0.55, 0), (0.62, 1.2, 0.16), p.pick(PALE), 0.06, taper=0.9)
            p.box((0, -1.35, 0.04), (0.5, 0.55, 0.14), p.pick(PALE), 0.06)
    p.lathe([(1.0, 3.75), (1.12, 3.82), (1.12, 4.0), (1.0, 4.08)], p.pick(GOLD), 12, squash=0.68)
    with p.at(0, 3.9, 0.78):
        p.skull(0.42, p.pick(GOLD))
    # Torace: ombra dentro, costole fuori.
    p.lathe([(0.55, 4.0), (0.85, 4.6), (0.95, 5.3), (0.6, 5.85)], p.pick(DARK), 10, squash=0.62)
    for k in range(5):
        y = 4.35 + 0.29 * k
        r = 0.86 + 0.24 * math.sin((k + 0.6) / 5 * math.pi)
        for s in (-1, 1):
            p.tube([(s * r * math.sin(a), y + 0.14 * math.cos(a * 1.3), 0.66 * r * math.cos(a)) for a in (0.12, 0.5, 0.95, 1.4, 1.9)],
                   [0.08, 0.1, 0.1, 0.09, 0.07], p.pick(PALE), 5)
    p.box((0, 5.0, 0.68), (0.2, 1.35, 0.16), p.pick(PALE), 0.05)
    # Mantello.
    rows = []
    for y, w, z in ((5.95, 1.25, -0.35), (5.3, 1.75, -0.75), (3.6, 1.95, -0.95), (1.6, 2.15, -1.2), (0.05, 2.45, -1.5)):
        rows.append((y, w, z))
    for a, b in zip(rows, rows[1:]):
        for i in range(12):
            def point(row, i, back=0.0):
                u = i / 6 - 1
                fold = 0.13 * (-1) ** i * (1 - row[0] / 7)
                return Vector((u * row[1], row[0], row[2] + 0.45 * u * u + fold - back))
            quad = [point(a, i), point(a, i + 1), point(b, i + 1), point(b, i)]
            tint = p.pick(DARK, 0.1)
            p.add(quad[::-1], tint)
            p.add([q - Vector((0, 0, 0.1)) for q in quad], tint)
    # Spalle a strati con punte.
    for s in (-1, 1):
        for k, (r, y) in enumerate(((0.78, 5.35), (0.66, 5.62), (0.5, 5.85))):
            with p.at(s * (1.3 - 0.1 * k), y, 0, rz=-s * 24):
                p.lathe([(r, -0.1), (r * 1.02, 0.02), (r * 0.8, 0.28), (r * 0.3, 0.42)], p.pick(PALE if k % 2 else STONE), 8)
        with p.at(s * 1.42, 6.05, 0, rz=-s * 30):
            p.lathe([(0.16, 0), (0.02, 0.6)], p.pick(BRONZE), 5)
        # Braccia e mani sull'elsa.
        p.tube([(s * 1.4, 5.4, 0), (s * 1.62, 4.7, 0.3), (s * 1.5, 4.05, 0.75)], [0.34, 0.3, 0.24], p.pick(STONE), 7)
        p.lathe([(0.1, -0.24), (0.34, -0.05), (0.3, 0.12), (0.1, 0.24)], p.pick(PALE), 7, (s * 1.5, 4.05, 0.78))
        p.tube([(s * 1.5, 4.05, 0.75), (s * 0.95, 4.02, 1.2), (s * 0.34, 4.12, 1.5)], [0.25, 0.3, 0.17], p.pick(PALE), 7)
        for f in range(4):
            y = 4.2 - 0.13 * f + (0.03 if s > 0 else 0)
            p.tube([(s * 0.36, y, 1.5), (s * 0.2, y + 0.04, 1.74), (-s * 0.06, y, 1.72)], [0.075, 0.07, 0.05], p.pick(PALE), 4)
    with p.at(0, 0, 1.55):
        _sword(p, 4.55, 0.52, p.pick(PALE), BRONZE)
    # Collo, teschio chino, corona.
    p.tube([(0, 5.7, -0.05), (0, 6.3, 0.12)], [0.3, 0.24], p.pick(PALE), 7)
    p.lathe([(0.95, 5.72), (0.8, 5.95), (0.45, 6.08)], p.pick(BRONZE), 10, squash=0.72)
    with p.at(0, 6.95, 0.28, rx=14):
        p.skull(1.6, p.pick(PALE))
        with p.at(0, 0.36, -0.1, rx=-6):
            _crown(p, 0.74, 0, GOLD, 8)


def _plinth(p, w, d, h, skulls=3):
    p.box((0, h * 0.12, 0), (w + 0.7, h * 0.24, d + 0.7), p.pick(STONE), 0.1, rough=0.02)
    p.box((0, h * 0.55, 0), (w, h * 0.66, d), p.pick(STONE), 0.08)
    p.box((0, h * 0.93, 0), (w + 0.4, h * 0.16, d + 0.4), p.pick(PALE), 0.07)
    step = w / skulls
    for i in range(skulls):
        with p.at(-w / 2 + step * (i + 0.5), h * 0.54, d / 2 + 0.03):
            p.box((0, 0, 0), (step * 0.8, h * 0.5, 0.1), p.pick(DARK), 0.04)
            with p.at(0, 0, 0.1):
                p.skull(h * 0.4, p.pick(PALE))


@piece
def king_statue():
    """Statua colossale di un re scheletro appoggiato alla spada. Alta quasi 10."""
    p = Piece("king_statue", 41)
    _plinth(p, 4.4, 3.4, 1.5, 4)
    with p.at(0, 1.5, 0):
        _king(p)
    _rubble(p, 14, 3.4, 2.4, 0.3)
    for x, z, h in ((-2.5, 1.9, 0.55), (-2.2, 2.2, 0.35), (2.6, 2.0, 0.45)):
        p.candle(x, 0, z, h, 0.12)
    p.build()


@piece
def king_fallen():
    """La stessa statua crollata: restano le gambe, il busto e la testa sono a terra."""
    p = Piece("king_fallen", 43)
    _plinth(p, 4.4, 3.4, 1.5, 4)
    with p.at(0, 1.5, 0):
        _robe(p, [(1.75, 1.15, 0, 0), (1.6, 1.0, 0.5, 0), (1.4, 0.88, 1.8, 0), (1.25, 0.8, 2.3, 0)], STONE)
        ring = [Vector((math.cos(t) * 1.2, 2.3, math.sin(t) * 0.76)) for t in (math.tau * i / 9 for i in range(9))]
        p.loft([ring, [Vector((q.x * 0.9, 2.55 + 0.45 * q.x + p.random.uniform(-0.2, 0.3), q.z * 0.9)) for q in ring]], p.pick(DARK))
        with p.at(-0.2, 0, 1.5, rz=4):
            half = 0.26
            p.loft([[Vector((x * k, y, z * k)) for x, z in ((-half, 0), (0, 0.1), (half, 0), (0, -0.1))]
                    for y, k in ((0, 0.05), (0.6, 0.85), (2.2, 1.0), (2.45, 0.6))], p.pick(IRON))
    with p.at(4.3, 1.0, 1.0, rx=-18, ry=-28, rz=-14):
        p.skull(2.3, p.pick(PALE))
        with p.at(0.05, 0.5, -0.15, rx=-10, rz=6):
            _crown(p, 1.06, 0, GOLD, 8)
    with p.at(-3.6, 0.55, 0.9, rz=74, ry=25):
        _sword(p, 3.2, 0.46, p.pick(IRON), BRONZE)
    _rubble(p, 40, 5.2, 2.2, 0.42, 0.3)
    p.build()


def _lying_king(p, length):
    """Re disteso, testa a sinistra."""
    h = length / 2
    p.box((-h + 0.55, 0.16, 0), (0.95, 0.3, 1.0), p.pick(CLOTH), 0.1)
    with p.at(-h + 0.55, 0.62, 0, rz=82, ry=-8):
        p.skull(0.72, p.pick(BONE))
        with p.at(0, 0.17, -0.04):
            _crown(p, 0.34, 0, GOLD, 8)
    rings = []
    for x, w, t in ((-h + 0.95, 0.5, 0.35), (-h + 1.3, 0.58, 0.5), (-0.1, 0.46, 0.42), (h - 0.9, 0.36, 0.32), (h - 0.4, 0.34, 0.5), (h - 0.2, 0.25, 0.2)):
        rings.append([Vector((x, max(t * (0.35 + math.sin(a)), 0.0), w * math.cos(a))) for a in (math.tau * i / 10 for i in range(10))])
    p.loft(rings, [p.pick(STONE, 0.08) for _ in rings])
    with p.at(-h + 1.25, 0.72, 0, rz=-90, rx=0):
        with p.at(0, 2.6, 0, rz=180, ry=90):
            _sword(p, 2.6, 0.26, p.pick(IRON), GOLD)
    for s in (-1, 1):
        p.tube([(-h + 1.2, 0.5, s * 0.55), (-h + 1.9, 0.5, s * 0.52), (-h + 1.75, 0.78, s * 0.1)], [0.13, 0.1, 0.08], p.pick(BONE), 5)


def _coffin(p, w=4.4, d=1.9, h=1.45, inside=False):
    p.box((0, 0.13, 0), (w + 0.7, 0.26, d + 0.7), p.pick(STONE), 0.08, rough=0.02)
    p.box((0, 0.34, 0), (w + 0.35, 0.2, d + 0.35), p.pick(PALE), 0.06)
    if inside:
        for s in (-1, 1):
            p.box((0, h / 2 + 0.3, s * (d / 2 - 0.12)), (w, h - 0.5, 0.24), p.pick(STONE), 0.05)
            p.box((s * (w / 2 - 0.12), h / 2 + 0.3, 0), (0.24, h - 0.5, d), p.pick(STONE), 0.05)
        p.box((0, 0.6, 0), (w - 0.3, 0.3, d - 0.3), MORTAR, 0.01)
    else:
        p.box((0, h / 2 + 0.3, 0), (w, h - 0.4, d), p.pick(STONE), 0.05)
    n = 5
    for side in (1, -1):
        with p.at(0, 0, 0, ry=0 if side > 0 else 180):
            for i in range(n):
                x = -w / 2 + w / n * (i + 0.5)
                p.arch_stones(x, h * 0.62, w / n - 0.3, 0.3, 0.12, d / 2 + 0.05, 0.18, PALE, 2)
                if i % 2 == 0:
                    with p.at(x, h * 0.58, d / 2 + 0.1):
                        p.skull(0.42, p.pick(PALE), light=True)
                else:
                    # Corona in rilievo.
                    p.box((x, h * 0.46, d / 2 + 0.02), (0.44, 0.12, 0.12), p.pick(GOLD), 0.03)
                    for k, t in ((-0.16, 0.26), (0, 0.36), (0.16, 0.26)):
                        p.box((x + k, h * 0.5 + t / 2, d / 2 + 0.02), (0.13, t, 0.1), p.pick(GOLD), 0.02, taper=0.15)
            for i in range(n + 1):
                p.lathe([(0.12, 0.44), (0.08, 0.52), (0.08, h - 0.32), (0.13, h - 0.18)], p.pick(PALE), 6, (-w / 2 + w / n * i, 0, d / 2 + 0.06))


@piece
def royal_tomb():
    """Sarcofago con il re disteso sul coperchio, candele ai piedi."""
    p = Piece("royal_tomb", 52)
    _coffin(p)
    p.box((0, 1.55, 0), (4.9, 0.3, 2.35), p.pick(PALE), 0.09, rough=0.01)
    with p.at(0, 1.7, 0):
        _lying_king(p, 4.5)
    for x, z, h in ((-2.9, 1.3, 0.7), (-2.65, 1.5, 0.4), (2.8, 1.35, 0.55), (3.05, 1.2, 0.85), (2.6, 1.55, 0.3)):
        p.candle(x, 0, z, h, 0.11)
    p.build()


@piece
def open_tomb():
    """Sarcofago aperto: il coperchio è scivolato e qualcosa ne è uscito."""
    p = Piece("open_tomb", 55)
    _coffin(p, inside=True)
    with p.at(0.9, 0.92, 1.35, rx=52, ry=-7, rz=3):
        p.box((-0.75, 0, 0), (2.5, 0.28, 2.2), p.pick(PALE), 0.08, rough=0.03)
        p.box((1.45, -0.06, 0.05), (1.8, 0.28, 2.2), p.pick(PALE), 0.08, rough=0.06)
    for x, s in ((-1.5, 0.55), (0.4, 0.45)):
        with p.at(x, 1.0, -0.1, ry=p.random.uniform(-40, 40), rx=-15):
            p.skull(s, light=True)
    for _ in range(8):
        x = p.random.uniform(-1.8, 1.8)
        p.bone((x, 0.9, -0.5), (x + p.random.uniform(-0.6, 0.6), 1.5, 0.3 + p.random.uniform(0, 0.4)), 0.05)
    _rubble(p, 12, 3.0, 1.8, 0.24)
    p.build()


@piece
def ossuary():
    """Parete di loculi: morti avvolti nei sudari, file di teschi, candele. Larga BAY, sta sotto un arco."""
    p = Piece("ossuary", 61)
    wide, tall = BAY - 0.4, 6.7
    cells = []
    heights = (0.55, 2.55, 4.55)
    for y in heights:
        for x in (-3.35, 0.0, 3.35):
            cells.append((x + p.random.uniform(-0.08, 0.08), y, 2.65, 1.45))

    def slot(x, y, w, h):
        return lambda low, high: (x - w / 2, x + w / 2) if high > y + 0.02 and low < y + h - 0.02 else None
    # Corsi allineati ai loculi, così le pietre non li tagliano.
    levels = [0, 0.55, 2.0, 2.55, 4.0, 4.55, 6.0, tall]
    for a, b in zip(levels, levels[1:]):
        p.masonry(-wide / 2, wide / 2, a, b, 0.4, 0.45, [slot(*c) for c in cells], course=(min(0.5, (b - a) * 0.95), 0.76), core=False)
    p.box((0, tall / 2, -1.35), (wide, tall, 0.3), MORTAR, 0.01)
    for y in levels[1:-1:2]:
        p.box((0, y - 0.05, -0.5), (wide, 0.1, 1.5), p.pick(DARK), 0.01)
        p.box((0, y + 1.5, -0.5), (wide, 0.1, 1.5), MORTAR, 0.01)
    for x in (-wide / 2 + 0.3, -1.68, 1.68, wide / 2 - 0.3):
        p.box((x, tall / 2, -0.6), (0.5, tall, 1.3), MORTAR, 0.01)
    rnd = p.random
    kinds = ["shroud", "skulls", "bones", "skulls", "candles", "shroud", "bones", "shroud", "skulls"]
    for (x, y, w, h), kind in zip(cells, kinds):
        p.box((x, y - 0.02, 0.36), (w + 0.35, 0.2, 0.5), p.pick(PALE), 0.05)
        p.arch_stones(x, y + 1.0, w, 0.46, 0.26, 0.3, 0.5, PALE, 5)
        with p.at(x, y + 0.08, -0.35):
            if kind == "shroud":
                rings = []
                for u, a, b in ((-1.2, 0.12, 0.14), (-1.0, 0.24, 0.24), (-0.72, 0.2, 0.2), (-0.45, 0.34, 0.34), (0.1, 0.3, 0.28), (0.8, 0.2, 0.2), (1.1, 0.16, 0.26), (1.22, 0.08, 0.1)):
                    rings.append([Vector((u, 0.26 + b * math.sin(t), a * math.cos(t))) for t in (math.tau * i / 8 for i in range(8))])
                tone = p.pick(hexes("8f8577 7d7470 9a8d78"))
                p.loft(rings, [mix(tone, MORTAR, rnd.uniform(0, 0.25)) for _ in rings])
                for u in (-0.6, -0.15, 0.3, 0.7):
                    p.box((u, 0.3, 0.02), (0.07, 0.6 - 0.12 * (u + 0.6), 0.62 - 0.18 * (u + 0.6)), p.pick(ROOTS), 0.03)
                p.candle(1.05, 0, 0.55, 0.3, 0.07)
            elif kind == "skulls":
                for row, n in enumerate((5, 4)):
                    for i in range(n):
                        if rnd.random() < 0.12:
                            continue
                        with p.at((i - (n - 1) / 2) * 0.5, 0.27 + 0.45 * row, 0.25 - 0.08 * row, ry=rnd.uniform(-28, 28), rz=rnd.uniform(-10, 10)):
                            p.skull(rnd.uniform(0.46, 0.54), light=True)
            elif kind == "bones":
                for i in range(15):
                    u, v = rnd.uniform(-1.0, 0.7), 0.1 + 0.055 * i * rnd.uniform(0.6, 1)
                    p.tube([(u, v, -0.4), (u + rnd.uniform(-0.15, 0.15), v, 0.55)], [0.07, 0.085], p.pick(BONE), 5)
                with p.at(0.95, 0.25, 0.4, ry=-20):
                    p.skull(0.5, light=True)
            else:
                for i in range(7):
                    p.candle(-1.0 + 0.33 * i + rnd.uniform(-0.05, 0.05), 0, rnd.uniform(0, 0.55), rnd.uniform(0.22, 0.75), 0.09, i % 3 != 1)
    p.box((0, tall + 0.12, 0.05), (wide + 0.2, 0.3, 1.2), p.pick(PALE), 0.07)
    p.build()


# ---------------------------------------------------------------- scale, radici, lampadari

@piece
def stairs():
    """Scala monumentale di profilo, sale verso destra. Lunga 9, alta 5, balaustra rotta."""
    p = Piece("stairs", 71)
    n, run, rise = 14, 9.0, 5.0
    for i in range(n):
        x = -run / 2 + run / n * (i + 0.5)
        y = rise / n * (i + 1)
        p.box((x + 0.05, y - 0.13, 0), (run / n + 0.2, 0.26, 3.0), p.pick(PALE if i % 4 else STONE), 0.05, rough=0.015)
        foot = 0.0
        while foot < y - 0.4:
            t = min(p.random.uniform(0.6, 0.95), y - 0.26 - foot)
            under = (x - 1.6) ** 2 / 4.0 + (foot / 2.6) ** 2 < 1
            if not under:
                p.box((x, foot + t / 2, 1.2 + p.random.uniform(-0.04, 0.05)), (run / n - 0.03, t - 0.04, 0.5), p.pick(STONE), 0.06)
            foot += t
        p.box((x, (y - 0.26) / 2, -0.4), (run / n, y - 0.26, 2.2), MORTAR, 0.01)
    p.arch_stones(1.6, 0.9, 3.5, 1.85, 0.4, 1.25, 0.7, PALE, 6)
    for s in (-1, 1):
        for y in (0.22, 0.68):
            p.box((1.6 + s * 1.95, y, 1.25), (0.42, 0.42, 0.7), p.pick(PALE), 0.06)
    for i in range(0, n, 1):
        if i in (5, 6, 7, 11):
            continue
        x, y = -run / 2 + run / n * (i + 0.5), rise / n * (i + 1)
        p.lathe([(0.12, 0), (0.09, 0.08), (0.16, 0.3), (0.08, 0.55), (0.12, 0.8)], p.pick(PALE), 6, (x, y, 1.25))
    slope = math.degrees(math.atan2(rise, run))
    for a, b in ((0, 5), (8, 11), (12, 14)):
        x = -run / 2 + run / n * (a + b) / 2
        y = rise / n * ((a + b) / 2 + 0.5) + 1.0
        with p.at(x, y, 1.25, rz=slope):
            p.box((0, 0, 0), ((b - a) * run / n / math.cos(math.radians(slope)), 0.2, 0.4), p.pick(PALE), 0.06)
    p.box((-run / 2 - 0.35, 0.95, 1.25), (0.7, 1.9, 0.7), p.pick(STONE), 0.1)
    with p.at(-run / 2 - 0.35, 2.3, 1.25, ry=20):
        p.skull(0.95, p.pick(PALE))
    p.build()


def _wander(p, start, end, count, sway):
    a, b = Vector(start), Vector(end)
    return [a.lerp(b, i / (count - 1)) + Vector([p.random.uniform(-sway, sway) * math.sin(math.pi * min(i / (count - 1) * 1.2, 1)) for _ in range(3)]) for i in range(count)]


@piece
def roots():
    """Radici dell'albero di brace che sfondano la volta. Origine in alto: scendono per circa 11."""
    p = Piece("roots", 81)
    rnd = p.random
    for k, (x, z, down, r) in enumerate(((0, 0, 11, 0.62), (-1.1, 0.4, 8.5, 0.42), (1.3, 0.2, 9.5, 0.46), (2.3, -0.3, 6.5, 0.3), (-2.4, 0, 5.5, 0.28), (0.5, 0.7, 7.2, 0.3))):
        path = _wander(p, (x * 0.4, 0.5, z), (x * 1.9 + rnd.uniform(-0.6, 0.6), -down, z + rnd.uniform(-0.5, 0.5)), 11, 0.5)
        p.tube(path, [max(r * (1 - (i / 10) ** 1.4), 0.03) for i in range(11)], p.pick(ROOTS), 7)
        for i in range(2, 10):
            a = path[i]
            for _ in range(2 if i > 4 else 1):
                end = a + Vector((rnd.uniform(-1.5, 1.5), rnd.uniform(-1.9, -0.5), rnd.uniform(-0.5, 0.7)))
                twig = _wander(p, a, end, 5, 0.18)
                p.tube(twig, [0.1 * (1 - j / 5) + 0.015 for j in range(5)], p.pick(ROOTS), 4)
                for _ in range(rnd.choice((0, 1, 2, 3))):
                    with p.at(*(twig[-1] + Vector([rnd.uniform(-0.2, 0.2) for _ in range(3)])), rx=rnd.uniform(-60, 60), ry=rnd.uniform(0, 360), rz=rnd.uniform(-60, 60)):
                        p.box((0, 0, 0), (0.2, 0.3, 0.03), p.pick(hexes("c2402c d9582f a3302e")), 0.01, taper=0.3)
    p.build(False)


def _chain(p, x, z, y0, y1, r=0.13):
    y, k = y0, 0
    while y < y1:
        ring = [(x + (r * 0.62 * math.cos(t) if k % 2 else 0), y + r * 1.2 * math.sin(t), z + (0 if k % 2 else r * 0.62 * math.cos(t))) for t in (math.tau * i / 6 for i in range(7))]
        p.tube(ring, 0.032, p.pick(IRON), 4)
        y, k = y + r * 1.75, k + 1


@piece
def chandelier():
    """Lampadario di ossa e candele. Origine al centro della ruota; la catena sale per 6."""
    p = Piece("chandelier", 91)
    r = 1.55
    for k in range(12):
        a, b = math.tau * k / 12, math.tau * (k + 1) / 12
        p.bone((math.cos(a) * r, 0, math.sin(a) * r), (math.cos(b) * r, 0, math.sin(b) * r), 0.085)
    p.lathe([(r - 0.12, -0.16), (r + 0.02, -0.2), (r + 0.02, -0.1), (r - 0.12, -0.08)], p.pick(IRON), 16, caps=False)
    for k in range(6):
        t = math.tau * (k + 0.5) / 6
        x, z = math.cos(t), math.sin(t)
        p.bone((x * 0.25, 0.05, z * 0.25), (x * r, 0, z * r), 0.07)
        with p.at(x * (r + 0.05), 0.24, z * (r + 0.05), ry=90 - math.degrees(t)):
            p.skull(0.52, light=True)
        p.candle(x * (r + 0.02), 0.46, z * (r + 0.02), 0.3 + 0.12 * (k % 3), 0.09)
        p.tube([(x * r * 0.96, 0.1, z * r * 0.96), (x * 0.1, 2.2, z * 0.1)], 0.03, p.pick(IRON), 4)
    p.lathe([(0.05, -0.75), (0.2, -0.5), (0.32, -0.1), (0.22, 0.2), (0.1, 0.35)], p.pick(BRONZE), 8)
    for k in range(3):
        with p.at(0, -0.12, 0, ry=120 * k):
            with p.at(0, 0, 0.36):
                p.skull(0.4, light=True)
    _chain(p, 0, 0, 2.25, 8.2)
    p.build(False)


# ---------------------------------------------------------------- dettagli

@piece
def skull_pile():
    """Mucchio di teschi e ossa con candele. Largo circa 3."""
    p = Piece("skull_pile", 101)
    rnd = p.random
    for level, (n, r, y) in enumerate(((11, 1.15, 0.26), (8, 0.8, 0.62), (5, 0.42, 0.96), (1, 0, 1.3))):
        for i in range(n):
            t = math.tau * (i + 0.4 * level) / n
            with p.at(math.cos(t) * r + rnd.uniform(-0.07, 0.07), y, math.sin(t) * r * 0.75, ry=90 - math.degrees(t) + rnd.uniform(-35, 35), rx=rnd.uniform(-18, 12), rz=rnd.uniform(-20, 20)):
                p.skull(rnd.uniform(0.5, 0.62), jaw=rnd.random() < 0.5, light=level < 2)
    for _ in range(16):
        t, r = rnd.uniform(0, math.tau), rnd.uniform(1.0, 1.7)
        a = Vector((math.cos(t) * r, 0.08, math.sin(t) * r * 0.75))
        p.bone(a, a + Vector((rnd.uniform(-0.6, 0.6), rnd.uniform(0, 0.25), rnd.uniform(-0.4, 0.4))), 0.05)
    p.candle(-1.35, 0, 0.8, 0.5)
    p.candle(-1.15, 0, 1.05, 0.28)
    p.candle(0.1, 1.55, 0, 0.3, 0.1)
    p.candle(1.4, 0, 0.7, 0.42)
    p.build()


@piece
def candles():
    """Gruppo di candele sciolte su gradini di pietra."""
    p = Piece("candles", 103)
    rnd = p.random
    p.box((0, 0.14, -0.2), (1.9, 0.28, 0.9), p.pick(STONE), 0.06, rough=0.03)
    p.box((0.1, 0.4, -0.4), (1.2, 0.26, 0.5), p.pick(PALE), 0.06, rough=0.03)
    for x, y, z in ((-0.7, 0.28, 0), (-0.45, 0.28, 0.1), (0.7, 0.28, -0.1), (0.5, 0.28, 0.12), (-0.3, 0.53, -0.4), (0.05, 0.53, -0.35), (0.4, 0.53, -0.45), (-0.95, 0, 0.35), (0.2, 0, 0.5), (1.0, 0, 0.3)):
        p.candle(x, y, z, rnd.uniform(0.2, 0.75), rnd.uniform(0.08, 0.13), rnd.random() < 0.75)
    p.build()


@piece
def brazier():
    """Braciere su tre zampe con le ossa che bruciano. La fiamma la aggiunge Godot."""
    p = Piece("brazier", 105)
    for k in range(3):
        t = math.tau * k / 3 + 0.5
        x, z = math.cos(t), math.sin(t)
        p.tube([(x * 0.62, 0, z * 0.62), (x * 0.38, 0.55, z * 0.38), (x * 0.3, 1.1, z * 0.3), (x * 0.6, 1.55, z * 0.6)], [0.08, 0.06, 0.06, 0.08], p.pick(IRON), 5)
    p.lathe([(0.2, 1.05), (0.55, 1.22), (0.78, 1.55), (0.84, 1.72), (0.7, 1.72), (0.6, 1.5)], p.pick(BRONZE), 10, caps=False)
    p.lathe([(0.66, 1.5), (0.5, 1.62), (0.1, 1.7)], p.pick(DARK), 8)
    for k in range(5):
        with p.at(ry=72 * k):
            with p.at(0, 1.5, 0.8, rx=-10):
                p.skull(0.3, p.pick(BRONZE), light=True)
    for k in range(7):
        t = p.random.uniform(0, math.tau)
        p.bone((math.cos(t) * 0.45, 1.68, math.sin(t) * 0.45), (-math.cos(t) * 0.2, 2.0, -math.sin(t) * 0.2), 0.05)
    p.lathe([(0.45, 1.66), (0.35, 1.78), (0.1, 1.84)], FLAME, 7, layer="glow")
    p.build()


@piece
def banner():
    """Stendardo reale consumato, con la corona. Origine in alto: scende per 6."""
    p = Piece("banner", 107)
    p.moss = 0
    rnd = p.random
    p.tube([(-1.35, 0, 0), (1.35, 0, 0)], 0.09, p.pick(IRON), 6)
    for s in (-1, 1):
        p.lathe([(0.02, -0.2), (0.17, 0), (0.02, 0.24)], p.pick(GOLD), 6, (s * 1.4, 0, 0))
    columns, rows = 10, 12
    ends = [rows - (1.5 if i % 3 == 0 else 0) - rnd.uniform(0, 2.4) - 1.6 * (1 - abs(i / columns - 0.5) * 2) for i in range(columns + 1)]

    def spot(i, j, back=0.0):
        u = i / columns - 0.5
        v = min(j, ends[i])
        return Vector((u * 2.3 * (1 - 0.012 * v), -v * 0.5, 0.12 + 0.13 * math.sin(i * 1.25 + v * 0.3) * min(v / 3, 1) - back))
    for j in range(rows):
        for i in range(columns):
            if j >= max(ends[i], ends[i + 1]):
                continue
            edge = i in (0, columns - 1)
            tone = p.pick(GOLD if edge and j % 4 else CLOTH, 0.05)
            tone = mix(tone, MORTAR, 0.32 * (j / rows) ** 1.5)
            quad = [spot(i, j + 1), spot(i + 1, j + 1), spot(i + 1, j), spot(i, j)]
            for tri in ((0, 1, 2), (0, 2, 3)):
                points = [quad[k] for k in tri]
                if (points[1] - points[0]).cross(points[2] - points[0]).length > 1e-5:
                    p.add(points, tone)
                    p.add([q - Vector((0, 0, 0.03)) for q in points[::-1]], mix(tone, MORTAR, 0.3))
    with p.at(0, -1.7, 0.31):
        gold = p.pick(GOLD)
        p.box((0, -0.3, 0), (1.1, 0.2, 0.05), gold, 0.02)
        for x, t in ((-0.45, 0.55), (0, 0.75), (0.45, 0.55)):
            p.box((x, -0.2 + t / 2, 0), (0.26, t, 0.05), gold, 0.02, taper=0.1)
        with p.at(0, -0.95, 0.05, scale=(1, 1, 0.25)):
            p.skull(0.8, gold)
    p.build(False)


@piece
def gargoyle():
    """Mensola con un teschio alato, da appendere al muro."""
    p = Piece("gargoyle", 109)
    p.box((0, 0.75, 0.55), (1.6, 0.3, 1.5), p.pick(PALE), 0.08)
    p.box((0, 0.3, 0.3), (1.15, 0.65, 0.9), p.pick(STONE), 0.1, taper=1.25)
    p.box((0, -0.25, 0.12), (0.7, 0.5, 0.5), p.pick(STONE), 0.1, taper=1.5)
    with p.at(0, 0.15, 0.95, rx=12):
        p.skull(1.0, p.pick(PALE))
        for s in (-1, 1):
            p.tube([(s * 0.3, 0.3, 0), (s * 0.55, 0.65, 0.05), (s * 0.45, 1.0, 0.25)], [0.12, 0.09, 0.02], p.pick(BRONZE), 6)
    for s in (-1, 1):
        for k in range(4):
            with p.at(s * 0.6, 0.25 - 0.1 * k, 0.4, rz=-s * (62 - 24 * k)):
                p.box((0, 0.55, 0), (0.24, 1.25 - 0.14 * k, 0.12), p.pick(PALE), 0.04, taper=0.4)
    p.build(False)


@piece
def urns():
    """Tre urne funerarie, una rotta."""
    p = Piece("urns", 111)
    shape = [(0.26, 0), (0.3, 0.06), (0.22, 0.14), (0.5, 0.5), (0.56, 0.8), (0.42, 1.12), (0.24, 1.24), (0.32, 1.34)]
    for x, z, k, colors in ((-0.8, 0, 1.15, BRONZE), (0.45, -0.25, 0.9, STONE)):
        tones = [p.pick(colors, 0.1) for _ in shape]
        tones[3] = p.pick(GOLD)
        p.lathe([(r * k, y * k) for r, y in shape], tones, 9, (x, 0, z))
        p.lathe([(0.34 * k, 1.34 * k), (0.2 * k, 1.5 * k), (0.07 * k, 1.56 * k), (0.1 * k, 1.68 * k), (0.02, 1.76 * k)], p.pick(PALE), 8, (x, 0, z))
    with p.at(1.35, 0.42, 0.45, rz=-78, ry=25):
        p.lathe([(r * 0.8, y * 0.8 - 0.4) for r, y in shape[:6]], p.pick(BRONZE), 9)
    for _ in range(9):
        with p.at(1.9 + p.random.uniform(-0.5, 0.5), 0.05, 0.6 + p.random.uniform(-0.4, 0.4), ry=p.random.uniform(0, 360), rz=p.random.uniform(-20, 20)):
            p.box((0, 0, 0), (p.random.uniform(0.12, 0.3), 0.06, 0.2), p.pick(BRONZE + DARK), 0.02)
    p.build()


@piece
def coffin_upright():
    """Bara di legno in piedi, socchiusa, con il suo ospite."""
    p = Piece("coffin_upright", 113)
    wood = hexes("5a3f3a 6b4a3e 4e3537")
    outline = [(-0.55, 0), (0.55, 0), (0.95, 2.5), (0.55, 3.6), (-0.55, 3.6), (-0.95, 2.5)]

    def slab(z0, z1, k, color):
        p.loft([[Vector((x * k, 1.7 + (y - 1.7) * k, z)) for x, y in outline] for z in (z0, z1)], color)
    slab(-0.75, -0.6, 1.0, p.pick(wood))
    for a, b in zip(outline, outline[1:] + outline[:1]):
        m, d = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), (b[0] - a[0], b[1] - a[1])
        with p.at(m[0], m[1], -0.35, rz=math.degrees(math.atan2(d[1], d[0]))):
            p.box((0, 0, 0), (math.hypot(*d) + 0.08, 0.12, 0.8), p.pick(wood), 0.03)
    with p.at(0, 2.85, -0.3, rx=10, rz=7):
        p.skull(0.62)
    for k in range(5):
        for s in (-1, 1):
            p.tube([(s * 0.42 * math.sin(a), 2.35 - 0.17 * k, -0.45 + 0.26 * math.cos(a)) for a in (0.1, 0.7, 1.4)], 0.04, p.pick(BONE), 4)
    p.tube([(0, 2.5, -0.4), (0, 1.35, -0.45)], 0.07, p.pick(BONE), 5)
    for s in (-1, 1):
        p.bone((s * 0.18, 1.3, -0.4), (s * 0.24, 0.72, -0.25), 0.055)
        p.bone((s * 0.24, 0.72, -0.25), (s * 0.22, 0.12, -0.4), 0.05)
        p.bone((s * 0.5, 2.25, -0.4), (s * 0.55, 1.65, -0.3), 0.05)
        p.bone((s * 0.55, 1.65, -0.3), (s * 0.15, 1.75, -0.12), 0.045)
    with p.at(1.15, 0, 0.35, ry=38, rz=-7):
        p.loft([[Vector((x, y, z)) for x, y in outline] for z in (0, 0.14)], p.pick(wood))
        for y in (0.7, 1.6, 2.6):
            p.box((0, y, 0.18), (1.5, 0.12, 0.05), p.pick(IRON), 0.02)
        with p.at(0, 2.7, 0.2, scale=(1, 1, 0.4)):
            p.skull(0.55, p.pick(BRONZE), light=True)
    p.build()


@piece
def rubble():
    """Cumulo di macerie e ossa, largo 5."""
    p = Piece("rubble", 115)
    _rubble(p, 70, 2.6, 1.3, 0.55, 1.0)
    for _ in range(5):
        t = p.random.uniform(0, math.tau)
        with p.at(math.cos(t) * 1.6, 0.42, 0.9 + 0.3 * math.sin(t), ry=p.random.uniform(-50, 50), rz=p.random.uniform(-40, 40)):
            p.skull(0.5, light=True)
    p.build()


@piece
def chains():
    """Due catene per reggere una piattaforma sospesa. Origine in basso, salgono per 9; distanza 3."""
    p = Piece("chains", 117)
    for x in (-1.5, 1.5):
        p.lathe([(0.2, -0.05), (0.26, 0.05), (0.12, 0.16)], p.pick(BRONZE), 8, (x, 0, 0))
        _chain(p, x, 0, 0.2, 9.0, 0.19)
    p.build(False)


@piece
def block_skull():
    """Teschio in rilievo per i blocchi su cui si cammina (world/terrain_mesh.gd)."""
    p = Piece("block_skull", 119)
    p.moss = 0.2
    p.box((0, 0, -0.06), (0.86, 0.74, 0.2), p.pick(PALE), 0.06)
    p.box((0, 0, 0.03), (0.66, 0.56, 0.04), p.pick(DARK), 0.02)
    with p.at(0, 0, 0.02, scale=(1, 1, 0.55)):
        p.skull(0.52, p.pick(PALE), light=True)
    p.build(False)


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

for name in names or PIECES:
    PIECES[name]()
