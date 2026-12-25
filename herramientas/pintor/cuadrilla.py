"""La cuadrilla: la gente de Empalizada en píxel, vista de lado. `python3 herramientas/pintor/cuadrilla.py [muestra.png]`

Deja `assets/aldea/cuadrilla.webp`: una fila por oficio, en el orden de `Oficio`; luego, quien manda, otras dos de obra,
quien no tiene oficio, la infancia y quien manda en cada uno de los seis `abrigos`. Una columna por gesto (`GESTOS`). La última fila son las `CARGAS`.
Cada figura mide 32 × 40 y pisa siempre en la misma línea. El cuerpo es el mismo para todos: cambian el color y lo que llevan a la espalda.
Un oficio nuevo es una función que pinta su carga y una línea en `OFICIOS`. Sin degradados ni bordes suaves: cada píxel es de un color de `P`."""
import os,sys
import numpy as np
from PIL import Image
W,H,SUELO=32,40,38
GESTOS=('quieta','anda1','anda2','carga1','carga2','golpe1','golpe2','sentada','dormida')
P=dict(
    k='#090A0C',v='#141618',j='#2B2D33',g='#5A5C63',s='#8D8F92',        # vacío, visera, junta, hierro, acero
    c='#EAEAE6',d='#C4C1B6',e='#96938A',                                # tiza y sus dos sombras
    a='#F2A900',b='#C98200',h='#8F5A08',                                # ámbar
    o='#E85D1A',p='#B8430F',q='#7E2C0C',                                # naranja
    r='#C8322B',m='#A9743C',n='#74492A',w='#FFFFFF',t='#5E8C61')        # rojo, madera, madera en sombra, brillo, musgo
RGB={x:tuple(int(y[i:i+2],16) for i in (1,3,5))+(255,) for x,y in P.items()}
TRAJES=dict(tiza='cde',ambar='abh',naranja='opq',gris='sgj')
ABRIGOS=('C62F3B','2F6FB0','E0A63E','7D62A8','2F8C6E','4A4F66')   # como `abrigos` en lib/aldea_colores.dart; el último, algo más claro
for i,x in enumerate(ABRIGOS):
    for n,f in enumerate((1,.76,.5)): RGB[f'm{i}{n}']=tuple(int(int(x[k:k+2],16)*f) for k in (0,2,4))+(255,)
    TRAJES[f'mando{i}']=(f'm{i}0',f'm{i}1',f'm{i}2')

class Hoja:
    def __init__(s): s.a=np.zeros((H,W,4),np.uint8);s.dx=s.dy=0
    def r(s,x,y,w,h,c):
        x+=s.dx;y+=s.dy;s.a[max(0,y):max(0,y+h),max(0,x):max(0,x+w)]=RGB[c]
    def x(s,x,y,c): s.r(x,y,1,1,c)
    def f(s,x,y,*filas):
        for j,l in enumerate(filas):
            for i,c in enumerate(l):
                if c!='.': s.x(x+i,y+j,c)
    def l(s,x0,y0,x1,y1,c):
        n=max(abs(x1-x0),abs(y1-y0),1)
        for i in range(n+1): s.x(round(x0+(x1-x0)*i/n),round(y0+(y1-y0)*i/n),c)
    def caja(s,x,y,w,h,c,sombra,luz=None):
        s.r(x,y,w,h,c);s.r(x,y,1,h,sombra);s.r(x,y+h-1,w,1,sombra)
        if luz: s.r(x+1,y,w-1,1,luz)

def piernas(H_,paso):
    if paso==3:   # sentada: las piernas, hacia delante
        H_.r(17,33,8,3,'v');H_.r(25,32,2,4,'v');H_.r(25,32,1,1,'g');return
    # Dos botas cortas. En cada paso una va delante y la otra detrás.
    a,b={0:((12,0),(18,0)),1:((10,0),(20,0)),2:((13,0),(17,0))}[paso]
    for (x,y),lejos in ((b,1),(a,0)):
        H_.r(x,31,2,5,'v');H_.x(x,33,'g')
        H_.r(x,35,3,1,'j');H_.r(x-1,36,4 if paso==2 else 5,2,'v');H_.r(x-1,36,1,1,'g')

def cuerpo(H_,traje,brazo,delante=True):
    c,d,e=TRAJES[traje]
    # La cápsula: arriba redonda, abajo recta y un poco abierta.
    for y,(x0,x1) in enumerate([(14,19),(12,21),(11,22),(10,22)]): H_.r(x0,7+y,x1-x0,1,c)
    H_.r(10,11,13,17,c);H_.r(9,27,15,4,c)
    H_.r(10,11,2,16,d);H_.r(11,9,1,2,d);H_.r(12,8,1,1,d);H_.r(9,27,2,4,d);H_.r(9,30,15,1,e)
    # Los brazos, pegados al cuerpo.
    H_.r(12,18,1,8,e);H_.r(9,18,3,7+brazo,d);H_.r(9,18,1,7+brazo,e);H_.r(9,25+brazo,3,2,'v')
    if not delante: return
    H_.r(21,18,1,8,d);H_.r(22,18,2,7-brazo,c);H_.r(23,18,1,7-brazo,d);H_.r(22,25-brazo,2,2,'v')

def visera(H_,ojo='pares'):
    H_.r(14,12,9,5,'v');H_.r(15,11,8,1,'v');H_.x(14,16,'j');H_.r(15,17,7,1,'j')
    if ojo=='pares': H_.r(16,13,2,2,'w');H_.r(20,13,2,2,'w');H_.x(17,14,'v');H_.x(21,14,'v')
    if ojo=='aro': H_.f(17,12,'.ww.','w..w','w..w','.ww.')
    if ojo=='raya': H_.r(16,14,6,1,'a')
    if ojo=='brasa': H_.r(16,13,6,2,'o');H_.r(17,13,3,1,'a')
    if ojo=='cruz': H_.r(18,12,2,4,'r');H_.r(17,13,4,2,'r')
    if ojo=='cierra': H_.r(16,14,2,1,'s');H_.r(20,14,2,1,'s')
    if ojo=='punto': H_.r(18,13,2,2,'w')

# ---- Lo que lleva cada cual. Se pinta antes que el cuerpo, que lo tapa.
def arco(z):      # cazador: un arco y las flechas
    z.caja(4,16,6,11,'n','v','m')
    for x,y in ((5,11),(7,10),(9,12)): z.r(x,y,1,5,'m');z.f(x-1,y-1,'r.r','.r.')
    z.f(0,8,'..mm','.m..','m...','m...','m...','m...','m...','m...','n...','m...','m...','m...','m...','m...','m...','.m..','..mm');z.l(4,8,4,24,'d')
def cana(z):      # pescador: la caña por encima y la cesta con un pez
    z.l(6,27,12,1,'m');z.l(12,1,19,0,'m');z.l(20,1,25,3,'m');z.r(26,4,1,4,'d');z.x(26,8,'r')
    z.caja(2,17,8,10,'m','n');[z.r(3,y,7,1,'n') for y in (19,22,25)]
    z.f(2,12,'..s..','.sss.','.sws.','.sss.','..s..')
def gancho(z):    # carnicero: el perchero con la pieza y la cadena
    z.r(3,8,1,19,'s');z.r(3,8,7,1,'s');z.r(3,26,7,1,'g')
    z.f(4,9,'..g..','.ccc.','.rrr.','rrrro','rrrro','rrrro','rrrr.','.rr..','.cc..');z.caja(4,20,6,6,'g','j','s')
def lena(z):      # leñador: troncos apilados y el hacha
    for x,y in ((2,21),(6,21),(4,17),(2,13),(6,13)): z.f(x,y,'.nnn','nmmn','nmmn','nnn.')
    z.r(2,25,8,1,'j');z.r(9,2,1,13,'n');z.f(3,2,'.csssgg','ccssssg','ccsssgg','.cs....')
def escalera(z):  # constructor: la escalera y la caja de clavos
    z.r(3,5,1,22,'c');z.r(8,5,1,22,'c')
    for y in range(7,18,3): z.r(4,y,4,1,'d')
    z.caja(2,17,8,10,'g','j','s');z.r(4,20,3,3,'o');z.x(8,20,'a');z.x(8,22,'a')
def tablones(z):  # constructor: los tablones al hombro
    for y,x,c in ((14,0,'m'),(16,1,'n'),(18,0,'m')): z.r(x,y,31-x,2,c);z.r(x,y,2,2,'c' if c=='m' else 'm')
    z.caja(3,20,7,7,'g','j','s')
def cubo(z):      # constructor: la cuerda, el nivel y el cubo
    z.f(1,8,'..aaaa..','.a....a.','a..aa..a','a.a..a.a','a.a..a.a','a..aa..a','.a....a.','..aaaa..');z.caja(2,17,8,10,'j','v','g');z.r(3,20,6,2,'a');z.r(5,20,2,2,'t');z.r(1,24,3,5,'s')
def bombona(z):   # herrero: dos bombonas y el martillo
    z.caja(2,13,4,14,'o','q','a');z.caja(6,12,4,15,'s','g','c');z.r(3,11,2,2,'g');z.r(7,10,2,2,'g');z.l(4,10,8,9,'j');z.r(2,18,8,1,'j')
    z.r(1,4,1,10,'n');z.r(0,2,7,4,'g');z.r(0,2,7,1,'s')
def escudo(z):    # guardia: la lanza y el escudo
    z.r(8,2,1,28,'m');z.f(6,0,'..s..','.sss.','.scs.','..s..')
    z.f(1,14,'.ggggg.','gssssag','gsssaag','gssaaag','gsaaasg','gaaassg','gaasssg','gasssag','.gssag.','.ggsgg.','...g...')
def botiquin(z):  # sanador: el botiquín y el gotero
    z.caja(1,15,9,12,'c','e','w');z.r(4,18,3,7,'r');z.r(2,20,7,3,'r')
    z.r(3,3,1,12,'s');z.r(3,3,5,1,'s');z.f(6,4,'ccc','crc','rrr','rrr','.r.');z.l(7,9,9,16,'r')
def libros(z):    # educador: los libros y el globo
    for y,h,c,s,x in ((23,4,'t','j',1),(19,4,'r','q',3),(16,3,'a','h',2),(12,4,'c','e',3)): z.caja(x,y,10-x,h,c,s);z.r(x+2,y+1,1,h-2,'w' if c!='c' else 'r')
    z.f(3,5,'.sss.','sstts','sttts','stsss','.sss.');z.r(5,10,1,2,'n')
def cables(z):    # inventor: los cables en bucle y el aparato
    z.caja(2,14,8,13,'j','v','g');z.r(4,17,2,2,'a');z.r(7,17,1,2,'t');z.r(4,21,4,1,'s');z.r(4,23,4,1,'s')
    z.f(0,2,'...aaaaaa...','.aa......aa.','a...aaaa...a','a.aa....aa.a','.ab......a.a','..aabbbba..a','.......a..a.','......a.aa..','.....a.a....','.....aa.....','.....a......','.....a......')
def petate(z):    # explorador: la esterilla y el farol en su palo
    z.caja(2,17,8,10,'m','n');z.r(2,21,8,1,'n');z.r(4,20,2,3,'a');z.f(1,12,'.tttttttt','tjjtttttt','tjtjttttt','tjjtttttt','.tttttttt')
    z.l(7,12,3,3,'n');z.f(0,3,'..g..','.ggg.','.aca.','.aaa.','.ggg.')
def olla(z):      # hogar: la olla que humea y el cazo
    z.f(1,15,'.ggggggg.','sssssssss','ggggggggg','gjgggggsg','gjgggggsg','gjgggggsg','gjgggggsg','.jgggggg.','..jjjjj..');z.caja(3,24,7,3,'n','v')
    z.f(2,7,'..d....','...d...','...d.d.','..d...d','..d..d.','...d.d.');z.r(9,6,1,9,'m');z.r(8,4,3,2,'s')
def piedras(z):   # cantero: el armazón con piedras y el pico
    z.r(2,9,1,18,'m');z.r(9,9,1,18,'m');z.r(2,26,8,1,'n')
    for x,y,w,h in ((3,21,6,5),(3,17,4,4),(6,16,4,5),(4,12,5,4)): z.caja(x,y,w,h,'s','g','c')
    z.l(9,14,3,3,'n');z.f(0,1,'..ggg...','.gggsgg.','gg..n.gg','g......g')
def estandarte(z):# quien manda: el estandarte de la aldea
    z.r(4,1,1,26,'m');z.r(3,0,3,1,'a');z.f(5,2,'ooooo','oooop','ocoop','occop','ocoop','oooop','ooop.','oop..','op...');z.caja(2,17,8,10,'n','v','m');z.r(4,20,3,3,'a')
def gorro(z):     # la infancia: gorro con pompón y mochila pequeña
    z.r(13,5,8,3,'r');z.r(12,8,10,2,'c');z.r(15,3,4,2,'w')
def mochila(z): z.caja(5,17,5,8,'t','j','c')
def nada(z): z.caja(5,18,5,7,'g','j')

# ---- Lo que agarra al trabajar: el brazo en alto y el brazo abajo.
def util(z,n,traje,abajo):
    k={'lenador':'hacha','cantero':'pico','constructor':'martillo','herrero':'martillo','guardia':'lanza','carnicero':'cuchillo','cazador':'arco','pescador':'cana','hogar':'cazo'}.get(n[:11] if n[:11]=='constructor' else n)
    c,d,e=TRAJES[traje]
    if k=='lanza':
        x=3 if abajo else -2;z.r(20,20,5+x,2,c);z.r(20,22,5+x,1,d);z.r(12+x,21,17,1,'m');z.f(27+x,20,'s.','sc','s.');z.r(24+x,20,2,3,'v');return
    if k=='arco':
        z.r(20,19,6,2,c);z.r(26,19,2,2,'v');z.f(26,13,'m..','.m.','..m','..m','..m','..m','..m','..m','..m','..m','..m','.m.','m..');z.l(26,14,22 if not abajo else 26,19,'d');z.l(22 if not abajo else 26,20,26,24,'d')
        if not abajo: z.r(20,20,10,1,'m')
        return
    if k=='cana': z.r(20,19,5,2,c);z.r(25,19,2,2,'v');z.l(26,20,31,8 if not abajo else 12,'m');return
    if abajo: z.r(20,20,6,2,c);z.r(20,22,6,1,d);z.r(26,20,2,3,'v')
    else: z.l(21,19,24,13,c);z.l(22,19,25,13,c);z.l(23,19,26,13,d);z.r(24,11,3,2,'v')
    if k is None: return
    if abajo:
        z.r(27,22,1,7,'m')
        {'hacha':lambda:z.f(27,27,'gss','gss','gsc','gss'),'pico':lambda:z.f(25,28,'ggggggg','g.....g'),'martillo':lambda:z.r(26,28,5,3,'s'),'cuchillo':lambda:z.r(27,23,2,7,'c'),'cazo':lambda:z.r(26,28,4,3,'g')}[k]()
    else:
        z.r(25,3,1,9,'m')
        {'hacha':lambda:z.f(24,2,'sssg','csss','cs.g'),'pico':lambda:z.f(21,2,'.ggggggg.','g.......g'),'martillo':lambda:z.r(22,1,7,3,'s'),'cuchillo':lambda:z.r(25,3,2,8,'c'),'cazo':lambda:z.r(23,2,5,3,'g')}[k]()

# ---- Lo que se lleva en brazos. Tapa la caja de las columnas de carga.
def comida(z): z.caja(0,2,11,7,'m','n','a');z.f(1,0,'.rr..tt.a.','rrrrtttaaa')
def hierro(z): z.caja(0,3,11,6,'g','j','s');z.f(2,0,'..sss..','.sssgg.','sssgggg')
def madera(z): z.f(0,0,*['nmmmmmmmmcn','nnnnnnnnnnn','nmmmmmmmmcn']*3)
def medicina(z): z.caja(0,1,11,8,'c','e','w');z.r(5,2,2,6,'r');z.r(3,4,6,2,'r')
def pescado(z): z.caja(0,3,11,6,'m','n');z.f(0,0,'s.sss..ssss','sssssgsssws','s.sss..ssss')
def piedra(z): z.caja(0,2,6,7,'s','g','c');z.caja(5,0,6,9,'g','j','s')
def tabla(z): z.r(-9,2,28,2,'m');z.r(-9,4,28,1,'n');z.r(-9,5,28,2,'m');z.r(-9,7,28,1,'n');z.r(18,2,1,6,'c')
CARGAS=[comida,hierro,madera,medicina,pescado,piedra,tabla]

def corona(z): z.f(12,3,'a...a...a','aa.aaa.aa','aaaraaraa','bbbbbbbbb')

OFICIOS=[('cazador',arco,'tiza','pares'),('pescador',cana,'ambar','pares'),('carnicero',gancho,'tiza','raya'),('lenador',lena,'naranja','pares'),
    ('constructor',escalera,'ambar','pares'),('herrero',bombona,'naranja','brasa'),('guardia',escudo,'tiza','punto'),('sanador',botiquin,'tiza','cruz'),
    ('educador',libros,'ambar','aro'),('inventor',cables,'naranja','aro'),('explorador',petate,'ambar','raya'),('hogar',olla,'tiza','pares'),
    ('cantero',piedras,'naranja','punto'),('mando',estandarte,'naranja','pares'),
    ('constructor2',tablones,'tiza','punto'),('constructor3',cubo,'naranja','pares'),
    ('nadie',nada,'gris','pares'),('infancia',mochila,'ambar','pares')]+[('mando',estandarte,f'mando{i}','pares') for i in range(6)]

def pinta(oficio,gesto):
    n,carga,traje,ojo=oficio;z=Hoja();paso=(0,1,2,1,2,0,0,3,0)[gesto];golpe=gesto in (5,6)
    piernas(z,paso);z.dy=4 if paso==3 else 1 if paso==1 or gesto==6 else 0
    carga(z);cuerpo(z,traje,0 if paso in (0,3) else 1 if paso==1 else -1,not golpe);visera(z,'cierra' if gesto==8 else ojo)
    # Una chapa y un bolsillo: lo justo, que el pecho se quede liso.
    c,d,e=TRAJES[traje];z.r(17,21,3,1,e);z.r(17,23,2,1,d)
    if n=='mando': corona(z)
    if n=='infancia': gorro(z)
    if golpe: z.dy=0;util(z,n,traje,gesto==6)
    if gesto in (3,4): z.caja(19,20,10,8,'m','n','a');z.r(23,20,2,8,'n');z.r(21,24,2,2,'v')
    return z.a

def lleva(f):
    z=Hoja();z.dx,z.dy=19,20;f(z);z.dx=z.dy=0;z.r(20,25,2,2,'v');return z.a

def hoja():
    l=[np.concatenate([pinta(o,g) for g in range(len(GESTOS))],1) for o in OFICIOS]
    c=[lleva(f) for f in CARGAS]+[Hoja().a]*(len(GESTOS)-len(CARGAS))
    return np.concatenate(l+[np.concatenate(c,1)],0)

def fila(quienes,gestos,sube=.24,aire=8):
    """Una estampa de la cuadrilla en marcha, para enseñarla."""
    n=len(quienes);w=n*(W+aire)+40;h=int(H+w*sube+34);z=np.zeros((h,w,4),np.uint8);z[:]=RGB['k'];r=np.random.default_rng(4)
    for y in range(h):
        for x in r.integers(0,w,w//9): z[y,x:x+r.integers(2,4)]=(27,28,31,255)
    y0=H+6
    for x in range(w):
        a=int(y0+x*sube)+1+r.integers(0,2);b=a+24+r.integers(0,3);z[a:b,x]=RGB['a']
        if r.random()<.5: z[b:b+2,x]=RGB['b']
        for y in r.integers(a+2,b,1): z[y,x]=RGB['b']
    for i,(o,g) in enumerate(zip(quienes,gestos)):
        x=24+i*(W+aire);y=int(y0+(x+16)*sube)-SUELO+12
        for k in range(12):
            for j in range(2 if 1<k<10 else 1):
                if (k+j)%2 or k>5: z[y+SUELO+j-1,x+k]=RGB['b']
        s=pinta(OFICIOS[o],g);m=s[...,3]>0;z[y:y+H,x:x+W][m]=s[m]
    return z

if __name__=='__main__':
    aqui=os.path.dirname(os.path.abspath(__file__));sal=os.path.join(aqui,'../../assets/aldea/cuadrilla.webp')
    Image.fromarray(hoja()).save(sal,lossless=True,quality=100,method=6);print(sal,os.path.getsize(sal),'bytes')
    if len(sys.argv)>1:
        a=fila(range(8),[1,0,2,1,0,2,1,0]);b=fila(range(8,16),[1,0,2,4,3,1,0,1]);z=np.concatenate([a,b],0)
        Image.fromarray(z).resize((z.shape[1]*5,z.shape[0]*5),Image.NEAREST).save(sys.argv[1])
