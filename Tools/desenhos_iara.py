from PIL import Image,ImageDraw,ImageFilter
import random,math
random.seed(17)
def folha(w=520,h=400):
    im=Image.new("RGB",(w,h),(196,182,148)); d=ImageDraw.Draw(im)
    for _ in range(5000):
        x,y=random.randrange(w),random.randrange(h); c=random.randint(-14,10); p=im.getpixel((x,y)); im.putpixel((x,y),tuple(max(0,min(255,v+c)) for v in p))
    return im,ImageDraw.Draw(im)
def giz(d,pts,cor,l=5):
    for a,b in zip(pts,pts[1:]):
        n=max(2,int(math.dist(a,b)/3))
        for i in range(n+1):
            x=a[0]+(b[0]-a[0])*i/n+random.gauss(0,1.1); y=a[1]+(b[1]-a[1])*i/n+random.gauss(0,1.1)
            for _ in range(5):
                u,v=x+random.gauss(0,l*.3),y+random.gauss(0,l*.3); r=random.uniform(.6,1.6); c=tuple(max(0,min(255,k+random.randint(-18,18))) for k in cor); d.ellipse((u-r,v-r,u+r,v+r),fill=c)
def circ(d,x,y,r,cor,l=5): giz(d,[(x+r*math.cos(a*.3),y+r*math.sin(a*.3)) for a in range(23)],cor,l)
def rab(d,x0,y0,x1,y1,cor,p=9,l=5):
    y=y0; k=0; pts=[]
    while y<y1: pts.append((x0 if k%2 else x1,y+random.gauss(0,2))); y+=p; k+=1
    giz(d,pts,cor,l)
def gente(d,x,y,h,cor,saia=False,cabelo=(60,35,20)):
    r=h*.13; circ(d,x,y-h+r,r,(120,70,40)); giz(d,[(x-r,y-h+r*.6),(x-r*.4,y-h-2),(x+r*.4,y-h-2),(x+r,y-h+r*.6)],cabelo,8)
    rab(d,x-h*.12,y-h*.72,x+h*.12,y-h*.34,cor,7); giz(d,[(x-h*.07,y-h*.34),(x-h*.10,y)],(50,45,60)); giz(d,[(x+h*.07,y-h*.34),(x+h*.10,y)],(50,45,60))
    for s in(-1,1): d.ellipse((x+s*r*.4-2,y-h+r-3,x+s*r*.4+2,y-h+r+1),fill=(30,20,20))
    giz(d,[(x-r*.45,y-h+r*1.35),(x,y-h+r*1.6),(x+r*.45,y-h+r*1.35)],(150,40,30),3)
import os; D=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../jogo/texturas/")
im,d=folha(); circ(d,440,66,30,(220,150,30),8)
for a in range(9): giz(d,[(440+42*math.cos(a*.7),66+42*math.sin(a*.7)),(440+62*math.cos(a*.7),66+62*math.sin(a*.7))],(220,150,30))
giz(d,[(60,330),(60,200),(230,200),(230,330)],(110,60,30),8); giz(d,[(45,205),(145,115),(245,205)],(150,45,30),8); rab(d,125,245,165,330,(80,50,30)); giz(d,[(205,140),(200,90),(220,60),(210,30)],(120,120,125))
gente(d,320,330,130,(40,90,60)); gente(d,385,330,82,(170,60,40)); giz(d,[(336,250),(372,285)],(120,70,40)); giz(d,[(20,336),(500,332)],(60,110,50),9); im.save(D+"desenho_casa.png")
im,d=folha(); rab(d,300,20,505,385,(50,50,62),8,8); rab(d,310,30,500,380,(35,35,45),13,8)
gente(d,90,345,150,(40,90,60)); gente(d,185,345,92,(170,60,40)); giz(d,[(108,255),(165,292)],(120,70,40))
# a outra: palida, comprida, sem olhos, com a boca aberta
P=(226,222,214); x=370
for q in([(x,130),(x-6,250)],[(x-6,250),(x-30,345)],[(x-6,250),(x+24,345)],[(x,150),(x-60,215),(x-150,300)],[(x,150),(x+60,220),(x+72,310)]): giz(d,q,P,12)
circ(d,x-4,92,34,P,10); circ(d,x-4,92,22,P,14); d.ellipse((x-18,96,x+12,122),fill=(30,14,14)); giz(d,[(215,340),(300,340)],(60,110,50),8)
for k in range(5): giz(d,[(292+k*2,30+k*70),(292,70+k*70)],(90,90,95),7)
im.save(D+"desenho_tres.png")
im,d=folha(); rab(d,40,260,480,345,(70,120,160),10,7)
for x,e,c in((140,1,(90,110,60)),(290,.8,(120,90,50)),(400,.5,(130,110,60))):
    y=265; giz(d,[(x-90*e,y-40*e),(x-40*e,y-70*e),(x+30*e,y-72*e),(x+60*e,y-110*e),(x+88*e,y-116*e),(x+92*e,y-102*e),(x+68*e,y-92*e),(x+40*e,y-40*e),(x-40*e,y-38*e),(x-90*e,y-40*e)],c,7); giz(d,[(x+66*e,y-112*e),(x+30*e,y-140*e)],c,7)
    for u in(-25,25): giz(d,[(x+u*e,y-40*e),(x+u*e,y)],c,7)
circ(d,70,60,26,(220,150,30),8); im.save(D+"desenho_lago.png")
# os cinco desenhos das arvores: o que ela aprendeu a fazer com cada carnivoro
def bicho(d,x,y,e,cor,crista=0,chifre=0,bracos=1,boca=1):      # de perfil, olhando para a direita
    q=lambda *p:[(x+a*e,y-b*e) for a,b in p]
    giz(d,q((-120,62),(-60,74),(0,92),(40,130),(62,156),(104,150),(112,138),(74,130),(56,96),(26,58),(-30,50),(-120,62)),cor,7)
    giz(d,q((0,60),(14,34),(-4,0),(14,0)),cor,7); giz(d,q((-26,56),(-34,30),(-50,2),(-32,0)),cor,7)
    if bracos: giz(d,q((44,92),(62,78),(70,84)),cor,5)
    if boca:
        for k in range(4): giz(d,q((78+k*8,142),(82+k*8,132)),(230,225,210),3)
    if crista: giz(d,q((66,156),(74,182),(86,154)),(170,60,40),5); giz(d,q((78,154),(90,178),(98,152)),(170,60,40),5)
    if chifre: giz(d,q((66,156),(62,178),(76,158)),(60,40,30),5); giz(d,q((78,156),(80,178),(88,156)),(60,40,30),5)
    d.ellipse((x+78*e-4,y-150*e-4,x+78*e+4,y-150*e+4),fill=(200,140,30))
V=(60,110,50)
im,d=folha(); bicho(d,170,330,1.15,(50,90,60),crista=1); gente(d,440,340,110,(170,60,40))      # luz nos olhos
for k in range(7): giz(d,[(422,268),(300,150+k*20)],(235,190,60),5)
giz(d,[(20,342),(500,340)],V,8); im.save(D+"desenho_luz.png")
im,d=folha(); C=(95,85,80)                                                                       # o pescoco comprido e quem se abaixa
giz(d,[(150,340),(160,230),(140,215)],C,8); giz(d,[(200,340),(190,230)],C,8); giz(d,[(60,250),(150,205),(215,215),(240,150),(236,70)],C,12); giz(d,[(236,70),(262,54),(262,40),(236,50)],C,8); giz(d,[(255,58),(390,96),(256,76)],(170,110,50),6)
circ(d,400,296,17,(120,70,40)); giz(d,[(390,312),(372,335),(410,338),(420,312)],(170,60,40),9); giz(d,[(384,284),(400,276),(416,284)],(60,35,20),8)
circ(d,330,200,8,(90,90,95),6)
for k in range(4): giz(d,[(395-k*16,270-k*17),(388-k*16,262-k*17)],(90,90,95),3)
giz(d,[(20,344),(500,342)],V,8); im.save(D+"desenho_pedra.png")
im,d=folha(); bicho(d,230,330,1.7,(90,60,45)); circ(d,440,300,15,(120,70,40)); giz(d,[(430,316),(418,338),(456,338),(450,316)],(170,60,40),8)
for k in range(46): giz(d,[(385+k*2.6,345),(382+k*2.6+random.gauss(0,5),345-random.uniform(34,74))],V,3)
giz(d,[(20,344),(500,342)],V,8); im.save(D+"desenho_parado.png")
im,d=folha(); rab(d,20,230,500,380,(70,120,160),10,7); giz(d,[(190,232),(205,170),(240,130),(285,125),(325,165),(340,232)],(150,60,40),9)
for k in range(5): giz(d,[(215+k*24,228),(225+k*20,150)],(150,60,40),4)
giz(d,[(350,236),(400,215),(470,222),(400,232)],(80,85,70),8); circ(d,470,130,11,(90,90,95),7); gente(d,70,228,96,(170,60,40))
for k in range(9): giz(d,[(95+k*40,150-60*math.sin(k*.35)),(108+k*40,146-60*math.sin((k+.3)*.35))],(90,90,95),3)
im.save(D+"desenho_agua.png")
im,d=folha(); bicho(d,250,330,1.25,(150,60,40),chifre=1,bracos=0); gente(d,455,250,96,(170,60,40))
for k in range(3): giz(d,[(20,250+k*26),(90,246+k*26)],(90,90,95),4)
giz(d,[(420,330),(500,330)],(90,90,95),6); giz(d,[(484,316),(502,330),(484,344)],(90,90,95),6); giz(d,[(430,300),(446,272)],(40,90,60),5); giz(d,[(20,346),(500,344)],V,8); im.save(D+"desenho_lado.png")
