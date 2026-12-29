"""Oggetti che mancano nei pacchetti KayKit, costruiti con le loro stesse regole.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_props.py

Regole di stile, misurate su axe_2handed e sword_2handed: circa 500 triangoli, spigoli netti
tra facce lisce, nessuna texture propria. Il colore è una sfumatura della tavolozza
knight_texture.png: chiara in alto, scura in basso.
"""
import math
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[2]
PALETTE = ROOT / "KayKit_Adventurers_2.0_FREE/Assets/gltf/knight_texture.png"
OUT = ROOT / "assets/props"

# Caselle della tavolozza (8 colonne x 4 righe): colonna, riga dall'alto.
STEEL = (3, 1)
IRON = (7, 1)
GOLD = (4, 1)
WOOD = (5, 1)
LEATHER = (6, 1)
ROSE = (0, 1)


class Builder:
    def __init__(self):
        self.verts, self.faces, self.uvs = [], [], []

    def loft(self, rings, cell, light=0.2, dark=0.8):
        """Unisce anelli di punti (stesso numero) e chiude le due estremità.
        light e dark: tratto della sfumatura usato, da 0 (chiaro) a 1 (scuro)."""
        points = [p for ring in rings for p in ring]
        low, high = min(p[2] for p in points), max(p[2] for p in points)
        base, n = len(self.verts), len(rings[0])
        self.verts += points
        faces = [tuple(range(n))[::-1], tuple(range((len(rings) - 1) * n, len(rings) * n))]
        for r in range(len(rings) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append((r * n + i, r * n + j, (r + 1) * n + j, (r + 1) * n + i))
        for face in faces:
            self.faces.append(tuple(base + i for i in face))
            for i in face:
                down = (high - points[i][2]) / (high - low)
                v = (cell[1] + light + (dark - light) * down) / 4
                self.uvs.append(((cell[0] + 0.5) / 8, 1 - v))

    def rod(self, stations, cell, sides=8, **shade):
        """Solido verticale: stazioni (z, raggio)."""
        turn = math.pi / sides
        self.loft([[(r * math.cos(turn + math.tau * i / sides), r * math.sin(turn + math.tau * i / sides), z)
                    for i in range(sides)] for z, r in stations], cell, **shade)

    def block(self, z, stations, cell, bevel=0.3, **shade):
        """Solido lungo X a sezione rettangolare smussata: stazioni (x, mezza profondità, mezza altezza)."""
        rings = []
        for x, d, h in stations:
            b = bevel * min(d, h)
            rings.append([(x, y, z + k) for y, k in [
                (d, h - b), (d - b, h), (b - d, h), (-d, h - b),
                (-d, b - h), (b - d, -h), (d - b, -h), (d, b - h)]])
        self.loft(rings, cell, **shade)

    def build(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        for loop, uv in zip(layer.data, self.uvs):
            loop.uv = uv
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        mesh.materials.append(palette_material())
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        bm.to_mesh(mesh)
        bm.free()
        mesh.shade_smooth()
        mesh.set_sharp_from_angle(angle=math.radians(35))
        return obj


def palette_material():
    material = bpy.data.materials.get("kaykit_palette")
    if material:
        return material
    material = bpy.data.materials.new("kaykit_palette")
    material.use_nodes = True
    tree = material.node_tree
    surface = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    surface.inputs["Metallic"].default_value = 0.0
    surface.inputs["Roughness"].default_value = 0.5
    image = tree.nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(str(PALETTE), check_existing=True)
    tree.links.new(image.outputs["Color"], surface.inputs["Base Color"])
    return material


def hammer():
    """Martello a due mani. Impugnatura all'origine e ingombro come axe_2handed."""
    b = Builder()
    z = 0.92
    # Manico, svasato in fondo come quello dell'ascia.
    b.rod([(-0.43, 0.075), (-0.40, 0.095), (-0.33, 0.09), (-0.12, 0.06), (0.6, 0.06), (1.2, 0.06)], WOOD)
    # Fasciature e ghiera.
    for low in (0.12, 0.24):
        b.rod([(low, 0.075), (low + 0.03, 0.095), (low + 0.08, 0.09), (low + 0.11, 0.07)], LEATHER)
    b.rod([(0.47, 0.075), (0.52, 0.105), (0.62, 0.125), (0.67, 0.115)], GOLD)
    # Testa: blocco centrale, due mazze svasate con le facce di ferro.
    b.block(z, [(-0.27, 0.165, 0.185), (0.27, 0.165, 0.185)], STEEL)
    for side in (-1, 1):
        b.block(z, [(side * x, d, h) for x, d, h in [
            (0.19, 0.185, 0.205), (0.24, 0.225, 0.25), (0.45, 0.25, 0.285), (0.47, 0.25, 0.285)]], STEEL,
            light=0.1, dark=0.75)
        b.block(z, [(side * x, d, h) for x, d, h in [
            (0.46, 0.215, 0.25), (0.53, 0.215, 0.25), (0.565, 0.175, 0.21)]], IRON, light=0.1, dark=0.7)
    # Fascia d'oro al centro e puntale.
    b.block(z, [(-0.085, 0.20, 0.225), (0.085, 0.20, 0.225)], GOLD, light=0.25, dark=0.95)
    b.rod([(1.13, 0.11), (1.2, 0.11), (1.27, 0.06)], IRON, light=0.1, dark=0.5)
    return b.build("hammer")


def heart():
    """Cuore largo 0,6 con l'origine al centro. Rosa e non rosso acceso, che è riservato al mantello."""
    outline = []
    for i in range(20):
        t = math.tau * (i + 0.5) / 20
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        outline.append((x / 54, (z + 2.5) / 54))
    b = Builder()
    b.loft([[(x * k, y, z * k) for x, z in outline] for y, k in
            ((-0.15, 0.55), (-0.11, 0.85), (-0.04, 1.0), (0.04, 1.0), (0.11, 0.85), (0.15, 0.55))],
           ROSE, light=0.02, dark=0.3)
    return b.build("heart")


def export(obj):
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{obj.name}.glb"), use_selection=True, export_animations=False)
    obj.data.calc_loop_triangles()
    print(f"{obj.name}: {len(obj.data.loop_triangles)} triangoli, ingombro {tuple(round(v, 2) for v in obj.dimensions)}")


if __name__ == "__main__":
    for old in list(bpy.data.objects):
        bpy.data.objects.remove(old)
    for prop in (hammer, heart):
        export(prop())
