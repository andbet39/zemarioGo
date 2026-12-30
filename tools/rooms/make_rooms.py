"""Prima versione delle stanze del mondo. Attenzione: sovrascrive i ritocchi fatti a mano.

Dalla cartella del progetto: python3 tools/rooms/make_rooms.py [radura bosco ... faro_scogliera faro_scala faro_lanterna]
Le piante (blocchi e strade) stanno in layouts.json; qui ci sono contenuto e scenografia.
"""
import json
import sys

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
        block = self.ext("res://world/terrain_block.tscn")
        self.node("Terrain", ".", kind="Node3D")
        for label, x, y, w, h in LAYOUTS[name]["blocks"]:
            more = {"style": 1} if interior or label in STONE else {}
            self.node(label, "Terrain", block, position=vec(x, y, 0), cells=f"Vector2i({w}, {h})", **more)
        for group in ("Scenery", "Lights", "Actors", "Ways"):
            self.node(group, ".", kind="Node3D")
        self.count = {}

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
        """Un pezzo di assets/crypt o assets/world (o una scena intera, con il percorso)."""
        import os
        if piece.startswith("res://"):
            path = piece
        else:
            path = next(f"res://assets/{k}/{piece}.glb" for k in ("crypt", "world") if os.path.exists(f"assets/{k}/{piece}.glb"))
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

    def outside(self, offset=0, fireflies=None, leaves=None, below=0):
        """`below`: quanto il lago sta più in basso del solito."""
        self.node("Backdrop", ".", self.ext("res://world/scenery/backdrop.tscn"), position=vec(offset, -below, 0))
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


TREES = ["Tree_4_B", "Tree_4_C", "Tree_3_C", "Tree_4_A"]
EMBER_TREES = ["Tree_3_A", "Tree_3_B", "Tree_3_C"]
BARE = ["Tree_Bare_1_A", "Tree_Bare_2_A", "Tree_Bare_2_C"]
UNDERGROWTH = ["Bush_3_A", "Bush_4_A", "Rock_3_M", "Bush_2_A", "Rock_3_K"]


def forest(s, x0, x1, clearings, seed, dense=1.0, low=None):
    """Bosco alle spalle: alberi, chiome di brace, sottobosco ed erba in primo piano."""
    wide = x1 - x0
    s.layer("Alberi", "Scenery", TREES, (x0, -13, wide, 6), int(wide * 0.36 * dense), clearings, (0.95, 1.35), "forest_near", seed, -0.9)
    s.layer("AlberiDiBrace", "Scenery", EMBER_TREES, (x0, -10, wide, 4), int(wide * 0.15 * dense), clearings, (0.9, 1.25), "forest_ember", seed + 1, -0.7)
    s.layer("AlberiSpogli", "Scenery", BARE, (x0, -9, wide, 5), int(wide * 0.16), clearings, (1.1, 1.7), "forest_near", seed + 2, -0.7)
    s.layer("Sottobosco", "Scenery", UNDERGROWTH, (x0, -6.5, wide, 2.6), int(wide * 0.75), [], (0.7, 1.5), "forest_near", seed + 3, -0.45)
    s.layer("PrimoPiano", "Scenery", ["Grass_2_A", "Grass_1_A"], (x0, 4.5, wide, 2), int(wide * 2.2), low or [], (1.4, 2.6), "silhouette", seed + 4, -1.7, front=True)


@room
def radura():
    s = RoomScene("radura", (-2, -5, 60, 17), "Radura delle Spade")
    s.outside(40, (28, 2.2, -1.5), (28, 4.5, -2))
    s.shore(-14, 90)
    # Gli alberi si aprono dove si prende la spada: lì devono esserci solo il sole e il colosso.
    forest(s, -10, 66, [(-1, 7), (14, 47)], 4)
    s.put("camp", 2.6, 0, -1.9)
    s.fire(2.6, 0.5, -1.7, 1.8, 6, True)
    s.put("graves", 19.2, 0, -1.9)
    s.put("graves", 31.6, 0, -2.0, 180)
    s.put("battlefield", 40.4, 0, -2.0)
    s.put("graves", 54.6, 0, -1.9, 0, 0.9)
    s.put("war_banner", 21.8, 0, -2.6, 14, 0.9)
    s.put("war_banner", 45.2, 0, -2.6, 25)
    # Un arco spezzato incornicia la spada.
    s.put("pier_broken", 20.2, -0.9, -6.6, 0, 0.9)
    s.put("pier", 31.4, -0.9, -6.6, 0, 0.9)
    s.put("arcade_broken", 36.4, -0.9, -6.6, 180, 0.9)
    s.put("pier_broken", 41.3, -0.9, -6.6, 40, 0.9)
    s.put("tower", 58.5, -0.9, -14, 20, 1.0)
    s.put("rampart", 47, -0.9, -14.5, 0, 0.8)
    s.put("king_fallen", 10.2, -1.1, -7.5, 18, 0.7)
    s.put("skull_pile", 52.0, 0, -2.2, 15, 0.7)
    s.stele(8.6, 0, "Qui giurarono i cavalieri del regno. Il tempo ha cancellato i loro nomi.\nNe resta uno solo: Arthur.")
    s.thing("pickup", "Spada", 25, 0, item='"sword"', trigger_height=12.0)
    s.enemy("minion", 49.5, 0, zone_half_width=4.0)
    s.ember("sul_vuoto", 14, 3.3)
    s.ember("isola", 50, 6.3)
    s.entry("start", 2, 0)
    s.entry("from_bosco", 55, 0, -1)
    s.entry("from_mura", 56.2, 6, -1)
    s.exit("VersoBosco", 57.5, 0, "bosco", "from_radura", 3.8)
    s.exit("VersoMura", 58.4, 6, "mura", "from_radura", 9)
    s.done()


@room
def bosco():
    s = RoomScene("bosco", (-2, -12, 56, 26), "Bosco d'Ambra")
    s.outside(0, (26, 2.6, -1.5), (26, 5, -2))
    s.node("Fondo", "Terrain", s.ext("res://world/terrain_block.tscn"), position=vec(-6, -0.9, -4.2), cells="Vector2i(32, 8)", grass_density=0)
    forest(s, -10, 64, [(17, 37), (38, 50)], 40, 1.1)
    s.put("giant_ribs", 27, -1.0, -8.5, 0, 0.95)
    s.put("rampart", 45, -0.9, -15, 0, 0.75)
    s.put("war_banner", 20.6, 0, -2.6, 8, 0.85)
    s.put("graves", 12.0, 0, -2.0, 0, 0.7)
    s.put("battlefield", 49.0, 0, -2.0, 0, 0.85)
    # La grotta: funghi, stalattiti e il teschio del gigante, che è l'ingresso del dungeon.
    s.put("skull_gate", 36.4, -8.0, -3.0, 0, 0.66)
    for x, y, z, ry, k in ((20.4, -8, -2.2, 0, 1.0), (25.2, -8, -2.4, 60, 0.8), (31.6, -8, -2.4, 140, 1.1), (18.6, -8, 0.6, 30, 0.45)):
        s.put("mushrooms", x, y, z, ry, k)
        s.fire(x, y + 1.3, z + 1.2, 1.5 * k + 0.4, 6)
    for x, ry in ((21.5, 0), (27.3, 180), (33, 0)):
        s.put("stalactites", x, -1.9, -1.7, ry, 0.85)
    s.put("roots", 23.5, -2.0, -2.9, 0, 0.55)
    s.put("roots", 39, 12.2, -3.2, 0, 0.6)
    s.torch(33.9, -4.6, -3.3)
    s.torch(38.8, -4.6, -3.3)
    s.put("skull_pile", 30.9, -8, -2.3, -20, 0.6)
    s.put("king_statue", 47.2, 6, -3.0, -25, 0.5)
    s.stele(4.6, 0, "Chi cerca il martello scenda dove il gigante sbadiglia.")
    s.thing("checkpoint", "Fuoco", 8, 0)
    s.thing("pickup", "Cuore", 45, 6, item='"heart"')
    s.thing("breakable_rock", "Masso", 40, 10, flag='"rock_bosco"', cells="Vector2i(1, 2)")
    s.enemy("minion", 25, 0, zone_half_width=5.0)
    s.enemy("rogue", 44, 0, zone_half_width=4.5)
    s.enemy("mage", 25, -8)
    s.ember("grotta", 29, -3.6)
    s.ember("gradino", 34, 4.2)
    s.ember("mensola", 38.9, 7.2)
    s.star("ossa", 21.6, 8.0, 24.6, 3.3)
    s.entry("from_radura", 2, 0)
    s.entry("checkpoint", 8, 0)
    s.entry("from_d3", 5, 0)
    s.entry("from_passo", 50.5, 0, -1)
    s.entry("from_d1", 33, -8, -1)
    s.exit("VersoRadura", -1.5, 0, "radura", "from_bosco")
    s.exit("VersoPasso", 53.5, 0, "passo", "from_bosco", 8)
    s.exit("VersoD1", 36.5, -8, "d1", "from_bosco", 5.5)
    s.done()


@room
def passo():
    s = RoomScene("passo", (-2, -5, 44, 17), "Il Passo del Colosso")
    s.outside(-17, (20, 2.4, -1.5), (20, 4.5, -2))
    s.shore(-14, 80)
    s.layer("AlberiSpogli", "Scenery", BARE, (-8, -10, 60, 5), 7, [(14, 33)], (1.2, 1.8), "forest_near", 70, -0.7)
    s.layer("Sottobosco", "Scenery", ["Rock_3_M", "Rock_3_K", "Bush_2_A"], (-8, -6.5, 60, 2.6), 30, [], (0.7, 1.4), "forest_near", 71, -0.45)
    s.layer("PrimoPiano", "Scenery", ["Grass_2_A", "Grass_1_A"], (-8, 4.5, 60, 2), 90, [], (1.2, 2.2), "silhouette", 72, -1.7, front=True)
    s.put("rampart", 0.5, -0.9, -9.5, 0, 1.0)
    s.put("castle_portal", 37.4, 0, -3.2, 0, 0.95)
    s.put("rampart", 47.5, 0, -3.6, 0, 1.0)
    s.put("king_statue", 27.6, 0, -2.6, 18, 0.72)
    s.put("king_fallen", 13.0, -1.0, -6.8, -10, 0.7)
    for x, ry, k in ((5.6, 12, 1.0), (13.4, 30, 0.9), (20.2, -8, 1.05), (24.6, 20, 0.85)):
        s.put("war_banner", x, 0, -2.5, ry, k)
    for x, ry in ((7.0, 0), (17.4, 180), (23.6, 0)):
        s.put("battlefield", x, 0, -1.9, ry)
    s.put("res://world/crypt/brazier.tscn", 33.6, 0, -2.2, group="Lights")
    s.put("res://world/crypt/brazier.tscn", 41.2, 0, -2.2, group="Lights")
    s.stele(4.4, 0, "Solo chi spezza gli scudi passerà il cancello.")
    s.thing("gate", "Cancello", 31, 0, open_flag='"passo_armored"')
    s.enemy("armored", 22, 0, "Guardiano", zone_half_width=6.0, defeat_flag='"passo_armored"')
    s.enemy("mage", 17, 5)
    s.ember("isola", 14.8, 6.3)
    s.entry("from_bosco", 2, 0)
    s.entry("from_mura", 1.5, 5)
    s.exit("VersoBosco", -1.5, 0, "bosco", "from_passo", 2.9)
    s.exit("VersoMura", -1.5, 5, "mura", "from_passo", 9)
    s.node("Fine", "Ways", kind="Area3D", position=vec(38, 3, 0), script=s.ext("res://world/end_trigger.gd", "Script"))
    s.node("Zona", "Ways/Fine", kind="CollisionShape3D", shape=s.box_shape("end", 1, 6, 4))
    s.done()


@room
def d1():
    s = RoomScene("d1", (-2, -5, 56, 17), "Le Catacombe", "dungeon", True)
    s.outside(0, (26, 3, -2))
    s.back(-6, -2.1, 32, 4)
    s.back(-6, 24, 32, 8)
    # Lo sfondo sta 2 più in basso del piano di gioco: così i vuoti si leggono come vuoti.
    for left, right in ((8, 13), (23, 27), (35, 39)):
        s.abyss(left, right)
    # Pareti di loculi, vicine: qui sotto si deve sentire il peso della terra.
    for k, x in enumerate((-1.6, 9.8, 21.2, 32.6, 44.0, 55.4)):
        s.put("ossuary" if k in (1, 4) else "catacomb_wall", x, -2, -5.9, 0, (1.04, 1.48, 1) if k in (1, 4) else (1.04, 1.1, 1))
        s.put("nave_floor", x, -2.05, -9)
    for x in (4.1, 15.5, 26.9, 38.3, 49.7):
        s.put("pier", x, -2, -4.9, 0, (0.8, 1.62, 0.8))
    for x, ry in ((9.8, 0), (31, 180), (44.5, 0)):
        s.put("roots", x, 9.8, -4.2, ry, 0.62)
    for x in (21.0, 36.8, 53.0):
        s.put("chains", x, 2.2, -3.2)
    s.put("coffin_upright", 5.6, 0, -2.6, -14)
    s.put("open_tomb", 18.0, 0, -2.3, 6, 0.72)
    s.put("skull_pile", 21.6, 0, -2.3, 30, 0.8)
    s.put("urns", 14.6, 0, -2.3, 0, 0.85)
    s.put("candles", 28.6, 2, -2.3, 0, 0.9)
    s.put("skull_pile", 33.6, 2, -2.2, -20, 0.7)
    s.put("coffin_upright", 41.0, 0, -2.6, 10)
    s.put("royal_tomb", 47.0, 0, -3.0, 8, 0.7)
    s.put("candles", 50.6, 0, -2.3, 20, 0.85)
    s.put("gargoyle", 26.9, 6.6, -3.9)
    s.put("gargoyle", 49.7, 6.6, -3.9)
    s.put("candles", 48.8, 6, -2.2, 0, 0.6)
    for x, y in ((4.1, 3.4), (26.9, 5.0), (49.7, 3.4)):
        s.torch(x, y, -4.0)
    for x, y, z, e, r in ((-1.6, 2.2, -4.4, 1.6, 6), (21.2, 2.2, -4.4, 1.5, 6), (32.6, 2.8, -4.4, 1.5, 6), (28.6, 3.4, -1.7, 1.4, 5), (50.6, 1.5, -1.7, 1.4, 5), (48.8, 7.2, -1.6, 1.5, 5), (55.0, 2.2, -4.4, 1.6, 6)):
        s.fire(x, y, z, e, r)
    s.air(26, 4, 64, 26, ambient_color="Color(0.17, 0.2, 0.44, 1)", ambient_energy=0.62, fill_energy=0.32)
    s.stele(5.2, 0, "Cammina piano. Loro ti vedono prima che tu veda loro.")
    s.enemy("rogue", 18, 0, zone_half_width=4.0)
    s.enemy("mage", 31, 2)
    s.enemy("minion", 43, 0, zone_half_width=3.0)
    s.thing("crumbling_slab", "Lastra", 44, 3)
    s.ember("lastra", 44, 4.4)
    s.ember("nicchia", 48.6, 7.4)
    s.star("volta", 15.4, 7.8, 18.4, 3.3)
    s.thing("breakable_rock", "Masso", 50, 10, flag='"rock_d1"', cells="Vector2i(1, 2)")
    s.entry("from_bosco", 2, 0)
    s.entry("from_d2", 50.5, 0, -1)
    s.exit("VersoBosco", -1.5, 0, "bosco", "from_d1", 11)
    s.entry("from_cripta", 49, 6, -1)
    s.exit("VersoD2", 53.5, 0, "d2", "from_d1", 3.8)
    s.exit("VersoCripta", 53.5, 6, "cripta", "from_d1", 4)
    s.done()


@room
def d2():
    s = RoomScene("d2", (-2, -5, 44, 22), "La Sala del Martello", "dungeon", True)
    s.outside(-10, (22, 4, -3))
    s.back(-6, -0.1, 26, 5)
    s.nave(-6.5, 48.5)
    s.put("wall_lancets", -1, 0, -15.2)
    s.put("wall_rose", 10, 0, -15.2)
    s.put("wall_lancets", 26.5, 0, -15.2)
    s.put("wall_lancets", 38, 0, -15.2)
    s.put("wall_lancets", 49, 0, -15.2)
    s.put("king_fallen", 26.6, 0, -9.0, 8, 0.9)
    s.put("king_statue", 3.6, 0, -9.4, 14)
    s.put("king_statue", 16.4, 0, -9.4, -14)
    s.put("royal_tomb", 38.5, 0, -9, -18)
    s.put("ossuary", 43, 0, -5.4)
    for x in (4.5, 15.5):
        s.put("banner", x, 12.7, -3.4)
        s.put("res://world/crypt/brazier.tscn", x + (1.4 if x < 10 else -1.4), 0, -2.6, 0, 0.85, group="Lights")
    s.put("roots", 24.8, 14.6, -5.4)
    s.put("rubble", 24.8, 0, -4.4, 0, 0.9)
    s.put("chains", 28.2, 4.4, -3.0)
    s.put("chains", 40.6, 5, -2.8)
    s.put("candles", 7.4, 0, -2.4, 0, 0.9)
    s.put("candles", 12.8, 0, -2.4, 40, 0.9)
    s.put("skull_pile", 26.4, 0, -2.3, 20, 0.8)
    s.put("urns", 38.0, 0, -2.3, 0, 0.85)
    s.put("candles", 42.6, 5, -2.2, 0, 0.8)
    s.fire(7.4, 1.4, -1.8, 1.3, 4)
    s.fire(12.8, 1.4, -1.8, 1.3, 4)
    s.fire(43, 3.2, -4.4, 1.6, 6)
    s.fire(42.6, 6.4, -1.8, 1.4, 5)
    s.torch(15.5, 3.1, -3.5)
    s.torch(26.5, 3.1, -3.5)
    s.torch(37.5, 3.1, -3.5)
    s.put("res://world/crypt/rose_light.tscn", 10, 9.6, -14.4, group="Lights")
    for x in (26.5, 38):
        s.window(x, 10.6, -14.4)
    s.put("res://world/crypt/chandelier.tscn", 32, 10.4, -8.6, 20, group="Lights")
    s.air(20, 6, 54, 34, ambient_color="Color(0.18, 0.21, 0.46, 1)")
    s.stele(4.8, 0, "Con questo martello furono forgiate le corone.\nCon questo martello saranno spezzate.")
    s.thing("pickup", "Martello", 10, 0, item='"hammer"', trigger_height=12.0)
    s.thing("breakable_rock", "Masso", 20, 4, flag='"rock_d2"', cells="Vector2i(1, 2)")
    s.thing("checkpoint", "Fuoco", 29, 0)
    s.ember("loggia", 37, 6.3)
    s.entry("from_d1", 2, 0)
    s.entry("checkpoint", 29, 0)
    s.entry("from_d3", 38.5, 0, -1)
    s.entry("from_torre", 38.6, 5, -1)
    s.exit("VersoD1", -1.5, 0, "d1", "from_d2")
    s.exit("VersoD3", 41.5, 0, "d3", "from_d2", 2.9)
    s.exit("VersoTorre", 41.5, 5, "torre", "from_d2", 9)
    s.done()


@room
def d3():
    s = RoomScene("d3", (-2, -5, 34, 22), "La Sala del Trono", "dungeon", True)
    s.outside(-32, (15, 4, -3))
    s.back(-6, -0.1, 21, 5)
    for x in (-1, 10, 21, 32):
        s.put("nave_floor", x, -0.05, -9)
    s.put("wall_collapsed", 13, 0, -8.6)
    s.put("wall_lancets", 32.0, 0, -8.6)
    s.put("wall_lancets", -6.0, 0, -8.6)
    s.put("throne", 22, 0, -6.0)
    for x in (-1.0, 6.6, 28.6):
        s.put("pier", x, 0, -4.9)
    s.put("pier_broken", 16.4, 0, -5.6, 30, 0.85)
    s.put("banner", 6.6, 12.4, -3.9)
    s.put("banner", 28.6, 12.4, -3.9)
    s.put("roots", 9.0, 15.0, -5.0, 0, 0.8)
    s.put("chains", 26.0, 6.8, -3.6)
    s.put("chains", 18.0, 6.8, -3.6)
    for x, ry in ((9.8, 0), (26.0, 60)):
        s.put("skull_pile", x, 0, -2.6, ry, 0.8)
    s.put("candles", 19.0, 0, -3.0, 0, 0.9)
    s.put("candles", 25.0, 0, -3.4, 40, 0.9)
    s.fire(19.0, 1.4, -2.2, 1.4, 5)
    s.fire(25.0, 1.4, -2.6, 1.4, 5)
    for x in (17.4, 26.9):
        s.put("res://world/crypt/brazier.tscn", x, 0, -4.4, 0, 0.95, group="Lights")
    s.torch(-1.0, 3.1, -3.8)
    s.torch(6.6, 3.1, -3.8)
    s.torch(28.6, 3.1, -3.8)
    s.window(32.0, 10.6, -7.8)
    s.air(15, 6, 44, 34, ambient_color="Color(0.24, 0.2, 0.46, 1)", ambient_energy=0.6, fill_energy=0.4)
    s.thing("gate", "Ingresso", 4, 0, starts_open="true")
    s.thing("gate", "Scorciatoia", 28, 0, open_flag='"boss"')
    s.enemy("boss", 22, 0, "Re", throne="Vector3(0, 2.1, -5.4)", zone_half_width=15.5)
    s.node("Arena", "Actors", kind="Area3D", node_paths=["boss", "entrance"], position=vec(9.5, 3, 0),
           script=s.ext("res://rooms/boss_arena.gd", "Script"), boss='NodePath("../Re")', entrance='NodePath("../Ingresso")')
    s.node("Zona", "Actors/Arena", kind="CollisionShape3D", shape=s.box_shape("arena", 2, 12, 4))
    s.entry("from_d2", 1.5, 0)
    s.star("trono", 22.0, 8.0, 18.8, 3.3)
    s.exit("VersoD2", -1.5, 0, "d2", "from_d3")
    s.exit("VersoBosco", 31.5, 0, "bosco", "from_d3")
    s.done()


@room
def torre():
    s = RoomScene("torre", (-3, -5, 28, 61), "Torre del Vespro", "surface", True)
    s.outside(-38, (11, 46, -2))
    s.back(-6, -0.1, 17, 5)
    for x in (0, 11, 22):
        s.put("nave_floor", x, -0.05, -9)
        for k in range(2):
            s.put("wall_lancets", x, 17.4 * k, -6.4)
        s.put("catacomb_wall", x, 34.8, -6.4)
    for k in range(3):
        for x in (5.5, 16.5):
            s.put("res://world/scenery/window_light.tscn", x - 5.5, 10.6 + 17.4 * k if k < 2 else 8.6, -5.6, 0, 1.3, group="Lights")
    s.put("roots", 11, 41.6, -4.6)
    for x, y in ((6.6, 12.5), (17.6, 21), (3, 33), (14.6, 24.8)):
        s.put("chains", x, y, -4.0)
    s.put("banner", 19, 13.6, -4.6)
    s.put("banner", 3, 20.4, -4.6)
    s.put("banner", 19, 40.0, -4.6)
    for x, y in ((2.2, 3.2), (19, 6.4), (2.4, 11.6), (19.2, 19.2), (3.2, 25.2), (3.0, 34.8), (19.0, 34)):
        s.torch(x, y, -5.4)
    s.put("skull_pile", 5.6, 0, -2.4, 0, 0.8)
    s.put("coffin_upright", 9.6, 0, -2.7, 12)
    s.put("candles", 20.4, 3, -2.2, 0, 0.8)
    s.fire(20.4, 4.3, -1.8, 1.4, 5)
    s.put("urns", 1.6, 8.5, -2.3, 0, 0.8)
    s.put("skull_pile", 20.6, 16, -2.2, 30, 0.6)
    s.put("candles", 1.4, 22, -2.2, 0, 0.8)
    s.fire(1.4, 23.3, -1.8, 1.4, 5)
    s.put("urns", 1.4, 31.5, -2.2, 0, 0.7)
    s.put("war_banner", 1.2, 42, -2.5, 10)
    s.put("war_banner", 21.4, 42, -2.5, 10)
    s.put("res://world/crypt/brazier.tscn", 17.4, 42, -2.4, 0, 0.8, group="Lights")
    # L'aria cupa finisce sul tetto, dove torna il tramonto.
    s.air(11, 18, 34, 46, ambient_color="Color(0.24, 0.24, 0.5, 1)", ambient_energy=0.6)
    s.enemy("mage", 20, 16)
    s.enemy("rogue", 3.4, 22, zone_half_width=3.0)
    s.enemy("mage", 2.2, 31.5)
    s.thing("crumbling_slab", "Lastra0", 12, 6)
    s.thing("lift", "Ascensore1", 13.8, 10.5, travel=vec(0, 5.5, 0))
    s.thing("crumbling_slab", "Lastra1", 11.5, 19)
    s.thing("lift", "Ascensore2", 14, 22.5, travel=vec(3, 3.5, 0), phase=0.4)
    s.thing("crumbling_slab", "Lastra2", 9.5, 29)
    s.thing("lift", "Ascensore3", 12.6, 33, travel=vec(0, 8.5, 0), speed=3.6)
    s.ember("balza", 1.4, 10.0)
    s.ember("meta", 6.4, 25.4)
    s.ember("cima", 20.4, 43.4)
    s.star("tetto", 1.4, 49.8, 4.4, 45.3)
    s.stele(19.0, 42, "Da quassù l'ho visto piangere.\nIl colosso non fa la guardia al Re: aspetta la notte, come noi.")
    s.entry("from_d2", 2.4, 0)
    s.night_fire(4.6, 42)
    s.exit("VersoD2", 0.4, 0, "d2", "from_torre", 5)
    s.done()


@room
def mura():
    s = RoomScene("mura", (-2, -5, 56, 28), "Le Mura Spezzate")
    s.outside(-12, (24, 9, -2), (24, 12, -2))
    s.shore(-14, 90)
    s.layer("AlberiSpogli", "Scenery", BARE, (-8, -11, 72, 4), 9, [(18, 40)], (1.2, 1.9), "forest_near", 110, -0.7)
    s.layer("Sottobosco", "Scenery", UNDERGROWTH, (-8, -7, 72, 2.4), 34, [], (0.8, 1.7), "forest_near", 111, -0.5)
    s.layer("PrimoPiano", "Scenery", ["Grass_2_A", "Grass_1_A"], (-8, 4.5, 72, 2), 130, [], (1.6, 2.8), "silhouette", 112, -3.4, front=True)
    # Ciò che resta della cinta: torri e cortine a gradoni verso il castello.
    s.put("rampart", -1.5, 0, -4.4, 0, 0.85)
    s.put("tower", 8.0, -0.9, -8.0, 30, 1.0)
    s.put("rampart", 15.0, -0.9, -9.5, 0, 0.9)
    s.put("tower", 39.4, -0.9, -9.0, -40, 1.25)
    s.put("rampart", 51.0, 10, -4.4, 0, 0.85)
    s.put("pier_broken", 24.8, 8, -3.0, 20, 0.7)
    s.put("arcade_broken", 30.0, 8, -4.8, 0, 0.8)
    s.put("king_statue", 46.0, 10, -3.0, 10, 0.6)
    s.put("king_fallen", 28.6, -1.2, -7.0, -14, 0.8)
    for x, y, ry in ((4.6, 0, 12), (12.0, 2, 24), (33.0, 8, -6), (45.4, 10, 18), (25.8, 14, 10)):
        s.put("war_banner", x, y, -2.5, ry, 0.9)
    s.put("battlefield", 14.8, 2, -2.0, 0, 0.75)
    s.put("graves", 29.6, 8, -2.0, 0, 0.7)
    s.put("skull_pile", 49.0, 10, -2.2, 20, 0.7)
    for x, y in ((17.0, 2), (52.0, 10)):
        s.put("res://world/crypt/brazier.tscn", x, y, -2.2, 0, 0.85, group="Lights")
    s.stele(3.0, 0, "Mille soldati difesero queste mura dalla notte.\nLa notte non venne. Vennero la fame e la noia.")
    s.enemy("mage", 16.4, 2)
    s.enemy("rogue", 30, 8, zone_half_width=3.5)
    s.enemy("minion", 45.5, 10, zone_half_width=1.8)
    s.thing("lift", "Montacarichi", 21, 2.5, travel=vec(0, 5.5, 0))
    s.thing("crumbling_slab", "Lastra0", 39.6, 9)
    s.thing("crumbling_slab", "Lastra1", 32.5, 11)
    s.ember("montacarichi", 21, 11.2)
    s.ember("lastra", 42.8, 12.6)
    s.ember("guglia", 27.6, 15.3)
    s.entry("from_radura", 2, 0)
    s.entry("from_passo", 50.6, 10, -1)
    s.night_fire(35.1, 8)
    s.exit("VersoRadura", -1.5, 0, "radura", "from_mura")
    s.exit("VersoPasso", 53.5, 10, "passo", "from_mura")
    s.done()


@room
def cripta():
    s = RoomScene("cripta", (-2, -5, 66, 24), "La Cripta Dimenticata", "dungeon", True)
    s.outside(-6, (30, 5, -3))
    s.back(-6, -1.25, 37, 4)
    for left, right in ((10, 18), (20, 27), (39, 56)):
        s.abyss(left, right)
    walls = ("wall_lancets", "wall_rose", "wall_lancets", "wall_lancets", "wall_rose", "wall_lancets", "wall_lancets")
    for k, wall in enumerate(walls):
        x = -1.0 + 11 * k
        s.put("nave_floor", x, -1.2, -9)
        s.put("vault", x, 0.0, -9)
        s.put(wall, x, -1.2, -15.2)
        s.put("triforium", x, 14.15, -4.6)
        s.put("arcade_broken" if k in (2, 5) else "arcade", x, 0, -4.6)
        s.put("pier", x - 5.5, -1.2, -4.6, 0, (1, 1.18, 1))
    s.put("pier", 70.5, -1.2, -4.6, 0, (1, 1.18, 1))
    s.put("king_statue", 10.0, -1.2, -9.6, 12, 1.1)
    s.put("king_statue", 32.0, -1.2, -9.6, -10, 1.1)
    s.put("king_fallen", 45.0, -1.2, -8.8, 14, 1.0)
    s.put("royal_tomb", 5.2, 0, -3.0, -8, 0.7)
    s.put("open_tomb", 32.4, 0, -2.5, 8, 0.72)
    s.put("coffin_upright", 29.0, 0, -2.6, -12)
    s.put("royal_tomb", 65.0, 0, -3.2, -10, 0.72)
    s.put("king_statue", 57.6, 0, -3.0, 14, 0.62)
    s.put("king_statue", 63.0, 0, -3.0, -14, 0.62)
    for x, y, k in ((8.6, 0, 0.8), (36.8, 0, 0.8), (58.9, 0, 0.7), (61.6, 0, 0.7), (32.0, 6, 0.7)):
        s.put("candles", x, y, -2.2, x * 17, k)
        s.fire(x, y + 1.3, -1.6, 1.5, 5)
    s.put("skull_pile", 28.0, 0, -2.2, 0, 0.7)
    s.put("urns", 1.0, 0, -2.3, 0, 0.8)
    s.put("roots", 21.0, 15.0, -4.8, 0, 0.9)
    s.put("roots", 49.0, 15.4, -4.8, 160, 1.0)
    for x, y in ((14.4, 5.0), (43.6, 5.6), (51.0, 5.0)):
        s.put("chains", x, y, -3.0)
    for x in (4.5, 37.5, 59.5):
        s.torch(x, 3.4, -3.4)
    for x in (10, 43):
        s.put("res://world/crypt/rose_light.tscn", x, 7.6, -14.4, group="Lights")
    for x in (21, 32, 54):
        s.window(x, 8.6, -14.4)
    s.put("res://world/crypt/chandelier.tscn", 21, 10.4, -8.6, 20, group="Lights")
    s.put("res://world/crypt/chandelier.tscn", 54, 10.4, -8.6, -10, group="Lights")
    s.air(31, 6, 76, 34, ambient_color="Color(0.18, 0.21, 0.46, 1)")
    s.stele(3.2, 0, "Qui dormivano i re prima di Aldric.\nQuando il sole si fermò, anche loro aprirono gli occhi.")
    for name, x, y in (("Lastra0", 12.5, 1), ("Lastra1", 24.5, 1.5), ("Lastra2", 41.5, 1), ("Lastra3", 47, 2.5), ("Lastra4", 52.5, 1)):
        s.thing("crumbling_slab", name, x, y)
    s.enemy("armored", 32, 0, zone_half_width=4.5)
    s.enemy("mage", 31.6, 6)
    s.enemy("mage", 57.6, 0)
    s.ember("abisso", 19, 3.4)
    s.ember("loggia", 30, 7.3)
    s.ember("lastre", 47, 5.6)
    s.thing("pickup", "Cuore", 60.3, 0, item='"heart"', flag='"heart_cripta"')
    # Il segreto del Mago: un cuore in vista che nessun salto raggiunge, e granelli di luce dove manca un gradino.
    s.thing("hidden_slab", "LastraDelLume", 59.1, 3.2)
    s.thing("pickup", "CuoreDelLume", 63.2, 7, item='"heart"', flag='"heart_lume"', trigger_height=2.0)
    s.put("sea_lantern", 64.4, 7, -1.2, 180, 0.62)
    s.entry("from_d1", 2, 0)
    s.exit("VersoD1", -1.5, 0, "d1", "from_cripta")
    s.night_fire(37.6, 0)
    s.done()


@room
def faro_scogliera():
    s = RoomScene("faro_scogliera", (-2, -5, 90, 17), "La Scogliera", script="res://rooms/coast_room.gd")
    s.outside(12, (40, 2.2, -1.5), below=2.4)
    s.shore(-14, 118)
    s.layer("Sottobosco", "Scenery", ["Rock_3_M", "Rock_3_K", "Bush_2_A"], (-8, -6.5, 104, 2.6), 46, [], (0.7, 1.4), "forest_near", 171, -0.45)
    s.layer("PrimoPiano", "Scenery", ["Grass_2_A", "Grass_1_A"], (-8, 4.5, 104, 2), 130, [], (1.2, 2.0), "silhouette", 172, -1.9, front=True)
    for x, y, ry, k in ((-1, -3.2, 0, 0.95), (13, -4.4, 40, 0.9), (31.5, -3.0, 170, 0.9), (46, -4.6, 25, 0.95), (62, -3.2, -20, 1.0), (76, -3.6, 100, 0.95)):
        s.put("basalt", x, y, -8, ry, k)
    # Accanto a ogni riparo un guardiano di pietra con il suo lume: dice "fermati qui" senza parole.
    for x, ry in ((15.4, 0), (25.4, 14), (38.4, 0), (54.2, 10), (68.2, -10)):
        s.put("cloak_statue", x, 0, -1.7, ry)
        s.fire(x - 0.6, 1.3, -1.0, 1.5, 5)
    for x, ry in ((20.6, 0), (48.6, 0), (75.4, 180)):
        s.put("sea_lantern", x, 0, -2.0, ry)
        s.fire(x + (1.2 if ry == 0 else -1.2), 3.2, -1.4, 1.5, 5)
    s.put("graves", 11.2, 0, -2.2, 0, 0.7)
    s.put("battlefield", 46.8, 0, -2.1, 0, 0.75)
    s.put("graves", 59.0, 0, -2.0, 180, 0.7)
    # La porta della torre, con il basalto che la stringe.
    s.put("castle_portal", 87.6, 0, -3.4, 0, 0.86)
    s.put("rampart", 95.0, 0, -3.8, 0, 1.0)
    for x in (83.4, 91.6):
        s.put("res://world/crypt/brazier.tscn", x, 0, -2.4, group="Lights")
    s.brazier("BraciereA", 6, 0, "scogliera_a", lit=True)
    s.brazier("BraciereB", 44, 0, "scogliera_b", "faro/scogliera_b")
    s.brazier("BraciereC", 80, 0, "scogliera_c", "faro/scogliera_c")
    s.star("scoglio", 2.4, 7.8, 5.4, 3.3)
    s.stele(3.6, 0, "Cent'anni ho tenuto acceso un lume sotto il sole.\nNessuno se n'è mai accorto.")
    s.wind("Vento", 8, 86, 0, 11, gust_on_first_entry="true")
    s.enemy("minion", 50, 0, zone_half_width=3.0)
    s.enemy("rogue", 74.5, 0, zone_half_width=3.0)
    s.entry("start", 2, 0)
    s.entry("from_scala", 83, 0, -1)
    s.exit("VersoScala", 87, 0, "faro_scala", "from_scogliera")
    s.done()


@room
def faro_scala():
    s = RoomScene("faro_scala", (-2, -5, 42, 48), "La Scala dei Guardiani", "dungeon", True, script="res://rooms/stair_room.gd")
    s.outside(0, (18, 3, -3), below=6)
    s.back(-6, -2.05, 25, 4)
    for y in (-2, 18, 38):
        s.put("faro_well", 18, y, -7)
    # Il meccanismo della lente: ruote ferme da quando il sole si è fermato.
    s.put("faro_weight", 15.5, 36, -13, 0, 1.5)
    for name, x, y, z, k in (("Ruota1", 9.5, 37.5, -11, 1.0), ("Ruota2", 15.3, 39.4, -11.4, 0.9), ("Ruota3", 21.5, 37.0, -11, 1.15), ("Ruota4", 6.0, 24.8, -12, 0.8), ("Ruota5", 11.0, 26.2, -12.3, 1.0)):
        s.put("faro_gear", x, y, z, 0, k, name=name)
    for k, (y, side) in enumerate(((0, 1), (10, -1), (20, 1)), 1):
        def at(x):
            return x if side > 0 else 36 - x
        s.brazier(f"Braciere{k}", at(23), y, f"scala_{k}", f"faro/scala_{k}")
        s.thing("breakable_rock", f"Masso{k}", at(26) - (0 if side > 0 else 2), y + 4, gone_flag='"faro/cancello"', cells="Vector2i(1, 2)")
        s.wind(f"Vento{k}", 0, 36, y, 6, reach=40.0, direction=-side)
        s.put("wind_window", at(36.3), y, 0, 0 if side > 0 else 180, name=f"Finestra{k}")
        s.put("cloak_statue", at(16.6), y, -1.7, 0)
        s.fire(at(16.6) - 0.6, y + 1.3, -1.0, 1.4, 5)
        s.torch(at(10), y + 3.4, -3.3)
        s.put("rubble", at(29.4), y, -2.4, 40 * k, 0.6)
    s.put("graves", 6.4, 0, -2.4, 0, 0.7)
    s.put("chains", 24.6, 8.0, -3.2)
    s.put("chains", 14.0, 28.0, -3.2)
    s.put("skull_pile", 24.4, 10, -2.4, 20, 0.6)
    s.put("sea_lantern", 24.4, 30, -2.0)
    s.fire(25.6, 33.2, -1.4, 1.6, 6)
    s.put("castle_portal", 13.0, 30, -3.2, 0, 0.7)
    s.air(18, 20, 60, 70, ambient_color="Color(0.27, 0.33, 0.72, 1)")
    # Lumi lontani sulle scale di fondo: scaldano la pietra e danno la misura della torre.
    for x, y in ((29, 6.5), (7, 9.5), (33, 15.5), (13, 18.5), (28, 26.5), (5, 29.0), (31, 36.5), (12, 39.5)):
        s.fire(x, y, -17, 5.0, 13)
    s.stele(5.4, 0, "Un masso ferma il vento.\nToglilo, e dovrai fermarlo tu.")
    s.enemy("armored", 22.6, 10, zone_half_width=3.5)
    s.enemy("mage", 14.0, 20)
    s.thing("gate", "Cancello", 21, 30, open_flag='"faro/cancello"')
    s.node("Serratura", "Actors", kind="Node", script=s.ext("res://world/flame/brazier_lock.gd", "Script"),
           needs='Array[String](["faro/scala_1", "faro/scala_2", "faro/scala_3"])', opens='"faro/cancello"')
    s.entry("from_scogliera", 2, 0)
    s.entry("from_lanterna", 17, 30)
    s.star("ruota", 14.2, 37.8, 17.4, 33.3)
    s.exit("VersoLanterna", 12.6, 30, "faro_lanterna", "from_scala", 5)
    s.exit("VersoScogliera", -1.5, 0, "faro_scogliera", "from_scala", 4)
    s.done()


@room
def faro_lanterna():
    s = RoomScene("faro_lanterna", (-2, -5, 48, 20), "La Lanterna", script="res://rooms/coast_room.gd",
                  show_tower="false", colossus_x=34.0, mist_height=-6.0)
    # Dalla cima il lago è lontano, e il colosso si guarda quasi negli occhi.
    s.outside(12, (18, 3, -3), below=9)
    for x in (-2, 6, 14, 22):
        s.put("lantern_bay", x, 0, -3.6)
    s.put("lantern_bay", 42, 0, -3.4, 0, (0.62, 0.8, 0.8))
    # Cent'anni di candele: la strada di chi non ha mai lasciato spegnere la luce.
    for k, (x, z) in enumerate(((0.6, -2.4), (9.6, -2.6), (14.4, -2.3), (21.4, -2.6), (26.6, -2.2))):
        s.put("candles", x, 0, z, 70 * k, 0.75 + 0.1 * (k % 3))
        s.fire(x, 1.2, z + 1.0, 1.7, 6)
    for x, y in ((11.0, 13.4), (19.4, 13.0), (27.0, 12.4)):
        s.put("chains", x, y, -3.0)
    s.put("faro_gear", 24.4, 1.4, -2.9, 24, 0.55, rx=-18)
    s.put("rubble", 28.4, 0, -2.4, 40, 0.7)
    s.put("cloak_statue", 1.8, 0, -2.0, 0, 0.9)
    s.put("skull_pile", 17.4, 0, -2.6, 30, 0.5)
    s.brazier("Braciere", 4, 0, "lanterna", "faro/lanterna")
    s.stele(1.8, 0, "Se leggi questo, la notte è venuta.\nSpegni pure me, ma non il lume.")
    s.thing("gate", "Ingresso", 7, 0, starts_open="true")
    s.wind("Vento", 8, 31, 0, 11, period=5.0)
    s.node("Guardiano", "Actors", s.ext("res://enemies/keeper.tscn"), node_paths=["wind"], position=vec(18, 0.05, 0), defeat_flag='"faro/guardiano"',
           posts="Array[float]([11.0, 18.0, 25.0])", wind='NodePath("../Vento")')
    s.node("Arena", "Actors", kind="Area3D", node_paths=["keeper", "entrance"], position=vec(9.5, 3, 0),
           script=s.ext("res://rooms/keeper_arena.gd", "Script"), keeper='NodePath("../Guardiano")', entrance='NodePath("../Ingresso")')
    s.node("Zona", "Actors/Arena", kind="CollisionShape3D", shape=s.box_shape("arena", 2, 12, 4))
    s.node("Faro", "Actors", s.ext("res://world/flame/beacon.tscn"), position=vec(39.0, 0, 0))
    s.star("cima", 0.6, 7.8, 3.6, 3.3)
    s.entry("from_scala", 2, 0)
    s.exit("VersoScala", -1.5, 0, "faro_scala", "from_lanterna", 6)
    s.done()


@room
def title():
    s = RoomScene.stage("title", "res://ui/title.gd")
    s.outside(-17, (12, 2.6, -1.5), (12, 5, -2))
    s.shore(-20, 80)
    s.block("Riva", -14, 0, 30, 3)
    s.knight(12.4, 0, -0.6)
    forest(s, -18, 46, [(-2, 24)], 90, 0.9)
    s.put("camp", 15.4, 0, -1.7)
    s.fire(15.4, 0.5, -1.5, 2.2, 7, True)
    s.put("graves", 6.0, 0, -2.2, 0, 0.8)
    s.put("war_banner", 18.8, 0, -2.6, 16, 0.9)
    s.put("pier_broken", 21.6, -0.9, -6.6, 0, 0.9)
    s.put("king_fallen", 24.5, -1.0, -7.5, -20, 0.6)
    s.save("ui/title.tscn")


def lake_shore(name):
    """Oltre il cancello, in riva al lago: lo stesso posto per tutti e due i finali."""
    s = RoomScene.stage(name, f"res://ui/{name}.gd")
    s.outside(-26, (6, 3, -1.5))
    s.block("Riva", -26, 0, 17, 3)
    s.shore(-46, 40)
    s.block("Sponda", 8, -2, 6, 2, z=-1.5)
    s.knight(5.2, 0, 0)
    s.put("castle_portal", -9.0, 0, -3.2, 0, 0.95)
    s.put("rampart", -20.5, 0, -3.6, 0, 1.0)
    s.put("war_banner", -1.8, 0, -2.6, 14, 1.0)
    s.put("king_fallen", 15.5, -2.2, -7.5, -24, 0.55)
    s.put("graves", 1.4, 0, -2.2, 0, 0.7)
    for x in (-12.6, -5.2):
        s.put("res://world/crypt/brazier.tscn", x, 0, -2.2, group="Lights")
    s.layer("Sottobosco", "Scenery", ["Rock_3_M", "Rock_3_K", "Bush_2_A"], (-14, -6.5, 24, 2.4), 12, [], (0.7, 1.3), "forest_near", 95, -0.6)
    s.layer("PrimoPiano", "Scenery", ["Grass_2_A", "Grass_1_A"], (-16, 4.5, 44, 2), 70, [], (1.2, 2.2), "silhouette", 96, -1.9, front=True)
    s.save(f"ui/{name}.tscn")


@room
def ending():
    lake_shore("ending")


@room
def sunrise():
    lake_shore("sunrise")


for name in sys.argv[1:] or ROOMS:
    ROOMS[name]()
    print(name)
