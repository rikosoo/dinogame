"""Desenhos de giz das criancas da cidade (papel) e das paredes (carvao, fundo transparente)."""
import os,random,math
from PIL import Image,ImageDraw
A=os.path.dirname(os.path.abspath(__file__)); exec(open(A+"/desenhos_iara.py").read().split("import os; D=")[0]); random.seed(43)
exec("def bicho"+open(A+"/desenhos_iara.py").read().split("def bicho")[1].split("\nV=")[0])
D=A+"/../jogo/texturas/"; V=(60,110,50); AZ=(50,80,140); VM=(170,40,30); PR=(30,28,34)
def fim(im,n): im.save(D+n+".png")
# o onibus que levou a escola, e o que ficou olhando
im,d=folha(); rab(d,60,190,330,290,(225,175,50),8,7); giz(d,[(55,186),(335,186),(335,296),(55,296),(55,186)],(120,80,20),7)
for k in range(5):
    x=88+k*50; giz(d,[(x-16,204),(x+16,204),(x+16,240),(x-16,240),(x-16,204)],(60,60,80),5); circ(d,x,224,8,(120,70,40),4)
for x in(115,275): circ(d,x,304,20,PR,8)
bicho(d,440,320,.62,(90,60,45)); giz(d,[(10,330),(510,328)],V,9)
for k in range(3): giz(d,[(20,215+k*24),(46,215+k*24)],(120,120,125),4)
fim(im,"desenho_onibus")
# a cabeca na janela do quarto
im,d=folha(); giz(d,[(120,60),(400,60),(400,290),(120,290),(120,60)],(110,60,30),10); rab(d,126,68,394,284,(40,45,75),9,8)
giz(d,[(400,150),(300,120),(225,128),(170,165),(165,200),(230,226),(400,240)],(95,60,42),13); rab(d,240,142,392,226,(95,60,42),10,8); giz(d,[(172,192),(250,196),(330,192)],(60,20,15),7)
for k in range(9): giz(d,[(178+k*17,190),(184+k*17,208),(191+k*17,190)],(235,228,210),5)
circ(d,262,150,11,(235,190,60),7); d.ellipse((258,143,266,158),fill=(10,8,8)); giz(d,[(20,350),(230,350),(230,322),(20,322),(20,350)],(150,60,60),7); circ(d,52,312,13,(120,70,40))
for s in(47,57): d.ellipse((s-2,308,s+2,313),fill=(20,14,14))
fim(im,"desenho_janela")
# a familia, e um riscado por cima
im,d=folha(); gente(d,120,335,150,AZ); gente(d,230,335,140,(150,60,110),cabelo=(130,80,30)); gente(d,330,335,86,(210,140,40)); gente(d,420,335,100,(60,120,70)); giz(d,[(20,342),(500,340)],V,9)
for k in range(26): giz(d,[(90+random.gauss(0,22),185+k*6),(150+random.gauss(0,22),182+k*6)],VM,6)
giz(d,[(245,240),(312,290)],(120,70,40)); circ(d,440,60,26,(220,150,30),8); fim(im,"desenho_familia")
# "ele escuta": orelha enorme e dedo na boca
im,d=folha(); bicho(d,190,330,1.35,(90,60,45)); circ(d,238,96,36,(200,120,100),8); circ(d,238,96,18,(120,50,40),7); gente(d,440,340,130,VM); giz(d,[(420,270),(440,246),(440,228)],(120,70,40),7)
for k in range(3): giz(d,[(392-k*32,225-k*10),(382-k*32,205-k*16),(392-k*32,182-k*22)],(110,110,125),4)
for a,b in(((382,222),(300,120)),((300,222),(388,122))): giz(d,[a,b],VM,8)
giz(d,[(20,344),(500,342)],V,9); fim(im,"desenho_escuta")
# o radio que chama com a voz de casa
im,d=folha(); giz(d,[(80,190),(250,190),(250,310),(80,310),(80,190)],(110,60,30),9); circ(d,130,250,32,PR,7); giz(d,[(180,215),(235,215)],PR,6); giz(d,[(180,240),(235,240)],PR,6); giz(d,[(230,188),(290,90)],PR,5)
for k in range(4): giz(d,[(290+k*24,120-k*6),(306+k*26,150),(290+k*24,190+k*6)],(170,40,30),5)
giz(d,[(420,120),(412,230)],(150,148,146),13); giz(d,[(412,230),(390,335)],(150,148,146),12); giz(d,[(412,230),(436,335)],(150,148,146),12); circ(d,420,92,28,(150,148,146),11); d.ellipse((408,90,432,116),fill=(24,10,10)); giz(d,[(418,150),(360,215),(330,250)],(150,148,146),9)
giz(d,[(20,344),(500,342)],V,9); fim(im,"desenho_radio")
# o mapa de um menino: onde ele passa
im,d=folha(); giz(d,[(40,350),(150,300),(150,150),(330,150),(330,60),(480,50)],(120,90,60),9)
for x,y,c in((90,230,VM),(220,90,AZ),(250,250,V),(420,140,(150,60,110))): giz(d,[(x-26,y+22),(x-26,y-12),(x,y-36),(x+26,y-12),(x+26,y+22),(x-26,y+22)],c,6)
for k in range(8):
    x=170+k*22; y=170+(k%2)*14
    for u in(-6,0,6): giz(d,[(x,y),(x+10,y+u)],PR,4)
giz(d,[(452,24),(500,80)],VM,8); giz(d,[(500,24),(452,80)],VM,8); fim(im,"desenho_mapa")
# --- paredes: carvao e tinta, sem papel
def muro(w=900,h=540): im=Image.new("RGBA",(w,h),(0,0,0,0)); return im,ImageDraw.Draw(im)
CV=(24,22,24); SG=(96,10,8)
im,d=muro(); bicho(d,370,500,2.9,CV); bicho(d,372,502,2.9,CV); gente(d,760,500,96,SG); gente(d,825,502,60,SG)
for k in range(23): x=70+(k//5)*62+(k%5)*11; y=70; giz(d,[(x,y),(x+2,y+52)] if k%5<4 else [(x-48,y+44),(x+4,y+8)],CV,5)
fim(im,"muro_rex")
im,d=muro()
for k in range(17):                                  # olhos na mata
    x,y=random.uniform(90,810),random.uniform(80,440); r=random.uniform(16,44); giz(d,[(x-r*1.6,y),(x,y-r),(x+r*1.6,y),(x,y+r),(x-r*1.6,y)],CV,6); d.ellipse((x-r*.2,y-r*.8,x+r*.2,y+r*.8),fill=SG+(255,))
giz(d,[(440,530),(440,430)],CV,7); circ(d,440,412,18,CV,6); fim(im,"muro_olhos")
im,d=muro()
for k in range(9):                                   # maos, uma menor que a outra
    x,y=100+k*88,150+random.uniform(0,220); e=1.25-k*.09
    d.ellipse((x-24*e,y-26*e,x+24*e,y+28*e),fill=SG+(215,))
    for j,a in enumerate((-.95,-.42,-.12,.18,.5)):
        L=(44 if j==0 else 66)*e; ax,ay,bx,by=x+18*e*math.sin(a),y-18*e*math.cos(a),x+L*math.sin(a),y-L*math.cos(a); d.line((ax,ay,bx,by),fill=SG+(215,),width=int(13*e)); d.ellipse((bx-6.5*e,by-6.5*e,bx+6.5*e,by+6.5*e),fill=SG+(215,))
    if k%3==1: giz(d,[(x,y+20*e),(x+4,y+130)],SG,6)
fim(im,"muro_maos")
im,d=muro(); giz(d,[(60,470),(840,470)],CV,8)       # a fila que foi embora, e quem ficou
for k in range(11): gente(d,90+k*46,466,random.choice((66,80,96)),CV,cabelo=CV)
giz(d,[(640,300),(790,300)],CV,8); giz(d,[(760,270),(800,300),(760,330)],CV,8); gente(d,800,466,110,SG,cabelo=SG); circ(d,800,410,78,SG,6); fim(im,"muro_fila")
