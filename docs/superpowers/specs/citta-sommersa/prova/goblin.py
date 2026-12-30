exec(open("/Users/andrea.terzani/Developer/godot/3dPlatformMtroidVania/docs/superpowers/specs/citta-sommersa/prova/kit.py").read())
SK=srgb("839a45"); SKD=srgb("4b6a33"); SKL=srgb("a9b84e"); PINK=srgb("b0634f"); DARK=srgb("22182c")
LEA=srgb("7a4a34"); LEAD=srgb("4c2d2c"); LEAL=srgb("a56b45"); CLO=srgb("3f7f86"); CLOD=srgb("23495e"); ROPE=srgb("c9a873"); BRASS=srgb("d79a45"); BRD=srgb("8a5636")
IRON=srgb("6e7488"); IRL=srgb("a9b0bf"); TOOTH=srgb("efe2bd"); GLASS=srgb("58c7c9"); CORAL=srgb("e8664f")
def arm_w(ex,wx,s=".l"):
    def f(p):
        a=smooth((abs(p.x)-ex+0.06)/0.12); b=smooth((abs(p.x)-wx+0.03)/0.06)
        return {"upperarm"+s:1-a,"lowerarm"+s:a*(1-b),"hand"+s:a*b}
    return f
def leg_w(p):
    a=smooth((0.36-p.z)/0.12); b=smooth((0.19-p.z)/0.08)
    return {"upperleg.l":1-a,"lowerleg.l":a*(1-b),"foot.l":a*b}

def goblin(prefix="Goblin",thief=True):
    c=coll("Goblin"); wipe(c); arm=rig("Goblin_Rig",c)
    # --- testa: larga, bassa, tirata in avanti
    h=ball((0,-0.03,1.60),(0.47,0.43,0.37),SK,"head",9,0.12)
    h.warp(lambda p:(p.x*(0.60+0.40*smooth((p.z-1.22)/0.34)),p.y-0.10*smooth((1.55-p.z)/0.3),p.z-0.05*smooth(-(p.y+0.1)/0.3)*smooth((1.6-p.z)/0.3)))
    h.brush((0.17,-0.44,1.71),(0.20,0.2,0.10),(0,-0.10,0.0)).brush((0.19,-0.44,1.59),(0.13,0.2,0.10),(-0.01,0.10,0))
    h.brush((0.33,-0.28,1.47),(0.17,0.2,0.13),(0.07,-0.06,0.03)).brush((0,-0.48,1.27),(0.15,0.2,0.13),(0,-0.10,-0.05),False)
    h.brush((0,-0.45,1.40),(0.26,0.2,0.08),(0,-0.05,0.0),False).brush((0.0,-0.42,1.73),(0.05,0.2,0.1),(0,0.05,0),False)
    h.grad(1.15,1.75,SKD,0.75).paint((0,-0.5,1.36),(0.36,0.3,0.24),SKL,0.55,False).paint((0.36,-0.32,1.48),0.17,srgb("b98a45"),0.5)
    h.paint((0.19,-0.46,1.60),(0.16,0.2,0.12),SKD,0.95)
    on=On(h)
    head=[h]
    # naso lungo che scende: il profilo e' tutto qui
    b=on.front(0,1.60)
    nose=loft([b+V(0,0.05,0.05),b+V(0,-0.07,0.0),b+V(0,-0.18,-0.05),b+V(0,-0.27,-0.12),b+V(0,-0.32,-0.20)],[(0.038,0.045),(0.048,0.052),(0.058,0.062),(0.066,0.066),(0.050,0.050)],SK,"head",10,(0,0.3,1),colors=[SK,SK,mix(SK,PINK,.25),mix(SK,PINK,.5),mix(SK,PINK,.6)])
    nose.brush((0,b.y-0.15,b.z+0.02),(0.08,0.07,0.06),(0,-0.02,0.028),False); head.append(nose)
    for s in (1,-1): head.append(ball((s*0.056,b.y-0.11,b.z-0.085),(0.046,0.062,0.040),mix(SK,PINK,.25),"head",3,0))
    # orecchie grandi, all'indietro
    ear=loft([(0.36,0.0,1.60),(0.50,0.05,1.66),(0.68,0.15,1.74),(0.84,0.25,1.79),(0.98,0.34,1.79)],[(0.05,0.10),(0.045,0.15),(0.035,0.14),(0.026,0.085),(0.012,0.02)],SK,"head",10,(0,0,1),colors=[SK,SK,mix(SK,SKD,.2),mix(SK,PINK,.3),mix(SK,PINK,.5)])
    inner=loft([(0.43,-0.022,1.62),(0.54,0.035,1.67),(0.69,0.125,1.73),(0.83,0.224,1.775)],[(0.02,0.045),(0.02,0.10),(0.018,0.085),(0.01,0.03)],PINK,"head",8,(0,0,1),colors=[mix(PINK,DARK,.5),mix(PINK,DARK,.25),PINK,PINK])
    ring=torus((0.80,0.22,1.66),0.045,0.045,0.013,BRASS,"head",10,5,tilt=Quaternion((1,0,0),1.4).to_matrix())
    head+=[ear,inner,ear.mirror(),inner.mirror(),ring]
    # bocca: un ghigno storto con i denti che escono
    mz=lambda x:1.385+0.9*x*x+0.10*x
    path=[on.front(x,mz(x),0.004) for x in (-0.30,-0.24,-0.16,-0.08,0,0.08,0.16,0.24,0.30)]
    head.append(loft(path,[(0.012,0.012)]+[(0.022,0.026)]*7+[(0.012,0.012)],DARK,"head",6,(0,0,1)))
    lip=[on.front(x,mz(x)-0.045,0.0) for x in (-0.24,-0.16,-0.08,0,0.08,0.16,0.24)]
    head.append(loft(lip,[(0.02,0.02)]+[(0.034,0.028)]*5+[(0.02,0.02)],SKL,"head",7,(0,0,1)))
    for x,l,up in ((-0.20,0.085,1),(-0.10,0.055,-1),(-0.03,0.045,-1),(0.05,0.05,-1),(0.13,0.06,-1),(0.21,0.10,1)):
        a=on.front(x,mz(x)-0.01*up,0.012); head.append(cone(a-V(0,0,0.012*up),a+V(0.01*(1 if x>0 else -1),-0.012,l*up),0.021,TOOTH,"head",6))
    # palpebre pesanti
    eyes=[];pup=[]
    for s in (1,-1):
        e=V(s*0.195,on.front(0.195,1.60).y+0.030,1.605)
        eyes.append(ball(e,(0.112,0.092,0.102),srgb("ffd23c"),"head",5,0))
        lid=ball(e,(0.126,0.108,0.114),mix(SK,SKD,.35),"head",6,0); tilt=-0.42*s
        lid.clip(e+V(0,0,0.034),(-tilt,-0.10,1)); head.append(lid)
        low=ball(e,(0.124,0.102,0.112),mix(SK,SKD,.55),"head",6,0); low.clip(e+V(0,0,-0.052),(0,-.15,-1)); head.append(low)
        pup.append(ball(e+V(-s*0.014,-0.085,-0.006),(0.020,0.014,0.058),DARK,"head",4,0))
    # calotta di cuoio con gli occhialoni da palombaro
    cap=ball((0,-0.03,1.60),(0.492,0.452,0.395),LEA,"head",9,0.12)
    cap.brush((0.17,-0.44,1.71),(0.20,0.2,0.10),(0,-0.10,0.0)).clip((0,0,1.735),(0,0.24,1))
    cap.grad(1.7,2.0,LEAD,.6); head.append(cap)
    cr=[cap.v[i] for i in {i for f in cap.f for i in f}]
    onc=On(ball((0,-0.03,1.60),(0.495,0.455,0.398),LEA,"head",9,0.12))
    seam=[onc.away((0,-0.03,1.60),(0,math.cos(t),math.sin(t)),0.004) for t in (2.35,2.1,1.85,1.57,1.2,0.8,0.45,0.2)]
    head.append(loft(seam,[(0.022,0.018)]*8,LEAL,"head",6,(1,0,0)))
    band=[]
    for i in range(25):
        a=math.tau*i/24; d=V(math.cos(a),math.sin(a),0); band.append(onc.away((0,-0.03,1.752-0.10*d.y),(d.x,d.y,-0.02*d.y),0.006))
    head.append(loft(band,[(0.022,0.034)]*25,LEAD,"head",6,(0,0,1),dome=False))
    for s in (1,-1):
        g=onc.away((0,-0.03,1.62),(s*0.30,-1,0.66),0.012); d=(g-V(0,0.05,1.50)).normalized(); q=V(0,0,1).rotation_difference(d).to_matrix()
        head.append(loft([g-d*0.05,g+d*0.055,g+d*0.075],[(0.118,0.118),(0.118,0.118),(0.098,0.098)],BRASS,"head",12,(1,0,0),dome=False,colors=[BRD,BRASS,mix(BRASS,(1,1,1),.25)]))
        head.append(ball(g+d*0.066,(0.082,0.082,0.082),GLASS,"head",4,0).warp(lambda p,g=g,d=d:p-d*(p-(g+d*0.066)).dot(d)*0.62))
    # --- corpo: spalle strette, pancetta, gilet rattoppato
    tor=loft([(0,0.02,0.50),(0,-0.01,0.62),(0,-0.035,0.76),(0,-0.02,0.92),(0,0.0,1.07),(0,-0.01,1.20)],[(0.20,0.17),(0.25,0.215),(0.262,0.235),(0.235,0.20),(0.20,0.165),(0.11,0.11)],SK,body_w,16,(0,1,0),2.2,colors=[SKD,SK,SKL,SK,SK,SKD])
    tor.paint((0,-0.24,0.76),(0.2,0.2,0.2),SKL,.8,False)
    ont=On(tor); body=[tor,ball((0,-0.262,0.735),(0.022,0.02,0.026),SKD,"spine",3,0)]
    vest=open_vest([(0.185,0.165,1.165,0.0,.75),(0.235,0.200,1.09,0.0,.55),(0.262,0.228,0.95,-0.01,.38),(0.285,0.258,0.80,-0.03,.42),(0.295,0.27,0.655,-0.02,.58)],LEA,body_w,24,2.2,0.032,[LEAL,LEA,LEA,mix(LEA,LEAD,.4),LEAD],.012,3); body.append(vest)
    onv=On(vest)
    for x,z,cl,r in ((0.225,0.80,CLO,.1),(-0.235,0.95,LEAL,-.2),(-0.20,0.73,srgb("9a4a46"),.15)):
        q=onv.away((0,0,z),(x,-0.16,0),0.004); d=(q-V(0,0,z)).normalized(); m=V(0,-1,0).rotation_difference(d)@Quaternion((0,1,0),r); body.append(slab(q,(0.10,0.022,0.095),cl,"spine",.3,m))
        for u,w in ((-.04,.035),(.04,-.035)): body.append(slab(q+m@V(u,-.012,w),(0.035,0.012,0.012),ROPE,"spine",.3,m))
    body.append(torus((0,-0.012,0.635),0.285,0.262,0.032,ROPE,"hips",26,6,.12)); body.append(torus((0,-0.012,0.588),0.28,0.256,0.028,mix(ROPE,LEAD,.25),"hips",26,6,.12))
    k=V(0.10,-0.285,0.61); body+=[ball(k,(0.055,0.045,0.05),ROPE,"hips",4,0),loft([k,k+V(0.02,-0.03,-0.08),k+V(0.01,-0.02,-0.17)],[(0.02,0.02),(0.022,0.022),(0.03,0.026)],ROPE,"hips",6,(1,0,0)),loft([k,k+V(-0.03,-0.03,-0.06),k+V(-0.045,-0.02,-0.12)],[(0.02,0.02),(0.02,0.02),(0.028,0.024)],mix(ROPE,LEAD,.2),"hips",6,(1,0,0))]
    # conchiglia appesa
    sh=[];
    for i in range(5):
        a=(i-2)*0.42; q=V(-0.13,-0.29,0.60); sh.append(loft([q,q+V(math.sin(a)*0.05,-0.018,-math.cos(a)*0.05),q+V(math.sin(a)*0.085,-0.006,-math.cos(a)*0.085)],[(0.012,0.012),(0.02,0.022),(0.02,0.012)],CORAL if i%2 else mix(CORAL,(1,.9,.8),.35),"hips",6,(0,1,0)))
    body+=sh
    pants=rings([(0.262,0.235,0.62,-0.01),(0.285,0.25,0.52,0.0),(0.27,0.225,0.425,0.0)],CLO,"hips",22,2.5,0.03,0.0,5,colors=[CLO,CLO,CLOD]); body.append(pants)
    body.append(slab((0,0,0.47),(0.42,0.36,0.10),CLOD,"hips",.3))
    # --- gambe corte e piedoni nudi
    def leg():
        L=[loft([(0.155,0,0.52),(0.17,-0.005,0.40),(0.172,-0.01,0.30)],[(0.115,0.12),(0.12,0.125),(0.11,0.115)],CLO,leg_w,12,(0,1,0),colors=[CLO,CLO,CLOD]),
           loft([(0.171,-0.005,0.33),(0.171,0.005,0.22),(0.171,0.02,0.12)],[(0.07,0.075),(0.062,0.066),(0.072,0.075)],SK,leg_w,10,(0,1,0),colors=[SK,SK,SKD]),
           loft([(0.171,0.095,0.062),(0.172,0.02,0.082),(0.178,-0.10,0.072),(0.184,-0.20,0.055)],[(0.062,0.05),(0.078,0.075),(0.098,0.062),(0.105,0.048)],SK,"foot.l",12,(0,0,1),2.4,colors=[SKD,SK,SK,SKL])]
        for i,(x,l,r) in enumerate(((0.112,0.30,0.044),(0.184,0.325,0.040),(0.252,0.285,0.036))):
            L+=[loft([(x*0.97+0.004,-0.18,0.050),(x,-l+0.03,0.052),(x,-l,0.04)],[(r,r),(r*1.05,r*1.05),(r*.8,r*.75)],SK,"toes.l",8,(0,0,1),colors=[SK,SKL,SKL]),cone((x,-l-0.005,0.045),(x,-l-0.075,0.02),0.022,TOOTH,"toes.l",6)]
        return L
    # --- braccia sottili, fasce ai polsi, manone
    w=arm_w(0.454,0.72)
    def armp(s=1):
        A=[loft([(0.20,0,1.105),(0.30,0.005,1.107),(0.40,0.012,1.107),(0.455,0.014,1.107),(0.55,0.01,1.107),(0.66,0,1.107),(0.76,0,1.107)],[(0.085,0.085),(0.075,0.078),(0.058,0.062),(0.062,0.064),(0.07,0.074),(0.056,0.06),(0.05,0.052)],SK,w,10,(0,0,1),colors=[SK,SK,SK,mix(SK,SKD,.3),SK,SK,mix(SK,SKD,.4)])]
        for i,x in enumerate((0.60,0.645,0.69,0.73)): A.append(torus((x,0.003*(-1)**i,1.107),0.066-0.003*i,0.068-0.003*i,0.026,mix(CLO,(1,1,1),.12*(i%2)),"lowerarm.l",12,5,tilt=Quaternion((0,1,0),math.pi/2+0.12*(-1)**i).to_matrix()))
        A.append(ball((0.835,0,1.108),(0.085,0.105,0.068),SK,"hand.l",5,.35))
        for y,r in ((-0.075,.040),(0.0,.043),(0.075,.040)):
            A.append(loft([(0.86,y,1.125),(0.945,y,1.118),(0.968,y,1.055),(0.93,y,1.005),(0.87,y,1.008)],[(r,r)]*4+[(r*.8,r*.8)],SK,"hand.l",8,(0,1,0),colors=[SK,SK,SKL,SKL,SKD]))
        A.append(loft([(0.81,-0.075,1.08),(0.845,-0.135,1.045),(0.90,-0.13,1.01)],[(.043,.043),(.042,.042),(.032,.032)],SK,"hand.l",8,(0,0,1),colors=[SK,SKL,SKL]))
        return A
    armL=armp(); legL=leg()
    # --- sacco del ladro, con la stella che si intravede
    back=[]
    if thief:
        q=V(0.0,0.42,0.93); sack=ball(q,(0.30,0.25,0.32),srgb("b48a5e"),"chest",8,0.05)
        sack.warp(lambda p:(p.x*(1-0.55*smooth((p.z-1.10)/0.2)),p.y-0.08*smooth((p.z-1.05)/0.25),p.z+0.10*smooth((p.z-1.12)/0.14)))
        rnd=random.Random(4)
        for _ in range(7): d=V(rnd.uniform(-1,1),rnd.uniform(-.2,1),rnd.uniform(-1,.5)).normalized(); sack.brush(q+d*0.27,0.15,d*rnd.uniform(-.03,.05),False)
        sack.grad(0.62,1.1,srgb("6f4c3e"),.75); back.append(sack)
        top=q+V(0,-0.075,0.315); back+=[torus((top.x,top.y,top.z),0.105,0.09,0.024,ROPE,"chest",14,6,.12),rings([(0.08,0.07,top.z,top.y),(0.12,0.10,top.z+0.07,top.y),(0.15,0.13,top.z+0.12,top.y)],srgb("c39a6a"),"chest",12,2,.02,.03,8)]
        pq=On(sack).away(q,(0.75,0.5,-0.15),0.004); d=(pq-q).normalized(); back.append(slab(pq,(0.14,0.022,0.13),LEA,"chest",.3,V(0,-1,0).rotation_difference(d)))
        os=On(tor,vest); fr=V(0,0,0.95)
        for s in (1,): back.append(strap(os,fr,[((0,0,1.0),(0.6,1,0.5)),((0,0,1.05),(0.75,0.35,0.9)),((0,0,1.05),(0.55,-0.4,0.75)),((0,0,1.0),(0.2,-1,0.25)),((0,0,.92),(-0.35,-1,-0.0)),((0,0,.84),(-0.9,-0.5,-0.05)),((0,0,.80),(-0.9,0.5,0.0)),((0,0,.82),(-0.4,1,0))],0.055,0.016,LEAD,body_w,out=0.008))
    parts={"Body":body+back,"Head":head,"ArmLeft":armL,"ArmRight":[x.mirror() for x in armL],"LegLeft":legL,"LegRight":[x.mirror() for x in legL]}
    allp=[x for p in parts.values() for x in p]; occlusion(allp)
    m=paint_mat(); tot=0
    for n,p in parts.items(): tot+=make(f"{prefix}_{n}",p,m,c,arm)["tris"]
    tot+=make(f"{prefix}_Eyes",eyes,paint_mat("prova_occhi",.35,0,1.6),c,arm)["tris"]; tot+=make(f"{prefix}_Pupils",pup,m,c,arm)["tris"]
    # --- arma: un uncino da pescatore, impugnato in handslot.r
    z=1.049; x=-0.883
    hk=[loft([(x,0.16,z),(x,-0.05,z),(x,-0.36,z)],[(.026,.026),(.030,.030),(.026,.026)],srgb("6a4438"),"handslot.r",8,(0,0,1)),
        loft([(x,-0.30,z),(x,-0.37,z)],[(.042,.042),(.040,.040)],BRASS,"handslot.r",8,(0,0,1)),
        loft([(x,-0.36,z),(x,-0.52,z+0.0),(x,-0.66,z+0.06),(x,-0.70,z+0.17),(x,-0.62,z+0.27),(x,-0.50,z+0.27),(x,-0.44,z+0.19)],[(.028,.028),(.03,.032),(.028,.036),(.026,.038),(.022,.034),(.017,.024),(.004,.004)],IRON,"handslot.r",8,(1,0,0),colors=[IRON,IRON,IRL,IRL,IRL,IRL,(1,1,1)])]
    for i in range(3): hk.append(torus((x,-0.10+0.055*i-0.02,z),0.033,0.033,0.014,ROPE,"handslot.r",10,5,tilt=Quaternion((1,0,0),math.pi/2).to_matrix()))
    make(f"{prefix}_Hook",hk,m,c,arm)
    print(prefix,"triangoli",tot); return arm
