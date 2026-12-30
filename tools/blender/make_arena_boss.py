"""Il Divoratore di Soli: corpo, scheletro e animazioni, in un file solo.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_arena_boss.py [-- corpo]
     Con `corpo` esporta solo il modello fermo.

Il colore dei vertici è scritto come sullo schermo; l'alfa dice quanto il punto è freddo: 0 è brace viva.
"""
import math
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import devourer  # noqa: E402
import devourer_moves  # noqa: E402
from puppet_kit import Puppet, export  # noqa: E402
from sculpt_kit import occlusion  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/arena"
MOST = 30000


def to_srgb(x):
    x = min(max(x, 0.0), 1.0)
    return x * 12.92 if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055


def item(name, shapes, rig, raw=False, angle=40):
    """Unisce le forme in una rete legata allo scheletro."""
    v, f, c, w = [], [], [], []
    for s in shapes:
        n = len(v)
        v += s.v
        f += [tuple(i + n for i in x) for x in s.f]
        heats = getattr(s, "heats", None) or [getattr(s, "heat", 0.0)] * len(s.v)
        c += [(*q, 1.0) if raw else (*(to_srgb(k) for k in q), 1.0 - h) for q, h in zip(s.c, heats)]
        w += s.w
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(v, [], f)
    mesh.update()
    colors = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    colors.data.foreach_set("color", [x for q in c for x in q])
    mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
    mesh.shade_smooth()
    mesh.set_sharp_from_angle(angle=math.radians(angle))
    o = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(o)
    groups = {}
    for i, x in enumerate(w):
        for bone, k in x.items():
            if k > 0.001:
                if bone not in groups:
                    groups[bone] = o.vertex_groups.new(name=bone)
                groups[bone].add([i], k, "REPLACE")
    o.parent = rig
    o.modifiers.new("Armature", "ARMATURE").object = rig
    return o


def triangles(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = devourer.skeleton()
    parts = devourer.body()
    occlusion([s for shapes in parts.values() for s in shapes], far=0.8, n=20, floor=0.40)
    items = [item(f"Boss_{name}", shapes, rig) for name, shapes in parts.items()]
    items.append(item("Boss_Sun", devourer.sun(), rig))
    items.append(item("Boss_Flame", devourer.flame_mane(), rig, raw=True))
    count = sum(map(triangles, items))
    print(f"PEZZO boss: {count} triangoli")
    if count > MOST:
        for o in items[:1]:
            bpy.context.view_layer.objects.active = o
            less = o.modifiers.new("Less", "DECIMATE")
            less.ratio = 1 - (count - MOST) / triangles(o)
            o.modifiers.move(len(o.modifiers) - 1, 0)
            bpy.ops.object.modifier_apply(modifier=less.name)
        print(f"PEZZO boss: ora {sum(map(triangles, items))}")
    for o in items:
        o.data.color_attributes.active_color = o.data.color_attributes["Color"]
        o.data.color_attributes.render_color_index = 0
    if "corpo" not in sys.argv:
        devourer_moves.write(Puppet(rig, **devourer_moves.STANCE))
    OUT.mkdir(parents=True, exist_ok=True)
    export(OUT / "devourer.glb", export_vertex_color="ACTIVE", export_all_vertex_colors=False)


main()
