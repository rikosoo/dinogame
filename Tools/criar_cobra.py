"""Sanajeh, a cobra do Cretaceo: corpo em aneis sobre uma fila de vinte ossos, enrolada quando para e em ondas quando anda.
O osso do meio e a raiz; dele saem a fila da frente e a de tras. Uso: python criar_cobra.py && python criar_esbocos.py sanajeh"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
limpar(); n="sanajeh"; NB=20; T=.17; L=NB*T; MEIO=9; sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
NOME=[f"c{i}" for i in range(NB)]; NOME[MEIO]="quadril"; NOME[-1]="cabeca"; NOME[-4:-1]=["pescoco1","pescoco2","pescoco3"]      # 0 = ponta da cauda
Y0=(MEIO+.5)*T; ys=lambda s:Y0-s                       # s: metros desde a ponta da cauda; a cabeca fica em -y
RS=[0,.25,.8,1.5,2.3,2.9,3.12,3.26,3.36,3.47,3.55,3.60]; RX=[.004,.018,.045,.066,.066,.050,.041,.046,.060,.053,.036,.012]; RZ=[.004,.018,.045,.064,.064,.050,.040,.037,.038,.031,.020,.008]
rx=lambda s:np.interp(s,RS,RX); rz=lambda s:np.interp(s,RS,RZ); alto=lambda s:.004+rz(min(s,3.0)) if s<3 else .054
pele=mat("dino_cobra",(.3,.26,.16)); SEG=14; vs=[];fs=[];co=[];uvs=[];pe=[]
S=np.concatenate([np.linspace(0,3.1,110),np.linspace(3.12,3.60,30)]); rg=np.random.default_rng(4)
def peso(s):
    q=s/T-.5; i=int(np.floor(q)); f=q-i; return {NOME[max(0,min(NB-1,i))]:1-f,**({NOME[i+1]:f} if 0<=i<NB-1 else {})} if 0<=i<NB-1 else {NOME[0 if i<0 else NB-1]:1}
for j,s in enumerate(S):
    for k in range(SEG):
        a=2*pi*k/SEG; x=rx(s)*cos(a); z=rz(s)*sin(a); z=z*(.72 if z<0 else 1); vs.append((x,ys(s),alto(s)+z+.012)); pe.append(peso(s))
        d=max(0,sin(a)); sela=.5+.5*np.tanh(5*(sin(s*13.0+.5*sin(s*31))+.15+.5*(d-.8))); r=(1.02-.62*sela*float(sm(d,.10,.55)))*(1-.12*d)+.42*float(sm(-sin(a),.1,.8)); r*=.92+.16*rg.random()
        if s>3.22: r=(.62+.5*float(sm(-sin(a),-.1,.5)))-(.38 if abs(sin(a)-.35)<.22 and s>3.3 else 0)      # faixa escura que atravessa o olho
        co.append((np.clip(r,.12,1.3)/1.15,.25*float(sm(-sin(a),.2,1)),0,1))
    if j:
        for k in range(SEG): a=(j-1)*SEG; b=j*SEG; m=(k+1)%SEG; fs.append((a+k,a+m,b+m,b+k)); uvs.append([(q/SEG*.5,t*1.1) for q,t in((k,S[j-1]),(k+1,S[j-1]),(k+1,s),(k,s))])
for j,sent in((0,1),(len(S)-1,-1)):
    q=[j*SEG+k for k in range(SEG)]; fs.append(tuple(q[::-sent])); uvs.append([(0,0)]*SEG)
o=malha(n,vs,fs,pele); u=o.data.uv_layers.new(name="UVMap")
for f,q in zip(o.data.polygons,uvs):
    for l,c in zip(f.loop_indices,q): u.data[l].uv=c
c=o.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); c.data.foreach_set("color",np.array(co,"f4").ravel()); o.data.color_attributes.active_color=c
def grupos(e,p):
    for nm in sorted({a for g in p for a in g}):
        G=e.vertex_groups.new(name=nm)
        for i,g in enumerate(p):
            if g.get(nm,0)>.003: G.add([i],float(g[nm]),"REPLACE")
grupos(o,pe); ativo(o); O.object.shade_smooth(); ex=[]
def bola(nome,m,osso,c_,r,cor=(.8,0,0,1)):
    e=malha(nome,[tuple(np.array(c_)+BV[i]*np.array(r)) for i in range(len(BV))],[tuple(int(i) for i in f) for f in BF],m); grupos(e,[{osso:1}]*len(BV)); ativo(e); O.object.shade_smooth(); O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.uv.cube_project(cube_size=.5); O.object.mode_set(mode="OBJECT"); e.data.uv_layers[0].name="UVMap"
    q=e.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); q.data.foreach_set("color",np.tile(np.array(cor,"f4"),len(BV))); e.data.color_attributes.active_color=q; ex.append(e)
g=mat("gengiva",(.4,.1,.1)); ol=mat("olho_dino",(.8,.5,.1)); pu=mat("pupila",(0,0,0)); H=alto(3.4)+.012
bola("mandibula",pele,"mandibula",(0,ys(3.42),H-.020),(.050,.125,.013),(1.05,0,0,1)); bola("boca",g,"mandibula",(0,ys(3.42),H-.013),(.042,.112,.011)); bola("ceu",g,"cabeca",(0,ys(3.41),H-.012),(.044,.11,.012))
for k in(1,-1):
    bola("olho",ol,"cabeca",(k*.046,ys(3.44),H+.016),(.011,.013,.011)); bola("pup",pu,"cabeca",(k*.0545,ys(3.441),H+.017),(.0042,.0032,.0085))
    for d in range(3): bola("dente",mat("dente",(.7,.6,.5)),"cabeca",(k*(.034-.004*d),ys(3.47+.03*d),H-.016),(.0022,.0022,.009))
    y=ys(3.56); e=malha("lingua",[(k*.000,y+.12,H-.006),(k*.005,y+.12,H-.006),(k*.004,y-.055,H-.005),(0,y-.055,H-.005),(k*.013,y-.085,H-.001),(k*.016,y-.083,H-.001)],[(0,1,2,3),(3,2,5,4)],g); grupos(e,[{"lingua":1}]*6); e.data.uv_layers.new(name="UVMap"); ex.append(e)
juntar(o,ex)
OS=[]
for i in range(NB):
    a,b=(0,ys(i*T),alto(i*T)+.012),(0,ys((i+1)*T),alto((i+1)*T)+.012); f=i>=MEIO      # os de tras apontam para a cauda
    OS.append((NOME[i],a if f else b,b if f else a,None if i==MEIO else NOME[i-1] if f else NOME[i+1]))
OS.sort(key=lambda q:abs(NOME.index(q[0])-MEIO)); OS+=[("mandibula",(0,ys(3.31),H-.012),(0,ys(3.5),H-.016),"cabeca"),("lingua",(0,ys(3.45),H-.006),(0,ys(3.55),H-.006),"mandibula")]
arm=esqueleto(OS); md=o.modifiers.new("Esqueleto","ARMATURE"); md.object=arm; o.parent=arm; pb=arm.pose.bones
for b in pb: b.rotation_mode="QUATERNION"
RQ={b.name:b.matrix_local.to_quaternion() for b in arm.data.bones}
def anim(nome,frames,f):
    a=bpy.data.actions.new(nome); a.use_fake_user=True; arm.animation_data_create(); arm.animation_data.action=a
    for fr in range(frames+1):
        th,ph,meio,boca,lingua=f(fr/frames); A=[Q((0,0,1),th[i])@Q((1,0,0),-ph[i]) for i in range(NB)]
        for i in range(NB):
            r=A[i] if i==MEIO else A[i-1 if i>MEIO else i+1].inverted()@A[i]; q=RQ[NOME[i]]; pb[NOME[i]].rotation_quaternion=q.inverted()@r@q; pb[NOME[i]].keyframe_insert("rotation_quaternion",frame=fr+1)
        q=RQ["quadril"]; pb["quadril"].location=q.inverted()@V(meio); pb["quadril"].keyframe_insert("location",frame=fr+1)
        q=RQ["mandibula"]; pb["mandibula"].rotation_quaternion=q.inverted()@Q((1,0,0),radians(boca))@q; pb["mandibula"].keyframe_insert("rotation_quaternion",frame=fr+1)
        pb["lingua"].location=(0,-.10*(1-lingua),0); pb["lingua"].keyframe_insert("location",frame=fr+1)
    a.use_frame_range=True; a.frame_start=1; a.frame_end=frames+1
def centro(th,ph,alvo=(0,0)):      # leva o meio do rolo para a origem
    P=[np.zeros(2)]; D=np.array([(sin(t)*cos(p),-cos(t)*cos(p)) for t,p in zip(th,ph)])*T; pos=np.cumsum(np.vstack([np.zeros(2),D]),0); m=pos[:17].mean(0); q=pos[MEIO]; return q-m
def onda(A,lam,f_cab=.25):
    def f(t):
        th=np.zeros(NB); xs=lambda s:A*float(sm(s,-.6,.9))*(1-(1-f_cab)*float(sm(s,2.6,3.4)))*sin(2*pi*(-s/lam-t))
        for i in range(NB): th[i]=np.arctan2(xs((i+1)*T)-xs(i*T),T)
        return th,np.zeros(NB),(xs(MEIO*T),0,0),0,max(0,sin(4*pi*t))
    return f
def nada(t): th,ph,m,b,l=onda(.15,1.0)(t); ph=np.zeros(NB); ph[-3:]=(.16,.16,-.10); return th,ph,m,b,l
def rolo():
    th=np.zeros(NB); a=0
    for i in range(NB): r=np.interp(i*T,(0,L),(.47,.185)); a+=T/r; th[i]=a
    return th-th[-1]+.1
def parado(t):
    th=rolo()+.012*sin(2*pi*t); ph=np.zeros(NB); ph[-5:]=(.30,.55,.55,.10,-.22+.05*sin(2*pi*t)); th[-3:]+=np.array((.05,.12,.2))*sin(2*pi*t+.6); c=centro(th,ph); return th,ph,(c[0],c[1],0),0,max(0,sin(6*pi*t))**4
def arma(k,b,t,boca):      # k: quanto se ergue; b: o bote
    th=rolo(); ph=np.zeros(NB); s=sin(4*pi*t)*.10*(1-b); ph[-7:]=np.array((.25,.75,1.25,1.05,.45,-.15,-.55))*k*(1-b)+np.array((.2,.42,.42,.20,.05,-.05,-.05))*b
    th[-7:]=th[-7:]*(1-b)+np.array((-.5,.5,.9,.4,-.4,-.3,0))*k*(1-b)+s*np.arange(7)/3; c=centro(rolo(),np.zeros(NB)); return th,ph,(c[0],c[1]-.10*b,0),boca,1-b
def alerta(t): k=float(sm(t,0,.12)*(1-sm(t,.88,1))); return arma(k,0,t,26*k*(.75+.25*sin(10*pi*t)))
def golpe(t): b=float(sm(t,.18,.38)*(1-sm(t,.50,.95))); return arma(float(1-sm(t,.92,1)*.5),b,t,14+44*b)
def morto(t): th=.5*np.sin(np.arange(NB)*.9); return th,np.zeros(NB),(0,0,0),18,1
for nome,f,fn in(("Parado",150,parado),("Andar",60,onda(.17,1.10)),("Correr",24,onda(.20,1.15)),("Nadar",40,nada),("Alerta",96,alerta),("Golpe",26,golpe),("Morto",4,morto)): anim(nome,f,fn)
print("m/s andar",1.10/2,"correr",1.15/.8); arm.animation_data.action=bpy.data.actions["Parado"]; bpy.context.scene.frame_set(1); salvar(n); exportar(n,[o,arm],True,export_vertex_color="ACTIVE"); print(n,"ok",len(o.data.polygons))
