"""Deinonychus, Brachiosaurus e Quetzalcoatlus (o T. rex vem de preparar_trex.py). Uso: python criar_dinos.py [deinonychus|brachiosaurus|quetzalcoatlus]"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
def pernas(P,t,amp,joelho,lados=(("E",0),("D",.5)),pre=("coxa","canela","meta","pe")):
    for s,f in lados:
        p=2*pi*(t+f); w=max(0,cos(p)); c=amp*sin(p); k=joelho*w
        P.rot(pre[0]+s,-c-k*.35); P.rot(pre[1]+s,k); P.rot(pre[2]+s,c*.35-k*.55); P.rot(pre[3]+s,c*.65+k*.0)
def teropode(nome,esc,g,cab,pesc,br,rabo,faces,feroz):
    """g=grossura, cab=cabeca, br=bracos; medidas com quadril em z=1"""
    limpar(); m=mat("dino_"+nome,(.12,.10,.08)); osso=mat("osso",(.4,.34,.24)); boca=mat("carne",(.2,.03,.03)); S=lambda c:[tuple(x*esc for x in p) for p in c]
    hz=1.30+pesc*.16; hy=-.93-pesc*.02
    corpo=[(0,.10,1.0,.13*g,.17*g),(0,-.15,.99,.14*g,.18*g),(0,-.42,1.02,.15*g,.19*g),(0,-.62,1.07,.115*g,.145*g)]
    pescoco=[(0,-.62,1.07,.115*g,.145*g),(0,-.80,1.20+pesc*.05,.078*g,.10*g),(0,hy,hz,.07*g,.085*g)]
    cauda=[(0,.10,1.0,.125*g,.16*g),(0,.42,1.0,.085*g,.11*g),(0,.85,.98,.048*g,.06*g),(0,1.35*rabo,1.0,.024*g,.028*g),(0,1.75*rabo,1.04,.010,.011)]
    h=cab; cran=[[(0,hy-.0,hz,.075*h,.080*h),(0,hy-.14*h,hz+.010,.078*h,.078*h),(0,hy-.30*h,hz-.015*h,.052*h,.055*h),(0,hy-.46*h,hz-.035*h,.040*h,.036*h)]]
    mand=[(0,hy-.02*h,hz-.075*h,.060*h,.034*h),(0,hy-.22*h,hz-.115*h,.046*h,.024*h),(0,hy-.43*h,hz-.120*h,.030*h,.017*h)]
    arc=[(.052*h,hy-.08*h,hz+.066*h,.020*h,.020*h),(.045*h,hy-.18*h,hz+.066*h,.024*h,.020*h),(.026*h,hy-.34*h,hz+.030*h,.013*h,.013*h)]
    coxa=[(.09*g,.04,.97,.085*g,.13*g),(.135*g,-.07,.80,.080*g,.10*g),(.15*g,-.15,.62,.045*g,.052*g)]
    canela=[(.15*g,-.15,.62,.045*g,.052*g),(.15*g,-.02,.48,.042*g,.050*g),(.15*g,.12,.29,.024*g,.026*g)]; meta=[(.15*g,.12,.29,.025*g,.027*g),(.15*g,-.01,.05,.026*g,.030*g)]
    dedos=[[(.15*g,-.01,.045,.027*g,.028*g),(.15*g+d*.8,-.12,.035,.021*g,.022*g),(.15*g+d*1.3,-.21,.022,.014*g,.015*g)] for d in(-.055*g,0,.055*g)]
    ox,oy,oz=.115*g,-.56,.98; braco=[(ox,oy,oz,.032*g*br**.5,.036*g*br**.5),(ox+.05*br,oy+.07*br,oz-.15*br,.022*g*br**.5,.024*g*br**.5)]; ante=[braco[-1],(ox+.05*br,oy-.10*br,oz-.24*br,.016*g*br**.5,.017*g*br**.5)]
    mx,my,mz=ante[-1][:3]; mao=[[(mx,my,mz,.012*g*br**.5,.012*g*br**.5),(mx+d*br,my-.07*br,mz-.035*br,.008*g*br**.5,.008*g*br**.5)] for d in(-.02,.02)]
    dorso=[[(0,y,z,.010*g,.03*g),(0,y+.03,z+.006,.007*g,.02*g)] for y,z in[(-.55+i*.09,1.07+.128*g-.007*i-.035*(i>6)*(i-6)*.35) for i in range(13)]]
    L=[corpo,pescoco,cauda,mand,*cran,*dorso]
    for c in(arc,coxa,canela,meta,*dedos,braco,ante,*mao): L+=[c,espelhar(c)]
    o=fundir(nome,[S(c) for c in L],m,.0105*esc,faces,.004*esc,9/esc,1.2*esc/2)
    if nome!="trex":      # penas: laminas finas no braco, na nuca e na ponta da cauda
        vs=[];fs=[]
        def pena(p,d,l,w,lado):
            p,d,lado=V(p),V(d).normalized(),V(lado).normalized(); i=len(vs); vs.extend([p-lado*w*.3,p+lado*w*.3,p+d*l*.6+lado*w*.5,p+d*l,p+d*l*.6-lado*w*.5]); fs.append((i,i+1,i+2,i+3,i+4))
        grupos=[]
        def lote(osso_,f): a=len(vs); f(); grupos.append((osso_,range(a,len(vs))))
        for s,k in(("E",1),("D",-1)):
            lote("ante"+s,lambda:[pena((k*(ox+.05*br),oy+.07*br-.17*br*i/8,oz-.15*br-.09*br*i/8),(k*.35,1,-.35-.05*i),.20,.035,(0,.3,1)) for i in range(9)])
        lote("rabo3",lambda:[pena((k*.01,1.25*rabo+.045*i,1.0+.004*i),(k*.8,1,.05),.20,.035,(1,-k,0)) for i in range(11) for k in(1,-1)])
        lote("pescoco1",lambda:[pena((0,-.66-.02*i,1.20+.02*i),(((i%3)-1)*.35,1,.55),.11,.03,(1,0,0)) for i in range(9)])
        lote("cabeca",lambda:[pena((0,hy+.03-.02*i,hz+.05),(((i%3)-1)*.3,1,.55),.10,.024,(1,0,0)) for i in range(6)])
        p=malha("penas",[v*esc for v in vs],fs,mat("penas",(.05,.04,.035)))
        for b,r in grupos: p.vertex_groups.new(name=b).add(list(r),1,"REPLACE")
        penas=[p]
    else: penas=[]
    B=[("quadril",(0,.10,1.0),(0,-.15,.99),None),("coluna",(0,-.15,.99),(0,-.42,1.02),"quadril"),("peito",(0,-.42,1.02),(0,-.64,1.08),"coluna"),("pescoco1",(0,-.64,1.08),(0,-.80,1.2+pesc*.05),"peito"),("pescoco2",(0,-.80,1.2+pesc*.05),(0,hy,hz),"pescoco1"),("cabeca",(0,hy,hz),(0,hy-.46*h,hz-.03*h),"pescoco2"),("mandibula",(0,hy-.02*h,hz-.06*h),(0,hy-.43*h,hz-.12*h),"cabeca"),("rabo1",(0,.10,1.0),(0,.5,1.0),"quadril"),("rabo2",(0,.5,1.0),(0,1.0*rabo,.98),"rabo1"),("rabo3",(0,1.0*rabo,.98),(0,1.75*rabo,1.04),"rabo2")]
    for s,k in(("E",1),("D",-1)):
        q=lambda c:(k*c[0],c[1],c[2])
        B+=[("coxa"+s,q((.10*g,.02,.96)),q(coxa[-1]),"quadril"),("canela"+s,q(coxa[-1]),q(canela[-1]),"coxa"+s),("meta"+s,q(canela[-1]),q(meta[-1]),"canela"+s),("pe"+s,q(meta[-1]),(k*.15*g,-.21,.022),"meta"+s),("braco"+s,q(braco[0]),q(braco[1]),"peito"),("ante"+s,q(ante[0]),q(ante[1]),"braco"+s)]
    arm=esqueleto([(n,V(a)*esc,V(b)*esc,p) for n,a,b,p in B]); vestir(o,arm); ex=list(penas); C=lambda p,d,l,r,b,mt=osso: ex.append(cone(V(p)*esc,d,l*esc,r*esc,b,mt))
    for k in(1,-1):
        s="E" if k>0 else "D"
        for i in range(9):
            t=i/8; C((k*(.060-.030*t)*h,hy-(.10+.35*t)*h,hz-(.045+.022*t)*h),(k*.1,.12,-1),(.040+.012*(i%3==0))*h*feroz,.0065*h*feroz,"cabeca")
            C((k*(.044-.020*t)*h,hy-(.10+.31*t)*h,hz-(.096+.012*t)*h),(k*.12,.1,1),.026*h*feroz,.0055*h*feroz,"mandibula")
        for d in(-.055*g,0,.055*g): C((k*(.15*g+d*1.3),-.21,.024),(0,-1,-.25),.055*g,.013*g,"pe"+s)
        if nome!="trex": C((k*.115*g,-.10,.055),(0,-.7,1),.095,.015,"pe"+s)
        ex.append(cone(V((k*.070*h,hy-.135*h,hz+.036*h))*esc,(k,0,0),.018*h*esc,.013*h*esc,"cabeca",mat("olho_dino",(.6,.35,.05)))) 
    juntar(o,ex); P=Pose(arm,["peE","peD"]); r=P.rot
    def rabo_(t,a,x=0): [r(n,x=x,z=a*sin(2*pi*t-i*.9)) for i,n in enumerate(("rabo1","rabo2","rabo3"))]
    lento=nome=="trex"
    def parado(t): s=sin(2*pi*t); r("peito",1.2*s); r("pescoco1",-1.5*s,z=7*s); r("pescoco2",z=9*sin(2*pi*t+.6)); r("cabeca",2*s,z=8*sin(2*pi*t+1)); r("mandibula",3+2*s); rabo_(t,6)
    def andar(t): r("quadril",z=4*sin(2*pi*t)); r("peito",2,z=-4*sin(2*pi*t)); r("pescoco1",(3 if lento else 8)*cos(4*pi*t)); r("cabeca",-(3 if lento else 8)*cos(4*pi*t-.4),y=3*sin(2*pi*t)); r("mandibula",4); pernas(P,t,21 if lento else 25,44); rabo_(t,9)
    def correr(t): r("peito",5,z=-5*sin(2*pi*t)); r("pescoco1",14+3*cos(4*pi*t)); r("cabeca",-17); r("mandibula",14); pernas(P,t,34 if lento else 40,70); rabo_(t,8,-3); return 0,(0 if lento else .05)*esc*max(0,-cos(4*pi*t))
    def alerta(t): k=min(1,sin(pi*t)*1.8); r("peito",-9*k); r("pescoco1",-20*k,z=12*sin(6*pi*t)*k); r("cabeca",24*k-6*k,y=16*sin(4*pi*t)*k); r("mandibula",(8+16*max(0,sin(8*pi*t)))*k); rabo_(t,10,-5*k)
    def rugir(t):
        a=sin(pi*min(1,t/.25)/2) if t<.25 else 1 if t<.75 else cos(pi*(t-.75)/.5); r("peito",6*a); r("pescoco1",10*a,z=7*sin(8*pi*t)*a); r("cabeca",-20*a,y=4*sin(20*pi*t)*a); r("mandibula",36*a); rabo_(t,12,-6*a)
    def golpe(t):      # recua a cabeca, abre a boca e fecha na frente
        a=sin(pi*t/.36) if t<.36 else 0; b=0 if t<.25 else sin(pi*(t-.25)/.75)
        r("peito",-6*a+10*b); r("pescoco1",-22*a+30*b); r("pescoco2",-12*a+14*b); r("cabeca",22*a-26*b); r("mandibula",4+34*max(a,b if t<.5 else 0)); rabo_(t,8,-10*b)
        if not lento:
            for s in "ED": r("coxa"+s,-42*b); r("canela"+s,30*b); r("pe"+s,-30*b); r("braco"+s,-50*b)
            return 0,.22*esc*b
    P.anim("Golpe",34 if lento else 22,golpe)
    for n,f,fn in(("Parado",120,parado),("Andar",54 if lento else 32,andar),("Correr",30 if lento else 17,correr),("Rugir" if lento else "Alerta",100 if lento else 60,rugir if lento else alerta)): P.anim(n,f,fn)
    arm.animation_data.action=bpy.data.actions["Parado"]; salvar(nome); exportar(nome,[o,arm],True); print(nome,"ok",len(o.data.polygons),[round(x,1) for x in o.dimensions])
def braquio():
    limpar(); m=mat("dino_brachiosaurus",(.14,.13,.11))
    L=[[(0,2.3,4.1,.85,1.0),(0,.7,4.45,1.15,1.3),(0,-1.0,5.0,1.0,1.2)],[(0,-1.0,5.0,.95,1.1),(0,-2.0,6.2,.55,.66),(0,-2.9,8.0,.38,.44),(0,-3.55,9.9,.30,.33),(0,-3.95,10.75,.28,.28)],[(0,-3.95,10.8,.28,.29),(0,-4.35,10.8,.24,.21),(0,-4.85,10.62,.19,.13)],[(0,-4.05,11.0,.13,.17),(0,-4.32,11.05,.10,.15)],[(0,2.3,4.1,.8,.95),(0,3.9,3.8,.46,.55),(0,5.8,3.1,.24,.28),(0,8.2,2.6,.07,.08)]]
    F=[(.72,-1.0,4.5,.48,.70),(.80,-.80,2.65,.33,.36),(.80,-1.0,1.25,.25,.27),(.80,-1.02,.30,.30,.28),(.80,-1.06,.17,.36,.17)]; T=[(.62,2.2,3.8,.58,.80),(.74,1.75,2.2,.38,.42),(.74,2.1,1.0,.27,.29),(.74,2.0,.28,.32,.26),(.74,1.96,.17,.37,.17)]
    for c in(F,T): L+=[c,espelhar(c)]
    o=fundir("brachiosaurus",L,m,.075,14000,.03,1.6,3)
    B=[("quadril",(0,2.3,4.1),(0,.7,4.45),None),("peito",(0,.7,4.45),(0,-1.0,5.0),"quadril"),("pescoco1",(0,-1.0,5.0),(0,-2.0,6.2),"peito"),("pescoco2",(0,-2.0,6.2),(0,-2.9,8.0),"pescoco1"),("pescoco3",(0,-2.9,8.0),(0,-3.95,10.75),"pescoco2"),("cabeca",(0,-3.95,10.75),(0,-4.9,10.6),"pescoco3"),("rabo1",(0,2.3,4.1),(0,3.9,3.8),"quadril"),("rabo2",(0,3.9,3.8),(0,5.8,3.1),"rabo1"),("rabo3",(0,5.8,3.1),(0,8.2,2.6),"rabo2")]
    for s,k in(("E",1),("D",-1)):
        for n,c,p in(("f",F,"peito"),("t",T,"quadril")): q=[(k*x[0],x[1],x[2]) for x in c]; B+=[(n+"cima"+s,q[0],q[1],p),(n+"meio"+s,q[1],q[2],n+"cima"+s),(n+"baixo"+s,q[2],q[4],n+"meio"+s)]
    arm=esqueleto(B); vestir(o,arm); P=Pose(arm,["tbaixoE","tbaixoD"]); r=P.rot
    def pescoco(t,a): [r(n,x=a*.5*sin(2*pi*t+i),z=a*sin(2*pi*t-i*.7)) for i,n in enumerate(("pescoco1","pescoco2","pescoco3","cabeca"))]; [r(n,z=6*sin(2*pi*t-i*.8)) for i,n in enumerate(("rabo1","rabo2","rabo3"))]
    def andar(t):
        pescoco(t,2.5); r("quadril",y=1.5*sin(2*pi*t))
        for pre,s,f in(("t","E",0),("f","E",.25),("t","D",.5),("f","D",.75)): p=2*pi*(t+f); w=max(0,cos(p)); c=15*sin(p); r(pre+"cima"+s,-c-9*w); r(pre+"meio"+s,26*w); r(pre+"baixo"+s,c-14*w)
    
    def baixar(t):     # abaixa o pescoco (beber, cheirar o jogador) e volta
        k=.5-.5*cos(pi*min(1,t/.3)) if t<.3 else 1 if t<.72 else .5+.5*cos(pi*(t-.72)/.28); pescoco(t,2.5*(1-k)); s_=sin(8*pi*t)*k
        r("peito",x=5*k); r("pescoco1",x=30*k); r("pescoco2",x=34*k+2*s_); r("pescoco3",x=28*k,z=6*s_); r("cabeca",x=-30*k+4*s_)
    P.anim("Parado",180,lambda t:pescoco(t,5),2); P.anim("Baixar",240,baixar,2); P.anim("Andar",96,andar,2); arm.animation_data.action=bpy.data.actions["Parado"]; salvar("brachiosaurus"); exportar("brachiosaurus",[o,arm],True); print("brachiosaurus ok",len(o.data.polygons),[round(x,1) for x in o.dimensions])
def pterossauro():
    limpar(); m=mat("dino_quetzalcoatlus",(.10,.10,.09)); bico=mat("bico",(.16,.12,.08))
    L=[[(0,.62,1.95,.15,.17),(0,.2,2.12,.21,.25),(0,-.22,2.42,.24,.28),(0,-.42,2.72,.15,.18)],[(0,-.42,2.72,.14,.17),(0,-.50,3.3,.095,.11),(0,-.46,3.9,.085,.10),(0,-.56,4.35,.095,.11)],[(0,-.56,4.38,.10,.13),(0,-.80,4.32,.085,.12),(0,-1.1,4.20,.06,.08)],[(0,-.62,4.50,.022,.10),(0,-.42,4.80,.022,.13),(0,-.16,5.02,.018,.09),(0,.05,5.08,.015,.03)]]
    b=[(.24,-.22,2.46,.10,.11),(.52,.22,1.62,.062,.07),(.52,-.02,1.5,.06,.06),(.50,-.38,.62,.042,.045),(.50,-.42,.06,.045,.035),(.52,-.62,.035,.022,.02)]
    dobra=[(.50,-.40,.60,.04,.05),(.50,.10,1.5,.030,.06),(.44,.75,2.45,.024,.05),(.40,1.05,2.9,.014,.02)]; pele=[(.48,-.1,1.0,.016,.18),(.46,.32,1.7,.016,.26),(.42,.62,2.25,.016,.17)]
    pt=[(.14,.58,1.9,.10,.13),(.21,.30,1.12,.052,.06),(.21,.72,.50,.036,.04),(.21,.52,.05,.036,.03),(.22,.26,.03,.03,.02)]
    for c in(b,dobra,pele,pt): L+=[c,espelhar(c)]
    o=fundir("quetzalcoatlus",L,m,.026,11000,.008,6,1); bc=fundir("bico",[[(0,-1.05,4.22,.055,.07),(0,-1.7,3.93,.034,.05),(0,-2.35,3.62,.010,.015)],[(0,-.95,4.12,.045,.03),(0,-1.6,3.78,.026,.028),(0,-2.25,3.50,.008,.010)]],bico,.012,900)
    B=[("quadril",(0,.62,1.95),(0,.2,2.12),None),("peito",(0,.2,2.12),(0,-.42,2.72),"quadril"),("pescoco1",(0,-.42,2.72),(0,-.50,3.3),"peito"),("pescoco2",(0,-.50,3.3),(0,-.56,4.35),"pescoco1"),("cabeca",(0,-.56,4.35),(0,-2.3,3.6),"pescoco2")]
    for s,k in(("E",1),("D",-1)):
        q=lambda c:(k*c[0],c[1],c[2]); B+=[("asa"+s,q(b[0]),q(b[1]),"peito"),("mao"+s,q(b[1]),q(b[4]),"asa"+s),("dobra"+s,q(dobra[0]),q(dobra[3]),"mao"+s),("coxa"+s,q(pt[0]),q(pt[1]),"quadril"),("canela"+s,q(pt[1]),q(pt[2]),"coxa"+s),("pe"+s,q(pt[2]),q(pt[4]),"canela"+s)]
    arm=esqueleto(B); vestir(o,arm); bc.vertex_groups.new(name="cabeca").add(range(len(bc.data.vertices)),1,"REPLACE"); ex=[bc]
    for k in(1,-1): ex.append(cone((k*.075,-.80,4.38),(k,0,0),.03,.022,"cabeca",mat("olho_dino",(.6,.35,.05))))
    juntar(o,ex); P=Pose(arm,["peE","peD","maoE","maoD"]); r=P.rot
    def parado(t): s=sin(2*pi*t); r("pescoco1",2*s,z=5*s); r("pescoco2",-2*s,z=8*sin(2*pi*t+.5)); r("cabeca",3*sin(4*pi*t),y=9*sin(2*pi*t+1),z=10*sin(2*pi*t+.9))
    def olhar(t): k=sin(pi*min(1,t*2.5)/2) if t<.4 else 1 if t<.85 else cos(pi*(t-.85)/.3); r("pescoco1",-6*k); r("pescoco2",-7*k); r("cabeca",24*k,y=26*k,z=6*sin(12*pi*t)*k)
    def andar(t):
        r("pescoco1",7*cos(4*pi*t)); r("cabeca",-7*cos(4*pi*t-.5)); r("quadril",z=3*sin(2*pi*t))
        for s,f in(("E",0),("D",.5)):
            p=2*pi*(t+f); w=max(0,cos(p)); c=20*sin(p); r("coxa"+s,-c-14*w); r("canela"+s,34*w); r("pe"+s,c-20*w); p+=1.6; w=max(0,cos(p)); c=17*sin(p); r("asa"+s,-c-6*w); r("mao"+s,20*w)
    def bicar(t):
        a=sin(pi*t/.4) if t<.4 else 0; b=0 if t<.3 else sin(pi*(t-.3)/.7)
        r("peito",12*b); r("pescoco1",-16*a+44*b); r("pescoco2",-20*a+34*b); r("cabeca",26*a-20*b)
    P.anim("Golpe",34,bicar)
    P.anim("Parado",150,parado,2); P.anim("Alerta",75,olhar); P.anim("Andar",44,andar); arm.animation_data.action=bpy.data.actions["Parado"]; salvar("quetzalcoatlus"); exportar("quetzalcoatlus",[o,arm],True); print("quetzalcoatlus ok",len(o.data.polygons),[round(x,1) for x in o.dimensions])
q="" if __name__!="__main__" else sys.argv[1] if len(sys.argv)>1 else "tudo"
if q=="trex_antigo": teropode("trex",3.4,1.28,1.55,0,.42,1.0,16000,1.15)
if q in("deinonychus","tudo"): teropode("deinonychus",.95,.78,.82,1.0,1.25,1.05,11000,.8)
if q in("brachiosaurus","tudo"): braquio()
if q in("quetzalcoatlus","tudo"): pterossauro()
