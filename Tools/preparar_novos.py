"""Anquilossauro, Estegossauro, Parassaurolofo, Carnotauro, Dilofossauro, Paquicefalossauro, Criolofossauro, Nanuqsaurus e Leaellynasaura do jogo, a partir dos prototipos de Tools/base:
pele continua no lugar das emendas, pescoco com osso proprio, pintura e animacoes. Uso: python preparar_novos.py <especie>"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
from mathutils.kdtree import KDTree
n=sys.argv[1]
# escala, pescoco (base y,z), cabeca (y,z), faces, bipede, velocidades, quanto o pescoco baixa para pastar
ESC,PB,CB,FAC,BI,PASTA={"ankylosaurus":(1.0,(-.95,.86),(-1.30,.80),30000,0,(14,14)),"stegosaurus":(1.08,(-.98,1.10),(-1.48,.82),32000,0,(20,16)),"parasaurolophus":(1.12,(-.92,1.75),(-1.42,2.22),30000,0,(64,-16)),
 "carnotaurus":(1.05,(-.45,2.36),(-1.0,2.62),30000,1,(40,-10)),"dilophosaurus":(.92,(-.50,2.05),(-.98,2.42),26000,1,(40,-10)),"cryolophosaurus":(1.04,(-.50,2.05),(-.98,2.42),28000,1,(40,-10)),"pachycephalosaurus":(1.30,(-.14,1.04),(-.40,1.26),26000,1,(48,-14)),
 "nanuqsaurus":(.96,(-.45,2.36),(-1.0,2.58),30000,1,(40,-10)),"leaellynasaura":(.80,(-.16,.90),(-.37,1.18),24000,1,(66,-22))}[n]
PQ=n in("pachycephalosaurus","leaellynasaura"); LE=n=="leaellynasaura"; NQ=n=="nanuqsaurus"; CR=n=="cryolophosaurus"; K=.5 if PQ else 1      # o menor deles: raios e transicoes pela metade
sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
limpar(); O.import_scene.gltf(filepath=D+f"/base/{n}_prototipo.glb"); o0=next(x for x in bpy.data.objects if x.type=="MESH" and x.vertex_groups); a0=next(x for x in bpy.data.objects if x.type=="ARMATURE")
OS={b.name:(tuple(b.head_local),tuple(b.tail_local)) for b in a0.data.bones}; nomes=[g.name for g in o0.vertex_groups]
b=bmesh.new(); b.from_mesh(o0.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-4); b.verts.ensure_lookup_table(); dl=b.verts.layers.deform.active
P0=np.array([v.co[:] for v in b.verts]); W0=np.zeros((len(P0),len(nomes)))
for v in b.verts:
    for g,w in v[dl].items(): W0[v.index,g]=w
W0/=W0.sum(1,keepdims=True); M0=[x.name.split("_",1)[1] for x in o0.data.materials]; F0=[([v.index for v in f.verts],M0[f.material_index]) for f in b.faces]; b.free()
for x in list(bpy.data.objects): bpy.data.objects.remove(x)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
dom=W0.argmax(1); JW=nomes.index("jaw")
def parte(cond):
    fs=[f for f in F0 if cond(f)]; us=sorted({i for f,_ in fs for i in f}); ix={v:i for i,v in enumerate(us)}; return np.array(us),[[ix[i] for i in f] for f,_ in fs]
# ---- ossos: o tronco unico do prototipo vira quadril, peito e pescoco
q0=OS["body"][0]; ye,ze=OS["arm1"][0][1:]; mz=(q0[2]+ze)/2+.05; meio=(q0[1]*.35+ye*.65)
B=[("quadril",(0,q0[1]+.2,q0[2]),(0,meio,mz),None),("peito",(0,meio,mz),(0,*PB),"quadril"),("pescoco",(0,*PB),(0,*CB),"peito"),("cabeca",(0,*CB),(0,OS["head"][1][1]-.35,OS["head"][1][2]+.08*PQ),"pescoco"),("mandibula",OS["jaw"][0],(0,OS["jaw"][1][1]-.2,OS["jaw"][1][2]),"cabeca")]
RN={"head":"cabeca","jaw":"mandibula"}
for i in range(4): B.append((f"rabo{i}",*OS[f"tail{i}"],"quadril" if i==0 else f"rabo{i-1}")); RN[f"tail{i}"]=f"rabo{i}"
for q in("tail_club","tail_spikes"): RN[q]="rabo3"
for k,s in((1,"E"),(-1,"D")):
    for a,b_,p in(("thigh","tcima","quadril"),("shin","tmeio","tcima"),("foot","tbaixo","tmeio"),("arm","fcima","peito"),("forearm","fmeio","fcima"),("frontfoot","fbaixo","fmeio")):
        if a+str(k) in OS: B.append((b_+s,*OS[a+str(k)],p if p in("quadril","peito") else p+s)); RN[a+str(k)]=b_+s
NB=[q[0] for q in B]; ib={q:i for i,q in enumerate(NB)}
def pesos(P,W):
    R=np.zeros((len(P),len(NB)))
    for i,q in enumerate(nomes):
        if q in RN: R[:,ib[RN[q]]]+=W[:,i]
    c=sum(W[:,nomes.index(q)] for q in("body","root") if q in nomes); y=-P[:,1]; a=sm(y,-meio-.45*K,-meio+.45*K)
    ax=np.array((CB[0]-PB[0],CB[1]-PB[1])); L=np.hypot(*ax); ax/=L; u=((P[:,1:]-np.array(PB))@ax)/L; e=sm(u,-.35,.35)*(y>-PB[0]-.45*K); f=sm(u,.72,1.12)*e
    R[:,ib["quadril"]]+=c*(1-a)*(1-e); R[:,ib["peito"]]+=c*a*(1-e); R[:,ib["pescoco"]]+=c*(e-f); R[:,ib["cabeca"]]+=c*f; return R
kd=KDTree(len(P0)); [kd.insert(V(p),i) for i,p in enumerate(P0)]; kd.balance()
def por(o,W):
    for q in o.vertex_groups[:]: o.vertex_groups.remove(q)
    for j,q in enumerate(NB):
        g=o.vertex_groups.new(name=q); [g.add([int(i)],float(W[i,j]),"REPLACE") for i in np.nonzero(W[:,j]>.004)[0]]
def do_prototipo(o,voltas,so=None):
    P=np.array([v.co for v in o.data.vertices]); W=np.zeros((len(P),len(nomes)))
    for i,p in enumerate(P):
        for _,j,d in kd.find_n(V(p),6):
            if so is None or dom[j]==so: W[i]+=W0[j]/(d+.01)
    W/=np.maximum(W.sum(1,keepdims=True),1e-9); W=pesos(P,W); j=ib["mandibula"]; NQ and (W.__setitem__((slice(None),ib["cabeca"]),W[:,ib["cabeca"]]+W[:,j]),W.__setitem__((slice(None),j),0)); E=np.array([e.vertices[:] for e in o.data.edges]); g=np.bincount(E.ravel(),minlength=len(P))[:,None]
    for _ in range(voltas): X=np.zeros_like(W); np.add.at(X,E[:,0],W[E[:,1]]); np.add.at(X,E[:,1],W[E[:,0]]); W=.5*W+.5*X/np.maximum(g,1)
    W/=np.maximum(W.sum(1,keepdims=True),1e-9); por(o,W)
# ---- pele: musculos que amarram as pernas e o pescoco ao tronco, tudo numa malha so
MT=lambda q,c=(.4,.4,.4):bpy.data.materials.get(q) or mat(q,c)
pele=MT("dino_"+n[:5],(.2,.22,.16)); par=lambda c:[c,espelhar(c)]; C=[]
def musc(a,b_,r0,r1,dentro=.55):
    a,b_=np.array(OS[a][0]),np.array(OS[b_][0]); m=a*np.array((dentro,1,1)); return par([(*m,r0*.72,r0),(*((a+b_)/2),(r0+r1)/2*.8,(r0+r1)/2),(*b_,r1*.9,r1)])
g={"ankylosaurus":(.36,.20,.30,.17),"stegosaurus":(.50,.23,.32,.17),"parasaurolophus":(.46,.22,.32,.15),"carnotaurus":(.42,.19,0,0),"dilophosaurus":(.34,.15,.17,.08),"cryolophosaurus":(.40,.18,.19,.09),"pachycephalosaurus":(.19,.09,.09,.05),"nanuqsaurus":(.44,.20,0,0),"leaellynasaura":(.10,.05,.045,.026)}[n]
C+=musc("thigh1","shin1",g[0],g[1])
if g[2]: C+=musc("arm1","forearm1",g[2],g[3])
if NQ: C.append([(0,-1.10,2.66,.25,.19),(0,-1.55,2.62,.20,.15),(0,-1.98,2.56,.14,.10)]); C.append([(0,-1.15,2.49,.24,.075),(0,-1.45,2.48,.25,.075),(0,-1.78,2.48,.225,.08),(0,-2.01,2.49,.155,.085)])      # o focinho fundo de tiranossauro
r=(.20 if not BI else .21)*(.26 if LE else .62 if PQ else 1.2 if CR else 1); C.append([(0,PB[0]+.35*K,PB[1]-.12*K,r*1.3,r*1.5),(0,*PB,r*1.05,r*1.25),(0,(PB[0]+CB[0])/2,(PB[1]+CB[1])/2,r*.9,r)])      # peito que sobe ao pescoco
us,fs=parte(lambda f:f[1]=="pele" and dom[f[0][0]]!=JW)
o=fundir(n,C,pele,.022*(.42 if LE else .6 if PQ else 1),FAC,.013*K*(.4 if LE else 1),4,.9,base=(P0[us],fs)); ativo(o)
x=o.modifiers.new("m","SMOOTH"); x.factor=.5; x.iterations=3; O.object.modifier_apply(modifier="m"); do_prototipo(o,9); ex=[]
us,fs=parte(lambda f:f[1]=="pele" and dom[f[0][0]]==JW)
if fs: j=malha("mandibula",P0[us],fs,pele); por(j,pesos(P0[us],W0[us])); ex.append(j)
DE={"cupula_ossea":"dino_cupula","unhas":"garra","olhos":"olho_lua" if LE else "olho_trice","lingua":"gengiva","barriga":"dino_leael" if LE else "dino_pachy","bico":"bico","boca":"gengiva","olho":"olho_gelo" if NQ else "olho_trice","pupila":"pupila","garras":"garra","dentes":"osso","chifres":"osso","espinhos":"osso","armadura":"dino_couro","clava":"dino_couro","placas":"dino_placa","crista":"dino_placa","cristas":"dino_leque" if CR else "dino_placa"}
for m in DE:
    us,fs=parte(lambda f:f[1]==m)
    if not fs: continue
    e=malha(m,P0[us],fs,MT(DE[m])); por(e,pesos(P0[us],W0[us])); ex.append(e)
    if m in("unhas","cupula_ossea","olhos","garras","pupila","olho","dentes","armadura") and len(fs)>1300: ativo(e); q=e.modifiers.new("m","DECIMATE"); q.ratio=max(.45 if m=="cupula_ossea" else .22,1300/len(fs)) if m!="armadura" else .6; O.object.modifier_apply(modifier="m")
for e in ex:
    ativo(e); O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.mesh.normals_make_consistent(inside=False); O.uv.cube_project(cube_size=.9); O.object.mode_set(mode="OBJECT")
    if e.name in("placas","crista","cristas","armadura","espinhos","chifres"): O.object.shade_smooth_by_angle(angle=.6)
    else: O.object.shade_smooth()
# ---- pintura: R claro/escuro, G lama, B sangue seco (so no focinho dos carnivoros)
ru=lambda P,f,d=(0,0,0):np.array([noise.noise(V(p)*f+V(d)) for p in P])
def pintar(e):
    P=np.array([v.co for v in e.data.vertices]); N=np.array([v.normal for v in e.data.vertices]); x_,y,z=P.T; r=.86+.30*ru(P,1.4)+.20*ru(P,5)-.24*sm(N[:,2],0,.9)+.30*sm(-N[:,2],.1,.9)
    if n!="ankylosaurus": r*=1-.42*sm(np.sin(y*(6.5 if BI else 4.6)+2.2*ru(P,1.1)),.25,.85)*sm(z,z.max()*.38,z.max()*.6)*sm(N[:,2],-.35,.35)     # listras do dorso
    if e.name in("placas","crista","cristas"): r=.72+.35*ru(P,2.2)+.35*sm(z,z.min(),z.max())
    if e.name in("armadura","clava"): r=1.05+.4*ru(P,3)
    lama=np.clip(1-sm(z+.4*ru(P,1.8,(3,1,2)),.12,.75),0,1)*.8; boca=(sm(-y,-CB[0]+.25,-CB[0]+.75)*sm(-(z-CB[1]),-.02,.30)*sm(ru(P,4),-.35,.25)*.75) if BI and not PQ else 0*z
    c=np.stack([np.clip(r,.14,1.3)/1.15,lama,boca,np.ones(len(P))],1); a=e.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); a.data.foreach_set("color",np.asarray(c,"f4").ravel()); e.data.color_attributes.active_color=a
    e.data.uv_layers[0].name="UVMap"
for e in ex+[o]: pintar(e)
def penugem(o):   # o casaco do frio: laminas curtas deitadas para tras no pescoco, no dorso, na cauda e no alto das coxas
    rg=np.random.default_rng(11); me=o.data; me.calc_loop_triangles(); T=np.array([t.vertices[:] for t in me.loop_triangles]); P=np.array([v.co for v in me.vertices]); N=np.array([v.normal for v in me.vertices]); G=[{e.group:e.weight for e in v.groups} for v in me.vertices]
    A=np.linalg.norm(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]),axis=1); q=rg.choice(len(T),60000,p=A/A.sum()); w=rg.dirichlet((1,1,1),60000); pts=(P[T[q]]*w[:,:,None]).sum(1); nor=(N[T[q]]*w[:,:,None]).sum(1); iv=T[q][np.arange(60000),w.argmax(1)]
    vs=[];fs=[];uv=[];cs=[];ns=[];ps=[]; cel={}; nm=[g.name for g in o.vertex_groups]
    for p,m_,i in zip(pts,nor,iv):
        x,y,z=p; g={nm[a]:b for a,b in G[i].items()}; tem=lambda *k:sum(v for a,v in g.items() if a.startswith(k)); m_=V(m_).normalized()
        if y<(-1.36 if NQ else -1.10) or tem("tmeio","tbaixo","fcima","fmeio","mandibula",*(() if NQ else ("cabeca",)))>.45 or tem("tcima")>.4 and z<1.10: continue
        pc=tem("pescoco"); cauda=tem("rabo"); L=(.17 if pc>.4 else .15)*(1-.5*float(sm(-y,1.0,1.3)) if NQ else 1)*(1-.45*float(sm(y,.8,3.8)))*(1-.35*max(0,-m_.z))
        if y>4.1: continue
        rr=L*(.155 if NQ else .19); c=tuple(int(a//.045) for a in p)
        if any((a[0]-x)**2+(a[1]-y)**2+(a[2]-z)**2<rr*rr for a_ in((i_,j_,k_) for i_ in(-1,0,1) for j_ in(-1,0,1) for k_ in(-1,0,1)) for a in cel.get((c[0]+a_[0],c[1]+a_[1],c[2]+a_[2]),())): continue
        cel.setdefault(c,[]).append((x,y,z)); f=V((0,.75 if pc>.4 else 1,-.70 if pc>.4 else -.28)); t=f-m_*f.dot(m_)
        if t.length<.1: t=V((0,1,0))
        d=(t.normalized()+m_*(.16+.12*rg.random())+V(rg.normal(0,.09,3))).normalized(); lado=d.cross(m_).normalized(); k0=len(vs); dorso=float(sm(m_.z,-.2,.7))
        cor=np.array((.40,.41,.42))*(1-dorso)+np.array((.075,.085,.105))*dorso; cor=cor*(1-.45*float(sm(np.sin(y*6.0+1.8*noise.noise(V(p)*1.3)),.2,.8))*dorso)*(.8+.4*rg.random()); cor=cor*(1.35 if NQ else 1)+np.array((.22,.22,.22))*float(sm(pc,.4,.9)*sm(-z,-2.35,-1.9))
        for j in range(3):
            t_=j/2; a=L*.15*(.8,1,.45)[j]; ce=V(p)-m_*.008+d*L*t_-m_*L*.14*t_*t_
            for s in(-1,1): vs.append(ce+lado*a*s); uv.append((.5+.5*s,t_)); cs.append((*np.clip(cor*(.7+.45*t_),.008,1),.5*t_)); ns.append(tuple(m_)); ps.append(G[i])
        fs+=[(k0+2*j,k0+2*j+1,k0+2*j+3,k0+2*j+2) for j in(0,1)]
    e=malha("penugem",vs,fs,MT("plumas")); u=e.data.uv_layers.new(name="UVMap")
    for l in e.data.loops: u.data[l.index].uv=uv[l.vertex_index]
    c=e.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); c.data.foreach_set("color",np.array(cs,"f4").ravel()); e.data.color_attributes.active_color=c; GG=[e.vertex_groups.new(name=a) for a in nm]
    for i,g in enumerate(ps): [GG[a].add([i],b,"REPLACE") for a,b in g.items()]
    ativo(e); O.object.shade_smooth(); e.data.normals_split_custom_set_from_vertices(ns); print("penugem",len(fs)//2); return e
if CR or NQ: ex.append(penugem(o))
juntar(o,ex); me=o.data
for v in me.vertices: v.co*=ESC
o.name=me.name=n; arm=esqueleto([(a,V(c)*ESC,V(d)*ESC,p) for a,c,d,p in B]); md=o.modifiers.new("Esqueleto","ARMATURE"); md.object=arm; o.parent=arm
pes=[q for q in("tbaixoE","tbaixoD","fbaixoE","fbaixoD") if q in ib]; P_=Pose(arm,pes); r=lambda q,*a,**k:P_.rot(q,*a,**k) if q in ib else None
def rabo(t,a,x=0): [r(f"rabo{i}",x=x,z=a*(.6+.25*i)*sin(2*pi*t-i*.75)) for i in range(4)]
def patas(t,amp,ergue,fases):
    for pre,s,f in fases:
        p=2*pi*(t+f); w=max(0,cos(p)); c=amp*sin(p); r(pre+"cima"+s,-c-ergue*.44*w); r(pre+"meio"+s,ergue*w); r(pre+"baixo"+s,c-ergue*.5*w)
AND=(("t","E",0),("f","E",.25),("t","D",.5),("f","D",.75)); TROTE=(("t","E",0),("f","D",.06),("t","D",.5),("f","E",.56)); DOIS=(("t","E",0),("t","D",.5))
br=lambda x,t=0,b=0:[r("fcima"+s,x+b*sin(2*pi*(t+f))) or r("fmeio"+s,-x*.5) for s,f in(("E",0),("D",.4))]
def parado(t): s=sin(2*pi*t); r("peito",.8*s); r("pescoco",1.6*s,z=5*sin(2*pi*t+.4)); r("cabeca",2.2*sin(2*pi*t+.8),z=7*sin(2*pi*t+.9)); r("mandibula",2+2*max(0,sin(6*pi*t))); rabo(t,7); BI and br(4*s)
def andar(t):
    q=sin(2*pi*t); r("quadril",y=1.6*q,z=2*q*(1+BI)); r("peito",z=-2.4*q*(1+BI),y=-1.2*q); r("pescoco",(2 if BI else 3)+2.4*cos(4*pi*t)); r("cabeca",-2*cos(4*pi*t-.5),z=2*q); r("mandibula",2); rabo(t,8)
    patas(t,21 if BI else 17,44 if BI else 28,DOIS if BI else AND); BI and br(3,t,5)
def correr(t):
    q=sin(2*pi*t); r("quadril",2*cos(4*pi*t),z=3*q*BI); r("peito",3*BI-1.5*cos(4*pi*t)); r("pescoco",(12 if BI else 9)+3*cos(4*pi*t)); r("cabeca",-11 if BI else -4); r("mandibula",12*BI); rabo(t,7,3)
    patas(t,38 if BI else 33,72 if BI else 58,DOIS if BI else TROTE); BI and br(-12,t,8); return 0,.05*ESC*max(0,cos(4*pi*t+.6))
def baixar(t):     # come: baixa a boca ate o chao, mastiga e puxa
    k=sm(t,0,.16)*(1-sm(t,.84,1)); s_=sin(14*pi*t)*k; r("quadril",(9 if BI else 0)*k); r("peito",(26 if BI else 7)*k); r("pescoco",PASTA[0]*k+2*s_,z=9*sin(4*pi*t)*k); r("cabeca",PASTA[1]*k+3*s_,z=6*sin(6*pi*t)*k); r("mandibula",9*k*max(0,sin(22*pi*t))); rabo(t*2,6)
    for s in "ED":
        if BI: r("tcima"+s,-9*k)
        else: r("fcima"+s,-7*k); r("fmeio"+s,12*k); r("fbaixo"+s,-12*k)
def alerta(t):     # para, ergue a cabeca e procura de um lado para o outro
    k=sm(t,0,.10)*(1-sm(t,.9,1)); r("peito",-4*k); r("pescoco",(-10 if BI else -20)*k,z=26*sin(2*pi*t*1.5)*k); r("cabeca",(4 if BI else 8)*k,z=18*sin(2*pi*t*1.5-.4)*k); r("mandibula",(3+9*max(0,sin(6*pi*t)))*k); rabo(t*2,5,3*k); BI and br(-8*k)
def rugir(t):
    a=sm(t,0,.2)*(1-sm(t,.78,1)); tr=sin(22*pi*t)*a; r("peito",5*a); r("pescoco",-14*a,z=7*sin(6*pi*t)*a); r("cabeca",-6*a+tr); r("mandibula",36*a+1.5*tr); rabo(t,9,4*a); BI and br(-22*a)
def golpe(t):
    a=sin(pi*t/.36) if t<.36 else 0; b=0 if t<.25 else sin(pi*(t-.25)/.75)**.8; ab=1 if .12<t<.5 else max(0,t/.12) if t<=.12 else max(0,1-(t-.5)/.05)
    if BI:
        r("peito",-7*a+20*b); r("pescoco",-18*a+20*b); r("cabeca",12*a-12*b,y=7*sin(6*pi*t)*(b if t>.56 else 0)); r("mandibula",3+38*ab); rabo(t,6,4*b); br(-20*b); [r("tcima"+s,20*b) for s in "ED"]; return -.9*ESC*b,0
    r("quadril",z=16*sin(pi*t)); r("peito",z=-14*sin(pi*t)); r("pescoco",-8*b,z=-20*sin(pi*t)); [r(f"rabo{i}",z=(-26*a+34*b)*(.6+.25*i),x=-3*b) for i in range(4)]      # rabada
def cabecada(t):   # recua, abaixa a cupula e bate
    a=sin(pi*t/.34) if t<.34 else 0; b=0 if t<.24 else sin(pi*(t-.24)/.76)**.7; r("peito",-8*a+24*b); r("pescoco",-16*a+34*b); r("cabeca",8*a+30*b); rabo(t,5,6*b); br(-14*b); [r("tcima"+s,18*b) for s in "ED"]; return ESC*(.12*a-.55*b),0
def investir(t):   # corre com a cabeca baixa, o corpo numa linha so
    o=correr(t); r("peito",20-1.5*cos(4*pi*t)); r("pescoco",32+2*cos(4*pi*t)); r("cabeca",26); r("mandibula",0); rabo(t,5,8); return o
def morto(t):
    r("pescoco",-16,z=14); r("cabeca",-10,z=16); r("mandibula",16); [r(f"rabo{i}",z=-7,x=3) for i in range(4)]
    for s,k in(("E",1),("D",-1)): r("tcima"+s,-26+12*k); r("tmeio"+s,34); r("tbaixo"+s,26); r("fcima"+s,-18-14*k); r("fmeio"+s,42); r("fbaixo"+s,30)
for nome,f,fn,ps in(("Parado",130,parado,2),("Andar",46 if BI else 50,andar,1),("Correr",22 if BI else 24,correr,1),("Baixar",220,baixar,2),("Alerta",110,alerta,2),("Rugir",80,rugir,1),("Golpe",30,cabecada if PQ and not LE else golpe,1),("Morto",10,morto,5))+((("Investir",22,investir,1),) if PQ and not LE else ()): P_.anim(nome,f,fn,ps)
for nome,f in(("Andar",46 if BI else 50),("Correr",22 if BI else 24)):
    arm.animation_data.action=bpy.data.actions[nome]; h=[]
    for i in range(1,f+1): bpy.context.scene.frame_set(i); h.append([tuple(arm.pose.bones["tbaixo"+s].head) for s in "ED"])
    h=np.array(h); v=(np.roll(h,-1,0)-h)[:,:,1]*30; ch=h[:,:,2]<h[:,:,2].min()+.08; print(n,nome,"m/s",np.median(v[ch]).round(2))
for nome,l in(("Baixar",(110,)),("Golpe",(8,16)),("Parado",(1,))):
    arm.animation_data.action=bpy.data.actions[nome]
    for i in l: bpy.context.scene.frame_set(i); print(n,nome,i,"boca",[round(q,2) for q in arm.pose.bones["cabeca"].tail])
arm.animation_data.action=bpy.data.actions["Parado"]; bpy.context.scene.frame_set(1)
for i in list(bpy.data.images): bpy.data.images.remove(i)
salvar(n); exportar(n,[o,arm],True,export_vertex_color="ACTIVE"); print(n,"ok",len(me.polygons),[round(q,2) for q in o.dimensions],len(B),"ossos")
