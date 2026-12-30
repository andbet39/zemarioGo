"""Scolpire a pennellate personaggi sullo scheletro KayKit: il personaggio guarda -Y, l'alto è +Z.

Usato da make_raiders.py. Le forme vengono dalla prova del 30 dicembre 2026 (docs/superpowers/specs/citta-sommersa/prova).
"""
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


def srgb(h):
    """Da colore scritto a luce."""
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c))


def mix(a, b, t):
    return tuple((x + (y - x) * t for x, y in zip(a, b)))


def smooth(t):
    t = min(max(t, 0), 1)
    return t * t * (3 - 2 * t)


def V(*a):
    return Vector(a)


class Shape:
    """Una forma: punti, facce, un colore per punto e le ossa che lo muovono. I metodi la scolpiscono a pennellate."""

    def __init__(s, v, f, color, bone='head'):
        s.v = [Vector(p) for p in v]
        s.f = [tuple(x) for x in f]
        s.c = [tuple(color)] * len(s.v)
        s.w = [None] * len(s.v)
        s.bone(bone)

    def bone(s, b):
        """`b`: un osso, oppure una funzione che da un punto dà i pesi {osso: quanto}."""
        s.w = [b(p) if callable(b) else {b: 1.0} for p in s.v]
        return s

    def brush(s, c, r, off, sym=True):
        """Spinge di `off` ciò che sta entro `r` da `c`; con `sym` anche dall'altra parte."""
        r = r if isinstance(r, (tuple, list)) else (r,) * 3
        for sg in (1, -1) if sym and abs(c[0]) > 1e-06 else (1,):
            cc = V(c[0] * sg, c[1], c[2])
            o = V(off[0] * sg, off[1], off[2])
            for i, p in enumerate(s.v):
                d = p - cc
                q = (d.x / r[0]) ** 2 + (d.y / r[1]) ** 2 + (d.z / r[2]) ** 2
                if q < 1:
                    s.v[i] = p + o * (1 - q) ** 2
        return s

    def paint(s, c, r, color, k=1.0, sym=True, hard=1.0):
        r = r if isinstance(r, (tuple, list)) else (r,) * 3
        for sg in (1, -1) if sym and abs(c[0]) > 1e-06 else (1,):
            for i, p in enumerate(s.v):
                q = ((p.x - c[0] * sg) / r[0]) ** 2 + ((p.y - c[1]) / r[1]) ** 2 + ((p.z - c[2]) / r[2]) ** 2
                if q < 1:
                    s.c[i] = mix(s.c[i], color, min(k * (1 - q) * hard, 1))
        return s

    def grad(s, z0, z1, dark, k=0.5):
        """Scurisce verso il basso."""
        for i, p in enumerate(s.v):
            s.c[i] = mix(s.c[i], dark, k * (1 - smooth((p.z - z0) / (z1 - z0))))
        return s

    def warp(s, fn):
        s.v = [Vector(fn(p)) for p in s.v]
        return s

    def move(s, m):
        s.v = [m @ p for p in s.v]
        return s

    def cut(s, keep):
        s.f = [f for f in s.f if keep(sum((s.v[i] for i in f), Vector()) / len(f))]
        return s

    def clip(s, point, normal):
        """Taglio netto: tiene la parte dalla parte di `normal`."""
        o = Vector(point)
        n = Vector(normal).normalized()
        new = {}
        f2 = []

        def cross(i, j):
            k = (min(i, j), max(i, j))
            if k not in new:
                a, b = ((s.v[i] - o).dot(n), (s.v[j] - o).dot(n))
                t = a / (a - b)
                new[k] = len(s.v)
                s.v.append(s.v[i].lerp(s.v[j], t))
                s.c.append(mix(s.c[i], s.c[j], t))
                s.w.append(dict(s.w[i]))
            return new[k]
        for f in s.f:
            out = []
            for a, b in zip(f, f[1:] + f[:1]):
                ia, ib = ((s.v[a] - o).dot(n) >= 0, (s.v[b] - o).dot(n) >= 0)
                if ia:
                    out.append(a)
                if ia != ib:
                    out.append(cross(a, b))
            if len(out) > 2:
                f2.append(tuple(out))
        used = sorted({i for f in f2 for i in f})
        m = {i: k for k, i in enumerate(used)}
        s.v = [s.v[i] for i in used]
        s.c = [s.c[i] for i in used]
        s.w = [s.w[i] for i in used]
        s.f = [tuple((m[i] for i in f)) for f in f2]
        return s

    def mirror(s):
        """La stessa forma dall'altro lato, con le ossa di quel lato."""
        n = Shape([], [], (0, 0, 0))
        n.v = [V(-p.x, p.y, p.z) for p in s.v]
        n.f = [tuple(reversed(f)) for f in s.f]
        n.c = list(s.c)
        sw = lambda b: b[:-1] + ('r' if b[-1] == 'l' else 'l') if b[-2:] in ('.l', '.r') else b
        n.w = [{sw(b): k for b, k in w.items()} for w in s.w]
        return n


def ball(center, radii, color, bone='head', n=6, cube=0.25):
    """Palla fatta come un cubo gonfiato; cube=1 e' quasi un dado."""
    radii = radii if isinstance(radii, (tuple, list)) else (radii,) * 3
    idx = {}
    v = []
    f = []

    def at(p):
        k = tuple((round(x * n) for x in p))
        if k not in idx:
            d = Vector([math.tan(x * math.pi / 4) for x in p])
            a = d.normalized()
            b = Vector([max(-1, min(1, x)) for x in d]) * 0.86
            q = a.lerp(b, cube)
            idx[k] = len(v)
            v.append(V(center[0] + q.x * radii[0], center[1] + q.y * radii[1], center[2] + q.z * radii[2]))
        return idx[k]
    for ax in range(3):
        for sd in (-1, 1):
            for i in range(n):
                for j in range(n):
                    q = []
                    for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        p = [0, 0, 0]
                        p[ax] = sd
                        p[(ax + 1) % 3] = -1 + 2 * (i + a) / n
                        p[(ax + 2) % 3] = -1 + 2 * (j + b) / n
                        q.append(at(p))
                    f.append(tuple(q if sd > 0 else reversed(q)))
    return Shape(v, f, color, bone)


def loft(path, radii, color, bone='head', sides=10, ref=(0, 0, 1), power=2.0, dome=True, colors=None, turn=0.0):
    """Tubo con sezione a superellisse: radii = (lungo il fianco, lungo ref)."""
    path = [Vector(p) for p in path]
    radii = [r if isinstance(r, (tuple, list)) else (r, r) for r in radii]
    if dome:
        a = (path[0] - path[1]).normalized()
        b = (path[-1] - path[-2]).normalized()
        path = [path[0] + a * min(radii[0]) * 0.45] + path + [path[-1] + b * min(radii[-1]) * 0.45]
        radii = [tuple((x * 0.62 for x in radii[0]))] + radii + [tuple((x * 0.62 for x in radii[-1]))]
        if colors:
            colors = [colors[0]] + colors + [colors[-1]]
    v = []
    f = []
    cs = []
    ref = Vector(ref)
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = t.cross(ref).normalized()
        up = side.cross(t).normalized()
        for k in range(sides):
            a = math.tau * (k + turn) / sides
            c, s_ = (math.cos(a), math.sin(a))
            e = 2 / power
            x = math.copysign(abs(c) ** e, c)
            y = math.copysign(abs(s_) ** e, s_)
            v.append(p + side * x * radii[i][0] + up * y * radii[i][1])
            cs.append(colors[i] if colors else color)
    for r in range(len(path) - 1):
        for k in range(sides):
            j = (k + 1) % sides
            f.append((r * sides + k, r * sides + j, (r + 1) * sides + j, (r + 1) * sides + k))
    f.append(tuple(reversed(range(sides))))
    f.append(tuple(range((len(path) - 1) * sides, len(path) * sides)))
    s = Shape(v, f, color, bone)
    s.c = cs
    vol = sum((s.v[a[0]].dot(s.v[a[i]].cross(s.v[a[i + 1]])) for a in s.f for i in range(1, len(a) - 1)))
    if vol < 0:
        s.f = [tuple(reversed(x)) for x in s.f]
    return s


def rings(stations, color, bone, sides=18, power=2.3, thick=0.03, jag=0, seed=1, colors=None):
    """Veste: stations=[(rx,ry,z,y)] dall'alto in basso, con spessore e orlo strappato."""
    rnd = random.Random(seed)
    cut = [rnd.uniform(-1, 1) * (1 if k % 2 else -0.4) for k in range(sides)]
    prof = [(rx, ry, z, y, 0) for rx, ry, z, y in stations] + [(rx - thick, ry - thick, z, y, 1) for rx, ry, z, y in reversed(stations)]
    v = []
    f = []
    cs = []
    n = len(stations)
    for i, (rx, ry, z, y, inn) in enumerate(prof):
        li = i if i < n else 2 * n - 1 - i
        for k in range(sides):
            a = math.tau * (k + 0.5) / sides
            c, s_ = (math.cos(a), math.sin(a))
            e = 2 / power
            x = math.copysign(abs(c) ** e, c)
            yy = math.copysign(abs(s_) ** e, s_)
            v.append(V(x * rx, y + yy * ry, z + (cut[k] * jag if li == n - 1 else 0)))
            cs.append(colors[li] if colors else color)
    m = len(prof)
    for r in range(m):
        q = (r + 1) % m
        for k in range(sides):
            j = (k + 1) % sides
            f.append((r * sides + k, q * sides + k, q * sides + j, r * sides + j))
    s = Shape(v, f, color, bone)
    s.c = cs
    return s


def torus(center, rx, ry, r, color, bone, sides=20, tube=6, lumps=0, tilt=None):
    v = []
    f = []
    for i in range(sides):
        a = math.tau * i / sides
        for k in range(tube):
            b = math.tau * k / tube
            rr = r * (1 + lumps * (1 if (i + k) % 2 else -1))
            v.append(V(center[0] + math.cos(a) * (rx + math.cos(b) * rr), center[1] + math.sin(a) * (ry + math.cos(b) * rr),
                    center[2] + math.sin(b) * rr))
    for i in range(sides):
        for k in range(tube):
            j = (i + 1) % sides
            l = (k + 1) % tube
            f.append((i * tube + k, j * tube + k, j * tube + l, i * tube + l))
    s = Shape(v, f, color, bone)
    if tilt is not None:
        m = Matrix.Translation(center) @ tilt.to_4x4() @ Matrix.Translation(-Vector(center))
        s.move(m)
    return s


def slab(center, size, color, bone, bevel=0.25, rot=None, taper=1.0):
    """Dado smussato."""
    h = Vector(size) / 2
    b = min(size) * bevel
    v = []
    f = []
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for q in bm.verts:
        k = taper if q.co.z > 0 else 1
        q.co = V(q.co.x * size[0] * k, q.co.y * size[1] * k, q.co.z * size[2])
    bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=b, segments=1, affect='EDGES')
    bm.verts.ensure_lookup_table()
    bm.verts.index_update()
    m = Matrix.Translation(center) @ (rot.to_matrix().to_4x4() if rot else Matrix())
    v = [m @ q.co for q in bm.verts]
    f = [tuple((q.index for q in g.verts)) for g in bm.faces]
    bm.free()
    return Shape(v, f, color, bone)


def cone(a, b, r, color, bone, sides=7, bend=(0, 0, 0), flat=1.0):
    a, b = (Vector(a), Vector(b))
    m = (a + b) / 2 + Vector(bend)
    return loft([a, a.lerp(m, 0.6), m.lerp(b, 0.5), b],
            [(r, r * flat), (r * 0.86, r * 0.86 * flat), (r * 0.5, r * 0.5 * flat), (r * 0.07, r * 0.07 * flat)], color, bone, sides,
            ref=(0.01, 0.02, 1) if abs((b - a).normalized().z) < 0.9 else (0, 1, 0), dome=False)


def open_vest(stations, color, bone, sides=22, power=2.2, thick=0.03, colors=None, jag=0.0, seed=1):
    """Come rings, ma aperto davanti: stations=[(rx,ry,z,y,mezza apertura in radianti)]."""
    rnd = random.Random(seed)
    cutz = [rnd.uniform(-1, 1) for _ in range(sides + 1)]
    n = len(stations)
    prof = [(*s_, 0) for s_ in stations] + [(rx - thick, ry - thick, z, y, o, 1) for rx, ry, z, y, o in reversed(stations)]
    v = []
    f = []
    cs = []
    m = len(prof)
    e = 2 / power
    w = sides + 1
    for i, (rx, ry, z, y, o, _) in enumerate(prof):
        li = i if i < n else 2 * n - 1 - i
        for k in range(w):
            a = -math.pi / 2 + o + (math.tau - 2 * o) * k / sides
            c, q = (math.cos(a), math.sin(a))
            v.append(V(math.copysign(abs(c) ** e, c) * rx, y + math.copysign(abs(q) ** e, q) * ry, z + (cutz[k] * jag if li == n - 1 else 0)))
            cs.append(colors[li] if colors else color)
    for r in range(m):
        q = (r + 1) % m
        for k in range(sides):
            f.append((r * w + k, q * w + k, q * w + k + 1, r * w + k + 1))
    for r in range(n - 1):
        a, b = (r, r + 1)
        c, d = (m - 1 - r, m - 2 - r)
        f.append((a * w, c * w, d * w, b * w))
        f.append((a * w + sides, b * w + sides, d * w + sides, c * w + sides))
    s = Shape(v, f, color, bone)
    s.c = cs
    return s


class On:
    """Appoggia cose sulla superficie di una forma."""

    def __init__(s, *shapes):
        v = []
        f = []
        for h in shapes:
            n = len(v)
            v += h.v
            f += [tuple((i + n for i in x)) for x in h.f]
        s.t = BVHTree.FromPolygons(v, f)

    def front(s, x, z, out=0.0):
        h = s.t.ray_cast(V(x, -3, z), V(0, 1, 0))
        p = h[0] if h[0] else V(x, 0, z)
        return p + (h[1] if h[0] else V(0, -1, 0)) * out

    def away(s, frm, d, out=0.0):
        d = Vector(d).normalized()
        h = s.t.ray_cast(Vector(frm) + d * 3, -d)
        return h[0] + h[1] * out if h[0] else Vector(frm)

    def near(s, p, out=0.0):
        h = s.t.find_nearest(Vector(p))
        return h[0] + h[1] * out


def strap(on, frm, dirs, width, thick, color, bone, sides=6, out=0.0):
    """Cinghia che gira attorno a un corpo: raggi da `frm` nelle direzioni date, infittiti perche' segua la curva."""
    raw = [(Vector(x[0]), Vector(x[1]).normalized()) if isinstance(x[0], (tuple, list, Vector)) else (Vector(frm),
            Vector(x).normalized()) for x in dirs]
    dirs = []
    for (a, b), (c_, d_) in zip(raw, raw[1:]):
        for k in range(5):
            dirs.append((a.lerp(c_, k / 5), b.slerp(d_, k / 5) if b.dot(d_) > -0.99 else b))
    dirs.append(raw[-1])
    pts = [on.away(f if isinstance(f, (tuple, list, Vector)) else frm, d, out) for f,
            d in (x if isinstance(x[0], (tuple, list, Vector)) else (frm, x) for x in dirs)]
    v = []
    f = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        c = Vector(dirs[i][0] if isinstance(dirs[i][0], (tuple, list, Vector)) else frm)
        n = p - c
        n = (n - t * n.dot(t)).normalized()
        s_ = t.cross(n)
        for a, b in ((-1, -0.6), (-1, 0.5), (-0.8, 1), (0.8, 1), (1, 0.5), (1, -0.6)):
            v.append(p + s_ * a * width / 2 + n * b * thick)
    m = 6
    for i in range(len(pts) - 1):
        for k in range(m):
            f.append((i * m + k, i * m + (k + 1) % m, (i + 1) * m + (k + 1) % m, (i + 1) * m + k))
    f.append(tuple(reversed(range(m))))
    f.append(tuple(range((len(pts) - 1) * m, len(pts) * m)))
    s = Shape(v, f, color, bone)
    vol = sum((s.v[a[0]].dot(s.v[a[i]].cross(s.v[a[i + 1]])) for a in s.f for i in range(1, len(a) - 1)))
    if vol < 0:
        s.f = [tuple(reversed(x)) for x in s.f]
    return s


def occlusion(shapes, far=0.45, n=22, floor=0.42):
    """Scurisce i punti chiusi fra altre forme: l'ombra è già nei colori."""
    v = []
    f = []
    for s in shapes:
        k = len(v)
        v += s.v
        f += [tuple((i + k for i in x)) for x in s.f]
    t = BVHTree.FromPolygons(v, f)
    dirs = []
    for i in range(n):
        u = (i + 0.5) / n
        a = i * 2.399963
        r = math.sqrt(u)
        dirs.append((r * math.cos(a), r * math.sin(a), math.sqrt(1 - u)))
    for s in shapes:
        nor = [Vector() for _ in s.v]
        for x in s.f:
            g = (s.v[x[1]] - s.v[x[0]]).cross(s.v[x[2]] - s.v[x[0]])
            for i in x:
                nor[i] += g
        for i, p in enumerate(s.v):
            q = nor[i].normalized() if nor[i].length > 1e-12 else V(0, 0, 1)
            a = q.orthogonal().normalized()
            b = q.cross(a)
            l = 0
            for x, y, z in dirs:
                h = t.ray_cast(p + q * 0.012, a * x + b * y + q * z, far)
                l += 1 if h[0] is None else (h[3] / far) ** 0.8
            k = floor + (1 - floor) * min(l / n * 1.12, 1)
            c = s.c[i]
            s.c[i] = mix(mix(c, (0.03, 0.015, 0.07), 0.35), c, k)
            s.c[i] = tuple((x * (0.55 + 0.45 * k) for x in s.c[i]))


def make(name, shapes, mat, coll, arm=None, angle=42):
    """Unisce le forme in un oggetto legato allo scheletro."""
    v = []
    f = []
    c = []
    w = []
    for s in shapes:
        n = len(v)
        v += s.v
        f += [tuple((i + n for i in x)) for x in s.f]
        c += s.c
        w += s.w
    old = bpy.data.objects.get(name)
    if old:
        bpy.data.objects.remove(old)
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.validate()
    me.update()
    at = me.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT')
    at.data.foreach_set('color', [x for q in c for x in (*q, 1.0)])
    me.materials.append(mat)
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(angle))
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    if arm:
        gs = {}
        for i, x in enumerate(w):
            t = sum(x.values()) or 1
            for b, k in x.items():
                if k <= 0.001:
                    continue
                if b not in gs:
                    gs[b] = o.vertex_groups.new(name=b)
                gs[b].add([i], k / t, 'REPLACE')
        o.parent = arm
        md = o.modifiers.new('Armature', 'ARMATURE')
        md.object = arm
    o['tris'] = sum((len(p.vertices) - 2 for p in me.polygons))
    return o


def body_w(p):
    """Pesi del busto: dal bacino al petto."""
    a = smooth((p.z - 0.54) / 0.14)
    b = smooth((p.z - 0.86) / 0.16)
    return {'hips': 1 - a, 'spine': a * (1 - b), 'chest': a * b}


def barnacles(on, center, spread, count, r, bone, seed=1, color='b9a99a'):
    """Cirripedi sparsi sulla superficie."""
    rnd = random.Random(seed)
    out = []
    c0 = srgb(color)
    dk = srgb('3a2b3c')
    for _ in range(count):
        d = Vector(center) + Vector([rnd.uniform(-1, 1) * x for x in spread])
        p = on.near(d)
        h = on.t.find_nearest(p)
        n = h[1]
        k = r * rnd.uniform(0.5, 1.25)
        out.append(loft([p - n * k * 0.3, p + n * k * 0.55, p + n * k * 1.05], [(k, k), (k * 0.82, k * 0.82), (k * 0.5, k * 0.5)], c0, bone, 7,
                (0.1, 0.2, 1), dome=False, colors=[mix(c0, dk, 0.35), c0, mix(c0, (1, 1, 1), 0.35)]))
        out.append(loft([p + n * k * 1.0, p + n * k * 1.08], [(k * 0.33, k * 0.33), (k * 0.3, k * 0.3)], dk, bone, 6, (0.1, 0.2, 1), dome=False))
    return out
