"""Segunda mao no T. rex: relevo do cranio, olhos com palpebra, dentes curvos, lingua, dobras e placas do dorso.
Chamado por preparar_trex.py, com o modelo ainda na escala do prototipo (focinho em -y, z para cima)."""
from comum import *
from mathutils.kdtree import KDTree
sm=lambda v,a,b:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
g=lambda a,b,a0,b0,sa,sb:np.exp(-((a-a0)/sa)**2-((b-b0)/sb)**2)
OLHO_Y,OLHO_Z,RAIO=-2.00,3.93,.084

def crista(y,z,pts,larg):
    """distancia suave a uma linha quebrada (y,z)"""
    d=np.full(len(y),9.0)
    for (a,b),(c,e) in zip(pts,pts[1:]):
        t=np.clip(((y-a)*(c-a)+(z-b)*(e-b))/((c-a)**2+(e-b)**2),0,1); d=np.minimum(d,np.hypot(y-a-(c-a)*t,z-b-(e-b)*t))
    return np.exp(-(d/larg)**2)

def entortar(P,solto=None):
    """a forma geral da cabeca; vale para pele, boca e dentes"""
    P=P.copy(); x,y,z=P.T; cab=sm(-y,1.35,1.75)
    f=1-.16*sm(-y,2.0,3.1)-.27*sm(z,3.50,4.05)*sm(-y,2.10,2.45)+.07*g(y,z,-1.62,3.42,.25,.25)*cab
    P[:,0]=x*f*(1+.24*np.exp(-((y+1.24)/.20)**2)*sm(z,2.95,3.2))                # pescoco grosso, sem degrau atras do cranio
    P[:,2]+=.09*np.exp(-((y+1.18)/.17)**2)*sm(z,3.45,3.95)                     # nuca musculosa
    P[:,2]-=.10*sm(-y,2.85,3.22)*sm(z,3.6,3.95)                                # o focinho cai na ponta
    return P

def esculpir(o):
    me=o.data; nomes=[m.name for m in me.materials]; idx={n:i for i,n in enumerate(nomes)}
    bm=bmesh.new(); bm.from_mesh(me)
    # fora: olhos, dentes e palpebras do prototipo (as garras dos pes ficam)
    fora=[f for f in bm.faces if nomes[f.material_index] in("olho_dino","osso") or nomes[f.material_index] in("garra","pupila") and f.calc_center_median().z>3.2 and f.calc_center_median().y>-2.5]
    bmesh.ops.delete(bm,geom=fora,context="FACES")
    pele=idx["dino_trex"]
    ar=[e for e in bm.edges if e.link_faces and all(f.material_index==pele for f in e.link_faces) and all(v.co.y<-1.25 and v.co.z>2.8 for v in e.verts)]
    bmesh.ops.subdivide_edges(bm,edges=ar,cuts=1,use_grid_fill=True); 
    for _ in range(3):                                                      # a mandibula vinha com poucas faces
        ar=[e for e in bm.edges if e.calc_length()>.034 and e.link_faces and all(f.material_index==pele for f in e.link_faces) and all(v.co.y<-1.45 and v.co.z<3.31 for v in e.verts)]
        bmesh.ops.subdivide_edges(bm,edges=ar,cuts=1); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4])
    bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); bm.to_mesh(me); bm.free(); me.update()
    n=len(me.vertices); P=np.zeros(n*3); me.vertices.foreach_get("co",P); P=P.reshape(-1,3)
    matv=np.zeros(n,int)
    for p in me.polygons:
        for i in p.vertices: matv[i]=p.material_index
    pl=matv==pele; vg={x.index:x.name for x in o.vertex_groups}; mand=np.zeros(n); brac=np.zeros(n)
    for v in me.vertices:
        for q in v.groups:
            if vg[q.group]=="mandibula": mand[v.index]=q.weight
            if vg[q.group][:4] in("brac","ante"): brac[v.index]=max(brac[v.index],q.weight)
    P=entortar(P); q=(mand>.5)&(pl|(matv==idx["gengiva"]))                    # queixo arredondado, que sobe na ponta
    k=np.clip((-P[:,1]-2.55)/.62,0,.97)*q; e=np.sqrt(1-k**2.4); P[:,0]*=np.where(q,.30+.70*e,1); zc=3.215
    P[:,2]=np.where(q&pl,zc+(P[:,2]-zc)*(.30+.70*e),P[:,2]); P[:,1]+=.05*k
    P[:,2]-=(q&pl)*.05*np.exp(-((P[:,1]+1.75)/.25)**2)*sm(-P[:,2],-3.2,-3.0)
    ch=(matv==idx["gengiva"])&(P[:,1]>-1.95)&(abs(P[:,0])>.2); P[ch,0]*=.84
    # normais com as emendas de textura soldadas
    _,inv=np.unique(np.round(P,4),axis=0,return_inverse=True); inv=inv.ravel(); me.vertices.foreach_set("co",P.ravel()); me.update()
    T=np.array([(p.vertices[0],p.vertices[i],p.vertices[i+1]) for p in me.polygons for i in range(1,len(p.vertices)-1)])
    def normais():
        c=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); N=np.zeros((inv.max()+1,3)); [np.add.at(N,inv[T[:,k]],c) for k in range(3)]; N=N[inv]; return N/np.maximum(np.linalg.norm(N,axis=1),1e-9)[:,None]
    N=normais(); x,y,z=P.T; ax=abs(x); cima=(1-mand)*sm(-y,1.42,1.65)*sm(ax,.10,.24)   # faces do cranio
    R=lambda f,s=0:np.array([noise.noise(V(p)*f+V((s,s,s))) for p in P])
    r2,r5,r11=R(2.2),R(5,3),R(11,7)
    lado=cima*sm(abs(N[:,0]),.25,.65)
    grande=np.zeros(n)
    grande+=cima*.050*crista(y,z,[(-2.30,4.00),(-2.10,4.09),(-1.86,4.13)],.075)          # sobrancelha de osso
    grande+=cima*.030*g(y,z,-2.13,4.06,.08,.07)+cima*.026*g(y,z,-1.79,4.06,.075,.08)      # os dois chifres baixos em volta do olho
    grande-=lado*.085*g(y,z,OLHO_Y,OLHO_Z-.005,.105,.085)                                   # orbita
    grande-=lado*.075*(g(y,z,-2.40,3.74,.17,.115)+.6*g(y,z,-2.60,3.68,.10,.08))             # janela do cranio, na frente do olho
    grande-=lado*.060*g(y,z,-1.70,3.78,.075,.17)                                            # atras do olho
    grande+=lado*.040*crista(y,z,[(-2.62,3.50),(-2.20,3.56),(-1.95,3.66),(-1.80,3.86)],.055) # osso da face
    grande+=lado*.050*g(y,z,-1.56,3.42,.13,.18)                                             # musculo da mordida
    meio=(1-mand)*sm(N[:,2],.2,.7)*np.exp(-(ax/.14)**2)*sm(-y,2.02,2.2)*(1-sm(-y,3.0,3.15))
    grande+=meio*(.030+.030*np.clip(np.sin(y*34)+.8*r5*2,-.4,1.2))                          # nariz calombento
    for s in(1,-1): grande-=.045*np.exp(-((x-s*.30)/.12)**2)*g(y,z,-2.97,3.73,.060,.035); grande+=.022*np.exp(-((x-s*.30)/.14)**2)*(crista(y,z,[(-3.04,3.77),(-2.97,3.80),(-2.88,3.77)],.030))
    grande+=mand*sm(ax,.2,.35)*.030*crista(y,z,[(-2.9,3.05),(-2.2,3.02),(-1.6,3.10)],.06)
    # corpo: costelas, escapula, dobras do pescoco e da barriga
    fl=pl*(1-brac)*sm(ax,.18,.45)*sm(-abs(N[:,2]),-.85,-.4)
    grande+=fl*.016*np.sin((y+.25*z)*24)*sm(z,2.2,2.5)*(1-sm(z,3.1,3.35))*sm(y,-.45,-.2)*(1-sm(y,.55,.85))
    grande+=fl*.045*crista(y,z,[(-.62,2.85),(-.30,3.25),(.05,3.42)],.10)
    pesc=pl*(1-brac)*sm(-y,.45,.8)*(1-sm(-y,1.45,1.62))
    ond=(y*.9+.45*(z-3.2))*30+3.0*r2; grande+=pesc*.017*(abs(np.sin(ond))**.6*1.6-1)*(.5+.5*sm(-z,-3.7,-3.1))
    fino=np.zeros(n); ca=pl*sm(-y,1.3,1.6)
    ruga=np.hypot((y-OLHO_Y)*.8,z-OLHO_Z); fino+=ca*(1-mand)*.009*np.sin(ruga*95+3*r5)*np.exp(-((ruga-.17)/.075)**2)*sm(ax,.2,.35)
    ruga=np.hypot(y+1.62,(z-3.27)); fino+=ca*.012*np.sin(ruga*70+4*r2)*np.exp(-((ruga-.16)/.10)**2)*sm(ax,.25,.4)
    fino+=ca*.010*np.sin(y*62+3*r5)*np.exp(-((z-3.36)/.055)**2)*(1-mand)*sm(ax,.18,.3)       # labio enrugado
    vo=np.zeros(n); onde=np.where(ca>.02)[0]
    for i in onde: d,_=noise.voronoi(V(P[i])*(9.5+2.5*sm(P[i][1],-2.6,-1.7))); vo[i]=min(1,(d[1]-d[0])*2.6)
    fino+=ca*(.013*vo**.6-.008)*(.45+.55*sm(z,3.35,3.8))
    fino+=pl*.006*r11
    P[:]=P+N*((grande+fino)*pl)[:,None]
    me.vertices.foreach_set("co",P.ravel()); me.update()
    # pintura: fundo das dobras escuro, orla do olho, labio manchado em vez de vermelho
    at=me.color_attributes["Col"]; C=np.zeros(n*4,"f4"); at.data.foreach_get("color",C); C=C.reshape(-1,4)
    C[:,0]=np.where(pl,C[:,0]*np.clip(1+grande*np.where(grande<0,4.2,2.0)+fino*np.where(fino<0,42,14),.28,1.45),C[:,0])
    C[:,0]*=np.where(pl,1-.30*np.exp(-(np.hypot((y-OLHO_Y)*.85,z-OLHO_Z)/.11)**2)*cima,1)
    C[:,0]*=np.where(pl,1+.30*sm(-N[:,2],.1,.8)*sm(z,1.6,2.3),1); C[:,0]=np.clip(C[:,0],.10,1)
    dentro=sm(-N[:,2],.72,.92)*sm(.46-ax,0,.05)*(1-mand)*sm(-y,1.6,1.8)*(z<3.50)
    fora_=np.clip(np.exp(-((z-3.29)/.055)**2)*sm(-y,1.9,2.3)*sm(r5+.6*r11,.10,.5),0,1)*.8
    esc=sm(r11+.4*r5,.22,.5)*g(y,z,-2.6,3.12,.5,.10)*mand*.45                                 # escorrido no queixo
    C[:,2]=np.where(pl&(y<-1.4),np.maximum(np.maximum(dentro,fora_),esc),C[:,2]); at.data.foreach_set("color",C.ravel())
    kd=KDTree(n); onde=np.where(pl)[0]
    for i in onde: kd.insert(V(P[i]),i)
    kd.balance()
    uvn=me.uv_layers[0].name; uv=np.zeros((n,2)); 
    for l in me.loops: uv[l.vertex_index]=me.uv_layers[0].data[l.index].uv
    novas=[]
    def nova(nome,vs,fs,m,pesos,cor,uvs):
        q=malha(nome,vs,fs,me.materials[idx[m]] if m in idx else mats.setdefault(m,mat(m,(.3,.25,.2))))
        for p in q.data.polygons: p.use_smooth=True
        for a in {k for w in pesos for k in w}:
            G=q.vertex_groups.new(name=a)
            for i,w in enumerate(pesos):
                if w.get(a,0)>.004: G.add([i],float(w[a]),"REPLACE")
        c=q.data.color_attributes.new("Col","FLOAT_COLOR","POINT"); c.data.foreach_set("color",np.array(cor,"f4").ravel())
        u=q.data.uv_layers.new(name=uvn)
        for l in q.data.loops: u.data[l.index].uv=uvs[l.vertex_index]
        novas.append(q); return q
    mats={}
    def grade(a,b,fecha=False): return [(i*b+j,i*b+(j+1)%b,(i+1)*b+(j+1)%b,(i+1)*b+j) for i in range(a-1) for j in range(b if fecha else b-1)]
    # --- olhos: globo afundado e palpebra grossa, com a de cima pesada
    for s in(1,-1):
        cand=[i for i in onde if x[i]*s>.2 and abs(y[i]-OLHO_Y)<.03 and abs(z[i]-OLHO_Z)<.03]; sup=np.median(abs(P[cand,0]))
        fr=V((s*.90,-.40,.05)).normalized(); up=V((0,0,1)); lad=up.cross(fr).normalized(); up=fr.cross(lad); lad*=-s   # lad aponta para o focinho... nos dois lados
        if lad.y>0: lad=-lad
        ce=V((s*(sup-RAIO*.42),OLHO_Y,OLHO_Z)); print("olho",[round(q,3) for q in ce],"superficie",round(float(sup),3))
        a,b=15,28; vs=[];us=[]
        for i in range(a):
            th=radians(1+100*i/(a-1))
            for j in range(b): ph=2*pi*j/b; d=fr*cos(th)+(lad*cos(ph)+up*sin(ph))*sin(th); vs.append(ce+d*RAIO*(1+.05*max(0,1-th/.5))); us.append((.5+.5*sin(th)*cos(ph),.5+.5*sin(th)*sin(ph)))
        nova("globo",vs,grade(a,b,True) if s>0 else [f[::-1] for f in grade(a,b,True)],"olho_rex",[{"cabeca":1}]*len(vs),[(1,0,0,1)]*len(vs),us)
        a,b=11,40; vs=[];co=[];us=[]
        for i in range(a):
            t=i/(a-1)
            for j in range(b):
                ph=2*pi*j/b; c_,s_=cos(ph),sin(ph); alto_=(27 if s_>0 else 31)-(9*c_ if s_>0 else 0)     # a de cima desce para o focinho: olhar bravo
                ab=radians(1/((abs(c_)/58)**2.0+(abs(s_)/alto_)**2.0)**.5); th=ab+(radians(112)-ab)*t; borda=sin(min(1,t/.28)*pi/2)
                rr=RAIO*(1.03+.15*borda+.26*t*t+(.05*sin(t*22+1.5*s_)*(1-t)*borda)); d=fr*cos(th)+(lad*c_+up*s_)*sin(th); vs.append(ce+d*rr)
                som=.30+.62*borda*(.55+.45*sin(t*22+1.5*s_)**2); co.append((som,0,0,1)); _,k,_=kd.find(vs[-1]); us.append(uv[k])
        k0=kd.find(ce+fr*.2)[1]; us=[(uv[k0][0]+(j/b-.5)*.03,uv[k0][1]+i/a*.02) for i in range(a) for j in range(b)]
        nova("palpebra",vs,grade(a,b,True) if s>0 else [f[::-1] for f in grade(a,b,True)],"dino_trex",[{"cabeca":1}]*len(vs),co,us)
    # --- dentes: curvos, achatados, cada um de um tamanho
    rs=np.random.default_rng(7); dy=lambda y_:np.interp(y_,[-3.0,-1.8],[.315,.435])
    def dente(p,lx,comp,larg,baixo,osso):
        a,b=8,9; vs=[];co=[]
        for i in range(a):
            t=i/(a-1); w=larg*(1-t**1.7)*(1-.12*t)+.0012
            for j in range(b):
                ph=2*pi*j/b; vs.append(V(p)+V((lx*.10*comp*sin(t*2.2),.34*comp*t*t,(-1 if baixo else 1)*comp*t))+V((w*.72*cos(ph),w*sin(ph),0)))
                k=.42+.58*sm(np.array(t),.02,.45); co.append((k*(1-.05*rs.random()),k*k*.97,k**3*.86,1))
        fs=grade(a,b,True); nova("dente",vs,[f[::-1] for f in fs] if baixo else fs,"dente",[{osso:1}]*len(vs),co,[(0,0)]*len(vs))
    linha={"cabeca":[],"mandibula":[]}
    for s in(1,-1):
        for k in range(13):                                            # em cima: 3 pequenos na ponta, os maiores no meio
            if k<3: p=(s*(.055+.095*k),-3.115+.030*k*k*.5,3.36); c=.095+.012*k; w=.022
            else: f=(k-3)/9; yy=-2.96+f*1.08; p=(s*dy(yy),yy,3.35-.0*f); c=np.interp(f,[0,.18,.35,.6,1],[.15,.235,.225,.16,.07]); w=.022+.075*c
            c*=rs.uniform(.80,1.12); c*=.55 if (k,s) in((6,1),(8,-1)) else 1
            q=entortar(np.array([p]))[0]; dente(q,s,c,w,True,"cabeca"); linha["cabeca"].append((s,q))
        for k in range(12):
            if k<2: p=(s*(.045+.085*k),-2.965+.03*k,3.215); c=.075; w=.018
            else: f=(k-2)/9; yy=-2.86+f*.98; p=(s*(dy(yy)-.055-.035*(1-f)**4),yy,3.20); c=np.interp(f,[0,.2,.5,1],[.10,.145,.125,.06]); w=.019+.06*c
            q=entortar(np.array([p]))[0]; dente(q,s,c*rs.uniform(.8,1.12),w,False,"mandibula"); linha["mandibula"].append((s,q))
    # gengiva: um cordao irregular na raiz dos dentes
    for osso,ps in linha.items():
        e=[p for s,p in ps if s<0][::-1]+[p for s,p in ps if s>0]; e=np.array(e); m_=130; t0=np.linspace(0,1,len(e)); L=np.stack([np.interp(np.linspace(0,1,m_),t0,e[:,c]) for c in range(3)],1); vs=[]
        for i,p in enumerate(L):
            d=L[min(i+1,m_-1)]-L[max(i-1,0)]; d/=np.linalg.norm(d); q=np.cross(d,(0,0,1)); q/=np.linalg.norm(q); r=(.036 if osso=="cabeca" else .026)+.007*sin(i*1.35)
            for j in range(8): ph=2*pi*j/8; vs.append(p+q*r*.95*cos(ph)+np.array((0,0,1))*(r*sin(ph)+(.022 if osso=="cabeca" else -.004)))
        nova("gengiva_",vs,grade(m_,8,True),"gengiva",[{osso:1}]*len(vs),[(.6,0,0,1)]*len(vs),[(i*.01,0) for i in range(len(vs))])
    # lingua: grossa, com um sulco no meio
    a,b=22,18; vs=[]
    for i in range(a):
        t=i/(a-1); w=.185*sin(pi*min(1,.12+t*.95)*.5+0)*(1-sm(np.array(t),.72,1.0)*.86) if t<1 else .02; yy=-1.55-1.24*t; zc=3.265+.05*sin(pi*t)+.03*t*t
        for j in range(b): ph=2*pi*j/b; h=.055*(1-.5*t); vs.append(V((w*cos(ph),yy,zc+h*sin(ph)-(.020*np.exp(-(cos(ph)/.22)**2) if sin(ph)>0 else 0)+.004*sin(i*2.1+j))))
    nova("lingua",vs,grade(a,b,True)+[tuple(range((a-1)*b,a*b))],"gengiva",[{"mandibula":1}]*len(vs),[(.8,0,0,1)]*len(vs),[(i*.01,.5) for i in range(len(vs))])
    # placas do dorso: duas fileiras desencontradas da nuca ate a cauda
    yy=-1.42; k=0
    while yy<4.9:
        gr=np.interp(yy,[-1.4,-.6,1.0,3.0,4.9],[.045,.075,.070,.048,.022]); c=[i for i in onde if abs(y[i]-yy)<.05 and ax[i]<.10 and N[i][2]>.5]
        if c:
            topo=P[c][:,2].max(); xs=(1 if k%2 else -1)*gr*.33; base=kd.find(V((xs,yy,topo)))[1]; w={vg[q.group]:q.weight for q in me.vertices[int(base)].groups}; p0=P[base]
            a,b=6,10; vs=[];co=[]
            for i in range(a):
                t=i/(a-1); rr=gr*(1.15-t)**.8*(1-t*.55)
                for j in range(b): ph=2*pi*j/b; vs.append((p0[0]+rr*.62*cos(ph),p0[1]+rr*1.25*sin(ph)+gr*.75*t*t,p0[2]-.022+gr*.95*t)); co.append((min(1,C[base][0]*(.55+.95*t)),0,0,1))
            nova("placa",vs,grade(a,b,True)+[tuple(range((a-1)*b,a*b))],"dino_trex",[w]*len(vs),co,[(uv[base][0]+.004*cos(j),uv[base][1]+.002*j) for j in range(len(vs))])
        yy+=gr*1.35; k+=1
    print("placas",k,"vertices",n); juntar(o,novas)
