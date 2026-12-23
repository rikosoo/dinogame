"""Funcoes comuns dos modelos: fundir elipsoides em malha, pesos, passada e exportacao."""
import bpy, bmesh, os, numpy as np
from mathutils import Vector as V, Quaternion as Q, noise
from math import sin, cos, pi, radians
D=os.path.dirname(os.path.abspath(__file__)); OUT=D+"/../jogo/modelos/"; O=bpy.ops
bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1); BV=np.array([v.co[:] for v in bm.verts]); BF=np.array([[v.index for v in f.verts] for f in bm.faces]); bm.free()
def limpar(): O.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps=30
def mat(n,c,r=.7):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=="BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value=(*c,1); b.inputs["Roughness"].default_value=r; return m
def ativo(o): O.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active=o
def malha(nome,vs,fs,m):
    me=bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in vs],[],[tuple(f) for f in fs]); o=bpy.data.objects.new(nome,me); bpy.context.collection.objects.link(o); me.materials.append(m); return o
def espelhar(c): return [(-p[0],*p[1:]) for p in c]
def fundir(nome,cadeias,m,vox,faces,ruga=0,freq=3,uv=1,base=None):
    """cadeias de (x,y,z,raio_x,raio_z) -> malha unica fechada; base=(vertices,faces) entra na mesma fusao"""
    vs=[]
    for c in cadeias:
        for a,b in zip(c,c[1:]):
            n=max(1,int((V(a[:3])-V(b[:3])).length/(min(a[3],a[4],b[3],b[4])*.35)))
            for i in range(n+1): q=np.array(a)+(np.array(b)-np.array(a))*i/n; vs.append(BV*np.array([q[3],(q[3]+q[4])/2,q[4]])+q[:3])
    VS=np.concatenate(vs); FS=[tuple(f) for f in np.concatenate([BF+i*len(BV) for i in range(len(vs))])]
    if base: FS+=[tuple(int(i)+len(VS) for i in f) for f in base[1]]; VS=np.concatenate([VS,base[0]])
    o=malha(nome,VS,FS,m); ativo(o)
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
    il.sort(key=len); bmesh.ops.delete(b,geom=[v for i in il[:-1] for v in i],context="VERTS"); b.to_mesh(o.data); b.free(); mod("SMOOTH",factor=.5,iterations=4)
    if ruga:
        nr=[v.normal.copy() for v in o.data.vertices]      # antes de mexer: cada mudanca recalcularia todas
        for v,q in zip(o.data.vertices,nr): v.co+=q*ruga*(noise.noise(v.co*freq)+.5*noise.noise(v.co*freq*2.7))
    if len(o.data.polygons)>faces: mod("DECIMATE",ratio=faces/len(o.data.polygons))
    O.object.shade_smooth(); o.data.materials.clear(); o.data.materials.append(m)
    O.object.mode_set(mode="EDIT"); O.mesh.select_all(action="SELECT"); O.uv.cube_project(cube_size=uv); O.object.mode_set(mode="OBJECT"); return o
def esqueleto(ossos):
    ad=bpy.data.armatures.new("Esqueleto"); arm=bpy.data.objects.new("Esqueleto",ad); bpy.context.collection.objects.link(arm); ativo(arm); O.object.mode_set(mode="EDIT")
    for n,a,b,p in ossos:
        e=ad.edit_bones.new(n); e.head=a; e.tail=b
        if p: e.parent=ad.edit_bones[p]
    O.object.mode_set(mode="OBJECT"); return arm
def vestir(o,arm):
    ativo(o); arm.select_set(True); bpy.context.view_layer.objects.active=arm; O.object.parent_set(type="ARMATURE_AUTO"); n=sum(1 for v in o.data.vertices if not v.groups); assert n==0,f"{n} vertices sem peso"
def cone(p,dr,l,r,osso,m):
    O.mesh.primitive_cone_add(vertices=6,radius1=r,radius2=r*.08,depth=l,location=V(p)+V(dr).normalized()*l*.42); c=bpy.context.object; c.rotation_mode="QUATERNION"; c.rotation_quaternion=V(dr).to_track_quat("Z","Y"); c.data.materials.append(m)
    c.vertex_groups.new(name=osso).add(range(len(c.data.vertices)),1,"REPLACE"); O.object.shade_smooth(); return c
def juntar(o,extra):
    ativo(o); [e.select_set(True) for e in extra]; O.object.join()
class Pose:
    """rotacoes em graus em torno dos eixos do mundo; x>0 leva a ponta de um osso pendurado para tras"""
    def __init__(s,arm,pes):
        s.arm=arm; s.pb=arm.pose.bones; s.pes=pes; s.r={}
        for b in s.pb: b.rotation_mode="QUATERNION"
        bpy.context.view_layer.update(); s.rest=[(n,s.pb[n].head.z,s.pb[n].tail.z) for n in pes]
    def rot(s,n,x=0,y=0,z=0):
        r=Q((0,0,1),radians(z))@Q((0,1,0),radians(y))@Q((1,0,0),radians(x)); q=s.arm.data.bones[n].matrix_local.to_quaternion(); s.pb[n].rotation_quaternion=q.inverted()@r@q
    def desl(s,y,z): s.pb["quadril"].location=s.arm.data.bones["quadril"].matrix_local.to_quaternion().inverted()@V((0,y,z))
    def anim(s,nome,frames,f,passo=1):
        a=bpy.data.actions.new(nome); a.use_fake_user=True; s.arm.animation_data_create(); s.arm.animation_data.action=a
        for i in range(0,frames+1,passo):
            for b in s.pb: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
            y,pulo=f(i/frames) or (0,0); s.desl(y,0); bpy.context.view_layer.update()
            s.desl(y,pulo-min(min(s.pb[n].head.z-h,s.pb[n].tail.z-t) for n,h,t in s.rest))
            for b in s.pb: b.keyframe_insert("rotation_quaternion",frame=i+1)
            s.pb["quadril"].keyframe_insert("location",frame=i+1)
        a.use_frame_range=True; a.frame_start=1; a.frame_end=frames+1
def exportar(nome,objs,anim=False,**mais):
    ativo(objs[0]); [o.select_set(True) for o in objs]
    k=dict(export_animation_mode="ACTIONS",export_force_sampling=True) if anim else dict(export_animations=False)
    O.export_scene.gltf(filepath=OUT+nome+".glb",export_format="GLB",use_selection=True,export_image_format="NONE",export_yup=True,**k,**mais)
def salvar(n): O.wm.save_as_mainfile(filepath=D+f"/blend/{n}.blend",compress=True)
