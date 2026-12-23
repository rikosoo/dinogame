"""Triceratops do jogo, esculpido sobre o prototipo (Tools/base/triceratops_prototipo.glb): mesmas proporcoes,
com musculos continuos, cranio e escudo refeitos, esqueleto e animacoes. Uso: python preparar_triceratops.py"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
ESC=1.22
sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
limpar(); O.import_scene.gltf(filepath=D+"/base/triceratops_prototipo.glb")
o0=next(x for x in bpy.data.objects if x.type=="MESH" and x.vertex_groups); nomes=[g.name for g in o0.vertex_groups]
b=bmesh.new(); b.from_mesh(o0.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-4); b.verts.ensure_lookup_table(); dl=b.verts.layers.deform.active
P0=np.array([v.co[:] for v in b.verts]); osso0=[nomes[max(v[dl].items(),key=lambda q:q[1])[0]] for v in b.verts]; mats0=[x.name for x in o0.data.materials]
F0=[([v.index for v in f.verts],mats0[f.material_index]) for f in b.faces]; b.free()
for x in list(bpy.data.objects): bpy.data.objects.remove(x)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
f=sm(-P0[:,1],1.55,2.4)*(np.array([q in("head","jaw") for q in osso0])); P0[:,0]*=1-.34*f                 # focinho mais estreito
def parte(cond):
    fs=[f for f in F0 if cond(f)]; us=sorted({i for f,_ in fs for i in f}); ix={v:i for i,v in enumerate(us)}; return P0[us],[[ix[i] for i in f] for f,_ in fs]
pele=mat("dino_trice",(.14,.16,.10)); osso=mat("osso",(.6,.55,.4)); bico=mat("bico",(.16,.12,.08)); garra=mat("garra",(.07,.06,.05))
par=lambda *c:[q for k in c for q in(k,espelhar(k))]
corpo=[[(0,1.55,1.52,.36,.42),(0,.95,1.70,.60,.60),(0,.15,1.74,.76,.68),(0,-.62,1.70,.68,.66),(0,-1.12,1.47,.48,.50),(0,-1.50,1.40,.38,.40)],
 [(0,1.05,1.22,.55,.42),(0,.2,1.08,.76,.46),(0,-.6,1.16,.58,.44)],
 [(0,1.4,1.5,.34,.40),(0,2.1,1.32,.23,.27),(0,2.9,1.08,.13,.15),(0,3.78,.84,.035,.04)],
 [(0,-1.52,1.44,.33,.35),(0,-1.88,1.38,.33,.35),(0,-2.28,1.23,.225,.28),(0,-2.60,1.11,.155,.20)],[(0,-2.35,1.42,.09,.10),(0,-2.62,1.30,.09,.11)]]
corpo+=par([(.42,1.05,1.58,.30,.52),(.62,.98,1.22,.255,.42),(.74,1.14,.88,.19,.24)],[(.74,1.18,.85,.18,.20),(.74,1.06,.55,.135,.17),(.73,.96,.28,.14,.15)],[(.73,.93,.22,.165,.15),(.73,.72,.12,.21,.12)],
 [(.48,-.70,1.62,.28,.46),(.66,-.80,1.28,.22,.34),(.79,-.94,.86,.175,.20)],[(.79,-.96,.82,.175,.18),(.785,-1.03,.50,.135,.15),(.78,-1.05,.24,.145,.13)],[(.78,-1.07,.20,.17,.13),(.78,-1.20,.10,.20,.10)],
 [(.27,-1.60,1.16,.13,.22),(.24,-2.0,1.08,.10,.17)],[(.33,-1.62,1.06,.09,.10),(.47,-1.50,.90,.035,.04)],                 # bochecha e a ponta dela
 [(.24,-1.72,1.62,.12,.12),(.27,-1.94,1.60,.13,.13)],[(.13,-2.30,1.34,.07,.08),(.12,-2.52,1.22,.07,.08)],
 [(.30,-1.15,1.75,.20,.24),(.34,-1.45,1.72,.16,.20)])
for d in(-.13,0,.13): corpo+=par([(.73+d,.62,.11,.075,.085),(.73+d*1.1,.45-abs(d)*-.3,.085,.07,.07)])
for d in(-.15,-.05,.05,.15): corpo+=par([(.78+d,-1.27,.10,.06,.08),(.78+d*1.1,-1.40+abs(d)*.5,.08,.055,.065)])
rg=np.random.default_rng(3)
for i in range(16): y=1.7-i*.17; corpo.append([(rg.uniform(-.03,.03),y,1.74+.62*sin(pi*np.clip((1.9-y)/3.1,0,1))**.6,.05,.06),(0,y-.05,1.70+.62*sin(pi*np.clip((1.9-y)/3.1,0,1))**.6,.07,.07)])
# escudo: sela que nasce da nuca, se abre para os lados e volta a borda para a frente
NA,NR=64,18; VV=[]; FF=[]
for lado in(0,1):
    for j in range(NR):
        r=j/(NR-1)
        for i in range(NA):
            a=radians(-24+228*i/(NA-1)); on=.035*r**6*cos(19*a); R=.20+(.86+on)*r; topo=.98+.08*sin(a)
            x_=cos(a)*R; z_=1.56+sin(a)*R*topo*.86; y_=-1.62+.62*r**1.25*(.55+.45*max(0,sin(a)))-.30*(abs(x_)**2)*.55*r; gr=.11-.055*r+.045*r**8+.022*abs(cos(2.5*a))*r*(1-r)*4
            VV.append((x_,y_+(gr if lado else -gr)*.55,z_))
id_=lambda l,j,i:l*NR*NA+j*NA+i
for j in range(NR-1):
    for i in range(NA-1): FF+=[[id_(0,j,i),id_(0,j,i+1),id_(0,j+1,i+1),id_(0,j+1,i)],[id_(1,j,i),id_(1,j+1,i),id_(1,j+1,i+1),id_(1,j,i+1)]]
for i in range(NA-1): FF+=[[id_(0,NR-1,i),id_(0,NR-1,i+1),id_(1,NR-1,i+1),id_(1,NR-1,i)],[id_(0,0,i+1),id_(0,0,i),id_(1,0,i),id_(1,0,i+1)]]
for i in(0,NA-1): 
    for j in range(NR-1): q=[id_(0,j,i),id_(0,j+1,i),id_(1,j+1,i),id_(1,j,i)]; FF.append(q if i==0 else q[::-1])
for i in range(1,20):                              # ossinhos da borda
    a=radians(-24+228*i/20); R=1.075; x_=cos(a)*R; y_=-1.62+.62*(.55+.45*max(0,sin(a)))-.165*x_*x_; z_=1.56+sin(a)*R*(.98+.08*sin(a))*.86; corpo.append([(x_*.95,y_,1.56+(z_-1.56)*.95,.07,.075),(x_*1.04,y_-.01,1.56+(z_-1.56)*1.04,.035,.04)])
# o resto do corpo vem do prototipo, sem o disco antigo
vb,fb=parte(lambda f:f[1]=="Trice_pele" and osso0[f[0][0]]!="jaw"); n0=len(vb)
o=fundir("triceratops",corpo,pele,.020,52000,.010,5,.9,base=(np.concatenate([vb,np.array(VV)]),fb+[[i+n0 for i in f] for f in FF]))
vm,fm=parte(lambda f:f[1]=="Trice_pele" and osso0[f[0][0]]=="jaw")
mand=fundir("mandibula",par([(.24,-1.62,1.0,.07,.13),(.19,-2.0,.90,.07,.10),(.09,-2.55,.84,.06,.06)])+[[(0,-1.7,.88,.22,.09),(0,-2.55,.83,.10,.06)]],pele,.018,4200,.005,9,.9,base=(vm*np.array((.80,1,1)),fm))
ex=[mand]; peca=lambda nm,c,m,v,f,g,r=0:(lambda q:(q.vertex_groups.new(name=g).add(range(len(q.data.vertices)),1,"REPLACE"),ex.append(q),q)[2])(fundir(nm,[c],m,v,f,r,14,.6))
for k in(1,-1): peca("chifre",[(k*.27,-1.88,1.58,.135,.135),(k*.33,-2.04,1.80,.112,.112),(k*.42,-2.26,2.03,.085,.085),(k*.50,-2.55,2.20,.055,.055),(k*.55,-2.86,2.30,.014,.014)],osso,.014,1500,"cabeca",.006)
peca("chifre_nariz",[(0,-2.50,1.34,.115,.12),(0,-2.60,1.54,.075,.08),(0,-2.70,1.72,.016,.018)],osso,.014,800,"cabeca",.005)
peca("bico",[(0,-2.50,1.10,.165,.18),(0,-2.76,1.04,.115,.145),(0,-2.90,.93,.06,.085),(0,-2.93,.84,.022,.03)],bico,.014,1600,"cabeca",.003)
peca("bico2",[(0,-2.35,.84,.13,.06),(0,-2.68,.83,.09,.055),(0,-2.82,.88,.035,.03)],bico,.014,900,"mandibula",.003)
mand.vertex_groups.new(name="mandibula").add(range(len(mand.data.vertices)),1,"REPLACE")
B=[("quadril",(0,1.35,1.62),(0,.35,1.70),None),("peito",(0,.35,1.70),(0,-.85,1.62),"quadril"),("pescoco",(0,-.85,1.62),(0,-1.45,1.45),"peito"),("cabeca",(0,-1.45,1.45),(0,-2.75,1.12),"pescoco"),("mandibula",(0,-1.62,1.02),(0,-2.75,.84),"cabeca"),
 ("rabo1",(0,1.35,1.62),(0,2.1,1.32),"quadril"),("rabo2",(0,2.1,1.32),(0,2.95,1.06),"rabo1"),("rabo3",(0,2.95,1.06),(0,3.8,.82),"rabo2")]
for s,k in(("E",1),("D",-1)): B+=[("tcima"+s,(k*.58,1.05,1.50),(k*.76,1.20,.86),"quadril"),("tmeio"+s,(k*.76,1.20,.86),(k*.73,.96,.28),"tcima"+s),("tbaixo"+s,(k*.73,.96,.28),(k*.73,.48,.09),"tmeio"+s),("fcima"+s,(k*.62,-.72,1.48),(k*.80,-.97,.82),"peito"),("fmeio"+s,(k*.80,-.97,.82),(k*.78,-1.05,.25),"fcima"+s),("fbaixo"+s,(k*.78,-1.05,.25),(k*.78,-1.42,.08),"fmeio"+s)]
sem=[q for q in B if q[0]!="mandibula"]; arm=esqueleto(sem); vestir(o,arm)
# cranio e escudo sao osso: nada ali dobra
P=np.array([v.co for v in o.data.vertices]); x,y,z=P.T; esc=np.clip(sm(-y+.25*np.clip(z-1.9,0,1)+.35*np.clip(abs(x)-.62,0,1)*(z>1.05),1.18,1.46)+sm(z,2.42,2.5)*(y<-.7),0,1)
esc[(z<1.05)&(y>-1.42)]=0; esc[z<.62]=0
from mathutils.kdtree import KDTree
kd=KDTree(len(VV)); [kd.insert(V(q),i) for i,q in enumerate(VV)]; kd.balance(); dd=np.array([kd.find(V(q))[2] for q in P]); raio=np.hypot(x,(z-1.56)/.9)
folha=(1-sm(dd,.07,.13))*sm(raio,.50,.62)*(y<-.78); esc=np.maximum(esc,folha); fora=(esc<.02)&(y>-1.42)      # a folha do escudo inteira
Gc=o.vertex_groups["cabeca"]
for i in np.nonzero((z<.62)|(y>-.5))[0]: [o.vertex_groups[n].remove([int(i)]) for n in("cabeca","pescoco")]      # dedos nao sao da cabeca
for i in np.nonzero(esc>.001)[0]:
    for g in list(o.data.vertices[i].groups): g.weight*=1-esc[i]
    a=next((g.weight for g in o.data.vertices[i].groups if g.group==Gc.index),0); Gc.add([int(i)],float(a+esc[i]),"REPLACE")
O.object.mode_set(mode="OBJECT"); bpy.data.objects.remove(arm); arm=None; o.modifiers.clear(); o.parent=None
ru=lambda P,f,d=(0,0,0):np.array([noise.noise(V(p)*f+V(d)) for p in P])
def pintar(q,c): a=q.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); a.data.foreach_set("color",np.asarray(c,"f4").ravel()); q.data.color_attributes.active_color=a
def pintura(q,cor):
    """R claro/escuro, G lama, B ferrugem do escudo"""
    P=np.array([v.co for v in q.data.vertices]); N=np.array([v.normal for v in q.data.vertices]); x,y,z=P.T
    r=.90+.34*ru(P,1.5)+.20*ru(P,5)-.22*sm(N[:,2],0,.9)*(y>-1.2)+.22*sm(-N[:,2],.1,.9)*(z>.8)-.20*sm(np.sin(y*5+1.8*ru(P,1.2)),.2,.9)*sm(z,1.5,2.0)*(y>-1.0)
    r*=1-.60*sm(-((np.abs(x)-.30)**2+(y+1.98)**2+(z-1.44)**2)**.5,-.15,-.05); lama=np.clip(1-sm(z+.4*ru(P,1.8,(3,1,2)),.25,1.25),0,1)*.8
    pintar(q,np.stack([np.clip(r/1.15,.12,1),lama,np.clip(cor(P,N),0,1),np.ones(len(P))],1))
def ferrugem(P,N):
    x,y,z=P.T; R=np.hypot(x,(z-1.56)/.9); a=np.arctan2((z-1.56),x); frente=sm(-N[:,1],.0,.5)*(folha if len(P)==len(folha) else 0)
    olho=sm(-(np.hypot(np.abs(x)-.47,(z-1.98))),-.24,-.10); return frente*sm(R,.42,.62)*(.20+.20*sm(np.sin(9*a+3*ru(P,2)),-.2,.8)+.42*olho+.10*ru(P,4))
pintura(o,ferrugem); pintura(mand,lambda P,N:P[:,0]*0)
from mathutils.bvhtree import BVHTree
bv=BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get())
for k in(1,-1):
    h=bv.ray_cast(V((k*2,-2.02,1.43)),V((-k,0,0)))[0]
    for nm,m,rr,fx in(("olho",mat("olho_trice",(.2,.1,.03)),.040,-.022),("pupila",mat("pupila",(.01,.01,.01)),.027,-.004)):
        O.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=rr,location=(h.x+k*fx,h.y-.004,h.z)); q=bpy.context.object; q.name=nm; q.scale=(.75,1,1); O.object.transform_apply(location=True,rotation=True,scale=True); q.data.materials.append(m); O.object.shade_smooth(); q.vertex_groups.new(name="cabeca").add(range(len(q.data.vertices)),1,"REPLACE"); ex.append(q)
for k,s in((1,"E"),(-1,"D")):
    for d in(-.14,0,.14): ex.append(cone((k*(.73+d*1.12),.42+abs(d)*.3,.09),(0,-1,-.18),.13,.062,"tbaixo"+s,garra))
    for d in(-.12,0,.12): ex.append(cone((k*(.78+d*1.15),-1.43+abs(d)*.5,.08),(0,-1,-.18),.10,.050,"fbaixo"+s,garra))
for e in ex:
    if not e.data.color_attributes: pintar(e,np.tile((.8,0,0,1),(len(e.data.vertices),1)))
    if not e.data.uv_layers: e.data.uv_layers.new(name="UVMap")
for e in ex+[o]: e.data.uv_layers[0].name="UVMap"
juntar(o,ex); me=o.data
for v in me.vertices: v.co*=ESC
o.name=me.name="triceratops"; arm=esqueleto([(a,V(c)*ESC,V(d)*ESC,p) for a,c,d,p in B]); md=o.modifiers.new("Esqueleto","ARMATURE"); md.object=arm; o.parent=arm
P_=Pose(arm,["tbaixoE","tbaixoD","fbaixoE","fbaixoD"]); r=P_.rot
def rabo(t,a,x=0): [r(f"rabo{i+1}",x=x,z=a*(.6+.3*i)*sin(2*pi*t-i*.8)) for i in range(3)]
def patas(t,amp,ergue,fases):
    for pre,s,f in fases:
        p=2*pi*(t+f); w=max(0,cos(p)); c=amp*sin(p); r(pre+"cima"+s,-c-ergue*.42*w); r(pre+"meio"+s,(ergue if pre=="t" else ergue*.95)*w); r(pre+"baixo"+s,c-ergue*.5*w)
AND=(("t","E",0),("f","E",.25),("t","D",.5),("f","D",.75)); TROTE=(("t","E",0),("f","D",.06),("t","D",.5),("f","E",.56))
def parado(t): s=sin(2*pi*t); r("peito",.7*s); r("pescoco",1.5*s,z=4*sin(2*pi*t+.4)); r("cabeca",2.5*sin(2*pi*t+.8),z=5*sin(2*pi*t+.9),y=2*s); r("mandibula",3*max(0,sin(6*pi*t))); rabo(t,8)
def andar(t): q=sin(2*pi*t); r("quadril",y=1.6*q,z=1.5*q); r("peito",z=-2*q,y=-1.2*q); r("pescoco",3+2*cos(4*pi*t)); r("cabeca",2-2*cos(4*pi*t-.5),z=2.5*q,y=2*q); rabo(t,9); patas(t,17,30,AND)
def correr(t): q=sin(2*pi*t); r("quadril",2*cos(4*pi*t),y=1.5*q); r("peito",-1.5*cos(4*pi*t)); r("pescoco",7); r("cabeca",13+3*cos(4*pi*t)); rabo(t,7,-10); patas(t,36,64,TROTE); return 0,.05*ESC*max(0,cos(4*pi*t+.6))
def baixar(t):     # pasta: baixa o bico ate o capim e mastiga
    k=sm(t,0,.2)*(1-sm(t,.8,1)); s_=sin(12*pi*t)*k; r("peito",4*k); r("pescoco",23*k); r("cabeca",17*k+2*s_,z=7*sin(6*pi*t)*k); r("mandibula",7*k*max(0,sin(20*pi*t))); rabo(t*2,7)
    for s in "ED": r("fcima"+s,-6*k); r("fmeio"+s,9*k); r("fbaixo"+s,-7*k)
def alerta(t):     # balanca os chifres e raspa a pata no chao
    k=sm(t,0,.12)*(1-sm(t,.86,1)); r("pescoco",10*k,z=15*sin(6*pi*t)*k); r("cabeca",12*k,z=17*sin(6*pi*t-.5)*k,y=13*sin(6*pi*t+.4)*k); r("mandibula",9*k); rabo(t*2,11)
    w=max(0,sin(6*pi*t))*k*(.3<t<.9); r("fcimaE",-30*w); r("fmeioE",48*w); r("fbaixoE",-18*w)
def golpe(t):      # abaixa e joga os chifres para cima
    a=sin(pi*min(1,t/.42)) if t<.42 else 0; b=0 if t<.28 else max(0,sin(pi*(t-.28)/.72))**.8; r("peito",6*a-4*b); r("pescoco",20*a-13*b); r("cabeca",22*a-19*b,z=8*b); rabo(t,6); [r("tcima"+s,14*b) or r("fcima"+s,12*b) for s in "ED"]; return -.55*ESC*b,0
for nome,f,fn,ps in(("Golpe",32,golpe,1),("Alerta",78,alerta,1),("Baixar",210,baixar,2),("Parado",150,parado,2),("Andar",48,andar,1),("Correr",22,correr,1)): P_.anim(nome,f,fn,ps)
for nome,f in(("Andar",48),("Correr",22)):
    arm.animation_data.action=bpy.data.actions[nome]; h=[]
    for i in range(1,f+1): bpy.context.scene.frame_set(i); h.append([tuple(arm.pose.bones["tbaixo"+s].head) for s in "ED"])
    h=np.array(h); v=(np.roll(h,-1,0)-h)[:,:,1]*30; ch=h[:,:,2]<h[:,:,2].min()+.08; print(nome,"m/s",np.median(v[ch]).round(2))
for nome,l in(("Baixar",(100,)),("Golpe",(8,20)),("Parado",(1,))):
    arm.animation_data.action=bpy.data.actions[nome]
    for i in l: bpy.context.scene.frame_set(i); print(nome,i,"bico",[round(q,2) for q in arm.pose.bones["cabeca"].tail])
arm.animation_data.action=bpy.data.actions["Parado"]; bpy.context.scene.frame_set(1)
for i in list(bpy.data.images): bpy.data.images.remove(i)
salvar("triceratops"); exportar("triceratops",[o,arm],True,export_vertex_color="ACTIVE")
print("triceratops ok",len(me.polygons),[round(q,2) for q in o.dimensions],len(B),"ossos")
