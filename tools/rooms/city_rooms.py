"""Le stanze della città sommersa. Le piante e le strade stanno in layouts.json.

Quote uguali ovunque: acqua alta -0.6, media -5.6, bassa -10.6. Porte a 0, -5 e -10, così i due lati coincidono.
"""
import json

from room_scene import RoomScene, room
from scene_writer import vec

WARM = "Color(1, 0.62, 0.3, 1)"
SEA = "Color(0.4, 1, 0.9, 1)"
VIOLET = "Color(0.72, 0.55, 1, 1)"
#: Pezzo -> larghezza, spessore, quanto galleggia fuori dall'acqua.
FLOATS = {"raft": (3, 0.73, 0.35), "boat": (5, 1.3, 0.55), "barrel": (2, 1.0, 0.35)}
LEDGES = {"ladder_plank": (2.4, 0.15), "raft": (3, 0.73)}


class CityScene(RoomScene):
    def __init__(self, name, bounds, title, music="city", interior=False, shaft=None, aside=0, climb=None):
        self.limits, self.shaft, self.aside, self.climb = bounds, shaft, aside, climb
        super().__init__(name, bounds, title, music, interior, "res://rooms/city_room.gd")

    def begin(self):
        """Prima l'acqua: chi galleggia, e gli anemoni, le chiedono subito dov'è."""
        x, _, wide, _ = self.limits
        self.outside(x + wide / 2 - 26 + self.aside, **({"climb": "Vector3(%g, %g, %g)" % self.climb} if self.climb else {}))
        self.water()

    def water(self):
        self.node("Acqua", ".", kind="Node3D", script=self.ext("res://world/water/water.gd", "Script"),
                  **({"shaft": "Vector2(%g, %g)" % self.shaft} if self.shaft else {}))

    def bell(self, name, level, x, y, gag=""):
        self.put("bell_frame", x, y, -1.7)
        self.node(name, "Actors", self.ext("res://world/water/water_bell.tscn"), position=vec(x, y + 3.72, -1.7), level=level,
                  gagged_until=json.dumps(gag))

    def float(self, name, piece, x, rest, z=0):
        wide, thick, above = FLOATS[piece]
        self.node(name, "Actors", kind="AnimatableBody3D", position=vec(x, rest, z), collision_mask=0,
                  script=self.ext("res://world/water/floater.gd", "Script"), model=self.ext(f"res://assets/city/{piece}.glb"),
                  size=f"Vector2({wide}, {thick})", above=above, rest_y=float(rest))

    def ledge(self, x, y, piece="ladder_plank", pieces=1):
        wide, thick = LEDGES[piece]
        self.node(self.label("appoggio"), "Actors", kind="StaticBody3D", position=vec(x, y, 0), collision_mask=0,
                  script=self.ext("res://world/city/ledge.gd", "Script"), model=self.ext(f"res://assets/city/{piece}.glb"),
                  size=f"Vector2({wide}, {thick})", pieces=pieces)

    def switch(self, name, piece, x, y, flag, z=-1.2):
        self.node(name, "Actors", kind="Node3D", position=vec(x, y, z), script=self.ext("res://world/hit_switch.gd", "Script"),
                  flag=json.dumps(flag), model=self.ext(f"res://assets/city/{piece}.glb"))

    def dry(self, x, y):
        """Il posto dove l'acqua non arriva mai."""
        self.entry("asciutto", x, y)

    def pocket(self, x, y, wide, tall):
        self.node(self.label("sacca"), "Actors", kind="Node3D", position=vec(x, y, 0),
                  script=self.ext("res://world/water/air_pocket.gd", "Script"), size=f"Vector2({wide:g}, {tall:g})")

    def anemone(self, name, x, y, hung=True, height=8):
        """Sull'asse appesa, oppure in una buca del fondo."""
        if hung:
            self.ledge(x, y)
        self.node(name, "Actors", kind="Node3D", position=vec(x, y, 0), script=self.ext("res://world/city/anemone.gd", "Script"), height=float(height))

    def loot(self, name, x, y):
        """Stella caduta a terra: niente pietre nascoste."""
        self.thing("star", name, x, round(y + 1.15, 2))

    def thief(self, x, y, spots, ways, hideouts, star=""):
        more = {"node_paths": ["star"], "star": f'NodePath("../{star}")'} if star else {}
        self.node(self.label("ladro"), "Actors", self.ext("res://enemies/raiders/thief.tscn"), position=vec(x, y, 0),
                  spots="Dictionary[String, Vector2]({%s})" % ", ".join(f'"{k}": Vector2({a:g}, {b:g})' for k, (a, b) in spots.items()),
                  ways="[%s]" % ", ".join('["%s", "%s"]' % tuple(w.split()) for w in ways),
                  hideouts="Array[String]([%s])" % ", ".join(f'"{h}"' for h in hideouts.split()), **more)

    def glow(self, x, y, z=-1.4, color=WARM, energy=3.0, reach=7):
        self.node(self.label("luce"), "Lights", kind="OmniLight3D", position=vec(x, y, z), light_color=color, light_energy=float(energy),
                  omni_range=float(reach), light_volumetric_fog_energy=0.0, light_specular=0.2)

    def lantern(self, x, y, z=-1.6):
        self.put("lantern", x, y, z)
        self.glow(x, y - 1.6, z + 0.8, energy=2.6, reach=6)

    def sea_light(self, x, y, z=-1.6, violet=False, size=1.0):
        """Una creatura che fa luce: sott'acqua è l'unica."""
        self.put("glow_creature", x, y, z, size=size)
        self.glow(x, y, z + 0.6, VIOLET if violet else SEA, 2.4, 7)

    def reef(self, x, y, z=-2.2, size=1.0, ry=0):
        self.put("coral", x, y, z, ry, size)
        self.put("seaweed", x + 1.3 * size, y, z - 0.4, ry * 2, size)

    def city(self, arcade=True, palace=True, basin=True, lamps=True, sky=True):
        """La città alle spalle, a strati, da un capo all'altro della stanza."""
        x0, _, wide, _ = self.limits
        x, k = x0 - 6, 0
        while x < x0 + wide + 6:
            if arcade:
                self.put("arcade_row", x, 0, -6.2)
                if lamps:
                    for dx in (6, 18):
                        self.glow(x + dx, 2.6, -8.2, energy=5.0 if (k + dx) % 4 else 3.2, reach=9)
            if palace:
                self.put("palace_wall", x, 0, -10.2)
            if basin:
                self.put("basin_wall", x, 0, -3.9)
            x += 24
            k += 1
        if sky:
            x = x0 + 10
            while x < x0 + wide + 20:
                self.put("skyline", x, 0, -13)
                x += 46
            self.put("far_city", x0 + wide / 2, 0, -26)


@room
def citta_approdo():
    s = CityScene("citta_approdo", (0, -12.6, 58, 23), "L'Approdo")
    s.city()
    # La barca con cui si arriva, legata dietro il molo.
    s.float("Arrivo", "boat", 3.4, -9.0, -5.2)
    s.put("balustrade", 9.8, 0, -2.3)
    s.put("balustrade", 20.0, 0, -2.3)
    s.put("banner", 13.8, 0, -3.0, 0, 0.8)
    s.put("crates", 22.4, 0, -2.0, 10, 0.8)
    s.put("column", 46.4, 0, -2.4)
    s.put("striped_arch", 53.6, 0, -2.4)
    for x, y in ((1.8, 5.4), (46.4, 6.0)):
        s.lantern(x, y, -2.2)
    s.reef(33, -10, -2.4, 1.1)
    s.reef(47.5, -10, -2.4, 1.0, 40)
    s.reef(54.6, -10, -2.6, 1.2, 90)
    s.put("broken_mosaic", 51, -9.9, -2.2)
    s.sea_light(45, -6.4)
    s.sea_light(53, -5.6, violet=True)
    s.sea_light(29.5, -8.0, -2.6)
    s.stele(9.2, 0, "Le nostre campane dicevano l'ora.\nQuando il sole si fermò, continuarono a dirla.")
    s.thing("checkpoint", "Fuoco", 6, 0)
    s.float("Barca", "boat", 32.6, -8)
    for x, y in ((37.7, -1), (40.9, -3.5), (37.7, -6)):
        s.ledge(x, y)
    s.node("Furto", "Actors", kind="Node3D", position=vec(21.4, 0, 0), script=s.ext("res://world/city/stolen_star.gd", "Script"),
           way="Array[Vector2]([Vector2(3.6, -0.5), Vector2(11.6, 0), Vector2(16.3, -1), Vector2(22.6, 0), Vector2(36, 0)])")
    s.loot("molo", 50, -10)
    s.entry("start", 3, 0)
    s.entry("checkpoint", 6, 0)
    s.dry(9, 0)
    s.entry("from_mercato", 54, 0, -1)
    s.entry("from_giardino", 54, -10, -1)
    s.exit("VersoMercato", 57.5, 0, "citta_mercato", "from_approdo", 10)
    s.exit("VersoGiardino", 57.5, -10, "citta_giardino", "from_approdo", 7)
    s.done()


@room
def citta_mercato():
    s = CityScene("citta_mercato", (0, -9.6, 60, 26), "Il Mercato")
    s.city()
    for x, k in ((4.4, 1.0), (15.4, 1.0), (31.2, 0.95)):
        s.put("raider_tent", x, 0, 0, 0, k)
    s.put("crates", 11.4, 0, -2.0, -8)
    s.put("crates", 37.2, 0, -2.1, 14, 0.9)
    s.put("crates", 29.4, -5, -2.0, 20, 0.9)
    s.put("banner", 2.6, 0, -2.8)
    s.put("banner", 40.0, 0, -2.8)
    for x, y in ((9.8, 5.2), (20.4, 5.0), (36.4, 5.0), (48.6, 6.0)):
        s.lantern(x, y)
    # La porta sommersa, sotto gli occhi di chi suona l'azzurra.
    s.put("sunken_door", 57.0, -5, -2.6)
    s.glow(56.0, -2.6, -1.0, "Color(0.4, 0.75, 1, 1)", 3.6, 7)
    s.reef(34, -5, -2.4, 0.9)
    s.reef(48.6, -5, -2.4, 1.0, 60)
    s.sea_light(40.5, -3.4)
    s.sea_light(28.6, -3.0, violet=True)
    s.put("copper_roof", 57, 8, -4.6, 0, 0.8)
    s.bell("Azzurra", 1, 43, 0)
    s.float("Zattera", "raft", 26.5, -4.27)
    for x, y in ((9.4, 2.6), (13.0, 3.0), (51.9, -2.5)):
        s.ledge(x, y)
    s.node("Scala", "Actors", kind="Node3D", position=vec(51.8, 8, 0), script=s.ext("res://world/city/rope_ladder.gd", "Script"),
           flag='"citta/scala"', planks="Array[Vector2]([Vector2(-1.4, -2.6), Vector2(-4.3, -5.3)])")
    s.loot("rubata", 17.6, 0)
    s.thief(18.6, 0, {"banchi": (7.4, 0), "strada": (18.6, 0), "tenda": (13, 3), "riva": (21, 0), "gradino": (23, -2.5), "via": (31, -5), "sotto": (44, -5),
                      "fondo": (55, -5), "terrazza": (31.4, 0), "campana": (41, 0), "bordo": (49, 0), "asse": (51.9, -2.5)},
            ["banchi strada", "banchi tenda", "strada tenda", "strada riva", "riva Zattera", "Zattera terrazza", "riva gradino", "gradino via", "via sotto",
             "sotto fondo", "terrazza campana", "campana bordo", "bordo asse", "asse fondo", "bordo fondo"],
            "tenda banchi bordo fondo via", star="rubata")
    s.enemy("raiders/bomber", 36.6, 0, zone_half_width=4.0)
    s.entry("from_approdo", 3.5, 0)
    s.dry(5.5, 0)
    s.entry("from_piazza", 56, -5, -1)
    s.entry("from_tetti", 56, 8, -1)
    s.exit("VersoApprodo", 0.5, 0, "citta_approdo", "from_mercato")
    s.exit("VersoPiazza", 59.5, -5, "citta_piazza", "from_mercato", 9)
    s.exit("VersoTetti", 59.5, 8, "citta_tetti", "from_mercato", 9)
    s.done()


@room
def citta_piazza():
    s = CityScene("citta_piazza", (0, -12.6, 84, 26), "La Piazza delle maree")
    s.city()
    s.put("dome", 39, 0, -8.6, 0, 1.6)
    for x in (17.4, 27.0, 57.0, 70.6):
        s.put("column", x, 0, -2.5)
    for x in (38.4, 45.6):
        s.put("balustrade", x, 0, -2.4)
    s.put("striped_arch", 42, -10, -2.9, 0, 1.25)
    for x, y in ((2.6, 7.6), (28.0, 5.4), (66.4, 5.6), (56.2, -2.2)):
        s.lantern(x, y)
    s.put("sunken_door", 23.0, -5, -2.7, 0, 0.55)
    s.put("sunken_door", 82.0, -5, -2.7, 0, 0.55)
    for x in (24.6, 79.4, 3.6):
        s.glow(x, -3.2, -0.8, "Color(0.4, 0.75, 1, 1)", 2.8, 6)
    s.put("sunken_door", 1.6, -5, -2.7, 0, 0.9)
    s.reef(33.6, -10, -2.3, 1.2)
    s.reef(47.0, -10, -2.5, 1.0, 70)
    s.reef(63.5, -10, -2.4, 0.9, 20)
    s.put("broken_mosaic", 40.5, -9.9, -2.1, 0, 1.2)
    s.sea_light(36.6, -7.4)
    s.sea_light(45.8, -6.4, violet=True)
    s.sea_light(58.6, -8.4, -1.8)
    s.sea_light(69.4, -8.4, -1.8, violet=True)
    s.put("striped_arch", 81, 0, -2.6, 0, 1.2)
    # Le tre catene, dalle case fino al cancello.
    for k, (flag, x, y, z, tilt) in enumerate((("citta/catena_tetti", 66.2, 9.6, -1.9, 34), ("citta/catena_giardino", 65.4, 6.4, -2.3, 58), ("citta/catena_cisterne", 81.6, 9.6, -2.0, -36))):
        s.node(f"Catena{k}", "Actors", kind="Node3D", position=vec(x, y, z), script=s.ext("res://world/city/chain.gd", "Script"), flag=json.dumps(flag), tilt=float(tilt))
    s.node("TreCatene", "Actors", kind="Node", script=s.ext("res://world/flame/brazier_lock.gd", "Script"),
           needs='Array[String](["citta/catena_tetti", "citta/catena_giardino", "citta/catena_cisterne"])', opens='"citta/cancello"')
    s.thing("gate", "Cancello", 74, 0, open_flag='"citta/cancello"')
    s.entry("from_campanile", 80, 0, -1)
    s.exit("VersoCampanile", 83.5, 0, "citta_campanile", "from_piazza", 12)
    s.thing("gate", "Grata", 74, -10, open_flag='"citta/scorciatoia"')
    s.stele(27.0, 0, "Il Re ordinò il silenzio. Suonammo più forte.\nAllora mandò l'acqua.")
    s.night_fire(23.6, 0)
    s.bell("Oro", 0, 19.4, 0)
    s.bell("Azzurra", 1, 42, 0)
    s.bell("Rossa", 2, 60.4, 0, "citta/rossa")
    s.float("Zattera", "boat", 11.4, -3.7)
    s.ledge(6.4, 1.4)
    for x, y in ((29.8, 1), (34.4, -2.5), (53.8, 1), (49.4, -2.5)):
        s.ledge(x, y)
    s.loot("vasca", 40, -10)
    s.enemy("raiders/bomber", 67, 0, zone_half_width=3.0)
    s.thief(62, -5, {"portico": (62, -5), "porta": (72, -5), "cornice": (54, -5), "asse": (49.4, -2.5), "ponte": (46.8, 0), "vasca": (45, -10), "gradino": (49, -7.5)},
            ["portico porta", "portico cornice", "cornice asse", "asse ponte", "cornice gradino", "gradino vasca", "gradino asse"], "porta ponte vasca cornice")
    s.entry("from_mercato", 3.5, -5)
    s.entry("from_tetti", 3.2, 3)
    s.entry("from_giardino", 26, -5)
    s.entry("from_cantiere", 80, -5, -1)
    s.entry("from_cisterne", 80, -10, -1)
    s.dry(38.5, 0)
    s.exit("VersoMercato", 0.5, -5, "citta_mercato", "from_piazza", 5.5)
    s.exit("VersoTetti", 0.5, 3, "citta_tetti", "from_piazza", 10)
    s.exit("VersoGiardino", 23, -5, "citta_giardino", "from_piazza", 2.9)
    s.exit("VersoCantiere", 83.5, -5, "citta_cantiere", "from_piazza", 2.9)
    s.exit("VersoCisterne", 83.5, -10, "citta_cisterne", "from_piazza", 2.9)
    s.done()


@room
def citta_tetti():
    s = CityScene("citta_tetti", (0, -7.4, 90, 27), "I Tetti di rame")
    s.city(arcade=False, palace=False, basin=False)
    for x, y, k in ((5, 8, 1.1), (28, 7, 1.3), (47, 2, 1.0), (64, 2, 0.9), (84, 3, 1.1)):
        s.put("copper_roof", x, y - 1.2, -5.0, 0, k)
    for x, y, k in ((12, 6, 1.5), (39, 3, 1.2), (56, -2, 1.9), (71, -2, 1.5), (75, 13.2, 0.9)):
        s.put("dome", x, y, -8.5 if y < 10 else -2.4, 0, k)
    for x, y in ((2.6, 11.8), (10.4, 11.8), (33.6, 11.0), (49.0, 6.6), (66.0, 6.4), (87.6, 7.2)):
        s.lantern(x, y, -2.0)
    for x, y in ((22.5, 6.7), (31.0, 6.7), (45.0, 1.7), (62.0, 1.7), (79.0, 2.7)):
        s.put("gutter", x, y, 1.1)
    s.put("banner", 34.8, 7, -2.6)
    s.put("crates", 87.0, 3, -2.2, 10, 0.8)
    s.sea_light(5.4, -3.0)
    s.reef(8.2, -5, -2.2, 0.9)
    s.sea_light(15.0, -3.4, violet=True)
    s.night_fire(6.4, 8)
    s.switch("Fermo", "winch", 9.0, 8, "citta/scala", -1.5)
    s.switch("Argano", "winch", 13.6, 8, "citta/catena_tetti", -1.5)
    s.float("Barile", "barrel", 56, -30)
    s.float("Barile2", "barrel", 71, -30)
    for x, y in ((18.8, 5.4), (16.6, 2.8), (18.8, 0.2), (15.8, -2.4), (82, 5.6), (79, 8.2), (82.4, 10.8)):
        s.ledge(x, y)
    s.enemy("raiders/charger", 29, 7, zone_half_width=6.5)
    s.loot("cupola", 74.4, 13.2)
    s.loot("gronda", 2.6, -5)
    s.entry("from_mercato", 3.5, 8)
    s.dry(11.2, 8)
    s.entry("from_piazza", 86, 3, -1)
    s.exit("VersoMercato", 0.5, 8, "citta_mercato", "from_tetti", 11)
    s.exit("VersoPiazza", 89.5, 3, "citta_piazza", "from_tetti", 16)
    s.done()


@room
def citta_giardino():
    s = CityScene("citta_giardino", (0, -12.6, 76, 25), "Il Giardino di corallo")
    s.city(palace=False)
    for x, y, k, ry in ((3.5, -5, 0.9, 0), (9.0, -10, 1.4, 30), (21.5, -5, 1.0, 80), (24.5, -10, 1.5, 200), (34, -10, 1.7, 120), (36.4, -10, 1.0, 20), (48, 0, 0.9, 10),
                       (53.0, 0, 0.8, 140), (66, -5, 1.3, 60), (72, -5, 0.9, 210)):
        s.reef(x, y, -2.4, k, ry)
    for x, y, v in ((12.6, -6.0, False), (21.0, -8.6, True), (30.0, -4.0, False), (35.0, -8.0, True), (64.6, -2.4, False), (5.0, -8.6, True), (71.4, -3.0, True)):
        s.sea_light(x, y, -1.8, v)
    s.put("sunken_door", 2.2, -5, -2.7, 0, 0.7)
    s.put("broken_mosaic", 31.5, -9.9, -2.2, 0, 1.2)
    for x, y in ((46.4, 5.6), (56.4, 5.6), (22.4, 5.2)):
        s.lantern(x, y)
    s.put("column", 57.0, 0, -2.6)
    s.night_fire(48.4, 0)
    s.bell("Azzurra", 1, 55, 0)
    # Senza, con l'acqua alta qui si arriverebbe solo viaggiando fra i fuochi: e la stella degli anemoni la vuole alta.
    s.bell("Oro", 0, 46.4, 0)
    s.ledge(23.5, 0.5, "raft")
    s.switch("Argano", "winch", 22.8, 0.5, "citta/catena_giardino")
    s.anemone("Media1", 38.6, -6.2)
    s.anemone("Media2", 31, -6.2)
    s.anemone("Media3", 27, -6.2)
    s.anemone("Bassa1", 41.6, -11.2, False, 9)
    s.anemone("Bassa2", 14, -11.2, False)
    s.anemone("Alta1", 62, -1.2)
    s.anemone("Alta2", 69, -1.2)
    s.ledge(43.9, -3)
    s.loot("anemone", 70.6, 7.45)
    s.star("lume", 46, 7.8, 49, 3.3)
    for name, x in (("Archivio1", 5.9), ("Archivio2", 9.9), ("Archivio3", 13.9)):
        s.thing("hidden_slab", name, x, -5)
    s.enemy("raiders/bomber", 65.5, -5, zone_half_width=3.0)
    s.enemy("raiders/bomber", 21.2, -5, zone_half_width=1.5)
    s.thief(33, -10, {"fondo": (33, -10), "porta": (6, -10), "vicolo": (10, -10), "muro": (22, -10), "conca": (44, -10), "scuro": (56, -10)},
            ["fondo muro", "muro vicolo", "vicolo porta", "fondo conca", "conca scuro"], "vicolo scuro muro fondo")
    s.dry(51.6, 0)
    s.entry("from_piazza", 72, -5, -1)
    s.entry("from_approdo", 3.5, -10)
    s.entry("from_archivio", 3, -5)
    s.exit("VersoPiazza", 75.5, -5, "citta_piazza", "from_giardino", 3.0)
    s.exit("VersoApprodo", 0.5, -10, "citta_approdo", "from_giardino", 2.9)
    s.exit("VersoArchivio", 0.5, -5, "citta_archivio", "from_giardino", 8)
    s.done()


@room
def citta_cantiere():
    s = CityScene("citta_cantiere", (0, -12.6, 76, 27), "Il Cantiere dei relitti")
    s.city(arcade=False)
    s.put("ship_upright", 46.5, 0.2, -3.4, 0, (1.35, 1, 0.8))
    s.put("mast", 44, 6.4, -2.2)
    s.put("ship_tilted", 64, -10.4, -4.4)
    s.put("ship_tilted", 31, -10.4, -5.4, 180, 0.9)
    s.put("ship_upright", 14, -1.6, -7.8, 0, 0.9)
    for x, y, ry in ((21.6, 0, 8), (9.0, -5, -12), (37.4, 6.6, 0), (68.4, -10, 20)):
        s.put("crates", x, y, -1.9, ry, 0.8)
    s.put("banner", 41.0, 6.6, -2.4)
    s.put("giant_chain", 58, 9.0, -3.0, 0, 1.3)
    for x, y in ((12.8, 5.2), (25.4, 5.6), (40.0, 10.8), (51.6, 11.2), (3.2, -1.6)):
        s.lantern(x, y)
    s.reef(33.4, -10, -2.3, 1.1)
    s.reef(57.4, -10, -2.3, 1.2, 50)
    s.sea_light(37.6, -6.8)
    s.sea_light(48.0, -7.6, violet=True)
    s.sea_light(61.0, -7.2)
    s.put("sunken_door", 1.6, -5, -2.7, 0, 0.9)
    s.put("sunken_door", 74.4, -10, -2.7, 0, 0.9)
    s.glow(73.6, -7.8, -0.8, "Color(1, 0.4, 0.3, 1)", 2.6, 6)
    s.night_fire(14.6, 0)
    s.bell("Azzurra", 1, 18.6, 0)
    s.ledge(27.5, 2.2, "raft")
    s.ledge(32.5, 4.4, "raft")
    s.ledge(46.5, 6.6, "raft", 7)
    s.bell("Rossa", 2, 55, 6.6)
    s.enemy("raiders/anchor_orc", 46, 6.6, zone_half_width=4.0)
    s.loot("rubata", 21.4, 0)
    s.thief(22.6, 0, {"banchina": (22.6, 0), "gradino": (25, -2.5), "molo": (27, -5), "basso": (29, -7.5), "fondo": (34, -10), "chiglia": (50, -10), "scuro": (66, -10),
                      "impalcato": (27.5, 2.2), "ponteggio": (32.5, 4.4), "ponte": (37.4, 6.6)},
            ["banchina gradino", "gradino molo", "molo basso", "basso fondo", "fondo chiglia", "chiglia scuro", "banchina impalcato", "impalcato ponteggio", "ponteggio ponte",
             "impalcato gradino"], "ponte molo fondo scuro impalcato", star="rubata")
    s.dry(12.8, 0)
    s.entry("from_piazza", 3.5, -5)
    s.entry("from_cisterne", 72, -10, -1)
    s.exit("VersoPiazza", 0.5, -5, "citta_piazza", "from_cantiere", 10)
    s.exit("VersoCisterne", 75.5, -10, "citta_cisterne", "from_cantiere", 10)
    s.done()


@room
def citta_cisterne():
    s = CityScene("citta_cisterne", (0, -13.6, 112, 21), "Le Cisterne", interior=True)
    s.back(-8, 12, 64, 13)
    x = -4
    while x < 116:
        s.put("cistern_vault", x, -10.4, -3.4)
        x += 8
    for x in (9.5, 24, 31, 44.4, 57.6, 90, 97.5, 104):
        s.put("cistern_column", x, -10, -2.6)
    s.air(56, -2, 124, 26, ambient_color="Color(0.10, 0.16, 0.30, 1)", ambient_energy=0.32, haze_density=0.012, fill_energy=0.12)
    for x, y, v in ((3.4, -7.4, False), (10.6, -8.2, True), (16, -11.2, False), (21.5, -7.6, False), (28.4, -7.2, True), (34, -7.8, False), (38, -11.2, True),
                    (43.0, -7.8, False), (60.4, -7.0, True), (68.6, -7.4, False), (75.0, -1.8, True), (81.0, -7.4, False), (90.0, -6.4, True), (96.0, -7.4, False),
                    (102.0, -4.4, True), (108.6, -7.4, False), (66.6, -2.0, False), (84.4, -2.2, False)):
        s.sea_light(x, y, -1.4, v)
    s.sea_light(55.0, -7.6, -1.8)
    s.put("barnacles", 26.6, -10, -2.0)
    s.put("barnacles", 93.4, -10, -2.0, 90)
    s.pocket(50.5, -10, 11, 6)
    s.night_fire(48.4, -10)
    s.bell("Rossa", 2, 52.6, -10)
    s.dry(46.6, -10)
    s.enemy("raiders/anchor_orc", 27, -10, zone_half_width=6.0)
    s.enemy("raiders/bomber", 65.3, -4, zone_half_width=0.5)
    s.enemy("raiders/bomber", 101.0, -6.2, zone_half_width=1.8)
    s.enemy("raiders/charger", 95, -10, zone_half_width=10.0)
    s.thief(62, -10, {"mura": (62, -10), "colonna": (57.5, -10), "asse": (58, -7.4), "sopra": (60.7, -5.3), "tetto": (68, -4), "argano": (72, -4)},
            ["mura colonna", "colonna asse", "asse sopra", "mura asse", "sopra tetto", "tetto argano"], "argano colonna mura tetto")
    for x, y in ((58, -7.4), (60.7, -5.3), (88.4, -5.1), (91.2, -6.8)):
        s.ledge(x, y)
    s.ledge(101, -6.2, "raft", 2)
    s.thing("breakable_rock", "MassoArchivio", 64, -6, flag='"rock_archivio"', cells="Vector2i(1, 2)")
    s.thing("breakable_rock", "MassoStella", 84, -6, flag='"rock_cisterne"', cells="Vector2i(1, 2)")
    s.loot("masso", 80, -10)
    s.switch("Argano", "winch", 75, -4, "citta/catena_cisterne")
    s.switch("Chiavistello", "winch", 105.6, -10, "citta/scorciatoia", -1.5)
    s.entry("from_cantiere", 3.5, -10)
    s.entry("from_archivio", 68.2, -10, -1)
    s.entry("from_piazza", 108.6, -10, -1)
    s.exit("VersoCantiere", 0.5, -10, "citta_cantiere", "from_cisterne", 8)
    s.exit("VersoArchivio", 71, -10, "citta_archivio", "from_cisterne", 3.9)
    s.exit("VersoPiazza", 111.5, -10, "citta_piazza", "from_cisterne", 8)
    s.done()


@room
def citta_archivio():
    s = CityScene("citta_archivio", (0, -12.6, 60, 25), "L'Archivio", interior=True)
    s.city(arcade=False, palace=False, sky=False)
    s.back(-6, 14, 34, 8)
    for x in (2.6, 6.8, 11.0):
        s.put("book_shelf", x, -5, -2.9, 0, 1.0)
        s.put("book_shelf", x, -0.4, -2.9, 0, 1.0)
    for x in (39.4, 43.6, 47.8, 52.0, 56.2):
        s.put("book_shelf", x, 0 if x < 40 else -5, -2.9, 0, 1.0)
    for x in (14.8, 20.8, 27.4, 34.8):
        s.put("column", x, 0, -2.7)
    s.air(30, 0, 72, 30, ambient_color="Color(0.18, 0.2, 0.4, 1)", ambient_energy=0.5, haze_density=0.01, fill_energy=0.25)
    for x, y in ((3.0, 7.4), (12.6, 4.4), (22.4, 4.6), (35.8, 4.6), (44.0, -0.8), (53.0, -0.8)):
        s.lantern(x, y)
    s.sea_light(8.4, -3.2)
    s.sea_light(44.0, -8.2, violet=True)
    s.sea_light(53.0, -8.4)
    s.node("Mosaici", "Actors", kind="Node3D", position=vec(24.6, 8.1, -2.6), script=s.ext("res://world/city/mosaic_puzzle.gd", "Script"))
    s.stele(21.0, 0, "Leggi il cielo da sinistra, come un libro.\nPoi suonalo.")
    s.bell("Oro", 0, 18, 0)
    s.bell("Azzurra", 1, 24.4, 0)
    s.bell("Rossa", 2, 30.8, 0)
    s.float("Libri", "raft", 8, -4.27)
    for x, y in ((12.3, -2.5), (4.6, 2.2), (1.9, 4.7), (37.7, -2.5), (37.7, -7.5)):
        s.ledge(x, y)
    s.thing("gate", "Nicchia", 15, -5, open_flag='"citta/mosaico"')
    s.loot("mosaico", 18.2, -5)
    s.loot("scaffale", 4.6, 7.4)
    s.enemy("minion", 27, 0, zone_half_width=4.0)
    s.enemy("mage", 47, -5)
    s.dry(34.2, 0)
    s.entry("from_giardino", 56, -5, -1)
    s.entry("from_cisterne", 56, -10, -1)
    s.exit("VersoGiardino", 59.5, -5, "citta_giardino", "from_archivio", 8)
    s.exit("VersoCisterne", 59.5, -10, "citta_cisterne", "from_archivio", 2.9)
    s.done()


@room
def citta_campanile():
    s = CityScene("citta_campanile", (0, -5, 42, 46), "Il Campanile", shaft=(14, 40), aside=-30, climb=(12, 28, 20))
    s.city()
    # Dentro la torre: due piani di muro, poi la cella delle campane aperta sul lago.
    for y in (0, 12):
        s.put("tower_wall", 13, y, -4.6)
    s.back(13, 26, 14, 1)
    # Fra i due archi resta una finestra larga: lì, alla prima ora, il colosso guarda le stelle.
    s.put("striped_arch", 17.5, 26, -3.8, 0, 1.3)
    s.put("striped_arch", 35.4, 26, -4.0, 0, 1.6)
    for x in (21, 30.6):
        s.put("balustrade", x, 26, -3.6)
    for x in (16, 38):
        s.put("column", x, 0, -3.2)
    for x, y in ((19.5, 9.6), (34.6, 9.2), (17.2, 17.6), (36.2, 18.8), (31.6, 34.6)):
        s.lantern(x, y, -2.4)
    s.lantern(9.6, 5.4)
    s.glow(27, 5.5, 1.0, "Color(0.55, 0.65, 1, 1)", 2.6, 15)
    for x in (21.4, 23.6):
        s.put("chains", x, 13.0, -0.8)
    s.put("banner", 34.0, 6.4, -3.6)
    s.put("crates", 37.6, 0, -3.0, 20)
    s.night_fire(7, 0)
    s.dry(5, 0)
    s.thing("gate", "Grata", 13, 0, starts_open="true")
    for name, x in (("SporgenzaSx", 18), ("SporgenzaDx", 36)):
        s.node(name, "Actors", kind="AnimatableBody3D", position=vec(x, 3, 0), script=s.ext("res://world/city/falling_ledge.gd", "Script"))
    s.node("CampanaCaduta", "Actors", kind="Node3D", position=vec(27, 0, -2.4), script=s.ext("res://world/city/fallen_bell.gd", "Script"))
    s.node("Campanaro", "Actors", s.ext("res://enemies/raiders/ringer.tscn"), position=vec(32, 0.05, 0), defeat_flag='"citta/campanaro"', bell_x=27.0)
    s.node("Arena", "Actors", kind="Area3D", node_paths=["ringer", "bell", "entrance", "ledges"], position=vec(17.4, 6, 0),
           script=s.ext("res://rooms/ringer_arena.gd", "Script"), ringer='NodePath("../Campanaro")', bell='NodePath("../CampanaCaduta")',
           entrance='NodePath("../Grata")', ledges='[NodePath("../SporgenzaSx"), NodePath("../SporgenzaDx")]')
    s.node("Zona", "Actors/Arena", kind="CollisionShape3D", shape=s.box_shape("arena", 2, 12, 4))
    # La salita: la zattera scansa tre travi; la stella sta su un'asse a metà.
    s.node("Zattera", "Actors", kind="AnimatableBody3D", node_paths=["bell"], position=vec(22.5, 9, 0), collision_mask=0,
           script=s.ext("res://world/city/tower_raft.gd", "Script"), model=s.ext("res://assets/city/raft.glb"), size="Vector2(3, 0.73)", above=0.35, rest_y=9.0,
           bell='NodePath("../CampanaCaduta")',
           turns="Array[Vector2]([%s])" % ", ".join("Vector2(%g, %g)" % p for p in (
               (0.7, 22.5), (2.5, 22.5), (4.7, 25.2), (9, 25.2), (11.3, 23), (15.2, 23), (17.7, 25.4), (22, 25.4), (24.6, 28.3), (40, 28.3))))
    s.ledge(18.5, 8, "raft", 3)
    s.ledge(34, 14.5, "raft", 4)
    s.ledge(18.5, 21, "raft", 3)
    s.ledge(17, 12.4)
    s.loot("salita", 17, 12.4)
    s.stele(31.6, 26, "Se tornerà la notte, salite.\nLa prima ora tocca a voi.")
    s.node("CampanaGrande", "Actors", kind="Node3D", node_paths=["raft"], position=vec(35.4, 31.9, -2.9), script=s.ext("res://world/city/great_bell.gd", "Script"),
           raft='NodePath("../Zattera")')
    s.entry("from_piazza", 3, 0)
    s.exit("VersoPiazza", 0.5, 0, "citta_piazza", "from_campanile", 10)
    s.done()
