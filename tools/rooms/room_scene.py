"""La stanza da comporre: terreno dalle piante di layouts.json, e un metodo per ogni cosa che ci si mette."""
import json
import os

from scene_writer import Scene, vec

LAYOUTS = json.load(open("tools/rooms/layouts.json"))
ROOMS = {}
#: Blocchi di pietra nelle stanze all'aperto.
STONE = {"Rudere", "Architrave", "Merlo", "M1", "M2", "M3", "M4", "Guglia", "R1", "R2", "R3", "R4", "R5", "Sala", "Pilastro"}


def room(function):
    ROOMS[function.__name__] = function
    return function


class RoomScene(Scene):
    def __init__(self, name, bounds, title, music="surface", interior=False, script="res://world/room.gd", **more):
        super().__init__()
        self.id = name
        self.interior = interior
        self.node(name.capitalize(), None, kind="Node3D", script=self.ext(script, "Script"),
                  bounds="Rect2(%g, %g, %g, %g)" % bounds, title=json.dumps(title, ensure_ascii=False),
                  music=f'&"{music}"', interior=str(interior).lower(), **more)
        self.begin()
        block = self.ext("res://world/terrain_block.tscn")
        self.node("Terrain", ".", kind="Node3D")
        for label, x, y, w, h in LAYOUTS[name]["blocks"]:
            more = {"style": 2} if name.startswith("citta_") else {"style": 1} if interior or label in STONE else {}
            self.node(label, "Terrain", block, position=vec(x, y, 0), cells=f"Vector2i({w}, {h})", **more)
        for group in ("Scenery", "Lights", "Actors", "Ways"):
            self.node(group, ".", kind="Node3D")
        self.count = {}

    def begin(self):
        """Ciò che deve svegliarsi prima di tutto il resto."""

    @classmethod
    def stage(cls, name, script):
        """Una scena senza gioco, per il titolo e il finale."""
        s = cls.__new__(cls)
        Scene.__init__(s)
        s.id, s.interior, s.count = name, False, {}
        s.node(name.capitalize(), None, kind="Node3D", script=s.ext(script, "Script"))
        for group in ("Terrain", "Scenery", "Lights"):
            s.node(group, ".", kind="Node3D")
        return s

    def block(self, name, x, y, w, h, stone=False, z=0):
        more = {"style": 1} if stone else {}
        self.node(name, "Terrain", self.ext("res://world/terrain_block.tscn"), position=vec(x, y, z), cells=f"Vector2i({w}, {h})", **more)

    def knight(self, x, y, z):
        self.node("Knight", ".", kind="Node3D", position=vec(x, y, z), script=self.ext("res://visual/character_visual.gd", "Script"),
                  model=self.ext("res://KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb"))
        self.node("Camera", ".", kind="Camera3D", position=vec(8, 5, 22), fov=30.0, physics_interpolation_mode=2)

    def label(self, base):
        self.count[base] = self.count.get(base, -1) + 1
        return base.title().replace("_", "") + str(self.count[base])

    def put(self, piece, x, y, z, ry=0, size=1, rx=0, rz=0, group="Scenery", name=None, **more):
        """Un pezzo di assets/crypt, assets/world o assets/city (o una scena intera, con il percorso)."""
        if piece.startswith("res://"):
            path = piece
        else:
            path = next(f"res://assets/{k}/{piece}.glb" for k in ("crypt", "world", "city") if os.path.exists(f"assets/{k}/{piece}.glb"))
        scale = size if isinstance(size, tuple) else (size,) * 3
        self.node(name or self.label(path.split("/")[-1].split(".")[0]), group, self.ext(path), position=vec(x, y, z),
                  rotation_degrees=vec(rx, ry, rz), scale=vec(*scale), **more)

    def back(self, x, y, w, h):
        """Fondale di pietra dietro il piano di gioco: copre il lago dove si guarda sotto il suo livello."""
        self.node(self.label("fondale"), "Terrain", self.ext("res://world/terrain_block.tscn"), position=vec(x, y, -4.2),
                  cells=f"Vector2i({w}, {h})", style=1)

    def abyss(self, left, right):
        """Il buio di un vuoto, fra due bordi. Finisce un po' dietro i blocchi, così non lascia fessure."""
        self.node(self.label("abisso"), "Scenery", self.ext("res://world/scenery/abyss.tscn"),
                  position=vec((left + right) / 2, 0.3, -2.95), scale=vec(right - left + 1, 7, 1))

    def outside(self, offset=0, fireflies=None, leaves=None, below=0, **values):
        """`below`: quanto il lago sta più in basso del solito."""
        self.node("Backdrop", ".", self.ext("res://world/scenery/backdrop.tscn"), position=vec(offset, -below, 0), **values)
        if fireflies:
            self.node("Fireflies", ".", self.ext("res://world/scenery/fireflies.tscn"), position=vec(*fireflies))
        if leaves:
            self.node("FallingLeaves", ".", self.ext("res://world/scenery/falling_leaves.tscn"), position=vec(*leaves))

    def shore(self, x, width):
        self.node("Shore", "Scenery", kind="MeshInstance3D", position=vec(x, -0.35, -3), script=self.ext("res://world/scenery/shore.gd", "Script"), width=float(width), depth=13.0)

    def air(self, x, y, wide, tall, **values):
        """Aria di un interno."""
        values.setdefault("fill_energy", 0.35)
        self.node("Aria", ".", kind="Area3D", node_paths=["world_environment", "fill", "sun"], position=vec(x, y, 0),
                  script=self.ext("res://world/scenery/ambience_zone.gd", "Script"),
                  world_environment='NodePath("../Backdrop/WorldEnvironment")', fill='NodePath("../Backdrop/Fill")',
                  sun='NodePath("../Backdrop/Sun")', seconds=0.05, **values)
        self.node("Zona", "Aria", kind="CollisionShape3D", shape=self.box_shape("air", wide, tall, 6))

    def fire(self, x, y, z, energy=1.4, reach=5, flame=False):
        self.node(self.label("lume"), "Lights", self.ext("res://world/scenery/fire.tscn"), position=vec(x, y, z), energy=energy, reach=float(reach), flame=str(flame).lower())

    def torch(self, x, y, z=-3.9):
        self.put("res://world/scenery/torch.tscn", x, y, z, group="Lights")

    def window(self, x, y, z, size=1.3):
        self.put("res://world/scenery/window_light.tscn", x, y, z, size=size, group="Lights")

    def enemy(self, kind, x, y, name=None, **more):
        self.node(name or self.label(kind), "Actors", self.ext(f"res://enemies/{kind}.tscn"), position=vec(x, y + 0.05, 0), **more)

    def thing(self, kind, name, x, y, group="Actors", **more):
        self.node(name, group, self.ext(f"res://world/{kind}.tscn"), position=vec(x, y, 0), **more)

    def night(self):
        """Il nodo di ciò che c'è solo di notte: si crea una volta sola."""
        if "notte" not in self.count:
            self.count["notte"] = 0
            self.node("Notte", ".", kind="Node3D", script=self.ext("res://world/night_only.gd", "Script"))

    def star(self, name, x, y, slab_x, slab_y):
        """Stella caduta, con la pietra del lume da cui la si raggiunge."""
        self.night()
        self.thing("star", name, x, y, group="Notte")
        self.thing("hidden_slab", "Lastra" + name.capitalize(), slab_x, slab_y, group="Notte")

    def riva(self, x0, x1, y, stella_x):
        """La riva che affiora da x0 a x1 quando il lago si abbassa, con la sua stella."""
        self.node("Riva", ".", kind="Node3D", script=self.ext("res://world/shore_only.gd", "Script"))
        self.node("Affiorata", "Riva", self.ext("res://world/terrain_block.tscn"), position=vec(x0, y, 0),
                  cells="Vector2i(%d, 2)" % ((x1 - x0) // 2), grass_density=0)
        self.thing("star", "riva", stella_x, y + 1.15, group="Riva")

    def night_fire(self, x, y):
        """Fuoco sacro che c'è solo di notte: una volta toccato resta acceso, e da lì si riparte."""
        self.night()
        self.thing("checkpoint", "Fuoco", x, y, group="Notte", flag=json.dumps("fuoco/" + self.id))
        self.entry("checkpoint", x, y)

    def stele(self, x, y, text):
        self.thing("stele", self.label("stele"), x, y, text=json.dumps(text, ensure_ascii=False))

    def ember(self, name, x, y):
        self.thing("ember", name, x, y)

    def brazier(self, name, x, y, entry, flag="", lit=False):
        """Braciere di missione, con l'ingresso da cui si riparte."""
        self.node(name, "Actors", self.ext("res://world/flame/mission_brazier.tscn"), position=vec(x, y, 0), entry_id=json.dumps(entry),
                  flag=json.dumps(flag), starts_lit=str(lit).lower())
        self.entry(entry, x, y)

    def wind(self, name, x0, x1, y, height, **more):
        """Vento da x0 a x1, alto `height` da y in su."""
        self.node(name, "Actors", self.ext("res://world/flame/wind_zone.tscn"), position=vec((x0 + x1) / 2, y, 0),
                  size=f"Vector2({x1 - x0:g}, {height:g})", **more)

    def entry(self, name, x, y, facing=1):
        self.node(name, "Ways", kind="Marker3D", position=vec(x, y, 0), script=self.ext("res://world/room_entry.gd", "Script"), facing=facing)

    def exit(self, name, x, y, target, entry, height=12):
        self.node(name, "Ways", kind="Area3D", position=vec(x, y, 0), script=self.ext("res://world/room_exit.gd", "Script"),
                  target_room=f'"res://rooms/{target}.tscn"', target_entry=f'"{entry}"', height=float(height))

    def nave(self, x0, x1, wall_z=-15.2, pillars=True, walls=("wall_lancets", "wall_rose"), top=14.15):
        """Navata dietro il piano di gioco, a campate larghe 11 da x0 a x1."""
        x, k = x0, 0
        while x < x1:
            mid = x + 5.5
            self.put("nave_floor", mid, -0.05, -9)
            self.put("vault", mid, 0, -9)
            if pillars:
                self.put("triforium", mid, top, -4.6)
                self.put("pier", x, 0, -4.6)
                self.put("arcade_broken" if k % 3 == 2 else "arcade", mid, 0, -4.6)
            x += 11
            k += 1
        if pillars:
            self.put("pier", x, 0, -4.6)

    def done(self):
        self.save(f"rooms/{self.id}.tscn")
