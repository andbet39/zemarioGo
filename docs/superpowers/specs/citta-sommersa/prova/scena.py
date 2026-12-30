exec(open("/Users/andrea.terzani/Developer/godot/3dPlatformMtroidVania/docs/superpowers/specs/citta-sommersa/prova/kit.py").read())
HIGH,LOW=-0.75,-4.45; sc=bpy.context.scene; END=480
def clips(o,seq):
    """seq=[(animazione,inizio,fine,velocita')] su una traccia; le voci con '+' stanno sopra, solo parte alta."""
    ad=o.animation_data_create(); ad.action=None
    for t in list(ad.nla_tracks): ad.nla_tracks.remove(t)
    low=ad.nla_tracks.new(); top=ad.nla_tracks.new()
    for an,a,b,k in seq:
        up=an[0]=="+"; act=bpy.data.actions[an.lstrip("+")]; tr=top if up else low
        L=max(act.frame_range[1]-act.frame_range[0],1); s=tr.strips.new(an,int(a),act)
        if act.slots: s.action_slot=act.slots[0]
        s.scale=1/k; s.repeat=1 if up else max((b-a)/(L/k),.01); s.extrapolation="NOTHING"; s.blend_type="REPLACE"
        if up: s.blend_in=2; s.blend_out=5
def key(o,path,rows,interp="LINEAR",idx=-1):
    """Fotogrammi di posizione o rotazione, su un vuoto genitore per non litigare con le animazioni."""
    for f,v in rows: setattr(o,path,v); o.keyframe_insert(path,frame=f)
    for fc in o.animation_data.action.layers[0].strips[0].channelbags[0].fcurves:
        if fc.data_path==path:
            for k in fc.keyframe_points: k.interpolation=interp
def pivot(name,c,child,scale):
    e=bpy.data.objects.get(name)
    if e: bpy.data.objects.remove(e)
    e=bpy.data.objects.new(name,None); c.objects.link(e); e.empty_display_size=.2; child.parent=e; child.location=(0,0,0); e.scale=(scale,)*3; return e
def water(c):
    old=bpy.data.objects.get("Acqua")
    if old: bpy.data.objects.remove(old)
    m=bpy.data.materials.get("prova_acqua")
    if m: bpy.data.materials.remove(m)
    F=-2.48; me=bpy.data.meshes.new("Acqua"); me.from_pydata([(-70,F,0),(70,F,0),(70,70,0),(-70,70,0),(-70,F,-.07),(70,F,-.07),(-70,F,-14),(70,F,-14)],[],[(0,1,2,3),(4,5,1,0),(6,7,5,4)])
    o=bpy.data.objects.new("Acqua",me); c.objects.link(o); o.location=(0,0,HIGH)
    m=bpy.data.materials.new("prova_acqua"); m.use_nodes=True; nt=m.node_tree; N=nt.nodes; Lk=nt.links.new
    p=next(n for n in N if n.type=="BSDF_PRINCIPLED"); m.surface_render_method="BLENDED"; m.use_transparency_overlap=False
    g=N.new("ShaderNodeNewGeometry"); mp=N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value=(.55,1.5,1); Lk(g.outputs["Position"],mp.inputs["Vector"])
    n1=N.new("ShaderNodeTexNoise"); n1.noise_dimensions="4D"; n1.inputs["Scale"].default_value=1.1; n1.inputs["Detail"].default_value=2; Lk(mp.outputs[0],n1.inputs["Vector"])
    d=n1.inputs["W"].driver_add("default_value").driver; d.expression="frame*0.018"
    v=N.new("ShaderNodeTexVoronoi"); v.voronoi_dimensions="4D"; v.feature="DISTANCE_TO_EDGE"; v.inputs["Scale"].default_value=.55
    mx=N.new("ShaderNodeVectorMath"); mx.operation="ADD"; sc_=N.new("ShaderNodeVectorMath"); sc_.operation="SCALE"; sc_.inputs["Scale"].default_value=.7; Lk(n1.outputs["Color"],sc_.inputs[0]); Lk(mp.outputs[0],mx.inputs[0]); Lk(sc_.outputs[0],mx.inputs[1]); Lk(mx.outputs[0],v.inputs["Vector"])
    d=v.inputs["W"].driver_add("default_value").driver; d.expression="frame*0.010"
    r=N.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position=0; r.color_ramp.elements[0].color=(1,1,1,1); r.color_ramp.elements[1].position=.055; r.color_ramp.elements[1].color=(0,0,0,1); Lk(v.outputs["Distance"],r.inputs[0])
    ml=N.new("ShaderNodeMath"); ml.operation="MULTIPLY"; Lk(r.outputs[0],ml.inputs[0]); Lk(n1.outputs[0],ml.inputs[1])
    b=N.new("ShaderNodeBump"); b.inputs["Strength"].default_value=.35; b.inputs["Distance"].default_value=.25; Lk(n1.outputs[0],b.inputs["Height"]); Lk(b.outputs[0],p.inputs["Normal"])
    p.inputs["Base Color"].default_value=(.012,.16,.19,1); p.inputs["Roughness"].default_value=.10; p.inputs["Emission Color"].default_value=(.22,.95,.85,1)
    e2=N.new("ShaderNodeMath"); e2.operation="MULTIPLY"; e2.inputs[1].default_value=.55; Lk(ml.outputs[0],e2.inputs[0]); ad=N.new("ShaderNodeMath"); ad.inputs[1].default_value=.035; Lk(e2.outputs[0],ad.inputs[0]); Lk(ad.outputs[0],p.inputs["Emission Strength"])
    p.inputs["Alpha"].default_value=.70; me.materials.append(m)
    for nm,base,em,al in (("prova_pelo",(.2,.8,.8,1),1.3,.85),("prova_sezione",(.010,.12,.17,1),.0,.40)):
        q=bpy.data.materials.get(nm)
        if q: bpy.data.materials.remove(q)
        q=bpy.data.materials.new(nm); q.use_nodes=True; q.surface_render_method="BLENDED"; n=q.node_tree.nodes; pp=next(x for x in n if x.type=="BSDF_PRINCIPLED")
        pp.inputs["Base Color"].default_value=base; pp.inputs["Alpha"].default_value=al; pp.inputs["Roughness"].default_value=.6; pp.inputs["Emission Color"].default_value=(.15,.75,.75,1); pp.inputs["Emission Strength"].default_value=em
        if nm=="prova_sezione":
            gg=n.new("ShaderNodeNewGeometry"); ss=n.new("ShaderNodeSeparateXYZ"); mr=n.new("ShaderNodeMapRange"); mr.inputs[1].default_value=-.75; mr.inputs[2].default_value=-9; mr.inputs[3].default_value=.26; mr.inputs[4].default_value=.86
            l=q.node_tree.links.new; l(gg.outputs["Position"],ss.inputs[0]); l(ss.outputs["Z"],mr.inputs[0]); l(mr.outputs[0],pp.inputs["Alpha"]); pp.inputs["Emission Color"].default_value=(.02,.22,.27,1); pp.inputs["Emission Strength"].default_value=.55
        me.materials.append(q)
    me.polygons[1].material_index=1; me.polygons[2].material_index=2; o.visible_shadow=False; return o
def light(c,name,kind,loc,energy,color,size=1,rot=None):
    old=bpy.data.objects.get(name)
    if old: bpy.data.objects.remove(old)
    l=bpy.data.lights.new(name,kind); l.energy=energy; l.color=color
    if kind=="AREA": l.size=size
    elif kind=="SUN": l.angle=.05
    else: l.shadow_soft_size=size
    o=bpy.data.objects.new(name,l); c.objects.link(o); o.location=loc
    if rot: o.rotation_euler=[math.radians(x) for x in rot]
    return o
def sky():
    w=bpy.data.worlds.get("Notte sommersa") or bpy.data.worlds.new("Notte sommersa"); sc.world=w; w.use_nodes=True; nt=w.node_tree; nt.nodes.clear(); N=nt.nodes; Lk=nt.links.new
    out=N.new("ShaderNodeOutputWorld"); bg=N.new("ShaderNodeBackground"); amb=N.new("ShaderNodeBackground"); mixs=N.new("ShaderNodeMixShader"); lp=N.new("ShaderNodeLightPath")
    tc=N.new("ShaderNodeTexCoord"); sp=N.new("ShaderNodeSeparateXYZ"); r=N.new("ShaderNodeValToRGB"); Lk(tc.outputs["Generated"],sp.inputs[0]); Lk(sp.outputs["Z"],r.inputs[0]); e=r.color_ramp.elements
    e[0].position=0; e[0].color=(.035,.20,.24,1); e[1].position=.42; e[1].color=(.008,.018,.07,1); q=e.new(.14); q.color=(.020,.095,.16,1)
    vo=N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value=95; Lk(tc.outputs["Generated"],vo.inputs["Vector"]); rs=N.new("ShaderNodeValToRGB"); rs.color_ramp.elements[0].color=(1,.95,.8,1); rs.color_ramp.elements[1].position=.055; rs.color_ramp.elements[1].color=(0,0,0,1); Lk(vo.outputs["Distance"],rs.inputs[0])
    ad=N.new("ShaderNodeMix"); ad.data_type="RGBA"; ad.blend_type="ADD"; ad.inputs[0].default_value=1; Lk(r.outputs[0],ad.inputs[6]); Lk(rs.outputs[0],ad.inputs[7]); Lk(ad.outputs[2],bg.inputs[0])
    amb.inputs[0].default_value=(.10,.24,.36,1); amb.inputs[1].default_value=.75; Lk(lp.outputs["Is Camera Ray"],mixs.inputs[0]); Lk(amb.outputs[0],mixs.inputs[1]); Lk(bg.outputs[0],mixs.inputs[2]); Lk(mixs.outputs[0],out.inputs[0])
def stage():
    c=coll("Scena"); wipe(c); sc.frame_start=1; sc.frame_end=END; sc.render.resolution_x=1920; sc.render.resolution_y=1080; sky()
    w=water(c); drop=[(1,(0,0,HIGH)),(138,(0,0,HIGH)),(205,(0,0,LOW)),(298,(0,0,LOW)),(365,(0,0,HIGH)),(END,(0,0,HIGH))]; key(w,"location",drop,"SINE")
    b=bpy.data.objects["Relitto_perno"]; b.animation_data_clear(); key(b,"location",[(f,(4.9,0,max(z+.30,-3.22)+(.05*math.sin(f*.13) if z>-3.4 else 0))) for f in range(1,END+1,10) for z in [HIGH if f<138 or f>365 else LOW if 205<f<298 else HIGH+(LOW-HIGH)*smooth((f-138)/67) if f<=205 else LOW+(HIGH-LOW)*smooth((f-298)/67)]],"BEZIER"); key(b,"rotation_euler",[(f,(.012*math.sin(f*.09),.022*math.sin(f*.07+1),0)) for f in range(1,END+1,12)],"BEZIER")
    bell=bpy.data.objects["Campana_perno"]; bell.animation_data_clear(); rows=[(1,(0,0,0))]
    for h in (134,294): rows+=[(h-1,(0,0,0))]+[(h+k*11,(0,(-1)**k*.42*math.exp(-k*.30)*(1 if k else 0)+(.10 if k==0 else 0),0)) for k in range(0,12)]+[(h+135,(0,0,0))]
    key(bell,"rotation_euler",sorted(rows),"SINE")
    # luci
    light(c,"Luna","SUN",(0,0,20),3.0,(.86,.92,1),rot=(48,8,-38)); light(c,"Controluce","SUN",(0,0,20),1.3,(.25,.85,.95),rot=(-62,0,24))
    light(c,"Riempimento","AREA",(0,-16,9),420,(.95,.85,.80),14,(62,0,0))
    for i,(x,y,z,e) in enumerate(((13.9,1.0,3.05,260),(17.6,1.0,2.95,220),(16.3,2.0,3.3,140),(12.6,-1.75,-1.95,160),(-12,9.0,2.4,700),(12,9.0,2.4,700),(-4,7.5,4.2,260),(4,7.5,4.2,260))): light(c,f"Lume{i}","POINT",(x,y,z),e,(1,.50,.18),.25)
    l=light(c,"LumeBarca","POINT",(0,-.4,1.3),60,(1,.52,.2),.2); l.parent=b; l.location=(1.72,-.5,1.3)
    for i,(x,y,z,k) in enumerate(((3.4,2.2,-3.2,(.3,1,.9)),(7.4,2.4,-3.2,(.7,.45,1)),(1.2,-1.2,-3.3,(.6,.5,1)),(9.0,2.4,-3.2,(1,.45,.35)))): light(c,f"Anemone{i}","POINT",(x,y,z),55,k,.3)
    light(c,"Campana_luce","POINT",(-10.6,.2,2.4),60,(.35,1,.92),.4)
    # attori
    g=bpy.data.objects["Goblin_Rig"]; o=bpy.data.objects["Orc_Rig"]; a=bpy.data.objects["Rig_Medium"]
    G=pivot("Goblin_perno",bpy.data.collections["Goblin"],g,.86); O=pivot("Orco_perno",bpy.data.collections["Orco"],o,1.5); A=pivot("Arthur_perno",bpy.data.collections["Confronto"],a,1.0)
    R=lambda d:(0,0,math.radians(d))
    A.location=(-8.75,-.1,0); A.rotation_euler=R(-58); clips(a,[("Idle_A",1,END+1,1),("+Attack_Sword",126,0,.8),("+Attack_Sword",286,0,.8)])
    O.location=(12.3,-.55,1.0); key(O,"location",[(1,(12.3,-.55,1)),(END,(12.3,-.55,1))]); O.rotation_euler=R(-62); clips(o,[("Idle_B",1,END+1,.8),("+Attack_Warrior",222,0,.72),("+Attack_Warrior",60,0,.72),("+Attack_Warrior",400,0,.72)])
    y=.15; path=[(1,-5.6,0),(14,-5.6,0),(31,-2.3,0),(40,.0,1.75),(49,2.5,.12),(71,6.7,.16),(77,7.4,1.55),(82,8.2,1.03),(98,11.2,1.02),(120,15.4,1.02)]
    back=[(368-0,15.4,1.02),(390,11.2,1.02),(406,8.2,1.03),(412,7.3,1.5),(418,6.5,.14),(440,2.4,.12),(449,.0,1.75),(458,-2.4,0),(476,-5.6,0),(END,-5.6,0)]
    yy=lambda x:y+(1.0 if x>9.5 else 1.0*smooth((x-7.5)/2)); key(G,"location",[(f,(x,yy(x),z)) for f,x,z in path+back],"LINEAR")
    key(G,"rotation_euler",[(1,R(62)),(112,R(66)),(122,R(-48)),(355,R(-48)),(366,R(-66)),(474,R(-66)),(END,R(62))],"LINEAR")
    clips(g,[("Idle_A",1,14,1.3),("Running_A",14,31,1.25),("Jump_Idle",31,49,1),("Running_A",49,71,1.25),("Jump_Idle",71,82,1),("Running_A",82,120,1.25),("Idle_B",120,366,1.4),("Running_A",366,406,1.25),("Jump_Idle",406,418,1),("Running_A",418,440,1.25),("Jump_Idle",440,458,1),("Running_A",458,476,1.25),("Idle_A",476,END+2,1.3)])
    # camera
    cd=bpy.data.cameras.new("Camera laterale"); cam=bpy.data.objects.new("Camera laterale",cd); c.objects.link(cam); cd.lens=35.5; cam.location=(2.9,-31,3.9); cam.rotation_euler=(math.radians(88.2),0,0); sc.camera=cam
    gd=bpy.data.cameras.new("Camera di gioco"); gc=bpy.data.objects.new("Camera di gioco",gd); c.objects.link(gc); gd.sensor_fit="VERTICAL"; gd.angle=math.radians(30); gc.location=(4.5,-22,3.0); gc.rotation_euler=(math.radians(90),0,0)
    sc.render.engine="BLENDER_EEVEE"; ev=sc.eevee; ev.use_raytracing=False
    sc.view_settings.look="None"; sc.view_settings.view_transform="Khronos PBR Neutral"; sc.view_settings.exposure=.10
    for ob in bpy.data.objects:
        if ob.name=="Rig_Medium.001" or ob.name.startswith("Skeleton_Minion"): ob.hide_viewport=True; ob.hide_render=True
        if ob.type=="ARMATURE" and ob.name in ("Goblin_Rig","Orc_Rig","Rig_Medium"): ob.hide_set(True)
