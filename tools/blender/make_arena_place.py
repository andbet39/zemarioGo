"""L'arena del Divoratore: lastre con le fughe sulla lava, il centro che esplode, lance, detriti e immagini degli effetti.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_arena_place.py [-- floor crust burst lance meteor bits images]

Il centro che esplode è una simulazione di corpi rigidi: ogni scheggia diventa un osso, così in gioco è un disegno solo.
Come nel boss, l'alfa del colore dice quanto il punto è freddo: 0 è brace.
"""
import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from devourer import BONE, BONE_DARK, BONE_LIGHT, EMBER, HOT, SOOT, glow, horn, shaft  # noqa: E402
from puppet_kit import export  # noqa: E402
from sculpt_kit import Shape, V, ball, loft, mix, slab, smooth, srgb  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/arena"
CENTER = 3.2
STONE = [srgb(c) for c in ("4b4663", "3f3a57", "57506f", "484058", "50496b")]
EDGE = srgb("8f86ab")
DEEP = srgb("1c172a")
GOLD = srgb("a9743a")
OBSIDIAN = srgb("2a2138")


def to_srgb(x):
    x = min(max(x, 0.0), 1.0)
    return x * 12.92 if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055


def item(name, shapes, angle=38, bones=None):
    v, f, c, w = [], [], [], []
    for s in shapes:
        n = len(v)
        v += s.v
        f += [tuple(i + n for i in x) for x in s.f]
        heats = getattr(s, "heats", None) or [getattr(s, "heat", 0.0)] * len(s.v)
        c += [(*(to_srgb(k) for k in q), 1.0 - h) for q, h in zip(s.c, heats)]
        w += s.w
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(v, [], f)
    mesh.update()
    a = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    a.data.foreach_set("color", [x for q in c for x in q])
    mesh.color_attributes.active_color = a
    mesh.materials.append(bpy.data.materials.get("arena") or bpy.data.materials.new("arena"))
    mesh.shade_smooth()
    mesh.set_sharp_from_angle(angle=math.radians(angle))
    o = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(o)
    if bones:
        for bone in sorted({b for x in w for b in x}):
            o.vertex_groups.new(name=bone).add([i for i, x in enumerate(w) if bone in x], 1.0, "REPLACE")
        o.parent = bones
        o.modifiers.new("Armature", "ARMATURE").object = bones
    print(f"PEZZO {name}: {sum(len(p.vertices) - 2 for p in mesh.polygons)} triangoli")
    return o


def save(name, **more):
    export(OUT / f"{name}.glb", export_vertex_color="ACTIVE", export_all_vertex_colors=False, **more)


def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------------------------------------------------------------- lastre

def prism(outline, high, low, color, rnd, bevel=0.07, bone="x", heat_side=0.0):
    """Una lastra dal contorno dato (in senso antiorario): smussata, un po' irregolare, più chiara sugli spigoli."""
    c = sum((Vector((x, y)) for x, y in outline), Vector((0, 0))) / len(outline)

    def ring(shrink, z, wobble=0.0):
        out = []
        for x, y in outline:
            p = Vector((x, y))
            d = c - p
            q = p + d.normalized() * min(shrink, d.length * 0.8)
            out.append(V(q.x, q.y, z + rnd.uniform(-wobble, wobble)))
        return out

    n = len(outline)
    size = min((Vector(p) - c).length for p in outline)
    rings = [ring(0.0, low), ring(0.0, high - bevel), ring(bevel, high), ring(size * 0.45, high, 0.012)]
    v = [p for r in rings for p in r] + [V(c.x, c.y, high)]
    dark = mix(color, DEEP, 0.75)
    tint = [mix(dark, EMBER, 0.5)] * n + [mix(color, EDGE, 0.30)] * n + [mix(color, EDGE, rnd.uniform(0.30, 0.62)) for _ in range(n)]
    tint += [mix(color, DEEP, rnd.uniform(0.0, 0.32)) for _ in range(n + 1)]
    f = []
    for r in range(3):
        for k in range(n):
            j = (k + 1) % n
            f.append((r * n + k, r * n + j, (r + 1) * n + j, (r + 1) * n + k))
    f += [(3 * n + k, 3 * n + (k + 1) % n, 4 * n) for k in range(n)]
    s = Shape(v, f, color, bone)
    s.c = tint
    s.heats = [heat_side] * n + [0.0] * (3 * n + 1)
    return s


def sector(r0, r1, a0, a1, gap):
    """Contorno di uno spicchio di corona, con la fuga già tolta."""
    n = max(2, round((a1 - a0) * r1 / 0.8))
    out = [((r1 - gap) * math.cos(a), (r1 - gap) * math.sin(a)) for a in np.linspace(a0 + gap / r1, a1 - gap / r1, n + 1)]
    out += [((r0 + gap) * math.cos(a), (r0 + gap) * math.sin(a)) for a in np.linspace(a1 - gap / r0, a0 + gap / r0, n + 1)]
    return out


def flat(points, z, color, heat):
    s = Shape([V(x, y, z) for x, y in points], [tuple(range(len(points)))], color, "x")
    s.heat = heat
    return s


def bar(a, b, w, z, color, heat):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    s = Vector((-d.y, d.x)) * w / 2
    e = d * w * 0.5
    return flat([a - e, a + s * -1, b + s * -1, b + e, b + s, a + s], z, color, heat)


def floor():
    fresh()
    rnd = random.Random(12)
    out, marks = [], []
    rings = [(CENTER + 0.04, 5.6, 11), (5.6, 8.2, 16), (8.2, 11.0, 22), (11.0, 14.0, 28)]
    for k, (r0, r1, n) in enumerate(rings):
        for i in range(n):
            a0, a1 = math.tau * (i + 0.5 * (k % 2)) / n, math.tau * (i + 1 + 0.5 * (k % 2)) / n
            high = rnd.uniform(-0.035, 0.015)
            color = mix(rnd.choice(STONE), DEEP, 0.16 * (3 - k) / 3 + rnd.uniform(0, 0.12))
            cut = rnd.random() < (0.34 if k in (0, 3) else 0.16)
            if cut:
                # Una lastra spaccata in due, con la crepa storta.
                m = a0 + (a1 - a0) * rnd.uniform(0.35, 0.65)
                lean = rnd.uniform(-0.10, 0.10)
                for b0, b1, side in ((a0, m, 1), (m, a1, 0)):
                    shape = sector(r0, r1, b0, b1, 0.045)
                    half = len(shape) // 2
                    move = (half - 1, half) if side else (0, len(shape) - 1)
                    for q, way in zip(move, (1, -1)):
                        x, y = shape[q]
                        t = lean * way
                        shape[q] = (x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t))
                    out.append(prism(shape, high + rnd.uniform(-0.03, 0.02), -0.6, color, rnd, heat_side=0.35))
            else:
                out.append(prism(sector(r0, r1, a0, a1, 0.045), high, -0.6, color, rnd, heat_side=0.35))
            mid = (a0 + a1) / 2
            place = lambda r, t: (r * math.cos(mid + t / r), r * math.sin(mid + t / r))
            z = high + 0.03
            if k == 1 and not cut:
                # I raggi di un sole inciso.
                marks.append(flat([place(5.95, -0.20), place(5.95, 0.20), place(7.85 if i % 2 else 7.0, 0.0)][::1], z, EMBER, 0.55))
            if k == 2 and not cut:
                # Una runa per lastra: un'asta e qualche tratto.
                strokes = [((-0.02, -0.7), (0.02, 0.7))] if rnd.random() < 0.7 else [((-0.35, -0.7), (-0.35, 0.7)), ((0.35, -0.7), (0.35, 0.7))]
                for _ in range(rnd.randint(2, 3)):
                    y = rnd.uniform(-0.5, 0.5)
                    s = rnd.choice((-1, 1))
                    strokes.append(((-0.35 * s if rnd.random() < 0.5 else 0, y), (0.45 * s, y + rnd.choice((-0.35, 0.35)))))
                for (x0, y0), (x1, y1) in strokes:
                    marks.append(bar(place(9.6 + y0, x0), place(9.6 + y1, x1), 0.10, z, EMBER, 0.9))
    # Due cerchi di metallo battuto.
    for r in (5.6, 11.0):
        n = 72
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            marks.append(flat([((r + d) * math.cos(a), (r + d) * math.sin(a)) for a, d in ((a0, -0.10), (a0, 0.10), (a1, 0.10), (a1, -0.10))][::-1][::-1], 0.035, mix(GOLD, DEEP, rnd.uniform(0, 0.4)), 0.0))
    # Il bordo: blocchi più alti, zanne e la roccia sotto.
    n = 40
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        high = rnd.uniform(0.35, 0.75) if rnd.random() > 0.1 else 0.1
        out.append(prism(sector(14.0, 15.4, a0, a1, 0.03), high, -1.2, mix(rnd.choice(STONE), DEEP, 0.3), rnd, 0.12))
        if i % 4 == 1:
            a = (a0 + a1) / 2
            p = V(math.cos(a) * 14.9, math.sin(a) * 14.9, high - 0.1)
            d = V(math.cos(a), math.sin(a), 0)
            out.append(horn([p, p + d * 0.55 + V(0, 0, 1.0), p + d * 0.35 + V(0, 0, 2.0), p - d * 0.45 + V(0, 0, 2.9)], 0.42, "x", (DEEP, BONE_DARK, BONE), 8))
    v, f, c = [], [], []
    m = 40
    levels = ((15.5, -0.3), (15.8, -1.4), (14.6, -3.2), (11.5, -5.8), (7.0, -8.8), (1.5, -11.5))
    for r, z in levels:
        for i in range(m):
            a = math.tau * i / m
            k = 1 + rnd.uniform(-0.07, 0.07)
            v.append(V(math.cos(a) * r * k, math.sin(a) * r * k, z + rnd.uniform(-0.5, 0.5) * (z < -1)))
            c.append(mix(DEEP, STONE[1], rnd.uniform(0.0, 0.5)))
    for r in range(len(levels) - 1):
        for i in range(m):
            j = (i + 1) % m
            f.append((r * m + i, (r + 1) * m + i, (r + 1) * m + j, r * m + j))
    rock = Shape(v, f, DEEP, "x")
    rock.c = c
    out.append(rock)
    for s in marks:
        # Tutte guardano in su.
        a, b, d = s.v[0], s.v[1], s.v[2]
        if (b - a).cross(d - a).z < 0:
            s.f = [tuple(reversed(x)) for x in s.f]
    item("Floor", out + marks, 30)
    save("floor")


# ---------------------------------------------------------------- il centro

def cells(count, radius, seed, jitter=1.0):
    """Schegge di Voronoi di un disco: contorni in senso antiorario."""
    rnd = random.Random(seed)
    seeds = []
    while len(seeds) < count:
        r, a = radius * math.sqrt(rnd.random()), rnd.uniform(0, math.tau)
        p = Vector((r * math.cos(a), r * math.sin(a)))
        if all((p - q).length > radius * 1.05 / math.sqrt(count) for q in seeds):
            seeds.append(p)
    out = []
    for s in seeds:
        poly = [Vector((math.cos(math.tau * i / 36), math.sin(math.tau * i / 36))) * radius for i in range(36)]
        for q in seeds:
            if q is s:
                continue
            mid, way = (s + q) / 2, (q - s).normalized()
            new = []
            for a, b in zip(poly, poly[1:] + poly[:1]):
                da, db = (a - mid).dot(way), (b - mid).dot(way)
                if da <= 0:
                    new.append(a)
                if (da <= 0) != (db <= 0):
                    new.append(a.lerp(b, da / (da - db)))
            poly = new
            if not poly:
                break
        clean = [p for i, p in enumerate(poly) if (p - poly[i - 1]).length > 0.05]
        if len(clean) > 2:
            out.append(clean)
    return out


def crust():
    """La lava che si raffredda: schegge nere con le fughe larghe."""
    fresh()
    rnd = random.Random(8)
    out = []
    for poly in cells(26, CENTER + 0.02, 31):
        c = sum(poly, Vector((0, 0))) / len(poly)
        shape = [tuple(p + (c - p).normalized() * 0.075) for p in poly]
        out.append(prism(shape, rnd.uniform(-0.07, 0.0), -0.5, mix(OBSIDIAN, DEEP, rnd.uniform(0, 0.6)), rnd, 0.09, heat_side=0.8))
    item("Crust", out, 30)
    save("crust")


def burst():
    """Il centro intero al primo fotogramma, che poi salta in aria."""
    fresh()
    scene = bpy.context.scene
    scene.render.fps = 30
    rnd = random.Random(3)
    polys = cells(34, CENTER, 7)
    pieces, shapes = [], []
    for i, poly in enumerate(polys):
        c = sum(poly, Vector((0, 0))) / len(poly)
        shape = [tuple(p + (c - p).normalized() * 0.012) for p in poly]
        s = prism(shape, 0.0, -rnd.uniform(0.35, 0.6), mix(rnd.choice(STONE), DEEP, 0.2), rnd, 0.05, f"p{i}", heat_side=0.9)
        shapes.append(s)
        at = V(c.x, c.y, -0.22)
        mesh = bpy.data.meshes.new(f"sim{i}")
        mesh.from_pydata([p - at for p in s.v], [], s.f)
        o = bpy.data.objects.new(f"sim{i}", mesh)
        o.location = at
        scene.collection.objects.link(o)
        pieces.append((o, at.copy()))
    bpy.ops.rigidbody.world_add()
    scene.rigidbody_world.substeps_per_frame = 12
    scene.gravity = (0, 0, -16)

    def body(o, kind, shape, **more):
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.rigidbody.object_add(type=kind)
        o.rigid_body.collision_shape = shape
        for k, x in more.items():
            setattr(o.rigid_body, k, x)
        o.select_set(False)

    for o, _ in pieces:
        body(o, "ACTIVE", "CONVEX_HULL", mass=1.0, friction=0.7, restitution=0.25, angular_damping=0.25, linear_damping=0.05, collision_margin=0.005, use_margin=True)
    # Il pavimento attorno.
    n = 48
    v = [((CENTER + 0.06) * math.cos(math.tau * i / n), (CENTER + 0.06) * math.sin(math.tau * i / n), z) for z in (0, -3) for i in range(n)]
    v += [(40 * math.cos(math.tau * i / n), 40 * math.sin(math.tau * i / n), 0) for i in range(n)]
    f = [(i, (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i) for i in range(n)]
    mesh = bpy.data.meshes.new("ground")
    mesh.from_pydata(v, [], f)
    ground = bpy.data.objects.new("ground", mesh)
    scene.collection.objects.link(ground)
    body(ground, "PASSIVE", "MESH", friction=0.8, restitution=0.2)
    # Il pugno che arriva da sotto.
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1.5, location=(0.35, -0.3, -2.4))
    punch = bpy.context.object
    body(punch, "PASSIVE", "SPHERE", kinematic=True)
    for frame, z in ((1, -2.4), (3, -2.2), (9, 0.1), (12, 0.0), (18, -4.0)):
        punch.location.z = z
        punch.keyframe_insert("location", frame=frame)
    field = bpy.data.objects.new("wind", None)
    scene.collection.objects.link(field)
    with bpy.context.temp_override(active_object=field, object=field):
        bpy.context.view_layer.objects.active = field
        bpy.ops.object.forcefield_toggle()
    field.field.type = "FORCE"
    field.location = (0, 0, -1.6)
    field.field.falloff_type = "SPHERE"
    for frame, k in ((1, 0), (3, 0), (4, 90), (7, 90), (9, 0)):
        field.field.strength = k
        field.field.keyframe_insert("strength", frame=frame)
    data = bpy.data.armatures.new("Burst")
    rig = bpy.data.objects.new("Burst", data)
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for i, (_, at) in enumerate(pieces):
        b = data.edit_bones.new(f"p{i}")
        b.head, b.tail = at, at + V(0, 0, 0.4)
    bpy.ops.object.mode_set(mode="OBJECT")
    last = 78
    scene.frame_end = last
    scene.rigidbody_world.point_cache.frame_end = last
    poses = []
    far = 0
    for frame in range(1, last + 1):
        scene.frame_set(frame)
        graph = bpy.context.evaluated_depsgraph_get()
        poses.append([o.evaluated_get(graph).matrix_world.copy() for o, _ in pieces])
    far = max(p.translation.xy.length for p in poses[-1])
    print(f"BURST: la scheggia più lontana finisce a {far:.1f} m, la più alta sale a {max(p.translation.z for q in poses for p in q):.1f} m")
    rig.animation_data_create()
    action = bpy.data.actions.new("Esplode")
    rig.animation_data.action = action
    before = {}
    for k, frame in enumerate(poses):
        for i, m in enumerate(frame):
            pose = rig.pose.bones[f"p{i}"]
            pose.rotation_mode = "QUATERNION"
            rest = data.bones[f"p{i}"].matrix_local
            # Alla fine affonda: il pavimento torna libero.
            sink = V(0, 0, -1.6 * smooth((k - 58) / 18))
            whole = Matrix.Translation(sink) @ m @ Matrix.Translation(-pieces[i][1])
            basis = rest.inverted() @ whole @ rest
            q = basis.to_quaternion()
            if i in before:
                q.make_compatible(before[i])
            before[i] = q
            pose.rotation_quaternion, pose.location = q, basis.translation
            pose.keyframe_insert("rotation_quaternion", frame=k)
            pose.keyframe_insert("location", frame=k)
    track = rig.animation_data.nla_tracks.new()
    track.name = "Esplode"
    track.strips.new("Esplode", 0, action).name = "Esplode"
    rig.animation_data.action = None
    for o in [o for o in bpy.data.objects if o is not rig]:
        bpy.data.objects.remove(o)
    item("Burst_Mesh", shapes, 30, rig)
    save("burst")


# ---------------------------------------------------------------- lance, sole caduto, pezzi

def crystal(at, way, long, r, rnd):
    way = Vector(way).normalized()
    a = Vector(at)
    path = [a - way * 0.5, a + way * long * 0.05, a + way * long * 0.45, a + way * long * 0.8, a + way * long]
    s = loft(path, [r * 1.05, r, r * 0.80, r * 0.42, 0.01], OBSIDIAN, "x", 5, (0.2, 0.9, 0.1), dome=False, turn=rnd.random())
    s.c, s.heats = [], []
    for p in s.v:
        t = min(max((p - a).dot(way) / long, 0), 1)
        s.c.append(mix(mix(EMBER, OBSIDIAN, smooth(t * 2.6)), srgb("8d7fb0"), smooth((t - 0.6) * 2.4) * 0.8))
        s.heats.append((1 - smooth(t * 2.4)) * 0.9)
    return s


def lance():
    fresh()
    for k in range(3):
        rnd = random.Random(40 + k)
        out = [crystal((0, 0, 0), (rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12), 1), 2.5 + 0.35 * k, 0.34, rnd)]
        n = 5 + k
        for i in range(n):
            a = math.tau * (i + rnd.uniform(-0.25, 0.25)) / n
            d = V(math.cos(a), math.sin(a), 0)
            out.append(crystal(d * rnd.uniform(0.32, 0.55), d * rnd.uniform(0.45, 0.85) + V(0, 0, 1), rnd.uniform(1.0, 1.75), rnd.uniform(0.17, 0.25), rnd))
        item(f"Lance_{k}", out, 20)
    save("lance")


def meteor():
    fresh()
    rnd = random.Random(9)
    s = ball((0, 0, 0), 0.8, OBSIDIAN, "x", 7, 0.1)
    for _ in range(16):
        d = Vector([rnd.gauss(0, 1) for _ in range(3)]).normalized()
        s.brush(d * 0.8, rnd.uniform(0.3, 0.55), d * rnd.uniform(-0.22, 0.20), False)
    s.c, s.heats = [], []
    points = [Vector([rnd.gauss(0, 1) for _ in range(3)]).normalized() * 0.8 for _ in range(15)]
    for p in s.v:
        near = sorted((p - q).length for q in points)
        t = 1 - smooth((near[1] - near[0]) / 0.16)
        s.c.append(mix(OBSIDIAN, HOT if t > 0.6 else EMBER, t))
        s.heats.append(t)
    item("Meteor", [s], 25)
    save("meteor")


def bits():
    """I pezzi che volano: scheggia di pietra, osso, teschietto."""
    fresh()
    rnd = random.Random(2)
    chip = ball((0, 0, 0), (0.5, 0.42, 0.34), STONE[2], "x", 1, 0.6)
    chip.v = [p * rnd.uniform(0.7, 1.25) for p in chip.v]
    chip.c = [mix(STONE[2], rnd.choice((EDGE, DEEP)), rnd.uniform(0.1, 0.5)) for _ in chip.v]
    item("Chip", [chip], 5)
    item("Bone", [shaft((0, 0, -0.42), (0, 0, 0.42), 0.085, "x", 1.9, sides=5)], 40)
    k = ball((0, 0, 0), (0.36, 0.40, 0.36), BONE, "x", 3, 0.15)
    k.brush((0, -0.34, -0.26), 0.3, (0, -0.10, -0.12), False)
    skull = [k]
    for x in (-0.14, 0.14):
        skull.append(ball((x, -0.36, 0.0), (0.09, 0.05, 0.10), SOOT, "x", 2, 0))
    item("Skull", skull, 50)
    save("bits")


# ---------------------------------------------------------------- immagini

def write_image(name, data):
    h, w, _ = data.shape
    px = np.ones((h, w, 4), np.float32)
    px[..., :3] = np.clip(data, 0, 1)
    im = bpy.data.images.new(name, w, h, alpha=False)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(px.ravel())
    im.filepath_raw, im.file_format = str(OUT / f"{name}.png"), "PNG"
    im.save()
    print("PEZZO", name)


def images():
    fresh()
    rng = np.random.default_rng(6)
    # Rumore che si ripete senza cucitura: rosso nuvole, verde venature, blu crepe.
    n = 256
    fx, fy = np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n)
    f = np.hypot(fx, fy)

    def cloud(low, power):
        g = np.where((f >= low) & (f < n / 3), 1 / np.maximum(f, 1) ** power, 0)
        a = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * g))
        rank = np.argsort(np.argsort(a.ravel())).reshape(n, n) / (n * n)
        return 0.5 * rank + 0.5 * np.clip((a - a.mean()) / a.std() * 0.22 + 0.5, 0, 1)
    veins = 1 - np.abs(cloud(3, 1.7) * 2 - 1)
    pts = rng.uniform(0, n, (46, 2))
    yy, xx = np.mgrid[0:n, 0:n]
    d = np.sort(np.stack([np.hypot((xx - x + n / 2) % n - n / 2, (yy - y + n / 2) % n - n / 2) for x, y in pts]), axis=0)
    edge = np.clip((d[1] - d[0]) / 16, 0, 1)
    write_image("noise", np.dstack([cloud(2, 1.6), veins ** 2, edge]))
    # Una spaccatura vista dall'alto: rosso la crepa, verde l'alone, blu quando arriva.
    n = 512
    yy, xx = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    best = np.full((n, n), 9.0)

    def walk(x, y, a, long, w, deep):
        nonlocal best
        steps = max(int(long / 0.055), 2)
        home = a
        for i in range(steps):
            a = home + rng.normal(0, 0.42)
            q = w * (1 - 0.75 * i / steps)
            x1, y1 = x + math.cos(a) * long / steps, y + math.sin(a) * long / steps
            dx, dy = x1 - x, y1 - y
            t = np.clip(((xx - x) * dx + (yy - y) * dy) / (dx * dx + dy * dy), 0, 1)
            best = np.minimum(best, np.hypot(xx - x - t * dx, yy - y - t * dy) / q)
            if deep and rng.random() < 0.30:
                walk(x1, y1, a + rng.choice([-1, 1]) * rng.uniform(0.5, 1.0), long * (1 - i / steps) * 0.55, q * 0.65, deep - 1)
            x, y = x1, y1
    for i in range(13):
        walk(0, 0, math.tau * i / 13 + rng.normal(0, 0.12), rng.uniform(0.62, 0.95), 0.021, 2)
    r = np.hypot(xx, yy)
    fade = np.clip((1 - r) / 0.12, 0, 1)
    core = np.clip(1.25 - best, 0, 1) * fade
    halo = np.exp(-best * 0.30) * fade * (1 - 0.6 * r)
    write_image("crack", np.dstack([core, halo, np.clip(r, 0, 1)]))


JOBS = dict(floor=floor, crust=crust, burst=burst, lance=lance, meteor=meteor, bits=bits, images=images)
OUT.mkdir(parents=True, exist_ok=True)
for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or JOBS:
    JOBS[name]()
