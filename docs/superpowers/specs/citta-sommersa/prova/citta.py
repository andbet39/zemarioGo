exec(open("/Users/andrea.terzani/Developer/godot/3dPlatformMtroidVania/docs/superpowers/specs/citta-sommersa/prova/kit.py").read())
import sys
T="/Users/andrea.terzani/Developer/godot/3dPlatformMtroidVania/tools/blender"
if T not in sys.path: sys.path.insert(0,T)
sys.dont_write_bytecode=True
import stone_kit as K
from stone_kit import Piece,hexes,lighten,darken
LIME=hexes("d9c7a8 cdb795 e4d6bb c4ad8e d3bfa6 dccab4"); ROSE=hexes("b9705f a86252 c57f6a"); IVORY=hexes("ece0c8 e2d3b6 f0e7d4")
COPPER=hexes("4c9c8b 3f8a82 5cad97 47938a"); GOLDEN=hexes("e0ab4e c98f3a edc06a"); TILE=hexes("2f9fa6 2b6f9e 58c0b4 e9b85a d9604c 23507f")
WOOD=hexes("7a5240 8a6049 6a4638 966c50"); ROPE=hexes("c9a873 b89562"); SAIL=hexes("cfbd9d b9a585"); BRZ=hexes("b0793a 9a6632 c48c48"); IRON=hexes("4a5068 59607a")
CORAL=hexes("e8664f f0866a d44e64 f2a65e"); KELP=hexes("2f7d63 3c9470 276a5c"); DEEP=hexes("16324a")[0]
HIGH,LOW=-0.75,-3.75
LIN=lambda c:tuple(x/12.92 if x<=0.04045 else ((x+0.055)/1.055)**2.4 for x in c)
def P(name,seed=1): p=Piece(name,seed); return p
def wet(c,at):
    """Sotto il livello dell'acqua alta la pietra e' piu' scura e verde d'alghe."""
    t=smooth((HIGH+0.25-at.y+0.35*K.noise.noise(at*0.7))/0.7)
    if t<=0: return c
    n=K.noise.noise(at*0.45+Vector((3,9,1)))
    return mix(c,mix(mix(c,(0.13,0.36,0.36),0.62),(0.24,0.52,0.36),max(0,n)*0.7),t)
def emit(p,c,at=(0,0,0),haze=0.0,ao=True,wetness=True,glow=5.0,rays_n=14):
    at=Vector(at); solid=[f for f in p.faces["stone"]]; pts=[];pol=[]
    for f,_ in solid: pol.append(range(len(pts),len(pts)+len(f))); pts+=f
    tree=BVHTree.FromPolygons(pts,[list(x) for x in pol]) if solid else None; rays=K._hemisphere(rays_n); out=[]
    for layer,faces in p.faces.items():
        if not faces: continue
        v=[];f=[];cs=[]
        for face,color in faces:
            n=K._normal(face); m=sum(face,Vector())/len(face)
            f.append(tuple(range(len(v),len(v)+len(face))))
            if layer=="stone" and wetness: color=wet(color,m+at)
            for q in face:
                sh=K._open_sky(tree,q.lerp(m,.12),n,rays) if (ao and layer=="stone") else 1.0
                k=mix(tuple(x*.25 for x in mix(color,(.10,.10,.34),.35)),color,sh); k=mix(k,(.10,.29,.36),haze if layer=="stone" else haze*.4)
                w=q+at; v.append((w.x,-w.z,w.y)); cs.append((*LIN([min(max(x,0),1) for x in k]),1.0))
        nm=f"{p.name}_{layer}"; old=bpy.data.objects.get(nm)
        if old: bpy.data.objects.remove(old)
        me=bpy.data.meshes.new(nm); me.from_pydata(v,[],f); a=me.color_attributes.new("Color","FLOAT_COLOR","CORNER"); a.data.foreach_set("color",[x for q in cs for x in q])
        me.materials.append(paint_mat("prova_pietra",.82) if layer=="stone" else paint_mat("prova_luce",.5,0,glow) if layer=="glow" else paint_mat("prova_vetro",.15,0,.6))
        o=bpy.data.objects.new(nm,me); c.objects.link(o); o["tris"]=sum(len(x)-2 for x in f); out.append(o)
    return out
# --- pezzi
def voussoirs(p,x,spring,w,thick,z,depth,n=11,colors=(IVORY,ROSE),rise=1.0):
    for i in range(n):
        cs={}
        for s,a in ((-1,math.pi*(1-i/n)-.012),(1,math.pi*(1-(i+1)/n)+.012)):
            for t in (-1,1):
                r=w/2+(thick if t>0 else 0)
                for d in (-1,1): cs[(s,t,d)]=Vector((x+math.cos(a)*r,spring+math.sin(a)*r*rise,z+d*depth/2))
        p.hexa(cs,p.pick(colors[i%2],.05),.05,.12)
def column(p,x,y,z,h,r=.26,gold=True):
    p.box((x,y+.14,z),(r*3.1,.28,r*3.1),p.pick(LIME),.06); p.lathe([(r*1.4,.28),(r*1.45,.38),(r*1.1,.48)],p.pick(IVORY),12,(x,y,z))
    p.lathe([(r*1.05,.48),(r*1.08,h*.4),(r*.92,h-.62)],p.pick(IVORY),12,(x,y,z))
    if gold:
        for k in (.55,h-.72): p.lathe([(r*1.12,k),(r*1.2,k+.05),(r*1.1,k+.10)],p.pick(GOLDEN),12,(x,y,z))
    p.lathe([(r*.95,h-.62),(r*1.15,h-.5),(r*1.75,h-.22)],p.pick(LIME),8,(x,y,z)); p.box((x,y+h-.11,z),(r*3.6,.22,r*3.6),p.pick(LIME),.05)
def dome(p,x,y,z,r,n=16,onion=1.0,finial=True):
    prof=[(r*.98,0),(r*1.06*onion,r*.22),(r*1.05*onion,r*.45),(r*.92,r*.70),(r*.68,r*.93),(r*.38,r*1.12),(r*.14,r*1.30),(r*.05,r*1.42)]
    rnd=p.random
    for i in range(n):
        a0,a1=math.tau*i/n,math.tau*(i+1)/n; col=p.pick(COPPER,.10)
        if math.sin((a0+a1)/2)<-.35: continue
        for (r0,y0),(r1,y1) in zip(prof,prof[1:]):
            q=[Vector((x+math.cos(a)*rr,y+yy,z+math.sin(a)*rr)) for a,rr,yy in ((a0,r0,y0),(a0,r1,y1),(a1,r1,y1),(a1,r0,y0))]
            p.add(q,mix(col,(.80,.55,.33),max(0,K.noise.noise(q[0]*.8))*.8))
        p.tube([Vector((x+math.cos(a0)*rr*1.01,y+yy,z+math.sin(a0)*rr*1.01)) for rr,yy in prof],[r*.028]*len(prof),lighten(p.pick(COPPER),.12),4)
    if finial:
        p.lathe([(r*.10,r*1.38),(r*.13,r*1.46),(r*.05,r*1.54),(r*.11,r*1.64),(r*.03,r*1.74),(r*.004,r*2.05)],p.pick(GOLDEN),8,(x,y,z))
    p.lathe([(r*1.10,-.22),(r*1.14,-.12),(r*1.04,.03)],p.pick(IVORY),n*2,(x,y,z))
def mosaic(p,x0,x1,y,z,h=.42,rows=3,flat=False):
    s=h/rows; k=0; x=x0
    while x<x1-.01:
        w=min(s*p.random.uniform(.85,1.25),x1-x)
        for r in range(rows):
            if p.random.random()<.08: continue
            wave=(math.sin(x*2.1)+1)/2*rows; c=TILE[0] if r<wave-.6 else TILE[1] if r<wave else p.random.choice(TILE[2:5] if p.random.random()<.22 else TILE[2:3]+TILE[:1])
            t=p.random.uniform(.0,.025)
            if flat: p.box((x+w/2,y+t,z+s*(r+.5)),(w-.03,.07,s-.03),p.pick([c],.08),.012,.1)
            else: p.box((x+w/2,y+s*(r+.5),z+t),(w-.03,s-.03,.08),p.pick([c],.08),.012,.1)
        x+=w; k+=1
def coral(p,x,y,z,h,color=None,glow=True):
    """Ventaglio di rami tozzi con le punte accese."""
    rnd=p.random; col=color or p.pick(CORAL,.06)
    def branch(a,ang,l,r,n):
        d=Vector((math.sin(ang),math.cos(ang),rnd.uniform(-.28,.28))).normalized(); b=a+d*l
        p.tube([a-d*r*.4,a.lerp(b,.5)+Vector((rnd.uniform(-.05,.05)*l,0,0)),b],[r,r*.88,r*.76],mix(col,(1,.85,.75),.10*(3-n)),6)
        if n==0:
            p.lathe([(r*.5,-r*.5),(r*1.0,r*.2),(r*.8,r*.9),(r*.15,r*1.2)],lighten(col,.35),6,tuple(b),layer="glow" if glow else "stone"); return
        for k in ((-1,1) if n<3 or rnd.random()<.4 else (-1,0,1)): branch(b,ang*.75+k*rnd.uniform(.38,.62),l*rnd.uniform(.66,.86),r*.76,n-1)
    p.lathe([(h*.16,-.05),(h*.13,h*.05),(h*.07,h*.10)],darken(col,.2),8,(x,y,z)); branch(Vector((x,y+h*.06,z)),rnd.uniform(-.12,.12),h*.26,h*.062,3)
def anemone(p,x,y,z,r,col):
    p.lathe([(r*.7,0),(r*.55,r*.5),(r*.62,r*.8)],darken(col,.45),8,(x,y,z))
    for i in range(11):
        a=math.tau*i/11+p.random.uniform(-.2,.2); k=p.random.uniform(.6,1.0); c,s=math.cos(a),math.sin(a); q=Vector((x,y+r*.75,z))
        p.tube([q+Vector((c*r*.3,0,s*r*.3)),q+Vector((c*r*.62*k,r*.55,s*r*.62*k)),q+Vector((c*r*.95*k,r*(.75+.3*k),s*r*.95*k))],[r*.12,r*.10,r*.05],col,4,layer="glow")
def kelp(p,x,y,z,h):
    b=p.random.uniform(0,6); pts=[(x+math.sin(b+k*.9)*.14*k/4,y+h*k/6,z+math.cos(b+k)*.06) for k in range(7)]; col=p.pick(KELP,.1)
    p.loft([[Vector((q[0]+a*w,q[1],q[2]+d*.02)) for a,d in ((-1,0),(0,1),(1,0),(0,-1))] for q,w in zip(pts,(.05,.11,.13,.12,.10,.07,.01))],[lighten(col,.04*k) for k in range(7)])
def ground(p,x0,x1,y,z0,z1,colors=LIME,s=1.15,rough=.02):
    z=z0
    while z<z1-.05:
        d=min(p.random.uniform(.9,1.3)*s,z1-z); d=z1-z if z1-z-d<.4 else d; x=x0
        while x<x1-.02:
            w=min(p.random.uniform(.8,1.7)*s,x1-x); w=x1-x if x1-x-w<.4 else w
            p.box((x+w/2,y-.16+p.random.uniform(-.018,.018),z+d/2),(w-.05,.32,d-.05),p.pick(colors,.06),.05,.12,rough); x+=w
        z+=d
def lantern(p,x,y,z,s=1.0,hang=0):
    if hang: p.tube([(x,y+hang,z),(x,y+.42*s,z)],.018,p.pick(ROPE),4)
    p.lathe([(.05*s,.40*s),(.20*s,.30*s),(.17*s,.26*s)],p.pick(IRON),6,(x,y,z)); p.lathe([(.12*s,.02),(.16*s,.13*s),(.12*s,.27*s)],hexes("ff8f2e")[0],6,(x,y,z),layer="glow"); p.lathe([(.17*s,-.04*s),(.15*s,.03*s)],p.pick(IRON),6,(x,y,z))
    for i in range(3): a=math.tau*i/3+.5; p.tube([(x+math.cos(a)*.165*s,y,z+math.sin(a)*.165*s),(x+math.cos(a)*.175*s,y+.29*s,z+math.sin(a)*.175*s)],.014*s,p.pick(IRON),4)
def plank(p,a,b,w,t=.09,z=0):
    a,b=Vector(a),Vector(b); d=b-a; m=(a+b)/2
    with p.at(m.x,m.y,m.z,rz=math.degrees(math.atan2(d.y,d.x)),rx=p.random.uniform(-2,2)): p.box((0,0,0),(d.length,t,w),p.pick(WOOD,.08),.025,.12,.015)

def city():
    c=coll("Città"); wipe(c); L=[]
    # banchina di sinistra
    p=P("Banchina",3); p.masonry(-15,-3.2,-7,-.55,2.0,.5,colors=LIME,course=(.7,1.05)); ground(p,-15,-3.0,0,-4.2,2.15)
    for i in range(10): p.box((-14.4+i*1.2,-.42,2.08),(1.14,.24,.40),p.pick(IVORY),.05)
    mosaic(p,-15,-3.05,-1.02,2.03,.45,3)
    p.masonry(-3.6,-3.1,-7,-.5,2.0,.5,colors=LIME)
    # scala che scende nella strada bassa
    for i in range(8):
        p.box((-2.75+i*.5,-.35-.5*i-1.5,-1.1),(.52,3.3,5.9),p.pick(LIME,.05),.05,.14)
        for k in range(5): p.box((-2.74+i*.5,-.09-.5*i,-3.55+k*1.25),(.60,.18,1.20),p.pick(IVORY,.05),.04,.14,.012)
    p.masonry(-3.1,.95,-7,-.35,2.12,.4,holes=(lambda lo,hi:(-3.05-hi-.12,1.0) if hi>-4.0 else None,),colors=LIME,course=(.5,.52),core=False)
    emit(p,c)
    p=P("StradaBassa",5); ground(p,.9,10.2,-4,-4.2,2.4,colors=hexes("c4ad8e b39c80 cdb795")); mosaic(p,3.4,8.4,-3.93,-.6,1.2,6,True)
    p.masonry(.9,16,-7,-4.35,2.3,.5,colors=LIME)
    for x,z,h in ((1.4,-2.2,1.5),(5.2,-3.4,2.0),(9.2,-2.9,1.4),(2.3,1.7,.9),(8.3,1.8,.8),(-.3,-3.6,1.7)): coral(p,x,-3.95,z,h)
    for x,z,r,k in ((3.2,-2.4,.34,"58f0e0"),(3.8,-1.9,.24,"8affea"),(7.4,-2.6,.38,"c58bff"),(6.7,1.8,.24,"58f0e0"),(1.0,1.2,.22,"c58bff")): anemone(p,x,-3.96,z,r,hexes(k)[0])
    for x,z,h in ((.8,-3.2,2.2),(4.3,-3.3,2.6),(4.7,-3.6,1.9),(8.4,-3.5,2.4),(8.8,-3.1,1.6),(6.1,-3.5,1.3)): kelp(p,x,-3.95,z,h)
    emit(p,c)
    # terrazza di destra con la cantina
    p=P("Terrazza",7); p.masonry(10.0,20,-4.3,.45,2.0,.55,holes=(K.opening(12.6,-4.3,-2.3,2.3,1.15),),colors=LIME,course=(.7,1.05))
    voussoirs(p,12.6,-2.3,2.3,.42,2.05,.34,11); 
    for s in (-1,1): 
        for k in range(3): p.box((12.6+s*1.36,-4.0+.62*k+.05,2.05),(.42,.58,.34),p.pick(IVORY if k%2 else ROSE),.05)
    p.box((12.6,-3.0,.2),(2.6,3.6,.3),hexes("0d1c2c")[0],.02,0); ground(p,9.8,20,1.0,-4.2,2.15)
    for i in range(9): p.box((10.4+i*1.15,.58,2.08),(1.09,.24,.40),p.pick(IVORY),.05)
    mosaic(p,9.9,20,-.02,2.03,.45,3)
    p.masonry(9.6,10.1,-4.3,.5,2.0,.5,colors=LIME)
    with p.at(9.85,0,-1.0,ry=-90): p.masonry(-3.1,3.0,-4.3,.6,.0,.4,colors=LIME)
    for k in range(9): p.box((9.92,-4.05+.54*k,2.04),(.62 if k%2 else .44,.50,.5),p.pick(IVORY if k%2 else LIME),.06)
    lantern(p,12.6,-2.05,1.55,1.0,.45); emit(p,c)
    # portico a righe sullo sfondo
    p=P("Portico",11); z=-6.2
    for i in range(8): column(p,-14+i*4.0,-1.2 if i in(3,4,5) else 0,z,5.0+(1.2 if i in (3,4,5) else 0),.30)
    for i in range(7):
        if i==4: 
            for q in (0,1,2,8,9,10): pass
        voussoirs(p,-12+i*4.0,5.0,3.3,.55,z,.8,13)
    p.masonry(-14.6,14.6,5.1,8.2,z+.32,.45,pale=0,holes=tuple(round_cut(-12+i*4.0,5.0,2.2) for i in range(7)),colors=LIME,course=(.55,.8))
    mosaic(p,-14.4,14.4,7.32,z+.38,.5,3)
    for i in range(20): p.box((-14+i*1.5,8.32,z+.1),(1.44,.26,1.0),p.pick(IVORY),.05)
    for i in range(27):
        if i in (9,10,11,17): continue
        p.lathe([(.10,8.45),(.16,8.75),(.08,9.0),(.12,9.15)],p.pick(IVORY),6,(-13.6+i*1.05,0,z+.25))
    for a,b in ((-14,-5.0),(-1.6,3.4),(4.8,14.2)): p.box(((a+b)/2,9.24,z+.25),(b-a,.18,.42),p.pick(LIME),.04)
    emit(p,c,haze=.10)
    p=P("ParetePortico",12); p.masonry(-16,16,-7,9.0,-10.2,.5,holes=tuple(K.opening(-12+i*8,1.2,3.2,1.5,.9) for i in range(4)),colors=[darken(x,.10) for x in LIME],course=(.8,1.2),pale=0); 
    for i in range(4): p.box((-12+i*8,2.4,-10.6),(1.7,3.4,.2),hexes("ffb04a")[0] if i in (0,3) else DEEP,.02,layer="glow" if i in (0,3) else "stone")
    for i in range(4):
        voussoirs(p,-12+i*8,3.2,1.55,.40,-9.95,.4,9)
        for s_ in (-1,1):
            for k in range(4): p.box((-12+i*8+s_*.97,1.45+k*.48,-9.95),(.40,.44,.4),p.pick(IVORY if k%2 else ROSE),.05)
    mosaic(p,-16,16,.05,-9.95,.55,3)
    emit(p,c,haze=.16,ao=False)
    # cupole e campanile
    p=P("Cupole",13)
    p.lathe([(4.3,8.6),(4.3,10.6)],p.pick(LIME),20,(6.5,0,-14)); 
    for i in range(20):
        a=math.tau*(i+.5)/20
        if math.sin(a)>-.2:
            with p.at(6.5+math.cos(a)*4.3,9.6,-14+math.sin(a)*4.3,ry=90-math.degrees(a)): p.box((0,0,0),(.62,1.3,.16),DEEP if i%3 else hexes("ffb04a")[0],.05,layer="stone" if i%3 else "glow")
    dome(p,6.5,10.75,-14,4.5,20)
    for x,z,r,b in ((-.6,-13,1.7,8.8),(13.4,-13.4,1.9,8.7)): p.lathe([(r*.95,b-1),(r*.95,b+1.1)],p.pick(LIME),14,(x,0,z)); dome(p,x,b+1.25,z,r,12,1.06)
    emit(p,c,haze=.30,wetness=False)
    p=P("Campanile",14); x,z=-8.4,-17
    p.box((x,6,z),(4.2,18,4.2),p.pick(LIME),.12); 
    for k in range(11): p.box((x,-1+k*1.45,z),(4.32,.5,4.32),p.pick(ROSE if k%2 else IVORY),.06)
    for y in (4.2,8.6): p.box((x,y,z+2.15),(.7,1.7,.2),hexes("ffb04a")[0],.05,layer="glow")
    p.box((x,15.3,z),(5.0,.5,5.0),p.pick(IVORY),.1)
    for a in (-1,1):
        for b in (-1,1): p.box((x+a*1.85,17.2,z+b*1.85),(.75,3.4,.75),p.pick(LIME),.07)
    voussoirs(p,x,17.7,2.9,.5,z+1.9,.7,11); p.box((x,19.6,z),(5.1,.6,5.1),p.pick(IVORY),.1); dome(p,x,20.0,z,2.35,14,1.05)
    p.lathe([(1.0,16.0),(.94,16.2),(.70,16.7),(.60,17.4),(.42,17.9),(.10,18.1)],p.pick(BRZ),14,(x,0,z)); emit(p,c,haze=.38,wetness=False)
    p=P("Lontano",15); rnd=p.random
    for i in range(15):
        x=-46+i*6.6+rnd.uniform(-2,2); z=-30-rnd.uniform(0,16); w=rnd.uniform(3,5.5); h=rnd.uniform(3,13)
        p.box((x,h/2-3,z),(w,h+6,w),p.pick(LIME),.1)
        if rnd.random()<.7: dome(p,x,h+.1,z,w*.52,10,1.05,rnd.random()<.7)
        if rnd.random()<.6: p.box((x+rnd.uniform(-.8,.8),h*.55,z+w/2+.05),(.5,1.1,.12),hexes("ffa845")[0],.03,layer="glow")
    emit(p,c,haze=.66,ao=False,wetness=False)
    # la campana della marea, sulla banchina
    p=P("Arco_campana",21); bx=-10.6; bz=-1.6
    for s in (-1,1):
        column(p,bx+s*1.55,0,bz,3.6,.25)
    voussoirs(p,bx,3.6,2.7,.42,bz,.62,11); p.box((bx,5.62,bz),(1.0,.35,.8),p.pick(IVORY),.06); p.lathe([(.16,5.8),(.22,5.95),(.06,6.1),(.16,6.25),(.01,6.6)],p.pick(GOLDEN),8,(bx,0,bz))
    p.box((bx,3.72,bz),(2.75,.16,.16),p.pick(WOOD),.03); emit(p,c)
    p=P("Campana",22); p.lathe([(.98,-.02),(1.02,.10),(.88,.28),(.70,.75),(.62,1.25),(.50,1.55),(.22,1.70)],[lighten(p.pick(BRZ),.12)]+[p.pick(BRZ,.03)]*6,18,(0,-1.95,0))
    for y,r in ((-1.60,.84),(-.75,.655)): p.lathe([(r,y),(r+.045,y+.05),(r-.01,y+.10)],p.pick(GOLDEN),18)
    for i in range(12):
        a=math.tau*i/12; 
        with p.at(math.cos(a)*.735,-1.15,math.sin(a)*.735,ry=90-math.degrees(a),rx=-9): p.box((0,0,0),(.07,.26,.04),hexes("6ff5e6")[0],.01,layer="glow"); p.box((.0,.0,0),(.18,.05,.04),hexes("6ff5e6")[0],.01,layer="glow")
    p.tube([(0,-.3,0),(0,-1.9,0)],.05,p.pick(IRON),6); p.lathe([(.05,-2.22),(.17,-2.1),(.05,-1.95)],p.pick(IRON),8); p.tube([(0,-.28,0),(0,.05,0)],.09,p.pick(IRON),6)
    ob=emit(p,c,wetness=False); piv=bpy.data.objects.new("Campana_perno",None); c.objects.link(piv); piv.location=(bx,-bz,3.72); piv.empty_display_size=.2
    for o in ob: o.parent=piv
    # accampamento goblin sulla terrazza
    p=P("Accampamento",31); q0=Vector((15.6,1,-2.2))
    for x,z,l in ((13.6,-3.2,3.4),(17.8,-3.2,3.6),(13.9,-.9,2.6),(17.6,-.9,2.7)): p.tube([(x,1,z),(x+p.random.uniform(-.1,.1),1+l,z)],[.09,.07],p.pick(WOOD),6)
    def cloth(x0,x1,za,zb,ya,yb,seed,nx=10,nz=6):
        r=random.Random(seed)
        g=[[Vector((x0+(x1-x0)*i/nx,ya+(yb-ya)*j/nz-.42*math.sin(math.pi*i/nx)*(.5+.5*math.sin(math.pi*j/nz))-(.32*(i%2) if j==nz else 0)+r.uniform(-.02,.02),za+(zb-za)*j/nz)) for i in range(nx+1)] for j in range(nz+1)]
        for j in range(nz):
            for i in range(nx):
                col=p.pick(hexes("b5463f a13b39") if (i//2)%2 else SAIL,.05); q=[g[j][i],g[j+1][i],g[j+1][i+1],g[j][i+1]]; p.add(q,col); p.add([v-Vector((0,.03,0)) for v in reversed(q)],darken(col,.3))
    cloth(13.4,18.0,-3.3,-.6,4.5,3.45,3)
    for x,y,z,ry in ((14.6,1,-2.4,10),(15.5,1,-2.6,-14),(15.0,1.82,-2.5,30)):
        with p.at(x,y,z,ry=ry): 
            p.box((0,.4,0),(.8,.78,.8),p.pick(WOOD),.03,.14)
            for a in (-1,1): p.box((a*.36,.4,.41),(.12,.80,.05),p.pick(WOOD),.02); p.box((0,.4+a*.34,.41),(.8,.12,.05),p.pick(WOOD),.02)
    p.lathe([(.36,0),(.46,.35),(.46,.65),(.38,1.0)],p.pick(WOOD),12,(16.8,1,-2.5)); 
    for y in (.22,.75): p.lathe([(.46,y),(.475,y+.05),(.46,y+.1)],p.pick(IRON),12,(16.8,1,-2.5))
    lantern(p,13.9,3.0,-.72,1.15,.55); lantern(p,17.6,2.9,-.72,1.0,.75); lantern(p,16.3,3.25,-1.9,.9,.6)
    # palafitta e pontile sull'acqua
    for x in (10.4,): 
        for z in (-2.6,-.6,1.2): p.tube([(8.3,-4.2,z),(8.25,1.35,z)],[.10,.08],p.pick(WOOD),6)
    for i in range(7): plank(p,(7.75,1.0+p.random.uniform(-.02,.02),-2.8+i*.68),(10.3,1.03,-2.8+i*.68),.60)
    # bandiera pirata-goblin: orecchie e denti
    p.tube([(19.0,1,-2.6),(19.0,6.2,-2.6)],[.09,.05],p.pick(WOOD),6)
    fx=lambda u,v:Vector((19.0-u*2.3,5.95-v*1.45-u*.12,-2.6+.12*math.sin(u*7+v*1.2)))
    def goblin_mark(u,v):
        x,y=(u-.5)*1.6,(v-.5)
        if abs(x)<.16 and -.12<y+abs(x)*.0<-.0+.0 and abs(abs(x)-.09)<.045 and -.10<y<-.02: return 0
        if abs(x)<.17 and .06<y<.11: return 0
        head=(x/.25)**2+((y+.0)/.27)**2<1; ear=.18<abs(x)<.62 and abs(y+.09+(abs(x)-.2)*.25)<.13*(1-(abs(x)-.18)/.46)
        return 1 if head or ear else 0
    nu,nv=56,36
    for i in range(nu):
        for j in range(nv):
            col=hexes("9dbb4c")[0] if goblin_mark((i+.5)/nu,(j+.5)/nv) else hexes("2a2342")[0]
            q=[fx(i/nu,j/nv),fx((i+1)/nu,j/nv),fx((i+1)/nu,(j+1)/nv),fx(i/nu,(j+1)/nv)]; p.add(q,col); p.add(list(reversed(q)),col)
    emit(p,c)
    # il relitto che galleggia: con l'acqua alta e' un ponte
    p=P("Relitto",41); n=9
    def hull(t,k): # t lungo, k 0 fondo 1 bordo
        w=1.25*math.sqrt(max(0,1-abs(t)**3.0))+.06; return w*(.55+.45*k)
    rings_=[]
    for i in range(n):
        t=-1+2*i/(n-1); x=t*2.75; w0,w1=hull(t,0),hull(t,1); up=.32*t*t
        rings_.append([Vector((x*.94,-.75+up*.6,-w0*.55)),Vector((x*.94,-.75+up*.6,w0*.55)),Vector((x,-.2+up,w1*.96)),Vector((x,.42+up,w1)),Vector((x,.42+up,-w1)),Vector((x,-.2+up,-w1*.96))])
    p.loft(rings_,[p.pick(WOOD,.08) for _ in range(n)])
    for s in (-1,1):
        for y in (.05,.42): p.tube([(-2.8+5.6*i/12,y+.32*(-1+2*i/12)**2,s*(hull(-1+2*i/12,1)+.03)) for i in range(13)],[.075]*13,p.pick(WOOD),5)
    for i in range(9): x=-2.2+i*.55; w=hull(x/2.75,1); p.box((x,.50+.05*(i%2)*.4,0),(.50,.09,w*2+.1),p.pick(WOOD,.09),.025,.14,.012)
    p.tube([(1.55,.5,-.45),(1.75,2.5,-.5)],[.13,.10],p.pick(WOOD),7); p.box((1.72,1.9,-.49),(.09,.09,1.6),p.pick(WOOD),.02); lantern(p,1.72,1.15,.22,.85,.36)
    p.lathe([(.34,.52),(.42,.75),(.42,.98),(.34,1.2)],p.pick(WOOD),11,(-1.7,0,-.65)); 
    for i in range(3): coral(p,-2.2+i*.35,-.2,1.18+.05*i,.45)
    for o in emit(p,c,wetness=False):
        o.name=o.name; L.append(o)
    piv=bpy.data.objects.new("Relitto_perno",None); c.objects.link(piv); piv.empty_display_size=.3; piv.location=(4.9,0,HIGH+.30)
    for o in L: o.parent=piv
    print("città: triangoli",sum(o.get("tris",0) for o in c.objects)); return c
def round_cut(x,spring,r):
    def hole(low,high):
        y=max(low-spring,0)
        if y>=r: return None
        h=math.sqrt(r*r-y*y); return (x-h,x+h)
    return hole
