"""Foto di prova dei pezzi: $BLENDER -b --factory-startup --python tools/blender/preview.py -- uscita.png pezzo [pezzo…]"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
out, *names = sys.argv[sys.argv.index("--") + 1:]
for item in list(bpy.data.objects):
    bpy.data.objects.remove(item)
x, tall, count = 0.0, 0.0, 0
for name in names:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(next(ROOT.glob(f"assets/*/{name}.glb"))))
    new = [o for o in bpy.data.objects if o not in before]
    points = [o.matrix_world @ Vector(c) for o in new for c in o.bound_box if o.type == "MESH"]
    low, high = min(p.x for p in points), max(p.x for p in points)
    base = min(p.z for p in points)
    for o in new:
        if o.parent is None:
            o.location.x += x - low
            o.location.z -= base
    x += high - low + 0.6
    tall = max(tall, max(p.z for p in points) - base)
scene = bpy.context.scene
camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(camera)
scene.camera = camera
scene.render.resolution_x, scene.render.resolution_y = 1400, 800
camera.data.angle = math.radians(30)
far = max(x * 1.95, tall * 3.4) * 1.02 + 1
camera.location = (x / 2 + far * 0.18, -far, tall / 2 + far * 0.13)
camera.rotation_euler = (Vector((x / 2, 0, tall / 2)) - camera.location).to_track_quat("-Z", "Y").to_euler()
scene.render.engine = "BLENDER_WORKBENCH"
shading = scene.display.shading
shading.light, shading.color_type, shading.show_shadows = "STUDIO", "VERTEX", True
shading.background_type, shading.background_color = "VIEWPORT", (0.25, 0.22, 0.32)
scene.view_settings.view_transform = "Standard"
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
