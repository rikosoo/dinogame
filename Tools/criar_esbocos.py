"""Desenhos a lapis do caderno, tirados dos proprios modelos. Uso: python criar_esbocos.py <especie>"""
import bpy, sys, os, numpy as np
from mathutils import Vector as V
from PIL import Image, ImageFilter
D=os.path.dirname(os.path.abspath(__file__)); n=sys.argv[1]; bpy.ops.wm.open_mainfile(filepath=f"{D}/blend/{n}.blend"); sc=bpy.context.scene
L,h,cy={"trex":(12.9,2.6,1.85),"deinonychus":(3.6,.75,.27),"spinosaurus":(14.2,2.9,1.9),"brachiosaurus":(19.5,6.0,.6),"triceratops":(9.6,1.5,.4),"quetzalcoatlus":(7.6,2.6,-.4),"ankylosaurus":(8.6,1.2,1.1),"stegosaurus":(10.6,1.9,1.3),"parasaurolophus":(10.6,2.0,1.6),"carnotaurus":(8.9,1.9,1.7),"dilophosaurus":(7.2,1.6,1.5),"cryolophosaurus":(8.3,1.9,1.7),"pachycephalosaurus":(4.6,1.0,.1),"compsognathus":(1.35,.27,.09),"nanuqsaurus":(8.4,1.7,1.3),"leaellynasaura":(4.2,.6,1.1),"sanajeh":(1.55,.16,0)}[n]
sc.render.engine="CYCLES"; sc.cycles.samples=24; sc.cycles.use_denoising=False; sc.render.resolution_x=640; sc.render.resolution_y=440; sc.render.film_transparent=True; sc.view_settings.view_transform="Standard"
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes["Background"].inputs[1].default_value=.45
l=bpy.data.objects.new("l",bpy.data.lights.new("l","SUN")); l.data.energy=3; l.rotation_euler=(.5,.7,0); sc.collection.objects.link(l)
for m in bpy.data.materials:
    if m.use_nodes:
        for b in m.node_tree.nodes:
            if b.type=="BSDF_PRINCIPLED": b.inputs["Base Color"].default_value=(.75,.75,.75,1)
c=bpy.data.objects.new("c",bpy.data.cameras.new("c")); c.data.type="ORTHO"; c.data.ortho_scale=L; sc.collection.objects.link(c); sc.camera=c; c.location=(40,cy-9,h+(26 if n=="sanajeh" else 4)); c.rotation_euler=(V((0,cy,h))-c.location).to_track_quat("-Z","Y").to_euler()
t=f"/tmp/esboco_{n}.png"; sc.render.filepath=t; bpy.ops.render.render(write_still=True)
im=np.asarray(Image.open(t)).astype(float)/255; a=im[...,3]; g=im[...,0]*a+(1-a); r=np.random.default_rng(1)
bl=lambda x,s: np.asarray(Image.fromarray((np.clip(x,0,1)*255).astype("uint8")).filter(ImageFilter.GaussianBlur(s))).astype(float)/255
def borda(x): gy,gx=np.gradient(x); return np.hypot(gx,gy)
Y,X=np.mgrid[:g.shape[0],:g.shape[1]]; tr=lambda p,q: .5+.5*np.sin((X*p+Y*q)+2*bl(r.random(g.shape),6)*9)
g2=bl(g,1.5); som=np.clip((.80-g2)/.55,0,1)*a
tinta=np.clip(borda(bl(a,1))*7,0,1)*.95+np.clip(borda(g2)*6,0,.6)*a+np.where(som>.12,som*tr(.75,.75)*.75,0)+np.where(som>.5,som*tr(.75,-.75)*.4,0)
tinta=np.clip(tinta*(.75+.5*bl(r.random(g.shape),.6)),0,1); o=np.zeros((*g.shape,4),"uint8"); o[...,0]=38; o[...,1]=30; o[...,2]=24; o[...,3]=tinta*255
Image.fromarray(o).save(f"{D}/../jogo/texturas/esboco_{n}.png"); os.remove(t)
