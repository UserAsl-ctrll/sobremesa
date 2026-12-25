"""La madera del rótulo de Empalizada. `python3 herramientas/pintor/materiales.py`

Es casi blanca y se repite: el juego le da el color al pintarla (`_tenida`, en `lib/aldea_materiales.dart`). Tres píxeles por punto de pantalla."""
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
