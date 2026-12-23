"""Ferramentas do jogador, um GLB para cada. Origem no centro, frente = -Y. Usa as funcoes de criar_objetos.py."""
import os
exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"criar_objetos.py")).read().split("# porta corta-fogo")[0],"objetos","exec"))
mat("pedra",(.4,.4,.4)); org((0,0,0),(.052,.044,.036),"pedra",.012,3,9); salvar("Pedra")
# sinalizador: tubo vermelho, tampa e pavio
cil((0,0,0),.017,.20,"vermelho",bev=.003); cil((0,0,.108),.019,.03,"escuro",bev=.003); cil((0,0,-.102),.019,.012,"escuro",bev=.002); cil((0,0,.0),.0178,.05,"papel",bev=.001); salvar("Sinalizador")
# gravador de fita
cx((0,0,0),(.21,.06,.13),"escuro",.012); cx((0,-.031,.018),(.13,.006,.062),"vidro",.003)
for x in(-.034,.034): cil((x,-.033,.018),.021,.006,"papel",Y,bev=.001); cil((x,-.036,.018),.007,.006,"latao",Y,bev=.001)
for i in range(5): cx((-.05+i*.025,-.032,-.040),(.019,.012,.014),"vermelho" if i==0 else "metal",.002)
cx((0,0,.080),(.15,.018,.012),"metal",.004); cx((-.07,0,.070),(.012,.018,.022),"metal",.002); cx((.07,0,.070),(.012,.018,.022),"metal",.002); cil((.095,.0,.13),.003,.14,"metal",bev=.0005); salvar("Gravador")
# curativo: rolo de gaze sobre uma bolsinha
cx((0,0,0),(.13,.05,.09),"papel",.012); cx((0,-.026,0),(.044,.004,.014),"vermelho",.001); cx((0,-.026,0),(.014,.004,.044),"vermelho",.001); cil((0,0,.065),.028,.06,"papel",X,bev=.004); salvar("Curativo")
