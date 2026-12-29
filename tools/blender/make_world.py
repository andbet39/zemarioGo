"""Il mondo in superficie e gli oggetti del gioco: rovine, resti di giganti, mura, tesori.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_world.py -- [pezzi]
Tutti insieme, con importazione in Godot: tools/blender/build.sh
"""
import math
import sys
from pathlib import Path

from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stone_kit import *  # noqa: E402,F403
from shapes import chain, crown, rubble, sword, wander  # noqa: E402

PIECES = {}
WOOD = hexes("5a3f3a 6b4a3e 4e3537")
OLD_BONE = hexes("9c8f94 a89a96 8b8090 b0a29a")
AMBER = hexes("ff9a3c")[0]


def piece(function):
    PIECES[function.__name__] = function
    return function


def new(name, seed, moss=0.35):
    p = Piece(name, seed, "world")
    p.moss = moss
    return p


# ---------------------------------------------------------------- oggetti del gioco

@piece
def giant_hand():
    """Mano di gigante che esce da terra e offre la spada. Il centro del palmo è l'origine."""
    p = new("giant_hand", 3, 0.42)
    tone = OLD_BONE
    for k, (angle, reach, thick) in enumerate(((198, 0.95, 1.15), (232, 1.12, 1.0), (263, 1.2, 1.0), (294, 1.12, 0.95), (338, 0.9, 0.9))):
        t = math.radians(angle)
        out = Vector((math.cos(t) * 1.75, 0, math.sin(t) * 1.25))
        up = Vector((0, 1, 0))
        inward = -out.normalized()
        a = out * 0.8 + up * -0.5
        b = out * 1.12 + up * 1.15 * reach
        c = out * 1.02 + inward * 0.25 + up * 2.3 * reach
        d = out * 0.62 + up * 3.05 * reach
        for s, e, r in ((a, b, 0.3), (b, c, 0.25), (c, d, 0.2)):
            p.bone(s, e, r * thick, p.pick(tone))
        p.tube([d, d + inward * 0.32 + up * 0.12], [0.2 * thick, 0.05], p.pick(DARK), 5)
    for k in range(5):
        t = math.radians(200 + 35 * k)
        p.tube([(math.cos(t) * 0.3, -0.12, math.sin(t) * 0.2), (math.cos(t) * 1.4, -0.02, math.sin(t))], [0.24, 0.3], p.pick(tone), 6)
    rubble(p, 26, 2.3, 1.5, 0.3)
    p.build()


@piece
def royal_chest():
    """Forziere del re, senza coperchio. Largo 2.2; il coperchio è chest_lid, incernierato a y=1.0, z=-0.6."""
    p = new("royal_chest", 5, 0)
    for z in (-0.6, 0.6):
        for y in (0.28, 0.62, 0.9):
            p.box((0, y, z), (2.0, 0.31, 0.14), p.pick(WOOD), 0.03)
    for x in (-0.98, 0.98):
        p.box((x, 0.55, 0), (0.14, 0.98, 1.2), p.pick(WOOD), 0.03)
    p.box((0, 0.1, 0), (2.1, 0.16, 1.34), p.pick(WOOD), 0.03)
    for x in (-1.02, 1.02):
        for z in (-0.62, 0.62):
            p.box((x, 0.55, z), (0.26, 1.12, 0.26), p.pick(GOLD), 0.05)
    p.box((0, 1.0, 0.64), (2.2, 0.14, 0.12), p.pick(GOLD), 0.03)
    for x in (-0.5, 0.5):
        p.box((x, 0.55, 0.68), (0.18, 0.98, 0.06), p.pick(IRON), 0.02)
    with p.at(0, 0.72, 0.74):
        p.skull(0.46, p.pick(GOLD))
    p.box((0, 0.3, 0), (1.8, 0.1, 1.05), AMBER, 0.02, layer="glow")
    p.build()


@piece
def chest_lid():
    """Coperchio bombato: l'origine è la cerniera, si apre ruotando su x."""
    p = new("chest_lid", 6, 0)
    n = 6
    for i in range(n):
        a, b = math.pi * i / n, math.pi * (i + 1) / n
        m = (a + b) / 2
        with p.at(0, math.sin(m) * 0.55, 0.62 - math.cos(m) * 0.64, rx=-90 + math.degrees(m)):
            p.box((0, 0, 0), (2.02, 0.12, 0.38), p.pick(WOOD), 0.03)
            for x in (-1.0, -0.5, 0.5, 1.0):
                p.box((x, 0.03, 0), (0.2, 0.16, 0.4), p.pick(GOLD if abs(x) == 1 else IRON), 0.03)
    for x in (-0.94, 0.94):
        p.loft([[Vector((x + s, max(math.sin(t) * 0.5, 0), 0.62 - math.cos(t) * 0.58)) for t in (math.pi * k / 6 for k in range(7))] for s in (-0.05, 0.05)], p.pick(WOOD))
    p.build(False)


@piece
def rock_block():
    """Masso rompibile 2 x 2 x 2: blocchi spaccati, con la luce che filtra dalle crepe."""
    p = new("rock_block", 7, 0.25)
    rnd = p.random
    p.box((0, 1.0, 0), (1.62, 1.72, 1.62), AMBER, 0.2, 0, layer="glow")
    cuts_x = (-0.98, -0.1, 0.98)
    cuts_y = (0.02, 0.72, 1.4, 1.98)
    for row in range(3):
        shift = rnd.uniform(-0.3, 0.3)
        for col in range(2):
            for deep in range(2):
                x0, x1 = cuts_x[col] + (shift if col else 0), cuts_x[col + 1] + (shift if not col else 0)
                z0, z1 = (-0.98, 0.0) if deep == 0 else (0.0, 0.98)
                y0, y1 = cuts_y[row], cuts_y[row + 1]
                gap = 0.045
                corners = {}
                for a in (-1, 1):
                    for b in (-1, 1):
                        for c in (-1, 1):
                            q = Vector((x0 + gap if a < 0 else x1 - gap, y0 + gap if b < 0 else y1 - gap, z0 + gap if c < 0 else z1 - gap))
                            # Solo gli spigoli interni si spostano, così l'ingombro resta quello della cella.
                            if abs(q.x) < 0.8:
                                q.x += rnd.uniform(-0.1, 0.1)
                            if 0.2 < q.y < 1.8:
                                q.y += rnd.uniform(-0.05, 0.05)
                            corners[(a, b, c)] = q
                p.hexa(corners, p.pick(STONE + PALE[:1], 0.12), 0.1, 0.14)
    p.build(False)


@piece
def rock_chunk():
    """Scheggia del masso."""
    p = new("rock_chunk", 9, 0)
    p.box((0, 0, 0), (0.55, 0.42, 0.45), p.pick(STONE), 0.08, 0.16, rough=0.08)
    p.build(False)


@piece
def gate():
    """Grata 2 x 4 x 1: sbarre larghe con le punte in basso e un teschio al centro."""
    p = new("gate", 11, 0.1)
    for x in (-0.78, -0.26, 0.26, 0.78):
        p.box((x, 2.1, 0), (0.2, 3.5, 0.2), p.pick(IRON), 0.04)
        p.box((x, 0.2, 0), (0.24, 0.4, 0.24), p.pick(IRON), 0.03, taper=1.0)
        p.lathe([(0.02, 0.0), (0.15, 0.3), (0.15, 0.42)], p.pick(IRON), 4, (x, 0, 0))
    for y in (0.75, 1.6, 3.0, 3.75):
        p.box((0, y, 0), (1.96, 0.2, 0.3), p.pick(IRON), 0.05)
        for x in (-0.78, -0.26, 0.26, 0.78):
            p.box((x, y, 0.2), (0.16, 0.16, 0.1), p.pick(GOLD), 0.03)
    p.box((0, 3.9, 0), (1.98, 0.2, 0.98), p.pick(IRON), 0.05)
    with p.at(0, 2.3, 0.18, scale=(1, 1, 0.6)):
        p.skull(0.85, p.pick(BRONZE))
        crown(p, 0.36, 0.34, GOLD, 7)
    p.build(False)


@piece
def shrine():
    """Checkpoint: due mani di pietra reggono un braciere spento. Fuoco a y=2.25."""
    p = new("shrine", 13)
    p.box((0, 0.14, 0), (2.3, 0.28, 1.7), p.pick(STONE), 0.08, rough=0.02)
    p.box((0, 0.42, 0), (1.7, 0.3, 1.25), p.pick(PALE), 0.07)
    p.lathe([(0.62, 0.55), (0.4, 0.75), (0.34, 1.2), (0.5, 1.42)], p.pick(STONE), 8)
    for s in (-1, 1):
        for f in range(4):
            z = -0.36 + 0.24 * f
            p.tube([(s * 0.32, 1.25, z * 0.6), (s * 0.78, 1.45, z), (s * 0.98, 1.85, z), (s * 0.8, 2.18, z)], [0.13, 0.12, 0.1, 0.06], p.pick(PALE), 5)
    p.lathe([(0.2, 1.36), (0.6, 1.5), (0.82, 1.85), (0.86, 2.0), (0.7, 2.0), (0.5, 1.75), (0.05, 1.7)], p.pick(BRONZE), 10, caps=False)
    p.lathe([(0.68, 1.86), (0.4, 1.98), (0.02, 2.02)], p.pick(DARK), 8)
    with p.at(0, 0.98, 0.42):
        p.skull(0.5, p.pick(PALE))
        crown(p, 0.22, 0.2, GOLD, 7)
    p.build()


@piece
def gravestone():
    """Lapide con incisione da leggere."""
    p = new("gravestone", 15, 0.45)
    p.box((0, 0.13, 0), (1.7, 0.26, 0.9), p.pick(STONE), 0.07, rough=0.03)
    with p.at(0, 0.2, 0, rz=-4, rx=-3):
        side = [(-0.62, 0), (0.62, 0), (0.66, 1.35), (0.42, 1.75), (0, 1.95), (-0.42, 1.75), (-0.66, 1.35)]
        for z0, z1, k, tone in ((-0.16, 0.14, 1.0, PALE), (0.14, 0.17, 0.86, DARK)):
            p.loft([[Vector((x * k, 0.95 + (y - 0.95) * k, z)) for x, y in side] for z in (z0, z1)], p.pick(tone))
        with p.at(0, 1.42, 0.2, scale=(1, 1, 0.5)):
            p.skull(0.5, p.pick(PALE), light=True)
        for y, w in ((0.95, 0.8), (0.75, 0.62), (0.55, 0.74), (0.35, 0.4)):
            p.box((0, y, 0.18), (w, 0.07, 0.04), p.pick(PALE), 0.01)
    p.candle(0.7, 0.26, 0.25, 0.3, 0.08)
    p.candle(0.88, 0.0, 0.5, 0.2, 0.08)
    p.build()


@piece
def ember():
    """Favilla di sole: un cristallo di luce in un anello d'oro."""
    p = new("ember", 17, 0)
    p.lathe([(0.01, -0.34), (0.19, 0.0), (0.01, 0.4)], AMBER, 6, layer="glow")
    ring = [((0.36 * math.cos(t), 0.36 * math.sin(t)), (math.cos(t), math.sin(t))) for t in (math.tau * k / 12 for k in range(12))]
    p.sweep(ring, [(0.03, 0), (0, 0.04), (-0.03, 0), (0, -0.04)], p.pick(GOLD), 0, True)
    p.build(False)


@piece
def crumbling_slab():
    """Lastra crepata 4 x 0.6 x 2.6 che cede. Origine al centro della superficie."""
    p = new("crumbling_slab", 19, 0.2)
    rnd = p.random
    x = -1.98
    for wide in (1.1, 0.75, 1.2, 0.9):
        for z, deep in ((-0.65, 1.28), (0.65, 1.28)):
            tall = rnd.uniform(0.42, 0.62)
            p.box((x + wide / 2, -tall / 2, z), (wide - 0.05, tall, deep - 0.05), p.pick(STONE + PALE, 0.1), 0.06, rough=0.02)
        x += wide
    for s in (-1, 1):
        p.box((s * 1.2, -0.2, 0), (0.16, 0.5, 2.7), p.pick(ROOTS), 0.04)
    p.build(False)


@piece
def lift():
    """Piattaforma appesa a catene, 4 x 0.7 x 2.6. Origine al centro della superficie; le catene salgono per 12."""
    p = new("lift", 21, 0.1)
    p.box((0, -0.32, 0), (3.96, 0.5, 2.5), p.pick(WOOD), 0.05)
    for k in range(5):
        p.box((-1.6 + 0.8 * k, -0.08, 0), (0.74, 0.16, 2.6), p.pick(WOOD), 0.03, rough=0.01)
    for s in (-1, 1):
        p.box((s * 1.93, -0.25, 0), (0.16, 0.62, 2.66), p.pick(IRON), 0.04)
        with p.at(s * 0.9, -0.34, 1.28):
            p.skull(0.42, p.pick(BRONZE), light=True)
        chain(p, s * 1.85, -1.2, 0.0, 12.0, 0.19)
    p.box((0, -0.34, 1.26), (3.9, 0.2, 0.1), p.pick(IRON), 0.03)
    p.build(False)


@piece
def king_crown():
    """Corona del Re, da appoggiare sulla testa (raggio 0.45)."""
    p = new("king_crown", 23, 0)
    crown(p, 0.47, 0, GOLD, 10)
    for k in range(5):
        t = math.tau * k / 5 + 0.3
        p.lathe([(0.02, -0.07), (0.07, 0), (0.02, 0.07)], hexes("8a2a3c")[0], 5, (math.cos(t) * 0.52, 0.12, math.sin(t) * 0.52))
    p.build(False)


@piece
def soul_orb():
    """Globo di brace del mago."""
    p = new("soul_orb", 25, 0)
    p.lathe([(0.01, -0.26), (0.2, -0.16), (0.27, 0), (0.2, 0.16), (0.01, 0.26)], hexes("ff7a2a")[0], 7, layer="glow")
    p.build(False)


@piece
def shards():
    """Cresta dell'onda d'urto: lastre di pavimento sollevate, con la luce sotto. Alta 1.1."""
    p = new("shards", 27, 0)
    for k, (x, z, h, lean) in enumerate(((-0.42, 0.25, 0.7, -14), (0.0, -0.1, 1.1, 8), (0.45, 0.3, 0.8, 22), (0.2, 0.65, 0.5, 12), (-0.2, 0.7, 0.55, -8))):
        with p.at(x, h * 0.4, z, rz=-lean, ry=20 * k):
            p.box((0, 0, 0), (0.46, h, 0.32), p.pick(STONE + PALE), 0.05, 0.12, taper=0.35, rough=0.04)
    p.lathe([(0.75, 0.0), (0.4, 0.14), (0.02, 0.2)], AMBER, 7, layer="glow")
    p.build(False)


@piece
def fallen_block():
    """Concio che si stacca dalla volta, largo 1.3. Origine al centro."""
    p = new("fallen_block", 29, 0)
    p.box((0, 0, 0), (1.3, 1.0, 1.1), p.pick(STONE), 0.1, 0.14, rough=0.08)
    p.box((0.1, 0.62, 0), (0.7, 0.4, 0.6), p.pick(DARK), 0.08, 0.14, rough=0.08)
    p.build(False)


# ---------------------------------------------------------------- resti di giganti e rovine

@piece
def giant_ribs():
    """Gabbia toracica di un titano: costole alte 9, lunga 18. Sta dietro il sentiero."""
    p = new("giant_ribs", 31, 0.4)
    for k in range(6):
        x = -8 + 3.1 * k
        size = (9.2 - 0.028 * (x + 2.9) ** 2) / 9.2
        for s in (-1, 1):
            if (k, s) in ((4, 1), (1, 1)):
                # Spezzata.
                p.tube([(x, -0.6, s * 2.6), (x + 0.2, 1.4, s * 3.3), (x + 0.35, 3.0, s * 3.5)], [0.42, 0.36, 0.28], p.pick(OLD_BONE), 7)
                continue
            path = []
            for i in range(10):
                t = i / 9
                a = -0.25 + t * 1.95
                path.append((x + 0.9 * t * t, 9.2 * size * math.sin(max(a, -0.3) * 0.92), s * 3.6 * size * math.cos(a * 0.92) + 0.1))
            p.tube(path, [0.46 - 0.2 * (i / 9) for i in range(10)], p.pick(OLD_BONE), 7)
    for k in range(15):
        x = -9.2 + 1.35 * k
        with p.at(x, 9.0 - 0.028 * (x + 2.0) ** 2, 0.1, rz=-3.2 * (x + 2.0)):
            p.box((0, 0, 0), (1.22, 0.95, 1.1), p.pick(OLD_BONE), 0.2, rough=0.05)
            p.box((-0.1, 0.8, 0), (0.45, 1.1, 0.3), p.pick(OLD_BONE), 0.08, taper=0.5)
    p.build()


@piece
def skull_gate():
    """Teschio di gigante mezzo sepolto: la bocca spalancata è l'ingresso del dungeon. Alto 8."""
    p = new("skull_gate", 33, 0.4)
    with p.at(0, 4.7, 0, rx=-6):
        p.skull(7.4, p.pick(OLD_BONE), jaw=False)
    # Denti che incorniciano il passaggio, buio dentro.
    p.box((0, 1.4, -0.4), (2.9, 3.4, 1.2), hexes("0c0916")[0], 0.1, 0)
    for k in range(6):
        x = -1.55 + 0.62 * k
        p.box((x, 2.75 - 0.14 * abs(k - 2.5), 1.75), (0.5, 0.85, 0.42), p.pick(BONE), 0.1, taper=1.25)
        if k in (0, 1, 4, 5):
            p.box((x * 1.15, 0.35, 1.75), (0.52, 0.8, 0.45), p.pick(BONE), 0.1, taper=0.75)
    for s in (-1, 1):
        p.tube([(s * 2.7, 3.4, 0.2), (s * 2.6, 1.6, 0.9), (s * 2.1, 0.1, 1.5)], [0.5, 0.55, 0.4], p.pick(OLD_BONE), 7)
        path = wander(p, (s * 3.2, 7.5, -0.4), (s * 2.9, -0.3, 1.1), 9, 0.4)
        p.tube(path, [0.16 + 0.02 * i for i in range(9)], p.pick(ROOTS), 6)
    crown(p, 0.01, 0, GOLD, 3)
    rubble(p, 34, 4.4, 2.2, 0.5, 0.3)
    p.build()


@piece
def stalactites():
    """Stalattiti e radici per il soffitto della grotta. Origine in alto; larghe 6, scendono di 2.6."""
    p = new("stalactites", 35, 0.2)
    rnd = p.random
    for _ in range(17):
        x, z, h = rnd.uniform(-3, 3), rnd.uniform(-1.4, 1.0), rnd.uniform(0.6, 2.6)
        r = 0.13 + h * 0.13
        p.lathe([(r * 1.3, 0.2), (r, -0.1), (r * 0.55, -h * 0.5), (0.02, -h)], [p.pick(STONE + ROOTS), p.pick(STONE), p.pick(PALE)] + [p.pick(PALE)], 6, (x, 0, z), rnd.random())
    p.build(False)


@piece
def mushrooms():
    """Funghi che fanno luce ambrata nella grotta."""
    p = new("mushrooms", 37, 0.3)
    rnd = p.random
    for _ in range(9):
        x, z, h = rnd.uniform(-1.2, 1.2), rnd.uniform(-0.6, 0.5), rnd.uniform(0.25, 1.25)
        lean = rnd.uniform(-0.15, 0.15)
        p.tube([(x, 0, z), (x + lean * 0.5, h * 0.6, z), (x + lean, h, z)], [0.09 + h * 0.05, 0.06 + h * 0.03, 0.07], p.pick(BONE), 6)
        r = 0.16 + h * 0.26
        p.lathe([(r * 0.95, 0.0), (r, 0.05), (r * 0.65, r * 0.55), (0.03, r * 0.78)], p.pick(hexes("a86a4a 8f5648 b87a4e")), 8, (x + lean, h, z))
        p.lathe([(r * 0.86, -0.02), (0.1, 0.02)], hexes("ffb45a")[0], 8, (x + lean, h, z), layer="glow")
    p.build()


@piece
def graves():
    """Campo di spade: tumuli di cavalieri con l'arma piantata e l'elmo. Largo 7."""
    p = new("graves", 39, 0.45)
    rnd = p.random
    for k, (x, z) in enumerate(((-2.8, 0.2), (-0.9, -0.9), (0.8, 0.3), (2.7, -0.5))):
        p.lathe([(0.85, -0.05), (0.8, 0.12), (0.5, 0.3), (0.05, 0.38)], p.pick(ROOTS), 9, (x, 0, z), squash=0.7)
        with p.at(x, 0.12, z, rz=rnd.uniform(-13, 13), rx=rnd.uniform(-6, 6)):
            sword(p, 2.1, 0.2, p.pick(PALE), BRONZE if k % 2 else IRON)
        if k % 2 == 0:
            with p.at(x + 0.62, 0.3, z + 0.45, ry=rnd.uniform(-50, 50), rz=rnd.uniform(-20, 20)):
                p.lathe([(0.34, -0.25), (0.36, 0.05), (0.26, 0.28), (0.03, 0.38)], p.pick(IRON), 8)
                p.box((0, 0.02, 0.33), (0.5, 0.07, 0.08), p.pick(DARK), 0.01)
    p.build()


@piece
def battlefield():
    """Resti di una battaglia: lance spezzate, scudi, frecce, un elmo. Largo 6."""
    p = new("battlefield", 41, 0.35)
    rnd = p.random
    for _ in range(5):
        x, z = rnd.uniform(-2.8, 2.8), rnd.uniform(-1, 0.6)
        with p.at(x, 0, z, rz=rnd.uniform(-28, 28), rx=rnd.uniform(-15, 15)):
            h = rnd.uniform(1.6, 3.2)
            p.tube([(0, -0.2, 0), (0, h, 0)], 0.055, p.pick(WOOD), 5)
            if h > 2.2:
                p.lathe([(0.1, h), (0.16, h + 0.12), (0.01, h + 0.6)], p.pick(IRON), 4)
    for x, z, ry in ((-1.9, 0.5, 20), (0.7, 0.3, -30), (2.3, -0.3, 10)):
        with p.at(x, 0.45, z, rx=-58 + rnd.uniform(-10, 10), ry=ry, rz=rnd.uniform(-40, 40)):
            p.lathe([(0.75, -0.06), (0.8, 0), (0.6, 0.12), (0.18, 0.18), (0.16, 0.3), (0.03, 0.34)], [p.pick(IRON), p.pick(WOOD), p.pick(WOOD), p.pick(IRON), p.pick(IRON), p.pick(IRON)], 10)
    for _ in range(9):
        x, z = rnd.uniform(-3, 3), rnd.uniform(-0.9, 0.9)
        with p.at(x, 0, z, rz=rnd.uniform(-30, 30), rx=rnd.uniform(-30, 10)):
            p.tube([(0, -0.1, 0), (0, 0.85, 0)], 0.03, p.pick(WOOD), 4)
            p.box((0, 0.78, 0), (0.16, 0.22, 0.02), p.pick(PALE), 0.005)
    with p.at(-0.6, 0.24, 0.8, ry=40):
        p.skull(0.5, light=True)
    p.build()


@piece
def war_banner():
    """Asta con stendardo strappato, alta 6.5."""
    p = new("war_banner", 43, 0)
    p.tube([(0, -0.4, 0), (0.05, 3, 0), (0, 6.4, 0)], [0.11, 0.09, 0.07], p.pick(WOOD), 6)
    p.lathe([(0.1, 6.3), (0.18, 6.5), (0.02, 7.0)], p.pick(GOLD), 5)
    p.tube([(-0.15, 6.05, 0), (2.0, 5.95, 0)], 0.05, p.pick(WOOD), 5)
    columns, rows = 8, 9
    ends = [rows * p.random.uniform(0.45, 1.0) for _ in range(columns + 1)]

    def spot(i, j):
        v = min(j, ends[i])
        return Vector((0.1 + 1.8 * i / columns, 5.95 - v * 0.42, 0.18 * math.sin(i * 0.9 + v * 0.55) * v / rows))
    for j in range(rows):
        for i in range(columns):
            if j >= max(ends[i], ends[i + 1]):
                continue
            tone = mix(p.pick(CLOTH), MORTAR, 0.3 * j / rows)
            quad = [spot(i, j + 1), spot(i + 1, j + 1), spot(i + 1, j), spot(i, j)]
            for tri in ((0, 1, 2), (0, 2, 3)):
                q = [quad[k] for k in tri]
                if (q[1] - q[0]).cross(q[2] - q[0]).length > 1e-5:
                    p.add(q, tone)
                    p.add([v - Vector((0, 0, 0.03)) for v in q[::-1]], mix(tone, MORTAR, 0.25))
    p.build()


@piece
def camp():
    """Il bivacco dell'eroe: fuoco basso, ceppo, giaciglio e zaino. Fuoco a (0, 0.35)."""
    p = new("camp", 45, 0.2)
    for k in range(9):
        t = math.tau * k / 9
        p.box((math.cos(t) * 0.75, 0.12, math.sin(t) * 0.55), (0.34, 0.28, 0.3), p.pick(STONE, 0.12), 0.07, rough=0.05)
    for k in range(4):
        with p.at(0, 0.22, 0, ry=45 * k + 10):
            p.tube([(-0.55, -0.12, 0), (0.55, 0.16, 0)], [0.1, 0.08], p.pick(WOOD), 6)
    p.lathe([(0.35, 0.05), (0.2, 0.16), (0.02, 0.2)], AMBER, 7, layer="glow")
    p.tube([(-2.6, 0.3, -0.5), (-1.5, 0.28, -0.7)], [0.32, 0.3], p.pick(WOOD), 8)
    p.box((2.3, 0.08, -0.4), (2.2, 0.16, 1.0), p.pick(hexes("6e5a78 5e4c6c")), 0.05)
    p.box((3.1, 0.22, -0.4), (0.5, 0.24, 0.8), p.pick(hexes("8a7690")), 0.08)
    p.build()


def _merlons(p, x0, x1, y, z, deep, gone=()):
    x, k = x0, 0
    while x < x1 - 0.5:
        if k not in gone:
            h = 1.15 if k % 3 else 0.8
            p.box((x + 0.55, y + h / 2, z), (1.1, h, deep), p.pick(STONE), 0.09, rough=0.03)
            p.box((x + 0.55, y + h + 0.06, z), (1.2, 0.16, deep + 0.12), p.pick(PALE), 0.04)
        x += 1.85
        k += 1


@piece
def rampart():
    """Tratto di mura con merli e una breccia. Largo 14, alto 9."""
    p = new("rampart", 51, 0.4)

    def breach(low, high):
        y = (low + high) / 2
        if y < 4.2:
            return None
        half = (y - 4.0) * 0.62 + 0.4 * math.sin(y * 3.1)
        return (2.6 - half, 2.9 + half * 1.1)
    p.masonry(-7, 7, 0, 7.6, 0.8, 0.5, [breach, opening(-4.4, 3.0, 4.6, 0.8, 0.7)], both=False, back=-0.9, course=(0.6, 1.05))
    p.arch_stones(-4.4, 4.6, 0.8, 0.7, 0.3, 0.6, 0.7, PALE, 3)
    for x0, x1 in ((-7, 0.2), (5.2, 7)):
        x = x0
        while x < x1 - 0.1:
            w = min(p.random.uniform(1.2, 2.2), x1 - x)
            p.box((x + w / 2, 7.75, 0), (w - 0.05, 0.36, 2.1), p.pick(PALE), 0.07)
            p.box((x + w / 2, 7.4, 0.9), (0.35, 0.4, 0.4), p.pick(STONE), 0.05)
            x += w
    _merlons(p, -7, 0.2, 7.9, 0.75, 0.5, (2,))
    with p.at(2.6, 0, 1.6):
        rubble(p, 40, 2.8, 1.5, 0.6, 1.1)
    p.build()


@piece
def tower():
    """Torre rotonda spezzata in cima, con finestra accesa. Alta 17, larga 6."""
    p = new("tower", 53, 0.3)
    rnd = p.random
    y, course = 0.0, 0
    sides = 14
    while y < 15.6:
        tall = rnd.uniform(0.7, 1.05)
        r = 2.6 + 0.5 * max(0, 1 - y / 3) ** 2
        for i in range(sides):
            a0, a1 = math.tau * (i + 0.5 * (course % 2)) / sides, math.tau * (i + 1 + 0.5 * (course % 2)) / sides
            mid = (a0 + a1) / 2
            if math.sin(mid) < -0.55:
                continue
            edge = 13.0 + 2.2 * math.cos(mid - 2.6)
            if y > edge or (3.4 < y % 7 < 5.4 and abs(mid - 1.4) < 0.2 and y > 3):
                continue
            corners = {}
            for a, t in ((-1, a0 + 0.012), (1, a1 - 0.012)):
                for b in (-1, 1):
                    for c in (-1, 1):
                        rr = r + (0 if c > 0 else -0.55) + (rnd.uniform(-0.05, 0.06) if c > 0 else 0)
                        corners[(a, b, c)] = Vector((math.cos(t) * rr, y + 0.025 if b < 0 else y + tall - 0.025, math.sin(t) * rr))
            p.hexa(corners, p.pick(STONE, 0.09), 0.08)
        y += tall
        course += 1
    p.lathe([(2.05, 0), (2.05, 13)], MORTAR, 12)
    for y in (4.4, 11.4):
        with p.at(math.cos(1.4) * 2.35, y, math.sin(1.4) * 2.35, ry=90 - math.degrees(1.4)):
            p.box((0, 0, -0.1), (0.9, 1.7, 0.1), AMBER, 0.02, layer="glow")
    p.lathe([(2.75, 9.0), (3.0, 9.15), (3.0, 9.4), (2.75, 9.5)], p.pick(PALE), 14)
    p.build()


@piece
def castle_portal():
    """Il portone del regno, oltre il cancello del Passo: due re di guardia e l'arco. Alto 12, largo 13."""
    p = new("castle_portal", 55, 0.3)
    p.masonry(-6.5, 6.5, 0, 10.6, 0.7, 0.5, [opening(0, 0, 4.6, 4.6, 3.6)], both=False, back=-1.2, course=(0.65, 1.1))
    p.arch_stones(0, 4.6, 4.6, 3.6, 0.8, 0.2, 1.7, PALE, 8)
    for s in (-1, 1):
        y = 0.0
        while y < 4.55:
            t = min(p.random.uniform(0.7, 1.1), 4.6 - y)
            p.box((s * 2.7, y + t / 2, 0.2), (0.8, t - 0.05, 1.6), p.pick(PALE, 0.08), 0.08)
            y += t
        for low, high, w in ((0, 5.5, 1.5), (5.5, 9.0, 1.15)):
            p.box((s * 5.3, (low + high) / 2, 1.1), (w, high - low - 0.05, 0.9), p.pick(STONE), 0.1, rough=0.02)
            p.box((s * 5.3, high, 1.1), (w + 0.25, 0.25, 1.1), p.pick(PALE), 0.05)
        with p.at(s * 5.3, 9.8, 1.1, ry=-s * 18):
            p.skull(1.5, p.pick(PALE))
            crown(p, 0.68, 0.45, GOLD, 8)
    with p.at(0, 9.0, 0.9):
        p.skull(1.5, p.pick(PALE))
        crown(p, 0.68, 0.45, GOLD, 8)
    p.box((0, 10.75, 0), (13.4, 0.4, 2.3), p.pick(PALE), 0.08)
    _merlons(p, -6.5, 6.5, 10.95, 0.75, 0.5, (3,))
    p.build()


@piece
def wall_collapsed():
    """Parete della sala del trono sfondata: da qui il colosso guarda dentro. Larga 26, alta 13; il varco comincia a y=3.6."""
    p = new("wall_collapsed", 57, 0.3)

    def breach(low, high):
        y = (low + high) / 2
        if y < 3.5:
            return None
        grow = min((y - 3.5) * 1.15, 3.0)
        return (-4.6 - grow + 0.7 * math.sin(y * 2.3), 4.4 + grow + 0.6 * math.sin(y * 3.1 + 1))
    p.masonry(-13, 13, 0, 13.2, 0.5, 0.45, [breach], both=False, back=-0.7)
    for s, x in ((-1, -10.6), (1, 10.6)):
        p.arch_stones(x, 8.2, 2.2, 2.0, 0.42, 0.45, 0.7, PALE, 5)
        for k in range(5):
            for e in (-1, 1):
                p.box((x + e * 1.3, 4.45 + 0.8 * k, 0.45), (0.42, 0.75, 0.65), p.pick(PALE, 0.08), 0.06)
        p.box((x, 3.95, 0.5), (3.3, 0.3, 0.9), p.pick(PALE), 0.07)
        p.box((x, 6.8, 0.42), (2.1, 5.6, 0.1), p.pick(DARK), 0.02)
        with p.at(x, 6.6, 0.55):
            p.skull(1.5, p.pick(PALE))
    with p.at(0, 0, 1.6):
        rubble(p, 80, 7.5, 1.7, 0.62, 1.2)
    p.build()


@piece
def throne():
    """Il trono dei re giganti, vuoto. Alto 9.5, largo 5.5."""
    p = new("throne", 59, 0.12)
    for k in range(3):
        p.box((0, 0.2 + 0.4 * k, 0.6 - 0.35 * k), (6.6 - 0.8 * k, 0.42, 5.0 - 0.75 * k), p.pick(STONE if k % 2 else PALE), 0.09, rough=0.02)
    p.box((0, 2.0, 0.3), (3.0, 1.6, 2.2), p.pick(STONE), 0.1)
    p.box((0, 2.86, 0.4), (2.6, 0.22, 2.1), p.pick(CLOTH), 0.08)
    for s in (-1, 1):
        p.box((s * 1.75, 2.4, 0.3), (0.62, 2.6, 2.3), p.pick(STONE), 0.1)
        with p.at(s * 1.75, 3.95, 1.35):
            p.skull(0.95, p.pick(PALE))
        p.box((s * 1.75, 3.75, 0.2), (0.78, 0.26, 2.3), p.pick(GOLD), 0.07)
        p.box((s * 1.7, 5.2, -0.85), (0.6, 5.8, 0.7), p.pick(STONE), 0.1)
        p.lathe([(0.42, 8.0), (0.5, 8.2), (0.3, 8.5), (0.02, 9.9)], [p.pick(GOLD), p.pick(PALE), p.pick(PALE), p.pick(PALE)], 6, (s * 1.7, 0, -0.85))
        for k in range(4):
            with p.at(s * 1.85, 4.2 + 0.9 * k, -0.9, rz=-s * (58 - 11 * k)):
                p.box((0, 1.1, 0), (0.34, 2.5 - 0.15 * k, 0.2), p.pick(IRON), 0.04, taper=0.1)
    p.box((0, 5.3, -0.95), (2.9, 5.0, 0.4), p.pick(DARK), 0.06)
    p.arch_stones(0, 7.4, 2.4, 1.9, 0.5, -0.8, 0.8, PALE, 5)
    # Il sole del Re sulla spalliera, sopra la sua testa.
    with p.at(0, 8.5, -0.3, rz=45):
        p.box((0, 0, 0), (1.1, 1.1, 0.4), p.pick(GOLD), 0.1)
    for k in range(8):
        with p.at(0, 8.5, -0.35, rz=45 * k):
            p.box((0, 1.15, 0), (0.24, 0.95, 0.16), p.pick(GOLD), 0.04, taper=0.2)
    for k in range(5):
        p.box((-0.96 + 0.48 * k, 4.4, -0.68), (0.34, 2.1, 0.12), p.pick(CLOTH), 0.04)
    p.build()


@piece
def catacomb_wall():
    """Parete di catacombe: nicchie strette alte con morti in piedi e file di teschi. Larga 11, alta 9.5."""
    p = new("catacomb_wall", 61, 0.3)
    rnd = p.random
    holes = [opening(x, 0.6, 3.0, 1.7, 1.1) for x in (-3.9, 0, 3.9)]

    def shelf(low, high):
        return (-4.9, 4.9) if low >= 5.35 and high <= 6.35 else None
    levels = [0, 5.3, 5.9, 6.4, 9.5]
    p.masonry(-5.5, 5.5, 0, 5.3, 0.4, 0.45, holes, back=-0.5)
    p.masonry(-5.5, 5.5, 6.5, 9.5, 0.4, 0.45, back=-0.5)
    p.box((0, 3.2, -1.25), (11, 6.5, 0.3), MORTAR, 0.01, 0)
    p.box((0, 5.25, 0.1), (11, 0.24, 1.3), p.pick(PALE), 0.06)
    p.box((0, 6.5, 0.05), (11, 0.24, 1.2), p.pick(PALE), 0.06)
    for x in (-5.25, 5.25):
        p.box((x, 5.9, -0.1), (0.5, 1.1, 0.9), p.pick(STONE), 0.08)
    x = -4.7
    while x < 4.8:
        if rnd.random() > 0.08:
            with p.at(x, 5.72, 0.1, ry=rnd.uniform(-25, 25), rz=rnd.uniform(-8, 8)):
                p.skull(rnd.uniform(0.62, 0.72), light=True)
        x += 0.62
    for k, x in enumerate((-3.9, 0, 3.9)):
        p.arch_stones(x, 3.0, 1.7, 1.1, 0.34, 0.3, 0.6, PALE, 4)
        p.box((x, 0.5, 0.2), (2.3, 0.24, 1.0), p.pick(PALE), 0.05)
        with p.at(x, 0.62, -0.45, rz=rnd.uniform(-5, 5)):
            tone = p.pick(hexes("8f8577 7d7470 9a8d78"))
            if k == 1:
                for i in range(12):
                    p.candle(-0.6 + 0.4 * (i % 4), 0, 0.5 - 0.3 * (i // 4), rnd.uniform(0.3, 1.2), 0.09, i % 3 > 0)
            else:
                p.lathe([(0.3, 0), (0.36, 0.6), (0.5, 1.6), (0.46, 2.0), (0.2, 2.25)], [mix(tone, MORTAR, rnd.uniform(0, 0.25)) for _ in range(5)], 9, squash=0.6)
                with p.at(0, 2.5, 0.05, rx=14, rz=rnd.uniform(-14, 14)):
                    p.skull(0.62)
                for y in (0.7, 1.2, 1.7):
                    p.box((0, y, 0.02), (0.9, 0.08, 0.56), p.pick(ROOTS), 0.03, rough=0.02)
    p.build()


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

for name in names or PIECES:
    PIECES[name]()
