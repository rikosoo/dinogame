"""Os tres desenhos de Nino, o aluno 23 (secundaria Vinte e Tres Nomes)."""
import os
A=os.path.dirname(os.path.abspath(__file__)); exec(open(A+"/desenhos_cidade.py").read().split("# o onibus que levou")[0])
CZ=(120,125,135); BI=(95,75,45)
# o sino toca e eles vao ver quem e
im,d=folha(); circ(d,420,90,40,(190,140,30),12); circ(d,420,90,10,PR,8)
for k in range(3): giz(d,[(362-k*20,52-k*8),(350-k*22,90),(362-k*20,128+k*8)],(190,140,30),6)
bicho(d,300,330,.62,BI); bicho(d,190,330,.56,BI); gente(d,60,335,84,AZ); gente(d,24,335,120,VM,cabelo=(60,40,30)); giz(d,[(100,300),(100,190),(140,190),(140,335)],(110,60,30),7); giz(d,[(10,342),(505,340)],V,9); fim(im,"desenho_sino")
# a porta grande que so abre por fora
im,d=folha(); giz(d,[(220,40),(470,40),(470,335),(220,335),(220,40)],CZ,13); rab(d,228,48,462,328,(150,185,215),11,8); bicho(d,350,322,.66,BI); giz(d,[(220,40),(130,70),(130,350),(220,335)],CZ,12); circ(d,150,205,11,VM,8)
giz(d,[(35,205),(108,205)],VM,9); giz(d,[(84,184),(108,205),(84,226)],VM,9); gente(d,50,340,96,AZ)
for k in range(4): x=270+k*52; giz(d,[(x-9,70),(x+9,88)],(235,240,250),5); giz(d,[(x+9,70),(x-9,88)],(235,240,250),5)
giz(d,[(10,350),(505,346)],V,8); fim(im,"desenho_frio")
# ela de um lado, com o apito; ele do outro
im,d=folha(); gente(d,440,320,150,VM,cabelo=(60,40,30)); circ(d,408,206,9,(200,160,40),7)
for k in range(3): giz(d,[(384-k*18,186-k*8),(372-k*20,206),(384-k*18,226+k*8)],(200,160,40),6)
bicho(d,330,325,.5,BI); bicho(d,262,325,.5,BI); gente(d,80,325,84,AZ); giz(d,[(140,120),(30,120)],AZ,10); giz(d,[(56,96),(30,120),(56,144)],AZ,10); giz(d,[(180,40),(180,340)],(110,60,30),8); giz(d,[(10,334),(505,330)],V,9); fim(im,"desenho_apito")
