"""Cria Davi, o protagonista (malha, esqueleto, animacoes). Uso: blender -b -P criar_davi.py"""
import bpy, bmesh, os, numpy as np
from mathutils import Vector as V, Quaternion as Q, noise
from math import sin, cos, pi, radians
D=os.path.dirname(os.path.abspath(__file__)); O=bpy.ops
O.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.fps=30
def mat(n,c,r=.8):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value=(*c,1); b.inputs["Roughness"].default_value=r; return m
M={n:mat(n,c,r) for n,c,r in(("davi_jaqueta",(.10,.12,.085),.8),("davi_calca",(.085,.075,.065),.9),("davi_pele",(.42,.25,.17),.55),("davi_cabelo",(.018,.013,.01),.8),("davi_couro",(.07,.04,.022),.55),("davi_mochila",(.17,.125,.07),.85),("davi_gorro",(.13,.045,.035),.95),("davi_metal",(.25,.25,.25),.4))}
bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1); BV=np.array([v.co[:] for v in bm.verts]); BF=np.array([[v.index for v in f.verts] for f in bm.faces]); bm.free()
def esp(l): return [(-p[0],*p[1:]) for p in l]
def peca(nome,cadeias,m,vox=.011,faces=3500,ruga=0,corte=None):
    """funde elipsoides (x,y,z,rx,ry,rz) ao longo de cadeias em uma malha fechada"""
    vs=[]
    for pts in cadeias:
        for a,b in zip(pts,pts[1:] or pts):
            n=max(1,int((V(a[:3])-V(b[:3])).length/(min(a[3:]+b[3:])*.3)))
            for i in range(n+1): q=np.array(a)+(np.array(b)-np.array(a))*i/n; vs.append(BV*q[3:]+q[:3])
    f=np.concatenate([BF+i*len(BV) for i in range(len(vs))]); me=bpy.data.meshes.new(nome); me.from_pydata(np.concatenate(vs).tolist(),[],f.tolist()); o=bpy.data.objects.new(nome,me); sc.collection.objects.link(o)
    O.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active=o
    def mod(t,**k):
        x=o.modifiers.new("m",t); [setattr(x,a,b) for a,b in k.items()]; O.object.modifier_apply(modifier=x.name)
    mod("REMESH",mode="VOXEL",voxel_size=vox); b=bmesh.new(); b.from_mesh(o.data); falta=set(b.verts); il=[]
    while falta:
        p=[falta.pop()]; i=[]
        while p:
            v=p.pop(); i.append(v)
            for e in v.link_edges:
                w=e.other_vert(v)
                if w in falta: falta.discard(w); p.append(w)
        il.append(i)
    mx=max(map(len,il)); bmesh.ops.delete(b,geom=[v for i in il if len(i)<mx*.3 for v in i],context="VERTS"); b.to_mesh(o.data); b.free()
    mod("SMOOTH",factor=.5,iterations=4)
    if ruga:
        for v in o.data.vertices: v.co+=v.normal*ruga*(noise.noise(V((v.co.x*9,v.co.y*9,v.co.z*26)))+.5*noise.noise(v.co*30))
    if len(o.data.polygons)>faces: mod("DECIMATE",ratio=faces/len(o.data.polygons))
    O.object.shade_smooth(); o.data.materials.append(M[m]); return o
braco=[(.165,.01,1.425,.072,.075,.07),(.30,.02,1.17,.052,.054,.052),(.385,-.03,.925,.043,.045,.043)]
perna=[(.085,0,.90,.098,.105,.10),(.10,-.005,.72,.083,.09,.09),(.105,-.012,.50,.062,.068,.07),(.11,.01,.30,.06,.066,.07),(.11,.012,.17,.052,.056,.06)]
bota=[(.11,.012,.24,.060,.064,.05),(.11,.015,.10,.055,.06,.05),(.11,.03,.048,.048,.05,.044)]; bico=[(.11,.0,.055,.05,.055,.05),(.115,-.13,.043,.05,.06,.038),(.117,-.17,.038,.042,.04,.032)]
mao=[(.392,-.035,.885,.026,.034,.035),(.402,-.045,.835,.022,.040,.030)]
dedos=[[(.405,-.045+d,.82,.011,.011,.012),(.41,-.05+d*1.1,.775,.010,.010,.012),(.402,-.054+d*1.1,.742,.009,.009,.010)] for d in(-.027,-.009,.009,.027)]+[[(.39,-.07,.86,.013,.013,.013),(.38,-.10,.82,.011,.011,.012)]]
partes=[
 peca("jaqueta",[[(0,0,.90,.165,.125,.06),(0,0,1.06,.150,.112,.12),(0,.008,1.30,.178,.125,.13),(0,.012,1.42,.150,.10,.07),(0,.012,1.49,.075,.075,.04)],[(-.13,.01,1.44,.07,.075,.06),(.13,.01,1.44,.07,.075,.06)],braco,esp(braco),[(-.075,.02,1.505,.04,.045,.04),(-.05,.085,1.52,.05,.05,.05),(.05,.085,1.52,.05,.05,.05),(.075,.02,1.505,.04,.045,.04)]],"davi_jaqueta",.010,6500,.006),
 peca("calca",[perna,esp(perna),[(-.07,0,.93,.09,.105,.07),(.07,0,.93,.09,.105,.07)]],"davi_calca",.010,3500,.005),
 *[peca("bota",[e(bota),e(bico)],"davi_couro",.007,1200) for e in(list,esp)],
 *[peca("mao",[e(mao)]+[e(d) for d in dedos],"davi_pele",.0045,1600) for e in(list,esp)],
 peca("cabeca",[[(0,.012,1.48,.054,.056,.05),(0,.005,1.58,.053,.057,.05)],[(0,.008,1.685,.076,.093,.088)],[(0,-.03,1.625,.058,.058,.055),(0,-.052,1.59,.034,.034,.025)],[(0,-.082,1.665,.010,.012,.012),(0,-.100,1.638,.015,.017,.012)],[(-.03,-.076,1.685,.022,.014,.010),(.03,-.076,1.685,.022,.014,.010)],[(.079,.012,1.655,.010,.02,.028)],[(-.079,.012,1.655,.010,.02,.028)],[(-.018,-.083,1.606,.012,.010,.006),(.018,-.083,1.606,.012,.010,.006)]],"davi_pele",.005,4000),
 peca("barba",[[(-.062,-.012,1.635,.013,.025,.03),(-.045,-.055,1.592,.022,.028,.024),(0,-.074,1.578,.030,.024,.022),(.045,-.055,1.592,.022,.028,.024),(.062,-.012,1.635,.013,.025,.03)],[(-.026,-.088,1.621,.013,.009,.006),(.026,-.088,1.621,.013,.009,.006)]],"davi_cabelo",.005,900,.002),
 peca("nuca",[[(-.05,.055,1.655,.036,.045,.05),(.05,.055,1.655,.036,.045,.05)]],"davi_cabelo",.007,500,.002),
 peca("gorro",[[(0,.016,1.737,.086,.099,.062)],[(.085*cos(a),.014+.097*sin(a),1.715+.012*sin(a),.013,.013,.019) for a in[i*pi/8 for i in range(17)]]],"davi_gorro",.006,1600,.0015),
 peca("mochila",[[(-.08,.20,1.10,.075,.075,.08),(.08,.20,1.10,.075,.075,.08)],[(-.08,.195,1.36,.07,.07,.07),(.08,.195,1.36,.07,.07,.07)],[(-.08,.2,1.1,.075,.075,.08),(-.08,.195,1.36,.07,.07,.07)],[(.08,.2,1.1,.075,.075,.08),(.08,.195,1.36,.07,.07,.07)],[(0,.2,1.1,.075,.075,.08),(0,.195,1.36,.07,.07,.07)],[(0,.285,1.12,.07,.03,.06)]],"davi_mochila",.009,1800,.004),
 peca("rolo",[[(-.17,.20,1.475,.052,.052,.052),(.17,.20,1.475,.052,.052,.052)]],"davi_couro",.009,500,.003)]
def alca(k): return [(k*.10,.13,1.10,.016,.012,.016),(k*.125,-.02,1.09,.014,.012,.02),(k*.115,-.125,1.20,.017,.010,.018),(k*.105,-.118,1.34,.019,.010,.018),(k*.10,-.06,1.475,.019,.016,.012),(k*.09,.06,1.505,.019,.02,.012),(k*.08,.14,1.44,.018,.014,.016)]
partes+=[peca("alca",[alca(k)],"davi_couro",.006,700) for k in(1,-1)]+[peca("cinto",[[(.166*cos(a),.127*sin(a),.945,.010,.010,.02) for a in[i*pi/12 for i in range(25)]]],"davi_couro",.007,900)]
partes+=[peca("radio",[[(.09,.29,1.26,.028,.02,.05)],[(.105,.29,1.30,.004,.004,.02),(.105,.29,1.52,.004,.004,.01)]],"davi_metal",.004,500)]
for k in(1,-1): partes.append(peca("olho",[[(k*.031,-.079,1.668,.012,.010,.007)]],"davi_cabelo",.003,150))
RIG=dict(mochila="peito",rolo="peito",alca="peito",radio="peito",cabeca=None,barba="cabeca",nuca="cabeca",gorro="cabeca",olho="cabeca",cinto="quadril")
ad=bpy.data.armatures.new("Esqueleto"); arm=bpy.data.objects.new("Esqueleto",ad); sc.collection.objects.link(arm); O.object.select_all(action="DESELECT"); arm.select_set(True); bpy.context.view_layer.objects.active=arm; O.object.mode_set(mode="EDIT")
def osso(n,a,b,p=None):
    e=ad.edit_bones.new(n); e.head=a; e.tail=b
    if p: e.parent=ad.edit_bones[p]
osso("quadril",(0,0,.93),(0,0,1.06)); osso("coluna",(0,0,1.06),(0,.005,1.24),"quadril"); osso("peito",(0,.005,1.24),(0,.01,1.47),"coluna"); osso("pescoco",(0,.01,1.47),(0,.005,1.58),"peito"); osso("cabeca",(0,.005,1.58),(0,.005,1.80),"pescoco")
for s,k in(("E",1),("D",-1)):
    osso("coxa"+s,(k*.09,0,.91),(k*.105,-.012,.50),"quadril"); osso("canela"+s,(k*.105,-.012,.50),(k*.11,.012,.10),"coxa"+s); osso("pe"+s,(k*.11,.012,.10),(k*.117,-.17,.02),"canela"+s)
    osso("braco"+s,(k*.165,.01,1.425),(k*.30,.02,1.17),"peito"); osso("ante"+s,(k*.30,.02,1.17),(k*.385,-.03,.925),"braco"+s); osso("mao"+s,(k*.385,-.03,.925),(k*.41,-.05,.78),"ante"+s)
O.object.mode_set(mode="OBJECT")
for o in partes:
    n=o.name.split(".")[0]; lado="E" if sum(v.co.x for v in o.data.vertices)>0 else "D"
    r={"mao":"mao"+lado,"bota":None}.get(n,RIG.get(n))
    if r: o.vertex_groups.new(name=r).add(range(len(o.data.vertices)),1,"REPLACE"); continue
    O.object.select_all(action="DESELECT"); o.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active=arm; O.object.parent_set(type="ARMATURE_AUTO")
    falta=sum(1 for v in o.data.vertices if not v.groups); print("sem peso",n,falta); assert falta==0
for o in partes: o.modifiers.clear(); o.parent=None; o.matrix_world.identity()
O.object.select_all(action="DESELECT"); [o.select_set(True) for o in partes]; ob=partes[0]; bpy.context.view_layer.objects.active=ob; O.object.join(); ob.name="Davi"
O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.uv.cube_project(cube_size=.5); O.object.mode_set(mode="OBJECT")
ob.parent=arm; ob.modifiers.new("Armature","ARMATURE").object=arm; print("faces",len(ob.data.polygons))
pb=arm.pose.bones
for b in pb: b.rotation_mode="QUATERNION"
def rot(n,x=0,y=0,z=0):
    r=Q((0,0,1),radians(z))@Q((0,1,0),radians(y))@Q((1,0,0),radians(x)); q=ad.bones[n].matrix_local.to_quaternion(); pb[n].rotation_quaternion=q.inverted()@r@q
def desl(y=0,z=0): pb["quadril"].location=ad.bones["quadril"].matrix_local.to_quaternion().inverted()@V((0,y,z))
def base():   # menor altura de calcanhar/ponta em relacao ao repouso
    bpy.context.view_layer.update(); return min(min(pb["pe"+s].head.z-.10,pb["pe"+s].tail.z-.02) for s in"ED")
def anim(nome,frames,f,chao=True):
    a=bpy.data.actions.new(nome); a.use_fake_user=True; arm.animation_data_create(); arm.animation_data.action=a
    for i in range(frames+1):
        for b in pb: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
        y,pulo=f(i/frames) or (0,0); desl(y)
        if chao: desl(y,-base()+pulo)
        for b in pb: b.keyframe_insert("rotation_quaternion",frame=i+1)
        pb["quadril"].keyframe_insert("location",frame=i+1)
    a.use_frame_range=True; a.frame_start=1; a.frame_end=frames+1
LADO=(("E",1,0),("D",-1,.5))
# x>0 leva a ponta do osso para tras; o pe toca o chao em t=.25 (E) e t=.75 (D)
def pernas(t,amp,joelho,coxa0=0,joelho0=0):
    for s,k,f in LADO:
        p=2*pi*(t+f); c=amp*sin(p); w=max(0,cos(p)); a=-coxa0-c-joelho*w*.42; j=joelho0+joelho*w+4
        rot("coxa"+s,a); rot("canela"+s,j); rot("pe"+s,-(a+j)+w*12-max(0,-sin(p))**4*-14)
def bracos(t,bal,cot,abre=17,frente=0):
    for s,k,f in LADO: b=bal*sin(2*pi*(t+f)); rot("braco"+s,b-frente,y=k*abre); rot("ante"+s,-cot+min(0,b)*.4,y=k*4); rot("mao"+s,-6)
def parado(t):
    s=sin(2*pi*t); rot("coluna",.6*s); rot("peito",1.2*s); rot("cabeca",-1.2*s,z=5*sin(2*pi*t+1)); bracos(0,0,14+s,16+.8*s); [rot("coxa"+q,-3,y=-k*3) or rot("canela"+q,6) or rot("pe"+q,-3,y=k*3) for q,k,_ in LADO]
def andar(t):
    q=sin(2*pi*t); rot("quadril",2,z=-5*q); rot("coluna",2,z=4*q); rot("peito",2,z=6*q); rot("cabeca",-5,z=-5*q); pernas(t,25,52); bracos(t,20,18,15)
def correr(t):
    q=sin(2*pi*t); rot("quadril",9,z=-8*q); rot("coluna",5,z=6*q); rot("peito",5,z=9*q); rot("cabeca",-15,z=-7*q); pernas(t,42,98); bracos(t,42,78,12); return 0,.05*max(0,-cos(4*pi*t))
def agachado(t):
    s=sin(2*pi*t); rot("coluna",16); rot("peito",16+s); rot("pescoco",-10); rot("cabeca",-22,z=8*sin(2*pi*t+1)); bracos(0,0,62+s,10,-12)
    for q,k,a,j in(("E",1,98,112),("D",-1,62,118)): rot("coxa"+q,-a,y=-k*8); rot("canela"+q,j); rot("pe"+q,a-j+(0 if q=="E" else 22))
def agachado_andar(t):
    q=sin(2*pi*t); rot("quadril",8,z=-5*q); rot("coluna",18,z=3*q); rot("peito",16,z=5*q); rot("pescoco",-14); rot("cabeca",-26); pernas(t,20,26,70,92); bracos(t,9,62,10,-6)
def ar(t):
    s=sin(2*pi*t); rot("coluna",7); rot("peito",4); rot("cabeca",-8); bracos(0,0,42,34+2*s,14)
    for q,a,j in(("E",42,62),("D",8,48)): rot("coxa"+q,-a); rot("canela"+q,j+2*s); rot("pe"+q,16)
def cair(t):
    k=1-(1-min(1,t/.8))**2; j=sin(pi*min(1,t/.8)); rot("quadril",88*k,z=14*k); rot("coluna",10*j); rot("peito",8*j+4*k); rot("cabeca",-14*k,z=38*k); bracos(0,0,30+25*k,30+25*k,-10*k)
    for q,a in(("E",26),("D",8)): rot("coxa"+q,-60*j-a*.3*k); rot("canela"+q,80*j+a*.5*k); rot("pe"+q,55*k)
def arremessar(t):
    q=t/.4 if t<.4 else 1-(t-.4)/.18 if t<.58 else -(1-(t-.58)/.42); a=sin(pi/2*max(-1,min(1,q)))
    k=sin(pi*t); rot("quadril",4*k,z=-14*a); rot("coluna",-4*a+4,z=-12*a); rot("peito",-6*a+6,z=-16*a); rot("cabeca",-4,z=30*a); bracos(0,0,20,16)
    rot("bracoD",(-125-35*a)*min(1,k*2.2),y=-14); rot("anteD",-20-70*max(0,a)*1.0); rot("bracoE",-40*max(0,a)-10,y=20)
    for q_,s_ in(("E",-1),("D",1)): rot("coxa"+q_,s_*16*k); rot("canela"+q_,14*k); rot("pe"+q_,-s_*8*k-6*k)
for n,f,g,c in(("Cair",34,cair,1),("Arremessar",22,arremessar,1),("Parado",90,parado,1),("Andar",32,andar,1),("Correr",20,correr,1),("AgachadoParado",90,agachado,1),("AgachadoAndar",36,agachado_andar,1),("Ar",30,ar,0)): anim(n,f,g,c)
arm.animation_data.action=bpy.data.actions["Parado"]; sc.frame_set(1); O.wm.save_as_mainfile(filepath=D+"/blend/davi.blend",compress=True)
O.object.select_all(action="DESELECT"); ob.select_set(True); arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=D+"/../jogo/modelos/Davi.glb",export_format="GLB",use_selection=True,export_image_format="NONE",export_yup=True,export_animation_mode="ACTIONS",export_force_sampling=True)
print("OK")
