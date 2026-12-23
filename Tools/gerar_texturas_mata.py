"""Texturas da mata e da pele: folhico, casca de arvore, escamas e lua. Uso: python gerar_texturas_mata.py"""
import numpy as np, os
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../jogo/texturas"); N=1024; rng=np.random.default_rng(12)
def noise(s): n=gaussian_filter(rng.standard_normal((N,N)),s,mode="wrap"); return (n-n.mean())/n.std()
def fbm(s,o=5): return sum(noise(max(s/2**i,.5))*.5**i for i in range(o))/1.6
def sm(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a*(1-t[...,None])+np.array(b)*t[...,None]
def save(name,col,h,k):
    Image.fromarray((np.clip(col,0,1)*255).astype("uint8")).save(f"{OUT}/{name}.png")
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; dy=(np.roll(h,1,0)-np.roll(h,-1,0))*k
    n=np.stack([-dx,-dy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); Image.fromarray(((n*.5+.5)*255).astype("uint8")).save(f"{OUT}/{name}_n.png")
Y,X=np.mgrid[0:N,0:N].astype(float)
# folhico: milhares de folhas e gravetos empilhados sobre a terra
col=np.array([.13,.10,.07])*(1+.35*fbm(20)[...,None]+.2*noise(1.2)[...,None]); h=fbm(30)*1.5+noise(1.5)*.3
cores=np.array([[.34,.21,.10],[.27,.17,.09],[.42,.29,.14],[.22,.16,.10],[.30,.25,.12],[.19,.21,.10],[.38,.17,.08]])
def carimbo(cx,cy,m,altura,cor,var):
    iy=(np.arange(m.shape[0])+int(cy))%N; ix=(np.arange(m.shape[1])+int(cx))%N; g=np.ix_(iy,ix); a=m>0
    b=h[g]; b[a]=np.maximum(b[a]*.35,0)+altura[a]; h[g]=b; c=col[g]; c[a]=(cor*var[...,None])[a]; col[g]=c
for i in range(3600):
    g=rng.random()<.13; L=rng.uniform(26,64) if not g else rng.uniform(50,170); W=L*rng.uniform(.28,.5) if not g else rng.uniform(2.5,6); an=rng.uniform(0,np.pi*2); s=int(L)+4
    y,x=np.mgrid[-s//2:s//2,-s//2:s//2].astype(float); u=x*np.cos(an)+y*np.sin(an); v=-x*np.sin(an)+y*np.cos(an); t=u/(L/2)
    if g: m=(np.abs(t)<1)&(np.abs(v+np.sin(t*3)*2)<W/2); al=2.6*np.sqrt(np.clip(1-(2*(v+np.sin(t*3)*2)/W)**2,0,1))+1; cor=np.array([.17,.13,.09]); va=.8+.3*(v/W)
    else:
        w=W/2*np.clip(1-t**2,0,1)**.8*(1+.12*np.sin(t*14)); m=(np.abs(v)<w)&(np.abs(t)<1); nerv=np.exp(-(v/1.3)**2)+.35*np.exp(-((np.abs(v)*1.2-u*.9)%9-4.5)**2/1.2)
        al=1.6+t*rng.uniform(-1.6,1.6)+(v/max(W,1))*rng.uniform(-3,3)+.7*nerv; cor=cores[rng.integers(len(cores))]*rng.uniform(.6,1.2); va=.85+.35*nerv+.12*rng.standard_normal(x.shape)
    carimbo(rng.uniform(0,N),rng.uniform(0,N),m,al,cor,va)
save("folhico",col,gaussian_filter(h,.7,mode="wrap"),.75)
# casca: placas verticais com fissuras fundas
w=fbm(40)*26; ondas=np.zeros((N,N))
P=[]; nx=20
for i in range(nx):
    for j in range(7): P.append(((i+.5*(j%2)+rng.uniform(-.28,.28))*N/nx,(j+rng.uniform(-.35,.35))*N/7))
P=np.array(P); T=np.concatenate([P+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); K=np.array([1,.20]); q=np.stack([(X+w).ravel(),(Y+fbm(25)*20).ravel()],-1)*K
d,_=cKDTree(T*K).query(q,k=2); f=(d[:,1]-d[:,0]).reshape(N,N); pl=sm(f,1.5,11); fino=gaussian_filter(rng.standard_normal((N,N)),(9,1.0),mode="wrap"); fino/=fino.std()
c=mix(np.array([.06,.045,.035])*np.ones((N,N,1)),[.36,.29,.23],pl)*(1+.22*fino[...,None]+.18*fbm(50)[...,None]); liq=sm(fbm(45),.8,1.7)*pl; c=mix(c,[.36,.40,.31],liq*.7); mu=sm(fbm(60),.4,1.5); c=mix(c,[.13,.18,.07],mu*.75)
save("casca",c,pl*7+fino*.7*pl+mu*noise(2)*.8,.55)
# escamas: seixos de tamanhos variados, dobras e listras
P=rng.uniform(0,N,(5200,2)); 
for _ in range(4):                       # espalha por igual
    T=np.concatenate([P+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); d,i=cKDTree(T).query(P,k=7); P=(P+.25*(P[:,None]-T[i[:,1:]]).mean(1))%N
T=np.concatenate([P+[a*N,b*N] for a in(-1,0,1) for b in(-1,0,1)]); q=np.stack([(X+noise(14)*2.5).ravel(),(Y+noise(14)*2.5).ravel()],-1); d,i=cKDTree(T).query(q,k=2); f=(d[:,1]-d[:,0]).reshape(N,N); esc=sm(f,.4,5.5); tom=rng.standard_normal(len(P))[i[:,0]%len(P)].reshape(N,N)
dobra=1-sm(np.abs(fbm(70,3)),0,.12); c=np.ones((N,N,3))*.62*(1+.07*tom[...,None]+.10*noise(1)[...,None]); c=mix(c,[.17,.14,.12],(1-esc)*.6); c=mix(c,[.20,.17,.15],dobra*.6); li=sm(fbm(75),.35,.9); c=mix(c,[.22,.18,.15],li*.7); c=mix(c,[.74,.62,.44],sm(fbm(60),.9,1.8)*.5)
save("escamas",c,esc*3.2+noise(9)*1.2-dobra*4,.55)
# lua com mares e crateras
M=512; y,x=np.mgrid[-1:1:M*1j,-1:1:M*1j]; r=np.hypot(x,y); n=lambda s:(lambda a:(a-a.mean())/a.std())(gaussian_filter(rng.standard_normal((M,M)),s)); a=.88-.30*sm(n(38)+.5*n(16),.0,1.3)+.03*n(3)
for _ in range(150):
    cx,cy=rng.uniform(-.9,.9,2); R=rng.pareto(2.2)*.012+.010; R=min(R,.09); e=np.hypot(x-cx,y-cy)/R; a+=.10*np.exp(-((e-1)/.22)**2)-.07*(e<.9)+.05*np.exp(-(e/3)**2)*(rng.random()<.12)*2
a*=np.clip(1-r**2,0,1)**.18; Image.fromarray((np.clip(np.stack([a*.98,a,a*.96,(1-sm(r,.965,.995))],-1),0,1)*255).astype("uint8"),"RGBA").save(f"{OUT}/lua.png")
