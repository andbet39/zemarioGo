"""Il corpo del Divoratore di Soli: ossa enormi, corna, una corona di ferro e un sole chiuso fra le costole.

Usato da make_arena_boss.py. Misure vere, in metri: è alto più del doppio dell'eroe. Ogni pezzo segue un osso solo.
"""
import math
import random

import bpy
from mathutils import Matrix, Quaternion, Vector

from sculpt_kit import On, Shape, V, ball, cone, loft, mix, occlusion, rings, slab, smooth, srgb, torus

BONE = srgb("b8a184")
BONE_LIGHT = srgb("eadbb6")
BONE_DARK = srgb("54384a")
SOOT = srgb("1b1122")
IRON = srgb("37344b")
IRON_LIGHT = srgb("8b8aa8")
IRON_DARK = srgb("191724")
RUST = srgb("7d3a2a")
GOLD = srgb("d9952f")
GOLD_DARK = srgb("7a4420")
CLOTH = srgb("7c1428")
CLOTH_DARK = srgb("2b0a1e")
LEATHER = srgb("4a2a2c")
EMBER = srgb("ff7a1c")
HOT = srgb("ffd27a")

HIPS = V(0, 0.10, 2.05)
SPINE = V(0, 0.18, 2.35)
CHEST = V(0, 0.16, 2.85)
HEAD = V(0, -0.42, 3.98)
JAW = V(0, -0.62, 3.98)
SHOULDER = V(1.32, 0.02, 3.66)
ELBOW = V(1.86, 0.20, 2.42)
WRIST = V(2.00, -0.28, 1.20)
HAND = V(2.03, -0.36, 0.98)
SLOT = V(2.06, -0.46, 0.76)
HIP = V(0.52, 0.06, 1.95)
KNEE = V(0.66, -0.14, 1.12)
ANKLE = V(0.72, 0.12, 0.30)
TOE = V(0.74, -0.32, 0.12)
SUN = V(0, -0.06, 3.12)


def skeleton():
    """Uno scheletro tutto suo, con mascella, spallacci, mantello e pendaglio."""
    data = bpy.data.armatures.new("Divoratore")
    rig = bpy.data.objects.new("Divoratore", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name, head, tail, parent=None):
        b = data.edit_bones.new(name)
        b.head, b.tail = head, tail
        if parent:
            b.parent = data.edit_bones[parent]

    bone("root", V(0, 0, 0), V(0, 0, 0.5))
    bone("hips", HIPS, HIPS + V(0, 0, 0.3), "root")
    bone("spine", SPINE, CHEST, "hips")
    bone("chest", CHEST, CHEST + V(0, 0, 0.9), "spine")
    bone("head", HEAD, HEAD + V(0, 0, 0.9), "chest")
    bone("jaw", JAW, JAW + V(0, -0.7, -0.15), "head")
    for s, k in (("l", 1), ("r", -1)):
        m = lambda p: V(p.x * k, p.y, p.z)
        bone(f"pad.{s}", m(SHOULDER), m(SHOULDER) + V(k * 0.5, 0, 0.2), "chest")
        bone(f"upperarm.{s}", m(SHOULDER), m(ELBOW), "chest")
        bone(f"lowerarm.{s}", m(ELBOW), m(WRIST), f"upperarm.{s}")
        bone(f"wrist.{s}", m(WRIST), m(HAND), f"lowerarm.{s}")
        bone(f"hand.{s}", m(HAND), m(HAND) + (m(HAND) - m(WRIST)), f"wrist.{s}")
        bone(f"handslot.{s}", m(SLOT), m(SLOT) + V(0, -0.3, 0), f"hand.{s}")
        bone(f"upperleg.{s}", m(HIP), m(KNEE), "hips")
        bone(f"lowerleg.{s}", m(KNEE), m(ANKLE), f"upperleg.{s}")
        bone(f"foot.{s}", m(ANKLE), m(TOE), f"lowerleg.{s}")
    for i in range(4):
        bone(f"cape{i + 1}", V(0, 0.78 + 0.05 * i, 3.70 - 0.78 * i), V(0, 0.83 + 0.05 * i, 3.70 - 0.78 * (i + 1)), "chest" if i == 0 else f"cape{i}")
    for i in range(2):
        bone(f"loin{i + 1}", V(0, -0.42, 1.82 - 0.55 * i), V(0, -0.44, 1.82 - 0.55 * (i + 1)), "hips" if i == 0 else f"loin{i}")
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


# ---------------------------------------------------------------- aiuti

def glow(shape, amount=1.0):
    shape.heat = amount
    return shape


def shaft(a, b, r, bone, knob=1.55, color=BONE, sides=9, bend=(0, 0, 0)):
    """Un osso lungo: sottile in mezzo, con le teste gonfie."""
    a, b = Vector(a), Vector(b)
    way = (b - a).normalized()
    ref = (0, 1, 0) if abs(way.y) < 0.9 else (1, 0, 0)
    mid = (a + b) / 2 + Vector(bend)
    path = [a, a.lerp(mid, 0.28), a.lerp(mid, 0.6), mid, mid.lerp(b, 0.4), mid.lerp(b, 0.72), b]
    return loft(path, [r * knob, r * 1.12, r * 0.92, r * 0.84, r * 0.92, r * 1.12, r * knob], color, bone, sides, ref,
                colors=[mix(color, BONE_LIGHT, 0.5), color, mix(color, BONE_DARK, 0.25), mix(color, BONE_DARK, 0.4), mix(color, BONE_DARK, 0.25), color, mix(color, BONE_LIGHT, 0.5)])


def horn(points, r, bone, colors=(BONE_DARK, BONE, BONE_LIGHT), sides=9, rough=0.07):
    """Un corno con gli anelli: punti di passaggio di una curva morbida."""
    pts = [Vector(p) for p in points]
    path, thick, tint = [], [], []
    n = 20
    for i in range(n + 1):
        t = i / n * (len(pts) - 1)
        k = min(int(t), len(pts) - 2)
        u = t - k
        p0, p1, p2, p3 = pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, len(pts) - 1)]
        path.append(0.5 * ((2 * p1) + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u ** 3))
        q = i / n
        w = r * ((1 - q) ** 0.75 + 0.03) * (1 + (rough if i % 2 else -rough) * (1 - q))
        thick.append((w, w))
        c = mix(colors[0], colors[1], smooth(q * 1.8)) if q < 0.55 else mix(colors[1], colors[2], smooth((q - 0.55) * 2.2))
        tint.append(mix(c, SOOT, 0.0 if i % 2 else 0.28 * (1 - q)))
    return loft(path, thick, colors[1], bone, sides, (0.13, 0.2, 1), dome=False, colors=tint)


def spike(at, way, long, r, bone, color=IRON_LIGHT):
    at, way = Vector(at), Vector(way).normalized()
    s = cone(at - way * r * 0.5, at + way * long, r, color, bone, 7)
    n = len(s.v)
    for i in range(n):
        k = smooth((s.v[i] - at).dot(way) / long)
        s.c[i] = mix(mix(IRON_DARK, color, 0.45), mix(color, (1, 1, 1), 0.3), k)
    return s


def both(shapes):
    return shapes + [mirror(s) for s in shapes]


def mirror(s):
    m = s.mirror()
    m.heat = getattr(s, "heat", 0.0)
    return m


# ---------------------------------------------------------------- pezzi

def skull():
    c = V(0, -0.86, 4.50)
    h = "head"
    cranium = ball(c, (0.72, 0.80, 0.62), BONE, h, 14, 0.12)
    # Fronte che sporge, tempie strette, zigomi, muso corto.
    cranium.brush((0.34, -1.52, 4.62), (0.42, 0.34, 0.20), (0.02, -0.17, 0.05))
    cranium.brush((0.72, -0.95, 4.42), (0.30, 0.5, 0.34), (-0.13, 0, 0))
    cranium.brush((0.44, -1.40, 4.16), (0.26, 0.34, 0.20), (0.12, -0.12, 0.02))
    cranium.brush((0, -1.60, 4.12), (0.40, 0.36, 0.30), (0, -0.26, -0.10), False)
    cranium.brush((0, -0.2, 4.85), (0.6, 0.6, 0.5), (0, 0.10, 0.10), False)
    # Orbite e naso scavati.
    cranium.brush((0.30, -1.62, 4.40), (0.25, 0.42, 0.21), (0, 0.34, 0))
    cranium.brush((0, -1.80, 4.24), (0.13, 0.34, 0.16), (0, 0.22, 0.02), False)
    cranium.grad(3.95, 4.7, BONE_DARK, 0.55)
    cranium.paint((0.30, -1.42, 4.40), (0.27, 0.34, 0.22), SOOT, 1.0, hard=2.6)
    cranium.paint((0, -1.72, 4.24), (0.12, 0.26, 0.15), SOOT, 1.0, False, hard=2.4)
    cranium.paint((0.32, -1.62, 4.68), (0.34, 0.3, 0.12), BONE_LIGHT, 0.9)
    cranium.paint((0.52, -1.42, 4.18), (0.16, 0.24, 0.12), BONE_LIGHT, 0.8)
    out = [cranium]
    # Crepe accese che partono dalla corona.
    on = On(cranium)
    rnd = random.Random(5)
    for x0, side in ((-0.18, -1), (0.36, 1)):
        x, z, pts = x0, 4.98, []
        for i in range(6):
            pts.append(on.front(x, z, 0.004))
            x += side * rnd.uniform(-0.06, 0.09)
            z -= 0.075
        out.append(glow(loft(pts, [(0.022, 0.012)] * 5 + [(0.004, 0.004)], EMBER, h, 5, (0, 1, 0)), 0.9))
    for s in (1, -1):
        # Le braci negli occhi: in alto tagliate dalla fronte, così è cattivo anche fermo.
        eye = ball((s * 0.30, -1.40, 4.39), (0.135, 0.08, 0.115), HOT, h, 5, 0.0)
        eye.clip((s * 0.30, -1.40, 4.43), (s * 0.55, 0, -1))
        out.append(glow(eye, 1.0))
        out.append(loft([(s * 0.08, -1.66, 4.50), (s * 0.30, -1.74, 4.585), (s * 0.56, -1.56, 4.74)], [(0.07, 0.06), (0.10, 0.085), (0.05, 0.05)],
                        BONE_LIGHT, h, 8, (0, 0, 1), colors=[BONE, BONE_LIGHT, BONE]))
    # Denti di sopra: due zanne e i piccoli.
    for i, (x, long, r) in enumerate(((0.07, 0.17, 0.052), (0.19, 0.20, 0.056), (0.33, 0.42, 0.080), (0.45, 0.18, 0.055), (0.53, 0.15, 0.05))):
        y = -1.72 + 1.05 * x * x
        for s in (1, -1):
            out.append(cone((s * x, y, 4.06), (s * (x + 0.015), y - 0.05, 4.02 - long), r, BONE_LIGHT, h, 7, (0, -0.02, 0)))
    # La gola: scura, con la brace in fondo.
    throat = ball((0, -1.02, 3.98), (0.44, 0.50, 0.20), SOOT, h, 6, 0.1)
    out.append(throat)
    out.append(glow(ball((0, -1.12, 3.90), (0.27, 0.34, 0.16), EMBER, h, 5, 0.0), 0.75))
    # Corna: fuori, su e in avanti.
    for s in (1, -1):
        out.append(horn([(s * 0.50, -0.72, 4.72), (s * 1.02, -0.52, 4.88), (s * 1.52, -0.66, 5.26), (s * 1.62, -1.10, 5.82), (s * 1.26, -1.52, 6.28)], 0.235, h))
        out.append(torus((s * 0.66, -0.67, 4.76), 0.235, 0.235, 0.055, GOLD, h, 16, 6, tilt=Quaternion((0, 1, 0), s * 1.25).to_matrix()))
        # Un secondo corno, piccolo, lungo la guancia.
        out.append(horn([(s * 0.62, -0.85, 4.30), (s * 0.92, -0.98, 4.10), (s * 0.98, -1.36, 3.92), (s * 0.80, -1.66, 3.98)], 0.115, h, sides=7))
    # La corona: un cerchio di ferro battuto, con le punte e una spezzata.
    band = rings([(0.66, 0.72, 5.12, -0.80), (0.70, 0.76, 5.02, -0.81), (0.71, 0.77, 4.90, -0.82)], IRON, h, 24, 2.1, 0.07, colors=[IRON_LIGHT, IRON, IRON_DARK])
    out.append(band)
    for i in range(9):
        a = math.tau * (i + 0.5) / 9
        base = V(math.cos(a) * 0.67, -0.81 + math.sin(a) * 0.73, 5.06)
        tall = (0.62, 0.40, 0.50)[i % 3] * (0.35 if i == 6 else 1)
        way = V(math.cos(a) * 0.22, math.sin(a) * 0.22, 1).normalized()
        tooth = loft([base - way * 0.1, base + way * tall * 0.45, base + way * tall], [(0.105, 0.035), (0.085, 0.032), (0.05, 0.02) if i == 6 else (0.008, 0.008)],
                     IRON, h, 6, V(math.cos(a), math.sin(a), 0), dome=False, colors=[IRON_DARK, IRON, IRON_LIGHT])
        out.append(tooth)
        if i % 3 == 0:
            out.append(glow(ball(base + V(math.cos(a), math.sin(a), 0) * 0.05, (0.05, 0.05, 0.06), EMBER, h, 3, 0), 0.8))
    return out


def jaw():
    b = "jaw"
    path = [(0.52, -0.72, 3.98), (0.55, -1.02, 3.80), (0.42, -1.40, 3.68), (0, -1.62, 3.62), (-0.42, -1.40, 3.68), (-0.55, -1.02, 3.80), (-0.52, -0.72, 3.98)]
    out = [loft(path, [(0.075, 0.13), (0.085, 0.14), (0.10, 0.13), (0.12, 0.13), (0.10, 0.13), (0.085, 0.14), (0.075, 0.13)], BONE, b, 9, (0, 0, 1),
                colors=[BONE_DARK, BONE, BONE, BONE_LIGHT, BONE, BONE, BONE_DARK])]
    for x, long, r in ((0.10, 0.17, 0.05), (0.24, 0.30, 0.066), (0.37, 0.17, 0.05), (0.46, 0.14, 0.045)):
        y = -1.60 + 1.0 * x * x
        for s in (1, -1):
            out.append(cone((s * x, y, 3.70), (s * (x + 0.01), y - 0.04, 3.74 + long), r, BONE_LIGHT, b, 7))
    # Barba di spine.
    for x, long in ((0, 0.42), (0.2, 0.30), (-0.2, 0.30)):
        out.append(horn([(x, -1.62 + abs(x) * 0.4, 3.56), (x * 1.1, -1.70, 3.40), (x * 1.15, -1.66, 3.56 - long)], 0.07, b, sides=6))
    return out


def ribcage():
    out = []
    c = "chest"
    for i, (z, w, deep, r) in enumerate(((3.72, 0.74, 0.60, 0.080), (3.50, 0.90, 0.72, 0.088), (3.26, 0.98, 0.78, 0.090), (3.02, 0.94, 0.76, 0.086), (2.80, 0.80, 0.66, 0.078))):
        for s in (1, -1):
            pts = []
            for k in range(9):
                a = math.radians(84 - 160 * k / 8)
                drop = 0.30 * (k / 8) ** 1.5
                pts.append(V(s * math.cos(a) * w, 0.02 + math.sin(a) * deep, z - drop + 0.10))
            tint = [mix(BONE, BONE_DARK, 0.5)] * 2 + [BONE] * 3 + [BONE_LIGHT] * 2 + [BONE, mix(BONE, EMBER, 0.35)]
            out.append(loft(pts, [(r * (0.8 + 0.5 * math.sin(k / 8 * math.pi)), r * 0.72) for k in range(9)], BONE, c, 7, (0, 0, 1), colors=tint))
    # La colonna, con le spine che bucano il mantello.
    for i in range(6):
        z = 2.74 + i * 0.20
        out.append(ball((0, 0.62 + 0.05 * math.sin(i), z), (0.17, 0.15, 0.10), BONE_DARK, c, 4, 0.3))
        out.append(horn([(0, 0.72, z), (0, 0.98, z + 0.08), (0, 1.16, z + 0.26)], 0.085, c, sides=6))
    # Lo sterno spezzato, che lascia vedere il sole.
    out.append(loft([(0.03, -0.66, 3.62), (0.0, -0.75, 3.44), (0.04, -0.76, 3.30)], [(0.17, 0.06), (0.13, 0.06), (0.03, 0.03)], BONE, c, 8, (0, 1, 0), colors=[BONE_LIGHT, BONE, BONE_DARK]))
    out.append(loft([(-0.03, -0.70, 2.84), (0.02, -0.66, 2.70), (0, -0.55, 2.52)], [(0.03, 0.03), (0.12, 0.05), (0.03, 0.03)], BONE, c, 8, (0, 1, 0)))
    # Clavicole e gorgiera di ferro.
    for s in (1, -1):
        out.append(shaft((s * 0.14, -0.58, 3.76), (s * 1.18, -0.10, 3.80), 0.095, c, 1.25, bend=(0, -0.12, 0.08)))
        out.append(shaft((s * 0.30, 0.55, 3.74), (s * 1.12, 0.22, 3.72), 0.12, c, 1.2, BONE_DARK))
    gorget = rings([(0.52, 0.46, 4.08, -0.05), (0.62, 0.56, 3.98, -0.02), (0.82, 0.72, 3.82, 0.03), (0.92, 0.78, 3.70, 0.06)], IRON, c, 20, 2.2, 0.06,
                   colors=[GOLD, IRON, IRON, IRON_DARK])
    gorget.cut(lambda m: not (m.y < -0.35 and abs(m.x) < 0.26))
    out.append(gorget)
    for i in range(7):
        a = math.radians(-10 + 200 * i / 6)
        out.append(spike((math.cos(a) * 0.60, 0.0 + math.sin(a) * 0.55, 4.02), (math.cos(a) * 0.8, math.sin(a) * 0.8, 0.75), 0.34, 0.075, c))
    return out


def spine():
    out = []
    for i in range(3):
        z = 2.30 + 0.17 * i
        out.append(ball((0, 0.30, z), (0.21, 0.19, 0.095), BONE_DARK if i % 2 else BONE, "spine", 5, 0.35))
        out.append(horn([(0, 0.44, z), (0, 0.66, z + 0.02), (0, 0.80, z + 0.14)], 0.07, "spine", sides=6))
    return out


def pelvis():
    h = "hips"
    out = []
    for s in (1, -1):
        wing = ball((s * 0.36, 0.10, 2.02), (0.36, 0.34, 0.30), BONE, h, 7, 0.15)
        wing.brush((s * 0.44, -0.24, 2.22), (0.3, 0.3, 0.3), (s * 0.12, -0.05, 0.12), False).grad(1.7, 2.2, BONE_DARK, 0.6)
        out.append(wing)
    belt = rings([(0.66, 0.50, 2.02, 0.05), (0.72, 0.56, 1.92, 0.05), (0.70, 0.55, 1.78, 0.05)], IRON, h, 22, 2.3, 0.08, colors=[GOLD, IRON, IRON_DARK])
    out.append(belt)
    # La fibbia è un teschio.
    k = V(0, -0.60, 1.92)
    buckle = ball(k, (0.21, 0.13, 0.22), GOLD, h, 7, 0.15)
    buckle.brush((0.085, -0.76, 1.94), (0.075, 0.12, 0.075), (0, 0.09, 0)).paint((0.085, -0.70, 1.94), 0.085, SOOT, 1, hard=2.5).grad(1.72, 2.05, GOLD_DARK, 0.7)
    out.append(buckle)
    for x in (-0.09, -0.03, 0.03, 0.09):
        out.append(slab((x, -0.68, 1.735), (0.05, 0.05, 0.10), GOLD, h, 0.25))
    # Piastre sui fianchi, e una catena di teschietti.
    for s in (1, -1):
        for i, (a, long) in enumerate(((-0.75, 0.62), (0.05, 0.70), (0.8, 0.62))):
            at = V(s * math.cos(a) * 0.74, 0.05 + math.sin(a) * 0.58, 1.62)
            q = Quaternion((0, 0, 1), s * (math.pi / 2 + a) if s > 0 else -(math.pi / 2 + a)) @ Quaternion((1, 0, 0), -0.22)
            plate = slab(at, (0.40, 0.07, long), IRON, h, 0.3, q, 1.12)
            plate.grad(1.3, 1.9, IRON_DARK, 0.7)
            out.append(plate)
            out.append(ball(at + V(s * math.cos(a), math.sin(a), 0) * 0.06 + V(0, 0, 0.16), 0.055, GOLD, h, 3, 0))
        out.append(spike((s * 0.80, 0.08, 1.66), (s, 0, 0.12), 0.26, 0.07, h))
    return out


def arm():
    """Il braccio sinistro."""
    u, l, w = "upperarm.l", "lowerarm.l", "hand.l"
    out = [shaft(SHOULDER, ELBOW, 0.150, u, 1.5), ball(SHOULDER, (0.27, 0.26, 0.26), BONE_DARK, u, 5, 0.1)]
    side = V(0.10, 0.02, 0)
    out += [shaft(ELBOW + side, WRIST + side * 0.8, 0.088, l, 1.4), shaft(ELBOW - side, WRIST - side * 0.8, 0.075, l, 1.4, mix(BONE, BONE_DARK, 0.4))]
    out.append(spike(ELBOW + V(0.02, 0.12, 0.02), (0.15, 1, 0.12), 0.46, 0.12, l, BONE_LIGHT))
    # Il bracciale chiodato.
    way = (WRIST - ELBOW).normalized()
    ref = V(1, 0, 0)
    a, b = ELBOW.lerp(WRIST, 0.34), ELBOW.lerp(WRIST, 0.97)
    out.append(loft([a, a.lerp(b, 0.08), a.lerp(b, 0.5), a.lerp(b, 0.92), b], [(0.27, 0.25), (0.30, 0.28), (0.245, 0.23), (0.215, 0.20), (0.225, 0.21)], IRON, l, 14, ref, dome=False,
                    colors=[GOLD, IRON, IRON, IRON, GOLD]))
    for i in range(3):
        at = a.lerp(b, 0.18 + 0.30 * i)
        for t in (-0.5, 0.75, 2.0):
            out_way = Quaternion(way, t) @ V(1, 0, 0)
            out.append(spike(at + out_way * 0.23, out_way + way * -0.25, 0.27 - 0.03 * i, 0.075, l))
    return out


def pad():
    """Lo spallaccio: due lame di ferro sovrapposte e tre corna."""
    p = "pad.l"
    c = SHOULDER + V(0.10, 0.02, 0.02)
    dome = ball(c, (0.66, 0.66, 0.56), IRON, p, 10, 0.12)
    dome.clip(c + V(0, 0, -0.06), (0.42, 0, 1)).grad(c.z - 0.1, c.z + 0.6, IRON_DARK, 0.75).paint(c + V(0.1, -0.2, 0.55), (0.5, 0.5, 0.3), IRON_LIGHT, 0.75, False)
    under = ball(c + V(0.14, 0, -0.16), (0.60, 0.62, 0.52), IRON, p, 9, 0.12)
    under.clip(c + V(0, 0, -0.30), (0.55, 0, 1)).grad(c.z - 0.4, c.z + 0.3, IRON_DARK, 0.8)
    out = [dome, under]
    out.append(torus(c + V(0.02, 0, -0.05), 0.66, 0.67, 0.045, GOLD, p, 26, 6, tilt=Quaternion((0, 1, 0), 0.40).to_matrix()))
    on = On(dome)
    for y, z, long, r in ((-0.55, 0.75, 0.66, 0.135), (0.02, 1.0, 0.92, 0.165), (0.60, 0.75, 0.66, 0.135)):
        base = on.away(c, (0.42, y, z))
        way = (base - c).normalized()
        tip = base + way * long * 0.62 + V(-0.10, y * 0.05, long * 0.42)
        out.append(horn([base - way * 0.08, base + way * long * 0.42, tip], r, p, (IRON_DARK, BONE, BONE_LIGHT), 8))
        out.append(torus(base, r * 1.12, r * 1.12, 0.03, GOLD, p, 12, 5, tilt=V(0, 0, 1).rotation_difference(way).to_matrix()))
    return out


def claw():
    """La mano sinistra: artigli aperti."""
    w = "hand.l"
    down = (SLOT - WRIST).normalized()
    out = [ball(HAND + down * 0.02, (0.17, 0.21, 0.19), BONE, w, 6, 0.3)]
    for i, y in enumerate((-0.19, -0.06, 0.07, 0.19)):
        a = HAND + V(0.02, y * 0.9, 0) + down * 0.14
        b = a + down * 0.28 + V(0.06, y * 0.35, 0)
        c = b + down * 0.24 + V(-0.05, y * 0.12, 0)
        out.append(shaft(a, b, 0.056, w, 1.4, sides=7))
        out.append(shaft(b, c, 0.048, w, 1.4, sides=7))
        out.append(horn([c, c + down * 0.14 + V(-0.06, 0, 0), c + down * 0.24 + V(-0.17, 0, 0)], 0.055, w, (BONE_DARK, SOOT, IRON_LIGHT), 6))
    a = HAND + V(-0.13, -0.10, 0.02)
    b = a + down * 0.20 + V(-0.12, -0.12, 0)
    out.append(shaft(a, b, 0.058, w, 1.4, sides=7))
    out.append(horn([b, b + down * 0.13 + V(0.01, -0.02, 0), b + down * 0.26 + V(0.09, 0, 0)], 0.055, w, (BONE_DARK, SOOT, IRON_LIGHT), 6))
    return out


def fist():
    """La mano destra, chiusa sul manico: scritta a sinistra e poi specchiata."""
    w = "hand.l"
    out = [ball(HAND + V(0, 0, -0.03), (0.19, 0.24, 0.20), BONE, w, 6, 0.35)]
    for y in (-0.17, -0.055, 0.06, 0.17):
        c = SLOT + V(0, y, 0)
        pts = [c + V(math.cos(a) * 0.17, 0, math.sin(a) * 0.17) for a in (1.5, 0.7, -0.2, -1.2, -2.2)]
        out.append(loft(pts, [0.062, 0.068, 0.062, 0.056, 0.04], BONE, w, 7, (0, 1, 0), colors=[BONE, BONE_LIGHT, BONE, BONE_LIGHT, BONE_DARK]))
    c = SLOT + V(0, -0.29, 0)
    out.append(loft([c + V(-0.10, 0.12, 0.22), c + V(-0.18, 0.02, 0.05), c + V(-0.05, -0.02, -0.15)], [0.066, 0.062, 0.045], BONE, w, 7, (0, 1, 0)))
    return out


def leg():
    u, l, f = "upperleg.l", "lowerleg.l", "foot.l"
    out = [shaft(HIP, KNEE, 0.150, u, 1.55), ball(HIP, 0.24, BONE_DARK, u, 5, 0.1)]
    out += [shaft(KNEE + V(0, 0.02, 0), ANKLE, 0.125, l, 1.4)]
    way = (ANKLE - KNEE).normalized()
    a, b = KNEE.lerp(ANKLE, 0.10), KNEE.lerp(ANKLE, 0.98)
    greave = loft([a, a.lerp(b, 0.12), a.lerp(b, 0.55), b], [(0.25, 0.25), (0.285, 0.29), (0.235, 0.25), (0.23, 0.25)], IRON, l, 13, (0, 1, 0), dome=False,
                  colors=[GOLD, IRON, IRON, GOLD_DARK])
    out.append(greave)
    knee = ball(KNEE + V(0, -0.10, 0.03), (0.23, 0.20, 0.25), IRON, l, 7, 0.2)
    knee.grad(0.95, 1.4, IRON_DARK, 0.6)
    out.append(knee)
    out.append(horn([KNEE + V(0, -0.24, 0.06), KNEE + V(0.02, -0.46, 0.14), KNEE + V(0.03, -0.55, 0.36)], 0.105, l, (IRON_DARK, BONE, BONE_LIGHT), 7))
    for i in range(3):
        at = a.lerp(b, 0.30 + 0.24 * i)
        out.append(spike(at + V(0.24, -0.04, 0), (1, -0.25, 0.35), 0.20, 0.06, l))
    out.append(loft([ANKLE + V(0, 0.22, -0.10), ANKLE + V(0, 0.02, -0.02), ANKLE + V(0.01, -0.24, -0.09)], [(0.14, 0.12), (0.21, 0.19), (0.24, 0.13)], IRON, f, 11, (0, 0, 1), 2.4,
                    colors=[IRON_DARK, IRON, IRON]))
    for x in (-0.17, 0.0, 0.17):
        t = V(ANKLE.x + x, -0.14 - 0.06 * (x == 0), 0.13)
        out.append(horn([t, t + V(x * 0.35, -0.26, 0.05), t + V(x * 0.55, -0.52, -0.09)], 0.105, f, (BONE_DARK, BONE, BONE_LIGHT), 7))
    out.append(horn([ANKLE + V(0, 0.24, -0.12), ANKLE + V(0, 0.42, -0.10), ANKLE + V(0, 0.54, -0.24)], 0.08, f, (BONE_DARK, BONE, BONE_LIGHT), 6))
    return out


def sheet(rows, color_top, color_low, bones, sides=16, jag=0.25, seed=2, thick=0.05):
    """Un telo strappato: rows = [(mezza larghezza, y, z, curva)] dall'alto; ogni riga segue le ossa vicine."""
    rnd = random.Random(seed)
    cuts = [rnd.uniform(0.0, 1.0) ** 1.5 * (1.25 if k % 2 else 0.35) for k in range(sides + 1)]
    v, f, c = [], [], []
    n = len(rows)
    for back in (0, 1):
        for r, (w, y, z, bow) in enumerate(rows):
            for k in range(sides + 1):
                q = k / sides * 2 - 1
                fold = 0.055 * math.sin(k * 1.9 + r * 0.25) * (0.3 + r / n)
                low = cuts[k] * jag * max(r - n + 3, 0) ** 1.4
                v.append(V(q * w, y - bow * q * q + fold + back * thick, z + low))
                c.append(mix(mix(color_top, color_low, smooth(r / (n - 1) * 1.1)), SOOT, 0.45 * (0.5 - 0.5 * math.sin(k * 1.9 + r * 0.25))))
    m = sides + 1
    size = n * m
    for r in range(n - 1):
        for k in range(sides):
            a, b, d, e = r * m + k, r * m + k + 1, (r + 1) * m + k + 1, (r + 1) * m + k
            f.append((a, e, d, b))
            f.append((size + a, size + b, size + d, size + e))
    for k in range(sides):
        r = (n - 1) * m
        f.append((r + k, size + r + k, size + r + k + 1, r + k + 1))
        f.append((k, k + 1, size + k + 1, size + k))
    s = Shape(v, f, color_top, bones[0][0])
    s.c = c

    def weights(p):
        for (a, za), (b, zb) in zip(bones, bones[1:]):
            if p.z > zb:
                t = smooth((za - p.z) / (za - zb))
                return {a: 1 - t, b: t}
        return {bones[-1][0]: 1.0}

    return s.bone(weights)


def cloths():
    cape = sheet([(0.62, 0.66, 3.96, 0.28), (0.98, 0.84, 3.74, 0.42), (1.10, 0.92, 3.35, 0.40), (1.18, 0.96, 2.90, 0.36), (1.26, 1.00, 2.45, 0.32), (1.34, 1.03, 2.0, 0.28),
                  (1.42, 1.06, 1.55, 0.24), (1.50, 1.08, 1.10, 0.20), (1.54, 1.10, 0.72, 0.16)], CLOTH, CLOTH_DARK,
                 [("chest", 4.1), ("cape1", 3.45), ("cape2", 2.65), ("cape3", 1.9), ("cape4", 1.1)], 22, 0.24, 4)
    loin = sheet([(0.26, -0.50, 1.84, 0.02), (0.29, -0.53, 1.5, 0.02), (0.31, -0.54, 1.15, 0.02), (0.30, -0.54, 0.82, 0.02), (0.26, -0.55, 0.62, 0)], CLOTH, CLOTH_DARK,
                 [("hips", 1.95), ("loin1", 1.55), ("loin2", 1.0)], 8, 0.12, 7, 0.04)
    return [cape, loin]


def blade(points, thick, bone, x):
    """Una lama: strisce (dentro, mezzo, filo) nel piano dell'arma. Il filo è rovente."""
    v, f, c, heat = [], [], [], []
    for inner, mid, edge in points:
        for (y, z), t, color, h in ((inner, thick, IRON_DARK, 0), (mid, thick * 0.9, IRON, 0), (tuple(m + (e - m) * 0.72 for m, e in zip(mid, edge)), thick * 0.38, IRON_LIGHT, 0.0), (edge, 0.0, HOT, 1.0)):
            for s in (-1, 1):
                v.append(V(x + s * max(t, 0.004), y, z))
                c.append(color)
                heat.append(h)
    m = 8
    for r in range(len(points) - 1):
        a, b = r * m, (r + 1) * m
        for k in range(3):
            f.append((a + 2 * k, a + 2 * k + 2, b + 2 * k + 2, b + 2 * k))
            f.append((a + 2 * k + 1, b + 2 * k + 1, b + 2 * k + 3, a + 2 * k + 3))
        f.append((a, b, b + 1, a + 1))
        f.append((a + 6, a + 7, b + 7, b + 6))
    for r, flip in ((0, 1), (len(points) - 1, -1)):
        a = r * m
        for k in range(3):
            q = (a + 2 * k, a + 2 * k + 1, a + 2 * k + 3, a + 2 * k + 2)
            f.append(q if flip > 0 else tuple(reversed(q)))
    s = Shape(v, f, IRON, bone)
    s.c = c
    s.heats = heat
    return s


def axe():
    """La scure: un manico lungo quanto lui, un teschio e due mezzelune con il filo rovente."""
    b = "handslot.r"
    x, y0, z = -SLOT.x, SLOT.y, SLOT.z
    p = lambda y, up=0.0: V(x, y0 - y, z + up)
    out = [loft([p(-1.55), p(-0.9), p(0), p(1.2), p(2.2), p(2.95)], [0.075, 0.068, 0.07, 0.07, 0.078, 0.09], LEATHER, b, 9, (0, 0, 1), colors=[IRON, LEATHER, LEATHER, IRON_DARK, IRON, IRON])]
    for i in range(9):
        out.append(torus(p(-0.5 + 0.13 * i), 0.078, 0.078, 0.020, GOLD_DARK if i % 2 else LEATHER, b, 9, 5, tilt=Quaternion((1, 0, 0), math.pi / 2 + 0.2).to_matrix()))
    for y, r in ((-1.45, 0.11), (1.35, 0.11), (1.72, 0.13), (2.72, 0.13)):
        out.append(torus(p(y), r * 0.8, r * 0.8, 0.045, GOLD, b, 12, 6, tilt=Quaternion((1, 0, 0), math.pi / 2).to_matrix()))
    out.append(spike(p(-1.5), (0, 1, 0), 0.42, 0.10, b))
    out.append(spike(p(2.9), (0, -1, 0), 0.72, 0.13, b))
    # Il teschio nel mezzo, che guarda da tutte e due le parti.
    core = ball(p(2.22), (0.20, 0.34, 0.27), BONE, b, 7, 0.25)
    out.append(core)
    for s in (1, -1):
        for u in (0.10, -0.10):
            out.append(glow(ball(p(2.32, u) + V(s * 0.175, 0, 0), (0.04, 0.065, 0.06), HOT, b, 4, 0), 1.0))
    for k, big in ((1, 1.0), (-1, 0.72)):
        strip = []
        for i in range(15):
            t = i / 14
            a = lerp_angle(-1.12, 1.12, t)
            outer = 1.62 * big * (1 + 0.10 * math.cos(a * 2)) + 0.16 * big * abs(math.sin(a)) ** 3
            inner = 0.20 + 0.10 * big * math.sin(math.pi * t)
            cy = 2.22
            edge = (y0 - (cy + math.sin(a) * outer * 0.98), z + k * (math.cos(a) * outer * 0.88 + 0.02))
            mid_r = outer * 0.66
            mid = (y0 - (cy + math.sin(a) * mid_r * 0.80), z + k * (math.cos(a) * mid_r * 0.90))
            root = (y0 - (cy + math.sin(a * 0.9) * (0.34 + 0.10 * abs(math.sin(a)))), z + k * (inner * 0.9))
            strip.append((root, mid, edge))
        s = blade(strip, 0.085 * (0.7 + 0.3 * big), b, x)
        vol = sum(s.v[a[0]].dot(s.v[a[i]].cross(s.v[a[i + 1]])) for a in s.f for i in range(1, len(a) - 1))
        if vol < 0:
            s.f = [tuple(reversed(q)) for q in s.f]
        out.append(s)
        # Rune incise nella lama.
        for i, a in enumerate((-0.55, -0.2, 0.2, 0.55)):
            c0 = V(0, y0 - (2.22 + math.sin(a) * 0.84 * big), z + k * math.cos(a) * 0.86 * big)
            for sx in (1, -1):
                at = V(x + sx * 0.074, c0.y, c0.z)
                rune = slab(at, (0.02, 0.055, 0.24 * big), EMBER, b, 0.2, Quaternion((1, 0, 0), k * -a + (0.5 if i % 2 else -0.35)))
                out.append(glow(rune, 0.85))
    return out


def lerp_angle(a, b, t):
    return a + (b - a) * t


def flame_mane():
    """Lingue di fuoco dietro la testa e sulle spalle: la forma; il movimento lo dà lo shader. Il rosso del colore dice quanto è alto il punto."""
    out = []
    rnd = random.Random(11)
    spots = []
    for i in range(9):
        a = math.radians(-20 + 220 * i / 8)
        spots.append((V(math.cos(a) * 0.50, -0.72 + math.sin(a) * 0.52, 4.95), V(math.cos(a) * 0.28, math.sin(a) * 0.45 + 0.30, 1.0), rnd.uniform(1.0, 1.55) * (1.15 if 50 < math.degrees(a) < 130 else 0.85), 0.27, "head"))
    for i in range(4):
        spots.append((V((-1) ** i * 0.16, 0.20 - 0.08 * i, 4.72 - 0.16 * i), V((-1) ** i * 0.1, 0.9, 0.75), 1.05, 0.26, "head"))
    for at, way, long, r, bone in spots:
        way = way.normalized()
        path = [at - way * 0.10, at + way * long * 0.25, at + way * long * 0.55 + V(0, 0.05, 0.03), at + way * long * 0.8 + V(0, 0.10, 0.10), at + way * long + V(0, 0.12, 0.22)]
        s = loft(path, [r * 0.75, r, r * 0.72, r * 0.38, 0.02], HOT, bone, 7, (1, 0.1, 0), dome=False,
                 colors=[(t, rnd.random(), 0) for t in (0.0, 0.25, 0.55, 0.8, 1.0)])
        seed = rnd.random()
        s.c = [(q[0], seed, 0) for q in s.c]
        out.append(s)
    return out


def body():
    """Tutte le forme, raggruppate per oggetto."""
    right_fist = [mirror(s) for s in fist()]
    return dict(
        Body=skull() + jaw() + ribcage() + spine() + pelvis() + both(arm()) + both(pad()) + both(leg()) + claw() + right_fist + cloths(),
        Axe=axe())


def sun():
    s = ball(SUN, (0.50, 0.46, 0.50), HOT, "chest", 9, 0.0)
    return [s]
