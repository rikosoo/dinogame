"""As figuras de papel de Teatro de Sombras: silhueta no canal alfa. Uso: python figuras_teatro.py"""
from PIL import Image, ImageDraw, ImageFilter, ImageOps
import os
A=os.path.dirname(os.path.abspath(__file__)); D=A+"/../jogo/texturas/teatro_"
W,H=768,512
def sil(n): return ImageOps.invert(Image.open(f"{A}/silhuetas/{n}.png").convert("L"))
def grava(n,m):
    m=m.filter(ImageFilter.GaussianBlur(.8)); im=Image.new("RGBA",(W,H),(26,17,11,0)); im.putalpha(m); im.save(D+n+".png",optimize=True)
def encaixa(s,larg,alto,cx,base):
    k=min(larg/s.width,alto/s.height); s=s.resize((int(s.width*k),int(s.height*k)),Image.LANCZOS)
    m=Image.new("L",(W,H),0); m.paste(s,(int(cx-s.width/2),int(base-s.height)),s); return m
def vareta(m,x,y):      # a vareta de quem segura e os pinos das juntas
    d=ImageDraw.Draw(m); d.rectangle((x-4,y,x+4,H),fill=255); return d
def pinos(d,l):
    for x,y in l: d.ellipse((x-5,y-5,x+5,y+5),fill=0)
m=encaixa(sil("trex"),700,400,384,470); d=vareta(m,400,300); pinos(d,[(400,240),(470,190),(395,360)]); grava("trex",m)
m=encaixa(sil("dilo"),660,380,384,470); d=vareta(m,430,300); pinos(d,[(430,250),(500,205)]); grava("dilo",m)
m=encaixa(sil("menino"),300,300,250,478); d=ImageDraw.Draw(m); vareta(m,235,330)
s=sil("menino"); d.rectangle((308,300,316,352),fill=255); d.rectangle((292,346,334,398),fill=255); d.rectangle((301,355,325,390),fill=0)
for a in range(-3,4): d.line((350,372+a*16,560,372+a*46),fill=255,width=5)
pinos(d,[(255,300)]); grava("menino",m)
m=Image.new("L",(W,H),0); d=ImageDraw.Draw(m); vareta(m,384,440)
d.polygon([(150,250),(384,90),(618,250)],fill=255); d.rectangle((190,245,578,460),fill=255); d.rectangle((500,110,540,220),fill=255)
for x in (225,315): d.rectangle((x,290,x+62,350),fill=0); d.rectangle((x+28,290,x+34,350),fill=255); d.rectangle((x,317,x+62,323),fill=255)
d.rectangle((440,300,520,460),fill=0); d.rectangle((446,306,514,460),fill=255); d.ellipse((498,380,508,390),fill=0)
for i in range(8): d.ellipse((215+i*24,395+(i%3)*4,231+i*24,411+(i%3)*4),fill=0)      # oito cabecas na fresta
grava("casa",m)
c=sil("criancas"); corte=int(c.width*.88)
grava("saida",encaixa(c.crop((0,0,corte,c.height)).crop(c.crop((0,0,corte,c.height)).getbbox()),700,150,384,478))
g=c.crop((corte,0,c.width,c.height)); g=g.crop(g.getbbox()); grava("mulher",encaixa(g,300,300,520,480))
# o vidro da lanterna, para quem leva a figura grande
im=Image.new("L",(512,512),0); d=ImageDraw.Draw(im)
for r in range(256,0,-1): d.ellipse((256-r,256-r,256+r,256+r),fill=int(255*min(1,(1-r/256)*2.6)**.7))
t=sil("trex"); t=t.resize((300,int(300*t.height/t.width)),Image.LANCZOS).filter(ImageFilter.GaussianBlur(2)); s=Image.new("L",(512,512),0); s.paste(t,(106,170),t)
im=Image.composite(im.point(lambda v:int(v*.22)),im,s); im.convert("RGB").save(D+"lanterna.png",optimize=True)
