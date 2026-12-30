"""Attrezzi per scolpire pezzi di architettura a facce piatte, nello stile del terreno del gioco.

Coordinate come in Godot: x a destra, y in alto, z verso la telecamera. Ogni faccia ha un colore; alla
fine si calcola l'ombra negli angoli (occlusione) e la si scrive nei colori dei vertici.
Un pezzo ha fino a quattro strati, che in Godot ricevono materiali diversi: stone, glow (fiamme), glass, pane (vetro chiaro).
"""
import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
SKELETON = ROOT / "KayKit_Skeletons_1.1_FREE/characters/gltf/Skeleton_Minion.glb"


def hexes(text):
    return [tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) for h in text.split()]


STONE = hexes("5c6078 6a6c82 50546c 726c80 64607a 565f74 7a7284")
PALE = hexes("a39a9c b3a89f 938b94 aaa3a2")
DARK = hexes("3a3854 34324c 403c56")
MORTAR = hexes("1f1c33")[0]
BONE = hexes("d9cdb4 c9b99c e2d7bf bfae93")
IRON = hexes("3b3a49 46434f 33323f")
BRONZE = hexes("5f7a6a 6d6a4c 547062")
GOLD = hexes("c99a48 b8863c dcb25c")
ROOTS = hexes("4d3843 5b4149 432f3c")
WAX = hexes("e6d5b2 d8c49e")
CLOTH = hexes("b01f2b 9c1826 86131f")
FLAME = hexes("ffb347")[0]
MOSS = hexes("55704e")[0]


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def lighten(c, t):
    return mix(c, (1, 1, 1), t)


def darken(c, t):
    return mix(c, MORTAR, t)


def _chamfer_template():
    """Vertici di un cubo smussato come (assi pieni, segni) e facce."""
    verts, index = [], {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                for axis in range(3):
                    index[(sx, sy, sz, axis)] = len(verts)
                    verts.append(((sx, sy, sz), axis))
    faces, edge = [], []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        for side in (-1, 1):
            quad = []
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                s = [0, 0, 0]
                s[axis], s[u], s[v] = side, a, b
                quad.append(index[(*s, axis)])
            faces.append(quad)
            edge.append(False)
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        for a in (-1, 1):
            for b in (-1, 1):
                quad = []
                for end, first in ((-1, u), (-1, v), (1, v), (1, u)):
                    s = [0, 0, 0]
                    s[axis], s[u], s[v] = end, a, b
                    quad.append(index[(*s, first)])
                faces.append(quad)
                edge.append(True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                faces.append([index[(sx, sy, sz, k)] for k in range(3)])
                edge.append(True)
    return verts, faces, edge


CHAMFER = _chamfer_template()


class Piece:
    def __init__(self, name, seed=1, folder="crypt"):
        self.name = name
        self.folder = ROOT / "assets" / folder
        self.random = random.Random(seed)
        self.moss = 0.35
        #: Quanto dentro la faccia si misura l'ombra: di più dove c'è un rilievo a ridosso degli spigoli.
        self.inside = 0.12
        self.faces = {"stone": [], "glow": [], "glass": [], "pane": []}
        self.stack = [Matrix.Identity(4)]

    # --- posizione
    def at(self, x=0, y=0, z=0, rx=0, ry=0, rz=0, scale=1):
        """Da usare con `with`: ciò che segue è spostato, ruotato (gradi) e scalato."""
        turn = Euler([math.radians(a) for a in (rx, ry, rz)], "YXZ").to_matrix().to_4x4()
        s = scale if isinstance(scale, (tuple, list)) else (scale,) * 3
        return _Placed(self, Matrix.Translation((x, y, z)) @ turn @ Matrix.Diagonal((*s, 1)))

    def pick(self, colors, wobble=0.05):
        c = self.random.choice(colors)
        k = 1 + self.random.uniform(-wobble, wobble)
        return tuple(min(max(v * k, 0), 1) for v in c)

    # --- mattoni di base
    def shell(self, verts, faces, colors, layer="stone", center=None, keep=None):
        """Aggiunge un solido. Con `center` è convesso e ogni faccia si orienta da sola;
        altrimenti le facce hanno verso coerente e si controlla il volume."""
        verts = [Vector(v) for v in verts]
        flip = False
        if center is None:
            volume = 0.0
            for face in faces:
                for i in range(1, len(face) - 1):
                    volume += verts[face[0]].dot(verts[face[i]].cross(verts[face[i + 1]]))
            flip = volume < 0
        for k, face in enumerate(faces):
            points = [verts[i] for i in face]
            normal = (points[1] - points[0]).cross(points[2] - points[0])
            if normal.length < 1e-9 and len(points) > 3:
                normal = (points[2] - points[0]).cross(points[3] - points[0])
            turn = normal.dot(sum(points, Vector()) / len(points) - Vector(center)) < 0 if center is not None else flip
            if turn:
                points.reverse()
                normal = -normal
            if keep and normal.length > 0 and not keep(normal.normalized()):
                continue
            self.add(points, colors[k] if isinstance(colors, list) else colors, layer)

    def add(self, points, color, layer="stone"):
        m = self.stack[-1]
        points = [m @ Vector(p) for p in points]
        if m.determinant() < 0:
            points.reverse()
        self.faces[layer].append((points, color))

    def hexa(self, corners, color, bevel=0.07, edge=0.13, layer="stone", keep=None):
        """Pietra a sei facce smussata. corners[(sx, sy, sz)] con segni -1 e 1."""
        sizes = [
            sum((corners[(1, a, b)] - corners[(-1, a, b)]).length for a in (-1, 1) for b in (-1, 1)) / 4,
            sum((corners[(a, 1, b)] - corners[(a, -1, b)]).length for a in (-1, 1) for b in (-1, 1)) / 4,
            sum((corners[(a, b, 1)] - corners[(a, b, -1)]).length for a in (-1, 1) for b in (-1, 1)) / 4,
        ]
        inset = [1 - 2 * min(bevel, s * 0.3) / max(s, 1e-6) for s in sizes]
        verts = []
        for signs, full in CHAMFER[0]:
            t = [signs[k] * (1 if k == full else inset[k]) for k in range(3)]
            p = Vector()
            for (a, b, c), corner in corners.items():
                p += corner * ((1 + a * t[0]) * (1 + b * t[1]) * (1 + c * t[2]) / 8)
            verts.append(p)
        light = lighten(color, edge)
        center = sum(verts, Vector()) / len(verts)
        self.shell(verts, CHAMFER[1], [light if e else color for e in CHAMFER[2]], layer, center, keep)

    def box(self, center, size, color, bevel=0.07, edge=0.13, rough=0.0, layer="stone", keep=None, taper=1.0):
        """Blocco smussato; `rough` sposta a caso gli angoli, `taper` stringe la cima."""
        c, h = Vector(center), Vector(size) / 2
        corners = {}
        for a in (-1, 1):
            for b in (-1, 1):
                for d in (-1, 1):
                    k = taper if b > 0 else 1.0
                    p = c + Vector((a * h.x * k, b * h.y, d * h.z * k))
                    if rough:
                        p += Vector([self.random.uniform(-rough, rough) for _ in range(3)])
                    corners[(a, b, d)] = p
        self.hexa(corners, color, bevel, edge, layer, keep)

    def loft(self, rings, colors, caps=True, layer="stone", keep=None):
        """Unisce anelli con lo stesso numero di punti. colors: uno, oppure uno per fascia."""
        n = len(rings[0])
        verts = [p for ring in rings for p in ring]
        faces, tints = [], []
        for r in range(len(rings) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append([r * n + i, r * n + j, (r + 1) * n + j, (r + 1) * n + i])
                tint = colors[r] if isinstance(colors, list) else colors
                tints.append(tuple(v * (1 + 0.05 * math.sin(i * 12.9 + r * 7.3)) for v in tint))
        if caps:
            faces += [list(range(n))[::-1], list(range((len(rings) - 1) * n, len(rings) * n))]
            tints += [colors[0] if isinstance(colors, list) else colors, colors[-1] if isinstance(colors, list) else colors]
        self.shell(verts, faces, tints, layer, None, keep)

    def lathe(self, profile, colors, sides=8, center=(0, 0, 0), turn=0.5, squash=1.0, caps=True, layer="stone"):
        """Solido di rotazione verticale: profile = [(raggio, y)]."""
        rings = [[Vector((center[0] + r * math.cos(math.tau * (i + turn) / sides), center[1] + y,
                          center[2] + squash * r * math.sin(math.tau * (i + turn) / sides))) for i in range(sides)]
                 for r, y in profile]
        self.loft(rings, colors, caps, layer)

    def tube(self, path, radii, color, sides=6, layer="stone"):
        """Tubo lungo un percorso 3D."""
        path = [Vector(p) for p in path]
        radii = radii if isinstance(radii, (list, tuple)) else [radii] * len(path)
        rings, side = [], None
        for i, p in enumerate(path):
            along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if side is None:
                side = along.cross(Vector((0, 0, 1)) if abs(along.z) < 0.9 else Vector((1, 0, 0)))
            side = (side - along * side.dot(along)).normalized()
            other = along.cross(side)
            rings.append([p + (side * math.cos(math.tau * k / sides) + other * math.sin(math.tau * k / sides)) * radii[i]
                          for k in range(sides)])
        self.loft(rings, color, True, layer)

    def sweep(self, path, profile, color, z=0.0, closed=False):
        """Modanatura lungo un percorso nel piano XY: path = [(punto, normale)], profile = [(verso la normale, z)]."""
        rings = [[Vector((p[0] + n[0] * a, p[1] + n[1] * a, z + b)) for a, b in profile] for p, n in path]
        if closed:
            rings.append(rings[0])
        self.loft(rings, color, not closed)

    # --- muratura
    def masonry(self, x0, x1, y0, y1, front, depth=0.5, holes=(), colors=STONE, both=False, course=(0.62, 1.0), core=True,
                back=None, pale=0.06):
        """Muro di pietre irregolari. holes: funzioni (y basso, y alto) -> (sinistra, destra) o None."""
        rnd = self.random
        back = front - depth * 1.6 if back is None else back

        def spans(low, high, margin):
            free = [(x0, x1)]
            for hole in holes:
                cut = hole(low, high)
                if cut is None:
                    continue
                left, right = cut[0] - margin, cut[1] + margin
                free = [part for a, b in free for part in ((a, min(b, left)), (max(a, right), b)) if part[1] - part[0] > 0.02]
            return free

        if core:
            step, y = 0.35, y0
            while y < y1 - 1e-6:
                top = min(y + step, y1)
                for a, b in spans(y, top, 0.0):
                    lo, hi = back + (0.14 if both else 0.0), front - 0.12
                    self.box(((a + b) / 2, (y + top) / 2, (lo + hi) / 2), (b - a, top - y, hi - lo), MORTAR, 0.0001, 0)
                y = top
        y = y0
        while y < y1 - 0.05:
            tall = rnd.uniform(*course)
            if y1 - y - tall < course[0] * 0.7:
                tall = y1 - y
            for a, b in spans(y + 0.04, y + tall - 0.04, 0.05):
                x = a
                while x < b - 0.02:
                    wide = rnd.uniform(0.8, 2.3) * (0.8 + tall * 0.4)
                    if b - x - wide < 0.5:
                        wide = b - x
                    color = self.pick(PALE if rnd.random() < pale else colors, 0.07)
                    bump = rnd.uniform(-0.07, 0.09)
                    # Ogni tanto due pietre sottili al posto di una alta.
                    parts = [(y, tall)] if tall < 0.85 or rnd.random() < 0.75 else [(y, tall * 0.45), (y + tall * 0.45, tall * 0.55)]
                    for low, high in parts:
                        size = (wide - 0.06, high - 0.06, depth)
                        if size[0] < 0.08:
                            continue
                        self.box((x + wide / 2, low + high / 2, front - depth / 2 + bump), size, color, 0.08, 0.12, 0.025,
                                 keep=lambda n: n.z > -0.5)
                        if both:
                            self.box((x + wide / 2, low + high / 2, back + depth / 2 - bump), size, color, 0.08, 0.12, 0.025,
                                     keep=lambda n: n.z < 0.5)
                    x += wide
            y += tall

    # --- archi a sesto acuto
    def arch_stones(self, x, spring, width, rise, thick, z, depth, colors=PALE, stones=9, gap=0.04, skip=()):
        """Conci di un arco. thick: spessore verso l'esterno."""
        inner, outer = arch_path(width, rise, stones * 2), arch_path(width, rise, stones * 2)
        for i in range(stones * 2):
            if i in skip:
                continue
            corners = {}
            a, b = inner[i], outer[i + 1]
            if (i + 1) == stones or i == stones:
                pass
            for s, (p, n) in ((-1, a), (1, b)):
                if i < stones and s == 1 and i + 1 == stones or i >= stones and s == -1 and i == stones:
                    n = Vector((0, 1))
                along = (b[0] - a[0]).normalized() * gap / 2 * -s
                for t in (-1, 1):
                    q = p + n * (thick if t > 0 else 0) + along
                    for d in (-1, 1):
                        corners[(s, t, d)] = Vector((x + q.x, spring + q.y, z + d * depth / 2))
            self.hexa(corners, self.pick(colors, 0.08), 0.07, 0.14)

    def arch_rib(self, x, spring, width, rise, z, profile, color, steps=9):
        path = [((x + p.x, spring + p.y), n) for p, n in arch_path(width, rise, steps * 2)]
        self.sweep(path, profile, color, z)

    # --- ossa
    def skull(self, size, color=None, jaw=True, light=False):
        """Teschio KayKit alto `size`, centrato, che guarda verso la telecamera."""
        color = color or self.pick(BONE)
        for name in ("Head", "Jaw") if jaw else ("Head",):
            for points in skull_parts(light)[name]:
                shade = 1 + 0.06 * math.sin(points[0].x * 91 + points[0].y * 57)
                self.add([p * size for p in points], tuple(v * shade for v in color))

    def bone(self, a, b, r, color=None):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        self.tube([a - d * r * 1.2, a, a + d * r * 2.5, b - d * r * 2.5, b, b + d * r * 1.2],
                  [r * 0.9, r * 1.7, r * 0.85, r * 0.85, r * 1.7, r * 0.9], color or self.pick(BONE), 5)

    def candle(self, x, y, z, height, r=0.11, lit=True):
        self.lathe([(r * 1.5, 0), (r * 1.2, 0.05), (r, 0.12), (r * 0.95, height - 0.06), (r * 1.1, height)], self.pick(WAX), 6, (x, y, z))
        for k in range(2):
            t = self.random.uniform(0, math.tau)
            drip = self.random.uniform(0.2, 0.6) * height
            self.box((x + math.cos(t) * r, y + height - drip / 2, z + math.sin(t) * r), (0.05, drip, 0.05), self.pick(WAX), 0.02)
        if lit:
            self.lathe([(0.01, 0), (0.055, 0.08), (0.04, 0.17), (0.004, 0.32)], FLAME, 5, (x, y + height + 0.03, z), layer="glow")

    # --- fine
    def build(self, ground=True):
        """Crea gli oggetti Blender con l'occlusione nei colori e li esporta in un GLB."""
        for item in list(bpy.data.objects):
            bpy.data.objects.remove(item)
        solid = [f for f in self.faces["stone"]]
        points, polygons = [], []
        for face, _ in solid:
            polygons.append(list(range(len(points), len(points) + len(face))))
            points += face
        if ground:
            polygons.append(list(range(len(points), len(points) + 4)))
            points += [Vector(p) for p in ((-60, -0.02, -60), (-60, -0.02, 60), (60, -0.02, 60), (60, -0.02, -60))]
        tree = BVHTree.FromPolygons(points, polygons)
        rays = _hemisphere(18)
        count = 0
        for layer, faces in self.faces.items():
            if not faces:
                continue
            mesh = bpy.data.meshes.new(f"{self.name}_{layer}")
            verts, polys, colors = [], [], []
            for face, color in faces:
                normal = _normal(face)
                middle = sum(face, Vector()) / len(face)
                polys.append(list(range(len(verts), len(verts) + len(face))))
                if layer == "stone":
                    color = _weather(color, middle, normal, self.moss)
                for p in face:
                    # Blender ha z in alto e y verso il fondo.
                    verts.append((p.x, -p.z, p.y))
                    shade = 1.0 if layer != "stone" else _open_sky(tree, p.lerp(middle, self.inside), normal, rays)
                    c = mix(tuple(v * 0.22 for v in mix(color, (0.12, 0.08, 0.3), 0.3)), color, shade)
                    colors.append((*[min(max(v, 0), 1) for v in c], 1.0))
            mesh.from_pydata(verts, [], polys)
            attribute = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
            attribute.data.foreach_set("color", [v for c in colors for v in c])
            mesh.color_attributes.active_color = attribute
            mesh.color_attributes.render_color_index = 0
            work = bmesh.new()
            work.from_mesh(mesh)
            bmesh.ops.triangulate(work, faces=[f for f in work.faces if len(f.verts) > 4])
            work.to_mesh(mesh)
            work.free()
            mesh.materials.append(_material(layer))
            mesh.calc_loop_triangles()
            count += len(mesh.loop_triangles)
            bpy.context.scene.collection.objects.link(bpy.data.objects.new(f"{self.name}_{layer}", mesh))
        self.folder.mkdir(parents=True, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=str(self.folder / f"{self.name}.glb"), export_animations=False,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_texcoords=False)
        box = [(min(p[k] for f in self.faces.values() for q, _ in f for p in q), max(p[k] for f in self.faces.values() for q, _ in f for p in q)) for k in range(3)]
        print(f"PEZZO {self.name}: {count} triangoli, " + " ".join(f"{n}[{a:.1f},{b:.1f}]" for n, (a, b) in zip("xyz", box)))


class _Placed:
    def __init__(self, piece, matrix):
        self.piece, self.matrix = piece, matrix

    def __enter__(self):
        self.piece.stack.append(self.piece.stack[-1] @ self.matrix)

    def __exit__(self, *_):
        self.piece.stack.pop()


def arch_path(width, rise, steps):
    """Punti e normali (verso l'esterno) da sinistra a destra, con la punta al centro. steps pari."""
    a = width / 2
    d = max((rise * rise - a * a) / (2 * a), 0.0)
    r = a + d
    top = math.atan2(rise, d) if d > 0 else math.pi / 2
    flat = min(rise / a, 1.0)  # più basso di un mezzo cerchio: arco ribassato
    half = []
    for i in range(steps // 2 + 1):
        t = top * i / (steps // 2)
        half.append((Vector((-d + r * math.cos(t), flat * r * math.sin(t))), Vector((flat * math.cos(t), math.sin(t))).normalized()))
    left = [(Vector((-p.x, p.y)), Vector((-n.x, n.y))) for p, n in half]
    return left + half[::-1][1:]


def opening(x, bottom, spring, width, rise):
    """Foro con arco acuto per masonry()."""
    a = width / 2
    d = max((rise * rise - a * a) / (2 * a), 0.0)
    r = a + d

    def hole(low, high):
        if high <= bottom or low >= spring + rise:
            return None
        y = max(low - spring, 0.0)
        half = math.sqrt(max(r * r - y * y, 0.0)) - d
        return (x - half, x + half) if half > 0.02 else None
    return hole


def round_hole(x, y, r):
    def hole(low, high):
        near = min(max(y, low), high) - y
        if abs(near) >= r:
            return None
        half = math.sqrt(r * r - near * near)
        return (x - half, x + half)
    return hole


def _normal(face):
    n = Vector()
    for i in range(len(face)):
        a, b = face[i], face[(i + 1) % len(face)]
        n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
    return n.normalized() if n.length > 1e-12 else Vector((0, 1, 0))


def _weather(color, at, normal, moss):
    """Macchie larghe di tono e muschio sulle facce rivolte in alto; solo sulla pietra (colori freddi)."""
    if color[0] - color[2] > 0.06:
        return color
    stain = noise.noise(at * 0.33)
    color = mix(color, (0.34, 0.27, 0.42) if stain > 0 else (0.30, 0.40, 0.44), min(abs(stain) * 0.7, 0.4))
    damp = noise.noise(at * 0.55 + Vector((7, 3, 1))) + 0.35 * max(normal.y, 0) - 0.12 * max(at.y, 0) / 4
    if normal.y > -0.3 and damp > 1 - moss * 2:
        color = mix(color, MOSS, min((damp - 1 + moss * 2) * 2.2, 0.75))
    return color


def _hemisphere(n):
    rays = []
    for i in range(n):
        u, t = (i + 0.5) / n, i * 2.399963
        r = math.sqrt(u)
        rays.append((r * math.cos(t), r * math.sin(t), math.sqrt(1 - u)))
    return rays


def _open_sky(tree, point, normal, rays, far=1.8):
    side = normal.orthogonal().normalized()
    other = normal.cross(side)
    start = point + normal * 0.015
    light = 0.0
    for a, b, c in rays:
        hit = tree.ray_cast(start, side * a + other * b + normal * c, far)
        light += 1.0 if hit[0] is None else (hit[3] / far) ** 0.7
    return light / len(rays)


_skull = {}


def skull_parts(light=False):
    """Facce di testa e mandibola dello scheletro KayKit, centrate e alte 1. light: meno facce, per i mucchi."""
    if light not in _skull:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(SKELETON))
        new = set(bpy.data.objects) - before
        parts = {}
        for part in ("Head", "Jaw"):
            obj = next(o for o in new if o.name.startswith(f"Skeleton_Minion_{part}"))
            work = bmesh.new()
            work.from_mesh(obj.data)
            bmesh.ops.remove_doubles(work, verts=work.verts, dist=0.0005)
            work.to_mesh(obj.data)
            work.free()
            if light:
                thin = obj.modifiers.new("thin", "DECIMATE")
                thin.ratio = 0.3
            mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
            parts[part] = [[Vector((v.x, v.z - 1.70, -v.y)) for v in (mesh.vertices[i].co for i in face.vertices)]
                           for face in mesh.polygons]
        for obj in new:
            bpy.data.objects.remove(obj)
        _skull[light] = parts
    return _skull[light]


def _material(layer):
    name = f"crypt_{layer}"
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)
