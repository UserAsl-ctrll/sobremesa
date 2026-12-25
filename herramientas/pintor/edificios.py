"""Los edificios de Empalizada, por dentro y sin tejado, como en un mapa de mesa.

Se miden en casillas del pintor (dos por cada una del juego) con el (0, 0) en el centro de la parcela y la puerta al sur. Las camas van
con `lecho`, que apunta quién cabe en ellas; los puestos de trabajo, donde dicen las reglas. Los cuartos nuevos crecen hacia el este y hacia el norte: hay sitio hasta 4,8 y −4,6."""
from cosas import *
MITAD=[None,(2.8,2.75),(2.85,2.8),(2.95,2.9)]
SUELOS=[(172,124,74),(150,104,68),(184,138,88),(140,96,66)]

# ---------------------------------------------------------------- Paredes
def sillar(L,x0,y0,x1,y1,g=.36,h=1.7,k=(168,160,158)):
    T=hypot(x1-x0,y1-y0)
    with L.en(x0,y0,atan2(y1-y0,x1-x0)):
        L.pieza(rect(0,-g/2,T,g),tono(k,.75),h-.05,.05,.05)
        for f in (0,1):
            u=0
            while u<T: q=min(T-u,L.r.uniform(.34,.66));L.pieza(rect(u+.012,-g/2+f*g/2+.012,q-.024,g/2-.024,.04),tono(k,L.r.uniform(.84,1.12)),h,.022,.045,.4,.4);u+=q
def pared(L,p,q,puertas=(),ventanas=(),tipo='yeso',**k):
    if tipo!='piedra': return muro(L,*p,*q,puertas=puertas,ventanas=ventanas,yeso=tipo=='yeso',**k)
    T=hypot(q[0]-p[0],q[1]-p[1]);d=((q[0]-p[0])/T,(q[1]-p[1])/T);en=lambda u:(p[0]+d[0]*u,p[1]+d[1]*u);u=0
    for a in list(puertas)+[None]:
        b=T if a is None else a
        if b>u: sillar(L,*en(u),*en(b))
        if a is not None:
            with L.en(*en(a),atan2(d[1],d[0])): L.pieza(rect(0,-.17,1,.34),(140,132,132),.12,.03,.05)
            u=a+1
    for v in ventanas:
        with L.en(*en(v),atan2(d[1],d[0])): L.pieza(rect(0,-.2,.8,.4),(120,170,190),1.0,.035,.05);L.tinta(linea((.4,-.2),(.4,.2)),.03)
    for a in [0,T]+[w for a in puertas for w in (a,a+1)]:
        x,y=en(a);L.pieza(rect(x-.25,y-.25,.5,.5,.05),(184,176,174),1.85,.045,.09)
def suelo_de(L,x0,y0,x1,y1,que,s=1):
    w,h=x1-x0,y1-y0;L.mancha(rect(x0-.22,y0-.22,w+.44,h+.44),(46,34,32),170,.12)
    if que=='losa': losas(L,x0,y0,w,h,(126,120,122),.62,s)
    elif que=='clara': losas(L,x0,y0,w,h,(180,174,164),.56,s,False)
    elif que=='baldosa': azulejo(L,x0,y0,w,h,s)
    elif que=='tierra': L.mancha(rect(x0,y0,w,h),(120,98,72));L.alto(rect(x0,y0,w,h),.03);[L.tinta(linea((x0+L.r.uniform(0,w),y0+L.r.uniform(0,h)),)*1 if False else circ(x0+L.r.uniform(.1,w-.1),y0+L.r.uniform(.1,h-.1),L.r.uniform(.02,.07)),.02,110) for _ in range(int(w*h*2))]
    else: tablas(L,x0,y0,w,h,que,.25,s=s)
    # Lo que se acumula junto a las paredes.
    for a,b,c,d in ((x0,y0,w,.5),(x1-.5,y0,.5,h),(x0,y0,.3,h),(x0,y1-.3,w,.3)): L.mancha(rect(a,b,c,d),(30,18,22),46,.16)
def escalon(L,x,y,w=1.3,h=.6,k=(142,104,74),s=1): tablas(L,x-w/2,y,w,h,k,.2,s=s,alto=.14);L.tinta(rect(x-w/2,y,w,h),.04)
def cuarto(L,x0,y0,x1,y1,suelo,tipo='yeso',puerta=None,s=1,luz=.45,norte=True,oeste=True,este=True,sur=True,ventanas=()):
    """Un cuarto entero. `puerta`, dónde empieza la del sur. `ventanas`, en la pared norte."""
    suelo_de(L,x0,y0,x1,y1,suelo,s);L.luz((x0+x1)/2,(y0+y1)/2,max(x1-x0,y1-y0)*.75,luz)
    def cierra():
        if norte: pared(L,(x0,y0),(x1,y0),ventanas=ventanas,tipo=tipo)
        if oeste: pared(L,(x0,y0),(x0,y1),tipo=tipo)
        if este: pared(L,(x1,y0),(x1,y1),puertas=() if este is True else este,tipo=tipo)
        if sur: pared(L,(x0,y1),(x1,y1),puertas=[puerta-x0] if puerta is not None else (),tipo=tipo)
    return cierra

def recinto(L,P,suelo,tipo='yeso',puertas=((-.5,None),),ventanas=(),s=1,luz=.5,zonas=(),abiertas=()):
    """Un cuarto con la planta que se quiera: `P`, sus esquinas en el sentido del reloj desde arriba a la izquierda. `puertas` y `ventanas`, el punto de la
    pared donde empiezan (hacia la derecha o hacia abajo). `zonas`, trozos con otro suelo. `abiertas`, las paredes que no se levantan."""
    X=[p[0] for p in P];Y=[p[1] for p in P];x0,x1,y0,y1=min(X),max(X),min(Y),max(Y);F=poli(P);b=max(Y);L.mancha(F,(34,24,26),200,.16)
    with L.dentro_de(F):
        suelo_de(L,x0,y0,x1,y1,suelo,s)
        for i,(a,c,d,e,q) in enumerate(zonas): suelo_de(L,a,c,d,e,q,s+7+i);L.pieza(rect(a-.06,c,.12,e-c),tono(TRONCO,.8),.1,.03,.03) if a>x0 else None;L.pieza(rect(a,c-.06,d-a,.12),tono(TRONCO,.8),.1,.03,.03) if c>y0 else None;L.pieza(rect(d-.06,c,.12,e-c),tono(TRONCO,.8),.1,.03,.03) if d<x1 else None
        L.C.drawPath(F,skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=.95,Color=col((26,14,20),105),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,.2)))
        for _ in range(int((x1-x0)*(y1-y0)*.9)): u,v=L.r.uniform(x0,x1),L.r.uniform(y0,y1);L.mancha(suave([(u+cos(g)*L.r.uniform(.04,.2),v+sin(g)*L.r.uniform(.03,.13)) for g in np.arange(6)*1.047]),(40,24,24),int(L.r.uniform(16,44)))
    L.luz((x0+x1)/2,(y0+y1)/2,max(x1-x0,y1-y0)*.75,luz)
    def cierra():
        for i,(A,B) in enumerate(zip(P,list(P[1:])+[P[0]])):
            if i in abiertas: continue
            T=hypot(B[0]-A[0],B[1]-A[1]);d=((B[0]-A[0])/T,(B[1]-A[1])/T);atras=d[0]+d[1]<0
            def en(l,w):
                o=[]
                for x,y in l:
                    y=b if y is None else y;u=(x-A[0])*d[0]+(y-A[1])*d[1];v=abs((x-A[0])*d[1]-(y-A[1])*d[0])
                    if v<.06 and 0<u<T: o.append(u-(w if atras else 0))
                return sorted(o)
            pared(L,A,B,puertas=en(puertas,1),ventanas=en(ventanas,.85),tipo=tipo)
    return cierra
def hiedra(L,x,y,l,g=0,s=1,k=(78,120,62),a=.34):
    """Enredadera a lo largo de una pared, con hojas de varios verdes."""
    rr=np.random.default_rng(s)
    with L.en(x,y,g):
        L.mancha(suave([(l*(i/8-.5),(-.5 if i%2 else -.3)*a) for i in range(9)]+[(l*(.5-i/8),(.5 if i%2 else .3)*a) for i in range(9)]),tono(k,.42),235);n=int(l*46)
        for i in range(n):
            u=rr.normal()*l*.27;v=rr.normal()*a*.42*(1.15-abs(u)/l)
            with L.en(u,v,rr.uniform(0,6.28)): q=rr.uniform(.06,.115);L.pieza(suave([(-q,0),(-q*.2,-q*.72),(q*1.2,0),(-q*.2,q*.72)]),tono(k,.62+.75*i/n*rr.uniform(.8,1.1)),1.72+.1*i/n,.02,.02,.35,.3)
def chimenea(L,x,y,w=1.15,h=.72):
    """El tiro de la chimenea, por fuera de la pared: un anillo de piedra con el hueco negro."""
    n=16
    for i in range(n): t=i/n*2*pi;c,q=cos(t),sin(t);f=1/max(abs(c),abs(q))**.55;L.pieza(canto(L.r,x+c*w*.4*f,y+q*h*.38*f,.17,.15,6,.12,.5),tono((176,168,164),L.r.uniform(.84,1.12)),2.3,.036,.06)
    L.pieza(rect(x-w*.27,y-h*.2,w*.54,h*.4,.1),(36,28,32),1.4,.05,.1);L.mancha(rect(x-w*.18,y-h*.02,w*.36,h*.1,.05),(120,62,40),160,.05)
def porche(L,x0,y0,x1,y1,s=1,postes=(),k=(150,110,76),vert=True,baranda=()):
    """Una tarima de tablas pegada a la casa, con sus postes y su baranda."""
    L.mancha(rect(x0-.06,y0-.06,x1-x0+.12,y1-y0+.12),(34,24,26),150,.1);tablas(L,x0,y0,x1-x0,y1-y0,k,.27,vert,s=s,alto=.24);L.tinta(rect(x0,y0,x1-x0,y1-y0),.05)
    for a,b,c,d in baranda: viga(L,a,b,c,d,.11,tono(TRONCO,.95),.85)
    [poste(L,x,y,.3,POSTE,1.2) for x,y in postes]
def viga(L,x0,y0,x1,y1,g=.2,k=MAD,h=.6):
    T=hypot(x1-x0,y1-y0)
    with L.en(x0,y0,atan2(y1-y0,x1-x0)): L.pieza(rect(0,-g/2,T,g,.02),k,h,.042,.05)
def helecho(L,x,y,r=.5,s=1,k=None): fronda(L,x,y,r*1.35,s,k)
# ---------------------------------------------------------------- Más cosas de casa
def maceta(L,x,y,r=.2,s=1,k=(72,136,78)): L.pieza(circ(x,y,r),(176,100,70),.35,.035,.05);fronda(L,x,y,r*1.9,s)
def cubo(L,x,y,r=.17,k=(86,140,170)): L.pieza(circ(x,y,r),(150,108,74),.4,.036,.05);L.pieza(circ(x,y,r*.72),k,.3,.02,.04)
def baul(L,x,y,g=0,k=(128,80,52)):
    with L.en(x,y,g):
        L.pieza(rect(-.42,-.26,.84,.52,.05),k,.5,.042,.09)
        for u in (-.26,.2): L.pieza(rect(u,-.27,.07,.54),(196,160,86),.52,.018,.02)
        L.pieza(rect(-.06,.18,.12,.12,.02),(214,180,96),.55,.02,.02)
def escalera(L,x,y,w,h,g=0,k=(128,92,68)):
    with L.en(x,y,g):
        n=max(3,int(h/.24))
        for i in range(n): L.pieza(rect(-w/2,-h/2+i*h/n,w,h/n),tono(k,1.18-.6*i/n),.15+1.2*(1-i/n),.028,.06)
        for v in (-1,1): L.pieza(rect(v*w/2-.05,-h/2,.1,h),tono(k,.8),1.5,.03,.03)
def encimera(L,x,y,w,g=0,s=1,k=(196,160,118),d=.5):
    """La cocina: tabla de cortar, verdura, cazuelas y pan."""
    rr=np.random.default_rng(s)
    with L.en(x,y,g):
        L.pieza(rect(-w/2,-d/2,w,d,.03),k,.6,.045,.08);b=L.base;L.base+=.6;u=-w/2+.16
        while u<w/2-.14:
            q=int(rr.integers(6))
            if q==0: L.pieza(circ(u+.06,0,.15),(92,88,96),.22,.032,.05);L.pieza(circ(u+.06,0,.105),[(190,96,56),(206,168,96),(110,140,72)][rr.integers(3)],.18,.018,.03);u+=.38
            elif q==1: L.pieza(rect(u-.06,-.14,.34,.26,.03),(214,180,132),.06,.026,.03);L.pieza(rect(u,-.02,.24,.05,.01),(200,204,212),.09,.016,.01);[L.pieza(circ(u+.03+i*.08,-.07,.035),(216,116,60),.1,.014,.01) for i in range(3)];u+=.42
            elif q==2: [L.pieza(circ(u+i%2*.13,-.08+i//2*.14,.065),[(198,62,50),(214,170,74),(112,150,66)][rr.integers(3)],.12,.02,.03) for i in range(4)];u+=.34
            elif q==3: L.pieza(rect(u-.06,-.08,.32,.16,.08),(208,152,86),.14,.028,.05);[L.tinta(linea((u+.02+i*.08,-.05),(u+.05+i*.08,.05)),.018,150) for i in range(3)];u+=.38
            elif q==4: L.pieza(circ(u,.05,.07),(150,180,170),.26,.024,.03);L.pieza(circ(u+.13,-.06,.06),(176,120,90),.24,.024,.03);u+=.3
            else: u+=.16
        L.base=b
def pared_util(L,x,y,w,g=0,s=1):
    """Un tablero con herramientas colgadas."""
    rr=np.random.default_rng(s)
    with L.en(x,y,g):
        L.pieza(rect(-w/2,-.1,w,.2),(120,84,62),1.2,.034,.04);u=-w/2+.12
        while u<w/2-.1:
            q=int(rr.integers(3));h=.24
            if q==0: L.pieza(rect(u,-.02,.045,.34),MADC,1.3,.016,.01);L.pieza(rect(u-.07,.26,.19,.09,.02),(150,154,168),1.34,.02,.02)
            elif q==1: L.pieza(poli([(u,.0),(u+.13,.0),(u+.065,.36)]),(178,184,196),1.3,.02,.02)
            else: L.tinta(circ(u+.06,.12,.08),.035,255,(170,140,96))
            u+=.26
        L.pieza(rect(-w/2,-.1,w,.07),(150,108,80),1.3,.02,.02)
def yunque(L,x,y,g=0):
    with L.en(x,y,g): L.pieza(circ(0,0,.34),MADO,.45,.04,.07);L.pieza(suave([(-.42,-.06),(-.1,-.16),(.3,-.15),(.34,0),(.3,.15),(-.1,.16),(-.42,.06)]),(108,112,128),.8,.045,.09);L.tinta(linea((-.05,0),(.28,0)),.02,120)
def rueda_dentada(L,x,y,r,k=(190,146,72)):
    l=[]
    for i in range(36): t=i/36*2*pi;q=r*(1.16 if i%4<2 else .92);l.append((x+cos(t)*q,y+sin(t)*q))
    L.pieza(poli(l),k,.7,.036,.06);L.pieza(circ(x,y,r*.34),tono(k,.6),.75,.026,.04)
def pizarra(L,x,y,w): L.pieza(rect(x-w/2-.06,y-.12,w+.12,.26),(130,92,66),1.3,.036,.04);L.pieza(rect(x-w/2,y-.07,w,.16),(48,92,78),1.34,.02,.03);[L.tinta(linea((x-w*.4+i*w*.2,y+.01),(x-w*.4+i*w*.2+w*.13,y+.01)),.024,220,(226,234,222)) for i in range(4)]
def pupitre(L,x,y,s=1): mesa(L,x,y,.95,.46,(206,164,110),s=s,cosas=False);b=L.base;L.base+=.55;L.pieza(rect(x-.18,y-.12,.3,.22),(240,234,214),.05,.018,.02);L.pieza(rect(x+.2,y-.1,.05,.2),TELAS[s%7],.06,.014,.01);L.base=b;taburete(L,x,y+.45)
def globo(L,x,y): L.pieza(circ(x,y,.24),(76,146,180),.8,.04,.09);L.mancha(suave([(x-.1,y-.12),(x+.08,y-.1),(x+.05,y+.06),(x-.08,y+.03)]),(110,160,80));L.tinta(circ(x,y,.28),.03,220,(190,150,80))
def banera(L,x,y,g=0):
    with L.en(x,y,g): L.pieza(rect(-.42,-.72,.84,1.44,.3),(150,110,78),.6,.045,.07);L.pieza(rect(-.33,-.62,.66,1.24,.25),(96,170,190),.42,.026,.09);L.mancha(suave([(-.2,-.3),(.1,-.4),(.2,-.1),(-.05,0)]),(226,244,246),190)
def reja(L,x0,y,x1):
    L.pieza(rect(x0,y-.05,x1-x0,.1),(92,94,108),1.4,.03,.03);n=int((x1-x0)/.24)
    for i in range(n+1): L.pieza(circ(x0+(x1-x0)*i/n,y,.075),(122,126,142),1.6,.028,.03)
def tejadillo(L,x,y,w,h,k=(150,104,72),s=1):
    """Un cobertizo: tablas en cuesta sobre postes."""
    L.C.save();tablas(L,x,y,w,h,k,.26,True,s=s,alto=1.3);L.C.restore();L.tinta(rect(x,y,w,h),.05)
def vela(L,x,y): L.pieza(circ(x,y,.06),(240,226,170),.7,.02,.02);L.luz(x,y,1.6,.5)

# ---------------------------------------------------------------- Los edificios
def lecho(L,x,y,g=0,k=0,w=.9,l=1.72,s=1):
    """Una cama donde duerme alguien, o dos si es ancha. Se apunta dónde queda cada cabeza y hacia dónde mira, y va a `piezas.json`."""
    cama(L,x,y,g,k,w,l,s);U=(-.32,.32) if w>1.2 else (0,)
    for u in U:
        if len(U)>1:
            with L.en(x,y,g): L.pieza(rect(u-.27,-l/2+.09,.54,.34,.09),(242,238,230),.6,.028,.08)
        v=-(l/2-.42);L.camas+=[x+u*cos(g)-v*sin(g),y+u*sin(g)+v*cos(g),g+pi/2]
def brasero(L,x,y,r=.52):
    """El hogar redondo de la sala, encendido."""
    L.mancha(circ(x,y,r*1.15),(40,34,36),150,.1);[L.pieza(canto(L.r,x+cos(i*.571)*r,y+sin(i*.571)*r,.19,.16,6,.12,.5),tono((180,172,168),L.r.uniform(.86,1.1)),.5,.03,.05) for i in range(11)]
    L.pieza(circ(x,y,r*.72),(58,48,50),.1,.03,.05);fuego(L,x,y,r*.62);L.luz(x,y,3.4,.85,(255,176,96))
def tabique(L,p,q,puertas=(),tipo='viga'): muro(L,*p,*q,puertas=puertas,yeso=tipo!='viga',g=.22,h=1.5)

# Las tres plantas de la cabaña: en ele, en ele al otro lado, y en te. Siempre dos dormitorios y la sala, con la puerta al sur de la sala.
def cabana(L,n,z=0,solo=False):
    a,b=MITAD[n];t=['','viga','yeso','piedra'][n];s=n*10+z;te=z%3==2;m=1 if z%3==0 else -1;M=lambda x:m*x;T=TELAS;k=SUELOS[(z+n)%4];sala='losa' if n<3 else 'clara'
    # `c`, la pared de la sala al dormitorio del este; `y0`, dónde empieza ese dormitorio; `y1`, dónde acaba el del norte; `d`, hasta dónde llega por el otro lado.
    c,y0,y1,d=(.82,-.55 if n<3 else -.8,-.55 if n<3 else -.8,1.72) if te else (.75,-1.35,-.55,a);este=1.72 if te else c
    P=[(-d,-b),(este,-b),(este,y0),(a,y0),(a,b),(-a,b)]+([(-a,y1),(-d,y1)] if te else [])
    if m<0: P=[(M(x),y) for x,y in P[::-1]];j=min(range(len(P)),key=lambda i:P[i][0]+P[i][1]*1.01);P=P[j:]+P[:j]
    R=lambda x0,v0,x1,v1,q:(min(M(x0),M(x1)),v0,max(M(x0),M(x1)),v1,q);cocina=n>1 and not solo and m<0
    cierra=recinto(L,P,k,t,[(-.5,None)]+([(M(-a),1.2 if n==2 else -.6)] if cocina else []),([] if cocina else [(M(-a),.2)])+([(-.42,-b)] if n<3 or solo else []),s,.5,[R(-a,y1,c,b,sala)])
    # Los dormitorios.
    q=0
    def L_(x,y,g,w=.9): nonlocal q;q+=1;lecho(L,M(x),y,m*g,(q*2+z)%7,w,1.72,s+q)
    ancho=este+d-.36;alto=b-y0-.36;cn=(este-d)/2;ce=(y0+b)/2
    if n==1: [L_(cn+(i-1)*min(1.12,ancho/3),-b+1.06,0) for i in range(3)]
    else: [L_(cn+(i-.5)*1.42,-b+1.06,0,1.3) for i in range(2)]
    H=(3,.9) if n==1 else (3 if te else 4,.9 if n==2 and te else .86) if n==2 else (2 if te else 3,1.3)
    if n==2 and te: L_(a-1.05,ce-alto/2+.66,pi/2,1.3);[L_(a-1.05,ce+alto/2-.46-i*.92,pi/2,.86) for i in (1,0)]
    else: [L_(a-1.05,ce+(i-(H[0]-1)/2)*alto/H[0],pi/2,H[1]) for i in range(H[0])]
    # La sala.
    if n==3: [L_(-a+1.05,v,-pi/2,1.3) for v in ((y1+.86,y1+2.2) if te else (b-.86,))]
    fx,fy=(-.35,y1+.95) if n==3 and te else (-1.75,.55);brasero(L,M(fx),fy)
    if n<3: alfombra(L,M(-.62)-.42,.35,.84,1.5,T[(z+1)%7]);mesa(L,M(-1.85),1.95,1.15,.66,s=s);[taburete(L,M(-1.85)+u,2.4 if u<0 else 1.5) for u in (-.28,.28)];barril(L,M(.38),b-.4,.2);estante(L,M(-.1),y1+.36,.9,s=s+3)
    elif te: mesa(L,M(.3),1.5,.62,1.0,s=s);taburete(L,M(-.22),1.55)
    else: alfombra(L,M(-.45)-.4,.1,.8,1.6,T[(z+1)%7]);estante(L,M(-1.2),y1+.36,1.5,s=s+3);mesa(L,M(.15),1.95,.6,.9,s=s)
    tipo='viga' if n==1 else 'yeso'
    # Los tabiques, con el hueco de cada dormitorio.
    def tab(p,q,x=None): p,q=sorted(((M(p[0]),p[1]),(M(q[0]),q[1])));tabique(L,p,q,() if x is None else (x,),tipo)
    lx=abs(c+d);tab((-d,y1),(c,y1),lx-1.25 if m>0 else .3);tab((c,y0 if te else y1),(c,b),.35 if not te else .5)
    cierra()
    # Lo de fuera: el rincón que deja la planta, y la leña.
    if te: lenera(L,M(-a+.52),y1-.75,0,4,1.0);helecho(L,M(-a+.5),y1-1.5,.42,s);barril(L,M(a-.55),y0-.5,.28,(70,120,150));cajon(L,M(a-.5),y0-1.15,.5,.2,None,s)
    else:
        x0,x1=sorted((M(c+.15),M(a+.02)));porche(L,x0,-b+.12,x1,y0-.16,s,[(M(a-.05),-b+.2)],baranda=[(M(a-.05),-b+.2,M(a-.05),y0-.2)]);silla(L,M(1.35),-b+.75,.4);maceta(L,M(2.35),-b+.6,.2,s)
    if not (cocina and te): hiedra(L,M(-a),-1.6 if not te else 1.2,1.5,pi/2,s+40)
    hiedra(L,M(a),1.4,1.3,pi/2,s+41,(96,142,58))
    if n>1 and not solo:
        if cocina:
            # La cocina se abre a la sala, que en estas dos plantas queda al este.
            x1=4.75;d_=recinto(L,[(a,-.5),(x1,-.5),(x1,b-.1),(a,b-.1)],'baldosa',t,(),[(3.3,-.5),(x1,.9)],s+1,.55,abiertas=(3,));encimera(L,x1-.38,.9,2.3,pi/2,s+3);encimera(L,a+1.0,-.12,1.2,0,s+5);cubo(L,a+.42,b-.5);maceta(L,x1-.4,b-.5,.17,s);d_();hiedra(L,3.9,b-.1,1.3,0,s+43)
        else:
            porche(L,a+.2,-1.2,4.4,1.5,s+5,[(4.3,-1.1),(4.3,1.4)],baranda=[(4.3,-1.1,4.3,1.4)]);mesa(L,3.5,.3,.7,1.1,s=s+2);[taburete(L,3.5+u*.62,.3) for u in (-1,1)];maceta(L,3.9,-.85,.2,s+9);lenera(L,3.6,2.1,0,4,1.1)
    elif not solo: tejadillo(L,M(3.5)-.55,-.9,1.1,1.9,s=s);lenera(L,M(3.5),1.5,0,4,1.0);[poste(L,M(4.05),v,.2,POSTE) for v in (-.9,1.0)]
    if n>2 and not solo:
        # El baño y la escalera, al norte.
        y=-4.6;x0,x1=sorted((M(-d),M(este)));d_=recinto(L,[(x0,y),(x1,y),(x1,-b),(x0,-b)],'baldosa',t,(),[(x0+.7,y)],s+2,.5,abiertas=(2,));banera(L,x0+.62,(y-b)/2);estante(L,(x0+x1)/2+.2,y+.36,1.2,s=s);cubo(L,x0+1.4,-b-.42);escalera(L,x1-.62,(y-b)/2,.8,1.35,0);d_()
    escalon(L,0,b+.14,s=s);helecho(L,1.1,b+.42,.36,s+1);maceta(L,-1.05,b+.45,.2,s+2)
def tienda_de(L,z):
    """Lona recogida: se ven los cuatro catres."""
    k=[(182,172,156),(160,164,172),(176,160,130),(150,162,148)][z%4];rr=np.random.default_rng(z+3);tj=lambda a,b,q:[(-a+rr.uniform(-q,q),-b+rr.uniform(-q,q)),(0,-b-.12),(a+rr.uniform(-q,q),-b+rr.uniform(-q,q)),(a+.1,0),(a+rr.uniform(-q,q),b+rr.uniform(-q,q)),(0,b+.08),(-a+rr.uniform(-q,q),b+rr.uniform(-q,q)),(-a-.1,0)]
    L.pieza(esquinas(tj(2.2,1.95,.12)),tono(k,.92),.10,.045,.14);L.pieza(rect(-1.95,-1.7,3.9,3.4,.12),(146,116,82),.06,.03,.08)
    for i in range(14): u=-1.8+i*.28;L.tinta(linea((u,-1.6),(u+.03,1.6)),.014,60)
    for i,(x,y) in enumerate([(-1.0,-1.0),(-1.0,.4),(1.0,-1.0),(1.0,.4)]):
        g=-pi/2 if x<0 else pi/2;L.camas+=[x*1.64,y,g+pi/2]
        with L.en(x,y,g): L.pieza(rect(-.46,-.88,.92,1.76,.14),(206,196,176),.16,.032,.08);L.pieza(rect(-.3,-.8,.6,.32,.1),(236,230,216),.24,.024,.06);L.pieza(suave([(-.46,-.35),(0,-.42),(.46,-.33),(.47,.3),(.44,.87),(0,.9),(-.44,.87),(-.47,.3)]),TELAS[(i*2+z)%7],.24,.032,.12);L.tinta(suave([(-.1,-.2),(.05,.2),(-.05,.7)],False),.02,110)
    alfombra(L,-.42,-.9,.84,1.9,TELAS[(z+3)%7]);baul(L,0,1.35,0);vela(L,.55,1.35);saco(L,-1.6,1.42,.2,s=z);[L.pieza(rect(1.35+i*.2,1.25,.13,.3,.05),(92,62,46),.2,.024,.04) for i in range(2)]
    # La lona, abierta a los lados, con sus vientos.
    for v in (-1,1):
        p=suave([(v*2.0,-1.95),(v*2.0,-1.0),(v*1.98,0),(v*2.02,1.0),(v*2.0,1.95),(v*2.62,1.85),(v*2.5,.9),(v*2.7,0),(v*2.5,-.9),(v*2.62,-1.85)]);L.pieza(p,tono(k,1.06 if v>0 else .86),.62,.045,.16)
        for y in (-1.3,-.45,.45,1.3): L.tinta(linea((v*2.05,y),(v*2.5,y+.05)),.022,120)
        for y in (-1.9,1.9): L.tinta(linea((v*2.5,y),(v*3.05,y*1.18)),.028,220,(200,180,140));L.pieza(circ(v*3.05,y*1.18,.07),MADO,.2,.022,.03)
    L.pieza(rect(-2.1,-2.08,4.2,.14,.05),MADO,1.2,.035,.04);[L.pieza(circ(x,-2.0,.13),MADC,1.3,.032,.05) for x in (-2.05,2.05)]
def esquinas(l):
    n=len(l);p=skia.Path()
    for i in range(n):
        A,B,C=l[i-1],l[i],l[(i+1)%n];f=.16;u=(B[0]+(A[0]-B[0])*f,B[1]+(A[1]-B[1])*f);v=(B[0]+(C[0]-B[0])*f,B[1]+(C[1]-B[1])*f);p.moveTo(*u) if i==0 else p.lineTo(*u);p.quadTo(B[0],B[1],*v)
    p.close();return p
def almacen(L,n,z=0,solo=False):
    a,b=MITAD[n];t=['','viga','viga','piedra'][n];q,y,w,v=.95,1.1,-1.15,-.95;FR=[(196,64,50),(208,168,74),(116,150,68),(206,116,56),(150,86,120)]
    # Tres cuartos: la despensa al norte, la sala de contar en medio y el granero en su rincón.
    c=recinto(L,[(w,-b),(a,-b),(a,y),(q,y),(q,b),(-a,b),(-a,v),(w,v)],(158,114,76),t,[(-.5,None)],[(-a,-.4),(.5,-b)],n,.45,[(w,-b,a,-.75,'losa'),(-a,.95,-.85,b,'tierra')])
    for i in range(5): barril(L,w+.48+(i%3)*.62,-b+.5+(i//3)*.62,.29)
    for i in range(5): cajon(L,a-.48-(i%3)*.6,-b+.5+(i//3)*.6,.56,L.r.uniform(-.06,.06),FR[i%5],i)
    for i in range(6): saco(L,-a+.46+(i%3)*.5+(i//3)*.12,b-.46-(i//3)*.5,s=i)
    mesa(L,.05,.3,1.1,.68,s=7,k=(182,136,90));taburete(L,.05,.95);estante(L,-a+.36,.0,1.2,pi/2,s=5);[L.pieza(circ(1.75+i*.42,.1+.1*(i%2),.19),(228,192,96),.3,.034,.07) for i in range(2)];cajon(L,2.3,.65,.5,.1,None,9);L.tinta(circ(-1.6,-.35,.2),.07,240,(196,164,110))
    tabique(L,(w,-.75),(a,-.75),(1.0,));tabique(L,(-a,.95),(-.85,.95),(.75,))
    c();porche(L,q,y,a+.45,b+.35,n,[(a+.35,b+.25),(q+.1,b+.25)]);cajon(L,1.5,1.7,.6,.12);cajon(L,2.2,1.62,.5,-.1,FR[3],3);barril(L,2.75,1.75,.28);saco(L,1.5,2.42,.25,s=4);saco(L,1.98,2.5,.24,s=5);lenera(L,2.6,2.5,0,3,.8)
    escalon(L,-.05,b+.14,1.6,.7);viga(L,1.9,y-.1,1.9,b+.5,.16,POSTE,2.1);L.pieza(circ(1.9,b+.3,.17),HIE,2.2,.044,.05);L.tinta(circ(1.9,b+.3,.07),.03,200) # la grúa
    tejadillo(L,-a,-b+.15,1.35,1.5,s=n+3);lenera(L,-2.15,-b+.1,0,3,.9);hiedra(L,-a,.2,1.4,pi/2,n+50);helecho(L,-1.5,b+.4,.36,n)
    if n>1 and not solo: # El granero, al norte: grano a montones.
        y0=-4.55;m=(y0-b)/2;W=a-w;d=recinto(L,[(w,y0),(a,y0),(a,-b),(w,-b)],'tierra' if n==2 else 'losa',t,(),(),n+3,.4,abiertas=(2,))
        for i in range(3):
            x=w+.8+i*(W-1.6)/2;o=suave([(x+cos(g)*.58*L.r.uniform(.88,1.1),m+sin(g)*.6*L.r.uniform(.88,1.1)) for g in np.arange(12)*.5236]);L.pieza(o,[(222,184,98),(206,150,84),(226,204,140)][i],.6,.045,.3);[L.mancha(circ(x+L.r.normal()*.26,m+L.r.normal()*.26,.025),[(250,220,140),(170,124,62)][j%2],200) for j in range(40)]
            if i<2: pared(L,(x+(W-1.6)/4,y0),(x+(W-1.6)/4,y0+1.1),tipo='viga',g=.14,h=.9)
        d()
    if n>2 and not solo: # Los silos de piedra, al este.
        for y,k in ((-1.5,(222,184,98)),(1.25,(196,140,80))):
            [piedra(L,a+1.12+cos(i/16*2*pi)*.98,y+sin(i/16*2*pi)*.98,.22,.19,s=i+int(y*9)+40,k=(164,156,154),h=1.6) for i in range(16)]
            L.pieza(circ(a+1.12,y,.82),k,1.4,.04,.3);[L.mancha(circ(a+1.12+L.r.normal()*.34,y+L.r.normal()*.34,.025),[(250,220,140),(160,116,60)][j%2],200) for j in range(60)];L.pieza(rect(a+.42,y-1.0,.3,2.0),MADO,1.75,.036,.05)
def taller(L,n,z=0,solo=False):
    a,b=MITAD[n];t=['','viga','yeso','piedra'][n];esq=n==1 or solo;q,y,w,v=1.0,1.25,.35,-1.75;hierro=(150,154,168)
    # La fragua, de piedra, y el cuarto de los inventos, de tablas y más corto.
    c=recinto(L,[(-a,-b),(w,-b),(w,v),(a,v)]+([(a,y),(q,y),(q,b)] if esq else [(a,b)])+[(-a,b)],'losa',t,[(-.5,None)]+([] if esq else [(a,1.45)]),[(-.55,-b),(a-1.2,v)],n+2,.4,[(w,v,a,1.25,(168,124,82))])
    hogar(L,-1.55,-b+.46,0,1.8);yunque(L,-1.44,-.7,.1);cubo(L,-2.3,-.55,.24,(70,116,150));[L.pieza(rect(-2.55+i*.16,-1.5,.1,.55),hierro,.3,.02,.02) for i in range(2)]
    mesa(L,1.6,v+.62,1.9,.8,(182,136,90),cosas=False);b0=L.base;L.base=.55;rueda_dentada(L,1.05,v+.6,.25);rueda_dentada(L,1.46,v+.48,.16,hierro);L.pieza(rect(1.75,v+.36,.5,.36),(120,160,190),.05,.02,.02);[L.tinta(linea((1.82,v+.46+i*.1),(2.15,v+.46+i*.1)),.018,200,(236,240,244)) for i in range(3)];vela(L,2.4,v+.85);L.base=b0
    taburete(L,1.4,v+1.35);pared_util(L,a-.22,.35,1.5,pi/2,n);cajon(L,.8,.75,.5,.2,(110,104,112));alfombra(L,1.35,-.15,.9,.7,TELAS[(n+2)%7]);barril(L,-a+.45,b-.45,.3);barril(L,-a+.45,b-1.1,.26,(52,50,58));lenera(L,-a+1.35,b-.55,0,4,.9);[L.pieza(rect(-.85+i*.13,.4,.08,.8),hierro,.3,.022,.03) for i in range(4)]
    for i in range(16): L.mancha(circ(-1.4+L.r.normal()*.4,-.8+L.r.normal()*.4,L.r.uniform(.02,.05)),(44,36,40),140)
    tabique(L,(w,v),(w,1.25),(1.0,),'viga' if n==1 else 'yeso');esq or tabique(L,(w,1.25),(a,1.25),(),'viga' if n==1 else 'yeso')
    c();(n<3 or solo) and chimenea(L,-1.55,-b-.4,1.5,.8)
    if esq: # La faena, fuera: muela de afilar, tronzas y maderos.
        porche(L,q,y,a+.5,b+.35,n,[(a+.4,b+.25),(a+.4,y+.1)],(174,146,116));L.pieza(circ(1.55,1.85,.3),(150,146,150),.8,.05,.09);L.pieza(circ(1.55,1.85,.07),MADO,.95,.03,.03);viga(L,1.1,1.85,2.0,1.85,.09,MADO,.6);lenera(L,2.65,2.0,pi/2,5,.9);cajon(L,1.5,2.6,.46,.2,(110,104,112),n)
    else: mesa(L,1.5,2.05,1.2,.6,s=n+3);barril(L,2.45,b-.5,.26,(52,50,58))
    [tronco(L,1.55,-b+.25+i*.3,1.9,.15,.03,i+3) for i in range(2)];hiedra(L,-a,.8,1.5,pi/2,n+60);escalon(L,0,b+.14,1.5,.6);[L.pieza(rect(-1.9+i*.24,b+.3,.16,1.0-.1*i),(172,128,84),.35,.026,.04) for i in range(3)]
    if n>1 and not solo:
        x1=4.75;d=recinto(L,[(a,-1.2),(x1,-1.2),(x1,1.5),(4.0,1.5),(4.0,b-.1),(a,b-.1)],'losa' if n==2 else 'clara',t,(),[(x1,.4)],n+9,.5,abiertas=(5,));lenera(L,4.45,2.1,pi/2,3,.9);hogar(L,x1-.42,-.1,pi/2,1.4);estante(L,a+.95,-.84,1.5,s=8);mesa(L,a+.75,.55,.7,.9,s=9);cajon(L,a+.45,2.2,.5,0,(60,56,64));d()
    if n>2 and not solo:
        y0=-4.55;x1=1.9;d=recinto(L,[(-a,y0),(x1,y0),(x1,-b),(-a,-b)],'clara',t,(),[(-1.6,y0),(.6,y0)],n+12,.5,abiertas=(2,));m=(y0-b)/2
        L.pieza(rect(-2.2,m-.52,2.5,1.04,.12),(110,116,134),.8,.05,.12);[rueda_dentada(L,x,m+v_,r,k) for x,v_,r,k in ((-1.7,-.05,.36,(200,150,76)),(-1.08,.12,.26,(170,174,188)),(-.55,-.12,.32,(196,120,70)))];L.pieza(rect(.3,m-.1,.6,.2),(172,128,84),.6,.03,.04);L.pieza(circ(1.25,m,.42),(150,86,62),1.4,.045,.1);L.mancha(circ(1.25,m,.24),(40,32,38));L.luz(1.25,m,1.6,.7,(255,140,70));d()
def enfermeria(L,n,z=0,solo=False):
    a,b=MITAD[n];t=['','viga','yeso','piedra'][n];esq=n==1 or solo;y,p,q=1.3,-1.75,1.45
    # La sala de las camas, a lo ancho; abajo, la consulta, más estrecha, y un huertecillo de remedios a cada lado.
    c=recinto(L,[(-a,-b),(a,-b),(a,y),(q,y),(q,b),(p,b),(p,y),(-a,y)],'clara',t,[(-.5,None)]+([] if esq else [(a,.25)]),[(1.2-a,-b),(a-1.95,-b)],n+4,.48,[(p,y,q,b,'baldosa')])
    alfombra(L,-.5,-1.95,1.0,2.9,(176,58,56))
    for i in range(min(6,3+n)): x=-1 if i<3 else 1;lecho(L,x*(a-1.05),-b+.72+(i%3)*(1.12 if x<0 else 1.0),x*pi/2,1 if i%2 else 5,s=i+n)
    if n==1: [L.pieza(poli([(1.0+i*.42,-.35+.14*(i%2)),(1.42+i*.42,-.35+.14*((i+1)%2)),(1.42+i*.42,-.25+.14*((i+1)%2)),(1.0+i*.42,-.25+.14*(i%2))]),(232,226,214),1.2,.03,.03) for i in range(4)];mesa(L,2.0,.45,1.1,.7,(222,212,196),s=4)
    estante(L,0,-b+.3,1.3,s=11);mesa(L,.95,2.05,.6,1.0,(222,212,196),s=5);estante(L,p+.34,2.05,1.0,pi/2,s=12);cubo(L,-.95,b-.42)
    tabique(L,(p,y),(q,y),(1.25,),'viga' if n==1 else 'yeso');c()
    bancal(L,-a+.12,y+.4,p+a-.45,b-y-.45,'col',n+2);esq and bancal(L,q+.35,y+.4,a-q-.4,b-y-.45,'zanahoria',n+4)
    hiedra(L,a,-1.9,1.3,pi/2,n+70,(104,152,84));escalon(L,0,b+.14,1.5,.6,(206,198,186));[maceta(L,x,b+.5,.2,i+3) for i,x in enumerate((-1.15,1.15))]
    # La cruz, para reconocerla de lejos.
    L.pieza(rect(-.42,-.63,.84,.26,.02),(246,242,232),.09,.0,.0);L.pieza(rect(-.13,-.92,.26,.84,.02),(246,242,232),.09,.0,.0)
    if n>1 and not solo:
        x1=4.75;d=recinto(L,[(a,-1.2),(3.6,-1.2),(3.6,-1.9),(x1,-1.9),(x1,b-.1),(a,b-.1)],'baldosa',t,(),[(x1,-.9),(x1,1.0)],n+7,.5,abiertas=(5,));estante(L,4.18,-1.56,.8,s=21);mesa(L,x1-.42,.0,.6,1.9,(222,212,196),s=13);banera(L,a+.6,1.9);cubo(L,x1-.42,b-.6);d()
    if n>2 and not solo:
        y0=-4.55;x0=-1.6;d=recinto(L,[(x0,y0),(a,y0),(a,-b),(x0,-b)],'clara',t,(),[(-.9,y0),(1.2,y0)],n+17,.45,abiertas=(2,));m=(y0-b)/2;[cama(L,x,m-.02,0,5,.9,1.4,s=i) for i,x in enumerate((-1.0,.1))];mesa(L,1.95,m-.2,1.4,.8,(222,212,196),s=31);silla(L,1.9,m+.55);d()
def escuela(L,n,z=0,solo=False):
    a,b=MITAD[n];t=['','viga','yeso','piedra'][n];esq=n<3 or solo;w,y,v=1.5,-1.45,1.05
    # El aula, y a su lado el cuarto de jugar y leer. Arriba queda el patio de la campana; abajo, un porche.
    c=recinto(L,[(-a+.7,-b)]+([(w,-b),(w,y),(a,y)] if esq else [(a,-b)])+[(a,v),(w,v),(w,b),(-a,b),(-a,-b+.7)],(206,160,104),t,[(-.5,None)]+([] if n==1 or solo else [(a,-.1)]),[(-a,.9),(.6,b),(-1.7,b)],n+5,.6,[(w,y,a,v,(160,114,76))])
    pizarra(L,-.45,-b+.28,2.4);mesa(L,.85,-1.72,.95,.46,s=3);globo(L,1.1,-2.3);[L.pieza(rect(-2.5+i*.02,-1.75+i*.15,.36,.12),TELAS[i],.2+.1*i,.02,.02) for i in range(3)]
    for i,(x,u) in enumerate([(-1.4,-.55),(.6,-.55),(-1.4,1.2),(.6,1.2)]): pupitre(L,x+.02,u,i)
    estante(L,-a+.34,-.5,1.5,pi/2,s=8);estante(L,a-.7,v-.32,1.0,0,s=7);alfombra(L,w+.25,-.75,a-w-.5,.95,TELAS[3]);[L.pieza(rect(w+.4+i*.2,-.5+.12*(i%2),.15,.15,.02),TELAS[(i*3)%7],.24,.022,.03) for i in range(4)];barril(L,-a+.4,b-.4,.22,(80,140,170))
    tabique(L,(w,y),(w,v),(.9,),'viga' if n==1 else 'yeso')
    if esq: # El patio de la campana.
        losas(L,w+.2,-b-.05,a-w-.15,b-1.55,(170,162,154),.4,n);[poste(L,x,-2.35,.26,POSTE,1.9) for x in (w+.38,a-.12)];viga(L,w+.3,-2.35,a,-2.35,.14,tono(TRONCO,.9),2.0);L.pieza(circ((w+a)/2+.08,-2.3,.24),(204,154,74),1.8,.05,.09);L.pieza(circ((w+a)/2+.08,-2.3,.08),(120,84,46),1.9,.026,.03)
    c();porche(L,w+.18,v+.18,a,b+.05,n,[(a-.1,b-.05)],baranda=[(a-.1,v+.3,a-.1,b-.05)]);viga(L,w+.5,b-.55,a-.35,b-.55,.3,MADC,.45);maceta(L,w+.45,v+.5,.18,n+4)
    hiedra(L,-a,1.5,1.3,pi/2,n+80);escalon(L,0,b+.14,1.6,.6);L.pieza(circ(1.25,b+.5,.2),(206,166,76),1.2,.036,.08);poste(L,1.25,b+.5,.1,h=1.3)
    if n>1 and not solo:
        x1=4.75;d=recinto(L,[(a,-1.45),(3.3,-1.45),(3.3,-2.2),(x1,-2.2),(x1,b-.1),(a+.2,b-.1),(a+.2,v),(a,v)],(160,114,76),t,(),[(x1,-1.3),(x1,1.0)],n+8,.5,abiertas=(7,))
        for i in range(3): estante(L,a+1.2,-.95+i*1.0,1.2,s=30+i)
        silla(L,a+.95,2.1,.4);alfombra(L,a+.5,1.75,1.0,.75,TELAS[1]);d()
    if n>2 and not solo:
        y0=-4.55;x0=-1.5;d=recinto(L,[(x0,y0+.7),(x0+.7,y0),(a,y0),(a,-b),(x0,-b)],(150,108,74),t,(),[(.6,y0)],n+18,.5,abiertas=(3,));m=(y0-b)/2;L.pieza(circ(-.55,m,.62),(140,104,140),.1,.03,.05);L.pieza(circ(-.55,m,.3),(196,154,82),1.2,.045,.09)
        with L.en(-.65,m+.25,-.18): L.pieza(rect(-.1,-.13,1.25,.26,.05),(214,176,96),1.5,.036,.06);L.pieza(rect(1.05,-.17,.2,.34,.03),(150,116,66),1.55,.03,.04)
        mesa(L,1.4,m,1.2,.8,s=41);estante(L,2.1,y0+.34,1.3,s=42);globo(L,2.5,m+.35);d()
def torre(L,n,z=0):
    q=[0,2.0,2.3,2.6][n];t=n>2;k=(150,108,74)
    if t:
        for i in range(4):
            with L.en(0,0,i*pi/2): sillar(L,-q,-q,q,-q,.7,2.6);[L.pieza(rect(-q+.1+j*.72,-q-.36,.42,.42,.04),(188,180,178),3.1,.04,.07) for j in range(int(q*2/.72)+1)]
        losas(L,-q+.35,-q+.35,q*2-.7,q*2-.7,(150,144,146),.6,n);L.alto(rect(-q+.35,-q+.35,q*2-.7,q*2-.7),2.2)
    else:
        for x in (-1,1):
            for y in (-1,1): L.pieza(rect(x*q-.2+x*.12,y*q-.2+y*.12,.46,.46,.05),tono(POSTE,.8),1.4,.045,.07)
        tablas(L,-q,-q,q*2,q*2,k,.27,s=n,alto=2.2);L.tinta(rect(-q,-q,q*2,q*2),.05)
        for i in range(4):
            with L.en(0,0,i*pi/2):
                hueco=i==2
                for u0,u1 in (((-q,-.5),(.5,q)) if hueco else ((-q,q),)): L.pieza(rect(u0,-q-.08,u1-u0,.17),TRONCO,2.8,.04,.05)
        for x in (-q,0,q):
            for y in (-q,q):
                if not(x==0 and y>0): poste(L,x,y,.4,POSTE,3.0)
        if n==2: [L.pieza(suave([(x-.3,-q-.12),(x+.3,-q-.12),(x+.26,-q+.16),(x,-q+.24),(x-.26,-q+.16)]),TELAS[0 if i%2 else 1],2.95,.036,.06) for i,x in enumerate((-1.2,1.2))]
    b=L.base;L.base=2.2
    escalera(L,0,q+.62,1.0,1.3,0) if not t else L.pieza(rect(-.42,.6,.84,.84,.03),(64,52,54),.1,.05,.05)
    if t: [L.tinta(linea((-.36,.75+i*.2),(.36,.75+i*.2)),.05,240,(172,128,84)) for i in range(4)]
    L.pieza(circ(-q+.75,-q+.75,.34),(110,96,96),.7,.045,.08);fuego(L,-q+.75,-q+.75,.24);L.luz(-q+.75,-q+.75,3.0,.9,(255,160,80));cajon(L,q-.62,-q+.62,.5,.2);barril(L,q-.6,.15,.25)
    with L.en(-q+.55,.55,.2):
        L.pieza(rect(-.3,-.5,.12,1.1,.03),MADO,.9,.03,.03);[L.pieza(rect(-.2,-.42+i*.24,.72,.045),MADC,1.0,.016,.01) for i in range(4)];[L.pieza(poli([(.5,-.46+i*.24),(.72,-.4+i*.24),(.5,-.34+i*.24)]),(196,200,210),1.0,.018,.01) for i in range(4)]
    L.pieza(circ(.3,-.15,.3),(196,150,76),.9,.042,.1);L.pieza(circ(.3,-.15,.12),(236,200,120),1.0,.026,.04) # la campana
    L.base=b
def bancal(L,x,y,w,h,que,s=1):
    L.pieza(rect(x-.1,y-.1,w+.2,h+.2,.03),MADO,.28,.045,.06);L.pieza(rect(x,y,w,h),(98,72,52),.2,.022,.06);rr=np.random.default_rng(s);nx,ny=max(1,round(w/.52)),max(1,round(h/.52))
    for i in range(nx):
        for j in range(ny):
            u,v=x+(i+.5)*w/nx,y+(j+.5)*h/ny
            if que=='col': [L.pieza(circ(u+cos(g+i)*.11,v+sin(g+i)*.11,.13),tono((120,176,86),.8+.1*q),.4+.03*q,.024,.04) for q,g in enumerate((0,1.57,3.14,4.71))];L.pieza(circ(u,v,.11),(176,212,120),.55,.022,.04)
            elif que=='zanahoria': planta(L,u,v,.24,i*9+j,(92,158,70));L.pieza(circ(u,v,.07),(224,120,56),.4,.02,.02)
            elif que=='calabaza': planta(L,u,v,.27,i*7+j,(74,130,66));(L.pieza(circ(u+.05,v+.03,.17),(222,130,52),.45,.032,.06),[L.tinta(linea((u+.05,v-.1),(u+.05+q*.09,v+.15)),.018,150) for q in (-1,0,1)]) if (i+j)%2 else None
            else: planta(L,u,v,.27,i*5+j,(66,128,62));[L.pieza(circ(u+rr.uniform(-.15,.15),v+rr.uniform(-.15,.15),.06),(206,56,48),.6,.02,.02) for _ in range(3)]
def huerto(L,n,z=0,solo=False):
    a,b=2.95,2.65;suelo_de(L,-a,-b,a,b,'tierra',3);Q=['col','zanahoria','calabaza','tomate']
    for i,(x,y,w,h) in enumerate([(-2.65,-2.35,2.2,1.85),(.45,-2.35,2.2,1.85),(-2.65,.35,2.2,2.0),(.45,.35,2.2,2.0)]): bancal(L,x,y,w,h,Q[(i+n)%4],i+n*5)
    barril(L,0,0,.3,(70,130,160));cubo(L,.1,1.2);[L.pieza(rect(-.16,-1.6+i*.0,.06,1.0),MADC,.3,.02,.02) for i in (0,)];saco(L,0,-2.15,.22,(150,120,84),3)
    if n<3:
        cerca(L,[(-.7,b),(-a,b),(-a,-b),(a,-b),(a,b),(.7,b)],k=tono(VIGA,1.15))
        if n==2: # Un espantapájaros y dos bancales más al este.
            if not solo: bancal(L,3.5,-2.2,1.05,4.4,'tomate',30)
            L.pieza(rect(-.8,-.62,1.6,.1),MADC,1.2,.026,.03);L.pieza(suave([(-.35,-.8),(.35,-.8),(.28,-.2),(-.28,-.2)]),TELAS[0],1.25,.036,.08);L.pieza(circ(0,-.62,.26),(222,184,98),1.5,.036,.08)
    else: # El jardín de cristal.
        L.C.save();L.mancha(rect(-a,-b,a*2,b*2),(196,232,236),52);[L.mancha(poli([(x,-b),(x+.5,-b),(x-1.3,b),(x-1.8,b)]),(255,255,255),40) for x in (-1.2,.9,2.9)];L.C.restore()
        for i in range(7): x=-a+i*a/3;L.pieza(rect(x-.05,-b,.1,b*2),(226,236,232),.62,.026,.03)
        for y in (-b,0,b): L.pieza(rect(-a,y-.06,a*2,.12),(206,222,220),.66,.03,.04)
        for x in (-a,a):
            for y in (-b,0,b): L.pieza(rect(x-.18,y-.18,.36,.36,.04),(238,242,236),.8,.04,.06)
def calabozo(L,n=1,z=0):
    a,b=2.75,2.7;e=.75;c=recinto(L,[(-a,-b+e),(-a+e,-b),(a-e,-b),(a,-b+e),(a,b-e),(a-e,b),(-a+e,b),(-a,b-e)],'losa','piedra',[(-.5,None)],(),9,.18)
    for x in (-1.5,1.5): cama(L,x,-1.95,-pi/2 if x<0 else pi/2,6,s=3);cubo(L,x*.32,-1.2,.14,(70,80,86))
    for i in range(26): L.tinta(linea((L.r.uniform(-2.5,2.5),L.r.uniform(-2.4,-.9)),(L.r.uniform(-2.5,2.5),)*2) if False else (lambda u,v:linea((u,v),(u+L.r.uniform(-.25,.25),v+L.r.uniform(-.1,.1))))(L.r.uniform(-2.5,2.5),L.r.uniform(-1.5,-.95)),.035,230,(214,178,96))
    pared(L,(0,-b),(0,-.7),tipo='piedra');reja(L,-a+.2,-.7,-.2);reja(L,.2,-.7,a-.2);mesa(L,1.6,1.2,1.2,1.0,s=6);silla(L,1.6,2.1);pared_util(L,-a+.3,1.1,1.6,-pi/2,4);barril(L,-a+.55,b-.55,.28);vela(L,-1.2,.3);L.pieza(circ(-1.0,1.7,.17),(92,94,108),.3,.04,.05);L.tinta(suave([(-.85,1.7),(-.5,1.8),(-.3,1.5),(0,1.6)],False),.06,240,(110,114,130));c();escalon(L,0,b+.2,1.5,.5,(150,144,146))
def hoguera(L):
    corro(L,0,0,1.0)
    for i in range(6):
        g=i/6*2*pi+.35
        if i!=1: tronco(L,cos(g)*2.05,sin(g)*2.05,1.35,.19,g+pi/2,i+3)
def obra(L,k):
    """Un solar en obras, de 0 (recién trazado) a 3 (a falta de rematar)."""
    a,b=2.8,2.75;rr=L.r;L.mancha(suave([(cos(g)*(a+.55)*rr.uniform(.84,1.14),sin(g)*(b+.5)*rr.uniform(.84,1.14)) for g in np.arange(30)*.20944]),(150,124,92),205,.16)
    for _ in range(50): L.mancha(circ(rr.uniform(-a,a),rr.uniform(-b,b),rr.uniform(.02,.07)),(98,76,56),170)
    if k==0:
        [L.tinta(linea(p,q),.03,235,(232,214,170)) for p,q in (((-a,-b),(a,-b)),((a,-b),(a,b)),((a,b),(-a,b)),((-a,b),(-a,-b)))]
        for x in (-a,a):
            for y in (-b,b): poste(L,x,y,.18,h=.8)
        lenera(L,-1.2,.9,.1,4,1.8);tronco(L,.9,-1.2,2.6,.24,.2,3);tronco(L,1.0,-.65,2.6,.24,.16,5);cajon(L,1.7,1.5,.6,.2);saco(L,.9,1.7,s=2);cubo(L,-1.9,-1.5)
        L.pieza(rect(-.8,-1.95,1.0,.7),(236,226,200),.08,.02,.03);[L.tinta(linea((-.7,-1.8+i*.14),(.05,-1.8+i*.14)),.018,170,(70,110,150)) for i in range(4)]
        return
    f=[0,.55,1,1][k];tablas(L,-a,-b,a*2,b*2*f,(196,150,98),.26,s=k,alto=.1)
    for y in np.arange(-b+b*2*f,b,.62): tronco(L,0,y+.1,a*2,.12,0,int(y*9)+40)
    for i in range(3):
        for j in range(3):
            if (i!=1 or j!=1) and not (i==1 and j==2): poste(L,(i-1)*a,(j-1)*b,.28,VIGA,1.7)
    if k==1: lenera(L,.6,1.75,0,4,1.6);cajon(L,-1.9,1.9,.6,.3);pared_util(L,-1.2,-1.7,1.4,.2,3)
    else:
        muro(L,-a,-b,a,-b,yeso=False);muro(L,-a,-b,-a,b if k>2 else 0,yeso=False)
        if k>2: muro(L,a,-b,a,b,yeso=False);muro(L,-a,b,-.5,b,yeso=False);[L.pieza(rect(x-.08,-b,.16,b*2),MADC,1.75,.03,.05) for x in (-1.4,0,1.4)]
        mesa(L,-1.5,-1.4,1.7,.7,s=4,cosas=False);pared_util(L,-1.5,-2.3,1.4,0,6);lenera(L,1.7,1.9,0,3,1.3);cubo(L,1.9,.9);cajon(L,-2.1,1.9,.55,.2)
    andamio(L,k)
def andamio(L,k=3):
    """Tablones sobre postes, por el oeste y por el sur."""
    a,b=2.8,2.75
    if k>1:
        tablas(L,-a-.95,-b+.2,.62,b*2-.4,(206,164,108),.3,True,s=3,alto=1.2);L.tinta(rect(-a-.95,-b+.2,.62,b*2-.4),.04);[poste(L,x,y,.16,MADO,1.7) for x in (-a-.98,-a-.32) for y in (-b+.25,0,b-.25)];escalera(L,-a-.62,b+.35,.6,.9)
    if k>2: tablas(L,.7,b+.36,a-.6,.62,(206,164,108),.3,s=4,alto=1.2);L.tinta(rect(.7,b+.36,a-.6,.62),.04);[poste(L,x,y,.16,MADO,1.7) for x in (.75,a+.05) for y in (b+.38,b+.96)];cubo(L,1.4,b+.66)
def cuaja(L,desde,aire=0):
    """La nieve que cuaja en lo que pasa de esa altura: los muros sí, los cuartos no. Devuelve otra estampa, para ponerla encima."""
    S=L.S;z=L.z[...,0].astype(np.float32)/40;a=L.c[...,3]/255.;yy,xx=np.mgrid[0:L.H,0:L.W].astype(np.float32)/S-aire
    n=fbm(xx*1.15+3,yy*1.15,31,3);m=nd.gaussian_filter((z>desde).astype(np.float32)*a,S*.05)*paso(0,.07,n+.05*fbm(xx*5,yy*5,7,2)-np.where(z<desde+.25,.53,.40));m=paso(.35,.6,m)
    d=max(1,int(S*.06));l=np.zeros_like(m);l[:-d,d:]=m[d:,:-d];l=np.clip(m-l,0,1) # el borde de abajo, en sombra
    c=np.array([244,250,255])*(1-.20*nd.gaussian_filter(1-m,S*.05)[...,None]*1.6)*(1-.16*l[...,None]);borde=np.clip(nd.maximum_filter(m,3)-nd.minimum_filter(m,3),0,1)[...,None]*.45;c=c*(1-borde)+np.array([92,112,146])*borde
    o=np.zeros((L.H,L.W,4),np.uint8);o[...,:3]=np.clip(c,0,255);o[...,3]=m*255;return o
