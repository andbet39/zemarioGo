"""Gli scheletri dell'orda: i modelli KayKit con tutti i pezzi fusi in uno, perché in campo ce ne sono molti insieme.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_arena_horde.py

Gli occhi restano a parte: brillano. L'immagine dei colori non viaggia nel file, è quella del pacchetto.
"""
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from puppet_kit import export  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
for name, source in (("minion", "Skeleton_Minion"), ("runner", "Skeleton_Rogue")):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / f"KayKit_Skeletons_1.1_FREE/characters/gltf/{source}.glb"))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for o in [o for o in bpy.data.objects if o.name.startswith("Icosphere")]:
        bpy.data.objects.remove(o)
    parts = [o for o in bpy.data.objects if o.type == "MESH"]
    eyes = [o for o in parts if o.name.endswith("_Eyes")]
    body = [o for o in parts if o not in eyes]
    print("PEZZI", name, [(o.name, o.parent_type, o.parent_bone, len(o.vertex_groups)) for o in parts])
    for o in body:
        if o.parent_type == "BONE":
            # Cappuccio e mantello sono appesi a un osso: diventano parte del corpo, che segue quell'osso.
            bone, at = o.parent_bone, o.matrix_world.copy()
            o.parent_type, o.parent, o.matrix_world = "OBJECT", rig, at
            o.vertex_groups.new(name=bone).add(range(len(o.data.vertices)), 1.0, "REPLACE")
    bpy.ops.object.select_all(action="DESELECT")
    for o in body:
        o.select_set(True)
    bpy.context.view_layer.objects.active = body[0]
    bpy.ops.object.join()
    whole = bpy.context.object
    whole.name = "Mob_Body"
    less = whole.modifiers.new("Less", "DECIMATE")
    less.ratio = 0.55
    whole.modifiers.move(len(whole.modifiers) - 1, 0)
    bpy.ops.object.modifier_apply(modifier=less.name)
    whole.data.materials.clear()
    whole.data.materials.append(bpy.data.materials.new("mob"))
    eyes[0].name = "Mob_Eyes"
    eyes[0].data.materials.clear()
    eyes[0].data.materials.append(bpy.data.materials.new("eyes"))
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    for o in (whole, eyes[0]):
        print(f"PEZZO {name} {o.name}: {sum(len(p.vertices) - 2 for p in o.data.polygons)} triangoli")
    export(ROOT / f"assets/arena/{name}.glb", export_texcoords=True, export_animations=False)
