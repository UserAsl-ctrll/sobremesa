"""Los sitios del valle, las plazas de las otras aldeas y las curiosidades. En casillas del pintor, alrededor de (0, 0)."""
from trastos import *
NIE=(242,247,252)
def rota(L,p,q,tipo='yeso',faltan=(),puertas=()):
    """Una pared a la que le faltan trozos: `faltan`, tramos (de, a) en tantos por uno. Donde falta, cascotes."""
    T=hypot(q[0]-p[0],q[1]-p[1]);en=lambda t:(p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t);u=0
    for a,b in list(faltan)+[(1,1)]:
        if a-u>.05: pared(L,en(u),en(a),tipo=tipo,puertas=[d*T-u*T for d in puertas if u<=d<a-.1])
        if b>a:
            for i in range(int((b-a)*T*2.2)): x,y=en(L.r.uniform(a,b));piedra(L,x+L.r.normal()*.3,y+L.r.normal()*.3,L.r.uniform(.1,.26),s=int(L.r.integers(99)),k=(170,162,156) if tipo!='viga' else (150,116,88),h=.35)
        u=b
def cascote(L,x,y,n=8,r=.8,k=(166,158,154)): [piedra(L,x+L.r.normal()*r*.5,y+L.r.normal()*r*.45,L.r.uniform(.1,.3),s=int(L.r.integers(99)),k=k,h=.3) for _ in range(n)]
def maleza(L,l): [(hojas(L,x,y,r,int(40*r+8)),hierbajo(L,x+.3,y+.4,int(x*7+y*3)%30,r=.5)) for x,y,r in l]
def roto(L,x,y,r):
    """Un agujero en el suelo, por donde ya crece la hierba."""
    p=suave([(x+cos(g)*r*L.r.uniform(.7,1.15),y+sin(g)*r*L.r.uniform(.7,1.1)) for g in np.arange(9)*.7]);L.pieza(p,(92,74,56),.02,.04,.12,.2,.6);hierbajo(L,x,y,int(L.r.integers(50)),r=r*.7);L.pieza(circ(x+r*.4,y-r*.2,.1),(150,142,138),.1,.02,.03)
def retrete(L,x,y,g=0):
    with L.en(x,y,g): L.pieza(rect(-.26,-.42,.52,.26,.05),(236,236,232),.8,.03,.05);L.pieza(suave([(-.22,-.12),(.22,-.12),(.24,.2),(0,.42),(-.24,.2)]),(236,236,232),.5,.032,.05);L.mancha(circ(0,.1,.12),(150,196,210))
def sofa(L,x,y,g=0,k=0,l=1.8):
    with L.en(x,y,g): t=TELAS[k];L.pieza(rect(-l/2,-.5,l,1.0,.14),tono(t,.85),.8,.05,.08);[L.pieza(rect(-l/2+.24+i*(l-.48)/2,-.2,(l-.48)/2-.03,.62,.1),tono(t,1.15),.5,.034,.08) for i in (0,1)];[L.pieza(rect(v*(l/2-.12)-.13,-.42,.26,.9,.1),tono(t,.95),.75,.036,.06) for v in (-1,1)]
def piso(L):
    a=4.0;suelo_de(L,-a,-a,a,a,(150,112,80),3);suelo_de(L,.6,-a,a,-.9,'baldosa',2);suelo_de(L,-a,.6,-.6,a,'clara',4)
    alfombra(L,1.0,.7,2.1,2.1,TELAS[1]);sofa(L,2.1,.45,0,0,2.2);mesa(L,2.05,1.75,1.1,.7,s=3);tele(L,2.1,3.35);estante(L,3.68,2.2,1.6,pi/2,s=2)
    encimera(L,2.3,-3.55,2.8,0,4,(190,190,186));encimera(L,3.6,-2.1,1.7,pi/2,6,(190,190,186));mesa(L,1.7,-1.9,1.3,1.0,s=8);[silla(L,x,y,g) for x,y,g in ((1.0,-1.9,1.57),(1.7,-1.15,3.3))]
    cama(L,-2.7,-2.4,0,4,1.5,2.2,s=3);estante(L,-1.0,-3.68,1.4,s=5);baul(L,-3.5,-.6,.3);banera(L,-3.35,2.7);retrete(L,-1.4,1.15);cubo(L,-1.1,3.3);roto(L,-.9,-1.2,.7)
    rota(L,(-a,-a),(a,-a),faltan=[(.36,.5)]);rota(L,(-a,-a),(-a,a),faltan=[(.55,.7)]);rota(L,(a,-a),(a,a),faltan=[(.62,.95)]);rota(L,(-a,a),(a,a),faltan=[(.72,.94)],puertas=[.48]);rota(L,(.6,-a),(.6,-.9),faltan=[(.6,1)]);rota(L,(-a,.6),(-.6,.6));rota(L,(-.6,.6),(-.6,a),puertas=[.4]);cascote(L,4.3,3.5,12);maleza(L,((-4.0,1.7,.8),(3.9,3.9,.9),(-.6,-4.1,.6),(-3.8,-4.0,.7)))
def tele(L,x,y,on=False):
    L.tinta(linea((x-.15,y-.3),(x-.6,y-1.0)),.05);L.tinta(linea((x+.15,y-.3),(x+.6,y-.95)),.05);L.pieza(rect(x-.72,y-.42,1.44,.84,.06),(146,100,66),.8,.045,.07);L.pieza(rect(x-.6,y-.3,.86,.6,.1),(140,196,212),.85,.03,.08);[L.mancha(rect(x-.55+L.r.uniform(0,.7),y-.26+L.r.uniform(0,.48),.09,.04),[(255,255,255),(56,84,108)][i%2]) for i in range(16)];L.pieza(circ(x+.48,y-.12,.08),ORO,.9,.02,.02)
def ruina(L):
    a,b=3.2,3.0;suelo_de(L,-a,-b,a,b,(158,116,78),9);suelo_de(L,-a,-b,-.1,-.2,(140,96,66),3);cama(L,-1.9,-1.6,0,3,1.4,2.1,s=2);estante(L,-.5,-2.68,.9,s=3);encimera(L,1.6,-2.6,2.4,0,3);mesa(L,1.6,-.7,1.4,.9,s=5);silla(L,1.6,.1,3.0);silla(L,2.8,1.6,2);sofa(L,-1.8,.9,0,2);alfombra(L,-2.6,1.5,1.7,1.0,TELAS[6]);roto(L,1.1,1.9,.75);barril(L,2.7,2.5,.26)
    tablas(L,-3.5,.9,1.5,2.3,(150,76,54),.3,s=7,alto=1.6);[L.tinta(suave([(-3.5+i*.3,.9+j*.33),(-3.35+i*.3,1.05+j*.33),(-3.2+i*.3,.9+j*.33)],False),.035,220) for i in range(5) for j in range(7)];L.tinta(poli([(-3.5,.9),(-2.0,.9),(-2.2,1.7),(-1.9,2.3),(-2.1,3.2),(-3.5,3.2)]),.05)
    rota(L,(-a,-b),(a,-b),faltan=[(.62,.74)]);rota(L,(-a,-b),(-a,b));rota(L,(a,-b),(a,b),faltan=[(.3,.62)]);rota(L,(-a,b),(a,b),faltan=[(.7,.95)],puertas=[.42]);rota(L,(-.1,-b),(-.1,-.2),faltan=[(.75,1)]);cascote(L,3.4,2.6,10);maleza(L,((-3.2,-2.9,.7),(3.2,-.4,.6),(2.6,3.1,.7)))
def garaje(L):
    a,b=2.9,2.7;suelo_de(L,-a,-b,a,b,'losa',4);[L.mancha(suave([(x+cos(g)*r,y+sin(g)*r*.7) for g in np.arange(8)*.785]),(38,34,40),110) for x,y,r in ((-.6,.4,.7),(.9,-.8,.35))]
    with L.en(-.7,.2,pi/2): auto(L,2.0,.95,(176,72,58),((-.62,-.42),(.18,.46)),(-.44,.2))
    pared_util(L,1.6,-2.45,2.2,0,2);mesa(L,2.1,-.6,.9,2.0,s=3);[rueda(L,2.2,1.3+i*.12,.8,.8) for i in range(2)];L.pieza(circ(2.2,1.45,.5),(48,44,50),.6,.05,.09);L.pieza(circ(2.2,1.45,.24),(120,116,124),.62,.03,.05);barril(L,-2.4,-2.2,.3,(60,56,64));cajon(L,-2.4,-1.4,.6,.1);rota(L,(-a,-b),(a,-b),'viga');rota(L,(-a,-b),(-a,b),'viga',[(.4,.55)]);rota(L,(a,-b),(a,b),'viga');pared(L,(-a,b),(-2.0,b),tipo='viga');pared(L,(1.2,b),(a,b),tipo='viga');maleza(L,((-2.9,.3,.6),(2.9,2.8,.6)))
def granero(L):
    a,b=3.5,3.6;suelo_de(L,-a,-b,a,b,'tierra',5);[L.tinta(linea((x,y),(x+L.r.uniform(-.3,.3),y+L.r.uniform(-.12,.12))),.04,220,(216,180,98)) for x,y in zip(L.r.uniform(-a,a,170),L.r.uniform(-b,b,170))]
    for x in (-1,1):
        for i in range(3): y=-2.3+i*1.9;viga(L,x*a,y+.95,x*1.3,y+.95,.16,MAD,1.1);viga(L,x*1.3,y-.8,x*1.3,y+.2,.16,MAD,1.1);(bestia(L,x*2.3,y,0 if x<0 else pi,[(226,214,196),(120,84,64),(200,150,110)][i],1.5,i) if i!=1 else [L.pieza(circ(x*2.4+u,y+v,.42),(222,184,96),.6,.045,.09) for u,v in ((-.4,0),(.45,.1),(0,-.35))])
    for i,(x,y) in enumerate(((-.5,-2.9),(.45,-2.85),(0,-2.3))): L.pieza(rect(x-.45,y-.3,.9,.6,.05),(222,184,96),.6+.3*(i>1),.045,.08);[L.tinta(linea((x-.45+u,y-.3),(x-.45+u,y+.3)),.03,170,(150,110,60)) for u in (.28,.62)]
    viga(L,.2,1.6,.5,3.1,.09,MADC,.6);barril(L,-.7,2.9,.28);rota(L,(-a,-b),(a,-b),'viga');rota(L,(-a,-b),(-a,b),'viga');rota(L,(a,-b),(a,b),'viga',[(.45,.6)]);pared(L,(-a,b),(-1,b),tipo='viga');pared(L,(1,b),(a,b),tipo='viga');[viga(L,-a,y,a,y,.17,(176,72,56),1.9) for y in (-1.8,0,1.8)];viga(L,0,-b,0,b,.22,(176,72,56),2.0);maleza(L,((-3.6,3.3,.6),(3.6,-3.4,.7)))
def silo(L): L.pieza(circ(0,0,2.2),(150,158,172),2.6,.07,.25);[L.tinta(linea((0,0),(cos(g)*2.15,sin(g)*2.15)),.035,170) for g in np.arange(12)*.5236];[L.tinta(circ(0,0,r),.03,130) for r in (.8,1.5)];L.pieza(circ(0,0,.45),(178,186,200),3.1,.045,.09);[L.mancha(suave([(x+cos(g)*.4,y+sin(g)*.3) for g in np.arange(8)*.785]),(146,84,52),120) for x,y in ((-1.1,.7),(.9,1.1),(1.2,-.6))];escalera(L,0,2.35,.5,.9);maleza(L,((-1.7,1.6,.6),))
def casita(L): cabana(L,2,1,True);bancal(L,-4.4,-.9,1.3,3.0,'col',4);cerca(L,[(-3.0,2.9),(-4.8,2.9),(-4.8,-1.4),(-3.0,-1.4)])
def gallinas(L): corral(L);[L.pieza(suave([(x-.3,y),(x-.1,y-.18),(x+.2,y-.12),(x+.34,y),(x+.2,y+.12),(x-.1,y+.18)]),k,.5,.034,.06) or L.pieza(circ(x+.3,y,.1),(214,70,58),.6,.02,.02) for x,y,k in ((-.8,.4,(244,238,226)),(.7,-.6,(186,116,70)),(.2,1.5,(244,238,226)))]
def hospital(L):
    a,x1=5.4,5.4;y0,y1,y2=-4.6,.6,4.6;suelo_de(L,-a,y0,a,y1,'clara',3);suelo_de(L,-2.6,y1,2.6,y2,'baldosa',4);suelo_de(L,2.2,y0,a,-1.4,'baldosa',8)
    for i in range(4): cama(L,-4.6+i*1.45,-3.5,0,5 if i%2 else 1,1.0,1.8,s=i);L.pieza(rect(-4.0+i*1.45,-4.4,.3,.3),(222,222,216),.5,.03,.04)
    for i in range(3): cama(L,-4.6+i*1.45,-.55,pi,1 if i%2 else 5,1.0,1.8,s=i+7)
    L.pieza(rect(3.2,-3.6,.95,1.9,.1),(160,200,206),.8,.05,.08);L.pieza(circ(4.5,-3.7,.4),(240,236,214),1.6,.04,.08);L.luz(3.7,-2.7,2.4,.6,(210,235,255));mesa(L,4.8,-2.2,.6,1.2,(214,218,222),s=3);estante(L,3.1,-4.35,1.3,s=5)
    mesa(L,0,2.0,2.6,.6,(214,206,192),s=6);silla(L,0,1.3);[silla(L,x,y,g) for x,y,g in ((-2.1,2.5,1.57),(-2.1,3.2,1.57),(2.1,2.5,-1.57))];maceta(L,2.1,4.1,.24,3);estante(L,-2.35,1.3,1.0,pi/2,s=9);[L.pieza(q,(200,54,52),.06,0,0) for q in (rect(-.24,2.7,.48,1.5),rect(-.75,3.2,1.5,.48))]
    roto(L,4.2,-.2,1.0);cascote(L,4.7,.1,16,1.1);rota(L,(-a,y0),(a,y0),faltan=[(.52,.6)]);rota(L,(-a,y0),(-a,y1));rota(L,(a,y0),(a,y1),faltan=[(.58,1)]);rota(L,(-a,y1),(-2.6,y1));rota(L,(2.6,y1),(a,y1),faltan=[(.35,1)]);rota(L,(-2.6,y1),(-2.6,y2),faltan=[(.6,.75)]);rota(L,(2.6,y1),(2.6,y2));rota(L,(-2.6,y2),(2.6,y2),puertas=[.4]);rota(L,(2.2,y0),(2.2,-1.4),faltan=[(.7,.9)]);rota(L,(2.2,-1.4),(a,-1.4),puertas=[.3]);maleza(L,((-5.4,-.4,.9),(5.4,.8,.9),(-2.7,4.4,.7),(1.0,-4.7,.6),(-5.2,-4.6,.7)))
def farmacia(L):
    a,b=2.9,2.5;suelo_de(L,-a,-b,a,b,'clara',5);[estante(L,x,y,1.7,0,s=i+2) for i,(x,y) in enumerate(((-1.7,-1.0),(.3,-1.0),(-1.7,.3),(.3,.3)))];estante(L,-1.2,-b+.3,2.6,s=9);mesa(L,2.1,.2,.6,2.0,(214,206,192),s=4);[L.pieza(q,(62,150,90),.05,0,0) for q in (rect(-.2,1.0,.4,1.2),rect(-.6,1.4,1.2,.4))];rota(L,(-a,-b),(a,-b));rota(L,(-a,-b),(-a,b),faltan=[(.6,.8)]);rota(L,(a,-b),(a,b));rota(L,(-a,b),(a,b),puertas=[.4],faltan=[(.7,.85)]);cascote(L,1.4,b+.3,8);toldo(L,0,b+.6,4.6,(62,150,90));maleza(L,((-2.9,1.2,.6),(2.9,-2.4,.6)))
def toldo(L,x,y,w,k):
    n=int(w/.45);p=rect(x-w/2,y-.42,w,.95);L.pieza(p,(240,230,212),1.3,.05,.1);[L.mancha(rect(x-w/2+i*w/n,y-.4,w/n,.9),k) for i in range(0,n,2)];L.tinta(p,.05);L.tinta(linea((x-w/2,y+.3),(x+w/2,y+.3)),.02,110)
def tiendita(L):
    a,b=2.9,2.4;suelo_de(L,-a,-b,a,b,(160,120,84),5);[estante(L,x,y,1.5,0,s=i+12) for i,(x,y) in enumerate(((-1.8,-.8),(0,-.8),(1.8,-.8)))];encimera(L,-.6,-b+.4,3.4,0,5);mesa(L,2.0,.9,1.4,.6,s=4);[cajon(L,-2.3+i*.72,1.0+.1*(i%2),.62,.05*i,[(196,64,50),(208,168,74),(116,150,68)][i],i) for i in range(3)];saco(L,2.4,-1.9,s=3);rota(L,(-a,-b),(a,-b),'viga');rota(L,(-a,-b),(-a,b),'viga');rota(L,(a,-b),(a,b),'viga',[(.3,.5)]);rota(L,(-a,b),(a,b),'viga',puertas=[.42]);toldo(L,0,b+.6,5.2,(196,58,52));[cajon(L,-2.2+i*.7,b+1.5,.6,.1*i,[(208,168,74),(116,150,68),(206,116,56)][i],i+4) for i in range(3)];maleza(L,((2.9,-2.2,.6),))
def biblioteca(L):
    a,y0,y1=4.8,-4.2,2.8;suelo_de(L,-a,y0,a,y1,(140,98,68),6);L.pieza(circ(0,-.6,2.0),(182,170,154),.06,.05,.1);L.pieza(circ(0,-.6,1.55),(206,196,180),.07,.03,.1);l=[(cos(i*pi/8-pi/2)*(1.4 if i%4==0 else .9 if i%2==0 else .45),-.6+sin(i*pi/8-pi/2)*(1.4 if i%4==0 else .9 if i%2==0 else .45)) for i in range(16)];L.pieza(poli(l),(84,150,136),.08,.03,.04)
    for x in (-1,1): [estante(L,x*(2.6+i*.95),-2.6,2.4,pi/2,s=i*3+x+4) for i in range(3)];[estante(L,x*(2.6+i*.95),1.0,2.2,pi/2,s=i*5+x+14) for i in range(3)]
    mesa(L,0,-3.3,2.4,.8,s=5);[silla(L,x,-2.6,3.1) for x in (-.6,.6)];L.pieza(circ(0,-.6,.42),(196,150,76),.9,.045,.1);globo(L,0,-.6);mesa(L,0,2.0,1.7,.7,s=8);vela(L,.5,2.0);roto(L,3.2,-.6,.6);[L.pieza(rect(L.r.uniform(-4,4),L.r.uniform(-1.2,.2),.34,.24,.02),TELAS[i%7],.1,.024,.02) for i in range(9)]
    rota(L,(-a,y0),(a,y0),'piedra',[(.72,.82)]);rota(L,(-a,y0),(-a,y1),'piedra');rota(L,(a,y0),(a,y1),'piedra',[(.44,.6)]);pared(L,(-a,y1),(-.7,y1),tipo='piedra');pared(L,(.7,y1),(a,y1),tipo='piedra');[L.pieza(rect(-3.4-i*.16,y1+.35+i*.36,6.8+i*.32,.38),tono((200,192,180),1-.06*i),.4-.1*i,.036,.05) for i in range(4)];[(L.pieza(rect(x-.36,y1+.3,.72,.72,.04),(214,206,194),1.6,.045,.07),L.pieza(circ(x,y1+.66,.28),(234,226,212),2.4,.045,.1)) for x in (-3,-1.6,1.6,3)];maleza(L,((-4.8,-.8,.9),(4.7,-3.9,.9),(4.9,-.6,.6),(-3.2,4.0,.6)))
def quiosco(L):
    L.pieza(poli([(cos(i*pi/4+.39)*1.9,sin(i*pi/4+.39)*1.9) for i in range(8)]),(92,148,108),1.2,.06,.14);[L.tinta(linea((0,0),(cos(i*pi/4+.39)*1.85,sin(i*pi/4+.39)*1.85)),.045,220) for i in range(8)];L.pieza(circ(0,0,.4),ORO,1.6,.045,.09);[L.pieza(rect(-1.4+i*.72,2.0,.62,.45,.02),TELAS[i],.3,.03,.03) for i in range(4)];[L.tinta(linea((-1.3+i*.72,2.15),(-.95+i*.72,2.15)),.03,200,(240,234,220)) for i in range(4)];maleza(L,((-1.7,-.8,.5),))
def estatua(L):
    L.pieza(circ(0,0,1.9),(150,144,152),.3,.06,.12);losas(L,-1.2,-1.2,2.4,2.4,(168,162,168),.5,3);L.pieza(circ(0,0,1.15),(186,180,186),.8,.055,.12);b=(96,152,132);L.pieza(suave([(-.7,-.2),(0,-.42),(.7,-.2),(.6,.35),(0,.5),(-.6,.35)]),b,1.7,.05,.12);L.pieza(rect(-.44,.2,.88,.55,.04),tono(b,1.2),1.8,.036,.05);L.tinta(linea((0,.22),(0,.74)),.03);L.pieza(circ(0,-.06,.32),tono(b,1.1),2.2,.045,.1);maleza(L,((-1.4,1.1,.5),));[L.pieza(suave([(x,y),(x+.2,y-.12),(x+.34,y),(x+.2,y+.1)]),(150,152,166),.4,.024,.04) for x,y in ((1.2,1.2),(.7,1.6))]
def barracon(L):
    a,b=3.8,2.6;suelo_de(L,-a,-b,a,b,(126,112,84),4);[cama(L,-3.1+i*1.25,-1.6,0,2 if i%2 else 6,.95,1.7,s=i) for i in range(6)];[cama(L,-3.1+i*1.25,1.55,pi,2,.95,1.7,s=i+9) for i in range(2)];[baul(L,-3.1+i*1.25,-.4,0,(98,108,70)) for i in range(6)]
    mesa(L,1.6,1.3,2.0,.9,s=5);[taburete(L,x,y) for x,y in ((1.1,2.0),(2.1,2.0),(1.6,.6))];[L.pieza(rect(3.35,.6+i*.3,.12,.9),(120,96,74),.9,.02,.02) for i in range(3)];rota(L,(-a,-b),(a,-b),'viga',[(.3,.38)]);rota(L,(-a,-b),(-a,b),'viga');rota(L,(a,-b),(a,b),'viga');rota(L,(-a,b),(a,b),'viga',[(.86,.97)],puertas=[.44]);[saco(L,-1.6+i*.5,b+.6,.3,(158,150,110),i) for i in range(2)];[saco(L,1.7+i*.5,b+.6,.3,(158,150,110),i+3) for i in range(3)];maleza(L,((-3.8,1.6,.6),(3.8,-2.5,.6)))
def iglu(L):
    n=(226,238,246);L.pieza(suave([(-.9,1.3),(.9,1.3),(.8,3.4),(.4,3.7),(-.4,3.7),(-.8,3.4)]),n,.9,.055,.16,.3,.5);L.pieza(suave([(-.45,3.2),(.45,3.2),(.4,3.75),(-.4,3.75)]),(56,72,98),.4,.04,.06);L.pieza(circ(0,0,2.5),n,1.4,.06,.3,.3,.5);[L.tinta(circ(.15,-.15,r),.04,150,(120,150,178)) for r in (.8,1.6)]
    for j,(r0,r1,m) in enumerate(((.8,1.6,8),(1.6,2.45,12))): [L.tinta(linea((.15+cos(i/m*2*pi+j)*r0,-.15+sin(i/m*2*pi+j)*r0),(.12+cos(i/m*2*pi+j)*r1,-.12+sin(i/m*2*pi+j)*r1)),.04,150,(120,150,178)) for i in range(m)]
    L.luz(0,3.6,1.6,.8);viga(L,2.8,-.8,3.1,1.6,.08,MADC,.5);[L.pieza(suave([(x-.3,y),(x,y-.13),(x+.25,y),(x+.42,y-.12),(x+.42,y+.12),(x+.25,y),(x,y+.13)]),(132,170,192),.2,.03,.04) for x,y in ((-2.9,1.8),(-3.1,2.3))]
def focas(L):
    [pena(L,x,y,.55,.45,s=i,h=.5) for i,(x,y) in enumerate(((-2.5,-1.6),(2.4,-1.9),(2.8,1.6),(-2.5,2.0),(0,-2.6)))]
    for i,(x,y,g) in enumerate(((-1.0,-.6,.4),(1.2,.4,2.6),(-.2,1.8,-.3))):
        k=[(120,132,154),(98,108,132),(178,186,200)][i]
        with L.en(x,y,g):
            for v in (-1,1): L.pieza(suave([(.1,v*.45),(.5,v*.85),(.2,v*.95),(-.05,v*.6)]),tono(k,.8),.25,.034,.05);L.pieza(suave([(-1.4,v*.05),(-1.9,v*.4),(-1.6,v*.5),(-1.25,v*.2)]),tono(k,.8),.25,.034,.05)
            L.pieza(suave([(-1.6,0),(-.8,-.42),(.3,-.62),(1.1,-.38),(1.45,0),(1.1,.38),(.3,.62),(-.8,.42)]),k,.55,.05,.18);[L.mancha(circ(L.r.uniform(-.8,.4),L.r.uniform(-.3,.3),.06),tono(k,.7),160) for _ in range(6)];L.pieza(circ(1.42,0,.09),(36,32,40),.6,.02,.02);[L.pieza(circ(1.1,v*.2,.06),(30,26,34),.7,.01,.01) for v in (-1,1)]
def cueva(L):
    L.pieza(suave([(-1.6,.4),(-1.3,-.9),(0,-1.4),(1.3,-.9),(1.6,.4),(1.2,2.4),(-1.2,2.4)]),(34,28,42),.02,.06,.2,0,.8)
    for i in range(13):
        g=i/13*2*pi
        if abs(g-pi/2)<.5: continue
        pena(L,cos(g)*2.7,sin(g)*2.5,1.25*L.r.uniform(.85,1.2),1.1*L.r.uniform(.85,1.2),s=i+3,h=1.3)
    for i in range(5): g=i/5*2*pi+pi;pena(L,cos(g)*1.5,-1.0+sin(g)*.7,1.1,.9,s=i+30,h=1.6)
    [L.pieza(circ(x,1.2,.1),(255,214,80),.1,.03,.02) for x in (-.3,.25)];[L.pieza(rect(x,y,.5,.1,.05),(232,224,208),.15,.024,.02) for x,y in ((.6,2.6),(-1.1,2.8))];hierbajo(L,-2.2,3.0,4)
def varada(L):
    with L.en(0,0,.5): bote(L,(92,140,160));L.mancha(suave([(.3,.2),(.9,.1),(1.0,.55),(.4,.6)]),(36,28,34));L.tinta(suave([(.3,.2),(.9,.1),(1.0,.55),(.4,.6)]),.04)
    [viga(L,x,y,x+cos(g)*1.4,y+sin(g)*1.4,.24,MADO,.2) for x,y,g in ((2.0,1.8,.8),(-3.0,1.8,-.4),(-2.2,-1.9,.2))];L.pieza(poli([(-3.0,-.9),(-2.7,-1.1),(-2.4,-.8),(-2.7,-.6)]),(206,90,66),.2,.03,.04);hierbajo(L,2.6,-1.2,3)
def secadero(L):
    for y in (-1.6,0,1.6):
        [L.pieza(circ(x,y,.18),MADC,1.6,.04,.06) for x in (-2.2,2.2)];cabo(L,[(-2.2,y),(0,y+.08),(2.2,y)],.035)
        for k in range(6): x=-1.75+k*.7;L.pieza(suave([(x,y),(x+.17,y+.3),(x+.05,y+.75),(x+.2,y+1.0),(x-.2,y+1.0),(x-.05,y+.75),(x-.17,y+.3)]),[(146,184,204),(214,156,112)][k%2],1.1,.034,.06)
def faro(L):
    [pena(L,cos(g)*2.9,sin(g)*2.8,.8,.7,s=int(g*9),h=.5) for g in (.3,1.0,2.4,3.2,4.0,5.2)];L.pieza(circ(0,0,2.7),(176,170,174),.6,.07,.16)
    for i in range(18): g=i/18*2*pi;piedra(L,cos(g)*2.45,sin(g)*2.45,.42,.32,s=i,k=(186,180,184),h=.8)
    for i,(r,k) in enumerate(((2.05,(196,58,52)),(1.7,(240,232,218)),(1.38,(196,58,52)))): L.pieza(circ(0,0,r),k,2+i*1.2,.055,.14)
    L.pieza(circ(0,0,1.15),(84,88,104),5.0,.05,.08);[L.pieza(circ(cos(g)*1.05,sin(g)*1.05,.06),(220,214,206),5.2,.02,.02) for g in np.arange(14)*.4488];L.pieza(circ(0,0,.8),(255,232,150),5.4,.05,.1);[L.tinta(linea((cos(g)*.3,sin(g)*.3),(cos(g)*.8,sin(g)*.8)),.05) for g in np.arange(8)*.785];L.pieza(circ(0,0,.36),(150,60,58),6.0,.045,.08);L.luz(0,0,4.5,.8,(255,230,150));escalon(L,0,2.5,1.1,.8);bote_=None
# ---- Las plazas: se sabe quién manda por lo que hay en medio.
def plaza_democracia(L):
    L.pieza(circ(0,0,2.6),(150,142,146),.05,.05,.1);L.C.save();L.C.clipPath(circ(0,0,2.5));L.Z.save();L.Z.clipPath(circ(0,0,2.5));losas(L,-2.6,-2.6,5.2,5.2,(150,142,146),.55,4);L.C.restore();L.Z.restore()
    for i in range(8):
        g=i/8*2*pi+.39
        with L.en(cos(g)*3.3,sin(g)*3.3,g): tablas(L,-.28,-.95,.56,1.9,(176,128,82),.28,True,s=i,alto=.5);L.tinta(rect(-.28,-.95,.56,1.9),.045)
    L.pieza(rect(-.75,-.6,1.5,1.2,.05),(72,116,164),1.0,.05,.1);L.pieza(rect(-.36,-.07,.72,.14),(30,28,36),1.05,.02,.02);L.pieza(rect(-.2,-.42,.4,.4),(246,242,230),1.2,.026,.02);L.tinta(linea((-.1,-.28),(-.02,-.18),(.12,-.34)),.04,255,(70,140,84))
def plaza_dictadura(L):
    losas(L,-2.7,-2.3,5.4,4.6,(154,148,158),.6,3);L.tinta(rect(-2.7,-2.3,5.4,4.6),.055);L.pieza(rect(-1.9,-1.4,3.8,2.8,.05),(186,180,186),.8,.06,.12);L.pieza(rect(-1.6,-1.1,3.2,2.2,.05),(204,198,204),1.0,.04,.08);b=(192,138,62)
    [L.pieza(suave([(x-.35,y-.12),(x+.35,y-.14),(x+.4,y+.1),(x-.3,y+.14)]),tono(b,.75),1.1,.034,.05) for x,y in ((1.0,.5),(.7,-.55),(-.9,.52),(-1.0,-.5))];L.pieza(suave([(-1.4,0),(-1.1,-.5),(0,-.56),(.9,-.42),(1.4,-.2),(1.85,-.16),(1.95,0),(1.85,.16),(1.4,.2),(.9,.42),(0,.56),(-1.1,.5)]),b,1.8,.055,.16);L.tinta(suave([(-1.35,0),(-1.9,.2),(-2.1,-.1)],False),.12,255,tono(b,.7));L.pieza(suave([(-.4,-.5),(.15,-.55),(.25,0),(.15,.55),(-.4,.5),(-.5,0)]),tono(b,1.15),2.4,.045,.09);viga(L,.1,-.4,1.2,-1.2,.1,tono(b,1.2),2.6);L.pieza(circ(-.05,0,.32),tono(b,1.3),2.9,.045,.09)
    [(L.pieza(circ(x,y,.2),MADO,1.2,.04,.06),L.pieza(suave([(x+.1,y-.1),(x+.9,y-.2),(x+.8,y+.4),(x+.1,y+.35)]),(176,48,46),2.0,.04,.08)) for x,y in ((-2.4,-2.0),(2.0,-2.0),(-2.4,1.9),(2.0,1.9))]
def plaza_comunismo(L):
    L.mancha(circ(0,0,2.9),(58,46,46),150,.2);[viga(L,cos(g)*2.7,sin(g)*2.7,cos(g)*1.7,sin(g)*1.7,.3,MADO,.3) for g in np.arange(9)*.698];L.pieza(circ(0,0,2.2),(84,88,106),1.3,.07,.22);L.pieza(circ(0,0,1.8),(204,122,54),1.0,.05,.2);[L.pieza(circ(cos(i*2.4)*.32*sqrt(i+.5),sin(i*2.4)*.32*sqrt(i+.5),.17),[(222,96,58),(134,180,72),(238,206,130),(206,166,110)][i%4],1.06,.028,.05) for i in range(16)]
    viga(L,.3,.1,2.9,-1.7,.18,MADC,1.7);[(L.pieza(circ(x,y,.3),(226,216,198),.3,.036,.05),L.pieza(circ(x,y,.19),(204,122,54) if i%2 else (180,170,156),.26,.02,.04)) for i,(x,y) in enumerate(((-2.9,1.5),(-2.2,2.5),(2.5,2.2),(3.2,.9),(-3.3,-.5),(.4,3.2)))];[tronco(L,cos(g)*3.9,sin(g)*3.9,1.6,.22,g+pi/2,int(g*5)) for g in (.9,2.2,3.7,5.3)]
def arcos(L): [None for x in (-2.2,0,2.2) if [L.C.save(),L.Z.save(),L.C.translate(x,-1.3),L.Z.translate(x,-1.3),diana(L),L.C.restore(),L.Z.restore()] is None];barril(L,-1.3,1.6,.34);[L.pieza(rect(-1.45+i*.08,.9,.04,.7),MADC,.9,.012,.01) for i in range(5)];lenera(L,1.4,1.6,0,3,1.4);cerca(L,[(-3.2,2.3),(3.2,2.3)])
def tiendas(L):
    for x,y,g,z in ((-2.7,-1.7,-.15,0),(2.7,-1.3,.2,1),(-2.6,3.1,.1,2)):
        with L.en(x,y,g): tienda_de(L,z)
    x,y=1.9,3.1;fuego(L,x,y,.5);corro(L,x,y,.8);[tronco(L,x+cos(g)*1.6,y+sin(g)*1.6,1.1,.18,g+pi/2,i) for i,g in enumerate((.1,1.5,2.7))];cajon(L,3.5,4.3,.7,.2,None,3);barril(L,3.0,1.75,.3)
def puesto(L,k,q):
    mesa(L,0,-.1,3.4,1.0,cosas=False,s=3);[cajon(L,-1.3+i*.85,-.1,.72,.05*i,t,i) for i,t in enumerate(q)];[poste(L,x,y,.2,h=1.9) for x in (-1.9,1.9) for y in (-1.6,.5)];toldo(L,0,-1.15,4.1,k);[cajon(L,-1.2+i*1.2,1.4,.8,.1*(i-1),q[i],i+5) for i in range(3)];saco(L,2.2,1.4,s=2)
# ---- Las curiosidades
def pinguino(L,b=True):
    n=(48,52,68);[L.pieza(suave([(x-.18,.5),(x+.18,.5),(x+.2,.8),(x-.2,.8)]),(232,160,62),.1,.03,.03) for x in (-.24,.24)];[L.pieza(suave([(v*.4,-.25),(v*.7,.1),(v*.62,.5),(v*.42,.3)]),n,.5,.036,.06) for v in (-1,1)];L.pieza(suave([(0,-.6),(.5,-.3),(.55,.3),(.3,.66),(-.3,.66),(-.55,.3),(-.5,-.3)]),n,.8,.05,.12);L.pieza(suave([(0,-.2),(.32,0),(.34,.35),(0,.58),(-.34,.35),(-.32,0)]),(244,240,230),.85,.0,.08);(L.pieza(rect(-.48,-.14,.96,.22,.1),(196,56,52),.95,.034,.05),L.pieza(rect(.12,.0,.2,.5,.05),(196,56,52),.95,.03,.05)) if b else None
    L.pieza(circ(0,-.36,.4),n,1.2,.045,.1);L.pieza(suave([(-.28,-.3),(0,-.38),(.28,-.3),(.2,-.06),(-.2,-.06)]),(244,240,230),1.25,.0,.05);[L.pieza(circ(v*.14,-.26,.05),(26,22,30),1.3,.01,.01) for v in (-1,1)];L.pieza(poli([(-.1,-.16),(.1,-.16),(0,.04)]),(232,160,62),1.35,.026,.03)
def maleta(L): L.pieza(rect(-.42,-.32,.84,.64,.1),(150,100,64),.5,.045,.08);L.tinta(suave([(-.15,-.34),(0,-.52),(.15,-.34)],False),.06);[L.pieza(rect(x,-.32,.07,.64),(96,66,48),.52,.014,.01) for x in (-.26,.2)]
def hoyo(L,dentro):
    L.pieza(suave([(cos(g)*1.1*L.r.uniform(.9,1.1),sin(g)*.86*L.r.uniform(.9,1.1)) for g in np.arange(11)*.571]),(126,96,70),.2,.05,.14);L.pieza(suave([(cos(g)*.72,sin(g)*.54) for g in np.arange(9)*.698]),(38,30,36),.02,.04,.12,0,.6);[L.pieza(circ(cos(g)*1.05,sin(g)*.85,.1),(150,118,88),.25,.024,.03) for g in (.4,1.4,2.7,4.1)]
    if dentro: [(L.pieza(suave([(v*.12,-.1),(v*.36,-.5),(v*.3,-1.1),(v*.12,-.8)]),(230,222,208),1.2,.04,.06),L.mancha(suave([(v*.17,-.3),(v*.29,-.55),(v*.25,-.92),(v*.17,-.7)]),(224,164,172))) for v in (-1,1)];L.pieza(circ(0,0,.44),(230,222,208),1.0,.045,.1);[L.pieza(circ(v*.17,-.04,.065),(30,26,34),1.1,.01,.01) for v in (-1,1)];L.pieza(circ(0,.13,.06),(214,136,156),1.1,.016,.02)
def cartel(L): viga(L,0,-.1,0,1.0,.17,MADO,.8);tablas(L,-1.0,-.6,2.0,.95,(196,152,100),.32,s=5,alto=1.0);L.tinta(rect(-1.0,-.6,2.0,.95),.045);[L.tinta(linea((-w,y),(w,y)),.07,240) for y,w in ((-.3,.7),(.05,.45))]
def yeti(L):
    n=(236,242,248)
    def pelo(x,y,r,h,s): o,z=copa(L,r,[n,(206,220,234),(162,184,208),(108,132,164)],s);L.imagen(o,z*.3+h,x-r*1.3,y-r*1.3,r*2.6,r*2.6)
    pelo(-1.25,1.0,.55,.3,2);pelo(1.25,1.0,.55,.3,3);pelo(0,.3,1.6,.6,4);pelo(0,-.35,1.0,1.4,6);L.pieza(suave([(-.6,-.3),(0,-.6),(.6,-.3),(.5,.35),(0,.55),(-.5,.35)]),(150,180,204),2.0,.045,.1);[L.pieza(circ(v*.22,-.14,.09),(28,26,36),2.1,.01,.01) for v in (-1,1)];L.tinta(suave([(-.2,.22),(0,.12),(.2,.22)],False),.06);L.pieza(suave([(-.95,-.8),(0,-1.25),(.95,-.8),(.85,-.45),(0,-.75),(-.85,-.45)]),(216,170,76),2.2,.05,.1);viga(L,1.1,1.1,3.4,2.3,.1,MADC,1.0)
def hielo(L): p=rect(-1.5,-1.5,3,3,.25);L.pieza(p,(150,200,216),1.4,.07,.2,.7,.4);[L.mancha(poli([(-1.3+u,1.3),(-1.0+u,1.3),(1.2+u,-1.3),(.9+u,-1.3)]),(244,252,255),120,.05) for u in (-.4,.5)];[L.tinta(linea(*w),.03,170,(230,246,252)) for w in (((-1.2,-.4),(-.6,-.8),(-.4,-1.3)),((.7,1.3),(.9,.7),(1.4,.5)))]
def semaforo(L,pasa):
    L.pieza(circ(0,1.6,.32),(110,112,126),.2,.045,.07);viga(L,0,.4,0,1.7,.17,HIERRO,1.0);L.pieza(rect(-.48,-1.4,.96,2.1,.18),(62,64,80),1.8,.055,.1)
    for y,k,va in ((-.95,(242,72,60),not pasa),(-.35,(250,200,80),False),(.25,(86,206,110),pasa)): L.pieza(circ(0,y,.24),k if va else tono(k,.3),1.9,.036,.05);(L.luz(0,y,1.6,1.0,k) if va else None)
def ovni(L):
    L.pieza(circ(0,0,2.1),(154,162,186),2.5,.07,.3);L.pieza(circ(0,0,1.5),(178,186,206),2.8,.04,.16);[L.pieza(circ(cos(g)*1.78,sin(g)*1.78,.17),(255,226,90),2.9,.034,.05) for g in np.arange(12)*.5236];L.pieza(circ(0,0,.95),(140,222,228),3.4,.055,.22,.8,.4);L.mancha(suave([(.1,-.7),(.6,-.4),(.5,-.1),(.15,-.4)]),(255,255,255),170);L.pieza(circ(-.15,.15,.3),(120,190,110),3.45,.03,.06)
def esquis(L):
    L.pieza(suave([(cos(g)*1.1*L.r.uniform(.85,1.1),sin(g)*.95*L.r.uniform(.85,1.1)) for g in np.arange(11)*.571]),(228,238,246),.5,.05,.2,.2,.4)
    for x,g in ((-.28,-.15),(.28,.2)):
        with L.en(x,0,g): L.pieza(suave([(-.13,.1),(-.13,-2.0),(0,-2.35),(.13,-2.0),(.13,.1)]),(70,116,168),1.2,.04,.06);L.pieza(rect(-.18,-.75,.36,.6,.08),(62,64,80),1.35,.034,.05)
def angel(L):
    for x,k in ((-2.8,1.1),(2.0,2.5)): p=suave([(x+u*k,v*k) for u,v in ((0,-.75),(.24,-.5),(.2,-.25),(.8,-.45),(1.0,0),(.75,.3),(.3,.15),(.5,.95),(0,1.05),(-.5,.95),(-.3,.15),(-.75,.3),(-1.0,0),(-.8,-.45),(-.2,-.25),(-.24,-.5))]);L.pieza(p,(196,212,230),.02,.03,.2,.1,.5)
def globo_(L):
    r=6.0
    for i in range(12): p=skia.Path();p.moveTo(0,0);p.arcTo(skia.Rect.MakeLTRB(-r,-r,r,r),i*30,30.4,False);p.close();L.mancha(p,[(204,70,58),(240,230,212)][i%2]);L.tinta(p,.05,150)
    L.alto(circ(0,0,r),3);[L.tinta(circ(0,0,q),.05,90) for q in (2.4,4.4)]
    P=skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeRadial((2.0,-2.4),8.6,[col((255,250,235),120),col((255,255,255),0),col((30,14,34),190)],[0,.42,1]));L.C.drawCircle(0,0,r,P);L.tinta(circ(0,0,r),.1);L.pieza(rect(1.4,.4,1.7,1.5,.1),TELAS[1],3.1,.05,.08);L.tinta(rect(1.5,.5,1.5,1.3,.08),.03,220,(240,226,190));L.pieza(circ(0,0,.7),ORO,3.2,.07,.14)
def nessie(L):
    k=(92,158,116);[L.pieza(circ(x,y,r),k,.6,.07,.2) for x,y,r in ((-3.9,1.8,.9),(-2.6,1.1,1.3))];L.pieza(suave([(-1.9,.2),(-1,-1.2),(.8,-1.3),(1.7,0),(.9,1.5),(-1,1.6)]),k,.9,.08,.3);L.pieza(suave([(.4,-.9),(2.4,-2.6),(3.3,-1.8),(1.5,.5)]),k,1.6,.07,.2);L.pieza(poli([(1.0,-1.5),(1.6,-2.0),(2.6,-.6),(2.0,-.1)]),(196,56,52),1.8,.05,.09);L.pieza(suave([(2.0,-.4),(2.5,-.6),(2.9,.6),(2.4,.8)]),(196,56,52),1.7,.045,.08);L.pieza(suave([(2.4,-2.8),(3.4,-3.1),(4.6,-2.6),(4.5,-1.7),(3.3,-1.3),(2.4,-1.7)]),tono(k,1.1),2.2,.07,.2);[(L.pieza(circ(x,y,.26),(246,242,232),2.6,.04,.05),L.pieza(circ(x+.08,y-.02,.12),(28,24,32),2.65,.01,.01)) for x,y in ((3.1,-2.75),(3.4,-1.75))];[L.mancha(circ(L.r.uniform(-1.2,1),L.r.uniform(-.8,1),.14),tono(k,.75),180) for _ in range(9)]
