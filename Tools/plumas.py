"""Plumagem em camadas, a ideia do prototipo do Deinonychus: penas de contorno sobre o corpo, asas, leque da cauda e crista.
Cada pena e uma lamina curva; a forma fina (haste, barbas, ponta gasta) vem de plumas.gdshader.
Cor por vertice: RGB a cor, A quanto a pena se erica. UV: x na largura, y da raiz a ponta."""
from comum import *
from mathutils.kdtree import KDTree
sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(max(0,min(1,(v-a)/(b-a))))
TONS=[np.array(c) for c in((.060,.036,.020),(.095,.060,.032),(.036,.026,.019))]      # os tres marrons do prototipo
CREME=np.array((.20,.145,.085)); PRETO=np.array((.012,.011,.011)); FERRUGEM=np.array((.16,.050,.018))
def plumar(o,esc,m,med):
    """o: corpo ja com pesos; med: medidas em unidades do quadril (ver criar_dinos)"""
    ox,oy,oz,br,hy,hz,rabo=(med[k] for k in("ox","oy","oz","br","hy","hz","rabo")); rg=np.random.default_rng(7)
    vs=[];fs=[];uv=[];cs=[];ns=[];ps=[]; nomes=[g.name for g in o.vertex_groups]
    def pena(p,d,n,l,w,cor,eri,peso,curva=.16,seg=3,barra=None):
        """p raiz, d direcao, n para fora; peso: {osso: valor}"""
        d=V(d).normalized(); n=V(n); n=(n-d*n.dot(d)).normalized(); lado=d.cross(n); i=len(vs)
        for j in range(seg+1):
            t=j/seg; c=V(p)+d*l*t-n*l*curva*t*t; a=w*(.62,1.0,1.0,.72)[j]*.5 if seg==3 else w*.5*(.70+.55*sin(pi*min(1,t*1.15)))
            co=cor*(barra(t) if barra else 1)*(1.10-.35*(1-t))
            for k in(-1,1): vs.append((c+lado*a*k-n*a*.22)*esc); uv.append((.5+.5*k,t)); cs.append((*co,eri*t)); ns.append(n); ps.append(peso)
        fs.extend((i+2*j,i+2*j+1,i+2*j+3,i+2*j+2) for j in range(seg))
    # --- penas de contorno: pontos bem espalhados sobre a pele
    me=o.data; me.calc_loop_triangles(); T=np.array([t.vertices[:] for t in me.loop_triangles]); P=np.array([v.co for v in me.vertices])/esc; N=np.array([v.normal for v in me.vertices])
    A=np.linalg.norm(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]),axis=1); q=rg.choice(len(T),42000,p=A/A.sum()); b=rg.random((42000,2)); b=np.where(b.sum(1,keepdims=True)>1,1-b,b); w3=np.c_[1-b.sum(1),b]
    pts=(P[T[q]]*w3[:,:,None]).sum(1); nor=(N[T[q]]*w3[:,:,None]).sum(1); perto=T[q][np.arange(len(q)),w3.argmax(1)]
    cel={}; feitas=0
    for p,n,iv in zip(pts,nor,perto):
        x,y,z=p; n=V(n).normalized(); g={nomes[e.group]:e.weight for e in me.vertices[iv].groups if e.weight>.02}; tem=lambda *k:sum(v for a,v in g.items() if a.startswith(k))
        perna=tem("coxa","canela","meta","pe"); perna=tem("coxaE","coxaD","canela","meta","peE","peD"); braco=tem("braco","ante"); cauda=tem("rabo"); cabeca=tem("cabeca","mandibula"); pesc=tem("pescoco")
        if tem("mandibula")>.3 or y<hy-.115 or tem("ante")>.4: continue
        if perna>.5:
            if z<.52: continue
            l=.105*sm(z,.50,.72)+.028; f=(0,.42,-1); eri=.25
        elif braco>.5: l=.050; f=(0,.5,-1); eri=.2
        elif cabeca>.5: k=sm(-y,-hy+.115,-hy-.03); l=.018+.036*k; f=(0,1,-.10); eri=.8
        elif pesc>.4 and y<-.60: l=.072+.030*max(0,n.z); f=(0,.62,-.75); eri=1.
        elif y>.12: k=sm(y,.12,1.3*rabo); l=.095+.02*k; f=(0,1,-.02); eri=.35
        else: l=.100-.022*max(0,-n.z); f=(0,1,-.22); eri=.75*max(0,n.z)+.2
        r=l*.175; c=tuple(int(a//.032) for a in p); viz=[a for i in(-1,0,1) for j in(-1,0,1) for k in(-1,0,1) for a in cel.get((c[0]+i,c[1]+j,c[2]+k),())]
        if any((a[0]-x)**2+(a[1]-y)**2+(a[2]-z)**2<r*r for a in viz): continue
        cel.setdefault(c,[]).append((x,y,z)); feitas+=1; f=V(f); t=f-n*f.dot(n)
        if t.length<.12: t=V((0,.3,-1))-n*V((0,.3,-1)).dot(n)
        t.normalize(); d=(t+n*(.20+.10*rg.random())+V(rg.normal(0,.07,3))).normalized()
        dorso=sm(n.z,-.35,.65); cor=TONS[rg.choice(3,p=(.45,.30,.25))]*(1.25-.65*dorso)+CREME*.55*(1-sm(n.z,-.8,-.1))*(perna<.5)
        fx=sin(y*21+2.0*noise.noise(V(p)*4)); cor=cor*(1-.55*sm(fx,.25,.8)*dorso)
        if pesc>.4 or cabeca>.5: cor=cor*.75+FERRUGEM*.55*sm(abs(n.x),.35,.9)*sm(z,1.15,1.35)
        pena(V(p)-n*.006,d,n,l*(.85+.3*rg.random()),l*.30,np.maximum(cor*.72,.006),eri,g)
    # --- asas: remiges presas ao antebraco, com duas camadas de coberteiras
    faixa=lambda n0,e=.40:(lambda t:1-e*(.5+.5*np.sign(sin(t*n0))))
    for s,k in(("E",1),("D",-1)):
        a=V((k*(ox+.05*br),oy+.07*br,oz-.15*br)); b_=V((k*(ox+.05*br),oy-.10*br,oz-.24*br)); eixo=b_-a; fora=V((k,.12,.18)).normalized()
        for camada,(num,l0,w,alt) in enumerate(((17,.34,.030,0),(16,.165,.030,.007),(15,.085,.028,.013))):
            for i in range(num):
                t=i/(num-1); p=a+eixo*(-.10+1.14*t)+fora*(alt+.0012*(i%2)); d=V((k*(.30-.10*t),1.15-.55*t,-.30-.85*t)); l=l0*(.62+.50*sin(pi*(.10+.72*t)))*(.93+.14*rg.random())
                pena(p,d,fora,l,w,(TONS[2] if camada==0 else TONS[i%2])*(.55,.75,.85)[camada]+CREME*(.10 if camada==1 else 0),.45,{"ante"+s:1},.10,5,faixa(17+2*t) if camada==0 else None)
    # --- leque da cauda
    for i in range(20):
        t=i/19; y=(.92+.80*t)*rabo
        for k in(1,-1):
            for camada in(0,1):
                p=(k*.010,y,1.0-.02*(1-t)+.006*camada+.0008*i); l=(.150+.16*sin(pi*(.15+.62*t)))*(1,.55)[camada]
                pena(p,(k*(.75-.50*t),1,.02),(k*-.10,0,1),l,.050,TONS[2]*1.1 if camada==0 else TONS[i%2]*1.2,.5,{"rabo3":1},.06,5,faixa(15) if camada==0 else None)
    # --- crista, que se levanta na ameaca
    for i in range(34):
        t=i/33; p=V((0,hy-.02,hz+.070)).lerp(V((0,-.60,1.20)),t)+V((rg.normal(0,.012),0,0)); n=V((0,-.55,.80)); osso="cabeca" if t<.18 else "pescoco2" if t<.55 else "pescoco1"
        pena(p-n*.010,(rg.normal(0,.22),1,.10-.45*t),n,.115+.05*sin(pi*t),.030,PRETO*1.6+FERRUGEM*(.7 if i%3==0 else .1),1.6,{osso:1},.02)
    q=malha("plumas",vs,fs,m); u=q.data.uv_layers.new(name=o.data.uv_layers[0].name); [setattr(u.data[l.index],"uv",uv[l.vertex_index]) for l in q.data.loops]
    c=q.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); c.data.foreach_set("color",np.array(cs,"f4").ravel()); q.data.color_attributes.active_color=c
    G={a:q.vertex_groups.new(name=a) for a in nomes}
    for i,g in enumerate(ps):
        top=sorted(g.items(),key=lambda e:-e[1])[:4]; tot=sum(v for _,v in top)
        for a,v in top: G[a].add([i],v/tot,"REPLACE")
    ativo(q); O.object.shade_smooth(); q.data.normals_split_custom_set_from_vertices([tuple(n) for n in ns])     # luz da superficie, nao de cada lamina
    print("plumas",feitas,"de contorno,",len(fs),"faces"); return q
