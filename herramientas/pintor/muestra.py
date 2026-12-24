from cosas import *
import time,sys
from PIL import Image
t=time.time();W,H=36,78;S=int(sys.argv[1]) if len(sys.argv)>1 else 32
L=Lienzo(W,H,S,11);R=np.random.default_rng(5)
def seg(X,Y,p):
    d=np.full(X.shape,1e9)
    for (a,b),(c,e) in zip(p,p[1:]):
        u=np.clip(((X-a)*(c-a)+(Y-b)*(e-b))/((c-a)**2+(e-b)**2),0,1);d=np.minimum(d,np.hypot(X-a-u*(c-a),Y-b-u*(e-b)))
    return d
calles=[[(17,-2),(16,6),(18.5,14),(18,22),(18,36),(17.5,48),(18.5,57),(16,66),(17,80)],[(5,34),(12,36),(18,37),(25,35.5),(31,37),(37,36)],[(18,28),(10,26)],[(18,46),(26,46.5)],[(17.5,49),(9.5,48)],[(18.5,57),(26,62)]]
an=[1.5,1.3,.9,.9,.9,1.2]
def camino(X,Y):
    d=np.full(X.shape,-9.)
    for c,a in zip(calles,an): d=np.maximum(d,a-seg(X,Y,c))
    return np.maximum(d,5.0-np.hypot((X-18),(Y-37)*1.05))
def agua(X,Y): return np.maximum((X-27.5)*.75+(Y-64)*.62-1.0-1.3*np.sin(Y*.3),-9)
suelo(L,camino,agua,.60,3)
MUR=[]
for i in range(41):
    g=-pi/2+i/40*2*pi;e=1+.05*sin(g*3+1)+.03*sin(g*5);c,q=cos(g),sin(g);n=3.2;rr_=(abs(c)**n+abs(q)**n)**(-1/n);MUR.append((18+15.3*rr_*c*e,36.5+20.5*rr_*q*e))
# ---- Riscos
risco(L,[(-2,7.2),(4,8.2),(9,7.4),(12.6,5.6)],1.8,3);risco(L,[(21,5.4),(26,7.4),(31,7),(38,8.8)],2.0,8);risco(L,[(-2,63.6),(3.5,64.6),(8,63.4),(11.8,65)],1.7,12)
for i in range(34):
    x,y=R.uniform(0,36),R.uniform(0,78)
    if 16<y<57.5 and 2<x<34 or agua(np.array([x]),np.array([y]))[0]>-1.2 or camino(np.array([x]),np.array([y]))[0]>-.6: continue
    piedra(L,x,y,R.uniform(.2,.55),s=i)
# ---- Casas
def casa(x,y,g,w,h,tipo,s,puerta=None,L2=None):
    r=np.random.default_rng(s);yes=tipo!='almacen'
    with L.en(x,y,g):
        with L.en(-w/2,-h/2):
            cuartos=[(0,0,w,h)]+([L2] if L2 else [])
            for (a,b,c,d) in cuartos: L.mancha(rect(a-.25,b-.25,c+.5,d+.5),(46,34,32),150,.16)
            k=[(172,124,74),(150,104,68),(188,142,92)][s%3]
            if tipo=='herreria': losas(L,0,0,w,h,(126,120,122),.62,s)
            elif tipo=='enfermeria': losas(L,0,0,w,h,(176,170,160),.55,s,False)
            else: tablas(L,0,0,w,h,k,.24,s=s)
            pu=(w/2-.5) if puerta is None else puerta;T=int(r.integers(7))
            if tipo=='casa':
                alfombra(L,.9,h*.44,w-1.8,h*.40,TELAS[T]);mesa(L,w/2,h*.64,1.3,.75,s=s);[silla(L,w/2+u,h*.64+v,0 if v>0 else pi) for u in (-.35,.35) for v in (-.62,.62)]
                [cama(L,.62+i*1.12,1.08,0,T+i+1,s=s+i) for i in range(int((w-1.5)/1.12))];hogar(L,w-.05,h*.52,pi/2,1.2);estante(L,.26,h*.62,1.5,pi/2,s=s);barril(L,.45,h-.5,.26);cajon(L,w-.5,h-.5,.46,.1);cajon(L,w-.45,.5,.5,0,(196,150,80))
                muro(L,0,h*.36,w*.36,h*.36,yeso=False,g=.15);muro(L,w*.66,h*.36,w,h*.36,yeso=False,g=.15)
            if tipo=='enfermeria':
                for i in range(3): cama(L,1.08,.75+i*1.15,-pi/2,1,s=i);cama(L,w-1.08,.75+i*1.15,pi/2,5,s=i+9)
                alfombra(L,w/2-.45,.8,.9,h-1.8,TELAS[0]);estante(L,w/2,.26,1.4,s=s);mesa(L,.8,h-.5,1.1,.5,s=s);barril(L,w-.45,h-.45,.25,(70,130,150));L.luz(w/2,h/2,3.4,.45,(255,226,190))
            if tipo=='herreria':
                hogar(L,1.1,.42,0,1.6);L.pieza(suave([(1.8,2.1),(2.9,1.95),(3.1,2.2),(2.8,2.45),(1.9,2.4)]),HIE,.7,.045,.1);mesa(L,w-.7,h/2,.75,2.2,s=s);barril(L,.45,h-.5,.28,(52,96,130));estante(L,w-1.6,.26,1.7,s=s);cajon(L,1.3,h-.5,.5,.2);lenera(L,.75,2.6,pi/2,4,.8);taburete(L,w-1.5,h/2)
            if tipo=='almacen':
                for i,(u,v) in enumerate([(.5,.5),(1.05,.45),(1.62,.5),(.48,1.1)]): barril(L,u,v,.28)
                for i,(u,v) in enumerate([(w-.5,.5),(w-1.1,.5),(w-.5,1.1),(w-.5,1.72)]): cajon(L,u,v,.52,0,[(196,66,52),(206,166,72),(118,150,70),None][i])
                for i in range(7): saco(L,.5+(i%3)*.5,h-.5-(i//3)*.46,s=i+s)
                lenera(L,w-1,h-.7,0,4,1.2);mesa(L,w/2,h*.48,1.1,.6,s=s);L.luz(w/2,h/2,3,.4)
            if tipo=='escuela':
                L.pieza(rect(w/2-1.1,.14,2.2,.2,.02),(52,92,76),1.2,.04,.05)
                for i in range(6): u,v=w*.25+(i%3)*w*.25,h*.46+(i//3)*1.25;mesa(L,u,v,.8,.42,s=i+s);silla(L,u,v+.46)
                mesa(L,w/2,1.05,1.2,.5,s=s+3);estante(L,.26,h*.6,1.8,pi/2,s=s);alfombra(L,w-1.1,h-1,.8,.7,TELAS[3])
            if L2:
                a,b,c,d=L2;azulejo(L,a,b,c,d,s) if s%2 else losas(L,a,b,c,d,(140,134,132),.55,s);mesa(L,a+c/2,b+.42,c-.7,.5,s=s+7);barril(L,a+.4,b+d-.42,.24,(70,130,160));cajon(L,a+c-.42,b+d-.45,.46,0,(110,150,66));L.luz(a+c/2,b+d/2,2.4,.5)
                muro(L,a,b,a+c,b);muro(L,a,b+d,a+c,b+d)
                if a<0: muro(L,a,b,a,b+d)
                else: muro(L,a+c,b,a+c,b+d)
            muro(L,0,0,w,0,yeso=yes,ventanas=[w*.3]);muro(L,0,h,w,h,puertas=[pu],yeso=yes)
            muro(L,0,0,0,h,yeso=yes,puertas=[L2[1]+L2[3]/2-.5] if L2 and L2[0]<0 else ());muro(L,w,0,w,h,yeso=yes,puertas=[L2[1]+L2[3]/2-.5] if L2 and L2[0]>0 else ())
            tablas(L,pu-.15,h+.16,1.25,.55,(142,104,74),.2,s=s,alto=.14);L.tinta(rect(pu-.15,h+.16,1.25,.55),.035)
            L.luz(w/2,h/2,max(w,h)*.8,.42)
casa(10.2,22.2,-.10,5.4,5.6,'casa',4,L2=(-2.4,2.6,2.4,2.6));casa(25.6,22.6,.12,5.2,5.4,'enfermeria',5)
casa(8.6,31,.06,4.6,5.2,'casa',7);casa(27.8,30.6,-.06,5.6,4.6,'herreria',8)
casa(8.8,43.4,-.14,5.4,5,'escuela',9);casa(26.4,41.2,.10,5.2,4.4,'almacen',10)
casa(12.4,52,.05,4.6,4.4,'casa',12);casa(25,51,-.08,4.8,5.2,'casa',13,L2=(4.8,1,2.2,2.6))
# ---- Tiendas, plaza y trastos
tienda(L,16.2,29.6,1.75,(170,160,146),2.2,1.4);tienda(L,21.6,28.6,1.3,(150,154,164),2.2,1.4)
corro(L,18,37,.95)
for i,(a,b,g) in enumerate([(15.4,35,.5),(20.8,39.2,.6),(15.3,39.4,-.6)]): mesa(L,a,b,1.9,.8,g=g,s=i+30);[silla(L,a+cos(g)*u-sin(g)*v,b+sin(g)*u+cos(g)*v,g+(0 if v>0 else pi)) for u in (-.5,.5) for v in (-.64,.64)]
pozo(L,21.2,34,.85);carro(L,14.2,46,.4);carro(L,22.6,26.2,2.2,4);carro(L,17.2,11.6,1.3,6)
for x,y in [(12.4,33.2),(12.9,33.9),(12.2,34.0),(23.4,43.8),(23.9,44.3),(5.2,47),(5.6,47.7),(30.4,45),(30.9,44.4),(22.2,48),(6.4,36),(7.1,36.2)]: barril(L,x,y,R.uniform(.24,.32),None if R.random()<.7 else (60,110,140))
for i,(x,y) in enumerate([(23.2,38.4),(23.9,38.6),(23.5,39.2),(13.3,48.4),(29.4,26.6),(6.2,27.2),(6.9,27),(14.6,26.2),(15.5,55),(29.9,47.6)]): cajon(L,x,y,R.uniform(.45,.62),R.uniform(0,1.5),[None,(200,70,54),(206,164,70),None][i%4],s=i)
lenera(L,30.6,34.4,.1,6,1.3);lenera(L,13.6,24.8,1.4,5);lenera(L,20.6,51.4,-.3,5)
# ---- Cultivos y corral, fuera
cultivo(L,24.6,10.8,8.6,5,'trigo',2);cerca(L,[(24.1,10.3),(33.8,10.3),(33.8,16.2),(24.1,16.2)],cierra=True)
cultivo(L,3.4,58.8,6.6,3.2,'tomate',3);cerca(L,[(2.8,58.3),(10.6,58.3),(10.6,62.4),(2.8,62.4)],cierra=True)
cerca(L,[(3.4,11.2),(11.4,11.2),(11.4,14.6),(3.4,14.6)],cierra=True);tablas(L,3.8,11.5,1.9,1.4,MADO,.2,s=4,alto=1.1);L.tinta(rect(3.8,11.5,1.9,1.4),.05)
for i in range(6): bestia(L,R.uniform(6.4,10.6),R.uniform(12,13.9),R.uniform(0,6),[(236,230,216),(226,186,168),(150,96,64)][i%3],R.uniform(.7,1.05))
# ---- Embarcadero
embarcadero(L,27.4,63.4,1.5,9,2);embarcadero(L,28.9,68.2,4.6,1.4,3)
barca(L,31.2,65.4,1.0,2.5);barca(L,30.6,71.4,.35,2.8);barca(L,33,66,1.2,2.6);barca(L,24.8,74,-.5,2.7)
# ---- Muralla y puertas
Tn=skia.PathMeasure(suave(MUR,False),False).getLength()
empalizada(L,MUR,.29,1.9,abre=[(-1,3.2),(Tn-3.0,Tn+1),(Tn/2-3.1,Tn/2+3.1)])
for y in (16.2,56.9):
    for u in (-1,1):
        x=18.1+u*2.0
        with L.en(x,y,0): tablas(L,-.95,-.95,1.9,1.9,(150,108,74),.24,s=int(y)+u,alto=2.0);L.tinta(rect(-.95,-.95,1.9,1.9),.05);[poste(L,a,b,.3,VIGA,2.5) for a in (-.95,.95) for b in (-.95,.95)];cajon(L,.3,.3,.42,.3);L.luz(-.4,-.4,2.2,.7)
# ---- Gente (y lo que ronda fuera)
G=[(16.6,37.8,.2),(19.5,36.2,2.6),(18.6,38.7,4.6),(17.2,35.5,1.2),(21,36.2,3.4),(14.6,41.6,1),(23.2,35.4,0),(18.2,24.6,1.6),(12.8,29.6,2),(11.6,37.4,0),(22.4,45.2,3),(16.8,50.6,1.5),(9.6,60.2,.4),(28.6,12.6,2.2),(8.6,13,3),(28.2,66,1.4),(20.6,18.6,-1.5),(15.6,54.6,1.6),(30,36.4,3.1),(27.6,31.4,1)]
PE=[(66,42,36),(120,74,44),(38,30,34),(196,150,84),(150,140,136),(140,62,40)]
for i,(x,y,g) in enumerate(G): minion(L,x,y,TELAS[(i*3+1)%7],PE[i%6],g,arma=i in (16,17,7,13),yo=i==0)
# ---- Bosque
def libre(x,y,r):
    if agua(np.array([x]),np.array([y]))[0]>-1.0-r*.4 or camino(np.array([x]),np.array([y]))[0]>-r*.75: return False
    if 24-r<x<34+r and 10-r<y<16.4+r or 3-r<x<11.4+r and 11-r<y<14.8+r or 2.6-r<x<10.8+r and 58-r<y<62.6+r: return False
    e=abs((x-18)/(15.3+r*.8))**3.2+abs((y-36.5)/(20.5+r*.8))**3.2;return e>1.1
pu=[]
for _ in range(2600):
    r=float(R.choice([1.1,1.5,1.9,2.4],p=[.3,.35,.25,.1]));x,y=R.uniform(-1,37),R.uniform(-1,79)
    if libre(x,y,r) and all(hypot(x-a,y-b)>(r+c)*.74 for a,b,c in pu): pu.append((x,y,r))
for x,y,r in [(5.2,38.2,1.3),(31.4,39.6,1.2),(13.6,18.8,1.2),(30.6,25.6,1.1),(17,46.6,1.0),(5.4,24.8,1.0),(20.6,54,1.1)]: pu.append((x,y,r))
for i in range(90):
    x,y=R.uniform(0,36),R.uniform(0,78)
    if all(hypot(x-a,y-b)>c*1.0 for a,b,c in pu) and camino(np.array([x]),np.array([y]))[0]<-.5 and agua(np.array([x]),np.array([y]))[0]<-1 and libre(x,y,.9): (matojo(L,x,y,R.uniform(.45,.8),i) if i%3 else planta(L,x,y,R.uniform(.4,.6),i))
for i,(x,y,r) in enumerate(sorted(pu,key=lambda q:q[2])): arbol(L,x,y,r,int(fbm(np.array([x*.12]),np.array([y*.12]),4,2)[0]*7+i%2),i,1.2+r*.35)
print('dibuja',time.time()-t);im=L.revela(.05,.35).astype(np.float32)
# ---- Niebla en los bordes
yy,xx=np.mgrid[0:L.H,0:L.W].astype(np.float32);X,Y=xx/S,yy/S;b=np.maximum(np.abs(X-18)/18.5,np.abs(Y-38)/38.5);n=fbm(X*.13+fbm(X*.2,Y*.2,3,3)*1.6,Y*.16,21,5)
f=paso(.86,1.22,b+(n-.5)*1.05)*.93;im=im*(1-f[...,None])+np.array([222,228,234])*f[...,None]
Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save('aldea.png');print('todo',time.time()-t)
