"""Las casas de quien vivió aquí antes: plantas en ele y en te, con varios cuartos, muebles rotos y helechos por dentro.

Van en casillas del pintor alrededor de (0, 0) y caben en una parcela: de -2,9 a 2,9. Una casa nueva es una línea en `VIEJAS`: sus cuartos, sus
paredes y lo que quedó dentro."""
from lugares import *
SECO=(168,126,90);DURO=(156,112,80)
def helechos(L,l): [fronda(L,x,y,r,int(x*13+y*7)%97+i) for i,(x,y,r) in enumerate(l)]
def tablon(L,x,y,l=1.2,g=0,k=(164,124,86)):
    with L.en(x,y,g): p=poli([(-l/2,-.1),(l/2-.06,-.11),(l/2+.05,-.02),(l/2-.04,.1),(-l/2+.05,.1),(-l/2-.05,.02)]);L.pieza(p,tono(k,L.r.uniform(.85,1.1)),.22,.034,.05);L.tinta(linea((-l*.35,-.02),(l*.3,.01)),.015,120)
def tablones(L,x,y,n=4,r=.7): [tablon(L,x+L.r.normal()*r*.5,y+L.r.normal()*r*.4,L.r.uniform(.7,1.4),L.r.uniform(0,3.1)) for _ in range(n)]
def moqueta(L,x0,y0,x1,y1,k=(168,52,46)):
    """Una moqueta roja, comida por los bordes."""
    n=9;j=lambda:L.r.uniform(-.09,.09);p=suave([(x0+(x1-x0)*i/n+j(),y0+j()) for i in range(n)]+[(x1+j(),y0+(y1-y0)*i/n) for i in range(n)]+[(x1-(x1-x0)*i/n,y1+j()) for i in range(n)]+[(x0+j(),y1-(y1-y0)*i/n) for i in range(n)])
    L.pieza(p,k,.09,.03,.05,.15,.1)
    with L.dentro_de(p): [L.tinta(linea((x0+i*.34,y0),(x0+i*.34,y1)),.03,120,tono(k,.72),0) for i in range(1,int((x1-x0)/.34)+1)];[L.mancha(suave([(u+cos(g)*r*L.r.uniform(.6,1.1),v+sin(g)*r*L.r.uniform(.6,1.1)) for g in np.arange(8)*.785]),(104,70,56),190) for u,v,r in ((L.r.uniform(x0,x1),L.r.uniform(y0,y1),L.r.uniform(.1,.26)) for _ in range(4))]
def tumbada(L,x,y,g=0):
    """Una silla en el suelo, patas arriba."""
    with L.en(x,y,g): [viga(L,u,-.1,u+.05,-.42,.07,MADO,.3) for u in (-.15,.12)];L.pieza(rect(-.2,-.14,.4,.34,.05),MAD,.3,.034,.06);L.pieza(rect(-.23,.16,.46,.1,.03),MADC,.34,.03,.04)
def partida(L,x,y,g=0,w=1.3,h=.7):
    """Una mesa partida en dos."""
    with L.en(x,y,g):
        for v,a in ((-1,.12),(1,-.16)):
            with L.en(v*w*.27,.03*v,a): L.pieza(poli([(-w*.24,-h/2),(w*.24,-h/2),(w*.24+(.06 if v<0 else 0),0),(w*.24,h/2),(-w*.24,h/2),(-w*.24-(.06 if v>0 else 0),.05)]),tono(MADC,1-.08*v),.42,.042,.09);[L.tinta(linea((-w*.22,-h/2+i*h/4),(w*.22,-h/2+i*h/4)),.016,120) for i in (1,2,3)]
def caida(L,p,q,faltan,puertas):
    """Una pared de madera con huecos: donde falta, los tablones han caído hacia fuera o hacia dentro."""
    T=hypot(q[0]-p[0],q[1]-p[1]);en=lambda t:(p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t);g=atan2(q[1]-p[1],q[0]-p[0]);u=0
    for a,b in list(faltan)+[(1,1)]:
        if b>a:
            for i in range(max(2,int((b-a)*T*2))): x,y=en(L.r.uniform(a,b));tablon(L,x+L.r.normal()*.22,y+L.r.normal()*.22,L.r.uniform(.5,1.1),g+L.r.uniform(-.9,.9),TRONCO)
        if (a-u)*T>.2: pared(L,en(u),en(a),tipo='viga',puertas=[(d-u)*T for d in puertas if u<=d<a-.1])
        u=b
def corral_de_piedra(L,x,y,r=.62):
    """El hogar redondo del medio, apagado."""
    L.mancha(circ(x,y,r*1.1),(40,34,36),150,.1);[piedra(L,x+cos(i*.524)*r,y+sin(i*.524)*r,.19,.16,s=i+7,k=(166,160,158),h=.5) for i in range(12)];L.pieza(circ(x,y,r*.74),(66,58,60),.12,.03,.05);[tablon(L,x,y,r*1.1,g,(74,56,52)) for g in (.4,1.7)]

def vieja(L,cuartos,muros,dentro,verde,s=1):
    """`cuartos`: (x0, y0, x1, y1, suelo). `muros`: (de, a, lo que falta en tantos por uno, puertas). `verde`: los helechos, que pasan por encima de todo."""
    for i,(a,b,c,d,q) in enumerate(cuartos):
        suelo_de(L,a,b,c,d,q,s*7+i)
        with L.dentro_de(rect(a,b,c-a,d-b)):
            for _ in range(int((c-a)*(d-b)*1.3)): u,v,r=L.r.uniform(a,c),L.r.uniform(b,d),L.r.uniform(.08,.34);L.mancha(suave([(u+cos(g)*r*L.r.uniform(.6,1.2),v+sin(g)*r*L.r.uniform(.5,1.1)) for g in np.arange(8)*.785]),[(66,84,48),(46,34,32),(86,72,52)][int(L.r.integers(3))],int(L.r.uniform(30,76)))
        L.luz((a+c)/2,(b+d)/2,max(c-a,d-b)*.8,.42,(214,214,196))
    dentro(L)
    for p,q,f,d in muros: caida(L,p,q,f,d)
    helechos(L,verde)

def _d0(L): moqueta(L,-2.5,.2,-.9,2.3);corral_de_piedra(L,1.2,1.0);partida(L,-.2,-1.7,.5);tumbada(L,.6,-.9,1.1);cama(L,-2.05,-1.8,0,2,.95,1.7,3);roto(L,2.1,2.0,.42);tablones(L,.2,1.9,3);cajon(L,2.3,.1,.55,.3);barril(L,-.35,.5,.27)
def _d1(L): mesa(L,-.9,.5,1.5,.85,(172,128,84),.25,False);tumbada(L,-2.0,1.2,.6);tumbada(L,.2,1.0,2.4);estante(L,-2.55,-.1,1.4,pi/2,4);cama(L,1.9,-2.0,pi/2,4,.95,1.7,5);baul(L,1.2,-.9,.2);tablones(L,1.6,1.4,5);roto(L,-1.6,2.1,.4);cajon(L,2.3,2.1,.5,.4);cajon(L,1.8,2.3,.42,-.2)
def _d2(L): banera(L,-2.05,-1.7);cubo(L,-1.3,-2.3);corral_de_piedra(L,-.2,.9,.58);moqueta(L,1.1,-.5,2.5,1.9);partida(L,1.8,.6,1.4);tumbada(L,-1.6,1.6,2.0);tablones(L,-1.9,.5,3);saco(L,.9,2.2,.25,s=3);barril(L,2.3,2.3,.26);roto(L,.9,-.1,.34)
def _d3(L): estante(L,-.2,-2.5,1.6,0,6);partida(L,.3,-1.4,.2,1.5,.8);tumbada(L,-.6,-.8,3.0);cama(L,-2.05,1.3,0,0,.95,1.8,7);baul(L,-1.1,2.2,.1);corral_de_piedra(L,1.6,1.4,.6);tablones(L,.4,.9,4);roto(L,2.1,-1.7,.4);barril(L,2.35,.2,.27)
def _d4(L): moqueta(L,-.9,-2.4,1.0,-.2,(150,58,72));sofa(L,.05,-1.9,0,0,1.5);partida(L,-2.0,1.2,1.2);tumbada(L,-1.2,2.1,.8);mesa(L,1.9,1.4,.8,1.4,(172,128,84),-.1,False);roto(L,.3,1.1,.5);tablones(L,.8,2.1,3);cajon(L,-2.3,.0,.5,.2);saco(L,-1.8,-.1,.24,s=8)
def _d5(L): estante(L,-1.3,-2.45,2.0,0,5);corral_de_piedra(L,-1.3,-.7,.55);cama(L,1.95,.2,pi/2,3,.95,1.7,2);cama(L,1.95,1.6,pi/2,6,.95,1.7,6);tumbada(L,-.3,-1.2,1.0);partida(L,-1.6,1.4,.4);tablones(L,.1,1.0,4);barril(L,-2.45,2.2,.27);roto(L,.6,2.2,.36)
_G='losa'
VIEJAS=[
 # En ele: dormitorio arriba a la izquierda, salón de piedra abajo.
 ([(-2.75,-2.75,.7,-.35,SECO),(-2.75,-.35,2.75,2.7,_G)],[((-2.75,-2.75),(.7,-2.75),[(.55,.75)],()),((-2.75,-2.75),(-2.75,2.7),[(.78,.92)],()),((.7,-2.75),(.7,-.35),[(.3,.5)],()),((-2.75,-.35),(2.75,-.35),[(.68,.8)],(.36,)),((2.75,-.35),(2.75,2.7),[(.4,.75)],()),((-2.75,2.7),(2.75,2.7),[(.7,.9)],(.42,))],_d0,((-1.0,-2.3,.62),(2.3,2.3,.75),(-2.4,2.3,.55),(.3,.1,.42),(2.75,-.5,.6),(-2.9,-.4,.5))),
 ([(.55,-2.75,2.75,-.3,SECO),(-2.75,-.6,.55,2.7,DURO),(.55,-.3,2.75,2.7,_G)],[((.55,-2.75),(2.75,-2.75),[],()),((2.75,-2.75),(2.75,2.7),[(.5,.68)],()),((.55,-2.75),(.55,2.7),[(.18,.3),(.72,.9)],()),((-2.75,-.6),(.55,-.6),[(.3,.55)],()),((-2.75,-.6),(-2.75,2.7),[(.55,.72)],()),((.55,-.3),(2.75,-.3),[],(.4,)),((-2.75,2.7),(2.75,2.7),[(.08,.24),(.8,.92)],(.4,))],_d1,((-2.4,2.3,.7),(.2,-.3,.55),(2.4,-.7,.5),(1.1,2.3,.62),(2.85,.6,.66),(-1.7,-.75,.55))),
 ([(-2.75,-2.75,-.6,-.3,'baldosa'),(-2.75,-.3,.75,2.7,_G),(.75,-1.0,2.75,2.7,SECO)],[((-2.75,-2.75),(-.6,-2.75),[(.5,.72)],()),((-2.75,-2.75),(-2.75,2.7),[(.62,.74)],()),((-.6,-2.75),(-.6,-.3),[],()),((-2.75,-.3),(.75,-.3),[(.7,.88)],(.3,)),((.75,-1.0),(2.75,-1.0),[(.2,.45)],()),((.75,-1.0),(.75,2.7),[(.6,.9)],()),((2.75,-1.0),(2.75,2.7),[(.3,.45)],()),((-2.75,2.7),(2.75,2.7),[(.12,.26),(.82,.95)],(.42,))],_d2,((-2.3,2.2,.7),(-.9,-.8,.55),(2.35,-.5,.6),(.4,2.4,.5),(-2.9,.4,.55),(2.9,1.2,.62),(1.5,-1.15,.5))),
 ([(-1.0,-2.75,2.75,-.2,DURO),(-2.75,-.2,-.4,2.7,SECO),(-.4,-.2,2.75,2.7,_G)],[((-1.0,-2.75),(2.75,-2.75),[(.6,.78)],()),((-1.0,-2.75),(-1.0,-.2),[(.4,.66)],()),((2.75,-2.75),(2.75,2.7),[(.2,.34),(.8,.94)],()),((-2.75,-.2),(2.75,-.2),[(.1,.22)],(.6,)),((-2.75,-.2),(-2.75,2.7),[],()),((-.4,-.2),(-.4,2.7),[(.55,.85)],()),((-2.75,2.7),(2.75,2.7),[(.3,.4),(.72,.86)],(.5,))],_d3,((2.3,-2.2,.7),(-1.0,-1.1,.6),(2.4,2.4,.72),(-.7,2.3,.5),(-2.5,.2,.45),(1.0,-.3,.44))),
 # En te: la sala roja al norte y dos cuartos abajo.
 ([(-1.1,-2.75,1.2,.0,SECO),(-2.75,-.5,-1.1,2.7,DURO),(-1.1,.0,2.75,2.7,_G)],[((-1.1,-2.75),(1.2,-2.75),[(.2,.4)],()),((-1.1,-2.75),(-1.1,2.7),[(.62,.86)],()),((1.2,-2.75),(1.2,.0),[(.5,.78)],()),((-2.75,-.5),(-1.1,-.5),[],()),((-2.75,-.5),(-2.75,2.7),[(.3,.5)],()),((-1.1,.0),(2.75,.0),[(.72,.88)],(.24,)),((2.75,.0),(2.75,2.7),[(.55,.8)],()),((-2.75,2.7),(2.75,2.7),[(.04,.16),(.62,.74)],(.42,))],_d4,((1.0,-2.3,.55),(-1.0,.6,.6),(2.4,.4,.6),(-2.7,2.3,.6),(2.7,2.2,.7),(1.4,-.9,.62))),
 # Dos crujías corridas una respecto de la otra.
 ([(-2.75,-2.75,.3,.6,_G),(-2.75,.6,.3,2.7,SECO),(.3,-1.5,2.75,2.7,DURO)],[((-2.75,-2.75),(.3,-2.75),[(.75,.95)],()),((-2.75,-2.75),(-2.75,2.7),[(.4,.52)],()),((.3,-2.75),(.3,2.7),[(.52,.66)],()),((-2.75,.6),(.3,.6),[(.1,.26)],(.55,)),((.3,-1.5),(2.75,-1.5),[(.35,.6)],()),((2.75,-1.5),(2.75,2.7),[(.7,.86)],()),((-2.75,2.7),(2.75,2.7),[(.2,.36),(.8,.94)],(.6,))],_d5,((.0,-2.3,.62),(-2.5,-1.4,.55),(2.4,2.3,.62),(.8,-1.0,.6),(-.4,2.4,.5),(2.85,.9,.55),(-2.9,.7,.5))),
]
def cuerda(L,v):
    """Un trozo de valla: tres postes y dos cabos que cuelgan. En las viejas falta un cabo o un poste se ha tumbado."""
    X=(-2.2,0,2.2);Y=(.12,-.1,.08)
    for i in (0,1):
        for w,al in ((-.1,.16),(.1,.3)):
            if v==1 and i and w>0 or v==2 and i: continue
            m=((X[i]+X[i+1])/2,(Y[i]+Y[i+1])/2+al+w);cabo(L,[(X[i],Y[i]+w*.4),m,(X[i+1],Y[i+1]+w*.4)],.05,(206,176,124))
    for i,x in enumerate(X):
        if v==2 and i==2: viga(L,x-.8,Y[i]+.35,x+.4,Y[i]+.1,.2,TRONCO,.35);continue
        L.pieza(circ(x,Y[i],.17),TRONCO,1.2,.042,.07);L.pieza(circ(x,Y[i],.1),POSTE,1.24,.018,.03)
    hierbajo(L,X[v%3],Y[v%3]+.25,v+3,r=.45)
