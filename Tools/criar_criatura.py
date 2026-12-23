"""Cria a criatura (malha, esqueleto, animacoes) e exporta FBX + .blend.
Uso: blender -b -P criar_criatura.py   (ou python com o modulo bpy)"""
import bpy, os, math
from mathutils import Vector as V, Quaternion as Q
from math import sin, cos, pi, radians
D=os.path.dirname(os.path.abspath(__file__)); TEX=D+"/../Assets/Ninhada/Textures/"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene; sc.render.fps=30

def mat(n,tex=None,cor=(1,1,1),rough=.5):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value=(*cor,1); b.inputs["Roughness"].default_value=rough
    if tex:
        i=m.node_tree.nodes.new("ShaderNodeTexImage"); i.image=bpy.data.images.load(os.path.abspath(TEX+tex+".png")); m.node_tree.links.new(i.outputs[0],b.inputs["Base Color"])
    return m
PELE=mat("pele","pele",rough=.35); OSSO=mat("osso",cor=(.32,.26,.17),rough=.4); BOCA=mat("carne","carne",rough=.25)

# ---- corpo: bolas interpoladas ao longo de curvas, fundidas por remesh ----
mb=bpy.data.metaballs.new("x"); bpy.data.metaballs.remove(mb)
balls=[]
def cadeia(pts,passo=.35):
    """pts = (x,y,z,raioX,raioZ)"""
    for a,b in zip(pts,pts[1:]):
        n=max(2,int((V(a[:3])-V(b[:3])).length/(min(a[3],b[3],a[4],b[4])*passo)))
        for i in range(n+1):
            t=i/n; balls.append([a[k]+(b[k]-a[k])*t for k in range(5)])
def par(pts,**k):
    cadeia(pts,**k); cadeia([(-p[0],*p[1:]) for p in pts],**k)
cadeia([(0,.12,1.30,.15,.18),(0,-.15,1.36,.13,.15),(0,-.40,1.44,.17,.22),(0,-.62,1.50,.18,.24),(0,-.80,1.60,.11,.15)])
cadeia([(0,-.80,1.60,.11,.15),(0,-.92,1.78,.075,.09),(0,-1.0,1.95,.065,.075),(0,-1.12,2.06,.08,.085)])
cadeia([(0,.12,1.30,.14,.17),(0,.45,1.28,.10,.12),(0,.9,1.20,.065,.075),(0,1.4,1.12,.04,.045),(0,2.0,1.14,.018,.02)])
cadeia([(0,-1.10,2.07,.105,.10),(0,-1.24,2.08,.10,.085),(0,-1.42,2.045,.065,.05),(0,-1.62,2.015,.045,.035)])   # cranio
cadeia([(0,-1.12,1.98,.075,.045),(0,-1.30,1.93,.06,.028),(0,-1.58,1.905,.036,.02)])                             # mandibula
par([(.06,-1.12,2.11,.04,.04),(.055,-1.28,2.125,.028,.025),(.03,-1.45,2.075,.018,.018)])                       # arcadas sem olhos
par([(.12,.08,1.28,.12,.16),(.19,-.08,1.02,.10,.115),(.21,-.22,.76,.06,.065)])      # coxa
par([(.21,-.22,.76,.06,.065),(.21,-.05,.58,.055,.065),(.21,.16,.34,.032,.034)])     # canela
par([(.21,.16,.34,.034,.036),(.21,.05,.14,.028,.03),(.21,-.02,.06,.045,.04)])       # metatarso
for dx in(-.07,0,.07): par([(.21+dx*.3,-.02,.05,.032,.032),(.21+dx,-.16,.055,.026,.026),(.21+dx*1.5,-.27,.032,.02,.02)])
par([(.13,-.62,1.42,.075,.085),(.22,-.56,1.26,.045,.05),(.27,-.44,1.06,.032,.034)])  # braco
par([(.27,-.44,1.06,.034,.036),(.27,-.62,.95,.028,.028),(.24,-.80,.90,.030,.026)])   # antebraco
for dx,dz in((-.05,.02),(0,0),(.05,-.01)): par([(.24+dx*.4,-.80,.90,.018,.018),(.24+dx,-.90,.90+dz,.014,.014),(.24+dx*1.3,-1.0,.84+dz,.011,.011)])
for i in range(13):                                                                   # vertebras salientes
    y=-.78+i*.13; z=(1.75-.02*i if i<2 else 1.70-.022*(i-2)) if y<.2 else 1.44-(y-.2)*.26
    cadeia([(0,y,z-.05,.022,.04),(0,y+.03,z+.0,.014,.03)])
for i in range(5):                                                                    # costelas
    y=-.68+i*.10; w=.185-.012*abs(i-1)
    par([(.05,y+.05,1.66-i*.025,.014,.014),(w,y+.02,1.52-i*.02,.015,.015),(w*.9,y-.03,1.36-i*.01,.014,.014),(.06,y-.07,1.26+i*.012,.012,.012)])
# malha unica com todas as bolas
import numpy as np, bmesh
bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1); bv=np.array([v.co[:] for v in bm.verts]); bf=[[v.index for v in f.verts] for f in bm.faces]; bm.free()
vs=[];fs=[]
for x,y,z,rx,rz in balls:
    o=len(vs)*len(bv); vs.append(bv*np.array([rx,(rx+rz)/2,rz])+np.array([x,y,z])); fs+=[[i+o for i in f] for f in bf]
me=bpy.data.meshes.new("Criatura"); me.from_pydata(np.concatenate(vs).tolist(),[],fs); ob=bpy.data.objects.new("Criatura",me); sc.collection.objects.link(ob)
bpy.context.view_layer.objects.active=ob; ob.select_set(True)
def mod(tipo,**k):
    m=ob.modifiers.new("m",tipo)
    for a,b in k.items(): setattr(m,a,b)
    bpy.ops.object.modifier_apply(modifier=m.name)
mod("REMESH",mode="VOXEL",voxel_size=.011)
bm=bmesh.new(); bm.from_mesh(ob.data); falta=set(bm.verts); ilhas=[]      # descarta cavidades internas: fica so a maior ilha
while falta:
    pilha=[falta.pop()]; ilha=[]
    while pilha:
        v=pilha.pop(); ilha.append(v)
        for e in v.link_edges:
            w=e.other_vert(v)
            if w in falta: falta.discard(w); pilha.append(w)
    ilhas.append(ilha)
ilhas.sort(key=len); print("ilhas:",[len(i) for i in ilhas][-6:])
bmesh.ops.delete(bm,geom=[v for i in ilhas[:-1] for v in i],context="VERTS"); bm.to_mesh(ob.data); bm.free()
mod("SMOOTH",factor=.5,iterations=5); mod("DECIMATE",ratio=min(1,18000/len(ob.data.polygons)))
bpy.ops.object.shade_smooth(); me=ob.data; me.materials.clear(); me.materials.append(PELE); me.materials.append(BOCA)
for p in me.polygons:   # interior da boca em carne
    c=p.center
    if c.y<-1.16 and abs(c.x)<.06 and ((p.normal.z<-.5 and c.z>1.95) or (p.normal.z>.5 and c.z<1.98)): p.material_index=1
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.cube_project(cube_size=.9); bpy.ops.object.mode_set(mode="OBJECT")
print("faces do corpo:",len(me.polygons))

# ---- esqueleto ----
ad=bpy.data.armatures.new("Esqueleto"); arm=bpy.data.objects.new("Esqueleto",ad); sc.collection.objects.link(arm)
ob.select_set(False); arm.select_set(True); bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode="EDIT")
def osso(n,a,b,pai=None):
    e=ad.edit_bones.new(n); e.head=a; e.tail=b
    if pai: e.parent=ad.edit_bones[pai]
osso("quadril",(0,.12,1.30),(0,-.15,1.36)); osso("coluna",(0,-.15,1.36),(0,-.45,1.45),"quadril"); osso("peito",(0,-.45,1.45),(0,-.80,1.60),"coluna")
osso("pescoco1",(0,-.80,1.60),(0,-.94,1.82),"peito"); osso("pescoco2",(0,-.94,1.82),(0,-1.10,2.05),"pescoco1")
osso("cabeca",(0,-1.10,2.05),(0,-1.62,2.03),"pescoco2"); osso("mandibula",(0,-1.12,1.98),(0,-1.58,1.905),"cabeca")
osso("rabo1",(0,.12,1.30),(0,.6,1.25),"quadril"); osso("rabo2",(0,.6,1.25),(0,1.2,1.15),"rabo1"); osso("rabo3",(0,1.2,1.15),(0,2.0,1.14),"rabo2")
for s,k in(("E",1),("D",-1)):
    osso("coxa"+s,(k*.13,.06,1.26),(k*.21,-.22,.76),"quadril"); osso("canela"+s,(k*.21,-.22,.76),(k*.21,.16,.34),"coxa"+s)
    osso("meta"+s,(k*.21,.16,.34),(k*.21,-.02,.06),"canela"+s); osso("pe"+s,(k*.21,-.02,.06),(k*.21,-.28,.03),"meta"+s)
    osso("braco"+s,(k*.14,-.62,1.42),(k*.27,-.44,1.06),"peito"); osso("ante"+s,(k*.27,-.44,1.06),(k*.24,-.80,.90),"braco"+s); osso("mao"+s,(k*.24,-.80,.90),(k*.24,-1.0,.86),"ante"+s)
bpy.ops.object.mode_set(mode="OBJECT"); ob.select_set(True); bpy.ops.object.parent_set(type="ARMATURE_AUTO")
sem=sum(1 for v in ob.data.vertices if not v.groups); print("vertices sem peso:",sem); assert sem==0

# ---- dentes e garras (peso rigido) ----
def cone(p,dr,l,r,b):
    bpy.ops.mesh.primitive_cone_add(vertices=7,radius1=r,radius2=r*.08,depth=l,location=V(p)+V(dr).normalized()*l*.42)
    c=bpy.context.object; c.rotation_mode="QUATERNION"; c.rotation_quaternion=V(dr).to_track_quat("Z","Y"); c.data.materials.append(OSSO)
    c.vertex_groups.new(name=b).add(range(len(c.data.vertices)),1,"REPLACE"); bpy.ops.object.shade_smooth(); return c
extra=[]
for k in(1,-1):
    for i in range(11):
        t=i/10; y=-1.22-.41*t; l=.055-.018*t+.016*(i%3==0)
        extra.append(cone((k*(.075-.043*t),y,2.03-.022*t),(k*.12,-.15,-1),l,.0085,"cabeca"))
        if i<10: extra.append(cone((k*(.052-.026*t),y-.0,1.945-.022*t),(k*.18,-.1,1),l*.75,.007,"mandibula"))
    for s,kk in(("E",1),("D",-1)):
        if kk!=k: continue
        for dx in(-.07,0,.07): extra.append(cone((k*.21+dx*1.5,-.27,.035),(0,-1,-.28),.09,.017,"pe"+s))
        extra.append(cone((k*.15,-.12,.08),(0,-.6,1),.13,.02,"pe"+s))                      # garra-foice
        for dx,dz in((-.05,.02),(0,0),(.05,-.01)): extra.append(cone((k*.24+dx*1.3,-1.0,.84+dz),(0,-.7,-1),.12,.012,"mao"+s))
bpy.ops.object.select_all(action="DESELECT")
for e in extra: e.select_set(True)
ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.join()

# ---- animacoes: rotacoes em torno do eixo X/Y/Z do mundo, em graus ----
pb=arm.pose.bones
for b in pb: b.rotation_mode="QUATERNION"
def rot(n,x=0,y=0,z=0):
    r=Q((0,0,1),radians(z))@Q((0,1,0),radians(y))@Q((1,0,0),radians(x)); q=ad.bones[n].matrix_local.to_quaternion(); pb[n].rotation_quaternion=q.inverted()@r@q
def desl(z=0,y=0):
    pb["quadril"].location=ad.bones["quadril"].matrix_local.to_quaternion().inverted()@V((0,y,z))
def anim(nome,frames,f):
    a=bpy.data.actions.new(nome); a.use_fake_user=True; arm.animation_data_create(); arm.animation_data.action=a
    for i in range(0,frames+1,2):
        for b in pb: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
        f(i/frames)
        for b in pb: b.keyframe_insert("rotation_quaternion",frame=i+1)
        pb["quadril"].keyframe_insert("location",frame=i+1)
    a.use_frame_range=True; a.frame_start=1; a.frame_end=frames+1
# x positivo = a ponta do osso que aponta para baixo vai para tras (+Y) ; negativo = para a frente
def pernas(t,amp,joelho):
    for s,f in(("E",0),("D",.5)):
        p=2*pi*(t+f); sw=max(0,cos(p))        # cos>0: perna no ar, indo para a frente
        c=amp*sin(p); k=joelho*sw
        rot("coxa"+s,-c*1.0-k*.35); rot("canela"+s,k); rot("meta"+s,c*.35-k*.55); rot("pe"+s,c*.65+k*.25)
def rabo(t,a,x=0):
    for i,n in enumerate(("rabo1","rabo2","rabo3")): rot(n,x=x,z=a*sin(2*pi*t-i*.9))
def bracos(x,bal=0,t=0,mao=0):
    for s,f in(("E",0),("D",.5)): b=bal*sin(2*pi*(t+f)); rot("braco"+s,x+b); rot("ante"+s,-x*.5+b*.5); rot("mao"+s,mao)
def parado(t):
    s=sin(2*pi*t); desl(.008*s); rot("peito",1.5*s); rot("pescoco1",-2*s,z=6*s); rot("pescoco2",0,y=10*sin(2*pi*t+1),z=10*s); rot("cabeca",3*s,y=14*sin(2*pi*t+.6)); rot("mandibula",3+3*max(0,sin(6*pi*t))); rabo(t,7); bracos(4*s,mao=6*sin(4*pi*t))
def andar(t):
    desl(-.03+.022*cos(4*pi*t)); rot("quadril",z=4*sin(2*pi*t)); rot("peito",3,z=-5*sin(2*pi*t)); rot("pescoco1",6*cos(4*pi*t)); rot("pescoco2",-6*cos(4*pi*t-.5),z=5*sin(2*pi*t)); rot("cabeca",2,y=7*sin(2*pi*t)); rot("mandibula",4); pernas(t,24,48); rabo(t,11); bracos(6,8,t)
def correr(t):
    desl(-.07+.05*cos(4*pi*t)); rot("coluna",4); rot("peito",8,z=-6*sin(2*pi*t)); rot("pescoco1",26+4*cos(4*pi*t)); rot("pescoco2",10); rot("cabeca",-34); rot("mandibula",20+6*sin(4*pi*t)); pernas(t,38,75); rabo(t,9,-4); bracos(-22,16,t,-10)
def atacar(t):
    k=sin(pi*min(1,t*1.25))**.7 if t<.8 else 0; w=max(0,1-abs(t-.12)/.12)
    desl(-.10*k,-.28*k+.1*w); rot("peito",8*k-10*w); rot("pescoco1",28*k-22*w); rot("pescoco2",12*k); rot("cabeca",-30*k,y=10*sin(10*pi*t)*k); rot("mandibula",38*min(1,(k+w))); rabo(t,14); bracos(-55*k+20*w,mao=-25*k)
def farejar(t):
    k=sin(pi*t)**.5 if 0<t<1 else 0; rot("peito",10*k); rot("pescoco1",42*k); rot("pescoco2",26*k,z=22*sin(4*pi*t)*k); rot("cabeca",-30*k,y=10*sin(8*pi*t)*k,z=14*sin(4*pi*t)*k); rot("mandibula",7*k); desl(-.05*k); rabo(t,10); bracos(8*k)
for n,f,g in(("Parado",90,parado),("Andar",32,andar),("Correr",18,correr),("Atacar",30,atacar),("Farejar",80,farejar)): anim(n,f,g)
arm.animation_data.action=bpy.data.actions["Parado"]; sc.frame_set(1)
bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=D+"/blend/criatura.blend",compress=True)
bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); arm.select_set(True)
bpy.ops.export_scene.fbx(filepath=D+"/../Assets/Ninhada/Models/Criatura.fbx",use_selection=True,apply_scale_options="FBX_SCALE_ALL",add_leaf_bones=False,bake_anim_use_all_actions=True,bake_anim_use_nla_strips=False,bake_anim_simplify_factor=.2,path_mode="STRIP",mesh_smooth_type="FACE")
print("OK")
