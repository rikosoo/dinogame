"""O rugido do T. rex, criado do zero por sintese (nenhuma gravacao). Uso: python rugido_rex.py [pasta]
Imita uma garganta: pulsos graves e irregulares passam por uma boca que abre e fecha, com um grito rasgado e ar por cima."""
import numpy as np, os, sys
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, sosfiltfilt
OUT=sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(os.path.abspath(__file__)),"../jogo/sons")
R=44100
def rugido(d,seed,agudo=1.0,cauda=.5):
    g=np.random.default_rng(seed); n=int(R*d); x=np.arange(n)/R; u=x/d
    nz=lambda: g.standard_normal(n)
    filt=lambda s,a,b: sosfilt(butter(2,[a,b],"band",fs=R,output="sos"),s)
    def deriva(f): s=sosfiltfilt(butter(1,f,"low",fs=R,output="sos"),g.standard_normal(n+R))[R//2:R//2+n]; return s/(s.std()+1e-9)
    curva=lambda p,v: np.interp(u,p,v)
    # abre rosnando, estoura, segura com o folego falhando, desce em gargarejo
    forca=curva([0,.02,.08,.12,.17,.34,.42,.5,.66,.84,1],[0,.35,.5,.42,1,.86,.7,.95,.6,.28,0])**1.25*(1+.10*deriva(14))
    boca=curva([0,.08,.17,.4,.7,1],[.05,.2,1,.92,.55,.1])
    f0=curva([0,.08,.18,.42,.72,1],[46,60,108,96,70,38])*(1+.045*deriva(9)+.03*deriva(45))
    fase=np.cumsum(f0)/R; ciclo=np.floor(fase).astype(int); p=fase-ciclo
    altura=1+.38*g.standard_normal(ciclo[-1]+2)                       # cada pulso sai diferente do outro
    altura[1::2]*=.62                                                 # um forte, um fraco: a voz racha
    pulso=(np.exp(-p*7)-np.exp(-p*38))*altura[ciclo]
    ar=nz()*(.25+.75*np.exp(-p*5)*np.abs(altura[ciclo]))
    fonte=pulso*1.5+ar*.55
    # a boca: quatro ressonancias que sobem quando ela abre
    voz=np.zeros(n)
    for lo,hi,q,a in((170,330,.42,1.1),(420,820,.34,1.0),(1050,1750,.28,.62),(2300,3100,.25,.34)):
        for k,w in((lo,1-boca),(np.sqrt(lo*hi),1-np.abs(2*boca-1)),(hi,boca)):
            voz+=a*w*filt(fonte,k*(1-q),k*(1+q))
    voz/=np.abs(voz).max()
    rasgo=filt(np.tanh(5*voz)*(.5+.5*nz()),2600,8500); rasgo/=np.abs(rasgo).max(); rasgo*=curva([0,.12,.18,.5,.75,1],[0,.15,1,.75,.2,0])
    # o grito rasgado: duas vozes que nao afinam entre si, com caos
    h=f0*5.03*(1+.05*deriva(28)); caos=2.6*np.sin(2*np.pi*np.cumsum(f0*.5)/R)+1.3*deriva(320)
    gr=np.sin(2*np.pi*np.cumsum(h)/R+caos)+.7*np.sin(2*np.pi*np.cumsum(h*1.47)/R+1.4*caos)+.5*filt(nz(),700,3400)
    gr=filt(np.tanh(2.2*gr),380,4200)*curva([0,.1,.17,.4,.62,.8,1],[0,.05,1,.75,.4,.08,0])*agudo
    # o peito: grave que da para sentir, tremendo
    trem=1+.35*np.sin(2*np.pi*np.cumsum(23+4*deriva(3))/R)
    peito=np.sin(2*np.pi*fase*.5)+.8*np.sin(2*np.pi*fase)+.5*sosfilt(butter(2,130,"low",fs=R,output="sos"),nz())*4
    peito*=curva([0,.1,.2,.8,1],[.5,.8,1,.9,.5])
    y=np.tanh(1.9*(voz*1.15+gr*.34)*trem)*.8+rasgo*1.9+.62*np.tanh(peito*.8)
    y=np.tanh(1.05*y*forca)
    # o vale responde: ecos espalhados, sem passar do fim
    ir=np.zeros(int(R*1.3)); m=len(ir); tt=np.arange(m)/R
    ir=sosfilt(butter(1,2400,"low",fs=R,output="sos"),g.standard_normal(m))*np.exp(-tt*4.2)*np.minimum(tt/.03,1)
    w=np.fft.irfft(np.fft.rfft(y,n+m)*np.fft.rfft(ir,n+m),n+m)[:n]; y=y/np.abs(y).max()+cauda*w/np.abs(w).max()
    y=sosfilt(butter(2,28,"high",fs=R,output="sos"),y); k=int(.12*n); y[-k:]*=np.linspace(1,0,k)**1.4; y[:200]*=np.linspace(0,1,200)
    return y
def salva(nome,y,alvo):
    """alvo: volume medio em dB. Um limitador suave segura os picos."""
    a,b=.01,50.
    for _ in range(40):
        m=(a+b)/2; z=np.tanh(y*m)*.93; a,b=(m,b) if np.sqrt((z**2).mean())<10**(alvo/20) else (a,m)
    y=z
    wavfile.write(f"{OUT}/{nome}.wav",R,(np.clip(y,-1,1)*32767).astype("int16"))
salva("rugido",rugido(3.2,11),-9.0)
salva("rugido_curto",rugido(1.55,23,1.15,.35),-10.0)
salva("rugido_inteiro",rugido(6.5045,37,1.0,.6),-8.8)
