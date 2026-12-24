"""De qué están hechos los menús de Empalizada: madera, pergamino y tronco cortado. `python3 herramientas/pintor/materiales.py`

La madera y el pergamino son casi blancos y se repiten: el juego les da el color al pintarlos (`_Madera` y `_Hoja`, en `lib/aldea_materiales.dart`).
Tres píxeles por punto de pantalla."""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,skia
from math import *
from PIL import Image
from scipy import ndimage as nd
from motor import _val,paso,TINTA
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/valle/')
def ruido(x,y,px,py,s):
    i=np.floor(x);j=np.floor(y);u=x-i;v=y-j;u=u*u*(3-2*u);v=v*v*(3-2*v);a,b,c,d=i%px,(i+1)%px,j%py,(j+1)%py
    return (_val(a,c,s)*(1-u)+_val(b,c,s)*u)*(1-v)+(_val(a,d,s)*(1-u)+_val(b,d,s)*u)*v
def fbm(X,Y,px,py,s,n):
    t=0;a=.5;k=0
    for o in range(n): t=t+a*ruido(X*px*2**o,Y*py*2**o,px*2**o,py*2**o,s+o*17);k+=a;a*=.5
    return t/k
def guarda(n,a,**k): Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(OUT+n+'.webp',**(k or dict(quality=88,method=6)));print(n,os.path.getsize(OUT+n+'.webp')//1024,'KB')
def malla(w,h): return np.meshgrid((np.arange(w)+.5)/w,(np.arange(h)+.5)/h)

# ---- Madera: vetas a lo largo, que rodean dos nudos.
W,H=1080,300;X,Y=malla(W,H);v=Y+(fbm(X,Y,3,2,5,3)-.5)*.16
for x,y,r in ((.23,.3,.1),(.78,.72,.075)):
    dx=(X-x+.5)%1-.5;dy=(Y-y+.5)%1-.5;d=np.hypot(dx*W/H*.42,dy);v+=np.sign(dy)*np.exp(-(d/r)**2)*r*.62
f=(v*11)%1;vet=paso(.80,.97,f)*(1-paso(.97,1,f));fina=((v*37+fbm(X,Y,4,8,9,2)*.8)%1);fina=paso(.86,1,fina)
a=1-.23*vet*paso(.30,.52,fbm(X,Y,7,5,21,3))-.13*fina*paso(.42,.6,fbm(X,Y,9,6,33,2))
a*=.93+.07*np.round(fbm(X,Y,2,7,3,3)*4)/4*1.6
for x,y,r in ((.23,.3,.034),(.78,.72,.026)):
    d=np.hypot(((X-x+.5)%1-.5)*W/H*.62,(Y-y+.5)%1-.5);a=np.where(d<r,.83+.08*((d/r*2.4)%1>.6),a);a=np.where(np.abs(d-r)<.006,.72,a)
a=np.clip(a,0,1);t=(1-a)[...,None];guarda('madera',255*(1-t*np.array([.82,1.0,1.12])))

# ---- Pergamino: manchas de humedad con su cerco, fibras y motas.
N=768;X,Y=malla(N,N);m=fbm(X,Y,2,2,4,4);a=.955+.05*(fbm(X,Y,5,5,8,4)-.5)*2
q=np.abs(m-.60);a-=.045*paso(.60,.63,m)+.05*(1-paso(0,.012,q));a-=.03*paso(.62,.8,fbm(X,Y,60,14,12,2));a-=.03*paso(.66,.85,fbm(X,Y,14,60,15,2))
r=np.random.default_rng(3)
for _ in range(46):
    x,y=r.integers(0,N,2);R=r.uniform(1.2,3.4);yy,xx=np.ogrid[-6:7,-6:7];k=np.clip(R-np.hypot(xx,yy*1.3),0,1)*r.uniform(.08,.22)
    a[np.ix_((np.arange(-6,7)+y)%N,(np.arange(-6,7)+x)%N)]-=k
t=(1-np.clip(a,0,1))[...,None];guarda('pergamino',255*(1-t*np.array([.8,1.0,1.35])))

# ---- Tronco cortado, visto por la testa: como los de la empalizada. La luz, del noreste.
M=264;E=3;L=M*E;s=(np.arange(L)+.5)/L*2-1;X,Y=np.meshgrid(s,s);g=np.arctan2(Y,X);R=np.hypot(X,Y)
def al(k,s,f): return sum(np.sin(g*n+s*n*1.7)*k/n for n in f)
borde=.955+al(.018,1,(3,5,8));cort=.80+al(.022,2,(2,3,7));q=R/cort*(1+al(.02,4,(2,5)))
c=np.zeros((L,L,3));c[:]=(118,80,54);c[(np.sin(g*46+np.sin(g*7)*3)>.45)]=(88,58,42)
luz=(X-Y)/1.414;c[(R>cort)&(luz>.52)]=np.array((158,112,76))
mad=np.array((226,186,132.));an=(q*6.2)%1;t=1-.17*paso(.74,.9,an)*(1-paso(.93,1,an))-.05*paso(.2,.7,ruido((g+pi)/(2*pi)*40,q*5,40,99,3));k=mad*t[...,None]
k=np.where((luz<-.40+.1*al(1,3,(2,)))[...,None],k*np.array([.84,.80,.80]),k);k=np.where((q<.09)[...,None],np.array((150,104,70)),k)
for h,l0,l1,an_ in ((.7,.12,.92,.035),(2.9,.25,.85,.03),(4.6,.4,.95,.026)):
    d=np.abs((g-h+pi)%(2*pi)-pi)*R;k=np.where(((d<an_*(q-l0)/(l1-l0))&(q>l0)&(q<l1))[...,None],np.array((112,74,52)),k)
c=np.where((R<cort)[...,None],k,c);c=np.where((np.abs(R-cort)<.014)[...,None],np.array((64,40,34)),c);c=np.where((R>borde-.045)[...,None],np.array(TINTA),c)
a=(R<borde)*1.
z=np.concatenate([c*a[...,None],a[...,None]*255],-1).reshape(M,E,M,E,4).mean((1,3));z[...,:3]/=np.maximum(z[...,3:],1)/255
Image.fromarray(np.clip(z,0,255).astype(np.uint8)).save(OUT+'tronco.webp',quality=88,method=6)
