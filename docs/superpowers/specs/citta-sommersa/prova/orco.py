exec(open("/Users/andrea.terzani/Developer/godot/3dPlatformMtroidVania/docs/superpowers/specs/citta-sommersa/prova/kit.py").read())
SK=srgb("5f8a76"); SKD=srgb("31504f"); SKL=srgb("93b393"); PINK=srgb("a8685f"); DARK=srgb("1f1729"); HAIR=srgb("2b2440"); KELP=srgb("3f7a55")
LEA=srgb("6e4335"); LEAD=srgb("432829"); LEAL=srgb("9a6343"); ROPE=srgb("c2a06c"); BRASS=srgb("d1933f"); BRD=srgb("85522f"); GLASS=srgb("58c7c9")
WOOD=srgb("8a5a42"); WOOL=srgb("a9744f"); IRON=srgb("5a6076"); IRL=srgb("99a2b6"); RUST=srgb("8f4f39"); TOOTH=srgb("eddfb9"); SAIL=srgb("d8c5a4"); RED=srgb("b23b3f"); WHITE=srgb("dfe7d8")
SX,FORE=0.135,0.07   # quanto si allargano le spalle e si allunga l'avambraccio
def edit(eb):
    for s,k in (("l",1),("r",-1)):
        for b,d in (("upperarm",SX),("lowerarm",SX+.02),("wrist",SX+FORE),("hand",SX+FORE),("handslot",SX+FORE)):
            e=eb[f"{b}.{s}"]; e.use_connect=False
        for b,d,t in (("upperarm",SX,SX+.03),("lowerarm",SX+.03,SX+FORE),("wrist",SX+FORE,SX+FORE),("hand",SX+FORE,SX+FORE),("handslot",SX+FORE,SX+FORE)):
            e=eb[f"{b}.{s}"]; e.head.x+=k*d; e.tail.x+=k*t; e.head.z+=.03; e.tail.z+=.03
        for b in ("upperleg","lowerleg","foot","toes"):
            e=eb[f"{b}.{s}"]; e.head.x+=k*.05; e.tail.x+=k*.05
    h=eb["head"]; h.use_connect=False; h.head.y-=.17; h.tail.y-=.17; h.head.z-=.02; h.tail.z-=.02
EX,WX,HX,AZ=0.454+SX+.03,0.72+SX+FORE,0.883+SX+FORE,1.137
def arm_w(p):
    a=smooth((abs(p.x)-EX+0.08)/0.16); b=smooth((abs(p.x)-WX+0.03)/0.06)
    return {"upperarm.l":1-a,"lowerarm.l":a*(1-b),"hand.l":a*b}
def leg_w(p):
    a=smooth((0.36-p.z)/0.12); b=smooth((0.19-p.z)/0.08)
    return {"upperleg.l":1-a,"lowerleg.l":a*(1-b),"foot.l":a*b}

def orc(prefix="Orc"):
    c=coll("Orco"); wipe(c); arm=rig("Orc_Rig",c,edit)
    # --- busto: un masso con la gobba
    tor=loft([(0,.03,.47),(0,-.015,.60),(0,-.045,.76),(0,-.02,.92),(0,.03,1.07),(0,.07,1.20),(0,.06,1.31),(0,-.02,1.385)],[(.28,.25),(.355,.33),(.395,.365),(.425,.345),(.455,.325),(.43,.29),(.31,.235),(.18,.16)],SK,body_w,20,(0,1,0),2.35,colors=[SKD,SK,SK,SK,SK,SK,mix(SK,SKD,.2),SKD])
    tor.brush((.18,-.33,1.03),(.24,.25,.17),(.01,-.075,.015)).brush((0,.34,1.22),(.36,.25,.22),(0,.10,.05),False).brush((0,-.40,.72),(.3,.3,.2),(0,-.04,-.02),False).brush((0,-.36,.98),(.05,.2,.2),(0,.05,0),False)
    tor.paint((0,-.42,.76),(.32,.3,.26),SKL,.9,False).paint((.18,-.38,1.04),(.2,.2,.14),SKL,.55)
    ont=On(tor); body=[tor,ball(ont.front(0,.70,-.005),(.026,.02,.032),SKD,"spine",3,0)]
    for s in (1,-1): body.append(ball(ont.front(s*.235,1.00,-.004),(.026,.014,.024),PINK,"chest",3,0))
    body.append(ball((0,-.10,1.335),(.24,.22,.15),SK,"chest",6,.1))
    for s in (1,-1): body.append(loft([(s*.12,-.02,1.36),(s*.28,.03,1.32),(s*.42,.03,1.22)],[(.13,.11),(.15,.13),(.12,.12)],SK,"chest",10,(0,0,1)))
    # --- testa piccola e bassa, mandibola enorme
    C=V(0,-.27,1.485)
    h=ball(C,(.275,.285,.27),SK,"head",8,.22)
    h.warp(lambda p:(p.x*(1-.16*smooth((p.z-1.50)/.2)),p.y+.05*smooth((p.z-1.52)/.2),p.z))
    h.brush((.12,-.55,1.565),(.18,.2,.07),(0,-.075,.005)).brush((.12,-.55,1.488),(.10,.2,.07),(0,.075,0)).brush((.20,-.45,1.37),(.12,.15,.09),(.035,-.04,0)).brush((0,-.52,1.565),(.04,.2,.06),(0,.03,-.01),False)
    h.grad(1.25,1.6,SKD,.5).paint((.12,-.56,1.49),(.12,.2,.075),SKD,1)
    jaw=ball((0,-.335,1.315),(.285,.265,.135),SK,"head",8,.38)
    jaw.brush((0,-.60,1.30),(.24,.2,.13),(0,-.055,.015),False).brush((.25,-.25,1.31),(.14,.2,.1),(.03,0,0)).brush((0,-.62,1.235),(.1,.2,.06),(0,-.03,-.015),False)
    jaw.grad(1.19,1.38,SKD,.55).paint((0,-.62,1.33),(.26,.2,.09),SKL,.8,False)
    onh=On(h,jaw); head=[h,jaw]
    # labbro scuro e denti di sotto
    mz=lambda x:1.392-.35*x*x
    pts=[onh.front(x,mz(x)+.004,-.003) for x in (-.24,-.18,-.10,0,.10,.18,.24)]
    head.append(loft(pts,[(.010,.010)]+[(.016,.017)]*5+[(.010,.010)],DARK,"head",6,(0,0,1)))
    for x,l,r in ((-.10,.042,.021),(-.035,.034,.020),(.04,.038,.020),(.105,.042,.021)):
        a=onh.front(x,1.385,.004); head.append(cone(a-V(0,0,.02),a+V(0,-.008,l),r,TOOTH,"head",6))
    for s in (1,-1):
        a=onh.front(s*.190,1.370,.0); t=loft([a+V(0,.02,-.03),a+V(s*.020,-.035,.02),a+V(s*.055,-.050,.075),a+V(s*.070,-.035,.135),a+V(s*.062,-.015,.180)],[(.040,.040),(.044,.044),(.036,.036),(.021,.021),(.004,.004)],TOOTH,"head",8,(0,1,0),dome=False,colors=[mix(TOOTH,LEAL,.6),mix(TOOTH,LEAL,.2),TOOTH,TOOTH,(1,1,.9)]); head.append(t)
        if s>0: head.append(torus(a+V(s*.038,-.043,.048),.044,.044,.013,BRASS,"head",12,5,tilt=Quaternion((0,1,0),.32).to_matrix()))
    # naso schiacciato
    n=onh.front(0,1.452); head.append(ball(n+V(0,-.015,.010),(.066,.060,.050),mix(SK,PINK,.35),"head",5,.1))
    for s in (1,-1): head+=[ball(n+V(s*.050,-.010,-.008),(.040,.044,.034),mix(SK,PINK,.4),"head",4,0),ball(n+V(s*.032,-.056,-.020),(.017,.015,.013),DARK,"head",3,0)]
    eyes=[];pup=[]
    for s in (1,-1):
        e=V(s*.122,onh.front(.122,1.495).y+.018,1.497); eyes.append(ball(e,(.068,.056,.056),srgb("ffb02e"),"head",4,0)); pup.append(ball(e+V(-s*.008,-.052,-.002),(.016,.010,.023),DARK,"head",3,0))
        lid=ball(e,(.078,.066,.066),mix(SK,SKD,.45),"head",5,0); lid.clip(e+V(0,0,.018),(s*.42,-.1,1)); head.append(lid)
        br=[onh.front(s*x,z,.004) for x,z in ((.025,1.537),(.085,1.552),(.15,1.580),(.210,1.592))]
        head.append(loft(br,[(.026,.022),(.034,.028),(.030,.024),(.014,.012)],mix(SK,SKD,.55),"head",7,(0,0,1)))
        ear=loft([(s*.24,-.22,1.485),(s*.33,-.16,1.515),(s*.44,-.08,1.545),(s*.53,.0,1.555)],[(.034,.055),(.030,.075),(.020,.05),(.006,.010)],SK,"head",9,(0,0,1),colors=[SK,SK,mix(SK,PINK,.3),mix(SK,PINK,.5)])
        inn=loft([(s*.285,-.207,1.50),(s*.35,-.168,1.52),(s*.44,-.098,1.543)],[(.012,.028),(.012,.045),(.008,.018)],mix(PINK,DARK,.25),"head",7,(0,0,1)); head+=[ear,inn]
    for z in (1.525,): head.append(torus((-.44,-.085,z-.045),.034,.034,.011,BRASS,"head",10,5,tilt=Quaternion((1,0,0),1.35).to_matrix()))
    sc=[onh.front(x,z,.003) for x,z in ((.165,1.655),(.145,1.610),(.13,1.565))]; head.append(loft(sc,[(.007,.007),(.012,.010),(.007,.007)],PINK,"head",6,(1,0,0)))
    sc=[onh.front(x,z,.003) for x,z in ((.135,1.405),(.15,1.375),(.18,1.34))]; head.append(loft(sc,[(.007,.007),(.012,.010),(.007,.007)],PINK,"head",6,(1,0,0)))
    # pittura di guerra sul mento e coda di capelli e alghe
    for x in (-.10,0,.10):
        p_=[onh.front(x,z,.002) for z in (1.335,1.30,1.26,1.235)]; head.append(loft(p_,[(.020,.006),(.020,.006),(.017,.006),(.010,.005)],WHITE,"head",6,(0,1,0)))
    hair=ball(C,(.285,.295,.285),HAIR,"head",8,.22); hair.warp(lambda p:(p.x*(1-.16*smooth((p.z-1.50)/.2)),p.y+.05*smooth((p.z-1.52)/.2),p.z)); hair.clip((0,-.27,1.655),(0,.42,1)); hair.clip((0,0,1.555),(0,0,1)); head.append(hair)
    b=V(0,-.13,1.75)
    head+=[loft([b+V(0,-.02,-.05),b+V(0,.03,.05),b+V(0,.07,.10)],[(.075,.075),(.062,.062),(.070,.070)],HAIR,"head",9,(1,0,0)),torus(b+V(0,.035,.045),.062,.062,.022,BRASS,"head",14,6,tilt=Quaternion((1,0,0),-.45).to_matrix())]
    for dx,l,r,cl in ((0,.44,.07,HAIR),(.075,.36,.048,mix(HAIR,KELP,.15)),(-.075,.38,.05,HAIR),(.035,.47,.026,KELP),(-.05,.43,.024,mix(KELP,HAIR,.3))):
        q=b+V(dx*.4,.07,.10); head.append(loft([q,q+V(dx*.8,.10,.05),q+V(dx*1.3,.20,-.02),q+V(dx*1.6,.25,-.18),q+V(dx*1.5,.22,-l)],[(r*.8,r*.8),(r*1.1,r*1.1),(r*1.15,r),(r*.8,r*.7),(r*.15,r*.15)],cl,"head",8,(1,0,0)))
    # --- cinghie, anello, cintura con un oblo'
    a0=V(0,0,1.0)
    for s in (1,-1):
        body.append(strap(ont,a0,[((0,0,1.15),(s*.42,1,.55)),((0,0,1.2),(s*.72,.35,.9)),((0,0,1.2),(s*.66,-.35,.75)),((0,0,1.12),(s*.45,-1,.18)),((0,0,1.0),(s*.12,-1,-.02)),((0,0,.95),(-s*.04,-1,-.05))],.075,.020,LEAD if s>0 else LEA,body_w,out=.010))
        body.append(strap(ont,a0,[((0,0,.94),(s*.04,-1,-.03)),((0,0,.88),(s*.42,-1,-.06)),((0,0,.82),(s*.95,-.5,-.05)),((0,0,.80),(s,.35,-.02)),((0,0,.86),(s*.5,1,.03)),((0,0,.98),(0,1,.1))],.07,.022,LEA,body_w,out=.022))
    r0=ont.front(0,.945,.035); body+=[torus(r0,.070,.070,.022,BRASS,"chest",16,6,tilt=Quaternion((1,0,0),math.pi/2-.08).to_matrix())]
    belt=rings([(.385,.365,.655,-.02),(.392,.372,.60,-.015),(.385,.36,.545,-.01)],LEAD,"hips",24,2.35,.04); body.append(belt)
    k=V(0,-.405,.60); q=Quaternion((1,0,0),math.pi/2).to_matrix()
    body+=[torus(k,.105,.105,.030,BRASS,"hips",18,7,tilt=q),ball(k+V(0,.01,0),(.09,.022,.09),GLASS,"hips",5,0)]
    for i in range(6): t=math.tau*(i+.5)/6; body.append(ball(k+V(math.cos(t)*.105,-.028,math.sin(t)*.105),(.017,.014,.017),mix(BRASS,(1,1,1),.4),"hips",2,0))
    for s in (1,-1):
        for x,y,rz in ((.30,-.27,.75),(.37,-.02,1.5)):
            body.append(slab((s*x,y,.60),(.07,.03,.085),BRD,"hips",.25,Quaternion((0,0,1),s*rz)))
    # gonnellino di vela a righe
    def flap(y0,sgn,wide,long,seed):
        rnd=random.Random(seed);nx,nz=8,5;v=[];f=[];cs=[]
        for side in (0,1):
            for j in range(nz+1):
                for i in range(nx+1):
                    u=i/nx*2-1; z=.58-long*j/nz-(rnd.uniform(-.03,.035) if j==nz else 0); w=wide*(1+.12*j/nz)
                    y=y0+sgn*(.05*math.sin(j/nz*2.2)+.018*math.sin(u*7)*j/nz)-sgn*(.10*u*u)-sgn*side*.022
                    v.append(V(u*w,y,z)); cs.append(mix(RED if i%4 in (1,2) else SAIL,LEAD,.28*j/nz))
        m=(nx+1)*(nz+1)
        for side in (0,1):
            for j in range(nz):
                for i in range(nx):
                    q=[side*m+j*(nx+1)+i,side*m+j*(nx+1)+i+1,side*m+(j+1)*(nx+1)+i+1,side*m+(j+1)*(nx+1)+i]; f.append(tuple(q if (side==0)==(sgn>0) else reversed(q)))
        s=Sh(v,f,SAIL,"hips"); s.c=cs; return s
    body+=[flap(-.36,-1,.17,.33,3),flap(.335,1,.21,.36,5)]
    for s in (1,-1):
        for i,(x,y,rz) in enumerate(((.285,-.255,.72),(.365,-.05,1.38),(.335,.17,2.05))):
            body.append(slab((s*x,y,.44),(.17,.032,.23),mix(LEA,LEAL,.35*(i%2)),"hips",.35,Quaternion((0,0,1),s*rz)@Quaternion((1,0,0),-.10),1.0))
            for dz in (-.075,): body.append(ball((s*(x+.018*math.sin(rz)),y-.022*math.cos(rz),.44+dz),(.018,.018,.018),BRASS,"hips",2,0))
    body.append(loft([(0,.0,.44),(0,0,.52),(0,0,.60)],[(.29,.25),(.33,.30),(.34,.32)],LEAD,"hips",16,(0,1,0),2.3))
    body+=barnacles(ont,(.12,.42,1.20),(.12,.05,.09),8,.034,"chest",4)
    # --- gambe corte e tozze, stivali legati
    def leg():
        x=.221; L=[loft([(x-.02,0,.52),(x,-.005,.40),(x,-.01,.30)],[(.155,.165),(.150,.16),(.125,.135)],LEAD,leg_w,12,(0,1,0)),
         loft([(x,.0,.31),(x,.01,.22),(x,.015,.12)],[(.115,.12),(.120,.125),(.110,.118)],LEA,leg_w,12,(0,1,0),2.3,colors=[LEAL,LEA,LEA]),torus((x,0,.315),.125,.13,.030,SAIL,leg_w,16,6,.2),
         loft([(x,.13,.07),(x,.03,.095),(x+.004,-.10,.085),(x+.010,-.24,.070)],[(.10,.062),(.122,.092),(.138,.080),(.128,.062)],LEA,"foot.l",12,(0,0,1),2.7,colors=[LEAD,LEA,LEA,LEA]),
         loft([(x+.006,-.185,.074),(x+.010,-.255,.070),(x+.010,-.30,.060)],[(.142,.074),(.136,.068),(.105,.050)],IRON,"toes.l",12,(0,0,1),2.7,colors=[IRL,IRON,IRON]),slab((x+.005,-.085,.018),(.215,.36,.034),LEAD,"foot.l",.3)]
        for z,t in ((.27,.12),(.225,-.14),(.18,.1)): L.append(torus((x,.008,z),.124,.130,.014,ROPE,leg_w,14,5,tilt=Quaternion((0,1,0),t).to_matrix()))
        return L
    # --- braccia
    def fist(S=1.42):
        m=lambda p:V(HX+(p[0]-.883)*S,p[1]*S,1.079+(p[2]-1.049)*S); A=[ball(m((.835,0,1.108)),(.085*S,.108*S,.068*S),SK,"hand.l",5,.4)]
        for y,r in ((-.078,.042),(0.0,.045),(.078,.042)): A.append(loft([m(p) for p in ((.86,y,1.125),(.945,y,1.118),(.968,y,1.055),(.93,y,1.005),(.87,y,1.008))],[(r*S,r*S)]*4+[(r*S*.8,)*2],SK,"hand.l",8,(0,1,0),colors=[SK,SKL,SKL,SK,SKD]))
        A.append(loft([m(p) for p in ((.81,-.075,1.08),(.845,-.138,1.045),(.90,-.135,1.01))],[(.046*S,)*2,(.045*S,)*2,(.034*S,)*2],SK,"hand.l",8,(0,0,1),colors=[SK,SKL,SKL])); return A
    def armp(left):
        A=[loft([(.34,0,AZ),(.42,.0,AZ+.005),(.52,.005,AZ),(EX,.014,AZ),(EX+.09,.012,AZ),(EX+.18,.004,AZ),(WX,0,AZ),(WX+.05,0,AZ)],[(.17,.165),(.175,.172),(.150,.150),(.118,.122),(.150,.150),(.140,.140),(.100,.102),(.09,.09)],SK,arm_w,14,(0,0,1),colors=[SK,SK,SK,mix(SK,SKD,.35),SK,SK,mix(SK,SKD,.25),SK])]
        A[0].paint((.44,-.05,AZ+.17),(.17,.2,.1),SKL,.5,False)
        for x in ((.475,.515,.555) if not left else ()):  # tatuaggio a onde
            A.append(loft([(x,-.150*math.cos(t),AZ+.150*math.sin(t)) for t in (-.7,-.35,0,.35,.7,1.05,1.4)],[(.005,.012)]*7,WHITE,"upperarm.l",6,(1,0,0)))
        if left:  # spallaccio di doghe di botte
            for i in range(5):
                t=-1.36+i*.68; q=Quaternion((1,0,0),-t)
                pts=[V(x,0,0)+q@V(0,0,r) for x,r in ((.27,.225),(.37,.255),(.49,.248),(.60,.205))]
                A.append(loft([p+V(0,0,AZ) for p in pts],[(.078,.022),(.086,.024),(.084,.024),(.070,.022)],mix(WOOD,WOOL,.5*(i%2)),"upperarm.l",8,q@V(0,0,1),3.0,colors=[mix(WOOD,WOOL,.5*(i%2)),WOOD,mix(WOOD,WOOL,.3),mix(WOOD,LEAD,.3)]))
            for x,r in ((.335,.274),(.54,.254)):
                A.append(loft([V(x,math.sin(t)*r,AZ+math.cos(t)*r) for t in [-1.6+.32*k for k in range(11)]],[(.024,.010)]*11,IRON,"upperarm.l",6,(0,0,1) if 0 else (.0,.3,1),3))
            on=On(*A); A+=barnacles(on,(.43,-.12,AZ+.22),(.09,.08,.05),6,.032,"upperarm.l",7)
            for x in (WX-.12,WX-.075,WX-.03): A.append(torus((x,0,AZ),.128-(x-WX+.12)*.2,.128-(x-WX+.12)*.2,.026,ROPE,"lowerarm.l",14,6,.12,tilt=Quaternion((0,1,0),math.pi/2+.08).to_matrix()))
        else:
            A.append(loft([(WX-.15,0,AZ),(WX-.05,0,AZ),(WX+.005,0,AZ)],[(.158,.158),(.140,.140),(.122,.122)],LEA,"lowerarm.l",12,(0,0,1),dome=False,colors=[LEAL,LEA,LEAD]))
            for x,r in ((WX-.14,.158),(WX-.01,.128)): A.append(torus((x,0,AZ),r,r,.016,BRASS,"lowerarm.l",16,5,tilt=Quaternion((0,1,0),math.pi/2).to_matrix()))
            for i in range(4): t=math.tau*(i+.5)/4; d=V(0,math.cos(t),math.sin(t)); p=V(WX-.075,0,AZ)+d*.14; A.append(cone(p,p+d*.075,.026,IRL,"lowerarm.l",6))
        return A+fist()
    legL=leg(); parts={"Body":body,"Head":head,"ArmLeft":armp(True),"ArmRight":[x.mirror() for x in armp(False)],"LegLeft":legL,"LegRight":[x.mirror() for x in legL]}
    occlusion([x for p in parts.values() for x in p]); m=paint_mat(); tot=0
    for n_,p in parts.items(): tot+=make(f"{prefix}_{n_}",p,m,c,arm)["tris"]
    tot+=make(f"{prefix}_Eyes",eyes,paint_mat("prova_occhi",.35,0,1.6),c,arm)["tris"]; make(f"{prefix}_Pupils",pup,m,c,arm)
    # --- l'ancora
    x,z=-HX,1.079; w="handslot.r"; A=[loft([(x,.42,z),(x,.0,z),(x,-.62,z),(x,-1.12,z)],[(.042,.042),(.044,.044),(.050,.050),(.064,.064)],IRON,w,8,(0,0,1),colors=[IRON,RUST,IRON,mix(IRON,RUST,.4)])]
    A.append(torus((x,.52,z),.095,.095,.024,IRL,w,16,6,tilt=Quaternion((0,1,0),math.pi/2).to_matrix()))
    A.append(loft([(x,-.36,z-.30),(x,-.36,z),(x,-.36,z+.30)],[(.036,.036),(.052,.052),(.036,.036)],WOOD,w,8,(1,0,0),colors=[WOOL,WOOD,WOOL]))
    for s in (1,-1):
        A.append(ball((x,-.36,z+s*.32),(.052,.052,.052),IRON,w,3,.2)); arc=[(0,-1.16),(.17,-1.13),(.33,-1.03),(.45,-.87)]
        A.append(loft([(x,y,z+s*q) for q,y in arc],[(.075,.075),(.066,.070),(.054,.058),(.036,.038)],IRON,w,9,(1,0,0),colors=[IRON,IRON,mix(IRON,RUST,.5),IRL]))
        t=V(x,-.80,z+s*.485); A.append(loft([t+V(0,-.20,-s*.10),t+V(0,-.08,-s*.02),t+V(0,.08,s*.045)],[(.10,.030),(.115,.034),(.010,.010)],IRL,w,8,(0,.4,s),3,dome=False,colors=[IRON,IRL,(1,1,1)]))
    A.append(cone((x,-1.14,z),(x,-1.32,z),.066,IRL,w,8))
    on=On(*A); A+=barnacles(on,(x,-1.10,z-.1),(.06,.1,.16),7,.036,w,9)+barnacles(on,(x,-.75,z+.05),(.05,.12,.05),4,.028,w,3)
    for i in range(4): A.append(torus((x,.10-.045*i,z),.050,.050,.018,ROPE,w,10,5,tilt=Quaternion((1,0,0),math.pi/2).to_matrix()))
    A+= [loft([(x,-.60,z-.05),(x+.02,-.58,z-.17),(x-.01,-.60,z-.28),(x+.015,-.59,z-.36)],[(.030,.010),(.036,.010),(.026,.009),(.006,.005)],KELP,w,6,(1,0,0)),loft([(x,-.68,z-.05),(x-.015,-.69,z-.14),(x+.01,-.68,z-.24)],[(.026,.010),(.030,.010),(.006,.005)],mix(KELP,(1,1,1),.15),w,6,(1,0,0))]
    occlusion(A,far=.25); make(f"{prefix}_Anchor",A,m,c,arm); print(prefix,"triangoli",tot); return arm
