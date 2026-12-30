"""Animare a pose tutto il corpo: bacino, busto, testa, mani e piedi. Usato da make_arena_*.py.

Una clip è una lista di pose nel tempo. Ogni posa dice solo ciò che cambia: dove va il bacino, dove stanno mani e
piedi, dove punta l'arma. Fra una posa e l'altra si interpolano le pose, non le ossa: così i piedi restano piantati e
le mani girano ad arco attorno al busto. Le ossa si risolvono a ogni fotogramma; stoffe e catene cadono da sole.

Spazio dello scheletro: il personaggio guarda -Y, la sua sinistra è +X, l'alto è +Z. Angoli in gradi:
(avanti, verso sinistra, inclinato a sinistra).
"""
import math
import random

import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 30

#: Che cosa può dire una posa. Le mani sono punti dello spazio, portati dal bacino quanto dice `carry`.
BASE = dict(
    at=(0, 0, 0), lean=(0, 0, 0), spine=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), jaw=0.0,
    rh=None, rw=(0, -1, 0), lh=None, lw=(0, -1, 0), two=0.0, grip=0.3,
    lf=(0, 0, 0), rf=(0, 0, 0), lfr=(0, 0), rfr=(0, 0), knees=0.35,
    relbow=(-0.6, 0.5, -0.6), lelbow=(0.6, 0.5, -0.6), rwrist=(0, 0, 0), lwrist=(0, 0, 0), rstiff=0.0, lstiff=0.0,
    spin=0.0, flip=0.0, carry=1.0, tremble=0.0)

EASES = {
    "lin": lambda t: t,
    "io": lambda t: t * t * (3 - 2 * t),
    "in": lambda t: t ** 2.6,
    "snap": lambda t: t ** 4.5,
    "out": lambda t: 1 - (1 - t) ** 2.6,
    "burst": lambda t: 1 - (1 - t) ** 5,
    "back": lambda t: 1 + 2.4 * (t - 1) ** 3 + 1.4 * (t - 1) ** 2,
    "spring": lambda t: 1 - math.exp(-6 * t) * math.cos(t * 13) * (1 - t),
    "hold": lambda t: 0.0 if t < 1 else 1.0,
}


def lerp(a, b, t):
    return a + (b - a) * t


def turn(angles):
    """Rotazione rispetto al riposo."""
    p, y, r = (math.radians(a) for a in angles)
    return Quaternion((0, 0, 1), y) @ Quaternion((0, 1, 0), r) @ Quaternion((1, 0, 0), p)


def frame(arm, weapon):
    """Terna con l'arma come primo asse e il braccio il più possibile lungo `arm`."""
    across = weapon.cross(arm)
    across = across.normalized() if across.length > 1e-5 else weapon.orthogonal().normalized()
    return Matrix((weapon, across.cross(weapon), across)).transposed()


class Puppet:
    def __init__(self, rig, pivot, stance, dangles=(), pads=(), knee_out=0.0):
        """pivot: il punto del busto attorno a cui girano le mani. stance: la posa di partenza di ogni clip.
        dangles: catene di ossa che pendono, [(ossa, da che parte non possono passare)]."""
        self.rig = rig
        self.bones = rig.data.bones
        self.pivot = Vector(pivot)
        self.base = {**BASE, **stance}
        self.dangles = dangles
        self.pads = pads
        self.knee_out = knee_out
        self.order = [b.name for b in self.bones]
        self.rest = {b.name: b.matrix_local.copy() for b in self.bones}
        self.parent = {b.name: b.parent.name if b.parent else None for b in self.bones}
        for bone in rig.pose.bones:
            bone.rotation_mode = "QUATERNION"

    # ------------------------------------------------------------ tempo

    def poses(self, keys):
        """Ogni posa eredita ciò che non dice da quella prima."""
        now, out = dict(self.base), []
        for key in keys:
            at, ease, change = key
            for name in change:
                assert name in BASE, name
            now = {**now, **change}
            out.append((at, ease, now))
        return out

    def between(self, a, b, t):
        """La posa a metà strada."""
        out = {}
        for name in BASE:
            x, y = a[name], b[name]
            if name in ("rh", "lh"):
                out[name] = self._arc(Vector(x), Vector(y), t)
            elif name in ("rw", "lw", "relbow", "lelbow"):
                out[name] = self._aim(Vector(x).normalized(), Vector(y).normalized(), t)
            elif isinstance(x, (int, float)):
                out[name] = lerp(x, y, t)
            else:
                out[name] = tuple(lerp(p, q, t) for p, q in zip(x, y))
        return out

    def _arc(self, a, b, t):
        """Le mani girano attorno al petto invece di passarci attraverso."""
        p, q = a - self.pivot, b - self.pivot
        way = self._aim(p.normalized(), q.normalized(), t)
        return self.pivot + way * lerp(p.length, q.length, t)

    @staticmethod
    def _aim(a, b, t):
        if a.dot(b) < -0.98:
            b = (b + a.orthogonal() * 0.25).normalized()
        return (Quaternion().slerp(a.rotation_difference(b), t) @ a).normalized() if t <= 1 else (Quaternion(a.cross(b), a.angle(b) * t) @ a if a.angle(b) > 1e-4 else a)

    def sample(self, keys, at):
        for (t0, _, a), (t1, ease, b) in zip(keys, keys[1:]):
            if at <= t1 + 1e-6:
                return self.between(a, b, EASES[ease](min(max((at - t0) / max(t1 - t0, 1e-5), 0), 1)))
        return keys[-1][2]

    # ------------------------------------------------------------ ossa

    def solve(self, p, noise):
        """Matrici di ogni osso nello spazio dello scheletro."""
        world, delta = {}, {}
        shake = Vector(noise(3)) * p["tremble"]
        moved = Vector(p["at"]) + shake

        def place(name, rotation, at=None):
            up = self.parent[name]
            if at is None:
                at = world[up] @ (self.rest[up].inverted() @ self.rest[name].translation) if up else self.rest[name].translation
            delta[name] = rotation
            world[name] = Matrix.Translation(at) @ (rotation @ self.rest[name].to_quaternion()).to_matrix().to_4x4()

        place("root", Quaternion())
        place("hips", turn(p["lean"]), self.rest["hips"].translation + moved)
        for name, up in (("spine", "hips"), ("chest", "spine"), ("head", "chest")):
            angles = Vector(p[name]) + Vector(noise(3)) * p["tremble"] * 60
            place(name, delta[up] @ turn(angles))
        if "jaw" in self.rest:
            place("jaw", delta["head"] @ turn((p["jaw"] + noise(1)[0] * p["tremble"] * 80, 0, 0)))
        # Le mani.
        carried = Vector(p["at"]) * p["carry"] + shake
        hand, weapon = Vector(p["rh"]) + carried, Vector(p["rw"]).normalized()
        self._arm("r", hand, weapon, p, world, delta, place)
        left, way = Vector(p["lh"]) + carried, Vector(p["lw"]).normalized()
        if p["two"] > 0:
            left = left.lerp(hand + weapon * p["grip"], p["two"])
            way = self._aim(way, weapon, p["two"])
        self._arm("l", left, way, p, world, delta, place)
        # I piedi stanno dove li si mette, qualunque cosa faccia il bacino.
        for s, side in (("l", 1), ("r", -1)):
            self._leg(s, side, p, world, delta, place)
        for pad in self.pads:
            s = pad[-1]
            place(pad, delta["chest"].slerp(delta[f"upperarm.{s}"], 0.45))
        for name in self.order:
            if name not in world and not any(name in chain for chain, *_ in self.dangles):
                place(name, delta[self.parent[name]])
        # Giri e capriole di tutto il corpo, attorno al bacino.
        if p["spin"] or p["flip"]:
            center = world["hips"].translation.copy()
            whole = Matrix.Translation(center) @ (Quaternion((0, 0, 1), math.radians(p["spin"])) @ Quaternion((1, 0, 0), math.radians(p["flip"]))).to_matrix().to_4x4() @ Matrix.Translation(-center)
            for name in world:
                if name != "root":
                    world[name] = whole @ world[name]
        return world

    def _limb(self, upper, end, goal, pole, world, tip_length=None):
        """Due ossa verso un punto: dove stanno gomito e polso, o ginocchio e caviglia."""
        lower = self._child(upper)
        start = world[self.parent[upper]] @ (self.rest[self.parent[upper]].inverted() @ self.rest[upper].translation)
        a = (self.rest[lower].translation - self.rest[upper].translation).length
        b = (self.rest[end].translation - self.rest[lower].translation).length
        reach = goal - start
        distance = min(max(reach.length, abs(a - b) + 0.02), (a + b) * 0.998)
        way = reach.normalized()
        near = (a * a - b * b + distance * distance) / (2 * distance)
        side = pole - way * pole.dot(way)
        side = side.normalized() if side.length > 1e-5 else way.orthogonal()
        bend = start + way * near + side * math.sqrt(max(a * a - near * near, 0))
        return start, bend, start + way * distance

    def _child(self, name):
        return {"upperarm": "lowerarm", "upperleg": "lowerleg"}[name[:-2]] + name[-2:]

    def _swing(self, name, tip, way, base):
        """Porta l'osso lungo `way` partendo dalla rotazione del genitore."""
        rest = self.rest[tip].translation - self.rest[name].translation
        return (base @ rest).rotation_difference(way) @ base

    def _arm(self, s, slot, weapon, p, world, delta, place):
        upper, lower, wrist, hand, hold = (f"{b}.{s}" for b in ("upperarm", "lowerarm", "wrist", "hand", "handslot"))
        rest = self.rest[wrist]
        offset = rest.inverted() @ self.rest[hold].translation
        rest_arm = rest.col[1].to_3d().normalized()
        rest_frame = frame(rest_arm, Vector((0, -1, 0)))
        pole = turn(p["chest"]) @ Vector(p["relbow" if s == "r" else "lelbow"])
        extra = turn(p["rwrist" if s == "r" else "lwrist"])
        start = world["chest"] @ (self.rest["chest"].inverted() @ self.rest[upper].translation)
        axis = (slot - start).normalized()
        for _ in range(12):
            twist = extra @ (frame(axis, weapon) @ rest_frame.inverted()).to_quaternion()
            goal = slot - (twist @ rest.to_quaternion()) @ offset
            start, elbow, end = self._limb(upper, wrist, goal, pole, world)
            axis = (end - elbow).normalized()
        base = delta["chest"]
        place(upper, self._swing(upper, lower, elbow - start, base))
        place(lower, self._swing(lower, wrist, end - elbow, delta[upper]))
        place(wrist, twist)
        place(hand, twist)
        place(hold, twist)

    def _leg(self, s, side, p, world, delta, place):
        upper, lower, foot, toes = (f"{b}.{s}" for b in ("upperleg", "lowerleg", "foot", "toes"))
        pitch, yaw = p["lfr" if s == "l" else "rfr"]
        goal = self.rest[foot].translation + Vector(p["lf" if s == "l" else "rf"])
        facing = Quaternion((0, 0, 1), math.radians(yaw))
        pole = delta["hips"].slerp(facing, 0.6) @ Vector((side * (p["knees"] + self.knee_out), -1, 0.15))
        start, knee, ankle = self._limb(upper, foot, goal, pole, world)
        place(upper, self._swing(upper, lower, knee - start, delta["hips"]))
        place(lower, self._swing(lower, foot, ankle - knee, delta[upper]))
        sole = facing @ turn((pitch, 0, 0))
        place(foot, sole)
        if toes in self.rest:
            # Sulle punte le dita restano a terra.
            place(toes, facing @ turn((max(min(pitch, 0) + 0, pitch * 0.35 if pitch > 0 else pitch), 0, 0)))

    # ------------------------------------------------------------ stoffe

    def _hang(self, frames, seconds_loop):
        """Le catene pendono e inseguono il corpo: punti con peso, legati a distanza fissa."""
        for chain, normal in self.dangles:
            up = self.parent[chain[0]]
            local = [self.rest[up].inverted() @ self.rest[b].translation for b in chain]
            tail = self.rest[up].inverted() @ (self.rest[chain[-1]] @ Vector((0, self.bones[chain[-1]].length, 0)))
            points = [frames[0][up] @ q for q in local + [tail]]
            last = [q.copy() for q in points]
            long = [(b - a).length for a, b in zip(points, points[1:])]
            rounds = 3 if seconds_loop else 1
            settle = 20
            order = [0] * settle + list(range(len(frames))) * rounds
            for step, i in enumerate(order):
                world = frames[i]
                wall = (world[up].to_quaternion() @ self.rest[up].to_quaternion().inverted()) @ Vector(normal)
                for k in range(4):
                    for n in range(1, len(points)):
                        speed = (points[n] - last[n]) * 0.955
                        last[n] = points[n].copy()
                        points[n] += speed + Vector((0, 0, -22.0)) * (1 / FPS / 4) ** 2 + wall * 0.0006
                    points[0] = world[up] @ local[0]
                    for _ in range(5):
                        for n in range(1, len(points)):
                            gap = points[n] - points[n - 1]
                            fix = gap * (1 - long[n - 1] / max(gap.length, 1e-5))
                            points[n] -= fix * (1.0 if n == 1 else 0.6)
                            if n > 1:
                                points[n - 1] += fix * 0.4
                        points[0] = world[up] @ local[0]
                        for n in range(1, len(points)):
                            # Non entra nella schiena né nel bacino, e non passa sotto terra.
                            if n <= 2:
                                deep, out = (points[n] - points[0]).dot(wall) - 0.10 * n, wall
                            else:
                                out = (world["hips"].to_quaternion() @ self.rest["hips"].to_quaternion().inverted()) @ Vector(normal)
                                deep = (points[n] - world["hips"].translation).dot(out) - 0.62
                            if deep < 0:
                                points[n] -= out * deep
                            points[n].z = max(points[n].z, 0.06)
                if step < settle:
                    continue
                turned = world[up].to_quaternion() @ self.rest[up].to_quaternion().inverted()
                for n, name in enumerate(chain):
                    rest = (self.rest[name] @ Vector((0, 1, 0)) - self.rest[name].translation)
                    turned = (turned @ rest).rotation_difference(points[n + 1] - points[n]) @ turned
                    world[name] = Matrix.Translation(points[n]) @ (turned @ self.rest[name].to_quaternion()).to_matrix().to_4x4()

    # ------------------------------------------------------------ clip

    def clip(self, name, seconds, keys, loop=False, seed=1):
        """Risolve la clip a ogni fotogramma e la scrive come traccia dello scheletro."""
        rnd = random.Random(seed)
        noise = lambda n: [rnd.uniform(-1, 1) for _ in range(n)]
        keys = self.poses(keys)
        count = round(seconds * FPS)
        frames = [self.solve(self.sample(keys, i / FPS), noise) for i in range(count + 1)]
        self._hang(frames, loop)
        if loop:
            frames[-1] = frames[0]
        rig = self.rig
        rig.animation_data_create()
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        last = {}
        for i, world in enumerate(frames):
            for bone in self.order:
                up = self.parent[bone]
                local = self.rest[up].inverted() @ self.rest[bone] if up else self.rest[bone]
                basis = (world[up] @ local if up else local).inverted() @ world[bone]
                rotation = basis.to_quaternion()
                if bone in last:
                    rotation.make_compatible(last[bone])
                last[bone] = rotation
                pose = rig.pose.bones[bone]
                pose.rotation_quaternion = rotation
                pose.keyframe_insert("rotation_quaternion", frame=i)
                if bone == "hips":
                    pose.location = basis.translation
                    pose.keyframe_insert("location", frame=i)
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, action)
        strip.name = name
        rig.animation_data.action = None
        for pose in rig.pose.bones:
            pose.matrix_basis = Matrix()
        print(f"CLIP {name}: {seconds:.2f} s")


def export(path, items=None, **more):
    """Esporta in glTF, con le clip come tracce."""
    if items is not None:
        for o in bpy.data.objects:
            o.select_set(o in items)
    bpy.context.scene.render.fps = FPS
    options = dict(filepath=str(path), export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS",
                   export_optimize_animation_size=True, export_optimize_animation_keep_anim_armature=False,
                   export_texcoords=False, export_skins=True, use_selection=items is not None)
    options.update(more)
    bpy.ops.export_scene.gltf(**options)
