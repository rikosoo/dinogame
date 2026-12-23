"""Cria os objetos do cenario, um FBX para cada. Origem no chao, frente = -Y. Uso: blender -b -P criar_objetos.py"""
import bpy, os, math, random
from mathutils import Vector as V
from math import pi, sin, cos
D=os.path.dirname(os.path.abspath(__file__)); OUT=D+"/../Assets/Ninhada/Models/"; TEX=D+"/../Assets/Ninhada/Textures/"
bpy.ops.wm.read_factory_settings(use_empty=True); random.seed(4); O=bpy.ops; M={}
def mat(n,cor,tex=None,metal=0,rough=.6,emit=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value=(*cor,1); b.inputs["Metallic"].default_value=metal; b.inputs["Roughness"].default_value=rough
    if emit: b.inputs["Emission Color"].default_value=(*emit,1); b.inputs["Emission Strength"].default_value=2
    if tex: i=m.node_tree.nodes.new("ShaderNodeTexImage"); i.image=bpy.data.images.load(os.path.abspath(TEX+tex+".png")); m.node_tree.links.new(i.outputs[0],b.inputs["Base Color"])
    M[n]=m
mat("metal",(.3,.3,.3),"metal",.4); mat("escuro",(.03,.03,.035),None,.5,.5); mat("amarelo",(.45,.28,.03)); mat("vermelho",(.35,.02,.02),rough=.35)
mat("carne",(.3,.1,.08),"carne",rough=.25); mat("pele",(.6,.5,.45),"pele",rough=.3); mat("papel",(.5,.47,.38),rough=.9); mat("vidro",(.5,.7,.6),rough=.1); mat("brilho",(1,.9,.6),emit=(1,.85,.55)); mat("latao",(.6,.4,.12),None,.8,.35)
P=[]
def fim(m,bev=0):
    o=bpy.context.object; O.object.transform_apply(location=False,rotation=True,scale=True); o.data.materials.append(M[m])
    if bev: b=o.modifiers.new("b","BEVEL"); b.width=bev; b.segments=2; O.object.modifier_apply(modifier="b")
    P.append(o); return o
def cx(p,s,m="metal",bev=.01,r=(0,0,0)): O.mesh.primitive_cube_add(size=1,location=p,scale=s,rotation=r); return fim(m,bev)
def cil(p,r,h,m="metal",rot=(0,0,0),v=20,bev=.006):
    O.mesh.primitive_cylinder_add(vertices=v,radius=r,depth=h,location=p,rotation=rot); o=fim(m,bev); O.object.shade_smooth_by_angle(angle=.7); return o
def org(p,s,m,ruido=.08,sub=4,esc=3):
    O.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=p,scale=s); o=fim(m)
    from mathutils import noise
    for v in o.data.vertices: v.co+=v.normal*noise.noise(v.co*esc+V(p)*7)*ruido
    O.object.shade_smooth(); return o
def tubo(pts,r,m):
    c=bpy.data.curves.new("c","CURVE"); c.dimensions="3D"; c.bevel_depth=r; c.bevel_resolution=2; s=c.splines.new("NURBS"); s.points.add(len(pts)-1); s.use_endpoint_u=True; s.order_u=3
    for q,p in zip(s.points,pts): q.co=(*p,1)
    o=bpy.data.objects.new("t",c); bpy.context.collection.objects.link(o); O.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active=o; O.object.convert(target="MESH"); o=bpy.context.object; o.data.materials.append(M[m]); O.object.shade_smooth(); P.append(o)
X=(0,pi/2,0); Y=(pi/2,0,0)
def salvar(n):
    O.object.select_all(action="DESELECT")
    for o in P: o.select_set(True)
    bpy.context.view_layer.objects.active=P[0]; O.object.join(); o=bpy.context.object; o.name=n
    O.object.transform_apply(location=True,rotation=True,scale=True)
    O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.uv.cube_project(cube_size=1.5); O.object.mode_set(mode="OBJECT")
    O.export_scene.fbx(filepath=OUT+n+".fbx",use_selection=True,apply_scale_options="FBX_SCALE_ALL",bake_anim=False,path_mode="STRIP",mesh_smooth_type="FACE")
    print(n,len(o.data.polygons),[round(x,2) for x in o.dimensions]); P.clear()

# porta corta-fogo
cx((0,0,1.18),(1.56,.07,2.32),bev=.015)
for z in(.55,1.2): cx((0,-.045,z),(1.2,.03,.09),"escuro"); cx((0,.045,z),(1.2,.03,.09),"escuro")
cx((.0,-.05,1.85),(.7,.03,.32),"escuro"); cx((0,.05,1.85),(.7,.03,.32),"escuro")
for y in(-.09,.09):
    for sx in(-.62,.62): cx((sx,y,1.08),(.05,.05,.26),"amarelo")
salvar("Porta")
# gerador a diesel
cx((0,0,.12),(2.0,1.0,.24),"escuro",.02); cx((-.25,0,.70),(1.1,.72,.92),"metal",.05); cil((.65,0,.68),.34,.62,"metal",X); cil((.98,0,.68),.38,.06,"escuro",X)
for i in range(7): cx((-.68+i*.145,-.37,.72),(.04,.05,.6),"escuro",.005); cx((-.68+i*.145,.37,.72),(.04,.05,.6),"escuro",.005)
for i in range(4): cil((-.6+i*.22,0,1.24),.075,.22,"escuro")
tubo([(-.6,.1,1.3),(-.6,.2,1.7),(-.6,.42,1.9),(-.6,.42,2.9)],.065,"metal"); cx((.35,-.52,1.0),(.42,.16,.56),"amarelo",.02); cx((.35,-.61,1.08),(.30,.02,.2),"escuro"); cil((.25,-.62,.84),.035,.05,"vermelho",Y); cil((.45,-.62,.84),.045,.03,"latao",Y)
tubo([(.35,-.5,.75),(.5,-.6,.3),(.9,-.5,.05)],.022,"escuro"); salvar("Gerador")
# elevador: piso, painel e grade traseira
cx((0,0,.03),(2.0,2.1,.06),"metal"); cx((0,0,2.5),(2.0,2.1,.06),"escuro")
for i in range(11): cil((-.95+i*.19,1.0,1.27),.014,2.45,"metal",v=8,bev=0)
for z in(.35,.95,1.55): cil((0,.98,z),.022,1.95,"metal",X,10,0); [cil((sx,0,z),.022,2.0,"metal",Y,10,0) for sx in(-.97,.97)]
for sx in(-.97,.97):
    for sy in(-1,1): cx((sx,sy,1.27),(.07,.07,2.5),"escuro")
salvar("Elevador")
cx((0,0,1.3),(.24,.08,.42),"amarelo",.015); cil((0,-.05,1.38),.04,.04,"vermelho",Y); cil((0,-.05,1.22),.04,.04,"escuro",Y); salvar("Painel")
for i in range(12): cil((-.94+i*.171,0,1.2),.016,2.36,"metal",v=8,bev=0)
for z in(.05,.8,1.6,2.36): cx((0,0,z),(1.96,.045,.05),"escuro")
salvar("Grade")
# mesa de laboratorio com tralha
cx((0,0,.86),(1.8,.8,.05)); [cx((sx,sy,.42),(.05,.05,.84),"escuro") for sx in(-.82,.82) for sy in(-.34,.34)]; cx((0,0,.25),(1.7,.7,.03))
cx((-.55,.1,1.06),(.42,.36,.34),"escuro",.03); cx((-.55,-.085,1.07),(.33,.02,.24),"vidro")
for i in range(5): cx((-.02+random.uniform(-.12,.12),random.uniform(-.2,.2),.89+i*.004),(.21,.29,.003),"papel",0,(0,0,random.uniform(-.9,.9)))
for i in range(4): cil((.35+i*.09,.27,.96),.028,.15,"vidro",v=12)
cx((.4,.05,.38),(.5,.4,.24),"papel",.01); salvar("Mesa")
# armario
cx((0,0,1.0),(.9,.45,2.0),bev=.02); [cx((sx,-.235,1.02),(.42,.02,1.85),"metal",.008) for sx in(-.218,.218)]; [cx((sx,-.26,1.05),(.025,.03,.16),"escuro") for sx in(-.05,.05)]
for i in range(4): [cx((sx,-.25,1.6+i*.05),(.25,.01,.018),"escuro",0) for sx in(-.218,.218)]
salvar("Armario")
# caixote e barril
cx((0,0,.4),(.74,.74,.74),"metal",.02)
for a in(-.37,.37):
    for b in(-.37,.37): cx((a,b,.4),(.08,.08,.8),"escuro"); cx((a,0,.4+b),(.08,.8,.08),"escuro"); cx((0,a,.4+b),(.8,.08,.08),"escuro")
salvar("Caixote")
cil((0,0,.45),.29,.88,"metal",v=28); [cil((0,0,z),.305,.03,"escuro",v=28) for z in(.03,.3,.6,.88)]; cil((.12,.1,.905),.035,.03,"amarelo"); salvar("Barril")
# fusivel e lanterna
cil((0,0,.09),.032,.13,"vidro",v=16); cil((0,0,.02),.038,.045,"latao",v=16); cil((0,0,.16),.038,.045,"latao",v=16); cil((0,0,.09),.008,.13,"brilho",v=8,bev=0); salvar("Fusivel")
cil((0,.02,0),.028,.20,"escuro",Y); cil((0,-.11,0),.045,.07,"metal",Y); cil((0,-.147,0),.038,.006,"brilho",Y); cx((.045,.05,0),(.05,.02,.02),"metal",.003); cil((.07,.05,-.035),.009,.06,"vermelho",v=10); salvar("Lanterna")
# luminaria
cx((0,0,-.05),(1.25,.2,.08),"escuro"); [cil((0,y,-.11),.018,1.15,"brilho",X,10,0) for y in(-.05,.05)]; salvar("Luminaria")
# canos de teto (2 m)
[cil((x,0,z),r,2.0,"metal",Y,14,0) for x,z,r in((-.14,0,.06),(.03,.03,.04),(.15,-.02,.05))]; [cx((0,y,.06),(.45,.04,.04),"escuro") for y in(-.8,.2)]; salvar("Canos")
# ovo, casulo e ninho
org((0,0,.27),(.20,.20,.29),"pele",.025); 
for i in range(9): a=i*.7; tubo([(cos(a)*.24,sin(a)*.24,.0),(cos(a)*.215,sin(a)*.215,.16),(cos(a+.3)*.19,sin(a+.3)*.19,.36)],.013,"carne")
salvar("Ovo")
org((0,.05,.88),(.30,.24,.80),"carne",.13,5,4); org((0,-.14,1.45),(.135,.13,.17),"pele",.03); org((0,-.10,.95),(.2,.14,.3),"pele",.05)
for i in range(16): a=random.uniform(0,2*pi); z=random.uniform(.2,1.8); tubo([(cos(a)*.3,sin(a)*.24,z),(cos(a+.6)*.33,sin(a+.6)*.3,z+.12),(cos(a+1.4)*.34,sin(a+1.4)*.3-.02,z-.05),(random.uniform(-.7,.7),.33,random.uniform(.1,2.4))],random.uniform(.01,.026),"carne")
salvar("Casulo")
org((0,0,0),(1.5,1.5,.13),"carne",.12,5,3)
for i in range(46): a=random.uniform(0,2*pi); r=random.uniform(1.0,1.45); z=random.uniform(.05,.32); tubo([(cos(a+k*.28)*(r+random.uniform(-.12,.12)),sin(a+k*.28)*(r+random.uniform(-.12,.12)),z+random.uniform(-.06,.08)) for k in range(5)],random.uniform(.018,.045),random.choice(["carne","carne","escuro"]))
salvar("Ninho")
bpy.ops.wm.save_as_mainfile(filepath=D+"/blend/objetos.blend",compress=True)
