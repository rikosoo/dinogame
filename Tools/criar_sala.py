"""Pecas da sala do gerador: laje com buraco, entulho, raizes, hera e bancada. Uso: python criar_sala.py"""
import sys, os, random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
limpar(); conc=mat("concreto",(.3,.3,.28)); terra=mat("mato",(.1,.1,.06)); casca=mat("casca",(.07,.05,.04)); folha=mat("folhagem",(.03,.05,.03)); fer=mat("metal",(.2,.2,.2)); esc=mat("escuro",(.03,.03,.03)); vid=mat("vidro",(.5,.6,.55)); pap=mat("papel",(.5,.47,.4)); az=mat("azulejo",(.4,.45,.42))
LX,LY,ALT,ESP=8.3,6.8,4.4,.34       # meia largura, meio fundo, altura do teto e espessura
def tubo(pts,n=6):
    vs=[];fs=[]
    for i,(p,r) in enumerate(pts):
        d=(V(pts[min(i+1,len(pts)-1)][0])-V(pts[max(i-1,0)][0])).normalized(); u=d.orthogonal().normalized(); w=d.cross(u)
        vs+=[V(p)+(u*cos(2*pi*k/n)+w*sin(2*pi*k/n))*r for k in range(n)]
        if i: fs+=[((i-1)*n+k,(i-1)*n+(k+1)%n,i*n+(k+1)%n,i*n+k) for k in range(n)]
    return vs,fs
class M:
    def __init__(s): s.v=[];s.f=[]
    def add(s,vf): i=len(s.v); s.v+=list(vf[0]); s.f+=[tuple(x+i for x in f) for f in vf[1]]
def fim(nome,partes,liso=()):
    os_=[]
    for m,mt in partes:
        o=malha(nome,m.v,m.f,mt); ativo(o)
        O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.mesh.normals_make_consistent(inside=False) if mt is not folha else 0; O.uv.cube_project(cube_size=1.5); O.object.mode_set(mode="OBJECT")
        if mt in liso: O.object.shade_smooth()
        os_.append(o)
    ativo(os_[0]); [x.select_set(True) for x in os_]; O.object.join() if len(os_)>1 else 0; exportar(nome,[os_[0]]); print(nome,len(os_[0].data.polygons)); O.object.delete()
def cubo(c,s,r=(0,0,0),quebra=0.):
    from mathutils import Euler
    e=Euler(r).to_matrix(); vs=[V(c)+e@V((x*s[0]/2*(1+random.uniform(-quebra,quebra)),y*s[1]/2*(1+random.uniform(-quebra,quebra)),z*s[2]/2*(1+random.uniform(-quebra,quebra)))) for x in(-1,1) for y in(-1,1) for z in(-1,1)]
    return vs,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
# buraco irregular: raio por angulo. No Blender y e o oposto do z da Godot
random.seed(5); NB=46; BC=V((.4,.5))
def raio(a): return 2.5+.45*sin(a*2+.6)+.28*sin(a*5+1)
borda=[(lambda a,k:(BC.x+cos(a)*(raio(a)+k)*1.15,BC.y+sin(a)*(raio(a)+k)))(2*pi*i/NB,random.uniform(-.22,.22)) for i in range(NB)]
b=bmesh.new(); ext=[b.verts.new((x,y,ALT)) for x,y in((-LX,-LY),(LX,-LY),(LX,LY),(-LX,LY))]; inn=[b.verts.new((x,y,ALT)) for x,y in borda]
es=[b.edges.new((l[i],l[(i+1)%len(l)])) for l in(ext,inn) for i in range(len(l))]; bmesh.ops.triangle_fill(b,edges=es,use_beauty=True)
f0=[f for f in b.faces if (f.calc_center_median().xy-BC).length>1.6 or 1]; r=bmesh.ops.extrude_face_region(b,geom=f0)
for v in [g for g in r["geom"] if isinstance(g,bmesh.types.BMVert)]:
    v.co.z+=ESP
    d=v.co.xy-BC
    if d.length<4.2: v.co.xy=BC+d*(1+random.uniform(.03,.13))      # quebra inclinada
bmesh.ops.recalc_face_normals(b,faces=b.faces); laje=M(); b.verts.index_update(); laje.add(([v.co.copy() for v in b.verts],[[v.index for v in f.verts] for f in b.faces])); b.free()
for x in(-5.3,5.9): laje.add(cubo((x,0,ALT-.2),(.34,2*LY,.42)))
for y in(-4.4,4.9): laje.add(cubo((0,y,ALT-.14),(2*LX,.28,.3)))
ferro=M()
for i in range(0,NB,2):
    a=2*pi*i/NB+random.uniform(-.05,.05); x,y=borda[i]; d=V((-cos(a),-sin(a),0)); l=random.uniform(.25,.95); q=random.uniform(.1,1.1); p=V((x,y,ALT+.12+.1*(i%4>1)))
    ferro.add(tubo([(p-d*.2,.011),(p+d*l*.4-V((0,0,q*.06)),.011),(p+d*l*.8-V((0,0,q*.3)),.011),(p+d*l-V((0,0,q*.62)),.011)],5))
for a,l in((.9,1.0),(3.6,.75),(5.2,1.3)):          # placas penduradas pelos ferros
    p=BC.to_3d()+V((cos(a)*raio(a)*1.07,sin(a)*raio(a)*.98,ALT-.30)); laje.add(cubo(p,(l,.75,.2),(random.uniform(.5,.9)*sin(a),-.7*cos(a),a),.22))
fim("sala_teto",[(laje,conc),(ferro,fer)])
# entulho sob o buraco
random.seed(11); t=M(); p=M(); n=30
h=lambda x,y:max(0,.75*(1-((x/2.5)**2+(y/2.0)**2)))+.12*noise.noise(V((x*1.3,y*1.3,4)))*max(0,1-((x/2.6)**2+(y/2.1)**2))
t.add(([V((x,y,h(x,y)-.02)) for j in range(n+1) for i in range(n+1) for x,y in[(-2.6+5.2*i/n,-2.1+4.2*j/n)]],[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(n) for i in range(n)]))
for i in range(70):
    a=random.uniform(0,2*pi); r=random.random()**.6; x,y=cos(a)*2.45*r,sin(a)*1.95*r; s=random.choice((.14,.2,.28,.4,.6,.85))*(1.15-r*.55); p.add(cubo((x,y,h(x,y)+s*.12),(s,s*random.uniform(.6,1),s*random.uniform(.25,.55)),(random.uniform(-.5,.5),random.uniform(-.5,.5),random.uniform(0,3)),.2))
p.add(cubo((-.5,.2,.98),(1.9,1.25,.22),(.38,-.42,.5),.12)); p.add(cubo((1.0,-.6,.72),(1.4,.9,.2),(-.5,.35,1.2),.15)); p.add(cubo((.5,.9,.62),(.34,1.9,.36),(.35,.2,.7),.06))
v=M()
for i in range(12):
    a=random.uniform(0,6.28); c=V((random.uniform(-1.4,1.4),random.uniform(-1,1),.6)); d=V((cos(a),sin(a),random.uniform(.2,1.2))); v.add(tubo([(c,.012),(c+d*.4,.012),(c+d*.7+V((0,0,-.12)),.012),(c+d*.9+V((0,0,-.35)),.012)],5))
fim("sala_entulho",[(t,terra),(p,conc),(v,fer)],(terra,))
# raizes que descem do buraco
random.seed(8); z=M(); fo=M()
def folhinha(p,d,s,m):
    d=V(d).normalized(); u=d.orthogonal().normalized(); u=(u*random.uniform(-1,1)+d.cross(u)*random.uniform(-1,1)).normalized(); w=d.cross(u); c=V(p)
    m.add(([c,c+d*s*.35+u*s*.42,c+d*s*.62+u*s*.22+w*s*.06,c+d*s*1.1+w*s*.02,c+d*s*.62-u*s*.22+w*s*.06,c+d*s*.35-u*s*.42],[(0,1,2,3,4,5)]))
for i in range(19):
    a=2*pi*i/19+random.uniform(-.12,.12); R=raio(a)*1.02; c=BC.to_3d()+V((cos(a)*R*1.12,sin(a)*R,ALT+.42)); L=random.choice((1.1,1.6,2.3,3.1,4.3)); q=random.uniform(.022,.06); pts=[]
    fora=V((cos(a),sin(a),0)); pts.append((c+fora*.9,q*1.2)); pts.append((c+fora*.15,q*1.1))
    for k in range(1,11):
        s=k/10; pts.append((c-fora*(.18+.10*sin(s*3))+V((sin(i*3+s*7)*.13*s,cos(i*2+s*6)*.13*s,-L*s)),q*(1-.8*s)))
    z.add(tubo(pts,6))
    for k in range(3,11,2):
        g=V((random.uniform(-1,1),random.uniform(-1,1),-1.1)); z.add(tubo([(pts[k][0],q*.35),(pts[k][0]+g*.16,q*.22),(pts[k][0]+g*.3+V((0,0,-.12)),.003)],4))
    if i%2:
        for k in range(int(L*26)):
            s=random.random(); j=2+int(s*8.9); j=min(j,10); w=pts[j][0].lerp(pts[min(j+1,11)][0],random.random()); folhinha(w,(random.uniform(-1,1),random.uniform(-1,1),-.7),random.uniform(.06,.13),fo)
fim("sala_raizes",[(z,casca),(fo,folha)],(casca,))
# hera colada na parede: plano xz, parede em y=0, virada para -y
for k in range(2):
    random.seed(30+k); z=M(); fo=M()
    for i in range(11):
        x=random.uniform(-1.3,1.3); y=0. if i%3 else 4.2; sobe=1 if i%3 else -1; d=random.uniform(-.35,.35); pts=[]; L=random.uniform(1.4,3.9)
        for s in range(15): pts.append((V((x+d*s/3+.13*sin(s*.9+i),-.025,y+sobe*L*s/14)),.016*(1-s/16)))
        z.add(tubo(pts,4))
        for s in range(int(L*62)):
            j=min(13,int(random.random()**.8*14)); c=pts[j][0].lerp(pts[j+1][0],random.random())+V((random.gauss(0,.15),-random.uniform(.01,.07),random.gauss(0,.07))); an=random.uniform(-2.4,-.7)
            dd=V((cos(an),-random.uniform(.05,.5),sin(an))); tam=random.uniform(.07,.15); u=dd.cross(V((0,-1,0))).normalized(); w=V((0,-1,0))
            fo.add(([c,c+dd*tam*.25+u*tam*.55,c+dd*tam*.6+u*tam*.25+w*tam*.1,c+dd*tam*1.1,c+dd*tam*.6-u*tam*.25+w*tam*.1,c+dd*tam*.25-u*tam*.55],[(0,1,2,3,4,5)]))
    fim(f"sala_hera{k+1}",[(z,casca),(fo,folha)],(casca,))
# bancada de laboratorio com vidraria
random.seed(2); e=M(); a=M(); g=M(); q=M()
a.add(cubo((0,0,.91),(2.4,.86,.06))); e.add(cubo((0,0,.05),(2.2,.7,.1)))
for x in(-.78,0,.78):
    e.add(cubo((x,0,.48),(.76,.74,.8)))
    for zz in(.27,.52,.77):
        for s in(-1,1): q.add(cubo((x,s*.38,zz),(.70,.02,.22))); e.add(cubo((x,s*.40,zz+.04),(.18,.03,.02)))
def frasco(x,y,r,h):
    N=14; pr=[(r,0),(r,h*.5),(r*.35,h*.78),(r*.35,h),(r*.42,h)]; vs=[];fs=[]
    for i,(rr,zz) in enumerate(pr):
        vs+=[V((x+cos(2*pi*j/N)*rr,y+sin(2*pi*j/N)*rr,.94+zz)) for j in range(N)]
        if i: fs+=[((i-1)*N+j,(i-1)*N+(j+1)%N,i*N+(j+1)%N,i*N+j) for j in range(N)]
    g.add((vs,fs))
for x,y,r,h_ in((-.9,.1,.07,.22),(-.72,-.12,.05,.17),(-.5,.18,.09,.28),(.35,.15,.06,.2),(.52,-.05,.05,.26)): frasco(x,y,r,h_)
pl=M(); [pl.add(cubo((.85+random.uniform(-.2,.2),random.uniform(-.2,.2),.945+i*.003),(.21,.29,.002),(0,0,random.choice((0,1.57))+random.uniform(-.25,.25)))) for i in range(4)]
e.add(cubo((.05,.05,1.04),(.16,.22,.03))); e.add(cubo((.05,.14,1.16),(.04,.04,.3))); e.add(cubo((.05,.03,1.28),(.07,.2,.07),(.5,0,0)))   # microscopio
fim("Bancada",[(q,fer),(e,esc),(a,az),(g,vid),(pl,pap)])
