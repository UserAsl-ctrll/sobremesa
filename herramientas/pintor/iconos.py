"""Pasa a tinta los iconos de Empalizada, para que parezcan del mismo mapa: pocos colores planos, línea gruesa y sombra de borde duro.

`python3 herramientas/pintor/iconos.py carpeta_de_emoji` lee los Fluent Emoji (MIT) y escribe `assets/aldea`. Sin carpeta, los saca de git, de antes de pintarlos.
`i_gente` no sale de aquí: son dos caras de `lib/aldea_retrato.dart`, alguien de pesca y alguien de leña."""
import io,os,subprocess,sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.cluster.vq import kmeans2
from motor import fbm
AQUI=os.path.dirname(os.path.abspath(__file__));OUT=os.path.join(AQUI,'../../assets/aldea/');ANTES='0f53152'
TINTA=np.array([30,20,24],np.float32);E=4;N=128

def pinta(i,s=3):
    """`E` veces más grande para que la línea salga fina, y al final se reduce."""
    i=i.convert('RGBA');m=max(i.size);k=(N-14)*E/m;i=i.resize((round(i.width*k),round(i.height*k)),Image.LANCZOS);L=N*E
    a=np.zeros((L,L,4),np.float32);y,x=(L-i.height)//2,(L-i.width)//2;a[y:y+i.height,x:x+i.width]=np.asarray(i,np.float32)
    al=nd.gaussian_filter(a[...,3],E*.5)>120;w=nd.gaussian_filter(al.astype(np.float32),E*1.1)+1e-6
    c=np.stack([nd.gaussian_filter(a[...,q]*al,E*1.1)/w for q in range(3)],-1)
    # Pocos colores: los que más se repiten.
    p=c[al];r=np.random.default_rng(s);q=p[r.choice(len(p),min(6000,len(p)),False)];cen,_=kmeans2(q,min(7,len(q)),minit='++',seed=s,iter=20)
    cen=cen[~np.isnan(cen).any(1)];d=((c[...,None,:]-cen)**2).sum(-1);g=d.argmin(-1)
    g=np.stack([nd.gaussian_filter((g==n).astype(np.float32),E*.9) for n in range(len(cen))],-1).argmax(-1)
    lum=cen.mean(-1,keepdims=True);k=lum+(cen-lum)*.94;k=np.clip((k-128)*1.06+118,0,255)*np.array([1.02,.985,.93]);o=k[g].astype(np.float32)
    # La luz viene del noreste: un canto claro ahí y uno oscuro al otro lado.
    def corre(n): return nd.shift(al.astype(np.float32),(n,-n),order=0)>.5
    o[al&~corre(-E*5)]*=.66;o[al&~corre(E*2.4)]=np.minimum(255,o[al&~corre(E*2.4)]*1.12+26)
    # Línea dentro, donde cambia mucho el color, y fuera, más gruesa.
    v=o.mean(-1);b=np.zeros_like(al)
    for ax in (0,1):
        dif=np.abs(np.roll(g,1,ax)-g)>0;sal=np.abs(np.roll(lum[g][...,0],1,ax)-lum[g][...,0])>46;b|=dif&sal
    b=nd.gaussian_filter((b&al).astype(np.float32),E*.45);b=np.clip(b*2.2,0,.85)[...,None];o=o*(1-b)+TINTA*b
    yy,xx=np.mgrid[0:L,0:L]/E/14;o*=(.9+.2*fbm(xx+fbm(xx,yy,8,2)*2,yy*2.2,9,3))[...,None]
    fuera=nd.distance_transform_edt(~al);gordo=E*(2.7+1.1*fbm(xx*1.4,yy*1.4,5,2));t=np.clip(gordo-fuera,0,1)
    f=np.where(al[...,None],o,TINTA);dentro=nd.distance_transform_edt(al);q=np.clip(1-dentro/(E*1.2),0,1)[...,None];f=f*(1-q)+TINTA*q
    z=np.concatenate([np.clip(f,0,255),(np.maximum(al,t)*255)[...,None]],-1).astype(np.uint8)
    h=np.asarray(z,np.float32);h[...,:3]*=h[...,3:]/255;im=np.stack([np.asarray(Image.fromarray(h[...,q]).resize((N,N),Image.BOX)) for q in range(4)],-1);im[...,:3]/=np.maximum(im[...,3:],1)/255
    return Image.fromarray(np.clip(im,0,255).astype(np.uint8))

def uno(q):
    f,de,out=q;d=open(os.path.join(de,f),'rb').read() if de else subprocess.check_output(['git','-C',AQUI,'show',f'{ANTES}:./../../assets/aldea/{f}'])
    pinta(Image.open(io.BytesIO(d))).save(os.path.join(out,f),quality=86,alpha_quality=90,method=6)

if __name__=='__main__':
    de=sys.argv[1] if len(sys.argv)>1 else None;out=sys.argv[2] if len(sys.argv)>2 else OUT
    with Pool(4) as p: p.map(uno,[(f,de,out) for f in sorted(os.listdir(OUT)) if f.endswith('.webp') and f!='i_gente.webp'])
