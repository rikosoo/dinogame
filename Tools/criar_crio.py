"""Prototipo do Criolofossauro, o carnivoro do gelo: parte do Dilofossauro (parente proximo), sem as duas cristas,
com cranio mais alto, pescoco mais grosso e a crista em leque atravessada sobre os olhos.
Uso: python criar_crio.py && python preparar_novos.py cryolophosaurus"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
limpar(); O.import_scene.gltf(filepath=D+"/base/dilophosaurus_prototipo.glb")
o=next(x for x in bpy.data.objects if x.type=="MESH" and x.vertex_groups); arm=next(x for x in bpy.data.objects if x.type=="ARMATURE")
for x in list(bpy.data.objects):
    if x not in(o,arm): bpy.data.objects.remove(x)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
b=bmesh.new(); b.from_mesh(o.data); cr=next(i for i,m in enumerate(o.data.materials) if m.name.endswith("cristas"))
bmesh.ops.delete(b,geom=[f for f in b.faces if f.material_index==cr],context="FACES"); b.verts.ensure_lookup_table()
for v in b.verts:
    x,y,z=v.co; k=float(sm(-y,.95,1.35)); p=float(sm(-y,-.2,.5)*(1-sm(-y,1.0,1.4)))      # cabeca; peito e pescoco
    v.co=(x*(1+.10*k+.20*p*sm(z,1.0,1.6)),y+.05*k,2.50+(z-2.50)*(1+.26*k*(z>2.50)) if k>0 else z)
topo=max(v.co.z for v in b.verts if -1.42<v.co.y<-1.18 and abs(v.co.x)<.05)
# a crista: leque de lado a lado, sulcado, curvado para a frente
dl=b.verts.layers.deform.active; H=o.vertex_groups["head"].index; NU,NVV=36,9; G=[]
for face in(0,1):
    g=[]
    for j in range(NVV):
        t=j/(NVV-1); l=[]
        for i in range(NU+1):
            u=2*i/NU-1; alto=.40*(1-.42*u*u)*(1+.05*np.cos(u*24)); y=-1.24-.05*t-.20*t*t+(.016*(1-.5*t) if face else -.016*(1-.5*t))+.010*np.cos(u*24)*sm(t,.1,.4)
            v=b.verts.new((u*(.135+.125*t**.7),y,topo-.09-.10*u*u+alto*t)); v[dl][H]=1.0; l.append(v)
        g.append(l)
    G.append(g)
def q(*v):
    f=b.faces.new(v); f.material_index=cr; f.smooth=True
for j in range(NVV-1):
    for i in range(NU): q(G[0][j][i],G[0][j][i+1],G[0][j+1][i+1],G[0][j+1][i]); q(G[1][j][i+1],G[1][j][i],G[1][j+1][i],G[1][j+1][i+1])
    q(G[0][j][0],G[0][j+1][0],G[1][j+1][0],G[1][j][0]); q(G[1][j][NU],G[1][j+1][NU],G[0][j+1][NU],G[0][j][NU])
for i in range(NU): q(G[0][-1][i],G[0][-1][i+1],G[1][-1][i+1],G[1][-1][i])
b.to_mesh(o.data); b.free()
for m in o.data.materials: m.name=m.name.replace("Dilo_","Crio_")
o.name="Criolofossauro"; ativo(o); arm.select_set(True)
O.export_scene.gltf(filepath=D+"/base/cryolophosaurus_prototipo.glb",export_format="GLB",use_selection=True,export_animations=False,export_yup=True); print("topo",topo)
