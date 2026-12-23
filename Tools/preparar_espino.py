"""Espinossauro do jogo, esculpido sobre o prototipo (Tools/base/espino_prototipo.glb): mesmas proporcoes e silhueta,
com musculos, papo, crista, cauda de remo, vela refeita, esqueleto e animacoes. Uso: python preparar_espino.py"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
from criar_dinos import pernas
ESC=1.5
import time; T0=time.time(); passo=lambda n:print(n,round(time.time()-T0,1),"s",flush=True)
sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
limpar(); O.import_scene.gltf(filepath=D+"/base/espino_prototipo.glb")
o0=next(x for x in bpy.data.objects if x.type=="MESH" and x.vertex_groups); nomes=[g.name for g in o0.vertex_groups]
b=bmesh.new(); b.from_mesh(o0.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-4); b.verts.ensure_lookup_table(); dl=b.verts.layers.deform.active
P0=np.array([v.co[:] for v in b.verts]); osso0=[nomes[max(v[dl].items(),key=lambda q:q[1])[0]] for v in b.verts]; mats0=[x.name for x in o0.data.materials]
F0=[([v.index for v in f.verts],mats0[f.material_index]) for f in b.faces]; b.free()
for x in list(bpy.data.objects): bpy.data.objects.remove(x)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
def forma(P):
    """acerta as proporcoes do prototipo: focinho sem a bola, cranio mais baixo, cauda em remo"""
    P=P.copy(); x,y,z=P.T; f=sm(-y,2.55,2.85); cima=z>2.24
    P[:,0]=x*(1-.16*f); P[:,2]=np.where(cima,2.24+(z-2.24)*(1-.22*f),z); z=P[:,2].copy()
    c=sm(-y,1.35,1.6)*(1-sm(-y,1.95,2.3))*(z>2.45); P[:,2]=z-(z-2.45)*.26*c
    t=np.clip((y-1.45)/4.3,0,1); k=sm(y,1.6,2.3); cz=1.90-.0389*(y-1.45); P[:,2]=np.where(k>0,cz+(P[:,2]-cz)*(1-k+k*(.72+.30*np.sin(pi*np.clip(t*1.12-.10,0,1)))),P[:,2]); return P
P0=forma(P0)
def parte(cond):
    fs=[f for f in F0 if cond(f)]; us=sorted({i for f,_ in fs for i in f}); ix={v:i for i,v in enumerate(us)}; return P0[us],[[ix[i] for i in f] for f,_ in fs],us
pele=mat("dino_spino",(.16,.18,.15)); M={"Spino_boca":mat("gengiva",(.2,.05,.04)),"Spino_olho":mat("olho_dino",(.7,.5,.1)),"Spino_pupila":mat("pupila",(.01,.01,.01)),"Spino_dentes":mat("osso",(.6,.55,.4)),"Spino_garras":mat("garra",(.07,.06,.05))}; velam=mat("vela",(.3,.08,.05))
par=lambda *c:[q for k in c for q in(k,espelhar(k))]
corpo=[[(0,-.45,2.02,.40,.45),(0,-1.0,2.17,.31,.37),(0,-1.42,2.36,.25,.28),(0,-1.72,2.42,.23,.22)],            # pescoco
 [(0,-.75,1.80,.24,.24),(0,-.35,1.68,.36,.33),(0,.45,1.62,.38,.34),(0,1.15,1.68,.30,.30)],                       # quilha do peito e ventre
 [(0,-.85,2.40,.07,.10),(0,-.45,2.46,.10,.16),(0,.4,2.52,.13,.20),(0,1.2,2.46,.11,.18),(0,2.0,2.32,.07,.12)],    # base da vela
 [(0,.75,1.95,.45,.52),(0,1.5,1.92,.37,.49),(0,2.3,1.88,.27,.40),(0,3.3,1.85,.17,.28)],                          # quadril para a cauda
 [(0,-2.62,2.44,.06,.05),(0,-2.25,2.50,.05,.08),(0,-1.98,2.56,.04,.11),(0,-1.78,2.60,.06,.06)],                  # crista do focinho
 [(0,-1.35,2.18,.21,.17),(0,-1.60,2.17,.17,.10)]]                                                                 # papo
corpo+=par([(.13,-2.80,2.36,.06,.06),(.15,-2.35,2.42,.05,.05),(.20,-1.98,2.55,.06,.05),(.245,-1.72,2.63,.05,.05),(.20,-1.50,2.60,.06,.06)],
 [(.19,-1.55,2.40,.12,.17),(.17,-1.80,2.33,.09,.11)],
 [(.40,.80,1.90,.25,.40),(.50,.62,1.60,.26,.40),(.56,.32,1.26,.20,.25),(.57,.16,1.03,.165,.18)],
 [(.57,.20,.98,.15,.17),(.57,.38,.76,.165,.17),(.57,.60,.42,.095,.10)],[(.57,.65,.35,.095,.10),(.57,.38,.21,.085,.09),(.57,.10,.13,.13,.085)],
 [(.36,-.48,2.05,.19,.26),(.50,-.60,1.86,.155,.20),(.62,-.75,1.58,.115,.125),(.655,-.80,1.49,.105,.11)],[(.655,-.80,1.49,.10,.10),(.64,-.98,1.55,.105,.10),(.61,-1.22,1.62,.07,.075)])
for d in(-.14,0,.14): corpo+=par([(.57+d*.5,.12,.12,.075,.07),(.57+d*.9,-.12,.09,.075,.065),(.57+d,-.40+abs(d)*.4,.075,.055,.045)])
nec=[]                                                                                                            # placas ao longo do dorso da cauda
for i in range(15): y=1.95+i*.235; t=(y-1.45)/4.3; h=(1.90-.0389*(y-1.45))+(.34+.37*sin(pi*t))*(1-t)**.45*(.72+.30*sin(pi*min(1,max(0,t*1.12-.10)))); nec.append([(0,y-.07,h-.05,.045,.06),(0,y+.05,h+.045*(1-t*.5),.035,.045)])
vb,fb,_=parte(lambda f:f[1]=="Spino_pele" and osso0[f[0][0]]!="jaw")
o=fundir("spinosaurus",corpo+nec,pele,.021,46000,.008,8,.8,base=(vb,fb))
passo("corpo"); vm,fm,_=parte(lambda f:f[1]=="Spino_pele" and osso0[f[0][0]]=="jaw")
mand=fundir("mandibula",[*par([(.15,-1.58,2.12,.06,.09),(.135,-2.0,2.11,.045,.065),(.12,-2.6,2.105,.04,.05),(.10,-2.98,2.11,.05,.055)]),[(0,-1.55,2.08,.15,.07),(0,-2.1,2.07,.12,.05),(0,-2.9,2.07,.10,.05)]],pele,.014,5200,.004,12,.8,base=(vm,fm))
passo("mandibula")
# --- ossos
B=[("quadril",(0,.85,1.86),(0,.35,1.92),None),("coluna",(0,.35,1.92),(0,-.15,1.98),"quadril"),("peito",(0,-.15,1.98),(0,-.68,2.08),"coluna"),("pescoco1",(0,-.68,2.08),(0,-1.08,2.24),"peito"),("pescoco2",(0,-1.08,2.24),(0,-1.48,2.42),"pescoco1"),("cabeca",(0,-1.48,2.42),(0,-3.12,2.33),"pescoco2"),("mandibula",(0,-1.58,2.18),(0,-3.1,2.13),"cabeca")]
cy=[1.40,2.30,3.20,4.10,5.0,5.75]; cz=lambda q:1.90-.0389*(q-1.45)
B+=[(f"rabo{i+1}",(0,cy[i],cz(cy[i])),(0,cy[i+1],cz(cy[i+1])),"quadril" if i==0 else f"rabo{i}") for i in range(5)]
for s,k in(("E",1),("D",-1)):
    B+=[("coxa"+s,(k*.43,.85,1.86),(k*.57,.15,1.02),"quadril"),("canela"+s,(k*.57,.15,1.02),(k*.57,.66,.34),"coxa"+s),("meta"+s,(k*.57,.66,.34),(k*.57,.10,.12),"canela"+s),("pe"+s,(k*.57,.10,.12),(k*.57,-.45,.05),"meta"+s),
        ("braco"+s,(k*.45,-.56,2.03),(k*.66,-.79,1.49),"peito"),("ante"+s,(k*.66,-.79,1.49),(k*.61,-1.25,1.63),"braco"+s),("mao"+s,(k*.61,-1.25,1.63),(k*.61,-1.55,1.50),"ante"+s)]
def cadeia(v,j,l): f=[np.ones(len(v))]+[sm(v,a-w,a+w) for a,w in zip(j,l)]+[np.zeros(len(v))]; return [f[i]-f[i+1] for i in range(len(j)+1)]
def eixo(P):
    """divide o corpo da ponta da cauda ao focinho"""
    y,z=P[:,1],P[:,2]; W={}
    fr=cadeia(-y+.30*np.clip(z-2.1,0,.5)*sm(-y,.4,1.0),[-.35,.15,.72,1.20,1.62],[.28,.26,.22,.20,.13])
    for n,w in zip(("quadril","coluna","peito","pescoco1","pescoco2","cabeca"),fr): W[n]=w
    tr=cadeia(y,[1.45,2.3,3.2,4.1,5.0],[.42,.42,.42,.42,.4]); q=W["quadril"].copy(); W["quadril"]=q*tr[0]
    for i in range(5): W[f"rabo{i+1}"]=q*tr[i+1]
    return W
P=np.array([v.co for v in o.data.vertices]); x,y,z=P.T; ax=abs(x); n=len(P); W={q[0]:np.zeros(n) for q in B}; W.update(eixo(P))
def dist(k,nome):
    a,c=next((np.array(q[1]),np.array(q[2])) for q in B if q[0]==nome); t=np.clip(((P-a)@(c-a))/((c-a)@(c-a)),0,1); return np.linalg.norm(P-(a+(c-a)*t[:,None]),axis=1),t
for s,k in(("E",1),("D",-1)):
    lado=x*k>0; perna=lado*sm(ax,.20,.40)*(1-sm(z,1.25,1.95))*sm(y,-.75,-.45)*(1-sm(y,1.35,1.6)); perna=np.where(z<1.15,lado*1.*(y>-.9)*(y<1.3)*(ax>.2),perna)
    d={q:1/(dist(k,q+s)[0]+.03)**5 for q in("coxa","canela","meta","pe")}; tot=sum(d.values())
    for q in W: W[q]*=1-perna
    for q in d: W[q+s]+=perna*d[q]/tot
    d1,t1=dist(k,"braco"+s); d2,t2=dist(k,"ante"+s); d3,t3=dist(k,"mao"+s); frente=lado*(y<-.3)*(z<2.2)*(ax>.28)
    b1=(1-sm(d1,.15,.23))*sm(t1,.25,.62)*frente; b2=(1-sm(d2,.14,.21))*frente*(z<1.85); b3=(1-sm(d3,.13,.2))*frente*(z<1.85); f=np.clip(np.maximum.reduce([b1,b2,b3]),0,1)
    for q in W: W[q]*=1-f
    e=[b1/(d1+.03)**5,b2/(d2+.03)**5,b3/(d3+.03)**5]; tt=np.maximum(sum(e),1e-9)
    for q,w in zip(("braco","ante","mao"),e): W[q+s]+=f*w/tt
rig=y<-1.80
for q in W: W[q][rig]=0
W["cabeca"][rig]=1
Mx=np.stack([W[q[0]] for q in B],1); assert Mx.sum(1).min()>.2; Mx/=Mx.sum(1,keepdims=True)
E=np.array([e.vertices[:] for e in o.data.edges]); gr=np.bincount(E.ravel(),minlength=n)[:,None]
for _ in range(10):
    T=np.zeros_like(Mx); np.add.at(T,E[:,0],Mx[E[:,1]]); np.add.at(T,E[:,1],Mx[E[:,0]]); Mx[~rig]=.5*Mx[~rig]+.5*(T/np.maximum(gr,1))[~rig]
def pesar(q,Mx,nm):
    G=[q.vertex_groups.new(name=a) for a in nm]; top=np.argsort(-Mx,1)[:,:4]
    for i in range(len(Mx)):
        w=Mx[i,top[i]]; w=w/w.sum(); [G[c].add([i],float(a),"REPLACE") for c,a in zip(top[i],w) if a>.004]
def pintar(q,c): a=q.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); a.data.foreach_set("color",np.asarray(c,"f4").ravel()); q.data.color_attributes.active_color=a
ru=lambda P,f,d=(0,0,0):np.array([noise.noise(V(p)*f+V(d)) for p in P])
def pintura(q,ceu):
    """R claro/escuro, G lama e limo, B carne; o desenho acompanha as faixas do prototipo"""
    P=np.array([v.co for v in q.data.vertices]); N=np.array([v.normal for v in q.data.vertices]); x,y,z=P.T
    faixa=sm(np.sin(y*7.5+1.6*ru(P,1.3)+.8*np.abs(x)),.1,.8)*sm(z,1.45,2.1); r=.86+.30*ru(P,1.6)+.18*ru(P,4.5)-.34*faixa-.18*sm(N[:,2],-.1,.9)+.30*sm(-N[:,2],.1,.9)*(z>1.2)
    r*=1-.5*sm(-np.linalg.norm(P-np.array((0,-1.74,2.52)),axis=1)*0-((np.abs(x)-.27)**2+(y+1.74)**2+(z-2.55)**2)**.5,-.16,-.06)
    limo=np.clip(1-sm(z+.4*ru(P,1.8,(3,1,2)),.35,1.75),0,1)*.75; bocca=ceu(P,N); pintar(q,np.stack([np.clip(r/1.15,.12,1),limo,np.clip(bocca,0,1),np.ones(len(P))],1))
pesar(o,Mx,[q[0] for q in B])
pintura(o,lambda P,N:np.maximum((P[:,1]<-1.66)*sm(-N[:,2],.5,.85)*(P[:,2]<2.36),sm(-P[:,1],1.7,2.1)*(1-sm(np.abs(P[:,2]-2.22)+.05*ru(P,6),.02,.12))*.6))
mandP=np.array([v.co for v in mand.data.vertices]); mand.vertex_groups.new(name="mandibula").add(range(len(mandP)),1,"REPLACE"); pintura(mand,lambda P,N:sm(N[:,2],.5,.85)*(P[:,2]>2.12)*.9+(1-sm(np.abs(P[:,2]-2.19)+.05*ru(P,6),.02,.09))*.4)
passo("pesos"); ex=[mand]
# carne nos cantos da boca e no papo, que estica quando ela abre
q=fundir("bochecha",[[(-.13,-1.60,2.24,.09,.13),(.13,-1.60,2.24,.09,.13)],[(-.14,-1.62,2.22,.05,.10),(-.155,-1.88,2.20,.022,.045)],[(.14,-1.62,2.22,.05,.10),(.155,-1.88,2.20,.022,.045)]],M["Spino_boca"],.014,2200,.006,12,1); P2=np.array([v.co for v in q.data.vertices]); t=sm(P2[:,2],2.14,2.33); pesar(q,np.stack([t,1-t],1),["cabeca","mandibula"]); pintar(q,np.tile((.8,0,0,1),(len(P2),1))); ex.append(q)
q=fundir("papo",[[(0,-1.18,2.02,.22,.17),(0,-1.45,2.07,.19,.11),(0,-1.72,2.07,.15,.055)]],pele,.015,2200,.004,12,.8); P2=np.array([v.co for v in q.data.vertices]); t=sm(-P2[:,1],1.28,1.62); pesar(q,np.stack([1-t,t],1),["pescoco2","mandibula"]); pintura(q,lambda P,N:P[:,0]*0); ex.append(q)
# dentes, olhos e garras do prototipo
for nm,mt in M.items():
    v,f,us=parte(lambda g:g[1]==nm)
    if nm in("Spino_olho","Spino_pupila"):              # olho menor e mais fundo
        c=np.array((.262,-1.74,2.552)); v=np.where((v[:,1]>-2.2)[:,None],v*np.array((1,1,1))-np.sign(v[:,:1])*np.array((.004,0,0)),v)
    q=malha(nm,v,f,mt); O.object.select_all(action="DESELECT"); ativo(q); O.object.shade_smooth(); tr={"head":"cabeca","jaw":"mandibula","foot1":"peE","foot-1":"peD","forearm1":"maoE","forearm-1":"maoD"}; q.data.uv_layers.new(name="UVMap")
    for i,u in enumerate(us): a=tr[osso0[u]]; (q.vertex_groups.get(a) or q.vertex_groups.new(name=a)).add([i],1,"REPLACE")
    pintar(q,np.tile((.8,0,0,1),(len(v),1))); ex.append(q)
passo("boca")
# --- vela: espinhos osseos sob pele fina, com a borda gasta e rasgos
perfil_y=np.array([-.72+i*.20 for i in range(13)]); perfil_z=np.array([2.54,2.85,3.28,3.72,4.02,4.14,4.10,3.90,3.65,3.38,3.10,2.77,2.40])
NU,NV,NE=169,30,14; ys=np.linspace(-.92,1.92,NU); alt=np.interp(ys,np.r_[-.92,perfil_y,1.92],np.r_[2.40,perfil_z,2.30]); esp=(ys+.92)/2.84*NE; fr_=np.abs(esp-np.round(esp))*2      # 0 no espinho, 1 no meio da pele
rg=np.random.default_rng(5); alt=2.34+(alt-2.34)*(1-.075*fr_**1.5-.02*rg.random(NU)*fr_); furo=np.zeros(NU)
for c,l,a in((3.45,.34,.30),(6.6,.25,.16),(8.45,.42,.38),(11.5,.3,.25)): furo=np.maximum(furo,a*np.clip(1-np.abs(esp-c)/l,0,1)**.7)
alt=2.34+(alt-2.34)*(1-furo); base=2.38+.10*np.sin(np.clip((ys+.9)/2.8,0,1)*pi)-.05; vv=[];cc=[];uu=[]
for s in(1,-1):
    for j in range(NV):
        h=j/(NV-1); nerv=np.exp(-(fr_/.30)**2); g=(.105*(1-h)**2.2+.010)+nerv*.030*(1-.65*h); zz=base+(alt-base)*h; lean=.05*np.sin(ys*2.2)*h**2+.10*h*h*(ys-.4)
        vv.append(np.c_[s*g+.035*np.sin(ys*3.1+1)*h**1.5,ys+lean,zz]); cc.append(np.c_[nerv,np.full(NU,h),np.clip(.5+.5*np.sin(ys*9+h*3),0,1),np.ones(NU)]); uu.append(np.c_[(ys+.92)*.8,zz*.8])
VV=np.concatenate(vv); fs=[]; id_=lambda l,j,i:l*NV*NU+j*NU+i
for l in(0,1):
    for j in range(NV-1):
        for i in range(NU-1): q=(id_(l,j,i),id_(l,j,i+1),id_(l,j+1,i+1),id_(l,j+1,i)); fs.append(q if l==0 else q[::-1])
for i in range(NU-1): fs.append((id_(0,NV-1,i),id_(0,NV-1,i+1),id_(1,NV-1,i+1),id_(1,NV-1,i)))
q=malha("vela",VV,fs,velam); ativo(q); O.object.shade_smooth(); uvl=q.data.uv_layers.new(name="UVMap"); UU=np.concatenate(uu)
for l in q.data.loops: uvl.data[l.index].uv=UU[l.vertex_index]
W=eixo(np.c_[VV[:,0],VV[:,1],np.full(len(VV),2.3)]); nm=list(W); pesar(q,np.stack([W[a] for a in nm],1),nm); pintar(q,np.concatenate(cc)); ex.append(q)
for e in ex+[o]: e.data.uv_layers[0].name="UVMap"
juntar(o,ex); me=o.data
for v in me.vertices: v.co*=ESC
o.name=me.name="spinosaurus"; arm=esqueleto([(a,V(c)*ESC,V(d)*ESC,p) for a,c,d,p in B]); md=o.modifiers.new("Esqueleto","ARMATURE"); md.object=arm; o.parent=arm
passo("montado"); Q_=Pose(arm,["peE","peD"]); r=Q_.rot
def rabo_(t,a,x=0,at=.75): [r(f"rabo{i+1}",x=x,z=a*(.6+.2*i)*sin(2*pi*t-i*at)) for i in range(5)]
def bracos(x,t=0,b=0,m=0): [r("braco"+s,x+b*sin(2*pi*(t+f))) or r("ante"+s,-x*.6+b*.5*sin(2*pi*(t+f)+.6)) or r("mao"+s,m) for s,f in(("E",0),("D",.45))]
def parado(t):
    s=sin(2*pi*t); r("peito",1.0*s); r("pescoco1",-1.5*s,z=5*s); r("pescoco2",z=8*sin(2*pi*t+.5)); r("cabeca",2*s,z=8*sin(2*pi*t+1)); r("mandibula",3+2*s); rabo_(t,6); bracos(5*s,m=4*sin(4*pi*t))
def andar(t):
    q=sin(2*pi*t); r("quadril",z=4*q,y=1.5*q); r("coluna",2,z=-2*q); r("peito",2,z=-3*q); r("pescoco1",4+3*cos(4*pi*t),z=-3*q); r("pescoco2",-2*cos(4*pi*t-.3)); r("cabeca",-6-2.5*cos(4*pi*t-.5),y=2.5*q); r("mandibula",4); pernas(Q_,t,22,44); rabo_(t,9); bracos(4,t,7)
def correr(t):
    q=sin(2*pi*t); r("quadril",z=5*q); r("coluna",3,z=-3*q); r("peito",4,z=-3*q); r("pescoco1",10+3*cos(4*pi*t)); r("pescoco2",4); r("cabeca",-17+2*cos(4*pi*t-.5)); r("mandibula",16+4*sin(4*pi*t)); pernas(Q_,t,36,68); rabo_(t,12,-2); bracos(-14,t,9)
def rugir(t):      # ergue o corpo para fora d'agua e abre os bracos
    a=sin(pi*min(1,t/.24)/2) if t<.24 else 1 if t<.76 else cos(pi*(t-.76)/.48); tr=sin(18*pi*t)*a; r("quadril",-7*a); r("coluna",-4*a); r("peito",-6*a); r("pescoco1",-16*a,z=7*sin(5*pi*t)*a); r("pescoco2",-10*a); r("cabeca",14*a+.8*tr,y=4*sin(7*pi*t)*a); r("mandibula",34*a+1.5*tr); rabo_(t,12,9*a); bracos(-34*a,m=-14*a)
    for s in "ED": r("coxa"+s,7*a)
def golpe(t):      # recolhe, estica o pescoco comprido rente ao chao e fecha
    a=sin(pi*t/.36) if t<.36 else 0; b=0 if t<.25 else sin(pi*(t-.25)/.75)**.8; ab=1 if .12<t<.50 else max(0,t/.12) if t<=.12 else max(0,1-(t-.50)/.05)
    r("coluna",-4*a+12*b); r("peito",-6*a+12*b); r("pescoco1",-22*a+16*b); r("pescoco2",-14*a+4*b); r("cabeca",24*a-20*b,y=8*sin(6*pi*t)*(b if t>.56 else 0)); r("mandibula",3+30*ab); rabo_(t,8,-8*b); bracos(-40*a+14*b,m=-20*a)
    for s,k in(("E",1),("D",-.4)): r("coxa"+s,33*b+5*k*b); r("canela"+s,-9*b)
    return -1.05*ESC*b,0
def nadar(t):      # so a vela e o alto da cabeca fora d'agua; quem empurra e a cauda
    q=sin(2*pi*t); r("quadril",z=3*q); r("coluna",z=-2*q); r("peito",z=-3*q); r("pescoco1",-4,z=-4*q); r("pescoco2",-3,z=-2*q); r("cabeca",6,z=5*q); r("mandibula",1); rabo_(t,17,0,.95); bracos(38,m=30)
    for s in "ED": r("coxa"+s,42); r("canela"+s,20); r("meta"+s,20); r("pe"+s,30)
for nome,f,fn in(("Golpe",34,golpe),("Parado",126,parado),("Andar",52,andar),("Correr",32,correr),("Rugir",96,rugir),("Nadar",60,nadar)): Q_.anim(nome,f,fn)
for nome,f in(("Andar",52),("Correr",32)):
    arm.animation_data.action=bpy.data.actions[nome]; h=[]
    for i in range(1,f+1): bpy.context.scene.frame_set(i); h.append([tuple(arm.pose.bones["pe"+s].head) for s in "ED"])
    h=np.array(h); v=(np.roll(h,-1,0)-h)[:,:,1]*30; ch=h[:,:,2]<h[:,:,2].min()+.10; print(nome,"m/s",np.median(v[ch]).round(2))
for nome,l in(("Golpe",(1,8,14,17,20,24)),("Nadar",(1,16)),("Parado",(1,))):
    arm.animation_data.action=bpy.data.actions[nome]
    for i in l: bpy.context.scene.frame_set(i); h=arm.pose.bones; print(nome,round((i-1)/30,2),"focinho",[round(q,2) for q in h["cabeca"].tail],"olho z",round(h["cabeca"].head.z+.13*ESC,2),"quadril z",round(h["quadril"].head.z,2),"pes",[round(h["pe"+s].head.y,2) for s in "ED"])
arm.animation_data.action=bpy.data.actions["Parado"]; bpy.context.scene.frame_set(1)
for i in list(bpy.data.images): bpy.data.images.remove(i)
salvar("spinosaurus"); ativo(o); arm.select_set(True)
O.export_scene.gltf(filepath=OUT+"spinosaurus.glb",export_format="GLB",use_selection=True,export_image_format="NONE",export_yup=True,export_animation_mode="ACTIONS",export_force_sampling=True,export_vertex_color="ACTIVE")
print("espino ok",len(me.polygons),[round(q,2) for q in o.dimensions],len(B),"ossos")
