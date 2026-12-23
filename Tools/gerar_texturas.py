"""Gera as texturas do jogo (cor + normal). Uso: python gerar_texturas.py"""
import numpy as np, os
from PIL import Image
from scipy.ndimage import gaussian_filter
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../jogo/texturas")
N=1024; rng=np.random.default_rng(7)
def noise(s):
    n=gaussian_filter(rng.standard_normal((N,N)),s,mode="wrap"); return (n-n.mean())/n.std()
def fbm(s,o=5): return sum(noise(max(s/2**i,.5))*.5**i for i in range(o))/1.6
def sm(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a*(1-t[...,None])+np.array(b)*t[...,None]
def save(name,col,h,k):
    Image.fromarray((np.clip(col,0,1)*255).astype("uint8")).save(f"{OUT}/{name}.png")
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; dy=(np.roll(h,1,0)-np.roll(h,-1,0))*k
    n=np.stack([-dx,-dy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    Image.fromarray(((n*.5+.5)*255).astype("uint8")).save(f"{OUT}/{name}_n.png")
def flat(c,v,a): return np.array(c)*(1+a*v[...,None])
Y,X=np.mgrid[0:N,0:N]
# concreto com manchas de umidade e rachaduras
f=fbm(60); g=noise(1); stain=sm(fbm(90),.3,1.5)
crack=1-sm(np.abs(fbm(110)),0,.025); crack*=sm(noise(80),.2,.8)
c=mix(flat([.42,.42,.38],f*.5+g*.25,.22),[.16,.14,.10],stain*.75); c=mix(c,[.05,.05,.04],crack)
save("concreto",c,f*.4+g*.15-crack*2,.9)
# azulejo sujo, 8x8
T=N//8; gx=np.minimum(X%T,T-X%T); gy=np.minimum(Y%T,T-Y%T); gr=1-sm(np.minimum(gx,gy).astype(float),2,5)
tone=rng.standard_normal((8,8)).repeat(T,0).repeat(T,1); dirt=sm(fbm(70),-.2,1.6)
c=mix(flat([.40,.45,.42],tone*.6+noise(1)*.15,.12),[.13,.11,.07],dirt*.8); c=mix(c,[.06,.06,.05],gr)
save("azulejo",c,-gr*3+noise(4)*.1,.9)
# metal enferrujado
r=sm(fbm(45),-.1,1.0); c=mix(flat([.30,.33,.33],noise(1)*.4+fbm(20)*.4,.15),[.30,.13,.05],r)
c*=(1+noise(2)*.12*r)[...,None]; save("metal",c,r*(1+noise(2)*.5),.9)
# pele palida, com veias e poros
f=fbm(50); v=1-sm(np.abs(fbm(45,3)),0,.10); p=noise(2.2)
c=mix(flat([.66,.58,.52],f*.6+p*.25,.13),[.42,.22,.24],v*.55); c=mix(c,[.30,.22,.20],sm(fbm(80),.6,1.9)*.6)
save("pele",c,p*.5+noise(7)*.8+v*.8,.8)
# carne/ninho
f=fbm(30); w=np.abs(fbm(35,4)); c=mix(flat([.30,.09,.07],f,.35),[.07,.02,.02],sm(w,.3,1.4)); save("carne",c,-w*2+noise(3)*.3,1.2)
# chao de mata: terra umida com musgo
f=fbm(35); m=sm(fbm(55),-.5,.8)*(.7+.3*sm(noise(3),-1,1)); c=mix(flat([.20,.15,.10],f*.6+noise(1.5)*.4,.25),[.13,.18,.07],m); save("mato",c,noise(2)*.8+f*.6+m,.9)
# manchas: quatro ruidos independentes (umidade, musgo, descascado, fino) para o material envelhecido
ch=[np.clip(.5+n*.22,0,1) for n in (fbm(70),fbm(38),fbm(90,6),fbm(9,3))]
Image.fromarray((np.stack(ch,-1)*255).astype("uint8"),"RGBA").save(f"{OUT}/manchas.png")

# madeira: tabuas gastas, com veios e mofo
rng=np.random.default_rng(31); W=N//6; tab=(X//W); fresta=1-sm(np.minimum(X%W,W-X%W).astype(float),1,4); veio=gaussian_filter(rng.standard_normal((N,N)),(42,1.3),mode="wrap"); veio/=veio.std(); tom=rng.standard_normal(6)[np.clip(tab,0,5)]
c=mix(flat([.27,.19,.12],tom*.5+veio*.55+noise(1)*.12,.30),[.10,.12,.07],sm(fbm(70),.2,1.7)*.7); c=mix(c,[.03,.025,.02],fresta)
save("madeira",c,veio*.35-fresta*3+tom*.2,.9)
