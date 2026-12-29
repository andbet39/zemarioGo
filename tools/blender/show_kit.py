"""Mostra i pezzi della cripta nel Blender aperto, nelle raccolte "Cripta" e "Mondo", in file ordinate.

Da eseguire dentro Blender (anche via mcp-for-blender):
    exec(compile(open(PERCORSO).read(), PERCORSO, "exec"), {"__file__": PERCORSO, "names": ["pier"]})
Senza `names` ricarica tutto. Tocca solo quelle raccolte; la fonte dei pezzi restano make_crypt.py e make_world.py.
"""
from pathlib import Path

import bpy
from mathutils import Vector

ASSETS = Path(__file__).resolve().parents[2] / "assets"
ROW = 60.0


def material(layer):
    name = f"cripta_{layer}"
    found = bpy.data.materials.get(name)
    if found:
        return found
    found = bpy.data.materials.new(name)
    found.use_nodes = True
    tree = found.node_tree
    tree.nodes.clear()
    paint = tree.nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Color"
    # I colori sono salvati come si vedono a schermo: lo shader del gioco fa la stessa conversione.
    gamma = tree.nodes.new("ShaderNodeGamma")
    gamma.inputs[1].default_value = 2.2
    tree.links.new(paint.outputs[0], gamma.inputs[0])
    out = tree.nodes.new("ShaderNodeOutputMaterial")
    if layer == "stone":
        skin = tree.nodes.new("ShaderNodeBsdfPrincipled")
        skin.inputs["Roughness"].default_value = 0.92
        tree.links.new(gamma.outputs[0], skin.inputs["Base Color"])
    else:
        skin = tree.nodes.new("ShaderNodeEmission")
        skin.inputs["Strength"].default_value = 4.0 if layer == "glow" else 1.0
        tree.links.new(gamma.outputs[0], skin.inputs["Color"])
    tree.links.new(skin.outputs[0], out.inputs["Surface"])
    return found


def show(folder, label, start, wanted=None):
    collection = bpy.data.collections.get(label)
    if collection is None:
        collection = bpy.data.collections.new(label)
        bpy.context.scene.collection.children.link(collection)
    for path in sorted((ASSETS / folder).glob("*.glb")):
        name = path.stem
        if wanted and name not in wanted:
            continue
        old = collection.objects.get(name)
        if old:
            for part in [*old.children, old]:
                bpy.data.objects.remove(part)
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(path))
        root = bpy.data.objects.new(name, None)
        root.empty_display_size = 0.5
        collection.objects.link(root)
        for part in [o for o in bpy.data.objects if o not in before and o is not root]:
            for home in list(part.users_collection):
                home.objects.unlink(part)
            collection.objects.link(part)
            part.parent = root
            for slot in part.material_slots:
                slot.material = material(part.name.split(".")[0].rsplit("_", 1)[-1])
            part.select_set(False)
    x, y = 0.0, start
    bpy.context.view_layer.update()
    for root in sorted((o for o in collection.objects if o.parent is None), key=lambda o: o.name):
        corners = [Vector(c) for part in root.children for c in part.bound_box]
        low, high = min(c.x for c in corners), max(c.x for c in corners)
        if x > 0 and x + high - low > ROW:
            x, y = 0.0, y + 20.0
        root.location = (x - low, y, -min(c.z for c in corners))
        x += high - low + 2.0
    print(label + ":", ", ".join(sorted(o.name for o in collection.objects if o.parent is None)))


show("crypt", "Cripta", 14.0, globals().get("names"))
show("world", "Mondo", 100.0, globals().get("names"))
