"""Bracos do Davi para a 1a pessoa: punho fechado com luva e manga. Origem na palma, objeto ao longo de z, braco para +y. Uso: python criar_maos.py"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
limpar(); luva=mat("davi_couro",(.2,.13,.09)); manga=mat("davi_jaqueta",(.2,.24,.17)); pele=mat("davi_pele",(.6,.45,.36))
# palma atras do objeto (y>0), quatro dedos que o abracam pela frente e polegar por cima deles
R=.036
palma=[(.012,.030,-.036,.020,.024),(.014,.036,.0,.022,.026),(.012,.034,.036,.021,.024)]; punho=[(.014,.040,-.01,.024,.030),(.010,.085,-.016,.024,.026),(.008,.125,-.022,.026,.028)]
dedos=[]
for i,z in enumerate((.036,.013,-.010,-.032)):
    r=(.0105,.0112,.0108,.0095)[i]; k=1-.04*abs(i-1)
    dedos.append([(cos(a)*R*k,sin(a)*R*k,z+(.002 if a>3.6 else 0),r*(1-.10*j/6),r*(1-.10*j/6)) for j,a in enumerate([.75,.2,-.4,-1.0,-1.6,-2.2,-2.75])])
pol=[(.004,.036,.040,.014,.014),(-.022,.030,.050,.0125,.0125),(-.040,.008,.046,.0115,.0115),(-.036,-.018,.034,.010,.010)]
m1=fundir("mao",[palma,punho,pol]+dedos,luva,.0042,5200,.0006,60,.25)
antes=[(.008,.120,-.021,.026,.028),(.004,.150,-.027,.026,.027)]; m2=fundir("pulso",[antes],pele,.006,500,0,3,.25)
br=[(.005,.140,-.026,.036,.038),(.002,.160,-.030,.039,.041),(-.004,.26,-.050,.043,.046),(-.012,.42,-.085,.052,.056)]; anel=[(.005,.138,-.026,.040,.042),(.004,.150,-.028,.040,.042)]
m3=fundir("manga",[br,anel],manga,.008,2600,.004,17,.3)
juntar(m1,[m2,m3]); exportar("Mao",[m1]); print("Mao",len(m1.data.polygons),[round(x,3) for x in m1.dimensions])
