"""Leva o prototipo do T. rex (Tools/base/trex_prototipo.glb) para o jogo.
A malha e a pele sao as do prototipo; o esqueleto, os pesos, a sujeira e as animacoes sao feitos aqui.
Uso: python preparar_trex.py"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
from criar_dinos import pernas
ESC=1.25
limpar(); O.import_scene.gltf(filepath=D+"/base/trex_prototipo.glb")
o=next(x for x in bpy.data.objects if x.type=="MESH" and x.vertex_groups); nomes=[g.name for g in o.vertex_groups]
for i in bpy.data.images:
    if i.size[0]>100:
        i.filepath_raw=OUT+"../texturas/"+("trex_n" if "normal" in i.name else "trex_cor")+".png"; i.file_format="PNG"; i.save()
o.parent=None; [o.modifiers.remove(m) for m in list(o.modifiers)]
for x in list(bpy.data.objects):
    if x!=o: bpy.data.objects.remove(x)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
me=o.data; n=len(me.vertices); P=np.array([v.co for v in me.vertices]); x,y,z=P.T; ax=abs(x)
W0={g:np.zeros(n) for g in nomes}
for v in me.vertices:
    for g in v.groups: W0[nomes[g.group]][v.index]=g.weight
matv=np.empty(n,object)
for p in me.polygons:
    for i in p.vertices: matv[i]=me.materials[p.material_index].name
pele=matv=="Pele_oliva"; sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
# --- ossos: nomes iguais aos dos outros dinossauros
B=[("quadril",(0,.9,2.8),(0,.35,2.85),None),("coluna",(0,.35,2.85),(0,-.25,2.92),"quadril"),("peito",(0,-.25,2.92),(0,-.72,3.10),"coluna"),("pescoco1",(0,-.72,3.10),(0,-1.08,3.38),"peito"),("pescoco2",(0,-1.08,3.38),(0,-1.42,3.60),"pescoco1"),("cabeca",(0,-1.42,3.60),(0,-3.1,3.6),"pescoco2"),("mandibula",(0,-1.52,3.24),(0,-3.1,3.17),"cabeca")]
cy=[1.4,2.55,3.7,4.85,6.1]; cz=lambda q:2.85-.175*(q-1.4)
B+=[(f"rabo{i+1}",(0,cy[i],cz(cy[i])),(0,cy[i+1],cz(cy[i+1])),"quadril" if i==0 else f"rabo{i}") for i in range(4)]
for s,k in(("E",1),("D",-1)):
    B+=[("coxa"+s,(k*.67,.9,2.8),(k*.89,-.05,1.65),"quadril"),("canela"+s,(k*.89,-.05,1.65),(k*.88,.72,.65),"coxa"+s),("meta"+s,(k*.88,.72,.65),(k*.88,.12,.15),"canela"+s),("pe"+s,(k*.88,.12,.15),(k*.88,-.55,.06),"meta"+s),
        ("braco"+s,(k*.54,-.59,2.87),(k*.72,-.88,2.51),"peito"),("ante"+s,(k*.72,-.88,2.51),(k*.66,-1.32,2.53),"braco"+s)]
# --- pesos
W={b[0]:np.zeros(n) for b in B}
def cadeia(v,juntas,larg):            # v cresce da base para a ponta
    f=[np.ones(n)]+[sm(v,j-l,j+l) for j,l in zip(juntas,larg)]+[np.zeros(n)]; return [f[i]-f[i+1] for i in range(len(juntas)+1)]
tronco=W0["body"]+np.where(pele,W0["head"],0)
frente=-y+.35*np.clip(z-3.2,0,1)*sm(-y,.4,1.0)       # no pescoco a divisa acompanha a inclinacao
lateral=sm(ax,.45,.72)*sm(3.05-z,0,.35)*sm(y,-.55,-.15)   # musculo da coxa segue o quadril, nao o peito
esp=cadeia(frente,[-.35,.25,.80,1.25,1.62],[.35,.32,.25,.22,.15])
for nome,w in zip(("quadril","coluna","peito","pescoco1","pescoco2","cabeca"),esp): W[nome]+=tronco*w*(1-lateral)
W["quadril"]+=tronco*lateral
for i in range(4): W[f"rabo{i+1}"]+=W0[f"tail{i}"]
j=sm(-W["rabo1"],-1,-.0)              # nada: o quadril recebe o comeco da cauda abaixo
ini=1-sm(y,1.25,1.9); W["quadril"]+=W["rabo1"]*ini; W["rabo1"]*=1-ini
W["mandibula"]+=W0["jaw"]
for s,k in(("E","1"),("D","-1")):
    W["coxa"+s]+=W0["thigh"+k]; W["canela"+s]+=W0["shin"+k]; dedo=1-sm(y,.02,.28); dedo*=1-sm(z,.28,.45); W["pe"+s]+=W0["foot"+k]*dedo; W["meta"+s]+=W0["foot"+k]*(1-dedo)
def dist(a,b):
    a,b=np.array(a),np.array(b); t=np.clip(((P-a)@(b-a))/((b-a)@(b-a)),0,1); return np.linalg.norm(P-(a+(b-a)*t[:,None]),axis=1),t
for s,k in(("E",1),("D",-1)):
    d1,t1=dist((k*.54,-.59,2.87),(k*.72,-.88,2.51)); d2,t2=dist((k*.72,-.88,2.51),(k*.66,-1.45,2.50)); lado=x*k>.3
    b=(1-sm(d1,.13,.20))*sm(t1,.25,.65)*lado; a=np.maximum((1-sm(d2,.10,.17)),(matv!="Pele_oliva")*(y<-1.0)*(z<2.75))*lado; a=np.where((matv=="Garras")&(z>3),0,a)
    a*=np.where(d2<=d1,1,sm(t2,.02,.2)); f=np.clip(a+b,0,1); 
    for q in W: W[q]*=1-f
    tot=np.maximum(a+b,1e-6); W["ante"+s]+=f*a/tot; W["braco"+s]+=f*b/tot
rig=~pele&(W0["head"]>.5)
for q in W: W[q][rig]=0
W["cabeca"][rig]=1
cran=pele&(W0["head"]>.95)&(y<-1.72)
for q in W: W[q][cran]=0
W["cabeca"][cran]=1
M=np.stack([W[b[0]] for b in B],1); assert M.sum(1).min()>.2,M.sum(1).min(); M/=M.sum(1,keepdims=True)
# suaviza sobre a superficie, com os vertices repetidos nas emendas de textura soldados
_,inv=np.unique(np.round(P,4),axis=0,return_inverse=True); inv=inv.ravel(); m=inv.max()+1; cont=np.bincount(inv,minlength=m)
E=np.array([e.vertices[:] for e in me.edges]); E=np.unique(np.sort(inv[E],1),axis=0); E=E[E[:,0]!=E[:,1]]; grau=np.bincount(E.ravel(),minlength=m)
Mu=np.stack([np.bincount(inv,M[:,c],m)/cont for c in range(M.shape[1])],1); livre=np.bincount(inv,pele&~cran&(W0["jaw"]<.5),m)>0
for _ in range(10):
    S=np.zeros_like(Mu); np.add.at(S,E[:,0],Mu[E[:,1]]); np.add.at(S,E[:,1],Mu[E[:,0]]); S/=np.maximum(grau,1)[:,None]; Mu[livre]=.5*Mu[livre]+.5*S[livre]
M=Mu[inv]; o.vertex_groups.clear(); G=[o.vertex_groups.new(name=b[0]) for b in B]
top=np.argsort(-M,1)[:,:4]
for i in range(n):
    w=M[i,top[i]]; w=w/w.sum()
    for c,q in zip(top[i],w):
        if q>.004: G[c].add([i],float(q),"REPLACE")
# --- pintura por vertice: R sombra e manchas, G lama, B sangue seco
R=np.array([noise.noise(V(p)*1.3)+.5*noise.noise(V(p)*3.1)+.25*noise.noise(V(p)*7.3) for p in P]); R2=np.array([noise.noise(V(p)*5.0+V((9,2,4))) for p in P])
N=np.array([v.normal for v in me.vertices]); sombra=np.clip(.80+.34*R-.24*sm(N[:,2],-.2,.9)+.20*sm(-N[:,2],.2,.9),.25,1.15)
sombra*=1-.45*sm(-((ax-.587)**2+(y+2.0)**2+(z-3.99)**2)**.5,-.26,-.10)*(y<-1.7)            # olheira funda
lama=np.clip(1-sm(z+.45*R,.45,2.35),0,1)*.95; ceu=cran*sm(-N[:,2],.55,.85)*(z<3.45)*(ax<.40); boca=np.clip(sm(-y,1.7,2.2)*(1-sm(abs(z-3.27)+.10*R2,.05,.26)),0,1)
cor=np.stack([np.clip(sombra/1.15,0,1),lama,np.maximum(ceu,boca*np.clip(.55+.9*R2,0,1)),np.ones(n)],1); at=me.color_attributes.new("Col","FLOAT_COLOR","POINT"); at.data.foreach_set("color",cor.astype("f4").ravel()); me.color_attributes.active_color=at
troca={"Pele_oliva":"dino_trex","Pele_maos":"dino_trex_mao","Garras":"garra","Dentes_marfim":"osso","Olho_ambar":"olho_dino","Pupila":"pupila","Boca":"gengiva"}
for i in range(len(me.materials)): me.materials[i]=mat(troca[me.materials[i].name],(.3,.25,.2))
# --- pecas novas: braco inteirico ate a mao (no prototipo a mao ficava solta), bochecha e garganta de carne
def pontos(q): return np.array([v.co for v in q.data.vertices])
def peca(q,pesos,tom):
    k=len(q.data.vertices)
    for a,w in pesos.items():
        g=q.vertex_groups.new(name=a); [g.add([i],float(w[i]),"REPLACE") for i in range(k) if w[i]>.004]
    c=q.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); c.data.foreach_set("color",np.tile(np.array(tom,"f4"),k)); q.data.uv_layers[0].name=me.uv_layers[0].name; return q
novas=[]
# o maior trecho continuo de pele na textura veste as pecas novas, com escamas do mesmo tamanho
uv=np.zeros((n,2))
for l in me.loops: uv[l.vertex_index]=me.uv_layers[0].data[l.index].uv
from scipy.ndimage import distance_transform_edt as edt
T=np.array([p.vertices[:3] for p in me.polygons if me.materials[p.material_index].name=="dino_trex"]); K=512; cob=np.zeros((K,K),bool)
for a in np.linspace(0,1,9):
    for b in np.linspace(0,1-a,9):
        q=uv[T[:,0]]*(1-a-b)+uv[T[:,1]]*a+uv[T[:,2]]*b; cob[np.clip((q[:,1]*K).astype(int),0,K-1),np.clip((q[:,0]*K).astype(int),0,K-1)]=True
alto=np.zeros((K,K),bool); ilha=np.arange(n)            # so vale dentro de uma ilha: apaga a vizinhanca das bordas
from collections import Counter
ar=Counter(tuple(sorted(e)) for t in T for e in((t[0],t[1]),(t[1],t[2]),(t[2],t[0])))
for (a,b),k in ar.items():
    if k==1:
        for f in np.linspace(0,1,6): c=uv[a]*(1-f)+uv[b]*f; cob[min(K-1,int(c[1]*K)),min(K-1,int(c[0]*K))]=False
dt=edt(cob); cy_,cx_=np.unravel_index(dt.argmax(),dt.shape); meio=np.array([cx_+.5,cy_+.5])/K; raio=dt.max()/K*.66
e1=np.linalg.norm(uv[T[:,0]]-uv[T[:,1]],axis=1); e3=np.linalg.norm(P[T[:,0]]-P[T[:,1]],axis=1); dens=np.median(e1/np.maximum(e3,1e-6)); print("retalho",meio.round(3),"raio",round(raio,3),"densidade",round(float(dens),3),"metros",round(raio/dens,2)); assert raio/dens>.12
def vestir_pele(q,eixo):
    q2=pontos(q); a=(q2-q2.mean(0))@np.array(eixo)/np.linalg.norm(eixo); nn=np.array([v.normal for v in q.data.vertices]); lado=np.where(abs(nn[:,0])>abs(nn[:,2]),q2[:,2]-q2[:,2].mean(),q2[:,0]-q2[:,0].mean())
    dobra=lambda v:(lambda h:np.where(h<2,h-1,3-h))(np.mod(v*dens/raio+1,4)); u=meio+np.c_[dobra(a),dobra(lado)]*raio      # vai e volta dentro do trecho
    for l in q.data.loops: q.data.uv_layers[0].data[l.index].uv=u[l.vertex_index]
    q.data.materials[0]=me.materials[[m.name for m in me.materials].index("dino_trex")]
for s,k in(("E",1),("D",-1)):
    c=[(k*.47,-.52,2.93,.17,.19),(k*.60,-.70,2.74,.135,.15),(k*.725,-.88,2.51,.098,.105),(k*.70,-1.05,2.53,.082,.085),(k*.66,-1.24,2.555,.066,.066),(k*.66,-1.32,2.53,.066,.052)]
    q=fundir("braco"+s,[c],me.materials[[m.name for m in me.materials].index("dino_trex_mao")],.018,2600,.004,14,1.2); P2=pontos(q)
    t=sm((P2-np.array((k*.50,-.56,2.90)))@np.array((k*.40,-.55,-.73)),.0,.30); f=sm(-P2[:,1],.80,.97); vestir_pele(q,(k*.16,-.8,-.38)); novas.append(peca(q,{"peito":1-t,"braco"+s:t*(1-f),"ante"+s:t*f},(.62,.05,0,1)))
carne=me.materials[[m.name for m in me.materials].index("gengiva")]
q=fundir("bochecha",[[(-.20,-1.60,3.25,.11,.13),(.20,-1.60,3.25,.11,.13)],[(-.22,-1.62,3.25,.10,.13),(-.33,-1.86,3.26,.04,.07)],[(.22,-1.62,3.25,.10,.13),(.33,-1.86,3.26,.04,.07)]],carne,.022,2600,.01,9,1); P2=pontos(q); t=sm(P2[:,2],3.14,3.40); novas.append(peca(q,{"cabeca":t,"mandibula":1-t},(.8,0,0,1)))
q=fundir("garganta",[[(0,-1.20,3.14,.32,.24),(0,-1.50,3.10,.31,.14),(0,-1.78,3.02,.32,.08)]],me.materials[[m.name for m in me.materials].index("dino_trex_mao")],.024,2600,.004,9,1.2); P2=pontos(q); t=sm(-P2[:,1],1.28,1.68); vestir_pele(q,(0,-1,0)); novas.append(peca(q,{"pescoco2":1-t,"mandibula":t},(.72,0,0,1)))
juntar(o,novas); me=o.data
from esculpir_trex import esculpir
esculpir(o); me=o.data
for v in me.vertices: v.co*=ESC
o.name=me.name="trex"; arm=esqueleto([(a,V(b)*ESC,V(c)*ESC,p) for a,b,c,p in B]); md=o.modifiers.new("Esqueleto","ARMATURE"); md.object=arm; o.parent=arm
Q_=Pose(arm,["peE","peD"]); r=Q_.rot
def rabo_(t,a,x=0): [r(f"rabo{i+1}",x=x,z=a*sin(2*pi*t-i*.8)) for i in range(4)]
def bracos(x,t=0,b=0): [r("braco"+s,x+b*sin(2*pi*(t+f))) or r("ante"+s,-x*.6) for s,f in(("E",0),("D",.4))]
def parado(t):
    s=sin(2*pi*t); r("coluna",.6*s); r("peito",1.0*s); r("pescoco1",-1.5*s,z=6*s); r("pescoco2",z=7*sin(2*pi*t+.5)); r("cabeca",2*s,z=7*sin(2*pi*t+1)); r("mandibula",3+2*s); rabo_(t,5); bracos(4*s)
def andar(t):
    q=sin(2*pi*t); r("quadril",z=4*q,y=1.5*q); r("coluna",1,z=-2*q); r("peito",2,z=-3*q); r("pescoco1",3*cos(4*pi*t)); r("pescoco2",-1.5*cos(4*pi*t-.3)); r("cabeca",-2.5*cos(4*pi*t-.5),y=2.5*q); r("mandibula",4); pernas(Q_,t,23,46); rabo_(t,7); bracos(3,t,5)
def correr(t):
    q=sin(2*pi*t); r("quadril",z=5*q); r("coluna",3,z=-3*q); r("peito",3,z=-3*q); r("pescoco1",7+3*cos(4*pi*t)); r("pescoco2",3); r("cabeca",-13+2*cos(4*pi*t-.5)); r("mandibula",15+4*sin(4*pi*t)); pernas(Q_,t,37,70); rabo_(t,7,-3); bracos(-12,t,8)
def rugir(t):
    a=sin(pi*min(1,t/.22)/2) if t<.22 else 1 if t<.75 else cos(pi*(t-.75)/.5); tr=sin(20*pi*t)*a; r("coluna",5*a); r("peito",4*a); r("pescoco1",-13*a,z=6*sin(6*pi*t)*a); r("pescoco2",-9*a); r("cabeca",-7*a+.8*tr,y=3*sin(8*pi*t)*a); r("mandibula",40*a+1.5*tr); rabo_(t,10,-7*a); bracos(-22*a)
def golpe(t):      # recolhe o pescoco, abre a boca, desce o corpo inteiro e fecha na frente; os pes ficam plantados
    a=sin(pi*t/.36) if t<.36 else 0; b=0 if t<.25 else sin(pi*(t-.25)/.75)**.8; ab=1 if .12<t<.50 else max(0,t/.12) if t<=.12 else max(0,1-(t-.50)/.05)
    r("coluna",-4*a+17*b); r("peito",-5*a+14*b); r("pescoco1",-16*a+15*b); r("pescoco2",-9*a+7*b); r("cabeca",14*a-13*b,y=7*sin(6*pi*t)*(b if t>.56 else 0)); r("mandibula",3+38*ab); rabo_(t,6,-11*b); bracos(-20*b)
    for s,k in(("E",1),("D",-.4)): r("coxa"+s,33*b+5*k*b); r("canela"+s,-9*b); r("meta"+s,0); r("pe"+s,0)
    return -1.85*ESC*b,0
for nome,f,fn in(("Golpe",34,golpe),("Parado",120,parado),("Andar",54,andar),("Correr",30,correr),("Rugir",100,rugir)): Q_.anim(nome,f,fn)
# velocidade natural: quanto o pe apoiado recua por segundo
for nome,f in(("Andar",54),("Correr",30)):
    arm.animation_data.action=bpy.data.actions[nome]; h=[]
    for i in range(1,f+1): bpy.context.scene.frame_set(i); h.append([tuple(arm.pose.bones["pe"+s].head) for s in "ED"])
    h=np.array(h); v=(np.roll(h,-1,0)-h)[:,:,1]*30; ch=h[:,:,2]<h[:,:,2].min()+.10; print(nome,"m/s",np.median(v[ch]).round(2),"min/max",v[ch].min().round(2),v[ch].max().round(2))
arm.animation_data.action=bpy.data.actions["Golpe"]
for i in(1,8,14,17,20,24): bpy.context.scene.frame_set(i); h=arm.pose.bones; print("golpe",round((i-1)/30,2),"focinho",[round(q,2) for q in h["cabeca"].tail],"pes",[round(h["pe"+s].head.y,2) for s in "ED"])
arm.animation_data.action=bpy.data.actions["Parado"]; bpy.context.scene.frame_set(1)
for i in list(bpy.data.images): bpy.data.images.remove(i)
salvar("trex"); ativo(o); arm.select_set(True)
O.export_scene.gltf(filepath=OUT+"trex.glb",export_format="GLB",use_selection=True,export_image_format="NONE",export_yup=True,export_animation_mode="ACTIONS",export_force_sampling=True,export_vertex_color="ACTIVE")
print("trex ok",len(me.polygons),[round(q,2) for q in o.dimensions])
