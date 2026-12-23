"""Sintetiza todos os sons. Uso: python gerar_sons.py (precisa do espeak-ng para as vozes)"""
import numpy as np, os, subprocess, tempfile
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, resample
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../jogo/sons")
R=44100; rng=np.random.default_rng(3)
def t(d): return np.arange(int(R*d))/R
def nz(d): return rng.standard_normal(int(R*d))
def bp(x,a,b): return sosfilt(butter(2,[a,b],"band",fs=R,output="sos"),x)
def lp(x,a): return sosfilt(butter(2,a,"low",fs=R,output="sos"),x)
def env(d,a,k): x=t(d); return np.minimum(x/a,1)*np.exp(-x*k)
def rev(x,d=1.6,m=.35):
    ir=nz(d)*np.exp(-t(d)*4.5); ir=lp(ir,3500); n=len(x)+len(ir)
    w=np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(ir,n),n); w/=np.abs(w).max()+1e-9
    o=np.zeros(n); o[:len(x)]=x/(np.abs(x).max()+1e-9); return o+w*m
def loop(x,f=1.0):
    n=int(R*f); k=np.linspace(0,1,n); y=x[:-n].copy(); y[:n]=y[:n]*np.sqrt(k)+x[-n:]*np.sqrt(1-k); return y
def save(n,x,g=.8,tail=True):
    x=x/(np.abs(x).max()+1e-9)*g
    if tail: x[-800:]*=np.linspace(1,0,800)
    wavfile.write(f"{OUT}/{n}.wav",R,(x*32767).astype("int16"))
def tone(freq): return np.sin(2*np.pi*np.cumsum(freq)/R)
for i in range(4):
    save(f"passo{i+1}",rev(lp(nz(.22),500+i*90)*env(.22,.003,32)+bp(nz(.22),1800,5000)*env(.22,.002,60)*.25,.5,.12),.6)
for i in range(3):
    d=.4; save(f"garra{i+1}",rev(tone(70-60*t(d))*env(d,.003,14)*1.2+bp(nz(d),2500,7000)*env(d,.001,55)+np.roll(bp(nz(d),3000,8000)*env(d,.001,70),1800)*.6,.8,.2),.8)
d=.32; save("manivela",sum(np.roll(bp(nz(d),1200+400*i,4500)*env(d,.001,90),int(i*.075*R)) for i in range(4)),.6)
d=1.3; f=260+90*np.sin(t(d)*5)+40*np.sin(t(d)*23); save("porta",rev(np.tanh(3*tone(f))*(.5+.5*np.sign(tone(f*.11)))*np.sin(np.pi*t(d)/d)*.4+lp(nz(d),300)*.6*env(d,.02,3)),.6)
save("item",rev(sum(tone(np.full(len(t(.5)),q))*env(.5,.001,12) for q in(1310,1987,2730)),.6,.2),.4)
save("clique",bp(nz(.05),1500,6000)*env(.05,.001,120),.5)
x=t(6); save("gerador_loop",loop(sum(np.sin(2*np.pi*30*k*x+k)/k for k in range(1,14))*(1+.25*np.sin(2*np.pi*7.5*x))+lp(nz(6),900)*.8),.7,False)
d=4; k=np.clip(t(d)/d,0,1); save("gerador_liga",np.tanh(2*tone(18+42*k**.6))*(.3+.7*k)+lp(nz(d),700)*.5*k+bp(nz(d),200,2000)*(tone(np.full(len(k),3.0))>.8)*(1-k)*1.5,.85)
x=t(24); save("ambiente_loop",loop(np.sin(2*np.pi*36.7*x)*(.7+.3*np.sin(2*np.pi*x/11))+np.sin(2*np.pi*38.1*x)*.7+lp(nz(24),170)*2.2+bp(nz(24),500,900)*.10*(1+np.sin(2*np.pi*x/8)),2),.55,False)
x=t(12); save("perseguicao_loop",loop(np.tanh(2*sum(np.sin(2*np.pi*q*x+2*np.sin(x*3+q)) for q in(55,58.3,82.4,87.6)))*.4+tone(48*np.exp(-6*(x%.5))+30)*np.exp(-7*(x%.5))*1.6+bp(nz(12),2500,5000)*.12),.7,False)
d=2.0; x=t(d); f=np.interp(x,[0,.12,.5,1.3,2],[500,1500,1150,800,280])*(1+.06*np.sin(2*np.pi*31*x)+.02*lp(nz(d),80)*8)
save("grito",rev(np.tanh(4*(tone(f)+.7*tone(f*1.53)+.5*tone(f*.5)+bp(nz(d),900,5000)*.9))*env(d,.03,1.1)),.95)
d=1.8; x=t(d); q=np.maximum(0,np.sin(2*np.pi*np.cumsum(np.interp(x,[0,d],[19,8]))/R))**14
save("estalo",rev(bp(q*nz(d),500,2600)*np.sin(np.pi*x/d)),.7)
d=2.2; x=t(d); save("respiro",rev(bp(nz(d),250,1500)*np.sin(np.pi*np.clip(x/1.0,0,1))**2+bp(nz(d),180,800)*np.sin(np.pi*np.clip((x-1.1)/1.1,0,1))**2,1,.15),.6)
d=.9; x=t(d); hb=lambda s:tone(62*np.exp(-5*np.maximum(x-s,0))+28)*np.exp(-15*np.maximum(x-s,0))*(x>=s); save("coracao",hb(0)+.75*hb(.24),.85)
d=1.1; save("impacto",rev(tone(90*np.exp(-6*t(d))+25)*env(d,.002,5)+lp(nz(d),900)*env(d,.002,16)),.95)
d=5; x=t(d); save("elevador",np.tanh(tone(np.interp(x,[0,1,4,5],[30,85,85,35]))*2)*.5+bp(nz(d),200,1200)*.25+bp(nz(d),1500,4000)*(np.sin(2*np.pi*3.3*x)>.97)*.6,.7)
def fala(txt,pitch,speed,voz="pt-br"):
    p=tempfile.mktemp(".wav"); subprocess.run(["espeak-ng","-v",voz,"-p",str(pitch),"-s",str(speed),"-w",p,txt],check=True)
    r,a=wavfile.read(p); a=a/32768; return resample(a,int(len(a)*R/r))
def radio(a): 
    a=np.pad(a,(int(.3*R),int(.4*R))); a=np.tanh(bp(a/np.abs(a).max(),450,2600)*5); return a+bp(nz(len(a)/R+.01)[:len(a)],600,4000)*.13
save("radio_socorro",radio(fala("Socorro. Tem alguém aí? Eu estou aqui embaixo.",35,115)),.7)
# a imitacao: a mesma frase, mais grave, com o rosnado da criatura por baixo
a=fala("Socorro. Tem alguém aí? Eu estou aqui embaixo.",35,115); a=resample(a,int(len(a)*1.22)); x=np.arange(len(a))/R
e=lp(np.abs(a),12); a=a*(.72+.28*np.sign(np.sin(2*np.pi*27*x)))+.35*np.roll(a,int(.021*R))+bp(rng.standard_normal(len(a)),300,1800)*e*.5
save("voz_imitada",rev(lp(a,3200),2.2,.5),.85)

# ---- noite na mata ----
x=t(20); g=sum(np.sin(2*np.pi*q*x)*np.maximum(0,np.sin(2*np.pi*r*x+q))**6*(.5+.5*np.sin(2*np.pi*x*k/20+q))*a for q,r,k,a in((4150,14,1,.5),(4620,17,2,.35),(3380,3.1,3,.4),(2750,1.3,1,.25),(5200,23,2,.2)))
save("insetos_loop",loop(g+bp(nz(20),3000,7000)*.05,1),.35,False)
x=t(24); save("vento_loop",loop(bp(nz(24),90,420)*(1.2+np.sin(2*np.pi*x/12)+.5*np.sin(2*np.pi*x/4.8))+bp(nz(24),1500,4500)*.10*(1+np.sin(2*np.pi*x/8)),2),.6,False)
d=1.5; x=t(d); save("pisada",rev(tone(52*np.exp(-4*x)+20)*env(d,.006,4)*1.5+lp(nz(d),220)*env(d,.004,7)*2.5+bp(nz(d),300,1800)*env(d,.03,9)*.25,1.4,.25),.95)
d=4.2; x=t(d); f=np.interp(x,[0,.35,1.6,3,4.2],[48,88,74,58,34])*(1+.05*lp(nz(d),25)*14)
r=np.tanh(3.5*(tone(f)+.8*tone(f*2.02)+.6*tone(f*3.1)+bp(nz(d),120,900)*2.2*(1+.6*np.sin(2*np.pi*21*x)))); save("rugido",rev((r+bp(nz(d),700,2600)*.5)*np.interp(x,[0,.3,2.6,4.2],[0,1,.75,0]),2.6,.6),.95)
d=1.1; x=t(d); f=np.interp(x,[0,.18,.5,1.1],[1500,2350,2050,900])*(1+.03*np.sin(2*np.pi*38*x)); save("assobio",rev((tone(f)+.35*tone(f*2.01)+bp(nz(d),1800,3200)*.25)*np.interp(x,[0,.05,.6,1.1],[0,1,.6,0]),2,.6),.7)
d=.7; x=t(d); save("rosnado",rev(bp(np.maximum(0,np.sin(2*np.pi*np.cumsum(np.interp(x,[0,d],[42,26]))/R))**8*nz(d),180,1500)*np.sin(np.pi*x/d),.8,.25),.7)
d=6; x=t(d); f=np.interp(x,[0,1,3,4.8,6],[62,96,118,92,58]); save("canto_gigante",rev((tone(f)+.5*tone(f*2)+.28*tone(f*3)+.12*tone(f*5.02))*np.sin(np.pi*x/d)**1.3,3.5,.8),.8)
d=1.6; x=t(d); q=sum(np.roll(bp(nz(d),700,2600)*env(d,.001,70),int(i*.085*R*(1-.02*i))) for i in range(11)); save("matraca",rev(q,1.8,.5),.7)
save("folhas",bp(nz(.9),1800,8000)*np.sin(np.pi*t(.9)/.9)*(1+lp(nz(.9),18)*12),.45)
save("radio_lia",radio(fala("Davi. Eu estou aqui embaixo. Vem me buscar.",62,112,"pt-br+f3")),.75)
