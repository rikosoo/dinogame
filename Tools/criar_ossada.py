"""Esqueleto de um gigante, meio enterrado, grande o bastante para andar entre as costelas. Uso: python criar_ossada.py"""
import sys, os, random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
limpar(); random.seed(4); osso=mat("osso",(.55,.48,.36)); VS=[];FS=[]
def tubo(pts,n=8,no=.0):
    """pts: (posicao, raio); no: engrossa as pontas, como um osso"""
    i0=len(VS)
    for i,(p,r) in enumerate(pts):
        a,b=V(pts[max(i-1,0)][0]),V(pts[min(i+1,len(pts)-1)][0]); d=(b-a).normalized(); u=d.cross(V((.3,.1,1))).normalized(); w=d.cross(u); t=i/(len(pts)-1); r=r*(1+no*(abs(2*t-1)**6))
        for k in range(n): VS.append(V(p)+(u*cos(2*pi*k/n)+w*sin(2*pi*k/n))*r*(1+.10*noise.noise(V(p)*3+V((k,0,0)))))
        if i: FS.extend((i0+(i-1)*n+k,i0+(i-1)*n+(k+1)%n,i0+i*n+(k+1)%n,i0+i*n+k) for k in range(n))
    FS.append(tuple(range(i0+n-1,i0-1,-1))); FS.append(tuple(range(len(VS)-n,len(VS))))
def curva(p,r0,r1,n=14):
    q=[]
    for i in range(n+1):
        t=i/n; k=len(p)-1; P=[V(x) for x in p]
        while len(P)>1: P=[P[j].lerp(P[j+1],t) for j in range(len(P)-1)]
        q.append((P[0],r0+(r1-r0)*t))
    return q
# coluna: cabeca em -Y, cauda em +Y
def esp(y):
    if y<-3: t=(-3-y)/8; return V((1.4*t*t,y,2.7*(1-t)**1.3+.25))
    if y>3.5: t=(y-3.5)/9; return V((-2.2*t*t,y,2.6*(1-min(1,t))**1.6+.12))
    return V((0,y,2.95-.02*y*y))
y=-10.6
while y<12.2:
    c=esp(y); g=.30 if -3<y<3.5 else max(.07,.28-.022*abs(y-(3.5 if y>0 else -3))); d=(esp(y+.1)-c).normalized()
    tubo([(c-d*g*.62,g*.95),(c-d*g*.2,g*.72),(c+d*g*.2,g*.72),(c+d*g*.62,g*.95)],10)
    if g>.12: tubo([(c+V((0,0,g*.5)),g*.30),(c+V((0,.12,g*2.3)),g*.16)],6); [tubo([(c,g*.26),(c+V((k*g*2.0,.05,g*.5)),g*.12)],6) for k in(-1,1)]
    y+=g*1.75
for i in range(11):         # costelas; algumas quebradas
    y=-2.7+i*.56; c=esp(y); w=1.75*sin(pi*(.22+.62*i/10)); 
    for k in(-1,1):
        q=curva([c+V((k*.2,0,.05)),c+V((k*w*1.5,.1,.25)),c+V((k*w*1.75,.25,-1.9)),V((k*w*.80,y+.45,-.25))],.115,.05,16)
        if (i,k) in((3,1),(4,1),(8,-1)): q=q[:random.randint(7,10)]
        tubo(q,8)
for k in(-1,1):            # bacia, coxas e bracos caidos
    tubo(curva([(k*.3,3.2,2.7),(k*1.1,3.6,2.9),(k*1.2,4.6,2.0)],.26,.14),8); tubo(curva([(k*.9,3.9,2.0),(k*2.0,4.4,1.0),(k*(2.6+.5*k),6.0,.10)],.26,.22),10,.5); tubo(curva([(k*2.9,6.0,.12),(k*3.3,7.2,.2),(k*2.7,8.5,.05)],.18,.15),10,.5)
    tubo(curva([(k*1.5,-2.6,1.9),(k*2.1,-2.3,1.2),(k*2.7,-3.4,.05)],.20,.18),10,.5); tubo(curva([(k*2.8,-3.5,.1),(k*3.0,-4.6,.12),(k*2.5,-5.5,.05)],.13,.11),10,.5)
# cranio com orbitas: ossos em arco
H=V((1.32,-11.0,.35))
for k in(-1,1):
    tubo(curva([H+V((k*.30,.35,.35)),H+V((k*.52,-.3,.75)),H+V((k*.36,-1.0,.62)),H+V((k*.12,-1.75,.16))],.12,.07),8); tubo(curva([H+V((k*.32,.35,.30)),H+V((k*.56,-.4,.10)),H+V((k*.40,-1.2,.02)),H+V((k*.10,-1.85,.02))],.10,.06),8)
    tubo(curva([H+V((k*.46,-.35,.62)),H+V((k*.54,-.42,.3)),H+V((k*.46,-.45,.08))],.06,.05),6); tubo(curva([H+V((k*.40,-.85,.58)),H+V((k*.46,-.9,.3)),H+V((k*.38,-.95,.05))],.055,.05),6)
    tubo(curva([H+V((k*.42,.3,-.05)),H+V((k*.62,-.5,-.30)),H+V((k*.10,-1.75,-.22))],.09,.06),8)
    for j in range(9): t=j/8; p=H+V((k*(.42-.32*t),-.75-1.05*t,.0)); tubo([(p,.030),(p-V((0,0,.17)),.008)],5)
tubo(curva([H+V((0,.4,.45)),H+V((0,-.4,.85)),H+V((0,-1.1,.62)),H+V((0,-1.8,.18))],.17,.08),8)
o=malha("ossada",VS,FS,osso); ativo(o); O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.mesh.normals_make_consistent(inside=False); O.uv.cube_project(cube_size=1.5); O.object.mode_set(mode="OBJECT"); O.object.shade_smooth()
salvar("ossada"); exportar("ossada",[o]); print("ossada",len(o.data.polygons),[round(v,1) for v in o.dimensions])
