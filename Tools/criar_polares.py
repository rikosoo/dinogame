"""Prototipos dos dois animais da noite polar. Nanuqsaurus, o tiranossauro do Artico: parte do Carnotauro, sem chifres, de focinho comprido.
Leaellynasaura, herbivoro pequeno e esguio, de olhos enormes e cauda com o triplo do corpo: feito aqui, de elipsoides, cada um preso a um osso.
Uso: python criar_polares.py <especie> && python preparar_novos.py <especie>"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from comum import *
n=sys.argv[1]; limpar(); sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(max(0,min(1,(v-a)/(b-a))))
def sair():
    ativo(o); arm.select_set(True)
    O.export_scene.gltf(filepath=D+f"/base/{n}_prototipo.glb",export_format="GLB",use_selection=True,export_animations=False,export_yup=True)
if n=="nanuqsaurus":
    O.import_scene.gltf(filepath=D+"/base/carnotaurus_prototipo.glb")
    o=next(x for x in bpy.data.objects if x.type=="MESH" and x.vertex_groups); arm=next(x for x in bpy.data.objects if x.type=="ARMATURE")
    for x in list(bpy.data.objects):
        if x not in(o,arm): bpy.data.objects.remove(x)
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    def f(x,y,z):
        k=sm(-y,1.05,1.45); z=2.90+(z-2.90)*(1-.72*k) if z>2.90 else z; x*=1-(.10+.22*sm(z,2.85,3.0))*k; return x,y-.30*max(0,-y-1.20),2.62+(z-2.62)*(1-.06*k)-.03*k
    b=bmesh.new(); b.from_mesh(o.data); ms=[m.name.split("_",1)[1] for m in o.data.materials]
    bmesh.ops.delete(b,geom=[q for q in b.faces if ms[q.material_index]=="chifres" or ms[q.material_index]=="pupila" and q.calc_center_median().y<-1.5],context="FACES"); [b.verts.remove(v) for v in list(b.verts) if not v.link_faces]
    for v in b.verts: v.co=f(*v.co)
    b.to_mesh(o.data); b.free(); o.name=n
    for m in o.data.materials: m.name="Nanuq_"+m.name.split("_",1)[1]
    sair(); sys.exit()
M={q:mat("Leael_"+q,(.4,.4,.4)) for q in("pele","bico","olhos","pupila","unhas")}; pecas=[]
def corrente(osso,m,*pts,passo=.35):
    vs=[]; fs=[]
    for a,b_ in zip(pts,pts[1:]) if len(pts)>1 else ((pts[0],pts[0]),):
        c=max(1,int((V(a[:3])-V(b_[:3])).length/(min(a[3],a[4],b_[3],b_[4])*passo))) if a is not b_ else 0
        for i in range(c+1):
            q=np.array(a)+(np.array(b_)-np.array(a))*(i/c if c else 0); fs+=[tuple(int(j)+len(vs) for j in f) for f in BF]; vs+=list(BV*np.array([q[3],(q[3]+q[4])/2 if len(q)<6 else q[5],q[4]])+q[:3])
    e=malha("p",vs,fs,M[m]); e.vertex_groups.new(name=osso).add(range(len(vs)),1,"REPLACE"); pecas.append(e)
OS={"root":((0,0,0),(0,0,.8)),"body":((0,.36,.78),(0,.20,.84)),"head":((0,-.42,1.20),(0,-.60,1.19)),"jaw":((0,-.40,1.125),(0,-.60,1.08))}
Y=(.52,1.30,2.15,3.00,3.85); Z=(.80,.84,.86,.90,1.00)
for i in range(4): OS[f"tail{i}"]=((0,Y[i],Z[i]),(0,Y[i+1],Z[i+1]))
for k in(1,-1):
    OS[f"thigh{k}"]=((k*.13,.34,.76),(k*.17,.08,.48)); OS[f"shin{k}"]=((k*.17,.08,.48),(k*.16,.36,.19)); OS[f"foot{k}"]=((k*.16,.36,.19),(k*.16,.10,.03))
    OS[f"arm{k}"]=((k*.10,-.12,.84),(k*.14,-.06,.66)); OS[f"forearm{k}"]=((k*.14,-.06,.66),(k*.12,-.24,.58))
corrente("body","pele",(0,.62,.79,.10,.11),(0,.36,.77,.145,.17),(0,.10,.78,.15,.175),(0,-.10,.85,.105,.13),(0,-.20,.95,.062,.075),(0,-.29,1.08,.048,.058),(0,-.36,1.17,.050,.055))
corrente("head","pele",(0,-.38,1.205,.066,.066),(0,-.47,1.215,.070,.062),(0,-.56,1.185,.046,.042),(0,-.64,1.160,.028,.026))
corrente("jaw","pele",(0,-.42,1.140,.048,.020),(0,-.54,1.120,.034,.018),(0,-.62,1.112,.022,.014))
corrente("head","bico",(0,-.650,1.150,.022,.022)); corrente("jaw","bico",(0,-.632,1.108,.018,.012))
for k in(1,-1):
    corrente("head","olhos",(k*.045,-.480,1.222,.031,.040,.042)); corrente("head","pupila",(k*.0705,-.488,1.224,.0085,.023,.019))
    corrente(f"thigh{k}","pele",(k*.12,.34,.76,.085,.13),(k*.165,.10,.50,.052,.060)); corrente(f"shin{k}","pele",(k*.17,.08,.48,.050,.055),(k*.165,.22,.34,.040,.042),(k*.16,.36,.19,.022,.024))
    corrente(f"foot{k}","pele",(k*.16,.36,.19,.022,.024),(k*.16,.16,.055,.026,.024))
    for d in(-.045,0,.045):
        corrente(f"foot{k}","pele",(k*.16+d*.4,.16,.050,.017,.016),(k*.16+d,.03-.02*(d==0),.018,.012,.012)); corrente(f"foot{k}","unhas",(k*.16+d*1.1,.012-.02*(d==0),.014,.007,.007,.020))
    corrente(f"arm{k}","pele",(k*.10,-.12,.84,.036,.042),(k*.14,-.06,.66,.024,.026)); corrente(f"forearm{k}","pele",(k*.14,-.06,.66,.022,.024),(k*.12,-.24,.58,.014,.014))
    for d in(-.016,0,.016): corrente(f"forearm{k}","unhas",(k*.12+d,-.268,.575,.006,.006,.022))
R=(.100,.066,.044,.028,.012)
for i in range(4): corrente(f"tail{i}","pele",(0,Y[i],Z[i],R[i],R[i]*1.1),(0,Y[i+1],Z[i+1],R[i+1],R[i+1]*1.1))
o=pecas[0]; juntar(o,pecas[1:]); o.name=n; ad=bpy.data.armatures.new("A"); arm=bpy.data.objects.new("A",ad); bpy.context.collection.objects.link(arm); ativo(arm); O.object.mode_set(mode="EDIT")
for q,(a,b_) in OS.items():
    e=ad.edit_bones.new(q); e.head=a; e.tail=b_
    if q!="root": e.parent=ad.edit_bones["root"]
O.object.mode_set(mode="OBJECT"); o.parent=arm; o.modifiers.new("a","ARMATURE").object=arm; sair()
