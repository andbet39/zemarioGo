"""Animazioni di attacco per lo scheletro Rig_Medium dei pacchetti KayKit.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_attacks.py

Le pose sono descritte da ciò che si vede: dove sta la mano destra, dove punta l'arma, quanto si
piega il busto. Gli angoli delle ossa si calcolano da lì. Le gambe non hanno tracce, così il gioco
può farle correre sotto l'attacco. Inizio e fine coincidono con la posa di riposo Idle_A.

Spazio dello scheletro: il personaggio guarda verso -Y, la sua destra è -X, l'alto è +Z.
"""
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Quaternion, Vector

ROOT = Path(__file__).resolve().parents[2]
KNIGHT = ROOT / "KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb"
GENERAL = ROOT / "KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_General.glb"
OUT = ROOT / "assets/animations"
FPS = 60
BONES = ["spine", "chest", "head"] + [f"{b}.{s}" for s in "lr" for b in ("upperarm", "lowerarm", "wrist", "hand")]


def pose(hand=None, weapon=None, bend=0, twist=0, look=0, turn=0, grip=None, elbow=(-0.6, 0.5, -0.6), shield=None, sit=None, kneel=False):
    """hand: mano destra (senza, resta a riposo). weapon: direzione dell'arma. bend: busto in avanti, twist: busto verso destra.
    look e turn: lo stesso per la testa. grip: distanza della mano sinistra lungo il manico, se lo impugna.
    kneel: un ginocchio a terra; il modello va abbassato di 0.22.
    sit: apertura delle ginocchia, per chi sta seduto: le cosce vanno in avanti, gli stinchi in giù.
    shield: posizione e direzione verso l'alto dello scudo nella mano sinistra, rivolto in avanti."""
    return dict(hand=hand, weapon=weapon, bend=bend, twist=twist, look=look, turn=turn, grip=grip, elbow=elbow,
                shield=shield, sit=sit, kneel=kneel)


LEGS = [f"{b}.{s}" for s in "lr" for b in ("upperleg", "lowerleg", "foot")]


GUARD = pose(shield=((0.06, -0.52, 0.95), (0, 0, 1)))


# clip -> durata in secondi e pose per istante (frazione della durata). None: posa di riposo.
CLIPS = {
    "Attack_Sword": (0.35, {
        0.0: None,
        0.20: pose((-0.60, 0.22, 1.35), (-0.3, 0.75, 0.6), bend=-8, twist=45, turn=10),
        0.35: pose((-0.22, -0.66, 1.05), (-0.25, -1, 0.1), bend=14, twist=-5, look=6),
        0.60: pose((0.30, -0.46, 0.72), (0.75, -0.55, -0.35), bend=18, twist=-40, look=6, turn=-10),
        1.0: None,
    }),
    "Attack_Hammer": (0.70, {
        0.0: None,
        0.30: pose((-0.48, 0.02, 1.62), (-0.1, 0.75, 0.65), bend=-18, twist=30, look=-10, grip=-0.26,
                   elbow=(-0.8, -0.4, 0.0)),
        0.42: pose((-0.46, -0.42, 1.55), (-0.1, -0.5, 0.85), bend=8, twist=15, look=0, grip=-0.26,
                   elbow=(-0.8, -0.2, -0.3)),
        0.55: pose((-0.16, -0.66, 0.58), (0.0, -1, -0.20), bend=46, twist=5, look=18, grip=-0.26),
        0.80: pose((-0.16, -0.65, 0.57), (0.0, -1, -0.21), bend=47, twist=5, look=18, grip=-0.26),
        1.0: None,
    }),
    "Attack_Warrior": (1.00, {
        0.0: None,
        0.15: pose((-0.40, 0.62, 1.44), (0.05, 0.35, 0.95), bend=-24, twist=46, look=-8, elbow=(-0.8, -0.3, 0.0)),
        0.50: pose((-0.40, 0.65, 1.45), (0.05, 0.42, 0.92), bend=-27, twist=49, look=-8, elbow=(-0.8, -0.3, 0.0)),
        0.55: pose((-0.48, -0.45, 1.45), (-0.1, -0.6, 0.8), bend=12, twist=12, look=4, elbow=(-0.8, -0.2, -0.3)),
        0.60: pose((-0.25, -0.80, 0.46), (0.0, -1, -0.12), bend=52, twist=-12, look=20),
        0.85: pose((-0.25, -0.80, 0.44), (0.0, -1, -0.14), bend=53, twist=-12, look=20),
        1.0: None,
    }),
    # Il bastone del Mago: per il dardo si carica indietro e affonda in avanti, puntato sul bersaglio.
    "Attack_Dart": (0.45, {
        0.0: None,
        0.18: pose((-0.56, 0.16, 1.20), (-0.15, 0.30, 0.95), bend=-10, twist=36, turn=8),
        0.33: pose((-0.22, -0.72, 1.12), (0.02, -0.80, 0.60), bend=16, twist=-10, look=4),
        0.58: pose((-0.20, -0.70, 1.08), (0.04, -0.76, 0.65), bend=14, twist=-12, look=4),
        1.0: None,
    }),
    # Per il lume si raccoglie e poi lo alza al cielo, guardandolo.
    "Attack_Lume": (0.60, {
        0.0: None,
        0.20: pose((-0.42, -0.34, 0.74), (0.0, -0.25, 0.97), bend=20, twist=8, look=16),
        0.42: pose((-0.40, -0.44, 1.72), (0.0, -0.28, 0.96), bend=-12, twist=-6, look=-20),
        0.72: pose((-0.40, -0.42, 1.70), (0.0, -0.24, 0.97), bend=-11, twist=-6, look=-18),
        1.0: None,
    }),
    # Scudo davanti al corpo: di lato si deve vedere che è protetto.
    # Un piccolo assestamento: l'esportazione scarta le ossa che non si muovono affatto.
    "Guard": (0.20, {0.0: pose(shield=((0.10, -0.46, 0.90), (0, 0.05, 1))), 1.0: GUARD}),
    "Block": (0.35, {
        0.0: GUARD,
        0.25: pose(bend=-8, look=-4, shield=((0.04, -0.62, 1.22), (0, 0.25, 1))),
        0.55: pose(bend=-6, look=-3, shield=((0.04, -0.60, 1.18), (0, 0.2, 1))),
        1.0: GUARD,
    }),
}

# In un file a parte: qui si muovono anche le gambe, che gli attacchi devono lasciare libere.
POSES = {
    # Il re addormentato sul trono: testa china, respiro lento.
    "Throne": (4.00, {
        0.0: pose((-0.62, -0.42, 0.92), (0, -1, 0.1), bend=10, look=34, turn=6, sit=0.30, elbow=(-0.8, 0.4, -0.3)),
        0.50: pose((-0.63, -0.42, 0.93), (0, -1, 0.12), bend=7, look=31, turn=7, sit=0.32, elbow=(-0.8, 0.4, -0.3)),
        1.0: pose((-0.62, -0.42, 0.92), (0, -1, 0.1), bend=10, look=34, turn=6, sit=0.30, elbow=(-0.8, 0.4, -0.3)),
    }),
    # Il guardiano sfinito: un ginocchio a terra, appoggiato al bastone, il cappello che nasconde il viso.
    "Kneel": (2.40, {
        0.0: pose((-0.30, -0.56, 0.98), (0.02, 0.10, 1), bend=24, look=26, twist=-6, kneel=True),
        0.50: pose((-0.30, -0.56, 0.96), (0.02, 0.12, 1), bend=29, look=31, twist=-6, kneel=True),
        1.0: pose((-0.30, -0.56, 0.98), (0.02, 0.10, 1), bend=24, look=26, twist=-6, kneel=True),
    }),
}


class Rig:
    def __init__(self, armature, rest_pose):
        self.armature = armature
        self.bones = armature.data.bones
        self.rest_pose = rest_pose

    def local(self, name):
        """Trasformazione a riposo dell'osso rispetto al genitore."""
        bone = self.bones[name]
        return bone.parent.matrix_local.inverted() @ bone.matrix_local

    def solve(self, p):
        """Rotazioni locali delle ossa per la posa `p`."""
        result = {name: q.copy() for name, q in self.rest_pose.items()}
        if p is None:
            return result
        world = {"hips": self.bones["hips"].matrix_local.copy()}

        def aim(name, rotation):
            """Porta l'osso alla rotazione voluta nello spazio dello scheletro."""
            base = world[self.bones[name].parent.name] @ self.local(name)
            result[name] = base.to_quaternion().inverted() @ rotation
            world[name] = Matrix.Translation(base.translation) @ rotation.to_matrix().to_4x4()

        def torso(name, bend, twist):
            turn = Quaternion((0, 0, 1), math.radians(-twist)) @ Quaternion((1, 0, 0), math.radians(bend))
            aim(name, turn @ self.bones[name].matrix_local.to_quaternion())

        torso("spine", p["bend"] * 0.6, p["twist"] * 0.5)
        torso("chest", p["bend"], p["twist"])
        torso("head", p["look"], p["turn"])
        if p["sit"] is not None:
            for side, s in (("l", 1), ("r", -1)):
                for name, way in ((f"upperleg.{side}", (s * p["sit"], -1, 0.05)), (f"lowerleg.{side}", (0, -0.08, -1)), (f"foot.{side}", (0, -1, -0.35))):
                    base = (world[self.bones[name].parent.name] @ self.local(name)).to_quaternion()
                    aim(name, (base @ Vector((0, 1, 0))).rotation_difference(Vector(way)) @ base)
        if p["kneel"]:
            for name, way in (("upperleg.l", (0.12, -1, -0.05)), ("lowerleg.l", (0, -0.05, -1)), ("foot.l", (0.05, -1, -0.3)),
                              ("upperleg.r", (-0.08, 0.05, -1)), ("lowerleg.r", (0, 1, 0.02)), ("foot.r", (0, 0.35, -1))):
                base = (world[self.bones[name].parent.name] @ self.local(name)).to_quaternion()
                aim(name, (base @ Vector((0, 1, 0))).rotation_difference(Vector(way)) @ base)
        if p["shield"] is not None:
            at, up = (Vector(v) for v in p["shield"])
            # Lo scudo è legato all'avambraccio: guarda avanti quando il braccio passa davanti al petto.
            self.arm("l", at, up.normalized(), Vector((0.8, -0.2, -0.5)), world, aim, along=Vector((-1, 0, 0)))
        if p["hand"] is None:
            return result
        hand, weapon = Vector(p["hand"]), Vector(p["weapon"]).normalized()
        self.arm("r", hand, weapon, Vector(p["elbow"]), world, aim)
        if p["grip"] is not None:
            self.arm("l", hand + weapon * p["grip"], weapon, Vector((0.6, 0.3, -0.7)), world, aim)
        return result

    def arm(self, side, slot, weapon, pole, world, aim, along=None):
        """along: direzione della mano; senza, segue l'avambraccio."""
        upper, lower, wrist, hand = (f"{b}.{side}" for b in ("upperarm", "lowerarm", "wrist", "hand"))
        shoulder = (world["chest"] @ self.local(upper)).translation
        long_a, long_b = self.bones[upper].length, (self.local(wrist).translation).length
        rest = self.bones[wrist].matrix_local
        offset = rest.inverted() @ self.bones[f"handslot.{side}"].matrix_local.translation
        rest_arm = rest.col[1].to_3d().normalized()
        rest_frame = frame(rest_arm, Vector((0, -1, 0)))
        arm_axis = along or (slot - shoulder).normalized()
        for _ in range(20):
            turn = (frame(arm_axis, weapon) @ rest_frame.inverted()).to_quaternion()
            wrist_rotation = turn @ rest.to_quaternion()
            goal = slot - wrist_rotation @ offset
            reach = goal - shoulder
            distance = min(max(reach.length, 0.08), (long_a + long_b) * 0.995)
            direction = reach.normalized()
            near = (long_a ** 2 - long_b ** 2 + distance ** 2) / (2 * distance)
            side_way = (pole - direction * pole.dot(direction)).normalized()
            elbow = shoulder + direction * near + side_way * math.sqrt(max(long_a ** 2 - near ** 2, 0))
            end = shoulder + direction * distance
            arm_axis = along or (end - elbow).normalized()
        if reach.length > distance + 0.02:
            print(f"  {side}: la mano arriva a {(reach.length - distance):.2f} dal punto voluto")
        for name, way in ((upper, elbow - shoulder), (lower, end - elbow)):
            base = (world[self.bones[name].parent.name] @ self.local(name)).to_quaternion()
            aim(name, (base @ Vector((0, 1, 0))).rotation_difference(way) @ base)
        aim(wrist, wrist_rotation)
        aim(hand, (world[wrist] @ self.local(hand)).to_quaternion())


def frame(arm_axis, weapon):
    """Terna con l'arma come primo asse e il braccio il più possibile lungo arm_axis."""
    across = weapon.cross(arm_axis).normalized()
    return Matrix((weapon, across.cross(weapon), across)).transposed()


def read_rest_pose():
    bpy.ops.import_scene.gltf(filepath=str(GENERAL))
    armature = next(o for o in bpy.context.selected_objects if o.type == "ARMATURE")
    action = bpy.data.actions["Idle_A"]
    armature.animation_data.action = action
    armature.animation_data.action_slot = action.slots[0]
    bpy.context.scene.frame_set(0)
    return {name: armature.pose.bones[name].matrix_basis.to_quaternion() for name in BONES}


def clear():
    for data in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.actions, bpy.data.materials, bpy.data.images):
        for item in list(data):
            data.remove(item)


def main(file, clips):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    rest_pose = read_rest_pose()
    clear()
    bpy.ops.import_scene.gltf(filepath=str(KNIGHT))
    armature = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for item in [o for o in bpy.data.objects if o.type != "ARMATURE"]:
        bpy.data.objects.remove(item)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    rig = Rig(armature, rest_pose)
    armature.animation_data_create()
    for name in BONES + LEGS:
        armature.pose.bones[name].rotation_mode = "QUATERNION"
    for clip, (seconds, poses) in clips.items():
        print(clip)
        armature.animation_data.action = bpy.data.actions.new(clip)
        last = {}
        for at, p in poses.items():
            for name, rotation in rig.solve(p).items():
                if name in last:
                    rotation.make_compatible(last[name])
                last[name] = rotation
                bone = armature.pose.bones[name]
                bone.rotation_quaternion = rotation
                bone.keyframe_insert("rotation_quaternion", frame=at * seconds * FPS)
        action = armature.animation_data.action
        track = armature.animation_data.nla_tracks.new()
        track.name = clip
        track.strips.new(clip, 0, action).name = clip
        armature.animation_data.action = None
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT / f"{file}.glb"), export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS",
        export_optimize_animation_size=True, export_optimize_animation_keep_anim_armature=False)


main("attacks", CLIPS)
main("poses", POSES)
