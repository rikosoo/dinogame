"""O que enche o chao e a rua: arbustos, galhos, toco, folhas caidas, entulho e o carro abandonado. Uso: python criar_miudezas.py"""
import sys, os, random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
limpar()
casca=mat("casca",(.07,.05,.04)); folha=mat("folhagem",(.03,.05,.03)); seca=mat("folha_seca",(.2,.12,.06)); capim=mat("capim",(.08,.1,.05)); conc=mat("concreto",(.4,.4,.4)); tijolo=mat("tijolo",(.3,.12,.08))
lata=mat("lataria",(.3,.3,.3)); escuro=mat("escuro",(.05,.05,.05)); vidro=mat("vidro_carro",(.03,.04,.04)); farol=mat("farol",(.5,.5,.45)); metal=mat("metal",(.3,.3,.3))
class M:
    def __init__(s): s.v=[];s.f=[]
    def add(s,vf): i=len(s.v); s.v+=[V(p) for p in vf[0]]; s.f+=[tuple(x+i for x in f) for f in vf[1]]; return s
def tubo(pts,n=5):
    vs=[];fs=[]
    for i,(p,r) in enumerate(pts):
        d=(V(pts[min(i+1,len(pts)-1)][0])-V(pts[max(i-1,0)][0])).normalized(); u=d.orthogonal().normalized(); w=d.cross(u)
        vs+=[V(p)+(u*cos(2*pi*k/n)+w*sin(2*pi*k/n))*r for k in range(n)]
        if i: fs+=[((i-1)*n+k,(i-1)*n+(k+1)%n,i*n+(k+1)%n,i*n+k) for k in range(n)]
    return vs,fs
def caixa(c,s,g=0.0,tomba=0.0,fim=1.0):
    vs=[]
    for z in(-1,1):
        for x,y in((-1,-1),(1,-1),(1,1),(-1,1)):
            k=1.0 if z<0 else fim; p=V((x*s[0]/2*k,y*s[1]/2*k,z*s[2]/2)); p=Q((1,0,0),tomba)@p; p=Q((0,0,1),g)@p; vs.append(p+V(c))
    return vs,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
def fim(nome,partes,liso=True,uv=1.0):
    os_=[]
    for m,mt in partes:
        o=malha(nome,m.v,m.f,mt); ativo(o)
        if liso: O.object.shade_smooth()
        O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.uv.cube_project(cube_size=uv); O.object.mode_set(mode="OBJECT"); os_.append(o)
    ativo(os_[0]); [x.select_set(True) for x in os_]; O.object.join() if len(os_)>1 else 0
    exportar(nome,[os_[0]]); print(nome,len(os_[0].data.polygons)); os_[0].location.x=len(bpy.data.objects)*4
def folhinha(p,d,l,w):
    d=V(d).normalized(); lado=d.cross(V((0,0,1)));  lado=lado.normalized() if lado.length>.01 else V((1,0,0)); cai=V((0,0,-.18*l))
    return [p,p+d*l*.45+lado*w,p+d*l+cai,p+d*l*.45-lado*w],[(0,1,2,3)]
# arbusto de folha larga
random.seed(5); t=M(); f=M()
for i in range(11):
    a=i*2*pi/11+random.uniform(-.25,.25); inc=random.uniform(.25,.95); l=random.uniform(.55,.95); d=V((cos(a)*inc,sin(a)*inc,1.15-inc*.55)).normalized(); e=[(V((cos(a)*.05,sin(a)*.05,-.05))+d*l*k/4+V((0,0,-.10*(k/4)**2)),.014*(1-k/5)) for k in range(5)]
    t.add(tubo(e,4))
    for k in range(9):
        q=random.uniform(.28,1.0); p=V((0,0,-.05))+d*l*q; b=random.uniform(0,2*pi); f.add(folhinha(p,(cos(b)+d.x,sin(b)+d.y,random.uniform(-.1,.7)),random.uniform(.15,.27),random.uniform(.04,.075)))
fim("arbusto1",[(t,casca),(f,folha)])
# arbusto seco, so espinho
random.seed(8); t=M()
def ramo(p,d,l,r,n):
    q=p+d*l*.5+V((random.uniform(-.05,.05),random.uniform(-.05,.05),0)); z=p+d*l; t.add(tubo([(p,r),(q,r*.75),(z,r*.35)],4))
    if n:
        for _ in range(3): e=(d+V((random.uniform(-.9,.9),random.uniform(-.9,.9),random.uniform(-.2,.6)))).normalized(); ramo(p.lerp(z,random.uniform(.4,.95)),e,l*random.uniform(.45,.7),r*.55,n-1)
for i in range(6): a=i*1.05+random.uniform(-.2,.2); ramo(V((0,0,-.05)),V((cos(a)*.7,sin(a)*.7,random.uniform(.6,1.2))).normalized(),random.uniform(.32,.5),.016,2)
fim("arbusto2",[(t,casca)])
# galhos caidos
random.seed(11); t=M()
for i in range(4):
    a=random.uniform(0,2*pi); c=V((random.uniform(-.4,.4),random.uniform(-.4,.4),.05)); d=V((cos(a),sin(a),random.uniform(-.02,.05))); l=random.uniform(.8,1.6)
    t.add(tubo([(c-d*l*.5,.045),(c+V((.05,.04,.03)),.036),(c+d*l*.5,.016)],6))
    for k in range(3): b=a+random.choice((-1,1))*random.uniform(.5,1.0); p=c+d*l*random.uniform(-.2,.4); t.add(tubo([(p,.018),(p+V((cos(b),sin(b),.35))*random.uniform(.2,.5),.005)],4))
fim("galhos",[(t,casca)])
# toco: tronco quebrado, com raizes
random.seed(14); t=M(); n=12; vs=[];fs=[]
for j,(z,r) in enumerate(((-.15,.46),(.12,.36),(.45,.31),(.62,.29))):
    for k in range(n): a=2*pi*k/n; vs.append(V((cos(a)*r*(1+.09*sin(k*2.3)),sin(a)*r*(1+.09*sin(k*2.3)),z+(random.uniform(-.10,.42) if j==3 else 0))))
    if j: fs+=[((j-1)*n+k,(j-1)*n+(k+1)%n,j*n+(k+1)%n,j*n+k) for k in range(n)]
vs.append(V((0,0,.42))); fs+=[(3*n+k,3*n+(k+1)%n,4*n) for k in range(n)]; t.add((vs,fs))
for i in range(6): a=i*1.05+.3; l=random.uniform(.6,1.1); t.add(tubo([(V((cos(a)*.28,sin(a)*.28,.16)),.12),(V((cos(a)*.6,sin(a)*.6,.03)),.075),(V((cos(a+.2)*l,sin(a+.2)*l,-.08)),.02)],5))
fim("toco",[(t,casca)])
# folhas caidas, soltas no chao
random.seed(17); t=M()
for i in range(64):
    r=random.random()**.6*1.1; a=random.uniform(0,2*pi); b=random.uniform(0,2*pi); s=random.uniform(.028,.055); p=V((cos(a)*r,sin(a)*r,.02+random.uniform(0,.03))); d=V((cos(b),sin(b),random.uniform(-.1,.35))); w=V((-sin(b),cos(b),random.uniform(-.25,.25)))*.5
    t.add(([p-d*s,p-d*s*.35+w*s*.8,p+d*s*.35+w*s*.75,p+d*s*1.35,p+d*s*.35-w*s*.75,p-d*s*.35-w*s*.8],[(0,1,2,3,4,5)]))
fim("folhas_chao",[(t,seca)],False)
# entulho: laje quebrada, tijolos e ferros
random.seed(21); c=M(); b=M(); e=M()
for i in range(15):
    r=random.random()**.7*.95; a=random.uniform(0,2*pi); s=random.uniform(.10,.42)*(1.15-r*.6); c.add(caixa((cos(a)*r,sin(a)*r,s*.22),(s,s*random.uniform(.6,1.1),s*random.uniform(.3,.6)),random.uniform(0,3),random.uniform(-.5,.5),random.uniform(.6,.95)))
for i in range(12): r=random.uniform(.2,1.1); a=random.uniform(0,2*pi); b.add(caixa((cos(a)*r,sin(a)*r,.04),(.21,.10,.065),random.uniform(0,3),random.uniform(-.3,.3)))
for i in range(3): a=random.uniform(0,2*pi); e.add(tubo([(V((0,0,.05)),.012),(V((cos(a)*.3,sin(a)*.3,.35)),.012),(V((cos(a)*.7,sin(a)*.7,.42+.1*i)),.012)],4))
fim("entulho",[(c,conc),(b,tijolo),(e,escuro)],False)
# o carro: sedan de 1998, vinte e dois anos parado. O nariz aponta para -y.
def lateral(x0,x1,perfil):
    """fecha um perfil (y,z) entre x0 e x1"""
    n=len(perfil); vs=[V((x0,y,z)) for y,z in perfil]+[V((x1,y,z)) for y,z in perfil]
    return vs,[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(k,(k+1)%n,n+(k+1)%n,n+k) for k in range(n)]
def arco(cy,r,z0,n=8): return [(cy+r*cos(pi*k/n),z0+r*sin(pi*k/n)) for k in range(n+1)]
B=M(); P=M(); W=M(); F=M(); G=M()
fundo=.30; ae=arco(1.28,.37,fundo)      # caixa de roda de tras
af=arco(-1.32,.37,fundo)
perfil=[(-2.08,.34),(-2.12,.52),(-2.06,.68),(-1.95,.76),(-.92,.90),(1.30,.92),(2.02,.86),(2.10,.70),(2.12,.50),(2.06,.34)]+[(1.75,fundo)]+ae[0:]+[(.85,fundo),(-.88,fundo)]+af+[(-1.75,fundo)]
def limpa(p):
    s=[]
    for q in p:
        if not s or abs(q[0]-s[-1][0])+abs(q[1]-s[-1][1])>.03: s.append(q)
    return s
B.add(lateral(-.86,.86,limpa(perfil)))
# cabine: colunas, teto e vidros recuados
base=[(-.95,.90),(1.32,.92)]; topo=[(-.28,1.40),(.82,1.41)]; xb,xt=.80,.62
c=[V((s*xb,y,z)) for s in(-1,1) for y,z in base]+[V((s*xt,y,z)) for s in(-1,1) for y,z in topo]   # 0..3 base (e-, e+, d-, d+), 4..7 topo
G.add(([V((p.x*.965,p.y*.985,p.z-.01)) for p in c],[(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)]))
def barra(a,b,r=.035): P.add(tubo([(a,r),(b,r)],6))
for s in(0,2): barra(c[s],c[s+4]); barra(c[s+1],c[s+5],.055); m0=c[s].lerp(c[s+1],.52); m1=c[s+4].lerp(c[s+5],.60); barra(m0,m1,.045); barra(c[s],c[s+1],.03); barra(c[s+4],c[s+5],.04)
barra(c[0],c[2],.03); barra(c[1],c[3],.03); barra(c[4],c[6],.04); barra(c[5],c[7],.04)
P.add(([V((x*xt*1.04,y,z)) for x,y,z in((-1,-.30,1.40),(1,-.30,1.40),(1,.84,1.41),(-1,.84,1.41),(-.9,-.12,1.455),(.9,-.12,1.455),(.9,.66,1.46),(-.9,.66,1.46))],[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]))
for y,z in((-2.13,.45),(2.13,.45)): W.add(caixa((0,y,z),(1.74,.12,.17),0,0,.94))
W.add(caixa((0,-2.10,.63),(.86,.06,.13)))
for s in(-1,1):
    F.add(caixa((s*.63,-2.075,.635),(.32,.08,.14))); W.add(caixa((s*.88,-.70,.93),(.16,.08,.10))); W.add(caixa((s*.865,-.02,.79),(.02,.14,.03))); W.add(caixa((s*.865,.92,.79),(.02,.14,.03)))
    for y in(-.86,.22,1.02): W.add(caixa((s*.861,y,.62),(.008,.014,.50)))
    W.add(caixa((s*.70,2.09,.70),(.30,.05,.16)))
aro=M()
for y,z,r in((-1.32,.30,.30),(1.28,.30,.30)):
    for s in(-1,1):
        murcho=.045 if (s>0)==(y>0) else 0; n=16; x0=s*.66; x1=s*.85
        vs=[];fs=[]
        for x,k in((x0,.93),(x0+s*.03,1),(x1-s*.03,1),(x1,.93),(x1,.62)):
            for j in range(n): a=2*pi*j/n; q=max(-r+murcho,r*k*sin(a)); vs.append(V((x,y+r*k*cos(a)*(1.06 if murcho and sin(a)<-.5 else 1),z-murcho+q)))
        for i in range(4): fs+=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for j in range(n)]
        W.add((vs,fs)); vs=[V((x1-s*.03,y+r*.62*cos(2*pi*j/n),z-murcho+r*.62*sin(2*pi*j/n))) for j in range(n)]+[V((x1-s*.005,y,z-murcho))]; aro.add((vs,[(j,(j+1)%n,n) for j in range(n)]))
o=[(B,lata),(P,lata),(G,vidro),(W,escuro),(F,farol),(aro,metal)]
os_=[]
for m,mt in o:
    x=malha("carro",m.v,m.f,mt); ativo(x); O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.mesh.normals_make_consistent(inside=False); O.object.mode_set(mode="OBJECT")
    if m is B: z=x.modifiers.new("b","BEVEL"); z.width=.045; z.segments=3; z.limit_method="ANGLE"; z.angle_limit=.6; O.object.modifier_apply(modifier="b"); 
    if m in(B,P,W,aro):
        O.object.shade_smooth_by_angle(angle=.7)
    O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.uv.cube_project(cube_size=1.2); O.object.mode_set(mode="OBJECT"); os_.append(x)
ativo(os_[0]); [x.select_set(True) for x in os_]; O.object.join(); exportar("carro",[os_[0]]); print("carro",len(os_[0].data.polygons))
salvar("miudezas")
