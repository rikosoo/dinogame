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
r=np.tanh(3.5*(tone(f)+.8*tone(f*2.02)+.6*tone(f*3.1)+bp(nz(d),120,900)*2.2*(1+.6*np.sin(2*np.pi*21*x))));
d=1.1; x=t(d); f=np.interp(x,[0,.18,.5,1.1],[1500,2350,2050,900])*(1+.03*np.sin(2*np.pi*38*x)); save("assobio",rev((tone(f)+.35*tone(f*2.01)+bp(nz(d),1800,3200)*.25)*np.interp(x,[0,.05,.6,1.1],[0,1,.6,0]),2,.6),.7)
d=.7; x=t(d); save("rosnado",rev(bp(np.maximum(0,np.sin(2*np.pi*np.cumsum(np.interp(x,[0,d],[42,26]))/R))**8*nz(d),180,1500)*np.sin(np.pi*x/d),.8,.25),.7)
d=6; x=t(d); f=np.interp(x,[0,1,3,4.8,6],[62,96,118,92,58]); save("canto_gigante",rev((tone(f)+.5*tone(f*2)+.28*tone(f*3)+.12*tone(f*5.02))*np.sin(np.pi*x/d)**1.3,3.5,.8),.8)
d=1.6; x=t(d); q=sum(np.roll(bp(nz(d),700,2600)*env(d,.001,70),int(i*.085*R*(1-.02*i))) for i in range(11)); save("matraca",rev(q,1.8,.5),.7)
save("folhas",bp(nz(.9),1800,8000)*np.sin(np.pi*t(.9)/.9)*(1+lp(nz(.9),18)*12),.45)
save("radio_lia",radio(fala("Davi. Eu estou aqui embaixo. Vem me buscar.",62,112,"pt-br+f3")),.75)

# ---- vale ----
x=t(16); save("rio_loop",loop(bp(nz(16),300,1400)*(1+.35*lp(nz(16),1.5)*60)+bp(nz(16),1500,5000)*.35*(1+.5*lp(nz(16),4)*40),2),.5,False)
save("cachoeira_loop",loop(lp(nz(12),700)*3+bp(nz(12),700,6000)*.8,2),.6,False)
o=np.zeros(24*R)
for i in range(46):
    p=int(rng.uniform(0,22.5)*R); n=rng.integers(1,6); f0=rng.uniform(2100,4600); v=rng.uniform(.12,.7)
    for j in range(n): d=rng.uniform(.05,.16); y=t(d); c=tone(f0*(1+rng.uniform(-.15,.25)*y/d+.03*np.sin(2*np.pi*40*y)))*np.sin(np.pi*y/d)*v; q=p+int(j*.17*R); c=c[:max(0,len(o)-q)]; o[q:q+len(c)]+=c
save("passaros_loop",loop(rev(o,1.8,.5)[:len(o)],1),.5,False)
for i in range(2): d=.55; save(f"agua{i+1}",bp(nz(d),350+i*150,3200)*env(d,.02,7)+tone(np.interp(t(d),[0,d],[420,900]))*env(d,.05,16)*.12,.6)
d=3.2; y=t(d); f=np.interp(y,[0,.6,1.7,3.2],[190,265,300,215])*(1+.012*np.sin(2*np.pi*5.5*y)); save("canto_filhote",rev((tone(f)+.4*tone(f*2)+.15*tone(f*3))*np.sin(np.pi*y/d)**1.2,2.6,.7),.6)
# musica: piano lento e cordas em re maior
Rm=32000; B=60/54; L=72; esp=lambda n:440*2**((n-69)/12); MU=np.zeros((int((L+8)*Rm),2)); tm=lambda d:np.arange(int(d*Rm))/Rm
def somar(c,q,pan):
    i=int(q*B*Rm); c=c[:max(0,len(MU)-i)]; MU[i:i+len(c),0]+=c*(1-pan); MU[i:i+len(c),1]+=c*pan
def nota(q,n,v,pan): y=tm(5); f=esp(n); somar(sum(np.sin(2*np.pi*f*k*(1+.0004*k*k)*y)*np.exp(-y*(.9+.55*k))/k**1.5 for k in range(1,8))*np.minimum(y/.012,1)*v,q,pan)
def corda(q,dur,n,v,pan): d=dur*B+2.5; y=tm(d); ph=2*np.pi*np.cumsum(esp(n)*(1+.0025*np.sin(2*np.pi*4.6*y+n)))/Rm; somar(sum(np.sin(ph*k*(1+dt)+dt*900)/k**1.9 for k in range(1,7) for dt in(-.0016,0,.0019))*np.minimum(y/2.2,1)*np.minimum((d-y)/2.4,1)*v,q,pan)
AC=[(38,[62,66,69]),(35,[62,66,71]),(43,[62,67,71]),(33,[61,64,69]),(38,[66,69,74]),(42,[61,66,69]),(43,[62,67,74]),(33,[64,69,73]),(35,[62,66,71]),(43,[62,67,71]),(38,[62,66,69]),(33,[61,64,69]),(43,[62,67,71]),(33,[64,69,73]),(38,[62,66,69]),(38,[62,66,69])]
MEL=[(0,81),(2,78),(4,76),(5,78),(6,74),(8,79),(10,78),(11,76),(12,73),(16,81),(18,86),(20,85),(21,81),(22,78),(24,79),(26,83),(28,81),(32,78),(34,74),(36,76),(37,78),(38,79),(40,78),(42,74),(44,73),(46,76),(48,79),(50,78),(52,76),(54,73),(56,74)]
for i,(b,ac) in enumerate(AC):
    q=i*4; f=.25+.75*min(1,i/6); nota(q,b+12,.30,.45); corda(q,4,b+12,.045*f,.6)
    for j in range(6): nota(q+.5+j*.5,ac[j%3],.11+.03*(j==0),.35+.1*(j%3))
    for j,n in enumerate(ac): corda(q,4,n,.022*f,.3+.2*j)
for q,n in MEL: nota(q,n,.24,.55)
ir=rng.standard_normal((int(3.2*Rm),2))*np.exp(-tm(3.2)*1.7)[:,None]; n=len(MU)+len(ir); w=np.fft.irfft(np.fft.rfft(MU,n,axis=0)*np.fft.rfft(ir,n,axis=0),n,axis=0)[:len(MU)]; MU=MU+w/np.abs(w).max()*np.abs(MU).max()*.55; MU[-3*Rm:]*=np.linspace(1,0,3*Rm)[:,None]
wavfile.write(OUT+"/musica_vale.wav",Rm,(MU/np.abs(MU).max()*.8*32767).astype("int16"))

# ---- ferramentas ----
x=t(6); save("sinalizador_loop",loop(bp(nz(6),1800,9000)*(.8+.5*lp(nz(6),9)*30)+bp(nz(6),200,900)*.5+(np.abs(nz(6))>3.2)*nz(6)*.25,1),.5,False)
d=.5; save("sinalizador_acende",bp(nz(d),900,9000)*env(d,.03,5)+lp(nz(d),400)*env(d,.002,30)*4,.7)
d=.35; save("pedra_bate",bp(nz(d),700,5000)*env(d,.001,38)+tone(t(d)*0+520)*env(d,.001,45)*.5+lp(nz(d),300)*env(d,.002,22)*3,.8)
d=.9; save("curativo",bp(nz(d),900,5200)*(np.sin(2*np.pi*3.3*t(d))**2)*env(d,.05,1.5),.4)
d=.6; save("pagina",bp(nz(d),1400,8000)*np.exp(-((t(d)-.2)/.09)**2)+bp(nz(d),2500,9000)*np.exp(-((t(d)-.38)/.05)**2)*.6,.35)

# ---- lago ----
rng=np.random.default_rng(77)
d=3.4; x=t(d); f=np.interp(x,[0,.25,1.2,2.4,3.4],[38,66,58,47,30])*(1+.03*lp(nz(d),14)*14); pul=.45+.55*np.maximum(0,np.sin(2*np.pi*np.cumsum(np.interp(x,[0,d],[23,13]))/R))**2
save("bramido",rev(np.tanh(3*(tone(f)+.9*tone(f*2.01)+.5*tone(f*3.02)+.3*tone(f*4.97)+bp(nz(d),90,520)*1.8))*pul*np.interp(x,[0,.18,2.2,3.4],[0,1,.7,0])+bp(nz(d),500,1900)*.16*np.interp(x,[0,.3,2,3.4],[0,1,.4,0]),2.8,.65),.95)
d=2.2; x=t(d); g=sum(np.roll(tone(np.interp(x,[0,.12],[260+60*i,900+110*i]))*env(d,.004,34),int((.25+.11*i+.05*(i%3))*R)) for i in range(9))
save("mergulho",rev(lp(nz(d),520)*env(d,.02,4)*2.2+bp(nz(d),700,5200)*env(d,.05,3.2)*.9+g*.10,1.2,.25),.9)

# ---- lugares ----
rng=np.random.default_rng(91)
d=3.0; x=t(d); toca=((x%1.5)<.95)*np.minimum(1,(x%1.5)/.01)*np.minimum(1,np.maximum(0,.95-(x%1.5))/.02+((x%1.5)<.9)); mart=.5+.5*np.sign(np.sin(2*np.pi*21*x)); sino=sum(a*np.sin(2*np.pi*f*x) for f,a in((1210,1),(1518,.8),(2630,.35),(3390,.2)))
save("telefone_loop",sino*(.35+.65*lp(mart,120))*np.clip(toca,0,1),.6,False)
save("telefone_lia",radio(fala("Aqui é Lia Moura, da Gênesis. Saiam agora. Não esperem o aviso oficial. Ele não vem.",62,125,"pt-br+f3")),.75)

# ---- triceratops ----
rng=np.random.default_rng(117)
d=1.5; x=t(d); ar=bp(nz(d),160,1500)*(env(d,.02,7)+.8*np.interp(x,[0,.55,.60,.8,1.1,1.5],[0,0,1,.55,.1,0])); pul=.5+.5*np.maximum(0,np.sin(2*np.pi*31*x)); save("bufo",rev(np.tanh(2*ar/np.abs(ar).max())*pul+.5*tone(np.interp(x,[0,d],[74,48]))*np.abs(lp(np.abs(ar),20))/np.abs(ar).max()*2,1.0,.3),.8)
d=2.2; x=t(d); f=np.interp(x,[0,.2,.9,1.6,2.2],[72,128,118,92,64])*(1+.04*lp(nz(d),22)*18); save("brado",rev(np.tanh(2.6*(tone(f)+.8*tone(f*2.02)+.55*tone(f*3.01)+.35*tone(f*5.03)+bp(nz(d),200,1400)*.9))*np.interp(x,[0,.1,1.5,2.2],[0,1,.7,0]),2.0,.5),.9)

# ---- iara ----
rng=np.random.default_rng(131)
def sussurro(txt,vel=128):   # a mesma fala sem as cordas vocais, com um fio de voz por baixo
    a=fala(txt,66,vel,"pt-br+f2"); a=a/np.abs(a).max(); b=fala(txt,66,vel,"pt-br+whisperf"); b=b/np.abs(b).max(); n=max(len(a),len(b)); o=np.zeros(n); o[:len(b)]+=b; o[:len(a)]+=.55*lp(a,3400); return rev(o,.7,.10)
for n,f in dict(grita="Não grita. Eles estão perto.",quem="Quem é você?",solto="Vou soltar você. Sem luz. Faz o que eu fizer.",regra="Um estalo: pare. Dois: ande. Sem correr.",dormem="Estão dormindo. Abaixa, e não corre.",luz="A luz! Apaga.",quieto="Não se mexe.",abaixa="Abaixa. Devagar.",costas="Não dê as costas para eles!",volta="Vem. Antes que voltem.",bom="Você aprende rápido.").items(): save("iara_"+n,sussurro(f),.8)
for n,f in dict(nome="Não conheço esse nome.",senta="Aqui eles não sobem. Senta.",iara="Meu nome é Iara. Nasci aqui. Tem mais gente, do outro lado do vale.",radio="Você veio pela voz do rádio, não foi? Todos vêm.",voltou="Quem vai atrás dela não volta.",rio="De manhã, siga o rio. Procure o Tomé. E não fale dessa voz para ninguém.",leva="Leva isto. E lembra: eles respeitam quem encara.",larga="Larga isso. Não é seu.").items(): save("iara_"+n,rev(lp(fala(f,66,132,"pt-br+f2"),6000),.6,.08),.75)
lingua=lambda:(tone(np.interp(t(.09),[0,.09],[1900,900]))+.6*bp(nz(.09),900,3800))*env(.09,.0008,55)
for n in(1,2):
    o=np.zeros(int(.7*R))
    for k in range(n): q=lingua(); o[int(k*.24*R):][:len(q)]+=q
    save(f"estalo{n}",rev(o,1.2,.22),.85)
d=1.0; x=t(d); save("corda",rev(bp(nz(d),500,4200)*np.interp(x,[0,.05,.35,1],[0,1,.25,0])+tone(np.interp(x,[0,.3,1],[90,210,160]))*(np.maximum(0,np.sin(2*np.pi*23*x))**6)*np.interp(x,[0,.3,.5,1],[0,0,.8,0]),.9,.2),.85)

# ---- fauna ----
rng=np.random.default_rng(151)
d=2.8; x=t(d); f=np.interp(x,[0,.25,1.1,1.9,2.8],[118,164,158,196,140])*(1+.012*np.sin(2*np.pi*5*x)); save("trombone",rev(np.tanh(1.8*(tone(f)+.75*tone(f*2)+.55*tone(f*3)+.35*tone(f*4)+.2*tone(f*5)))*np.interp(x,[0,.18,2.1,2.8],[0,1,.8,0]),3.0,.75),.75)
d=2.4; x=t(d); o=np.zeros(len(x))
for q in(0,.62,1.24):
    y=np.maximum(0,x-q); f=np.interp(y,[0,.10,.42],[210,430,300]); o+=np.tanh(3*(tone(f)+.8*tone(f*2.01)+.5*tone(f*3.02)))*np.interp(y,[0,.03,.34,.46],[0,1,.7,0])*(x>=q)
save("alarme",rev(o,2.2,.55),.85)
d=1.5; x=t(d); f=np.interp(x,[0,.3,.9,1.5],[70,96,78,55]); save("grunhido",rev(np.tanh(2.4*(tone(f)+.7*tone(f*2.02)+.4*tone(f*3.05)+bp(nz(d),120,700)*1.4))*np.interp(x,[0,.12,.9,1.5],[0,1,.7,0]),1.6,.4),.7)
d=2.0; x=t(d); f=np.interp(x,[0,.5,1.4,2],[46,60,52,38]); save("ronco",rev(np.tanh(2.6*(tone(f)+.8*tone(f*2.01)+.6*tone(f*3.02)))*(.5+.5*np.maximum(0,np.sin(2*np.pi*13*x)))*np.sin(np.pi*x/d)**.7+bp(nz(d),90,420)*.3*np.sin(np.pi*x/d),1.8,.4),.75)
d=2.6; x=t(d); f=np.interp(x,[0,.18,.9,1.7,2.6],[92,186,170,128,70])*(1+.05*lp(nz(d),30)*16); save("urro",rev(np.tanh(3.6*(tone(f)+.8*tone(f*1.51)+.6*tone(f*2.52)+bp(nz(d),250,1700)*1.6*(1+.6*np.sin(2*np.pi*33*x))))*np.interp(x,[0,.08,1.6,2.6],[0,1,.7,0]),2.4,.55),.92)
d=1.7; x=t(d); save("chiado",rev(bp(nz(d),1500,6500)*np.interp(x,[0,.12,1.1,1.7],[0,1,.6,0])*(.65+.35*np.sin(2*np.pi*24*x))+.45*tone(np.interp(x,[0,.3,.9,1.7],[620,980,760,400])*(1+.05*np.sin(2*np.pi*47*x)))*np.interp(x,[0,.2,.7,1.2,1.7],[0,1,.6,0,0]),1.7,.45),.8)
d=3.4; x=t(d); o=np.zeros(len(x))
for k in range(5):
    q=.35+k*.62+rng.uniform(-.06,.06); y=np.maximum(0,x-q); o+=(bp(nz(d),500,4200)*np.exp(-((y-.07)/.05)**2)+bp(nz(d),900,6500)*np.exp(-((y-.26)/.09)**2)*.6)*(x>=q)
save("mastiga",o,.5)
d=1.9; x=t(d); o=sum(tone(np.interp(np.maximum(0,x-q),[0,.12,w],[330,392,350]))*np.interp(np.maximum(0,x-q),[0,.06,w*.8,w],[0,1,.7,0])*(x>=q) for q,w in((0,.34),(.62,.24),(.92,.75))); save("coruja",rev(o,3,.8),.5)
d=1.6; x=t(d); o=bp(nz(d),700,5200)*env(d,.001,42)+np.roll(bp(nz(d),400,3000)*env(d,.001,20),int(.16*R))*.8+bp(nz(d),1600,8000)*np.interp(x,[0,.25,.6,1.6],[0,0,.25,0]); save("estalo_mata",rev(o,2.6,.6),.6)
x=t(14); save("capim_loop",loop(bp(nz(14),1400,7000)*(1.1+.7*np.sin(2*np.pi*x/7)+.4*np.sin(2*np.pi*x/3.5+1))*.5+bp(nz(14),240,900)*(.6+.4*np.sin(2*np.pi*x/14))+sum(np.sin(2*np.pi*q*x)*np.maximum(0,np.sin(2*np.pi*r*x))**10*.10 for q,r in((3900,2),(4400,3))),1.5),.5,False)
x=t(8); f=np.array([sum(np.sin(2*np.pi*(148+17*k)*x+3*np.sin(2*np.pi*(.5+.25*k)*x+k))*(.4+.6*np.maximum(0,np.sin(2*np.pi*(k+1)*x/8+k*2)))for k in range(5))])[0]; save("moscas_loop",loop(np.tanh(f)*.7+bp(nz(8),1200,3000)*.03,1),.5,False)

# ---- aldeia ----
rng=np.random.default_rng(171)
ALDEIA=dict(tome=("pt-br+m3",22,122,5200,dict(devagar="Devagar, moço. Aqui ninguém corre.",iara="A Iara avisou que vinha alguém.",perdeu="Aqui todo mundo perdeu alguém.",trabalha="Quem come aqui, trabalha aqui. Hoje a vigia é sua. Procure a Nilda, na torre.",fogo="Descanse junto do fogo. A noite é comprida.",curativo="Acabou? Então busque os curativos na enfermaria. Tem gente machucada.",direito="A manada dormiu. Você fez direito.",resposta="Aqui a gente não responde.",rio="Do rio.",onde="Caio! Onde você estava?",morreu="A mãe dele morreu há quatro anos.",luz="Desde que a luz voltou, ela chama. Cada noite mais perto.",central="Na cidade tem uma central telefônica. Se alguém guardou aquela noite, foi lá.",calma="Calma. Respira, e começa de novo.")),
 nilda=("pt-br+f4",44,136,5600,dict(come="Se a manada come, você pode respirar.",para="Se ela para e olha, o bicho está daquele lado. Puxe a corda de lá.",treino="Agora você. Para que lado eles olham?",isso="Isso. O fogo segura quase todos.",errado="Não. Olhe para eles, não para mim.",quieto="E se tudo ficar quieto, até os insetos, apague a luz e não responda.",quem="Não responda.",apaga="Apague! Apague!",caio="Caio! Alguém viu o Caio?",sul="As pegadas vão para a campina, no sul. Lá é dos três chifres. Pelo amor de Deus, não corra.")),
 caio=("pt-br+f5",92,140,6500,dict(mae="Minha mãe está aqui. Ela me chamou.",espera="Espera!",ouviu="É ela! Você ouviu?",nome="Viu? Ela sabe o seu nome também.",mato="A mamãe chamou. Ela estava no mato.")))
for q,(v,p,s,c,fs) in ALDEIA.items():
    for n,f in fs.items(): save(f"{q}_{n}",rev(lp(fala(f,p,s,v),c),.6,.08),.78)
for n,f in dict(voz_mae="Caio. Vem com a mãe.",voz_davi="Davi. Eu estou aqui embaixo.").items():      # certa demais, sem folego
    a=fala(f,58,104,"pt-br+f3"); x=np.arange(len(a))/R; save(n,rev(lp(a*(1+.10*np.sin(2*np.pi*31*x)),3000)+.25*lp(resample(resample(a,int(len(a)*.94)),len(a)),1400),3.4,.65),.72)
d=2.2; x=t(d); f=np.interp(x,[0,.2,1.6,2.2],[150,196,190,120]); save("berrante",rev(np.tanh(2.6*(tone(f)+.8*tone(f*2)+.6*tone(f*3)+.4*tone(f*4)))*np.interp(x,[0,.1,1.7,2.2],[0,1,.8,0]),2.6,.5),.8)
d=1.4; x=t(d); save("fogueira",rev(bp(nz(d),200,2600)*np.interp(x,[0,.08,.4,1.4],[0,1,.5,0])*(.7+.3*np.sin(2*np.pi*9*x)),1.2,.3),.8)

# ---- cerca e planicie ----
rng=np.random.default_rng(191)
d=4.0; x=t(d+1); save("cerca_loop",loop(np.tanh(2*(tone(np.full(len(x),60.))+.6*tone(np.full(len(x),120.))+.35*tone(np.full(len(x),180.))+.2*tone(np.full(len(x),420.))))*(.8+.2*np.sin(2*np.pi*3*x))+.10*bp(nz(d+1),2500,7000)*(rng.random(len(x))>.4)),.55,False)
d=.9; x=t(d); e=np.zeros(len(x))
for k in range(14):
    i=int(rng.random()**2*.7*R); n=int(R*rng.uniform(.008,.03)); e[i:i+n]+=rng.uniform(.4,1)
save("choque",rev(bp(nz(d)*e,900,9000)+.5*np.tanh(4*tone(np.full(len(x),100.)))*np.exp(-x*7),.8,.2),.85)
d=.45; x=t(d); save("corrente",sum(np.roll(tone(np.full(len(x),f))*np.exp(-x*w),int(q*R)) for f,w,q in [(2300,30,0),(3170,38,.06),(1840,26,.13),(4100,45,.19)])+.4*bp(nz(d),1500,6000)*np.exp(-x*18),.7)
d=2.0; x=t(d); save("batida",rev(np.tanh(3*(tone(np.interp(x,[0,.3,2],[95,48,40]))*np.exp(-x*4)+.7*sum(tone(np.full(len(x),f))*np.exp(-x*w) for f,w in [(211,5),(347,6),(533,8),(871,11)])+1.1*bp(nz(d),150,4500)*np.exp(-x*13))),1.8,.35),.95)
d=1.1; x=t(d); save("buzina",rev(np.tanh(3*sum(tone(np.full(len(x),f))+.5*tone(np.full(len(x),2*f))+.3*tone(np.full(len(x),3*f)) for f in (311.,370.)))*np.interp(x,[0,.03,.85,1.1],[0,1,.9,0]),1.6,.3),.85)

# ---- cidade ----
rng=np.random.default_rng(211)
d=.55; x=t(d); o=np.zeros(len(x))
for q,f0,w in((0,1500,.09),(.13,1750,.08),(.27,1350,.13)):
    y=np.maximum(0,x-q); f=np.interp(y,[0,w*.4,w],[f0,f0*1.5,f0*.9]); o+=(tone(f)+.4*tone(f*2.02))*np.interp(y,[0,.01,w*.7,w],[0,1,.6,0])*(x>=q)
save("pio",rev(o+.05*bp(nz(d),2000,7000)*(np.abs(o)>.05),1.0,.22),.45)
d=1.5; x=t(d); o=np.zeros(len(x))
for q,w in((0,.34),(.38,.30),(.72,.52)):
    y=np.maximum(0,x-q); f=np.interp(y,[0,w*.25,w],[1300,2700,1700])*(1+.06*np.sin(2*np.pi*58*x)); o+=np.tanh(2.6*(tone(f)+.6*tone(f*1.51)+.35*bp(nz(d),2200,8000)))*np.interp(y,[0,.015,w*.8,w],[0,1,.75,0])*(x>=q)
save("pio_grito",rev(o,2.2,.4),.85)

# ---- centro ----
rng=np.random.default_rng(223)
d=2.0; x=t(d); g=(np.sin(2*np.pi*13*x)>-.2)*1.; o=sum(tone(np.full(len(x),f))*a for f,a in((2140,1),(2890,.8),(4310,.5),(5230,.35))); o*=.55+.45*np.abs(np.sin(2*np.pi*13*x))**.4; save("despertador",np.tanh(1.8*o*g+.25*bp(nz(d),2500,8000)*g),.75)
d=.5; x=t(d); o=np.zeros(len(x))
for k in range(9):
    i=int(rng.random()**1.6*.25*R); f=rng.uniform(2800,7200); y=x[:len(x)-i]; o[i:]+=(tone(np.full(len(y),f))*np.exp(-y*rng.uniform(40,90))+.6*bp(rng.standard_normal(len(y)),2500,9000)*np.exp(-y*80))*rng.uniform(.3,1)
save("vidro",rev(o,.7,.15),.6)

# ---- central ----
rng=np.random.default_rng(241)
LIA=lambda s:radio(fala(s,62,128,"pt-br+f3"))
for n,s in (("hospital","Comecem por quem não anda. Vocês são os primeiros que eu aviso. Ainda dá tempo."),("escola","O hospital já está saindo. Não mandem as crianças para casa. Levem todas para o ônibus."),("bairro","As crianças da escola já estão no ônibus. Tranquem a casa e saiam com calma."),("hotel","O bairro já está vazio. Saiam às duas da tarde. Não esperem pelo caminhão."),("mae","Mãe, leva o Davi para longe. Diz que eu viajei. E não deixa ele vir me procurar.")): save("lig_"+n,LIA(s),.75)
save("lig_genesis",np.concatenate([radio(fala("Quem está nessa linha? A ordem era esperar.",28,135)),LIA("O hotel foi o último. A cidade está vazia. Agora podem vir me buscar.")]),.75)
d=1.6; x=t(d); save("sineta",sum(a*np.sin(2*np.pi*f*x) for f,a in((1720,1),(2310,.7),(3650,.4)))*(.4+.6*np.abs(np.sin(2*np.pi*11*x)))*np.minimum(1,(d-x)/.4),.75)
x=t(6); save("central_loop",loop(sum(np.sin(2*np.pi*60*k*x)/k**1.3 for k in(1,2,3,5))+lp(nz(6),1500)*.15),.4,False)
d=9.0; x=t(d); f=np.interp(x,[0,2.6,4.6,7,9],[170,560,590,430,380]); save("sirene_longe",rev(lp(np.tanh(2*(tone(f)+.6*tone(f*1.5))),1500)*np.interp(x,[0,1.5,7.5,9],[0,1,.9,0]),3.0,.8),.6)

# ---- sirene ----
rng=np.random.default_rng(257)
x=t(9); f=430+165*np.sin(2*np.pi*x/8-np.pi/2); save("sirene_loop",loop(lp(np.tanh(2.2*(tone(f)+.6*tone(f*1.5)+.25*tone(f*2.01))),2600),1.0),.7,False)
save("radio_genesis",radio(fala("Ele cortou a última. É o irmão dela. Deixem que venha.",25,125)),.75)

# ---- pantano ----
rng=np.random.default_rng(271)
def sapo(d,f,p): x=t(d); return (tone(np.full(len(x),f*1.))+.6*tone(np.full(len(x),f*2.1))+.3*tone(np.full(len(x),f*3.)))*np.maximum(0,np.sin(2*np.pi*p*x))**3*np.minimum(1,x/.05)*np.minimum(1,(d-x)/.1)
save("sapo1",rev(sapo(1.1,310,16),1.0,.25),.7)
save("sapo2",rev(np.concatenate([sapo(.28,520,30),np.zeros(int(R*.18)),sapo(.28,540,30),np.zeros(int(R*.16)),sapo(.3,530,30)]),1.0,.25),.6)
save("pantano_lia",radio(fala("Dia um. Ela repetiu o meu nome. Ninguém ensinou.",62,120,"pt-br+f3")),.75)

# ---- submerso ----
rng=np.random.default_rng(283)
LIA=lambda s,p=62,v=122:radio(fala(s,p,v,"pt-br+f3"))
for n,s in (("lia_fita1","Dia nove. Eu digo vem, e ele vem. Só comigo."),("lia_fita2","Eles querem vender isso. Um animal que obedece é uma arma."),("lia_fita3","Quem aprende a obedecer a uma voz, aprende a usar uma voz."),("lia_desliguem","Desliguem o som. Tem uma aqui que já não obedece. Ela responde.")): save(n,LIA(s),.75)
save("lia_vem",rev(LIA("Vem cá. Devagar. Isso.",64,105),2.4,.55),.85)
save("genesis_venda",radio(fala("Senhores, imaginem. Um exército que atende pelo nome.",30,135)),.75)
g=np.zeros(int(R*12))
for i in range(26):
    d=.22; x=t(d); f=rng.uniform(700,1700); b=np.sin(2*np.pi*(f*x+f*1.6*x*x))*np.exp(-x*26)*rng.uniform(.2,1); k=int(rng.uniform(0,11.5)*R); g[k:k+len(b)]+=b
save("gotas_loop",loop(rev(g,2.2,.7)[:len(g)],1.0),.6,False)

# ---- dentro ----
rng=np.random.default_rng(311)
save("vigia_jaulas",radio(fala("As jaulas abriram sozinhas. Todas. Com o cartão da doutora Lia.",26,132)),.75)
save("lia_soltei",radio(fala("Fui eu. Soltei todos. Ninguém ia dar pela falta de um só.",62,118,"pt-br+f3")),.75)
save("lia_casaco",radio(fala("Ela ainda cabia dentro do meu casaco.",60,108,"pt-br+f3")),.75)
d=2.6; x=t(d); g=lp(rng.normal(0,1,len(x)),260)*np.exp(-x*3.0)*3+np.sin(2*np.pi*(46*x-6*x*x))*np.exp(-x*7)*1.6
for i in range(34):
    k=int((.06+rng.exponential(.42))*R); m=int(.07*R)
    if k+m<len(g): g[k:k+m]+=lp(rng.normal(0,1,m),rng.uniform(700,2600))*np.exp(-t(.07)[:m]*60)*rng.uniform(.3,1.1)*np.exp(-k/R*.9)
save("desaba",rev(g,1.6,.3),.9)

# ---- montanha ----
rng=np.random.default_rng(15)
d=7.0; x=t(d); k=np.interp(x,[0,3.6,5,7],[0,1,.8,0]); save("vento_nuvem",(bp(nz(d),110,520)*(1+.4*np.sin(2*np.pi*.9*x))+bp(nz(d),700,1900)*.35*np.interp(x,[0,3.6,7],[0,1,.2]))*k**1.5,.75)
d=3.4; x=t(d); k=np.interp(x,[0,2.6,2.75,3.4],[.02,1,.8,0]); save("rasante",(bp(nz(d),500,2600)*k**2.2+lp(nz(d),260)*3*k**3+tone(np.interp(x,[0,2.6,3.4],[620,980,420])*(1+.02*np.sin(2*np.pi*24*x)))*.10*k**2),.9)
d=1.7; x=t(d); save("asas",sum(np.roll(lp(nz(d),520)*env(d,.05,9)*(1.0-.2*i),int(i*.52*R)) for i in range(3)),.85)
d=1.9; x=t(d); g=bp(nz(d),900,3500)*np.interp(x,[0,.1,.55,.7,1.9],[0,.35,.12,0,0]); m=sum(tone(np.full(len(x),q))*a for q,a in((1870,.6),(2790,.4),(4130,.3)))*np.where(x>.85,np.exp(-(x-.85)*13),0)+bp(nz(d),1200,6000)*np.where(x>.85,np.exp(-(x-.85)*45),0)
save("gancho",rev(g+m*.9+np.where(x>1.15,np.exp(-(x-1.15)*20),0)*bp(nz(d),300,1500)*.4,1.4,.3),.75)
save("torre_registro",radio(np.concatenate([fala("Repetidora três. Daqui não sai voz nenhuma.",28,128),np.zeros(int(.9*R)),fala("Ela só repete o que chega na dezessete.",27,124)])),.75)

# ---- antenas ----
rng=np.random.default_rng(16)
x=t(8); save("estatica_loop",loop(bp(nz(8),500,4200)*(1+.5*lp(nz(8),3)*20)+tone(1500+500*np.sin(2*np.pi*x/4))*.05+bp((rng.random(len(x))>.9997)*rng.normal(0,30,len(x)),400,3000),1),.5,False)
a=fala("Davi. Eu estou aqui embaixo. Vem me buscar.",62,112,"pt-br+f3"); a=np.tanh(bp(a/np.abs(a).max(),300,3400)*3); save("voz17_loop",np.pad(a,(0,int(.9*R))),.7)
d=.62; x=t(d); f=np.interp(x,[0,.2,.62],[310,365,325])*(1+.02*np.sin(2*np.pi*27*x)); save("antena_gira",rev((np.tanh(2.5*(tone(f)+.6*tone(f*2.03)))*.35*(tone(np.full(len(x),19.))>-.2)+tone(np.full(len(x),58.))*.5+bp(nz(d),900,3800)*.18)*np.interp(x,[0,.04,.5,d],[0,1,.8,0]),1.2,.25),.8)
d=1.6; x=t(d); g=np.zeros(len(x))
for i in range(22):
    k=int(rng.exponential(.22)*R); m=int(.12*R)
    if k+m<len(g): g[k:k+m]+=(bp(rng.normal(0,1,m),1800,9000)+tone(np.full(m,rng.uniform(1700,4200)))*.6)*np.exp(-t(.12)[:m]*rng.uniform(25,70))*rng.uniform(.3,1)
save("gelo_quebra",rev(g+lp(nz(d),400)*env(d,.002,14)*2,1.2,.25),.85)
save("registro_linhas",radio(np.concatenate([fala("Uma antena só diz a direção.",30,126),np.zeros(int(1.1*R)),fala("Três antenas dizem o lugar.",29,122)])),.75)
def poco(txt,p=62,v=104):   # a voz de Lia, subindo por um poco: grave demais no fim, com algo raspando junto
    a=fala(txt,p,v,"pt-br+f3"); a=a/np.abs(a).max(); e=lp(np.abs(a),12); a=resample(a,int(len(a)*1.07)); e=resample(e,len(a)); return rev(lp(a,2300)+bp(rng.standard_normal(len(a)),120,700)*e*.8,2.8,.8)
save("eco_cheguei",poco("Lia? Sou eu. Eu cheguei."),.85); save("eco_quem",poco("Quem é você?"),.85)
save("iara_sai",sussurro("Sai daí. Devagar. Ela escuta."),.8)
save("iara_contar",rev(lp(fala("Vem comigo. Eu devia ter contado antes.",66,126,"pt-br+f2"),6000),.6,.08),.75)

# ---- abrigo ----
rng=np.random.default_rng(17)
for n,f in dict(empe="Aqui em cima nada caça. Pode andar em pé.",menti="Eu menti. Queria que você fosse embora.",nomes="Eles passam o inverno no lago. Ela dava nome a todos.",sabe="Você já sabe quem.",entra="Entra. Essa porta nunca teve tranca.",duas="Duas pessoas. E ela.",grade="A Lia me levava até a grade. Ela gostava de ouvir criança.",casaco="A Lia nunca usou. Guardava para quando você viesse.",onze="Parou nos onze. Depois não tinha quem medisse.",serra="O sinal não passava da serra. Quem ouvia era ela, lá embaixo.",fita="Essa fita ela deixou para você. O gravador quebrou.",tinha="Eu tinha onze anos. Cavei sozinha.",pedras="Ponho uma pedra branca por ano. São oito.",desce="Todo mundo que segue a voz desce. Ninguém sobe.",porisso="Por isso eu não contei.",eusei="Eu sei. Toma. O cartão era dela.",naoresponde="Lá embaixo, não responde. Nunca.").items(): save("iara_"+n,rev(lp(fala(f,66,126,"pt-br+f2"),6000),.6,.08),.75)
def velha(s):   # Lia catorze anos depois: mais grave e mais lenta, em uma fita que oscila
    a=fala(s,50,104,"pt-br+f3"); x=np.arange(len(a))/R; k=np.clip(np.arange(len(a))+R*.0016*np.sin(2*np.pi*.7*x)+R*.0003*np.sin(2*np.pi*6*x),0,len(a)-1); a=np.interp(k,np.arange(len(a)),a); a=np.pad(a,(int(.25*R),int(.3*R))); a=bp(np.tanh(a/np.abs(a).max()*2),160,4200); return a/np.abs(a).max()+lp(nz(len(a)/R+.01)[:len(a)],5000)*.022
for k,f in enumerate(["Davi. Se você chegou aqui, continua teimoso.","Toda noite eu dizia: vem me buscar.","Hoje eu parei. Agora eu não quero que você venha.","Se ainda ouvir a minha voz no rádio, não sou eu.","Cuida da menina. Ela fala pouco e escuta tudo."]): save(f"lia_ult{k+1}",velha(f),.75)

# ---- complexo ----
rng=np.random.default_rng(18)
save("porta_diga",radio(fala("Cartão aceito. Diga o nome de quem entra.",50,125,"pt-br+f1")),.6)
save("porta_registro",radio(fala("Davi Moura. Voz registrada.",50,120,"pt-br+f1")),.6)
save("davi_nome",rev(lp(fala("Davi Moura.",32,125,"pt-br+m3"),5200),.7,.12),.75)
a=fala("Davi Moura.",32,125,"pt-br+m3"); a=resample(a,int(len(a)*1.16)); x=np.arange(len(a))/R      # a mesma voz, na garganta dela
e=lp(np.abs(a),12); a=a*(.76+.24*np.sign(np.sin(2*np.pi*27*x)))+.3*np.roll(a,int(.021*R))+bp(rng.standard_normal(len(a)),300,1800)*e*.5
save("davi_imitado",rev(lp(a,3200),2.2,.5),.85)
save("teste31",radio(fala("Teste trinta e um. Ela repetiu a ordem. Os cinco animais deitaram. O cliente quer doze.",38,122,"pt-br+m1")),.75)

# ---- nucleo ----
rng=np.random.default_rng(19)
save("porta_reconhece",radio(fala("Davi Moura. Voz reconhecida.",50,120,"pt-br+f1")),.6)
for k,f in enumerate(["Terceira noite presa aqui. O rádio ainda funciona.","Ontem chamei, e dois homens desceram para me buscar.","Ela ouviu tudo pela grade. Só eu voltei.","Hoje ela chamou igual a mim. E desceu mais gente.","Ela não mente. Só aprendeu que chamar funciona."]): save(f"lia_n{k+1}",radio(fala(f,62,116,"pt-br+f3")),.75)
save("lia_chama",radio(fala("Socorro. Tem alguém aí? Eu estou aqui embaixo.",62,112,"pt-br+f3")),.75)

# ---- travessia ----
# piano e cordas em sol, mais lento e mais aberto que o tema do vale (usa somar, nota e corda da secao vale)
rng=np.random.default_rng(20)
B=60/46; L=96; MU=np.zeros((int((L*B/1.0)+9)*Rm,2))
AC=[(43,[62,67,71]),(40,[59,64,67]),(36,[60,64,67]),(38,[62,66,69]),(43,[62,67,71]),(35,[62,66,71]),(36,[60,64,67]),(38,[60,66,69]),(40,[59,64,67]),(36,[60,64,67]),(43,[62,67,71]),(38,[62,66,69]),(36,[60,64,67]),(38,[62,66,69]),(43,[62,67,71]),(43,[62,67,71])]
MEL=[(8,74),(11,71),(12,69),(16,71),(19,74),(20,78),(24,76),(27,74),(28,72),(32,79),(35,78),(36,76),(40,74),(42,71),(44,69),(48,72),(50,74),(52,78),(54,76),(56,74),(60,67)]
for i,(b,ac) in enumerate(AC):
    q=i*4; f=.35+.65*min(1,i/8)*(1-.6*max(0,i-12)/3); corda(q,4.5,b,.05*f,.5); corda(q,4.5,b+12,.035*f,.62)
    for j,n in enumerate(ac): corda(q,4.5,n,.024*f,.28+.22*j)
    if i%2==0: nota(q,b+12,.26,.45)
    for j in range(3): nota(q+1+j,ac[j%3]+12*(i>7),.09,.35+.12*j)
for q,n in MEL: nota(q,n,.22,.55); corda(q,3,n,.012*(q>30),.7)
ir=rng.standard_normal((int(4.2*Rm),2))*np.exp(-tm(4.2)*1.2)[:,None]; n=len(MU)+len(ir); w=np.fft.irfft(np.fft.rfft(MU,n,axis=0)*np.fft.rfft(ir,n,axis=0),n,axis=0)[:len(MU)]; MU=MU+w/np.abs(w).max()*np.abs(MU).max()*.7; MU[-4*Rm:]*=np.linspace(1,0,4*Rm)[:,None]
wavfile.write(OUT+"/musica_travessia.wav",Rm,(MU/np.abs(MU).max()*.8*32767).astype("int16"))
# 100%: um acorde que se abre
d=5; x=t(d); save("elite",rev(sum(np.sin(2*np.pi*f*x)*np.exp(-np.maximum(0,x-i*.16)*1.1)*(x>i*.16)*np.minimum(1,np.maximum(0,x-i*.16)/.01) for i,f in enumerate([196,293.7,392,493.9,587.3,784])),3.5,.6),.7)

# ---- silencio ----
rng=np.random.default_rng(21)
for k,f in enumerate(["Aqui é Davi Moura, no Vale. Frequência dezessete.","Não houve acidente químico. Houve um animal que aprendeu a falar.","Queriam vender. Minha irmã trancou ele aqui e ficou.","O nome dela era Lia Moura. Escrevam isso."]): save(f"davi_v{k+1}",rev(lp(fala(f,32,125,"pt-br+m3"),5200),.7,.12),.8)
save("mundo_1",radio(fala("Vale, aqui é a guarda costeira. Repita a sua posição.",44,130,"pt-br+f4")),.72)
save("mundo_2",radio(fala("Aqui é a Gênesis. Não toquem no animal. Estamos a caminho.",25,125)),.75)
a=fala("Vem cá. Devagar. Isso.",58,98,"pt-br+f3"); a=resample(a,int(len(a)*1.16)); x=np.arange(len(a))/R; e=lp(np.abs(a),12)      # ela, com a voz de Lia, sem pressa
save("ela_vem",rev(lp(a*(.84+.16*np.sin(2*np.pi*27*x))+.25*np.roll(a,int(.021*R))+bp(rng.standard_normal(len(a)),300,1600)*e*.35,3000),2.6,.6),.8)
d=3.2; x=t(d); f=np.interp(x,[0,.15,2.6,3.2],[118,112,20,14]); save("energia_cai",rev((np.tanh(2*tone(f))*.6+.4*tone(f*2.01)+bp(nz(d),200,2400)*.25)*np.interp(x,[0,.02,.3,2.8,3.2],[0,1,.8,.12,0])+sum(np.where(x>k,np.exp(-np.maximum(0,x-k)*26),0)*bp(nz(d),200,3000)*.9 for k in(.05,.7,1.25,1.7)),2.0,.35),.9)
x=t(4); g=(np.sin(2*np.pi*11*x)*.5+.5)**5; save("helice_loop",loop(np.tanh(2*(lp(nz(4),420)*3*g+tone(np.full(len(x),44.))*.5*g))+bp(nz(4),900,3200)*.12*(.4+.6*g)+tone(np.full(len(x),310.))*.03,.5),.8,False)
for n,f in dict(apagou="A enfermaria apagou de noite. O Tomé acendeu velas.",velas="A gente cuida com o que tem. Como antes.",nada="Escuta. Nada.",longe="Estão vindo. Eu nunca vi nada tão alto.",quais="Como a gente sabe quais?",ouviu="Ouviu? Não é socorro. Ela está dizendo vem cá.",respondeu="E a manada respondeu.",esperando="Vem. Tem gente esperando você.").items(): save("iara_"+n,rev(lp(fala(f,66,126,"pt-br+f2"),6000),.6,.08),.75)
for n,f in dict(velas="A enfermaria ficou no escuro. Mas hoje todo mundo dormiu.",medico="O rádio não para. Vem médico. Vem soldado também.",calou="A luz continua, e ninguém chama lá fora. Obrigado.").items(): save("tome_"+n,rev(lp(fala(f,22,122,"pt-br+m3"),5200),.6,.08),.78)

# ---- torres ----
rng=np.random.default_rng(22)
save("lia_noite41",radio(fala("Noite quarenta e um. Davi, aqui é a Lia. Estou viva.",62,116,"pt-br+f3")),.75)
save("lia_noite900",radio(fala("Noite nove centos. Tem uma coisa aqui que fala como eu.",61,112,"pt-br+f3")),.75)
save("lia_naovem",radio(fala("Se ela pedir para você vir, não sou eu. Não vem.",60,108,"pt-br+f3")),.75)
save("tecnico_volta",radio(fala("Achei a torre. Já volto.",36,122,"pt-br+m1")),.7)
a=fala("Davi. Desce. Já passou.",58,96,"pt-br+f3"); a=resample(a,int(len(a)*1.16)); x=np.arange(len(a))/R; e=lp(np.abs(a),12)
save("ela_desce",rev(lp(a*(.8+.2*np.sin(2*np.pi*27*x))+.27*np.roll(a,int(.021*R))+bp(rng.standard_normal(len(a)),300,1600)*e*.4,3000),2.4,.5),.8)
d=3.4; x=t(d); f=np.interp(x,[0,.3,1.6,3.4],[20,60,118,120])                # rele, transformador que acorda e o apito do canal
save("torre_liga",rev((np.tanh(2*tone(f))*.4+.3*tone(f*2.01))*np.interp(x,[0,.3,1.4,2.6,3.4],[0,.3,.9,.6,0])+sum(np.where(x>k,np.exp(-np.maximum(0,x-k)*30),0)*bp(nz(d),200,3200)*g for k,g in((.02,1.2),(.5,.7),(1.1,.9)))+tone(np.full(len(x),1000.))*.06*((x>1.9)&(x<2.5)),1.6,.3),.85)

# ---- eremita ----
rng=np.random.default_rng(23)
for n,f in dict(naocorre="Não corre. Não fala. Ela está chegando.",cheira="Primeiro ela cheira. Depois ela escuta. Olhar, quase não olha.",lama="Eu fiquei sem cheiro. Faz vinte anos.",dardo="Tem um dardo no pescoço dela. Minha mão já não tem força.",passa="Passa a lama primeiro. Depois vai lá e tira.",quieta="Quieta, Velha. Quieta.",sinal="Isso apita. É assim que a Gênesis acha os bichos dela.",portao="Eu era guarda. Na noite do acidente, o portão era meu.",moca="Uma moça pediu no rádio para eu abrir. Eu obedeci à ordem, e não abri.",irmao="Não. Só disse que tinha um irmão esperando.",fica="Ela não é mansa. Só está velha, que nem eu.",obrigado="Então aqui não vem mais ninguém. Volta quando quiser.",eles="Se você sabe onde ela anda, eles também sabem.").items():
    a=fala(f,16,112,"pt-br+m7"); e=lp(np.abs(a),12); save("elias_"+n,rev(lp(a+bp(rng.standard_normal(len(a)),400,2600)*e*.35,4600),.5,.07),.78)      # rouco, de quem fala pouco
d=2.9; x=t(d); e=np.interp(x,[0,.15,1.1,1.3,1.5,2.5,2.9],[0,.55,.75,.08,.7,.35,0]); save("rex_dorme",rev((lp(nz(d),260)*2.2+bp(nz(d),200,900)*.35+tone(np.interp(x,[0,1.2,1.5,2.9],[31,36,30,24]))*.6*(.6+.4*np.sin(2*np.pi*17*x)))*e,1.4,.25),.8)

# ---- promessa ----
rng=np.random.default_rng(24)
for n,f in dict(onde="Essa bolsa. Onde você achou?",leva="Leva embora. Eu não quero.",voltou="Ele prometeu voltar antes do escuro. E voltou. Chamou no portão a noite inteira.",regra="A regra é não responder. Eu não respondi. Deixei meu pai lá fora.",letra="A letra é dele. Isso não muda quem estava no portão.",leu="Está aberta. Você leu.",parou="Quatro e dez. Da tarde ou da madrugada? O relógio não diz.",pavio="Fui eu que troquei o pavio, naquela manhã. Ele acendia assim que escurecia.",quem="Então quem me chamou a noite inteira?",fica="Hoje ela vem de novo. Eu quero ouvir sabendo. Fica comigo no portão?",luz="Sem luz. Se eu andar para fora, segura a minha mão.",igual="É igual. É igualzinha.",filha="Ele me chamava assim. Só ele.",dia="Meu pai morreu de dia.",portao="Se eu me atrasar, não me espere no portão. Ele escreveu isso, e eu nunca saí de lá.",fechada="Você podia ter lido, e me trouxe fechada. Obrigada.",verdade="Você leu, e não me escondeu. Obrigada.",apito="Leva o apito. Na montanha tem um bicho que vê tudo do alto. Ele odeia esse som.").items():
    save("nilda_pai_"+n,rev(lp(fala(f,44,126,"pt-br+f4"),5600),.6,.08),.78)
for n,f in dict(voz_pai1="Nilda. Sou eu, filha. Abre.",voz_pai2="Eu voltei, como prometi. Está frio aqui fora.",voz_pai3="Nilda. Por que você não responde?").items():      # a voz dele, certa demais
    a=fala(f,24,104,"pt-br+m4"); x=np.arange(len(a))/R; save(n,rev(lp(a*(1+.10*np.sin(2*np.pi*31*x)),3000)+.25*lp(resample(resample(a,int(len(a)*.94)),len(a)),1400),3.4,.65),.74)
d=1.7; x=t(d); e=np.interp(x,[0,.04,.55,.65,.80,.84,1.5,1.7],[0,1,.9,0,0,1,.8,0]); f=np.interp(x,[0,.1,.6,.8,.95,1.7],[1750,2050,2000,1900,2350,2200])*(1+.012*np.sin(2*np.pi*26*x)); save("apito_osso",rev((tone(f)+.35*tone(f*2.01)+bp(nz(d),1500,5200)*.35)*e,2.4,.4),.8)

# ---- antes ----
rng=np.random.default_rng(25)
def gravada(a): return rev(np.tanh(bp(a/np.abs(a).max(),220,3600)*2.2)+bp(nz(len(a)/R+.01)[:len(a)],900,5200)*.05,.5,.06)      # fita velha, dentro de uma sala
for q,(v,p,s,fs) in dict(
    celina=("pt-br+f4",40,122,["Dia onze, nove da noite. Doze leitos, a mesma febre. A Gênesis mandou escrever gripe.","Uma moça de lá me ligou. Daqui a três dias as luzes vão cair. Perguntei se seria acidente. Ela disse que","Ela disse que não.","Se eu contar à Gênesis, eles impedem. E os meus doze ficam aqui para sempre.","Não decido isso sozinha. Reunião às onze, na escola, sala três. A chave está no meu casaco.","E tem doze no meu hospital que eles adoeceram."]),
    abel=("pt-br+m1",30,116,["Onze e dez da noite. Somos cinco. Amanhã a moça liga para todos, e às duas a cidade sai.","Falta decidir uma coisa. Alguém avisa a Gênesis?","Quem vota por calar, levante a mão.","Quatro bastam. Ninguém avisa. Apague a fita, Celina."]),
    rute=("pt-br+f2",28,128,["Tem gente nossa trabalhando lá dentro, Abel."]), dalva=("pt-br+f5",56,124,["E você? A sua mão está na mesa."]),
    tome=("pt-br+m3",36,118,["Meu irmão está de turno na Gênesis esta semana.","O telefone fica na parede, do lado da porta. Eu tirei do gancho.","Tocou três vezes. Quando atenderam, eu desliguei.","Eles votaram com a mão. Eu votei assim."])).items():
    for i,f in enumerate(fs): save(f"ves_{q}"+(str(i+1) if len(fs)>1 else ""),gravada(fala(f,p,s,v)),.8)
for n,f in dict(anos="Vinte e dois anos. E você foi sentar lá.",irmao="Meu irmão estava de turno. Eu disse a todos que foi acidente.",toque="Toque a fita aqui, perto do fogo. Eles têm o direito de ouvir.").items(): save("tome_"+n,rev(lp(fala(f,22,116,"pt-br+m3"),5200),.6,.08),.78)
save("davi_v5",rev(lp(fala("E houve uma cidade que sabia, e calou. Tenho a fita.",32,125,"pt-br+m3"),5200),.7,.12),.75)

# ---- cabecas ----
rng=np.random.default_rng(26)
d=1.0; x=t(d); f=np.interp(x,[0,.08,.35,.5,.62,1],[150,205,170,150,190,120]); e=np.interp(x,[0,.04,.32,.42,.5,.8,1],[0,1,.7,.05,.8,.3,0]); save("balido",rev(np.tanh(2.6*(tone(f)+.6*tone(f*2.01)+.45*tone(f*3.03)+.25*tone(f*4.1)+bp(nz(d),300,1800)*.7))*(.65+.35*np.sin(2*np.pi*27*x))*e,1.1,.3),.7)      # curto e nasal, em dois tempos
d=1.3; x=t(d); save("cabecada",rev(bp(nz(d),700,4200)*np.exp(-x*70)*2.4+tone(np.interp(x,[0,.05,1.3],[420,210,170]))*np.exp(-x*26)*1.1+tone(np.interp(x,[0,.12,1.3],[120,62,48]))*np.exp(-x*9)*1.3+lp(nz(d),300)*np.exp(-x*14)*.8,2.4,.4),.9)      # osso contra osso, e o eco na mata

# ---- licoes ----
rng=np.random.default_rng(27)
d=.9; x=t(d); s=0*x
for k in range(16):                                                              # ossos secos batendo uns nos outros
    q=rng.uniform(0,.55); f=rng.uniform(900,2600); s=s+np.where(x>q,np.exp(-np.maximum(0,x-q)*rng.uniform(55,110))*(np.sin(2*np.pi*f*(x-q))+.5*np.sin(2*np.pi*f*2.41*(x-q))),0)*rng.uniform(.4,1)
save("chocalho",rev(s+bp(nz(d),2500,7000)*np.exp(-x*7)*.10,.9,.2),.6)
save("iara_desenhos",rev(lp(fala("Esses desenhos são meus. Eu tinha nove anos.",66,132,"pt-br+f2"),6000),.6,.08),.78)

# ---- cinco ----
rng=np.random.default_rng(28)
d=.55; x=t(d); s=0*x
for q in (.0,.13,.26,.33):                                                       # tabua contra tabua
    y=np.maximum(0,x-q); s=s+np.where(x>q,np.exp(-y*46)*(np.sin(2*np.pi*620*y)+.6*np.sin(2*np.pi*1130*y)+.4*np.sin(2*np.pi*1910*y)),0)+np.where(x>q,np.exp(-y*160),0)*bp(nz(d),900,6000)*.5
save("matraca_madeira",rev(s,.7,.18),.85)
for n,f in (("hel_cinco","São cinco. Eu bato a matraca, deixo a carne na pedra chata."),("hel_regra","E saio abaixada. Nunca de pé. Nunca com luz."),("hel_febre","A febre não passa. Eles não saem daqui."),("hel_folha","O menor trouxe uma folha, e pôs na minha mão."),("hel_radio","A Gênesis quer a matraca, para chamar os cinco. Eu desliguei o rádio."),("hel_eles","Se alguém achar isto: não foram eles.")):
    save(n,radio(fala(f,46,128 if n in("hel_cinco","hel_regra") else 108,"pt-br+f4")),.72)
# ---- rui ----
rng=np.random.default_rng(29)
RUI=dict(aqui="Ei! Tem alguém andando aí? Por favor!",perna="A minha perna. Alguém? Eu ouvi um galho.",gente="Eu sou gente. Juro que sou gente.",nome="Rui! O meu nome é Rui. Não vá embora.",caixas="As caixas são nossas. Uma voz pede socorro, e os bichos vêm ouvir.",porta="Eu me tranquei e a porta entortou. Tem um pé de cabra na caixa a leste.",noite="Chamei a noite toda. Eles responderam: alguém desliga essa caixa.",estrada="A estrada fica ao sul. Devagar, a perna não ajuda.",espera="Espera! Eu não consigo correr.",sangue="Ele sentiu o meu sangue! A luz, nos olhos dele!",nei="Esse é o Nei. Foi o único que voltou para ver.",perguntou="Você perguntou o meu nome. Ninguém mais perguntou.",fico="Eu fico. Sei por onde eles andam. Vou marcando no seu mapa.",vou="Leva os sinalizadores. Quando eu achar a estrada, eu chamo.")
for n,f in RUI.items(): save("rui_"+n,rev(lp(fala(f,44,128,"pt-br+m3"),5200),.6,.09),.78)      # gente: sem radio e sem chiado, ao contrario das caixas
save("rui_calmo",radio(fala("Aqui é o Rui. Achei a estrada. Está tudo calmo.",44,122,"pt-br+m3")),.72)
save("rui_volta",radio(fala("Nei, volta. É só a caixa.",30,126,"pt-br+m1")),.72)
# ---- balsa ----
rng=np.random.default_rng(30)
d=3.4; x=t(d); save("sino_boia",rev(sum(a*np.sin(2*np.pi*f*x+i)*np.exp(-x*k) for i,(f,a,k) in enumerate(((412,1,1.1),(497,.5,1.5),(824,.7,1.9),(1236,.45,2.8),(1702,.3,4.2),(2260,.2,6))))*np.minimum(1,x/.002)+bp(nz(d),1500,5000)*np.exp(-x*60)*.5,1.8,.3),.85)
d=.55; x=t(d); g=np.cumsum(38+16*np.sin(2*np.pi*2.3*x)+rng.standard_normal(len(x)).cumsum()*.02)/R; p=(np.mod(g,1)<.12)*1.; save("balsa_range",rev((bp(p*(.6+.4*nz(d)),260,1500)*1.6+bp(nz(d),300,900)*.10)*np.sin(np.pi*x/d)**.7,.5,.12),.6)
# ---- minas ----
rng=np.random.default_rng(31)
d=.09; x=t(d); save("bipe",(np.sin(2*np.pi*1450*x)+.3*np.sin(2*np.pi*2900*x))*np.minimum(1,x/.003)*np.minimum(1,(d-x)/.02),.5)
d=.35; x=t(d); save("clique_mina",rev(sum(np.sin(2*np.pi*f*x)*np.exp(-x*k)*a for f,k,a in ((2100,60,1),(3650,90,.6),(820,45,.7)))+bp(nz(d),1200,7000)*np.exp(-x*140)*1.2,.4,.12),.85)
d=3.6; x=t(d); save("explosao",rev(np.tanh((bp(nz(d),25,160)*np.exp(-x*3.2)*9+np.sin(2*np.pi*np.cumsum(30+60*np.exp(-x*9))/R)*np.exp(-x*3.5)*1.6+bp(nz(d),300,6000)*np.exp(-x*16)*3+bp(nz(d),700,4000)*np.exp(-x*1.7)*(rng.random(len(x))<.02)*1.5)*1.3),2.2,.35),.95)
# ---- radios ----
rng=np.random.default_rng(32)
for n,f in (("voz17_1","Tem alguém aí? Aqui é a frequência dezessete."),("voz17_2","Eu ouvi você no campo. Não para."),("voz17_3","Falta pouco. Siga a luz vermelha.")):
    save(n,radio(fala(f,62,112,"pt-br+f3")),.75)
# ---- sem_nome ----
# as falas que dizem "Davi", sem o nome: para quem joga com outro
rng=np.random.default_rng(33)
def velho_radio(s): return radio(fala(s,48,100,"pt-br+f3"))
save("radio_lia_sem",radio(fala("Eu estou aqui embaixo. Vem me buscar.",62,112,"pt-br+f3")),.75)
a=fala("Eu estou aqui embaixo. Vem me buscar.",62,112,"pt-br+f3"); a=np.tanh(bp(a/np.abs(a).max(),300,3400)*3); save("voz17_loop_sem",np.pad(a,(0,int(.9*R))),.7)
save("voz_davi_sem",rev(lp(fala("Eu estou aqui embaixo.",62,112,"pt-br+f3"),4200),1.2,.25),.75)
save("lig_mae_sem",radio(fala("Mãe, leva ele para longe. Diz que eu viajei. E não deixa ele vir me procurar.",62,122,"pt-br+f3")),.75)
save("lia_ult1_sem",velho_radio("Se você chegou aqui, continua teimoso."),.75)
save("lia_noite41_sem",radio(fala("Noite quarenta e um. Aqui é a Lia. Estou viva.",62,116,"pt-br+f3")),.75)
save("porta_registro_sem",radio(fala("Voz registrada.",50,120,"pt-br+f1")),.6)
save("porta_reconhece_sem",radio(fala("Voz reconhecida.",50,120,"pt-br+f1")),.6)
save("davi_v1_sem",rev(lp(fala("Aqui é do Vale. Frequência dezessete.",32,125,"pt-br+m3"),5200),.7,.12),.8)
a=fala("Sou eu. Sou eu mesmo.",32,125,"pt-br+m3"); save("davi_nome_sem",rev(lp(a,420),.7,.12),.8)      # entre os dentes: nao se distingue o nome
a=resample(a,int(len(a)*1.16)); x=np.arange(len(a))/R; e=lp(np.abs(a),12); a=lp(a,420)*(.76+.24*np.sign(np.sin(2*np.pi*27*x)))+.3*np.roll(lp(a,420),int(.021*R))+bp(rng.standard_normal(len(a)),300,1800)*e*.5
save("davi_imitado_sem",rev(a,2.2,.5),.85)
a=fala("Desce. Já passou.",58,96,"pt-br+f3"); a=resample(a,int(len(a)*1.16)); x=np.arange(len(a))/R; e=lp(np.abs(a),12)
save("ela_desce_sem",rev(lp(a*(.8+.2*np.sin(2*np.pi*27*x))+.27*np.roll(a,int(.021*R))+bp(rng.standard_normal(len(a)),300,1600)*e*.4,3000),2.4,.5),.8)
# ---- teatro ----
# Cecilia na fita da maquina, e a propria maquina rodando
rng=np.random.default_rng(34)
def cecilia(s): a=fala(s,56,112,"pt-br+f2"); x=np.arange(len(a))/R; return rev(np.tanh(bp(a/np.abs(a).max(),240,3800)*1.8)*(1+.10*np.sin(2*np.pi*1.7*x))+bp(rng.standard_normal(len(a)),900,5200)*.035,.6,.10)
for k,f in enumerate(["A casa dormia. Eram oito lá dentro, e ninguém fazia barulho.","O de crista veio cheirar a porta. Ele ouve até quem prende a respiração.","Então o menor de todos acendeu a luz.","E a maior sombra da floresta era a deles."]): save(f"cecilia_{k+1}",cecilia(f),.8)
d=3.0; x=t(d); a=bp(rng.standard_normal(len(x)),300,2600)*.10
for k in range(int(d*16)): i=int(k/16*R); n=int(.03*R); a[i:i+n]+=(bp(rng.standard_normal(n),700,4200)*np.exp(-np.arange(n)/R*150)*(1 if k%2 else .7))[:len(a)-i]
save("projetor_loop",loop(a+.05*np.sin(2*np.pi*98*x),.25),.45,False)
# ---- bonde ----
# a sineta duas vezes, e a roda correndo no cabo
rng=np.random.default_rng(35)
d=5.4; x=t(d); a=np.zeros(len(x))
for q in (.05,.55): y=np.maximum(0,x-q); a+=(x>=q)*sum(g*np.sin(2*np.pi*f*y)*np.exp(-y*k) for f,g,k in ((1180,1,3.2),(1770,.5,4.5),(2960,.35,7),(3890,.2,10)))*.5
v=np.minimum(1,np.maximum(0,(x-.7)/1.6)); fase=np.cumsum(5+13*v)/R; bate=np.exp(-np.mod(fase,1)*9)
a+=v*(bp(nz(d),70,420)*1.4+bp(nz(d),900,2600)*bate*.8+.16*np.sin(2*np.pi*np.cumsum(48+34*v)/R)+.05*np.sin(2*np.pi*np.cumsum(420+160*v)/R))
save("bonde",rev(a*np.minimum(1,(d-x)/.8),1.0,.16),.8)
# ---- vento ----
# a rajada que muda de lado, e o gas entrando no balao
rng=np.random.default_rng(36)
d=4.2; x=t(d); e=np.exp(-((x-1.5)/.85)**2); f=np.cumsum(260+420*e)/R
save("rajada",rev(bp(nz(d),120,900)*e*1.2+bp(nz(d),900,3200)*e**2*.5+np.sin(2*np.pi*f)*lp(np.abs(nz(d)),6)*e*.35,1.0,.15),.7)
d=3.0; x=t(d); save("gas_loop",loop(bp(nz(d),1800,7000)*(.8+.2*np.sin(2*np.pi*3.1*x))+bp(nz(d),200,600)*.25,.25),.4,False)
# ---- pedra por pedra ----
# o rugido do T. rex, refeito em tres camadas: o grito agudo, o rosnado aspero e o grave que treme no peito.
# Tambem a chapa batida, a porta do conteiner e a voz de Dalva atras da janela da guarita
rng=np.random.default_rng(37)
def rugido(d=4.4,tom=1.0):
    x=t(d); trem=lp(nz(d),55); trem/=np.abs(trem).max(); lento=lp(nz(d),6); lento/=np.abs(lento).max()
    f=np.interp(x,[0,.10,.30,.55,1.35,1.9,2.7,3.5,d],[150,210,430,505,455,330,215,120,80])*tom*(1+.10*trem+.05*lento); F=2*np.pi*np.cumsum(f)/R
    grito=np.tanh(2.6*sum(np.sin(k*F+.7*k+1.6*np.sin(F*.5))/k**.75 for k in range(1,9))); aspero=.55+.45*np.sign(np.sin(F*.25+3*lento))*lp(np.abs(nz(d)),90)*2
    grito=(bp(grito,380,1050)*1.3+bp(grito,1300,2900)*.75+bp(grito,120,380)*.6)*aspero*np.interp(x,[0,.08,.32,1.5,2.2,3.0,d],[0,.35,1,.92,.45,.12,0])
    P=np.cumsum(np.interp(x,[0,.4,1.6,3,d],[34,62,55,36,24])*tom*(1+.12*lento))/R; pulso=np.exp(-np.mod(P,1)*6)
    ronco=(bp(nz(d),110,700)*1.5+bp(nz(d),700,2400)*.45)*pulso*np.interp(x,[0,.05,.5,1.8,3.0,d],[0,.9,.75,1.1,.85,0])*2.4
    grave=(np.sin(2*np.pi*np.cumsum(np.interp(x,[0,.5,2,d],[44,66,52,30])*tom)/R)*(.65+.35*np.sin(2*np.pi*17*x))+lp(nz(d),95)*3)*np.interp(x,[0,.15,1.0,2.4,d],[0,.8,.9,1,0])*.9
    return rev(np.tanh(1.5*(grito*2.1+bp(grito,1200,3400)*1.6+ronco+grave*.5)),3.0,.42)
# o rugido do T. rex (rugido, rugido_curto e rugido_inteiro) nao sai daqui: sai de rugido_rex.py, tambem por sintese
save("rugido_novo",rugido(2.4,1.7),.85)
d=1.5; x=t(d); f=np.interp(x,[0,.2,.9,d],[520,760,610,400])*(1+.04*np.sin(2*np.pi*23*x)); save("pingo_pia",rev((tone(f)+.5*tone(f*2.02)+bp(nz(d),500,1600)*.35)*np.interp(x,[0,.08,.8,d],[0,1,.6,0]),1.2,.3),.6)
d=1.6; a=sum(np.where(t(d)>=q,np.exp(-np.maximum(0,t(d)-q)*26),0)*g for q,g in((.02,1),(.42,.8),(.82,1))); x=t(d); save("chapa",rev((bp(nz(d),220,1500)+.6*np.sin(2*np.pi*187*x)+.4*np.sin(2*np.pi*411*x)+.3*np.sin(2*np.pi*733*x))*a,1.0,.25),.75)
d=2.2; x=t(d); b=np.where(x>=.45,np.exp(-np.maximum(0,x-.45)*5),0); save("conteiner_fecha",rev(bp(np.sin(2*np.pi*np.cumsum(180+260*x)/R)*np.abs(nz(d)),200,3000)*np.interp(x,[0,.1,.42,.46,d],[0,.4,.8,0,0])+b*(lp(nz(d),260)*2+sum(np.sin(2*np.pi*q*x)*g for q,g in((61,1.4),(118,1),(243,.6),(517,.3))))+np.where(x>=.95,np.exp(-np.maximum(0,x-.95)*30),0)*bp(nz(d),900,4000),1.6,.35),.95)
def dalva(s,v=135): a=fala(s,62,v,"pt-br+f4"); return rev(np.tanh(bp(a/np.abs(a).max(),320,3000)*2.4),.7,.22)
for k,f in enumerate(["Não corre! Joga uma pedra!","Isso! De pedra em pedra! Leva ele pro contêiner!","Agora lá dentro! Joga lá dentro!"]): save(f"dalva_{k+1}",dalva(f),.8)
# ---- album ----
# o obturador da camera de Otto: o espelho sobe, a cortina corre, e o filme avanca
rng=np.random.default_rng(38)
d=.75; x=t(d); a=np.zeros(len(x))
for q,g,k in ((.01,1,70),(.075,.8,85)): y=np.maximum(0,x-q); a+=(x>=q)*(bp(nz(d),900,6500)*1.3+.5*np.sin(2*np.pi*1450*y)+.4*np.sin(2*np.pi*410*y))*np.exp(-y*k)*g
for k in range(11): y=np.maximum(0,x-.25-k*.031); a+=(x>=.25+k*.031)*bp(nz(d),1800,6000)*np.exp(-y*190)*.28
save("obturador",rev(a,.3,.08),.8)
# ---- portas ----
# o alarme de um carro com vinte e dois anos de bateria, e a porta de aco que cede com o carro junto
rng=np.random.default_rng(39)
d=2.48; x=t(d); f=np.where(np.mod(x,.62)<.31,610,455)*(1-.02*np.sin(2*np.pi*.8*x)); a=np.tanh(3*tone(f)+1.6*tone(f*1.26)); save("alarme_carro_loop",loop(bp(a,350,3200)*(.85+.15*np.sin(2*np.pi*31*x))+bp(nz(d),800,3000)*.03,.04),.75,False)
d=3.4; x=t(d); a=np.zeros(len(x))
for q,g in ((.0,1),(.10,.7),(.34,.8),(.72,1),(.95,.6),(1.3,.45),(1.62,.3)): y=np.maximum(0,x-q); a+=(x>=q)*g*(bp(nz(d),180,2600)*np.exp(-y*9)*1.5+lp(nz(d),120)*np.exp(-y*7)*5+sum(np.sin(2*np.pi*fr*(1+.02*g)*y)*np.exp(-y*k)*m for fr,k,m in ((143,5,.5),(317,6,.35),(689,8,.25),(1270,11,.15))))
f=np.interp(x,[0,.5,1.2,d],[900,1500,700,400]); a+=bp(np.tanh(4*tone(f*(1+.05*lp(nz(d),30)/.05*.02)))*np.abs(nz(d)),500,5000)*np.interp(x,[0,.05,.5,1.1,d],[0,.6,.5,0,0])
save("porta_aco",rev(np.tanh(a*1.2),2.4,.4),.95)
# ---- lembrancas ----
rng=np.random.default_rng(40)
for n,f in dict(luz="Entra. A luz é para quem estiver perdido.",filha="Eu tinha uma filha. Clara. Ela guardava tudo numa caixa azul.",casa="Ficou na nossa casa, a leste daqui. Minhas pernas não chegam mais lá.",bicho="O bicho nunca saiu de lá. Ele escuta pelas janelas.",promete="Você traz? É a última coisa que eu peço.",espero="Eu espero. Esperar eu sei.").items():
    a=fala(f,26,98,"pt-br+m3"); x=np.arange(len(a))/R; e=lp(np.abs(a),12); save("joa_"+n,rev(lp(a*(1+.22*np.sin(2*np.pi*5.2*x))+bp(rng.standard_normal(len(a)),500,3000)*e*.5,4200),.6,.08),.78)      # muito velho, a voz treme
# ---- gigante ----
rng=np.random.default_rng(41)
# 62 s: um piano sozinho e cordas que entram por baixo, para a despedida na nevoa
d=62; M=np.zeros(int(d*R))
def nota_g(q,n,dur,f,a):
    k=int(q*R); y=t(dur); h=440*2**((n-69)/12); w=(sum(np.sin(2*np.pi*h*(j+1)*(1+.0004*j*j)*y)*np.exp(-y*(.9+.55*j))/(j+1)**1.5 for j in range(6))*np.minimum(1,y/.006) if f else (np.sin(2*np.pi*h*y+.35*np.sin(2*np.pi*4.6*y))+.4*np.sin(4*np.pi*h*y)+.18*np.sin(6*np.pi*h*y))*np.sin(np.pi*np.clip(y/dur,0,1))**1.2)*a; m=min(len(w),len(M)-k); M[k:k+m]+=w[:m]
ac=[(50,57,65),(46,53,62),(53,60,69),(48,55,64)]; mel=[69,None,72,74,72,None,69,67,65,None,69,72,76,None,74,72]
for c in range(7):
    q=2+c*8; b=ac[c%4]
    for j,n in enumerate(b): nota_g(q+j*.5,n,7,1,.20)
    if c>0:
        for j,n in enumerate(b): nota_g(q-.5,n-12 if j==0 else n,9,0,.05+.018*min(c,4))
    for j in range(4):
        n=mel[(c*4+j)%16]
        if n and c<6: nota_g(q+2+j*1.5,n+(12 if c in(3,4) and j==3 else 0),5,1,.26)
M=rev(M,4.0,.55)[:len(M)]; M[-6*R:]*=np.linspace(1,0,6*R); save("musica_gigante",M,.72)
# ---- luzes ----
rng=np.random.default_rng(42)
save("luz_pedido",radio(fala("Se alguém estiver ouvindo. Por favor. Não apague as luzes. Eles estão aqui.",50,104,"pt-br+f2")),.75)
for n,f in dict(g1="Dia três. Somos onze aqui embaixo. Eles não entram onde tem luz. O primeiro número é um.",g2="Dia dezenove. O gerador só aguenta duas salas. Hoje sorteamos quem dorme no escuro. O segundo número é sete.",g3="Dia quarenta. Sobrei eu. Vou deixar a mensagem tocando. Ninguém deve desligar. O último número é zero.").items(): save("luz_"+n,radio(fala(f,50,122 if n!="g3" else 100,"pt-br+f2")),.75)
for n,f in dict(parou="Parou. Seis anos escutando essa fita, e hoje ela parou. Quem está aí?",saia="Você apagou as luzes. Saia daí. Agora.",nome="Você saiu. Meu nome é Íris. Estou numa barraca ao pé do mirante velho. Minhas pernas não sobem mais. Preciso de alguém que suba por mim.").items():
    a=fala(f,38,112,"pt-br+f4"); a=np.pad(a,(int(.25*R),int(.3*R))); save("iris_"+n,np.tanh(bp(a/np.abs(a).max(),260,3600)*2.2)+bp(nz(len(a)/R+.01)[:len(a)],900,5000)*.05,.75)      # ao vivo: mais limpa que a fita
# ---- migracao ----
rng=np.random.default_rng(43)
for n,f in dict(conta="Onze anos contando patas. Minhas pernas desistiram antes de mim.",hoje="Eles passam hoje, no fim da tarde. Acho que é a última vez. Se ninguém registrar, é como se não tivesse acontecido.",tres="Três postos. Três pegadas. Três espécies na foto. E o alto do vale, antes do sol cair.",leve="Leve o meu caderno e a câmera. Eles pesam menos que as minhas pernas.",chao="Eu senti daqui. O chão contou antes de você.",sempre="Ele sempre olha. Achei que ninguém ia acreditar em mim.",diario="O caderno é seu. Agora são onze anos e um dia.").items():
    a=fala(f,38,108,"pt-br+f4"); save("iris_"+n,rev(bp(a/np.abs(a).max(),110,6000),.5,.10),.8)
for n,f in dict(olha="Não me conte agora. Só olha.",corre="Já ouço daqui. Suba. Suba!").items():
    a=fala(f,38,112,"pt-br+f4"); a=np.pad(a,(int(.25*R),int(.3*R))); save("iris_"+n,np.tanh(bp(a/np.abs(a).max(),260,3600)*2.2)+bp(nz(len(a)/R+.01)[:len(a)],900,5000)*.05,.75)
# 88 s: cordas largas em re maior, uma trompa distante e o tambor surdo dos passos
d=88; M=np.zeros(int(d*R))
def nota_m(q,n,dur,tipo,a):
    k=int(q*R); y=t(dur); h=440*2**((n-69)/12)
    if tipo==0: w=sum(np.sin(2*np.pi*h*j*(1+e)*y+j+.25*np.sin(2*np.pi*4.8*y))/j**1.7 for j in range(1,6) for e in(-.0018,.0016))*.5*np.sin(np.pi*np.clip(y/dur,0,1))**.8
    elif tipo==1: w=np.tanh(1.3*sum(np.sin(2*np.pi*h*j*y)/j**1.4 for j in range(1,6)))*np.interp(y,[0,.35,dur*.6,dur],[0,1,.8,0])
    else: w=np.sin(2*np.pi*np.cumsum(np.interp(y,[0,.12,dur],[82,46,38]))/R)*np.exp(-y*4.5)
    m=min(len(w),len(M)-k); M[k:k+m]+=w[:m]*a
ac=[(38,57,62,66),(35,54,62,66),(43,59,62,67),(45,57,61,64)]; mel=[69,74,78,76,74,71,69,None,71,74,79,78,76,73,69,None]
for c in range(10):
    q=1+c*8; f=min(1,.45+.12*c)*(1 if c<8 else .6)
    for j,n in enumerate(ac[c%4]): nota_m(q-.6,n,9.6,0,(.30 if j==0 else .16)*f)
    if c>3:
        for n in ac[c%4][1:]: nota_m(q-.6,n+12,9.6,0,.07*f)
    if c>1:
        for j in range(4):
            n=mel[(c*4+j)%16]
            if n: nota_m(q+j*2,n-(12 if c<5 else 0),2.6,1,.13*f)
    for j in range(4): nota_m(q+j*2,0,1.4,2,.30*f); nota_m(q+j*2+.42,0,1.1,2,.15*f)
M=rev(M,4.5,.5)[:len(M)]; M[-6*R:]*=np.linspace(1,0,6*R); save("musica_migracao",M,.75)

# ---- chamada ----
rng=np.random.default_rng(44)
# o sino da escola: um martelo eletrico numa campana de ferro, com o eco do corredor
d=5.0; x=t(d); b=np.zeros(len(x))
for k in range(int(4.2*17)):
    i=int((k/17+rng.normal(0,.0012))*R)
    if i<0: continue
    y=x[:len(x)-i]; b[i:]+=sum(a*np.sin(2*np.pi*f*y+f)*np.exp(-y*q) for f,a,q in((1180,1,5),(1874,.7,7),(2960,.5,10),(4410,.3,16)))*(.8+.2*rng.random())
save("sino_escola",rev(np.tanh(b/np.abs(b).max()*1.6),2.2,.35),.75)
# talheres e panelas no azulejo
d=1.4; x=t(d); p=np.zeros(len(x))
for k in range(16):
    i=int(rng.uniform(0,.55)*R*(k/16)**.6); y=x[:len(x)-i]; f=rng.uniform(1900,6200); p[i:]+=np.sin(2*np.pi*f*y)*np.exp(-y*rng.uniform(14,40))*rng.uniform(.3,1)
save("talheres",rev(p+bp(nz(d),2500,9000)*np.exp(-x*30)*.5,1.1,.22),.7)
# o corpo do bicho contra a porta de aco da camara fria
d=1.6; x=t(d); save("batida_aco",rev(np.tanh(2*(tone(np.interp(x,[0,.1,1.6],[96,58,44]))*np.exp(-x*7)+.5*np.sin(2*np.pi*213*x)*np.exp(-x*9)+.3*np.sin(2*np.pi*371*x)*np.exp(-x*13)+lp(nz(d),500)*np.exp(-x*22)*1.6)),1.6,.3),.9)
def longe(a,k=2.0): a=np.pad(a,(int(.2*R),int(.3*R))); return np.tanh(bp(a/np.abs(a).max(),280,3200)*k)+bp(nz(len(a)/R+.01)[:len(a)],900,5000)*.06
for n,v,p,s,f in(("cha_1","pt-br+f2",44,112,"Presente. Quem está lendo isso?"),("cha_2","pt-br+m1",30,122,"Presente."),("cha_3","pt-br+f5",54,118,"Presente, professora."),("cha_4","pt-br+m4",24,110,"Presente."),("cha_5","pt-br+m7",38,108,"Aqui. Presente."),
    ("cha_6","pt-br+f4",40,112,"Somos dezenove. Nunca desligamos o rádio."),("cha_nino1","pt-br+m2",34,96,"Presente."),("cha_nino2","pt-br+m2",34,106,"Ela apitou três vezes, lá longe. Eu corri para o outro lado, como ela mandou."),("cha_nino3","pt-br+m2",34,104,"Vinte e dois anos esperando alguém terminar essa chamada.")):
    save(n,longe(fala(f,p,s,v)),.78)

# ---- carga ----
rng=np.random.default_rng(45)
# o motor a diesel, em marcha lenta; o jogo muda o tom com a velocidade
d=3.0; x=t(d); g=np.zeros(len(x))
for k in range(int(d*14)):
    i=int((k/14+rng.normal(0,.0015))*R)
    if i<0: continue
    y=x[:len(x)-i]; g[i:]+=(np.sin(2*np.pi*58*y)*np.exp(-y*26)+.6*np.sin(2*np.pi*131*y)*np.exp(-y*40))*(1+.25*(k%4==0))
save("motor_loop",loop(np.tanh(g*1.5)+lp(nz(d),260)*.5+bp(nz(d),900,2600)*.05*(.6+.4*np.sin(2*np.pi*14*x)),.3),.7)
# o arranque: a bateria fraca gira, gira, e pega
d=2.2; x=t(d); f=np.interp(x,[0,.4,1.3,1.5,2.2],[5,7,8.5,14,17]); ph=2*np.pi*np.cumsum(f)/R; b=np.maximum(0,np.sin(ph))**3
save("motor_pega",np.tanh(1.8*(b*(tone(np.interp(x,[0,1.4,2.2],[70,95,62]))+.5*bp(nz(d),300,1400))+lp(nz(d),220)*np.interp(x,[0,1.4,1.6,2.2],[0,0,1,.6])))*np.interp(x,[0,.05,2.0,2.2],[0,1,1,0]),.8)
d=1.6; x=t(d); f=np.interp(x,[0,1.6],[13,2]); ph=2*np.pi*np.cumsum(f)/R; save("motor_morre",np.tanh(1.6*np.maximum(0,np.sin(ph))**3*(tone(np.interp(x,[0,1.6],[62,30]))+.4*bp(nz(d),200,900)))*np.interp(x,[0,1.3,1.6],[1,.5,0]),.8)
# o filhote: um choro rouco, que quebra no fim
for n,(d,a,b_,c) in enumerate(((1.5,330,470,250),(1.1,390,520,310),(2.0,300,430,190))):
    x=t(d); f=np.interp(x,[0,d*.25,d*.6,d],[a,b_,(a+b_)/2,c])*(1+.05*np.sin(2*np.pi*27*x)+.02*np.sin(2*np.pi*6*x))
    save(f"choro_rex{n+1}",rev(np.tanh(1.6*(tone(f)+.6*tone(f*2)+.35*tone(f*3)+bp(nz(d),400,1900)*.5))*np.interp(x,[0,.07,d*.7,d],[0,1,.7,0]),1.0,.25),.65)

# ---- isca ----
rng=np.random.default_rng(46)
# o sino de madeira no pescoco do Velho: duas batidas ocas
d=1.0; x=t(d); a=np.zeros(len(x))
for q,g,f in ((.01,1,612),(.20,.7,585),(.33,.35,612)):
    y=np.maximum(0,x-q); a+=np.where(x>=q,1,0)*g*(np.sin(2*np.pi*f*y)*np.exp(-y*22)+.6*np.sin(2*np.pi*f*2.42*y)*np.exp(-y*34)+bp(nz(d),700,2600)*np.exp(-y*90)*.8)
save("sino_pau",rev(a,.9,.22),.8)
# osso que quebra e carne que rasga
d=1.3; x=t(d); a=bp(nz(d),180,1500)*np.interp(x,[0,.05,.5,d],[0,.5,.25,0])*(.6+.4*np.sin(2*np.pi*9*x))
for q,g in ((.06,1),(.17,.6),(.41,.9),(.46,.5),(.80,.5)): a+=np.where(x>=q,np.exp(-np.maximum(0,x-q)*70),0)*g*(bp(nz(d),400,5200)*1.6+np.sin(2*np.pi*210*x))
save("osso_quebra",rev(np.tanh(a*1.5),.8,.2),.85)
# o Velho: um trombone fundo e cansado
d=2.6; x=t(d); f=np.interp(x,[0,.3,1.4,d],[92,118,108,74])*(1+.02*np.sin(2*np.pi*5*x)); save("velho_canto",rev((tone(f)+.7*tone(f*2)+.45*tone(f*3)+.2*tone(f*5)+bp(nz(d),200,900)*.3)*np.interp(x,[0,.25,1.6,d],[0,1,.7,0]),1.8,.35),.75)
d=.9; x=t(d); a=sum(np.where(x>=q,np.exp(-np.maximum(0,x-q)*18),0)*g for q,g in((.02,1),(.30,.8),(.52,.55))); save("tosse",rev(bp(nz(d),260,2600)*a+.4*tone(x*0+150)*a,.7,.15),.75)
for n,(f,p,s,v) in dict(baixo=("Fala baixo. Ela não sai dali faz três dias.",60,118,"pt-br+f4"),fome=("Três dias sem comer. Ela, e nós.",22,104,"pt-br+m4"),para=("Parou. Ninguém se mexe.",60,120,"pt-br+f4"),segura=("Segura a tosse, Abílio.",60,126,"pt-br+f4"),
    sino=("Eu pus esse sino nele no dia em que ele ficou cego.",22,102,"pt-br+m4"),confiou=("Ele veio porque confiou em você.",60,112,"pt-br+f4"),irmao=("Foi esse bicho que levou o meu irmão.",60,114,"pt-br+f4"),ouve=("Escuta. O sino. O Velho ainda está lá.",22,104,"pt-br+m4")).items():
    save("isca_"+n,rev(lp(fala(f,p,s,v),5000),.8,.12),.78)

# ---- motor ----
rng=np.random.default_rng(47)
# a ultima gravacao de Heitor, numa fita gasta
for n,f in enumerate(("Aqui é Heitor Salles. Estação do Morro, noite doze. Sou o último.","A Gênesis perguntou se eles atacam por fome. Não. Eles atacam o barulho.","Eu liguei o motor para pedir socorro. Matei três pessoas com isso.","Marquei no mapa todos os lugares onde ainda tem gente. Está atrás do rádio.","Se você ligou isto, eles já estão aí. Deixe o motor roncar e saia andando.")):
    a=fala(f,30,118,"pt-br+m5"); a=bp(a/np.abs(a).max(),280,2900)
    save(f"mot_{n+1}",rev(np.tanh(a*2.2)+bp(nz(len(a)/R),500,3500)[:len(a)]*.05,.5,.12),.78)

# ---- refeitorio ----
rng=np.random.default_rng(48)
# o aviso gravado: tres notas de saguao de aeroporto e uma voz gentil demais, num alto-falante velho
d=1.9; x=t(d); s_=sum(np.where(x>=q,np.exp(-np.maximum(0,x-q)*3.2),0)*np.sin(2*np.pi*f*np.maximum(0,x-q)) for q,f in((.05,784),(.45,659),(.85,523)))*.5
def caixa(a): a=bp(a/np.abs(a).max(),380,3400); return np.tanh(a*2.0)
v_=[fala(f,58,112,"pt-br+f2") for f in("Atenção, funcionários.","Permaneçam no refeitório.","O transporte está a caminho.")]
pausa=np.zeros(int(.55*R)); um=np.concatenate([s_]+sum([[caixa(a),pausa] for a in v_],[])); tudo=np.concatenate([um,np.zeros(int(.5*R)),um])
n_=len(tudo); w_=np.interp(np.arange(n_)+np.sin(np.arange(n_)/R*2*np.pi*.7)*26,np.arange(n_),tudo)      # a fita esticada, que oscila
save("ref_aviso",rev(w_+bp(nz(n_/R+.01)[:n_],600,3500)*.03,1.6,.32),.8)
# a fita do despacho
for n,(f,p,s,v) in enumerate((("Despacho, aqui é Cássio, ônibus dois. Tanque cheio, quarenta e um lugares. Posso buscar o pessoal?",26,122,"pt-br+m3"),("Negativo, Cássio. Recolha cancelada.",50,112,"pt-br+f5"),("Como, cancelada? Eles estão no refeitório, esperando.",28,124,"pt-br+m3"),
    ("Vão continuar esperando. Passe a corrente na porta e desça para o cais.",50,110,"pt-br+f5"),("Eu passei a corrente. A chave ficou no ônibus. Se alguém sair, que leve ele.",20,98,"pt-br+m3"))):
    a=fala(f,p,s,v); a=bp(a/np.abs(a).max(),300,3000); save(f"ref_{n+1}",rev(np.tanh(a*2.1)+bp(nz(len(a)/R+.01)[:len(a)],500,3500)*.05,.5,.12),.78)

# ---- navio ----
rng=np.random.default_rng(49)
# o casco adernando: ferro grosso torcendo, com harmonicos que escorregam
d=3.4; x=t(d); f0=46+13*np.sin(2*np.pi*.27*x+.6)+5*np.sin(2*np.pi*1.3*x); ph=2*np.pi*np.cumsum(f0)/R
a=sum(np.sin(ph*k+k)*g for k,g in((1,1),(2.02,.7),(3.1,.55),(5.3,.35),(7.9,.22)))*(1+.5*np.sin(2*np.pi*(5+3*np.sin(x))*x))
a=np.tanh(a*1.3)+bp(nz(d+.01)[:len(x)],300,1300)*.5*np.abs(np.sin(ph*.5))**3
save("nav_gemido",rev(a*np.minimum(1,x/.35)*np.minimum(1,(d-x)/1.0),2.2,.4),.85)
# o apito do navio, ao longe
d=4.0; x=t(d); a=sum(np.sin(2*np.pi*f*x+np.sin(2*np.pi*4.5*x)*.3)*g for f,g in((87,1),(130.5,.7),(174,.5),(261,.3),(348,.16)))
save("nav_apito",rev(lp(np.tanh(a),900)*np.minimum(1,x/.25)*np.minimum(1,(d-x)/.7),3.0,.55),.8)
# a carga correndo no trilho, cada vez mais rapida
d=2.2; x=t(d); v=(x/d)**1.4; r_=bp(nz(d+.01)[:len(x)],90,2600)*v; g_=np.sin(2*np.pi*np.cumsum(9+46*v)/R); r_*=.55+.45*np.sign(g_)*np.abs(g_)**.4
s_=np.sin(2*np.pi*np.cumsum(620+500*v+60*np.sin(2*np.pi*7*x))/R)*.22*v
save("nav_corre",rev(r_+s_,1.2,.25),.9)
# e batendo no costado
d=2.6; x=t(d); a=sum(np.sin(2*np.pi*f*x)*np.exp(-x*k)*g for f,k,g in((41,4,1.4),(67,5,1),(118,6,.7),(203,7,.5),(371,8,.35),(655,11,.25),(1120,15,.15)))+lp(nz(d+.01)[:len(x)],1800)*np.exp(-x*16)*1.6
save("nav_bate",rev(np.tanh(a*1.2),2.6,.4),.95)
# o casco que range quando ninguem mexe
d=2.8; x=t(d); f0=150+70*np.sin(2*np.pi*.4*x)+25*np.sin(2*np.pi*2.1*x); ph=2*np.pi*np.cumsum(f0)/R
a=(np.abs(np.sin(ph*.5))**14)*np.sin(ph*3.7)*np.maximum(0,np.sin(2*np.pi*.36*x))**.6
save("nav_range",rev(bp(a,120,2400),2.4,.5),.7)
# a fita da capita
for n,(f,p,s,v) in enumerate((("Cais, aqui é a capitã Odete. O porão está cheio. Cadê o meu pessoal?",34,116,"pt-br+f3"),("Não tem pessoal, capitã. A carga é a viagem. Saia com a maré.",50,110,"pt-br+f5"),("A carga respira. E ela chamou o meu imediato pelo nome.",28,102,"pt-br+f3"),
    ("Uma mulher me achou no rádio, na dezessete. Disse: se isso sair da ilha, não para mais.",30,108,"pt-br+f3"),("Então eu abri o lastro e encalhei o navio. Daqui não sai.",26,98,"pt-br+f3"))):
    a=fala(f,p,s,v); a=bp(a/np.abs(a).max(),300,3000); save(f"nav_{n+1}",rev(np.tanh(a*2.1)+bp(nz(len(a)/R+.01)[:len(a)],500,3500)*.05,.5,.12),.78)

# ---- cheia ----
rng=np.random.default_rng(50)
# trovao: o estalo e o ronco que rola
d=6.0; x=t(d); a=bp(nz(d+.01)[:len(x)],60,2600)*np.exp(-x*9)*1.6+lp(nz(d+.01)[:len(x)],140)*3.2*np.exp(-x*.75)*(.55+.45*np.sin(2*np.pi*1.3*x+2*np.sin(2*np.pi*.4*x)))
save("che_trovao",rev(np.tanh(a*1.3),3.2,.4),.92)
# agua correndo dentro de concreto (laco)
d=8.0; x=t(d+1.0); a=bp(nz(d+1.01)[:len(x)],180,1500)*(.7+.3*np.sin(2*np.pi*.5*x))+bp(nz(d+1.01)[:len(x)],2200,6000)*.28*(.6+.4*np.sin(2*np.pi*1.25*x+1))+lp(nz(d+1.01)[:len(x)],160)*1.4
n=int(R*d); k=int(R*1.0); f=np.linspace(0,1,k); b=a[:n].copy(); b[:k]=a[:k]*f+a[n:n+k]*(1-f); save("che_agua_loop",b,.7,False)
# a onda: ronco fundo que nao para (laco)
d=6.0; x=t(d+1.0); a=lp(nz(d+1.01)[:len(x)],260)*3.0*(.75+.25*np.sin(2*np.pi*2*x))+bp(nz(d+1.01)[:len(x)],300,3200)*.8*(.7+.3*np.sin(2*np.pi*3.5*x))
n=int(R*d); b=a[:n].copy(); b[:k]=a[:k]*f+a[n:n+k]*(1-f); save("che_onda_loop",np.tanh(b*1.2),.9,False)
# volante enferrujado
d=1.9; x=t(d); f0=310+90*np.sin(2*np.pi*1.1*x)+30*np.sin(2*np.pi*3.7*x); ph=2*np.pi*np.cumsum(f0)/R
a=(np.abs(np.sin(ph*.5))**9)*np.sin(ph*2.3)*(.4+.6*np.abs(np.sin(2*np.pi*1.05*x)))+bp(nz(d+.01)[:len(x)],500,2400)*.25
save("che_valvula",rev(a*np.minimum(1,x/.05)*np.minimum(1,(d-x)/.2),1.4,.3),.75)
# comporta de aco caindo no trilho
d=2.8; x=t(d); g_=bp(nz(d+.01)[:len(x)],200,2400)*np.minimum(1,x/.3)*(x<.36)*.7; y=np.maximum(0,x-.36)
a=g_+(x>=.36)*(sum(np.sin(2*np.pi*f_*y)*np.exp(-y*k_)*q for f_,k_,q in((38,4,1.5),(74,5,1.1),(131,5,.8),(247,7,.5),(419,8,.4),(880,12,.2)))+lp(nz(d+.01)[:len(x)],2200)*np.exp(-y*18)*1.5)
save("che_comporta",rev(np.tanh(a*1.2),2.4,.35),.95)
# a fita de Jurandir, e a voz que vem do cano
for n_,(f_,p_,s_,v_) in enumerate((("Jurandir, da drenagem. A represa abriu as comportas de novo. Ninguém mandou.",30,112,"pt-br+m3"),("Vazia, os ligeiros descem. Cheia, o grande sobe. Não tem hora boa para passar.",28,108,"pt-br+m3"),
    ("Ontem a Nair me chamou, do fundo do cano. Pelo nome.",24,98,"pt-br+m3"),("A Nair estava do meu lado. Ela também ouviu.",22,94,"pt-br+m3"),("Se a voz vier do cano, não respondam.",20,92,"pt-br+m3"))):
    a=fala(f_,p_,s_,v_); a=bp(a/np.abs(a).max(),300,3000); save(f"che_{n_+1}",rev(np.tanh(a*2.0)+bp(nz(len(a)/R+.01)[:len(a)],500,3500)*.05,.5,.12),.78)
a=fala("Nair? Você ainda está aí?",26,86,"pt-br+m3"); a=bp(a/np.abs(a).max(),140,1100); x=np.arange(len(a))/R; a=a*(1+.35*np.sin(2*np.pi*31*x)); save("che_6",rev(np.tanh(a*1.8),4.2,.75),.8)

# ---- represa ----
rng=np.random.default_rng(61)
def laco(a,d,k_=1.0):
    n=int(R*d); k=int(R*k_); f=np.linspace(0,1,k); b=a[:n].copy(); b[:k]=a[:k]*f+a[n:n+k]*(1-f); return b
# maquina ligada: zumbido de rede, pas passando e ferro que treme (laco)
d=6.0; x=t(d+1.0); a=sum(np.sin(2*np.pi*f_*x+k_)*g_ for f_,k_,g_ in((60,0,1.2),(120,1,.8),(180,2,.35),(30,.4,.9),(240,1.4,.2)))*(1+.18*np.sin(2*np.pi*7*x))
a+=lp(nz(d+1.01)[:len(x)],420)*2.4*(.7+.3*np.sin(2*np.pi*14*x))+bp(nz(d+1.01)[:len(x)],900,3600)*.35
save("rep_maquina_loop",laco(np.tanh(a*.7),d),.9,False)
# ligar: o rele, a agua chegando e a rotacao subindo
d=5.0; x=t(d); v=np.minimum(1,x/4.2)**1.6; ph=2*np.pi*np.cumsum(8+52*v)/R
a=(np.sin(ph)+.6*np.sin(2*ph)+.3*np.sin(4*ph))*v+bp(nz(d+.01)[:len(x)],200,3000)*.9*v+sum(np.sin(2*np.pi*f_*x)*np.exp(-x*k_)*g_ for f_,k_,g_ in((70,9,1.2),(410,20,.7),(1330,34,.4)))
save("rep_liga",rev(np.tanh(a)*np.minimum(1,(d-x)/.9),2.0,.35),.92)
# e parar: a mesma coisa morrendo, ate sobrar o eco
d=6.0; x=t(d); v=np.maximum(0,1-x/5.0)**1.5; ph=2*np.pi*np.cumsum(5+55*v)/R
a=(np.sin(ph)+.6*np.sin(2*ph)+.3*np.sin(4*ph))*v**.6+bp(nz(d+.01)[:len(x)],200,2200)*.8*v; a+=(np.abs(np.sin(ph*.25))**20)*np.sin(ph*5.3)*.4*np.sqrt(v)
save("rep_para",rev(np.tanh(a),3.4,.45),.9)
# a quinta: funda, lenta e lisa, quase uma nota (laco)
d=8.0; x=t(d+1.0); a=sum(np.sin(2*np.pi*f_*x+k_)*g_ for f_,k_,g_ in((36,0,1.3),(54,1,.7),(72,2,.5),(108,.5,.25)))*(1+.25*np.sin(2*np.pi*.5*x))+lp(nz(d+1.01)[:len(x)],180)*1.6
save("rep_quinta_loop",laco(np.tanh(a*.8),d),.85,False)
# o registro de Zulmira
for n_,(f_,p_,s_,v_) in enumerate((("Zulmira, turno da noite. Quatro máquinas na planta. Cinco no painel.",32,112,"pt-br+f4"),("A quinta não para nunca. Quando ela pede água, as comportas abrem sozinhas.",30,108,"pt-br+f4"),
    ("Perguntei para onde vai a luz dela. Mandaram eu contar só até quatro.",28,104,"pt-br+f4"),("Ontem baixei o lago, para limpar a grade. Vi o que tem no fundo.",24,96,"pt-br+f4"),("Enchi de novo. Deus me perdoe. Eu enchi de novo.",20,88,"pt-br+f4"))):
    a=fala(f_,p_,s_,v_); a=bp(a/np.abs(a).max(),300,3000); save(f"rep_{n_+1}",rev(np.tanh(a*2.0)+bp(nz(len(a)/R+.01)[:len(a)],500,3500)*.05,.5,.12),.78)

# ---- extincao ----
rng=np.random.default_rng(51)
# o incendio: ronco fundo, sopro e estalos (laco)
d=9.0; x=t(d+1.0); N=len(x); lento=lp(nz(d+1.01)[:N],3)*60
a=lp(nz(d+1.01)[:N],150)*2.6*(.7+.3*np.clip(lento,-1,1))+bp(nz(d+1.01)[:N],250,1100)*.55*(.7+.3*np.sin(2*np.pi*.4*x))
for _ in range(210):
    i=int(rng.uniform(0,N-3000)); m=int(rng.uniform(200,2600)); a[i:i+m]+=bp(rng.standard_normal(m),900,rng.uniform(3000,9000))*np.exp(-np.arange(m)/(m*.16))*rng.uniform(.3,2.0)
n=int(R*d); k=int(R*1.0); f=np.linspace(0,1,k); b=a[:n].copy(); b[:k]=a[:k]*f+a[n:n+k]*(1-f); save("ext_fogo_loop",np.tanh(b*.9),.8,False)
# agua batendo no fogo
d=3.4; x=t(d); a=bp(nz(d+.01)[:len(x)],1400,9000)*np.minimum(1,x/.12)*np.exp(-x*1.1)*1.4+lp(nz(d+.01)[:len(x)],240)*1.6*np.exp(-x*2.2)
save("ext_vapor",rev(np.tanh(a),1.6,.25),.85)
# sino de bronze
d=3.6; x=t(d); f0=392
a=sum(np.sin(2*np.pi*f0*q*x+.3*q)*np.exp(-x*k_)*v for q,k_,v in((.5,.7,.6),(1,.9,1),(1.19,1.3,.7),(1.5,1.7,.45),(2,2.2,.6),(2.74,3.4,.35),(3.76,5,.25),(5.2,9,.2)))+bp(nz(d+.01)[:len(x)],1500,7000)*np.exp(-x*60)*1.2
save("ext_sino",rev(a,2.2,.25),.9)
# tosse funda, duas vezes
def tosse_(d,p): x=t(d); return (bp(rng.standard_normal(len(x)),350,2600)*1.0+np.sign(np.sin(2*np.pi*p*x))*.35)*np.minimum(1,x/.012)*np.exp(-x*13)
a=np.zeros(int(R*1.5))
for i_,p_,v_ in((.02,130,1),(.34,118,.85),(.86,125,.7)):
    c=bp(tosse_(.36,p_),220,3000)*v_; k=int(i_*R); a[k:k+len(c)]+=c
save("ext_tosse",rev(np.tanh(a*2.2),.4,.12),.85)
# o alto-falante e a fita de Aurelio
def altof(s): a=fala(s,40,118,"pt-br+f2"); a=bp(a/np.abs(a).max(),420,3000); return rev(np.tanh(a*2.8),2.8,.45)
save("ext_1",altof("Protocolo de Extinção. Nenhuma resposta há nove noites. Queima em andamento."),.9)
for n_,(f_,p_,s_) in enumerate((("Aurélio, operador do protocolo. Toda noite a máquina pergunta se ainda há alguém.",34,112),("Se ninguém responde nove noites seguidas, ela queima a mata inteira. Com tudo dentro.",32,106),
    ("Eu não aguento mais. Pus a torre da montanha para responder por mim.",28,100),("Não desliguem a torre.",25,92))):
    a=fala(f_,p_,s_,"pt-br+m2"); a=bp(a/np.abs(a).max(),280,3200); save(f"ext_{n_+2}",rev(np.tanh(a*2.0)+bp(nz(len(a)/R+.01)[:len(a)],500,3500)*.05,.5,.12),.78)
save("ext_6",altof("Presença confirmada. Queima suspensa. Próxima chamada em vinte e quatro horas."),.85)

# ---- gelo ----
rng=np.random.default_rng(52)
# vento de nevasca (laco): sopro largo e um assobio que sobe e desce
d=12.0; x=t(d+1.5); N=len(x); l_=.6+.4*np.sin(2*np.pi*x/6.0)*np.sin(2*np.pi*x/4.0+1)
f_=430+150*np.sin(2*np.pi*x/6.0)+70*np.sin(2*np.pi*x/2.4+.7); a=lp(nz(d+1.51)[:N],420)*2.0*l_+bp(nz(d+1.51)[:N],500,2600)*.45*l_+np.sin(2*np.pi*np.cumsum(f_)/R+lp(nz(d+1.51)[:N],40)*26)*.10*l_**2
n=int(R*d); k=int(R*1.5); f=np.linspace(0,1,k); b=a[:n].copy(); b[:k]=a[:k]*f+a[n:n+k]*(1-f); save("gelo_vento_loop",b,.7,False)
# gelo trincando: o estalo que corre pelo lago e desce de tom
d=2.4; x=t(d); a=np.zeros(len(x))
for q,g,f0 in((0,1,2600),(.10,.6,1900),(.27,.45,3100),(.52,.25,1500)):
    y=np.maximum(0,x-q); a+=(x>=q)*g*(np.sin(2*np.pi*(240*y+(f0-240)*(1-np.exp(-y*16))/16))*np.exp(-y*7)+bp(nz(d+.01)[:len(x)],1500,8000)*np.exp(-y*70)*1.3)
save("gelo_racha",rev(np.tanh(a*1.2),2.6,.35),.85)
# gelo quebrando: pancada, placas e agua
d=2.8; x=t(d); a=lp(nz(d+.01)[:len(x)],260)*3*np.exp(-x*6)+bp(nz(d+.01)[:len(x)],1200,9000)*np.exp(-x*14)*1.6
for _ in range(26):
    q=rng.uniform(.02,1.3); y=np.maximum(0,x-q); a+=(x>=q)*np.sin(2*np.pi*rng.uniform(900,4200)*y)*np.exp(-y*rng.uniform(18,50))*rng.uniform(.1,.4)
a+=bp(nz(d+.01)[:len(x)],300,1800)*np.maximum(0,np.minimum(1,(x-.15)/.2))*np.exp(-np.maximum(0,x-.3)*2.2)*(.7+.3*np.sin(2*np.pi*5*x))
save("lago_quebra",rev(np.tanh(a*1.2),1.8,.25),.95)
# riscar e acender o lampiao
d=1.3; x=t(d); a=bp(nz(d+.01)[:len(x)],2500,9000)*(x<.22)*(.4+.6*rng.random(len(x)))+bp(nz(d+.01)[:len(x)],250,2200)*np.maximum(0,np.minimum(1,(x-.2)/.05))*np.exp(-np.maximum(0,x-.25)*4)*1.3
save("gelo_acende",rev(a,.4,.12),.7)
# o grito do Criolofossauro: trombeta rouca pela crista
d=2.3; x=t(d); f_=250+230*np.exp(-((x-.55)/.38)**2)+90*np.exp(-((x-1.35)/.30)**2)+14*np.sin(2*np.pi*23*x); ph=2*np.pi*np.cumsum(f_)/R
a=sum(np.sin(ph*k_+k_*.4)*g_ for k_,g_ in((.5,.5),(1,1),(2,.75),(3,.5),(4,.34),(6,.2)))*(1+.55*np.sign(np.sin(2*np.pi*37*x+3*np.sin(2*np.pi*1.2*x)))*np.minimum(1,x/.8))
a=(np.tanh(a*1.1)+bp(nz(d+.01)[:len(x)],700,4200)*.5)*np.minimum(1,x/.07)*np.minimum(1,(d-x)/.55)
save("crio_grito",rev(bp(a,150,4800),2.6,.42),.92)
# ---- a noite mais longa, e as cobras ----
rng=np.random.default_rng(61)
# aurora (laco): um coro de vidro muito baixo, que sobe e desce, com estalos secos
d=14.0; x=t(d+2.0); N=len(x); a=np.zeros(N)
for f0,g,p in((110,1,3),(164.8,.7,4.5),(220,.55,7),(329.6,.35,3.6),(493.9,.22,5.5),(987.8,.07,2.8)):
    a+=g*np.sin(2*np.pi*(f0*x+.35*np.sin(2*np.pi*x*.21+f0)))*(.45+.55*np.sin(2*np.pi*x/p+f0)**2)
a+=bp(nz(d+2.01)[:N],2400,6000)*.10*(.5+.5*np.sin(2*np.pi*x/5)); e_=np.zeros(N)
for q in rng.uniform(.5,d,26): y=np.maximum(0,x-q); e_+=(x>=q)*bp(nz(d+2.01)[:N],3000,9000)*np.exp(-y*170)*rng.uniform(.2,.9)
a=a+e_; n=int(R*d); k=int(R*2.0); f=np.linspace(0,1,k); b=a[:n].copy(); b[:k]=a[:k]*np.sqrt(f)+a[n:n+k]*np.sqrt(1-f); save("aurora_loop",b,.55,False)
# o ceu apaga: tudo desce de tom e some
d=3.4; x=t(d); f_=240*np.exp(-x*.9)+38; a=np.sin(2*np.pi*np.cumsum(f_)/R)*np.exp(-x*.9)+.5*np.sin(4.02*np.pi*np.cumsum(f_)/R)*np.exp(-x*1.4)+lp(nz(d+.01)[:len(x)],160)*2*np.exp(-x*1.2); save("ceu_apaga",rev(a,2.6,.4),.85)
# Nanuqsaurus: grave de peito, quase sem ar, com um ronco que pulsa
d=2.7; x=t(d); f_=62+46*np.exp(-((x-.7)/.5)**2)+5*np.sin(2*np.pi*17*x); ph=2*np.pi*np.cumsum(f_)/R
a=sum(np.sin(ph*k_+k_*.7)*g_ for k_,g_ in((1,1),(2,.8),(3,.6),(4,.45),(6,.3),(9,.18)))*(1+.6*np.sin(2*np.pi*23*x))+bp(nz(d+.01)[:len(x)],180,1500)*.7
save("nanuq_ronco",rev(np.tanh(a*.9)*np.minimum(1,x/.12)*np.minimum(1,(d-x)/.7),2.4,.4),.95)
# Leaellynasaura: dois pios curtos e um trinado
d=.9; x=t(d); a=np.zeros(len(x))
for q,l_,f0,f1 in((0,.09,2300,2900),(.15,.09,2500,3100),(.33,.34,2900,2100)):
    m=(x>=q)&(x<q+l_); y=(x[m]-q)/l_; f_=f0+(f1-f0)*y+(160*np.sin(2*np.pi*31*(x[m]-q)) if l_>.2 else 0); a[m]+=(np.sin(2*np.pi*np.cumsum(f_)/R)+.25*np.sin(4*np.pi*np.cumsum(f_)/R))*np.sin(np.pi*y)
save("leael_pio",rev(a,1.2,.3),.6)
# cobra: silvo que comeca seco e se alonga
d=1.7; x=t(d); a=bp(nz(d+.01)[:len(x)],3200,9500)*np.minimum(1,x/.05)*np.minimum(1,(d-x)/.7)*(.75+.25*np.sin(2*np.pi*11*x)); save("cobra_silvo",a,.6)
# o obturador da camera de chapa
d=.5; x=t(d); a=bp(nz(d+.01)[:len(x)],900,6000)*(np.exp(-x*90)+(x>.13)*np.exp(-np.maximum(0,x-.13)*70)*.8)+np.sin(2*np.pi*310*x)*np.exp(-x*40)*.3; save("chapa_abre",a,.7)
