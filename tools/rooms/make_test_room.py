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
s.layer("Alberi", "Forest",["Tree_4_B","Tree_4_C","Tree_3_C","Tree_4_A"],(-12,-13,66,7),24,[(16,31),(35,50)],(0.95,1.35),"forest_near",4,-0.9)
s.layer("AlberiDiBrace", "Forest",["Tree_3_A","Tree_3_B","Tree_3_C"],(-10,-10,64,4),9,[(18,30),(37,50)],(0.9,1.25),"forest_ember",8,-0.7)
s.layer("AlberiSpogli", "Forest",["Tree_Bare_1_A","Tree_Bare_2_A","Tree_Bare_2_C"],(-6,-9,58,5),9,[],(1.1,1.7),"forest_near",15,-0.7)
s.layer("Sottobosco", "Forest",["Bush_3_A","Bush_4_A","Rock_3_M","Bush_2_A","Rock_3_K"],(-10,-6.5,62,3),46,[],(0.7,1.5),"forest_near",23,-0.45)
s.layer("PrimoPiano", "Forest",["Grass_2_A","Grass_1_A"],(-6,4.5,58,2),130,[],(1.4,2.6),"silhouette",31,-1.7,False)
# --- rovine nel bosco
s.node("Ruins",".",kind="Node3D")
for i,(m,x,y,z,ry,rz) in enumerate([("pillar",36.2,-0.1,-2.2,10,0),("pillar",44.6,-0.9,-3.6,-20,9),("wall_broken",28.5,-0.6,-6,14,0),("pillar",9,-0.6,-4.6,30,-7),("rubble_half",24.4,-0.5,-4.4,0,0)]):
    s.node(f"Rovina{i}","Ruins",s.dungeon(m),position=vec(x,y,z),rotation_degrees=vec(0,ry,rz))
# --- cripta
s.node("Crypt",".",kind="Node3D")
rows={0:["wall","wall_cracked","wall","wall_pillar","wall","wall_cracked","wall_pillar","wall","wall"],
4:["wall_pillar","wall","wall_archedwindow_open","wall","wall_archedwindow_open","wall","wall_archedwindow_gated","wall","wall_archedwindow_open"],
8:["wall","wall_archedwindow_open","wall","wall_cracked","wall","wall_archedwindow_open","wall","wall_cracked","wall"],
12:["wall_broken","wall","wall_cracked","wall","wall","wall","wall_cracked","wall","wall"]}
for y,ws in rows.items():
    for i,w in enumerate(ws): s.node(f"Muro_{y}_{i}","Crypt",s.dungeon(w),position=vec(52+4*i,y,-3.4))
torch=s.ext("res://world/scenery/torch.tscn")
for i,(x,y) in enumerate([(52,2.2),(64.1,3.2),(71.2,2.4),(79.5,3),(75.6,8.6),(83,9.6)]): s.node(f"Torcia{i}","Crypt",torch,position=vec(x,y,-2.85))
for i,(m,x,y,z,ry) in enumerate([("banner_thin_red",64,3.4,-3.4,0),("banner_thin_red",61.9,7.4,-3.4,0),("sword_shield",68,9.9,-2.9,0),("pillar",65,0,-2.1,0),("pillar",77.4,0,-2.1,0),("pillar",77.4,4,-2.1,0),("candle_lit",63.2,0,-1.4,20),("candle_lit",70.9,0,-1.7,-40),("barrel_large",81.8,0,-1.9,10),("barrel_small",80.3,0,-1.7,40),("rubble_half",73,0,-2.4,0),("trunk_large_A",73.8,6,-1.8,15),("candle_lit",72.6,6,-1.3,0),("column",51,0,-1.9,0)]):
    s.node(f"Arredo{i}","Crypt",s.dungeon(m),position=vec(x,y,z),rotation_degrees=vec(0,ry,0))
s.node("AriaCripta",".",kind="Area3D",node_paths=["world_environment", "fill", "sun"],position=vec(69,8,0),script=s.ext("res://world/scenery/ambience_zone.gd","Script"),world_environment='NodePath("../Backdrop/WorldEnvironment")',fill='NodePath("../Backdrop/Fill")',sun='NodePath("../Backdrop/Sun")')
s.node("Zona","AriaCripta",kind="CollisionShape3D",shape=s.box_shape("crypt_box", 34, 24, 6))
win=s.ext("res://world/scenery/window_light.tscn")
for i,(x,y) in enumerate([(68,6.6),(76,6.6),(84,6.6),(56,10.6),(72,10.6)]): s.node(f"Finestra{i}","Crypt",win,position=vec(x-0.2,y,-2.7))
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
