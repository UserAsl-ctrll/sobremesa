from motor import *
from motor import _val
MAD=(134,94,60);MADO=(96,66,48);MADC=(178,136,88);VIGA=(98,70,58);YESO=(222,214,204);PIEDRA=(120,114,122);ROCA=(96,92,110);HIE=(74,74,86)
TELAS=[(158,52,50),(62,96,140),(84,122,74),(196,148,66),(112,76,124),(72,128,130),(170,96,60)]

# ---------------------------------------------------------------- Suelo
def suelo(L,camino,agua=None,adoquin=.55,semilla=3):
    S=L.S;yy,xx=np.mgrid[0:L.H,0:L.W].astype(np.float32);X,Y=xx/S,yy/S
    wx=fbm(X*.9,Y*.9,semilla,3);wy=fbm(X*.9,Y*.9,semilla+40,3)
    fle=fbm(X*3.1+wx*2,Y*3.1+wy*2,semilla+7,4)          # el fleco de hojas
    pin=fbm(X*1.2+wy*3,Y*4.6+wx*3,semilla+11,3)          # la pincelada
    g=np.full((L.H,L.W,3),(100,150,64),np.float32)
    def aguada(f,e,c,s,k,borde=.012):
        nonlocal g
        v=fbm(X*f+s,Y*f,semilla+s,3)+(fle-.5)*.22;m=paso(e-borde,e+borde,v)
        g=mez3(g,c,m*k);r=np.exp(-((v-e)/.012)**2)*.16;g*=(1-r)[...,None]
    aguada(.30,.53,(76,130,60),1,.75);aguada(.42,.60,(56,108,60),2,.7);aguada(.36,.60,(128,176,72),3,.7);aguada(.8,.66,(140,184,80),4,.55)
    g*=(.90+.2*pin)[...,None]
    # Briznas: rayitas curvas.
    b=np.abs(((X*2.7+wx*5+np.floor(Y*3.3+wy*2)*.37)%1)-.5);r=(b<.035)&(((Y*3.3+wy*2)%1)<.42)&(fle>.56);g[r]*=.86
    # Calvas de tierra en la hierba.
    d=camino(X,Y)+(fle-.5)*1.15+(wx-.5)*.9
    calva=(fbm(X*.7,Y*.7,semilla+23,4)-.66)*7;d=np.maximum(d,calva)
    t=np.full_like(g,(142,122,92));t*=(.84+.32*fbm(X*.8+wx,Y*.8+wy,semilla+31,4))[...,None];t*=(.95+.1*pin)[...,None]
    cl=paso(.56,.60,fbm(X*.6,Y*.6,semilla+37,3)+(fle-.5)*.2);t=mez3(t,(166,146,112),cl*.45)
    # Adoquines: los trazos, poco más claros que la tierra.
    pts=[]
    for j in range(-1,int(L.h/.62)+2):
        for i in range(-1,int(L.w/.72)+2):
            pts.append(((i+(j%2)*.5+L.r.uniform(-.27,.27))*.72,(j+L.r.uniform(-.27,.27))*.62))
    pts=np.array(pts);from scipy.spatial import cKDTree
    q=np.stack([(X+(fle-.5)*.10).ravel(),(Y+(wx-.5)*.14).ravel()],1);D,I=cKDTree(pts).query(q,k=2,workers=4)
    bor=((D[:,1]-D[:,0])).reshape(X.shape);I=I[:,0].reshape(X.shape)
    hay=fbm(pts[:,0]*.34,pts[:,1]*.34,semilla+51,3)+(L.r.random(len(pts))-.5)*.14>1-adoquin
    pie=hay[I]&(d>.42);k=(.93+.2*L.r.random(len(pts)))[I]
    dentro=paso(.055,.12,bor);lin=np.exp(-((bor-.075)/.022)**2)
    pc=np.stack([150*k,140*k,124*k],-1)*(.86+.24*fbm(X*2,Y*2,semilla+61,3))[...,None]
    t=np.where(pie[...,None],mez3(t,pc,dentro*.50)*(1-.62*lin*paso(.30,.62,fbm(X*1.6,Y*1.6,semilla+91,2)))[...,None],t)
    z=np.where(pie,dentro*.06,0)
    m=paso(-.03,.03,d);g=mez3(g,t,m)
    # El canto de la hierba: oscuro por dentro, y una línea fina rota.
    g*=(1-.26*np.exp(-((d+.10)/.13)**2)-.30*np.exp(-(d/.028)**2)*(fle>.44))[...,None]
    g*=(1-.12*np.exp(-((d-.16)/.2)**2))[...,None]
    z=z+(1-m)*.07
    if agua is not None:
        h=agua(X,Y)+(fle-.5)*.35+(wx-.5)*.5
        arena=paso(-.85,-.7,h);g=mez3(g,t*np.array([1.06,1.02,.94]),arena)
        prof=paso(0,3.6,h);w=mez((66,142,150),(18,66,98),prof);w=mez3(w,(12,46,80),paso(3,7,h)*.6)
        ond=fbm(X*.5+wx*2.2,Y*1.5+wy*2.2,semilla+71,4);w*=(.86+.28*ond)[...,None]
        # Espuma: crestas largas que se deshilachan.
        cr=np.abs(((h*.42+wx*1.7+fbm(X*.25,Y*.25,9,2)*2.2)%1)-.5);rota=fbm(X*1.1,Y*.8,semilla+77,3)
        esp=(cr<.030*paso(.50,.72,rota)*2)|((np.abs(h-.09)<.05+.05*(fle-.5))&(rota>.36));brum=np.exp(-(cr/.09)**2)*paso(.52,.7,rota)*.35
        w=mez3(w,(150,206,206),brum);w[esp]=w[esp]*.18+np.array((226,242,238))*.82
        a=paso(-.02,.03,h);g=mez3(g,w,a);g*=(1-.45*np.exp(-((h+.03)/.05)**2))[...,None];z=z*(1-a)-a*.0
    L.c[...,:3]=np.clip(g,0,255);L.c[...,3]=255;v=np.clip(z*40,0,255).astype(np.uint8);L.z[...,0]=L.z[...,1]=L.z[...,2]=v;L.z[...,3]=255
def mez3(a,b,t): t=np.asarray(t)[...,None];return a*(1-t)+np.asarray(b,np.float32)*t

# ---------------------------------------------------------------- Verde
COPAS=[((92,176,84),(40,122,68),(18,76,64),(10,48,54)),((74,158,98),(30,106,82),(14,68,72),(10,44,58)),((74,146,132),(32,94,106),(18,60,84),(12,40,64)),((128,176,78),(72,126,58),(32,84,56),(18,54,50)),((106,166,66),(56,118,54),(24,80,56),(12,52,48))]
OCRES=[((236,178,76),(204,124,48),(140,74,46),(82,44,46)),((226,132,70),(184,82,50),(122,50,48),(72,34,46)),((214,196,84),(160,144,58),(98,98,54),(54,62,50))]
ABETOS=[((84,154,104),(36,104,82),(18,68,70),(10,44,56)),((96,158,86),(46,108,66),(22,74,58),(12,48,48)),((78,140,132),(34,92,100),(18,60,78),(10,40,60)),((112,150,94),(58,104,74),(30,72,64),(16,48,54))]
def _tinta(c,q,k=1.): c[:]=c*(1-q[...,None]*k)+np.array(TINTA)*q[...,None]*k
def _revela(c,m,S,h):
    n=len(m);bi=nd.distance_transform_edt(m)/S;_tinta(c,paso(.075,.045,bi))
    o=np.zeros((n,n,4),np.uint8);al=np.clip(bi*S,0,1);o[...,3]=al*255;o[...,:3]=np.clip(c,0,255)*al[...,None];return o,h*m
def _nieva(c,l,hoj,nieve,s,x,y):
    if nieve:
        q=l+(hoj-.5)*.5+(fbm(x*2,y*2,s+31,2)-.5)*.3-(1.08-nieve*.52);c[:]=c*(1-.25*np.exp(-(q/.03)**2))[...,None]
        k=mez((196,212,232),(246,250,253),paso(.10,.13,q+(hoj-.5)*.2));m=paso(0,.02,q)[...,None];c[:]=c*(1-m)+k*m
def copa(L,r,tonos,s,nieve=0,racimo=.40):
    """Una copa de racimos: cada uno es un bulto con su luz al noreste, su sombra y su borde de hojas."""
    S=L.S;n=int(r*2.6*S);yy,xx=np.mgrid[0:n,0:n].astype(np.float32);x=(xx-n/2)/S/r;y=(yy-n/2)/S/r;R=np.random.default_rng(s)
    B=[(0,0,.60,.05)];f=max(1,r/1.6)**.45;ra=racimo/f
    for aro,q0,h0 in ((0,.66,0.),(1,.40,.26)):
        m=int(round(2*pi*q0/(ra*1.02)))
        for i in range(m): t=(i+R.uniform(-.22,.22))/m*2*pi+aro;q=q0+R.uniform(-.06,.06);B.append((cos(t)*q,sin(t)*q,ra*R.uniform(.86,1.2),h0+R.uniform(-.07,.07)))
    t0=R.uniform(0,6)
    for i in range(int(3.4*f)): t=t0+i*2.4;q=.10+.07*i;B.append((cos(t)*q+.04,sin(t)*q-.04,ra*R.uniform(.80,1.08),.50+R.uniform(0,.14)))
    Z=np.full((n,n),-1.);l=np.zeros((n,n));cual=np.zeros((n,n),int);bor=np.zeros((n,n))
    for i,(a,b,q,h) in enumerate(B):
        u=(x-a)/q;v=(y-b)/q;d=np.hypot(u,v);g=np.arctan2(v,u);k=max(9,round(15*q*r/.6))
        w=1+.085*np.abs(np.sin(g*k*.5+i+2.2*ruido(g*2+9,g*0+i,s)))+.07*np.sin(g*3+i*2)-.03;e=d/w;z=np.where(e<1,h+q*.75*np.sqrt(np.clip(1-e*e,0,1)),-1)
        m=z>Z;Z=np.where(m,z,Z);l=np.where(m,(u*.62-v*.72)*.50+.52-e*e*.12,l);bor=np.where(m,e,bor);cual=np.where(m,i,cual)
    M=Z>-1;hoj=fbm(x*7*r,y*7*r,s+6,3);tr=fbm(x*3.2*r+hoj*.6,y*3.2*r,s+9,3)
    l=l*.62+((x*.62-y*.72)*.42+.5)*.40+(tr-.5)*.34+(hoj-.5)*.26
    A,C,D,E=[np.array(t,float) for t in tonos];c=mez(E,D,paso(.27,.30,l));c=mez3(c,C,paso(.44,.47,l));c=mez3(c,A,paso(.66,.69,l))
    for e,k in ((.285,.24),(.455,.24),(.675,.16)): c*=(1-k*np.exp(-((l-e)/.009)**2))[...,None]
    c*=(.94+.12*hoj)[...,None]
    # La junta entre racimos: el de abajo queda oscuro junto al de encima.
    alt=nd.maximum_filter(np.where(M,Z,0),size=max(3,int(.10*S)));c*=(1-.40*paso(.04,.20,alt-Z))[...,None]
    j=(nd.maximum_filter(cual,3)!=nd.minimum_filter(cual,3))&(alt-Z>.05);_tinta(c,nd.gaussian_filter(j.astype(float),.7)*(.25+.75*paso(.62,.40,l))*paso(.35,.5,fbm(x*3*r,y*3*r,s+12,2)),.85)
    c*=(1-.30*paso(.72,1.0,np.hypot(x,y))*paso(.3,-.5,x*.62-y*.72))[...,None];_nieva(c,l,hoj,nieve,s,x,y)
    return _revela(c,M,S,np.clip(Z,0,2)*r*.8)
def abeto(L,r,tonos,s,nieve=0):
    """Un abeto visto desde la punta: pisos de ramas en estrella."""
    S=L.S;n=int(r*2.6*S);yy,xx=np.mgrid[0:n,0:n].astype(np.float32);x=(xx-n/2)/S/r;y=(yy-n/2)/S/r;d=np.hypot(x,y);g=np.arctan2(y,x);R=np.random.default_rng(s)
    P=7;piso=np.full((n,n),-1);dentro=np.zeros((n,n));rama=np.zeros((n,n))
    for k in range(P):
        m=int(27-k*2.6);t=(g+R.uniform(0,6))/(2*pi)*m;i=np.floor(t);u=np.abs(t-i-.5)*2;az=_val(i%m,np.zeros_like(i)+k,s)
        q=(1-k/P*.96)*(.90+.14*az)*(1-.26*u**1.1)+(ruido(x*16*r,y*16*r,s+k)-.5)*.11;w=d<q;piso=np.where(w,k,piso);dentro=np.where(w,d/q,dentro);rama=np.where(w,u,rama)
    M=piso>=0;hoj=fbm(x*8*r,y*8*r,s+6,3);l=(x*.62-y*.72)*.50+.50+(.32-rama*.55)*.42+(dentro-.62)*.35+(hoj-.5)*.42
    A,C,D,E=[np.array(t,float) for t in tonos];c=mez(E,D,paso(.25,.29,l));c=mez3(c,C,paso(.45,.49,l));c=mez3(c,A,paso(.70,.74,l))
    for e,k in ((.27,.22),(.47,.22),(.72,.14)): c*=(1-k*np.exp(-((l-e)/.010)**2))[...,None]
    al=nd.maximum_filter(piso,size=max(3,int(.09*S)));c*=(1-.36*((al>piso)&M))[...,None];j=nd.maximum_filter(piso,3)!=nd.minimum_filter(piso,3);_tinta(c,nd.gaussian_filter(j.astype(float),.6),.8)
    _nieva(c,l+(dentro-.5)*.25,hoj,nieve,s,x,y);return _revela(c,M,S,np.where(M,(piso+1)/P,0)*r*1.1)
def arbol(L,x,y,r,t=0,s=1,h=1.4):
    o,z=copa(L,r,COPAS[t%5],s);L.imagen(o,z+h,x-r*1.3,y-r*1.3,r*2.6,r*2.6)
def matojo(L,x,y,r,s=1,t=None):
    k=[((96,142,72),(56,104,60),(32,72,54),(20,48,46)),((118,152,70),(74,112,56),(40,76,50),(24,50,44))][s%2] if t is None else COPAS[t]
    o,z=copa(L,r,k,s);L.imagen(o,z*.8+.15,x-r*1.3,y-r*1.3,r*2.6,r*2.6)
def planta(L,x,y,r,s=1,k=(58,124,84)):
    rr=np.random.default_rng(s)
    with L.en(x,y,rr.uniform(0,6)):
        for v in range(2):
            n=7-v*2
            for i in range(n):
                with L.en(0,0,i/n*2*pi+v*.4+rr.uniform(-.15,.15)):
                    q=r*(1-.38*v)*rr.uniform(.85,1.1);p=skia.Path();p.moveTo(0,0);p.quadTo(q*.45,-q*.30,q,0);p.quadTo(q*.45,q*.30,0,0)
                    L.pieza(p,tono(k,rr.uniform(.8,1.1)+v*.18),.12+v*.1,.03,.07);L.tinta(linea((q*.12,0),(q*.8,0)),.02,150)

VERDES=[(88,158,78),(72,142,88),(112,166,70)]

def fronda(L,x,y,r=.7,s=1,k=None):
    """Un helecho grande: hojas largas y dentadas que salen del mismo sitio, en dos pisos."""
    rr=np.random.default_rng(s);k=k or VERDES[s%3]
    L.mancha(circ(x+.06,y+.1,r*.8),(20,26,20),110,.12)
    with L.en(x,y,rr.uniform(0,6)):
        for v,(n,e,f) in enumerate(((8,1.,.82),(6,.72,1.08),(4,.42,1.34))):
            for i in range(n):
                with L.en(0,0,i/n*2*pi+v*.45+rr.uniform(-.17,.17)):
                    q=r*e*rr.uniform(.85,1.14);m=7;a=[];b=[];c=rr.uniform(-.16,.16)*q
                    for j in range(m):
                        t=j/m;w=q*.2*sin(pi*min(1,t*1.12+.12))**.8;u=q*t;d=c*t*t
                        a+=[(u,d-w*.45),(u+q*.10,d-w)];b+=[(u,d+w*.45),(u+q*.10,d+w)]
                    L.pieza(poli(a+[(q*1.04,c)]+b[::-1]),tono(k,f*rr.uniform(.88,1.12)),1.05+.12*v,.022,.05,.45,.5);L.tinta(linea((q*.1,0),(q*.55,c*.3),(q*.9,c*.85)),.017,150)

# ---------------------------------------------------------------- Roca
def piedra(L,x,y,a,b=None,s=1,k=ROCA,h=None):
    rr=np.random.default_rng(s);b=b or a*rr.uniform(.7,.95);p=canto(rr,x,y,a,b);kk=tono(k,rr.uniform(.88,1.14));hh=h or a*.7
    def dentro():
        q=canto(rr,x+a*.16,y-b*.2,a*.55,b*.5);L.mancha(q,tuple(min(255,v*1.17+10) for v in kk),170,a*.13)
        if a>.35:
            g=rr.uniform(0,6);l=[(x+cos(g)*a*.95,y+sin(g)*b*.95)]
            for i in range(3): l.append((l[-1][0]-cos(g)*a*.24+rr.uniform(-.1,.1)*a,l[-1][1]-sin(g)*b*.24+rr.uniform(-.1,.1)*b))
            L.tinta(linea(*l),.03,170)
    L.pieza(p,kk,hh,.055,min(.22,a*.35),dentro=dentro)
def risco(L,pts,ancho=1.5,s=1,h=1.5,k=ROCA):
    """Un cortado: repisa lisa arriba, grietas en el canto y cascotes al pie. `pts` va por el borde; el pie queda a la derecha del sentido."""
    rr=np.random.default_rng(s);m=skia.PathMeasure(suave(pts,False),False);T=m.getLength();n=max(4,int(T/.55))
    P=[];N=[]
    for i in range(n+1):
        o,t=m.getPosTan(T*i/n);P.append((o.x(),o.y()));N.append((-t.y(),t.x()))
    # Cascotes al pie, de fuera a dentro.
    for v,(q0,a0) in enumerate([(1.0,.20),(.78,.32),(.52,.42)]):
        for i in range(int(T/(a0*1.5))):
            o,t=m.getPosTan(T*(i+rr.uniform(-.3,.3))/int(T/(a0*1.5)));q=ancho*q0+rr.uniform(-.22,.22);piedra(L,o.x()-t.y()*q,o.y()+t.x()*q,a0*rr.uniform(.6,1.25),s=int(rr.integers(1e6)),k=tono(k,.72+.1*v),h=.15+.14*v)
    # La cara, a trozos encajados.
    i=0
    while i<n:
        j=min(n,i+int(rr.integers(2,5)));f0,f1=rr.uniform(.34,.6)*ancho,rr.uniform(.34,.6)*ancho
        l=[(P[q][0]-N[q][0]*.35,P[q][1]-N[q][1]*.35) for q in range(i,j+1)]+[(P[q][0]+N[q][0]*(f0+(f1-f0)*(q-i)/max(1,j-i)+rr.uniform(-.1,.12)),P[q][1]+N[q][1]*(f0+(f1-f0)*(q-i)/max(1,j-i)+rr.uniform(-.1,.12))) for q in range(j,i-1,-1)]
        p=poli(l);kk=tono(k,rr.uniform(.80,1.0));L.pieza(p,kk,h*.75,.05,.2)
        for _ in range((j-i)*2):
            q=int(rr.integers(i,j+1));u=rr.uniform(.05,.42)*ancho;piedra(L,P[q][0]+N[q][0]*u+rr.uniform(-.2,.2),P[q][1]+N[q][1]*u+rr.uniform(-.2,.2),rr.uniform(.22,.52),rr.uniform(.16,.34),s=int(rr.integers(1e6)),k=tono(k,rr.uniform(.84,1.08)),h=h*.85)
        for _ in range(int(rr.integers(1,4))):
            q=int(rr.integers(i,j+1));u=rr.uniform(-.3,.0)*ancho*.3;c=[(P[q][0]+N[q][0]*(u+w*.16*ancho)+rr.uniform(-.08,.08),P[q][1]+N[q][1]*(u+w*.16*ancho)+rr.uniform(-.08,.08)) for w in range(4)];L.tinta(linea(*c),.035,190)
        i=j
    # La repisa: se funde con el suelo de arriba.
    b=poli(P+[(p[0]-q[0]*.62*ancho*rr.uniform(.75,1.15),p[1]-q[1]*.62*ancho*rr.uniform(.75,1.15)) for p,q in list(zip(P,N))[::-1]])
    L.alto(b,h,0);L.C.save();L.mancha(b,tuple(min(255,v*1.24+12) for v in k),215,.10)
    for i in range(0,n,3): L.tinta(linea((P[i][0]-N[i][0]*.1,P[i][1]-N[i][1]*.1),(P[i][0]-N[i][0]*rr.uniform(.3,.55)+rr.uniform(-.2,.2),P[i][1]-N[i][1]*rr.uniform(.3,.55))),.028,120)
    L.C.restore();L.tinta(suave(P,False),.05,210)

# ---------------------------------------------------------------- Madera
def tablas(L,x,y,w,h,k=MAD,ancho=.27,vert=False,s=1,alto=.05,vetas=True):
    rr=np.random.default_rng(s);[(q.save(),q.clipRect(skia.Rect.MakeXYWH(x,y,w,h),True)) for q in (L.C,L.Z)];L.alto(rect(x,y,w,h),alto);L.mancha(rect(x,y,w,h),k)
    la,lb=(h,w) if vert else (w,h);n=max(1,round(lb/ancho));an=lb/n
    for i in range(n):
        u=-rr.uniform(0,1.6)
        while u<la:
            t=rr.uniform(1.3,2.8);kk=tono(k,rr.uniform(.86,1.13));r=rect(x+i*an,y+u,an,t) if vert else rect(x+u,y+i*an,t,an);L.mancha(r,kk)
            if vetas:
                for _ in range(2):
                    q=rr.uniform(.15,.85)*an;a0=u+rr.uniform(0,t*.6);a1=a0+rr.uniform(.2,.8)*t*.5
                    L.tinta(linea((x+i*an+q,y+a0),(x+i*an+q+rr.uniform(-.02,.02),y+a1)) if vert else linea((x+a0,y+i*an+q),(x+a1,y+i*an+q+rr.uniform(-.02,.02))),.014,95,tiembla=0)
            e=u+t
            L.tinta(linea((x+i*an,y+e),(x+(i+1)*an,y+e)) if vert else linea((x+e,y+i*an),(x+e,y+(i+1)*an)),.02,170,tiembla=0);u=e
        if i: L.tinta(linea((x+i*an,y),(x+i*an,y+h)) if vert else linea((x,y+i*an),(x+w,y+i*an)),.024,175,tiembla=0)
    [q.restore() for q in (L.C,L.Z)]
def losas(L,x,y,w,h,k=PIEDRA,t=.62,s=1,irregular=True):
    rr=np.random.default_rng(s);[(q.save(),q.clipRect(skia.Rect.MakeXYWH(x,y,w,h),True)) for q in (L.C,L.Z)];L.mancha(rect(x,y,w,h),tono(k,.62));L.alto(rect(x,y,w,h),.04)
    if irregular:
        P=[((i+rr.uniform(-.34,.34))*t+x,(j+rr.uniform(-.34,.34))*t+y) for i in range(-2,int(w/t)+3) for j in range(-2,int(h/t)+3)];V=Voronoi(P)
        for q in V.point_region:
            g=V.regions[q]
            if -1 in g or not g: continue
            v=V.vertices[g];c=v.mean(0);v=c+(v-c)*.90;p=suave([tuple(a) for a in np.repeat(v,2,0)]);L.pieza(p,tono(k,rr.uniform(.86,1.16)),.07,.022,.06,.3,.3)
    else:
        for j in range(int(h/t)+1):
            u=-rr.uniform(0,t)
            while u<w: q=rr.uniform(.8,1.7)*t;L.pieza(rect(x+u+.015,y+j*t+.015,q-.03,t-.03,.05),tono(k,rr.uniform(.88,1.14)),.07,.022,.06,.3,.3);u+=q
    [q.restore() for q in (L.C,L.Z)]
def azulejo(L,x,y,w,h,s=1):
    rr=np.random.default_rng(s);[(q.save(),q.clipRect(skia.Rect.MakeXYWH(x,y,w,h),True)) for q in (L.C,L.Z)];L.mancha(rect(x,y,w,h),(214,204,182));L.alto(rect(x,y,w,h),.05);t=.42
    for i in range(-2,int((w+h)/t)+3):
        for j in range(-int(h/t)-3,int(w/t)+3):
            cx,cy=x+(i+j)*t*.7,y+(i-j)*t*.7
            if x-.5<cx<x+w+.5 and y-.5<cy<y+h+.5:
                k=(224,216,196) if (i+j)%2 else (178,138,96);k=tono(k,rr.uniform(.9,1.06));L.mancha(poli([(cx,cy-t*.7),(cx+t*.7,cy),(cx,cy+t*.7),(cx-t*.7,cy)]),k);L.tinta(poli([(cx,cy-t*.7),(cx+t*.7,cy),(cx,cy+t*.7),(cx-t*.7,cy)]),.016,130,tiembla=0)
    [q.restore() for q in (L.C,L.Z)]
POSTE=(206,160,112);TRONCO=(170,120,76)
def poste(L,x,y,l=.36,k=VIGA,h=1.75):
    L.pieza(rect(x-l/2,y-l/2,l,l,.03),tono(k,1.12),h,.05,.09)
    if l>.25: L.tinta(rect(x-l*.3,y-l*.3,l*.6,l*.6,.02),.018,120);L.tinta(linea((x-l*.24,y+l*.1),(x+l*.2,y-l*.02)),.016,120)
def muro(L,x0,y0,x1,y1,puertas=(),ventanas=(),yeso=True,g=.3,h=1.6,cada=1.75,k=VIGA):
    """Una pared vista por arriba: de troncos partidos, o de yeso con el ladrillo asomando, entre postes claros. `puertas` y `ventanas` van en casillas desde el principio."""
    T=hypot(x1-x0,y1-y0);r=L.r
    with L.en(x0,y0,atan2(y1-y0,x1-x0)):
        cortes=sorted([(p,p+.95) for p in puertas]);u=0;tr=[]
        for a,b in cortes+[(T,T)]:
            if a>u: tr.append((u,a))
            u=b
        for a,b in cortes: L.pieza(rect(a,-g/2,b-a,g),tono(MADC,.9),.10,.03,.05);[L.tinta(linea((a,y),(b,y)),.016,120) for y in (-.05,.06)]
        for a,b in tr:
            L.pieza(rect(a,-g/2-.03,b-a,g+.06),tono(k,.72),h-.1,.05,.05)
            if yeso:
                L.pieza(rect(a,-g/2+.035,b-a,g-.07),YESO,h,.024,.05,.25,.4)
                # Donde se ha caído el yeso, ladrillo.
                u=a+r.uniform(.1,.6)
                while u<b-.3:
                    w=r.uniform(.22,.62);w=min(w,b-u-.05);q=u
                    while q<u+w: e=min(.17,u+w-q);[L.pieza(rect(q+.01+(.05 if f else 0),-g/2+.045+f*(g-.09)/2,max(.04,e-.02),(g-.09)/2-.015),tono((176,104,76),r.uniform(.82,1.15)),h+.02,.014,.02,.3,.2) for f in (0,1)];q+=.18
                    u+=w+r.uniform(.5,1.5)
                for _ in range(int((b-a)/.8)): u=r.uniform(a+.1,max(a+.11,b-.1));L.tinta(linea((u,-g*.36),(u+r.uniform(-.06,.08),-.02),(u+r.uniform(-.05,.05),g*.34)),.016,150)
            else:
                for f in (0,1):
                    y=-g/2+f*g/2;u=a-(.2 if a<.01 else 0);fin=b+(.2 if b>T-.01 else 0)
                    while u<fin-.02:
                        w=min(fin-u,r.uniform(1.6,3.2));w=fin-u if fin-u-w<.5 else w;kk=tono(TRONCO,r.uniform(.84,1.1));L.pieza(rect(u,y+.004,w,g/2-.008,.05),kk,h,.034,.05,.4,.5)
                        for _ in range(int(w*2.2) if g>.2 else 0): c=u+r.uniform(.05,max(.06,w-.1));L.tinta(linea((c,y+r.uniform(.04,g/2-.04)),(min(u+w-.03,c+r.uniform(.12,.4)),y+r.uniform(.04,g/2-.04))),.013,120,tiembla=0)
                        u+=w
        for v in ventanas:
            L.pieza(rect(v,-g/2-.05,.85,g+.1),(150,196,206),h*.62,.04,.05);L.mancha(poli([(v+.1,-g/2),(v+.26,-g/2),(v+.16,g/2),(v,g/2)]),(236,250,250),150);L.tinta(linea((v+.425,-g/2),(v+.425,g/2)),.04,240,(96,66,48))
            for u in (v-.1,v+.85): L.pieza(rect(u,-g/2-.09,.1,g+.18,.02),tono(POSTE,.84),h+.06,.034,.03)
        for a,b in tr:
            n=max(1,round((b-a)/cada))
            for i in range(n+1):
                u=a+(b-a)*i/n;fin=i in (0,n)
                if (yeso or fin) and not any(v-.2<u<v+1.05 for v in ventanas): poste(L,u,0,g+(.14 if fin else .06),POSTE if yeso else tono(POSTE,.92),h+(.16 if fin else .1))

# ---------------------------------------------------------------- Muebles
def alfombra(L,x,y,w,h,k,s=1):
    L.pieza(rect(x,y,w,h),k,.08,.03,.05,.1,.1);b=min(w,h)
    for d,c,a in ((.09,tono(k,1.5),.03),(.16,tono(k,.6),.045),(.24,tono(k,1.4),.025)): L.tinta(rect(x+d*b,y+d*b,w-2*d*b,h-2*d*b),a,210,c,.004)
    L.mancha(poli([(x+w/2,y+h*.3),(x+w*.62,y+h/2),(x+w/2,y+h*.7),(x+w*.38,y+h/2)]),tono(k,1.35),200)
def mesa(L,x,y,w,h,k=MADC,g=0,cosas=True,s=1):
    rr=np.random.default_rng(s)
    with L.en(x,y,g):
        p=rect(-w/2,-h/2,w,h,.03);L.pieza(p,k,.55,.045,.1);n=max(2,round(h/.2))
        for i in range(1,n): L.tinta(linea((-w/2,-h/2+i*h/n),(w/2,-h/2+i*h/n)),.016,120)
        if cosas:
            b=L.base;L.base+=.5
            for i in range(max(2,int(w*h*3.2))):
                u,v=rr.uniform(-w/2+.14,w/2-.14),rr.uniform(-h/2+.12,h/2-.12);q=rr.integers(5)
                if q==0: L.pieza(circ(u,v,.12),(226,220,208),.10,.025,.04);L.pieza(circ(u,v,.065),TELAS[rr.integers(7)],.14,.016,.03)
                elif q==1: L.pieza(circ(u,v,.065),(150,108,70),.22,.024,.03);L.mancha(circ(u,v,.035),(60,36,30))
                elif q==2:
                    with L.en(u,v,rr.uniform(0,3)): L.pieza(rect(-.12,-.09,.24,.18),(228,218,190),.07,.02,.03);L.tinta(linea((-.07,-.03),(.07,-.03)),.014,150);L.tinta(linea((-.07,.03),(.05,.03)),.014,150)
                elif q==3:
                    with L.en(u,v,rr.uniform(0,3)): L.pieza(rect(-.14,-.06,.28,.12,.06),(204,150,84),.14,.024,.04)
                else: L.pieza(circ(u,v,.05),(240,220,140),.2,.02,.02);L.luz(u,v,1.5,.5)
            L.base=b
def silla(L,x,y,g=0,k=MADO):
    with L.en(x,y,g): L.pieza(rect(-.19,-.19,.38,.38,.05),k,.32,.036,.07);L.pieza(rect(-.23,.13,.46,.12,.04),tono(k,1.18),.62,.034,.05)
def taburete(L,x,y,k=MAD): L.pieza(circ(x,y,.17),k,.35,.036,.07);L.tinta(circ(x,y,.10),.016,110)
def cama(L,x,y,g=0,k=0,w=.95,l=1.9,s=1):
    rr=np.random.default_rng(s)
    with L.en(x,y,g):
        L.pieza(rect(-w/2-.05,-l/2-.05,w+.1,l+.1,.03),MADO,.35,.045,.07);L.pieza(rect(-w/2+.02,-l/2+.03,w-.04,l-.06,.06),(226,222,214),.45,.028,.07)
        L.pieza(rect(-w*.34,-l/2+.09,w*.68,.34,.09),(242,238,230),.58,.028,.08)
        c=TELAS[k%7];p=suave([(-w/2,-l*.16),(0,-l*.20+rr.uniform(-.05,.05)),(w/2,-l*.13),(w/2+.02,l*.2),(w/2,l/2),(0,l/2+.02),(-w/2,l/2),(-w/2-.02,l*.1)]);L.pieza(p,c,.56,.034,.13)
        for i in range(3): u=rr.uniform(-.3,.3)*w;L.tinta(suave([(u,-l*.08+i*.1),(u+rr.uniform(-.1,.1),l*.12),(u+rr.uniform(-.12,.12),l*.38)],False),.02,110)
        L.pieza(suave([(-w/2,-l*.17),(0,-l*.22),(w/2,-l*.14),(w/2,-l*.07),(0,-l*.13),(-w/2,-l*.09)]),tono(c,1.3),.6,.022,.03)
def barril(L,x,y,r=.3,dentro=None):
    L.pieza(circ(x,y,r),MADO,.8,.05,.09);L.tinta(circ(x,y,r*.84),.03,190,(60,52,58));p=circ(x,y,r*.74);L.pieza(p,dentro or MAD,.74 if not dentro else .62,.026,.07)
    if not dentro:
        L.C.save();L.C.clipPath(p,True)
        for i in range(-2,3): L.tinta(linea((x-r,y+i*r*.3),(x+r,y+i*r*.3)),.018,140)
        L.C.restore()
def cajon(L,x,y,l=.6,g=0,lleno=None,s=1):
    rr=np.random.default_rng(s)
    with L.en(x,y,g):
        L.pieza(rect(-l/2,-l/2,l,l,.02),MAD if not lleno else MADO,.6,.045,.08)
        if lleno:
            L.mancha(rect(-l/2+.08,-l/2+.08,l-.16,l-.16),(46,30,28))
            for i in range(9): L.pieza(circ((i%3-1)*l*.25+rr.uniform(-.02,.02),(i//3-1)*l*.25+rr.uniform(-.02,.02),l*.135),tono(lleno,rr.uniform(.85,1.15)),.5,.02,.05)
        else:
            for i in range(1,3): L.tinta(linea((-l/2,-l/2+i*l/3),(l/2,-l/2+i*l/3)),.018,150)
            L.pieza(poli([(-l/2+.02,-l/2+.12),(-l/2+.12,-l/2+.02),(l/2-.02,l/2-.12),(l/2-.12,l/2-.02)]),MADC,.64,.022,.04)
def saco(L,x,y,r=.27,k=(186,160,118),s=1):
    rr=np.random.default_rng(s);L.pieza(canto(rr,x,y,r,r*.85,9,.08,.9),k,.45,.042,.12);L.pieza(circ(x+r*.1,y-r*.1,r*.24),tono(k,.8),.52,.026,.04)
def estante(L,x,y,w,g=0,s=1,d=.36):
    rr=np.random.default_rng(s)
    with L.en(x,y,g):
        L.pieza(rect(-w/2,-d/2,w,d),MADO,1.0,.042,.07);u=-w/2+.07;b=L.base;L.base+=1.0
        while u<w/2-.12:
            q=rr.integers(3)
            if q==0:
                for _ in range(int(rr.integers(2,5))):
                    if u<w/2-.1: L.pieza(rect(u,-d*.34,.065,d*.62),TELAS[rr.integers(7)],.1,.016,.02,.3,.2);u+=.07
            elif q==1: L.pieza(circ(u+.09,0,.085),[(130,160,170),(170,110,80),(120,140,90)][rr.integers(3)],.15,.024,.04);u+=.21
            else: L.pieza(rect(u,-.1,.2,.2,.03),MADC,.12,.022,.04);u+=.25
        L.base=b
def hogar(L,x,y,g=0,w=1.4):
    with L.en(x,y,g):
        for i in range(int(w/.32)): L.pieza(rect(-w/2+i*w/int(w/.32),-.36,w/int(w/.32),.3,.05),tono(PIEDRA,L.r.uniform(.85,1.12)),1.7,.03,.06)
        L.pieza(rect(-w/2,-.12,.26,.46,.04),PIEDRA,1.0,.035,.07);L.pieza(rect(w/2-.26,-.12,.26,.46,.04),PIEDRA,1.0,.035,.07);L.mancha(rect(-w/2+.26,-.1,w-.52,.42),(48,34,34));fuego(L,0,.12,.2);L.luz(0,.5,3.4,.95,(255,150,70))
def fuego(L,x,y,r):
    for q,c in ((1,(214,84,34)),(.72,(248,150,48)),(.42,(255,226,130))):
        n=9;l=[]
        for i in range(n*2): t=i/n*pi+q;d=r*q*(1.15 if i%2 else .62)*L.r.uniform(.85,1.15);l.append((x+cos(t)*d,y+sin(t)*d))
        L.mancha(suave(l),c,245)
def corro(L,x,y,r=.8):
    L.mancha(circ(x,y,r*.9),(52,44,46),255,.05);L.alto(circ(x,y,r*.9),.02)
    for i in range(7):
        with L.en(x,y,i/7*2*pi+.2): L.pieza(rect(r*.05,-.065,r*.62,.13,.04),(74,48,40),.18+.03*(i%2),.03,.04)
    fuego(L,x,y,r*.46);n=int(r*17)
    for i in range(n): t=i/n*2*pi;piedra(L,x+cos(t)*r,y+sin(t)*r,.21*L.r.uniform(.85,1.1),.17,s=i+5,k=(118,114,120),h=.25)
    L.luz(x,y,5,.95,(255,150,70))
def pozo(L,x,y,r=.85):
    L.mancha(circ(x,y,r*.7),(20,34,48));L.alto(circ(x,y,r*.7),0);L.mancha(circ(x-.05,y+.1,r*.5),(38,78,104),190,.08)
    for i in range(14): t=i/14*2*pi;piedra(L,x+cos(t)*r*.88,y+sin(t)*r*.88,.24,.2,s=i+50,k=(142,136,142),h=.7)
    L.pieza(rect(x-r*1.15,y-.1,r*2.3,.2,.03),MADO,1.2,.045,.06);L.pieza(rect(x-.18,y-.16,.36,.32,.05),MADC,1.3,.035,.06);L.pieza(circ(x+.35,y+.22,.16),MAD,.9,.03,.05)
def lenera(L,x,y,g=0,n=5,l=1.1):
    with L.en(x,y,g):
        for i in range(n):
            L.pieza(rect(-l/2+L.r.uniform(-.06,.06),-n*.1+i*.2,l,.2,.09),tono(MAD,L.r.uniform(.8,1.12)),.3+.12*(i%2),.034,.06);L.mancha(circ(l/2-.02,-n*.1+i*.2+.1,.07),(214,176,126))
def carro(L,x,y,g=0,s=1):
    with L.en(x,y,g):
        for v in (-1,1):
            L.pieza(rect(.55,v*.34-.04,1.1,.08,.03),MADO,.4,.03,.03);L.pieza(rect(-.42,v*.56-.07,.84,.14,.05),MADO,.6,.036,.05)
        L.pieza(rect(-.8,-.46,1.45,.92,.03),MADO,.6,.045,.08);tablas(L,-.7,-.36,1.25,.72,MADC,.18,s=s,alto=.45)
        saco(L,-.38,-.1,.24,s=s);saco(L,.02,.12,.22,s=s+1);L.pieza(circ(.3,-.12,.14),(196,108,52),.8,.03,.05)
def cerca(L,pts,h=.75,k=VIGA,cierra=False):
    q=pts+[pts[0]] if cierra else pts
    for (a,b),(c,d) in zip(q,q[1:]):
        T=hypot(c-a,d-b)
        with L.en(a,b,atan2(d-b,c-a)): L.pieza(rect(0,-.07,T,.14),k,h,.036,.05)
    for (a,b),(c,d) in zip(q,q[1:]):
        T=hypot(c-a,d-b);n=max(1,round(T/2.3))
        for i in range(n+1): L.pieza(circ(a+(c-a)*i/n,b+(d-b)*i/n,.17),tono(k,1.15),h+.15,.04,.06)
def empalizada(L,pts,r=.29,h=1.9,abre=()):
    """Troncos de pie, vistos por la punta. `abre`: huecos de puerta, en casillas a lo largo."""
    m=skia.PathMeasure(suave(pts,False),False);T=m.getLength();n=int(T/(r*1.86))
    for i in range(n+1):
        u=T*i/n
        if any(a<u<b for a,b in abre): continue
        o,t=m.getPosTan(u);x,y=o.x()+L.r.uniform(-.035,.035),o.y()+L.r.uniform(-.035,.035);q=r*L.r.uniform(.93,1.08)
        if i%9==4:
            with L.en(x,y,atan2(t.x(),-t.y())+(0 if True else pi)):
                for v in (-.3,0,.3):
                    with L.en(0,0,v): p=poli([(.2,-.05),(.95,0),(.2,.05)]);L.pieza(p,MADO,.5,.03,.03)
        L.pieza(circ(x,y,q),(104,70,54),h,.05,.06);L.pieza(circ(x,y,q*.80),tono((222,182,140),L.r.uniform(.9,1.06)),h+.05,.03,.08,.5,.35);g=L.r.uniform(0,3)
        for w in range(5): t2=g+w*1.256;L.tinta(linea((x+cos(t2)*q*.14,y+sin(t2)*q*.14),(x+cos(t2)*q*.62,y+sin(t2)*q*.62)),.02,150,(120,78,56))
        L.tinta(circ(x,y,q*.4),.014,110,(140,96,66))
def tienda(L,x,y,g=0,k=(178,172,168),l=2.4,w=1.5):
    with L.en(x,y,g):
        L.pieza(poli([(-l/2-.1,-w/2-.12),(l/2+.12,-w/2-.05),(l/2+.05,w/2+.1),(-l/2-.12,w/2+.1)]),(124,104,78),.06,.03,.06)
        for v in (-1,1):
            p=suave([(-l/2,0),(-l/2,v*w/2),(-l*.2,v*w*.47),(l*.2,v*w*.485),(l/2,v*w/2),(l/2,0)][::1]);q=poli([(-l/2,0),(-l/2,v*w/2),(-l*.18,v*w*.465),(l*.2,v*w*.48),(l/2,v*w/2),(l/2,0)])
            L.pieza(q,tono(k,1.08 if v<0 else .72),.75,.04,.16)
            for i in range(4): u=-l*.4+i*l*.25;L.tinta(linea((u,v*.06),(u+L.r.uniform(-.1,.1),v*w*.4)),.02,90)
        L.pieza(rect(-l/2-.12,-.045,l+.24,.09,.03),tono(k,.9),1.25,.03,.03)
        for u in (-l/2-.12,l/2+.12): L.pieza(circ(u,0,.07),MADO,1.3,.025,.03)
def tejado(L,x,y,w,h,k=(150,76,54),s=1):
    rr=np.random.default_rng(s)
    for v in (0,1):
        n=max(3,round(h/2/.24))
        for j in range(n):
            yy=y+h/2+(-1 if v==0 else 1)*((n-j-1)*h/2/n)-(h/2/n if v==0 else 0);u=-rr.uniform(0,.3)
            while u<w:
                q=rr.uniform(.2,.32);a,b=max(0,u),min(w,u+q)
                if b>a: L.pieza(rect(x+a,yy,b-a,h/2/n,.02),tono(k,(1.05 if v==0 else .72)*rr.uniform(.85,1.15)),1.7+.9*j/n,.02,.04,.3,.35)
                u+=q
    L.pieza(rect(x-.06,y+h/2-.09,w+.12,.18,.04),tono(k,.8),2.8,.04,.06);L.tinta(rect(x,y,w,h),.06)
def cultivo(L,x,y,w,h,que='trigo',s=1):
    rr=np.random.default_rng(s)
    n=max(1,round(w/.95))
    for i in range(n):
        cx=x+(i+.5)*w/n;L.pieza(rect(cx-.36,y,.72,h,.12),(104,76,54),.10,.02,.10,.2,.4)
        if que=='trigo':
            L.pieza(suave([(cx+(.40 if q%2 else .32),y+h*q/16) for q in range(17)]+[(cx-(.40 if q%2 else .32),y+h*q/16) for q in range(16,-1,-1)]),(206,164,82),.45,.045,.12)
            for v in range(int(h*34)): u=y+v/34*.97;d=rr.uniform(-.3,.3);L.tinta(linea((cx+d,u),(cx+d+rr.uniform(-.2,.2),u+rr.uniform(.05,.2))),.04,235,tono((226,188,104),rr.choice([.62,.8,1.0,1.12])),0)
        else:
            for v in range(int(h/.5)): planta(L,cx+rr.uniform(-.05,.05),y+.25+v*.5,.30,int(rr.integers(1e6)),(70,132,62)); L.pieza(circ(cx+.08,y+.25+v*.5,.07),(196,60,48),.5,.02,.03) if que=='tomate' and v%2 else None
def bestia(L,x,y,g,k=(226,196,176),l=.95,s=1):
    with L.en(x,y,g):
        p=suave([(-l/2,0),(-l*.44,-l*.2),(-l*.1,-l*.25),(l*.2,-l*.2),(l*.34,-l*.11),(l*.52,-l*.07),(l*.56,0),(l*.52,l*.07),(l*.34,l*.11),(l*.2,l*.2),(-l*.1,l*.25),(-l*.44,l*.2)]);L.pieza(p,k,.55,.04,.12)
        for v in (-1,1): L.pieza(suave([(l*.3,v*l*.09),(l*.24,v*l*.24),(l*.38,v*l*.15)]),tono(k,.85),.6,.025,.03)
def embarcadero(L,x,y,w,h,s=1):
    for i in range(int(h/2.2)+1):
        for v in (0,w): L.pieza(circ(x+v,y+min(h,i*2.2),.17),VIGA,.8,.045,.06)
    tablas(L,x,y,w,h,(150,112,78),.30,s=s,alto=.45);L.tinta(rect(x,y,w,h),.045)
def barca(L,x,y,g=0,l=2.7,w=.95,s=1):
    with L.en(x,y,g):
        p=skia.Path();p.moveTo(-l/2,0);p.quadTo(-l*.22,-w*.66,l*.1,-w/2);p.quadTo(l*.36,-w*.36,l/2,0);p.quadTo(l*.36,w*.36,l*.1,w/2);p.quadTo(-l*.22,w*.66,-l/2,0)
        L.pieza(p,(132,88,58),.45,.055,.12);q=skia.Path(p);q.transform(skia.Matrix().setScale(.84,.76));L.pieza(q,(92,62,46),.18,.035,.14);L.C.save();L.C.clipPath(q,True)
        for i in range(-2,3): L.tinta(linea((-l/2,i*.13),(l/2,i*.13)),.018,130)
        L.C.restore()
        for u in (-.24,.04,.28): L.pieza(rect(l*u-.09,-w*.40,.18,w*.80,.03),(168,122,82),.4,.032,.04)
def minion(L,x,y,k,pelo=(74,48,40),g=0,arma=None,yo=False,r=.34):
    """Una persona desde arriba: hombros, cabeza y nada más."""
    if yo: L.C.drawPath(circ(x,y,r*1.65),skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=.07,Color=col((255,214,96))))
    with L.en(x,y,g):
        L.pieza(suave([(-r*.5,-r),(r*.35,-r*.95),(r*.45,0),(r*.35,r*.95),(-r*.5,r),(-r*.75,0)]),k,.8,.042,.10)
        if arma: L.pieza(rect(-.1,r*.75,1.1,.07,.03),MADC,.9,.025,.02);L.pieza(poli([(.95,r*.75-.06),(1.25,r*.75+.035),(.95,r*.75+.13)]),(190,196,206),.95,.025,.02)
        L.pieza(circ(.02,0,r*.58),pelo,1.2,.038,.09)
def pena(L,x,y,a,b,s=1,k=(128,122,142),h=.9,nieve=0):
    """Una peña con sus caras: la de arriba clara, las que caen a oscuras, y grietas."""
    rr=np.random.default_rng(s);p=canto(rr,x,y,a,b,int(rr.integers(8,11)),.13,.35);kk=tono(k,rr.uniform(.9,1.08));m=min(a,b)
    def dentro():
        t=rr.uniform(-.1,.1);cima=[(x+a*(.18+cos(g)*.56*rr.uniform(.85,1.12)),y+b*(-.20+sin(g)*.52*rr.uniform(.85,1.12))) for g in [i/7*2*pi+t for i in range(7)]]
        L.mancha(poli([(x-a*1.2,y-b*.1),(x-a*.2,y+b*.2),(x+a*.55,y+b*1.2),(x-a*1.2,y+b*1.2)]),tono(kk,.70),215);L.mancha(poli([(x-a*.1,y+b*.1),(x+a*1.2,y-b*.1),(x+a*1.2,y+b*1.2),(x+a*.3,y+b*1.2)]),tono(kk,.86),200)
        L.alto(poli(cima),h*1.25,m*.1);L.mancha(poli(cima),tuple(min(255,v*1.18+8) for v in kk));L.tinta(poli(cima),.03,120)
        for i in range(5):
            g=rr.uniform(0,6.28);q=cima[int(rr.integers(7))];w=[q]
            for _ in range(4): w.append((w[-1][0]+(q[0]-x-a*.18)*.28+rr.uniform(-.07,.07)*a,w[-1][1]+(q[1]-y+b*.2)*.28+rr.uniform(-.07,.07)*b))
            L.tinta(linea(*w),.04,200)
        for i in range(3): u,v=x+a*rr.uniform(-.2,.5),y+b*rr.uniform(-.5,.2);L.tinta(linea((u,v),(u+rr.uniform(-.2,.2)*a,v+rr.uniform(-.2,.2)*b)),.03,130)
        if nieve: q=[(x+a*(.16+cos(g)*.70*rr.uniform(.8,1.15)),y+b*(-.22+sin(g)*.62*rr.uniform(.8,1.15))) for g in [i/9*2*pi for i in range(9)]];L.mancha(suave([(u-.06*m,v+.08*m) for u,v in q]),(158,178,206));L.mancha(suave(q),(244,248,252))
    L.pieza(p,kk,h,.06,m*.16,dentro=dentro)
def flores(L,x,y,k,s=1,n=9,r=.8):
    rr=np.random.default_rng(s)
    for i in range(16): g=rr.uniform(0,6.28);q=rr.uniform(.1,1)*r;u,v=x+cos(g)*q,y+sin(g)*q;L.tinta(linea((u,v),(u+rr.uniform(-.12,.12),v-rr.uniform(.12,.3))),.05,235,tono((86,136,66),rr.uniform(.7,1.15)))
    for i in range(n):
        g=rr.uniform(0,6.28);q=rr.uniform(.1,1)*r;u,v=x+cos(g)*q,y+sin(g)*q;w=rr.uniform(.07,.11)
        for j in range(5): L.pieza(circ(u+cos(j*1.256)*w,v+sin(j*1.256)*w,w*.72),tono(k,rr.uniform(.9,1.1)),.25,.018,.02,.2,.2)
        L.mancha(circ(u,v,w*.5),(250,214,110))
def hierbajo(L,x,y,s=1,k=(98,150,66),r=.6,n=20):
    rr=np.random.default_rng(s)
    for i in range(n):
        g=rr.uniform(0,6.28);l=r*rr.uniform(.5,1);p=skia.Path();w=.05;p.moveTo(x-sin(g)*w,y+cos(g)*w);p.quadTo(x+cos(g)*l*.5-sin(g)*.12,y+sin(g)*l*.5+cos(g)*.12,x+cos(g)*l,y+sin(g)*l);p.lineTo(x+sin(g)*w,y-cos(g)*w);p.close();L.pieza(p,tono(k,rr.uniform(.7,1.2)),.12+.02*i/n*6,.022,.03)
def setas(L,x,y,s=1,k=(190,70,54)):
    rr=np.random.default_rng(s)
    for i in range(5): u,v,q=x+rr.uniform(-.45,.45),y+rr.uniform(-.4,.4),rr.uniform(.11,.22);L.pieza(circ(u,v,q),k,.3,.034,.05);[L.mancha(circ(u+rr.uniform(-.6,.6)*q,v+rr.uniform(-.6,.6)*q,q*.16),(244,234,220)) for _ in range(4)]
def tronco(L,x,y,l,r,g=0,s=1,k=(122,88,64),musgo=False,nieve=0):
    rr=np.random.default_rng(s)
    with L.en(x,y,g):
        L.pieza(suave([(-l/2,-r),(0,-r*1.06),(l/2,-r*.92),(l/2+r*.2,0),(l/2,r*.92),(0,r),(-l/2,r*1.05),(-l/2-r*.1,0)]),k,r*1.5,.05,r*.4)
        for i in range(5): u=-l/2+rr.uniform(0,.5)*l;v=rr.uniform(-.7,.7)*r;L.tinta(linea((u,v),(u+rr.uniform(.2,.5)*l,v+rr.uniform(-.05,.05))),.03,130)
        L.pieza(circ(l/2,0,r*.86) if False else suave([(l/2-.05,-r*.8),(l/2+r*.28,0),(l/2-.05,r*.8),(l/2-r*.3,0)]),(214,176,130),r*1.6,.035,.05)
        if rr.random()<.7: L.pieza(poli([(-l*.1,-r),(-l*.02,-r*2),(l*.03,-r*1.9),(l*.05,-r)]),tono(k,.9),r,.04,.05)
        if musgo:
            for i in range(5): o,z=copa(L,.26,COPAS[0],s+i);L.imagen(o,z*.3+r*1.5,-l/2+rr.uniform(0,.8)*l-.3,-r*.9+rr.uniform(0,.5)*r-.3,.68,.68)
        if nieve: L.mancha(suave([(-l*.45,-r*.8),(0,-r*.95),(l*.42,-r*.7),(l*.3,-r*.05),(0,r*.1),(-l*.4,0)]),(242,247,252))
def tocon(L,x,y,r,nieve=0,s=1):
    rr=np.random.default_rng(s);l=[]
    for i in range(18): g=i/18*2*pi;q=r*(1.28 if i%3==0 else .98)*rr.uniform(.94,1.08);l.append((x+cos(g)*q,y+sin(g)*q))
    L.pieza(suave(l),(104,74,56),.35,.05,.1);L.pieza(circ(x+.02,y-.02,r*.82),(218,180,132),.5,.036,.06)
    for q in (.62,.42,.22): L.tinta(circ(x+.02,y-.02,r*q),.02,140,(150,106,72))
    L.tinta(linea((x,y),(x+r*.6,y-r*.4)),.03,170)
    if nieve: L.mancha(suave([(x+cos(g)*r*.62+r*.14,y+sin(g)*r*.55-r*.2) for g in np.arange(8)*.785]),(244,248,252))
