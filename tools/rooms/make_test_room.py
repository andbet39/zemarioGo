"""Prima versione di rooms/test_room.tscn. Attenzione: sovrascrive i ritocchi fatti a mano.

Dalla cartella del progetto: python3 tools/rooms/make_test_room.py
"""
from scene_writer import Scene, vec

s = Scene()
s.node("TestRoom",None,kind="Node3D",script=s.ext("res://rooms/test_room.gd","Script"))
s.node("Backdrop",".",s.ext("res://world/scenery/backdrop.tscn"))
block=s.ext("res://world/terrain_block.tscn")
s.node("Terrain",".",kind="Node3D")
for n,x,y,w,h,dungeon in [("MuroSinistro",-4,14,2,9,0),("Fondo",0,-4,42,1,0),("PianuraIniziale",0,0,15,2,0),("Gradino2",12,2,2,1,0),("Gradino4",20,4,2,2,0),("DopoVuoto4",34,0,5,2,0),("DopoVuoto6",50,0,17,2,1),("SoffittoBasso",54,7,4,2,1),("Piattaforma2",66,2,2,1,1),("Piattaforma6",72,6,2,1,1),("Piattaforma8",79,8,1,1,1),("MuroDestro",84,18,2,11,1),("Volta",50,17,17,1,1)]:
    p=dict(position=vec(x,y,0),cells=f"Vector2i({w}, {h})")
    if dungeon: p["style"]=1
    s.node(n,"Terrain",block,**p)
# --- bosco
s.node("Forest",".",kind="Node3D")
s.node("Shore","Forest",kind="MeshInstance3D",position=vec(-14,-0.35,-3),script=s.ext("res://world/scenery/shore.gd","Script"),width=110.0,depth=13.0)
s.layer("Alberi", "Forest",["Tree_4_B","Tree_4_C","Tree_3_C","Tree_4_A"],(-12,-13,66,7),24,[(16,31),(35,70)],(0.95,1.35),"forest_near",4,-0.9)
s.layer("AlberiDiBrace", "Forest",["Tree_3_A","Tree_3_B","Tree_3_C"],(-10,-10,64,4),9,[(18,30),(37,70)],(0.9,1.25),"forest_ember",8,-0.7)
s.layer("AlberiSpogli", "Forest",["Tree_Bare_1_A","Tree_Bare_2_A","Tree_Bare_2_C"],(-6,-9,58,5),9,[(45,70)],(1.1,1.7),"forest_near",15,-0.7)
s.layer("Sottobosco", "Forest",["Bush_3_A","Bush_4_A","Rock_3_M","Bush_2_A","Rock_3_K"],(-10,-6.5,62,3),46,[(48.5,70)],(0.7,1.5),"forest_near",23,-0.45)
s.layer("PrimoPiano", "Forest",["Grass_2_A","Grass_1_A"],(-6,4.5,58,2),130,[],(1.4,2.6),"silhouette",31,-1.7, front=True)
# --- rovine nel bosco
s.node("Ruins",".",kind="Node3D")
for i,(m,x,y,z,ry,rz) in enumerate([("pillar",36.2,-0.1,-2.2,10,0),("pillar",44.6,-0.9,-3.6,-20,9),("wall_broken",28.5,-0.6,-6,14,0),("pillar",9,-0.6,-4.6,30,-7),("rubble_half",24.4,-0.5,-4.4,0,0)]):
    s.node(f"Rovina{i}","Ruins",s.dungeon(m),position=vec(x,y,z),rotation_degrees=vec(0,ry,rz))
# --- cripta: una navata dietro il piano di gioco. Campate larghe 11, pavimento da z=-3 a z=-15.
s.node("Crypt",".",kind="Node3D")
crypt=lambda name: s.ext(f"res://assets/crypt/{name}.glb")
fire=s.ext("res://world/scenery/fire.tscn")
def put(name,piece,x,y,z,ry=0,size=1,**more):
    s.node(name,"Crypt",piece if piece.startswith("Ext") else crypt(piece),position=vec(x,y,z),rotation_degrees=vec(more.pop("rx",0),ry,more.pop("rz",0)),scale=vec(size,size,size),**more)
for i,x in enumerate([56.5,67.5,78.5]):
    put(f"Pavimento{i}","nave_floor",x,-0.05,-9)
    put(f"Volta{i}","vault",x,0,-9)
    put(f"Galleria{i}","triforium",x,14.15,-4.6)
for i,x in enumerate([51,62,73,84]): put(f"Pilastro{i}","pier",x,0,-4.6)
put("Arco0","arcade",56.5,0,-4.6)
put("Arco1","arcade",67.5,0,-4.6)
put("ArcoRotto","arcade_broken",78.5,0,-4.6)
put("Rosone","wall_rose",67.5,0,-15.2)
put("Finestre0","wall_lancets",51,0,-15.2)
put("Finestre1","wall_lancets",84,0,-15.2)
put("Facciata","wall_lancets",49.8,0,-9.4,90)
# Quello che sta nella navata.
put("Loculi","ossuary",56.5,0,-5)
put("Re","king_statue",67.5,0,-10.2)
put("TombaReale","royal_tomb",61.2,0,-9.5,25)
put("Radici","roots",80.6,14.6,-5.6)
put("Scala","stairs",80.4,0,-12.6)
put("Macerie0","rubble",82,0,-6.6,10)
put("TombaAperta","open_tomb",76.2,0,-8.4,-12)
# Piccole cose vicino al piano di gioco.
put("Teschi0","skull_pile",63.4,0,-2.3,20,0.8)
put("Teschi1","skull_pile",80.4,0,-2.2,-30,0.9)
put("Candele0","candles",71.2,0,-2.4,15,0.9)
put("Candele1","candles",73.2,6,-2.3,-10,0.75)
put("Urne","urns",76.8,0,-2.3,-15,0.85)
put("Bara","coffin_upright",82.6,0,-2.75,-22)
for i,(x,y) in enumerate([(62,12.7),(73,12.7)]): put(f"Stendardo{i}","banner",x,y,-3.35)
for i,(x,y) in enumerate([(74,6),(80,8)]): put(f"Catene{i}","chains",x,y-0.1,-2.6,0,1 if i==0 else 0.55)
# Luci.
torch=s.ext("res://world/scenery/torch.tscn")
for i,(x,y) in enumerate([(51,3.1),(62,3.1),(73,3.1)]): s.node(f"Torcia{i}","Crypt",torch,position=vec(x,y,-3.45))
for i,(x,z) in enumerate([(63.9,-7.6),(71.1,-7.6)]): put(f"Braciere{i}",s.ext("res://world/crypt/brazier.tscn"),x,0,z,20*i)
for i,(x,y,z) in enumerate([(60.5,10.2,-8),(76.4,8.8,-8.6)]): put(f"Lampadario{i}",s.ext("res://world/crypt/chandelier.tscn"),x,y,z,25*i)
for i,(x,y,z,e,r) in enumerate([(56.5,3.4,-4,1.6,5),(53.4,1.4,-3.8,1.2,4),(71.2,1.4,-1.9,1.2,4),(73.4,7.2,-1.9,1.2,4),(63.2,1.6,-1.6,1.1,4),(80.3,1.6,-1.6,1.1,4)]):
    s.node(f"Lume{i}","Crypt",fire,position=vec(x,y,z),energy=e,reach=r,flame="false")
put("LuceRosone",s.ext("res://world/crypt/rose_light.tscn"),67.5,9.6,-14.4)
win=s.ext("res://world/scenery/window_light.tscn")
for i,(x,y) in enumerate([(59.3,8.6),(75.7,8.6),(84,10.6),(80.6,8.8)]): put(f"Finestra{i}",win,x,y,-14.4,0,1.3)
s.node("AriaCripta",".",kind="Area3D",node_paths=["world_environment", "fill", "sun"],position=vec(69,8,0),script=s.ext("res://world/scenery/ambience_zone.gd","Script"),world_environment='NodePath("../Backdrop/WorldEnvironment")',fill='NodePath("../Backdrop/Fill")',sun='NodePath("../Backdrop/Sun")',fill_energy=0.35)
s.node("Zona","AriaCripta",kind="CollisionShape3D",shape=s.box_shape("crypt_box", 34, 24, 6))
s.node("FallingLeaves",".",s.ext("res://world/scenery/falling_leaves.tscn"),position=vec(23,4.5,-2))
s.node("Fireflies",".",s.ext("res://world/scenery/fireflies.tscn"),position=vec(23,2.2,-1.5))
s.node("Enemies",".",kind="Node3D")
minion=s.ext("res://enemies/minion.tscn")
for n,x in [("MinionBosco",27),("MinionCripta",60)]: s.node(n,"Enemies",minion,position=vec(x,0.05,0))
s.node("Corazzato","Enemies",s.ext("res://enemies/armored.tscn"),position=vec(74,0.05,0),zone_half_width=3.0)
s.node("Hero",".",s.ext("res://hero/hero.tscn"),position=vec(3,0.05,0),has_sword="true",has_hammer="true")
s.node("Camera",".",kind="Camera3D",node_paths=["target"],script=s.ext("res://hero/side_camera.gd","Script"),target='NodePath("../Hero")',bounds="Rect2(-2, -5, 88, 22)")
s.node("Help",".",kind="CanvasLayer")
s.node("Label","Help",kind="Label",offset_left=24.0,offset_top=18.0,text='"A/D o frecce: corri    Spazio: salta    J: spada    K: martello"',**{'theme_override_colors/font_color':'Color(1, 0.92, 0.82, 0.8)','theme_override_font_sizes/font_size':18})
s.node("Life","Help",kind="Label",offset_left=24.0,offset_top=46.0,text='"Vita"',**{'theme_override_colors/font_color':'Color(1, 0.75, 0.72, 0.95)','theme_override_font_sizes/font_size':22})
s.save("rooms/test_room.tscn")
