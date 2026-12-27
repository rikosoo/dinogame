"""Envelhece os quadros de testes/velhas.tscn: python fotos_velhas.py pasta -> jogo/texturas/velha_*.jpg"""
import sys,os,glob
from PIL import Image,ImageOps,ImageFilter,ImageDraw,ImageChops
import random
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../jogo/texturas/")
for f in sorted(glob.glob(sys.argv[1]+"/v_*.png")):
    n=os.path.basename(f)[2:-4]; random.seed(n); im=Image.open(f).convert("L"); w,h=im.size; a=w/h; r=736/496
    im=im.crop((int((w-h*r)/2),0,int((w+h*r)/2),h)) if a>r else im
    im=ImageOps.autocontrast(im.resize((960,647),Image.LANCZOS),cutoff=1).filter(ImageFilter.GaussianBlur(.7))
    g=Image.effect_noise(im.size,20); im=ImageChops.overlay(im,g) if hasattr(ImageChops,"overlay") else Image.blend(im,g,.1)
    v=Image.new("L",im.size,255); d=ImageDraw.Draw(v)
    for i in range(80): d.rectangle((i,i,959-i,646-i),outline=int(110+145*i/80))
    im=ImageChops.multiply(im,v.filter(ImageFilter.GaussianBlur(16))); im=ImageOps.colorize(im,(26,18,12),(226,208,172),(132,108,80))
    d=ImageDraw.Draw(im,"RGBA")
    for _ in range(16): x,y=random.randrange(960),random.randrange(647); d.line((x,y,x+random.randint(-30,30),y+random.randint(-60,60)),fill=(235,222,192,70))
    if n=="cinema":                                  # rostos riscados
        for x,y in RISCOS if "RISCOS" in globals() else []: pass
    im.save(D+"velha_"+n+".jpg",quality=88)
