"""Las dos texturas de las que sale todo el suelo del valle. `python3 herramientas/pintor/texturas.py`

Se repiten cada 16 casillas del juego (32 de las del pintor) y llevan un borde de un píxel que ya da la vuelta.
- ruido: R, manchas grandes; G, el fleco de las hojas; B, la pincelada.
- piedras: R, lo lejos que queda la junta; G y B, hacia dónde queda el centro de la piedra."""
import os,sys
sys.path.insert(0,os.path.dirname(__file__))
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from motor import _val,paso
OUT=os.path.join(os.path.dirname(__file__),'../../assets/valle/')
N=1024;L=32
def ruido(x,y,px,py,s):
    i=np.floor(x);j=np.floor(y);u=x-i;v=y-j;u=u*u*(3-2*u);v=v*v*(3-2*v);a,b,c,d=i%px,(i+1)%px,j%py,(j+1)%py
    return (_val(a,c,s)*(1-u)+_val(b,c,s)*u)*(1-v)+(_val(a,d,s)*(1-u)+_val(b,d,s)*u)*v
def fbm(X,Y,fx,fy,s,n):
    t=0;a=.5;k=0
    for o in range(n): t=t+a*ruido(X*fx*2**o,Y*fy*2**o,L*fx*2**o,L*fy*2**o,s+o*17);k+=a;a*=.5
    return t/k
def guarda(n,a):
    a=np.clip(np.round(a*255),0,255).astype(np.uint8);a=np.pad(a,((1,1),(1,1),(0,0)),mode='wrap')
    Image.fromarray(a).save(OUT+n+'.webp',lossless=True,quality=100,method=6);print(n,os.path.getsize(OUT+n+'.webp')//1024,'KB')
q=(np.arange(N)+.5)/N*L;X,Y=np.meshgrid(q,q)
wx=fbm(X,Y,1,1,3,4);wy=fbm(X,Y,1,1,43,4)
fle=fbm(X+wx*.7,Y+wy*.7,3,3,7,3);pin=fbm(X+wy*2.4,Y+wx*.7,1,4,11,3)
guarda('ruido',np.stack([wx,fle,pin],-1))
r=np.random.default_rng(4);nx,ny=44,52;P=np.array([((i+(j%2)*.5+r.uniform(-.29,.29))*L/nx,(j+r.uniform(-.29,.29))*L/ny) for j in range(ny) for i in range(nx)])%L
T=np.concatenate([P+np.array([a,b])*L for a in (-1,0,1) for b in (-1,0,1)]);T=T[(T>-3).all(1)&(T<L+3).all(1)]
D,I=cKDTree(T).query(np.stack([X.ravel(),Y.ravel()],1),k=2,workers=4);C=T[I[:,0]]
e=(D[:,1]-D[:,0]).reshape(N,N);guarda('piedras',np.stack([np.clip(e/.6,0,1),((C[:,0]-X.ravel())/1.6+.5).reshape(N,N),((C[:,1]-Y.ravel())/1.6+.5).reshape(N,N)],-1))
