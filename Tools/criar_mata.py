"""Arvores, samambaia, capim, pedra, tronco caido e torre de radio. Uso: python criar_mata.py"""
import sys, os, random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
limpar(); casca=mat("casca",(.07,.05,.04)); folha=mat("folhagem",(.03,.05,.03)); cap=mat("capim",(.08,.10,.05)); pedra=mat("pedra",(.15,.15,.14)); fer=mat("metal",(.2,.2,.2)); verm=mat("luz_vermelha",(1,.05,.02))
def tubo(pts,n=7):
    vs=[];fs=[]
    for i,(p,r) in enumerate(pts):
        d=(V(pts[min(i+1,len(pts)-1)][0])-V(pts[max(i-1,0)][0])).normalized(); u=d.orthogonal().normalized(); w=d.cross(u)
        vs+=[V(p)+(u*cos(2*pi*k/n)+w*sin(2*pi*k/n))*r for k in range(n)]
        if i: fs+=[((i-1)*n+k,(i-1)*n+(k+1)%n,i*n+(k+1)%n,i*n+k) for k in range(n)]
    return vs,fs
class M:
    def __init__(s): s.v=[];s.f=[]
    def add(s,vf): i=len(s.v); s.v+=list(vf[0]); s.f+=[tuple(x+i for x in f) for f in vf[1]]
def fim(nome,partes):
    os_=[]
    for m,mt in partes:
        o=malha(nome,m.v,m.f,mt); ativo(o); O.object.shade_smooth(); O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.uv.cube_project(cube_size=2); O.object.mode_set(mode="OBJECT"); os_.append(o)
    ativo(os_[0]); [x.select_set(True) for x in os_]; O.object.join() if len(os_)>1 else 0; exportar(nome,[os_[0]]); print(nome,len(os_[0].data.polygons)); os_[0].location.x=len(bpy.data.objects)*6
def lamina(p,d,l,w,queda):
    """ramo achatado e recortado que cai na ponta"""
    p,d=V(p),V(d).normalized(); lado=d.cross(V((0,0,1))).normalized(); vs=[p]; fs=[]; n=9
    for i in range(1,n+1):
        t=i/n; c=p+d*l*t+V((0,0,-queda*t*t)); a=w*(1-t)**.7*(1.35 if i%2 else .38); vs+=[c-lado*a+V((0,0,-.12*w)),c+V((0,0,.05*w)),c+lado*a+V((0,0,-.12*w))]
    fs=[(0,1,2),(0,2,3)]
    for i in range(n-1): a=1+i*3; fs+=[(a,a+3,a+4,a+1),(a+1,a+4,a+5,a+2)]
    return vs,fs
for k,(h,viva) in enumerate(((13,1),(17,1),(11,0))):
    random.seed(20+k); t=M(); f=M(); eixo=[(V((sin(i*.9+k)*.16*i/4,cos(i*1.3+k)*.16*i/4,h*i/8-.4)),.30*(1-i/8)**.8*h/13+.02) for i in range(9)]; t.add(tubo(eixo,8))
    em=lambda z:next(a[0].lerp(b[0],(z-a[0].z)/(b[0].z-a[0].z)) for a,b in zip(eixo,eixo[1:]) if z<=b[0].z+1e-3)
    for i in range(5): a=i*1.26+k; t.add(tubo([(V((cos(a)*.1,sin(a)*.1,.5)),.13),(V((cos(a)*.45,sin(a)*.45,.08)),.09),(V((cos(a)*.95,sin(a)*.95,-.12)),.03)],5))
    if viva:
        for i in range(10): a=random.uniform(0,6.28); z=random.uniform(2,h*.4); c=em(z); t.add(tubo([(c,.045),(c+V((cos(a),sin(a),-.1))*random.uniform(.5,1.3),.008)],4))
        for i in range(17):
            z=h*.30+(h*.66)*i/16; R=(1-i/17.5)*h*.21+.25; n=12
            for j in range(n): a=2*pi*(j+.5*(i%2))/n+random.uniform(-.2,.2); f.add(lamina(em(z),(cos(a),sin(a),.12),R*random.uniform(.7,1.12),R*.17,R*random.uniform(.3,.5)))
    else:
        for i in range(17):
            a=random.uniform(0,6.28); z=random.uniform(3,h*.95); c=em(min(z,h-.5)); l=random.uniform(.8,2.6)*(1.2-z/h); d=V((cos(a),sin(a),random.uniform(.1,.6))); p=c+d*l; t.add(tubo([(c,.07),(c+d*l*.5+V((0,0,-.1)),.045),(p,.014)],5))
            for _ in range(2): b=a+random.uniform(-1,1); t.add(tubo([(c+d*l*.6,.025),(c+d*l*.6+V((cos(b),sin(b),.4))*l*.45,.006)],4))
    fim(f"arvore{k+1}",[(t,casca)]+([(f,folha)] if viva else []))
random.seed(3); f=M()
for i in range(13):
    a=i*2*pi/13+random.uniform(-.2,.2); l=random.uniform(.6,1.0); d=V((cos(a),sin(a),0)); N=17; e=[d*l*t+V((0,0,.60*sin(t*2.4)*l)) for t in[j/N for j in range(N+1)]]
    for j in range(2,N):
        w=.20*l*sin(pi*(j/N)**.7)+.012; g=(e[j+1]-e[j-1])*.21
        for s in(1,-1): lado=V((-d.y,d.x,0))*s; q=[e[j]-g,e[j]+g,e[j]+lado*w*.6+g*1.5-V((0,0,.02)),e[j]+lado*w+d*.05-V((0,0,.06)),e[j]+lado*w*.55-g*.4-V((0,0,.02))]; f.add((q,[(0,1,2,3,4)] if s>0 else [(4,3,2,1,0)]))
fim("samambaia",[(f,folha)])
g=M()
for i in range(22):
    a=random.uniform(0,6.28); r=random.uniform(0,.28); p=V((cos(a)*r,sin(a)*r,-.03)); b=random.uniform(0,6.28); w=V((cos(b),sin(b),0))*.013; h=random.uniform(.35,.85); q=V((cos(a),sin(a),0))*h*random.uniform(.15,.5); g.add(([p-w,p+w,p+w*.7+q*.35+V((0,0,h*.6)),p-w*.7+q*.35+V((0,0,h*.6)),p+q+V((0,0,h))],[(0,1,2,3),(3,2,4)]))
fim("capim",[(g,cap)])
def rocha(nome,s,sem):
    O.mesh.primitive_ico_sphere_add(subdivisions=4,radius=1); o=bpy.context.object
    for v in o.data.vertices: q=v.co*1.1+V((sem,0,0)); v.co=V((v.co.x*s[0],v.co.y*s[1],v.co.z*s[2]))*(1+.45*noise.noise(q)+.16*noise.noise(q*3)+.05*noise.noise(q*9))
    m=M(); m.v=[v.co.copy() for v in o.data.vertices]; m.f=[tuple(p.vertices) for p in o.data.polygons]; bpy.data.objects.remove(o); fim(nome,[(m,pedra)])
rocha("pedra1",(1.0,.8,.7),3); rocha("pedra2",(1.7,1.2,1.3),9)
t=M(); t.add(tubo([(V((-3.4,0,.34)),.40),(V((-1,.06,.36)),.36),(V((1.5,-.04,.33)),.31),(V((3.6,.1,.30)),.25)],10)); [t.add(tubo([(V((x,0,.4)),.07),(V((x+.3,y,1.0)),.02)],5)) for x,y in((-1.5,.6),(.4,-.7),(2.2,.5))]; fim("tronco",[(t,casca)])
m=M(); v=M(); H=24; L=.75
q=lambda i,z:V((L*(1-z/H*.72)*(1 if i in(0,3) else -1),L*(1-z/H*.72)*(1 if i<2 else -1),z))
for i in range(4):
    m.add(tubo([(q(i,-.3),.055),(q(i,H),.03)],5))
    for j in range(15): a,b=H*j/15,H*(j+1)/15; m.add(tubo([(q(i,a),.022),(q((i+1)%4,b),.022)],4)); m.add(tubo([(q(i,b),.022),(q((i+1)%4,b),.022)],4))
m.add(tubo([(V((0,0,H)),.04),(V((0,0,H+4)),.015)],5)); v.add(tubo([(V((0,0,H+3.9)),.05),(V((0,0,H+4.0)),.16),(V((0,0,H+4.2)),.16),(V((0,0,H+4.3)),.04)],8)); fim("torre",[(m,fer),(v,verm)])
# laje do mirante: rocha em camadas, topo quase plano em z=0, comprida em Y
vs=[];fs=[]; N=30; cam=11
for c in range(cam+1):
    rec=1-.045*c-(.05 if c%2 else 0)
    for k in range(N):
        a=2*pi*k/N; r=1+.10*noise.noise(V((cos(a)*2.2,sin(a)*2.2,c*.35)))+.05*noise.noise(V((cos(a)*7,sin(a)*7,c)))
        vs.append(V((cos(a)*4.6*r*rec,sin(a)*7.5*r*rec,-c*.55+.05*noise.noise(V((cos(a)*3,sin(a)*3,c*2)))*(c>0))))
for c in range(cam): fs+=[(c*N+k,c*N+(k+1)%N,(c+1)*N+(k+1)%N,(c+1)*N+k) for k in range(N)]
m=M(); m.v=vs+[V((0,0,.02))]; m.f=[f[::-1] for f in fs]+[(k,(k+1)%N,len(vs)) for k in range(N)]; fim("mirante",[(m,pedra)])
salvar("mata")
