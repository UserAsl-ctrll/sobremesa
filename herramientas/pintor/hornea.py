"""Hornea las piezas del valle: `python3 hornea.py` las hace todas; `python3 hornea.py arbol mata`, solo las que empiezan así.

Cada pieza es una línea en `PIEZAS`: nombre → (medio ancho, medio alto, píxeles por casilla del pintor, dibujo). Una casilla del juego son
dos del pintor. De cada una salen dos imágenes: `nombre.webp` y su sombra, `nombre_s.webp`. `piezas.json` dice lo que miden."""
import json,os,sys
from multiprocessing import Pool
from PIL import Image
from gente import *
from fases import a_medias
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/valle/')
PIEZAS={};NIEVE={};AIRE=.8 # margen alrededor, para que no se corte ninguna sombra; lo vacío se recorta luego
def pieza(n,w,h,f,S=44): PIEZAS[n]=(w+AIRE,h+AIRE,S,f)
def estampa(L,o,r): L.imagen(o[0],o[1]+1.2,-r*1.3,-r*1.3,r*2.6,r*2.6)

# ---- Lo que crece. Las estaciones van como en `Tiempo`: otoño, primeras nieves, invierno, primavera.
for t,nieve in enumerate((0,.45,1.3,0)):
    for v in range(9):
        def f(L,v=v,t=t,nieve=nieve):
            R=[3,2.8,2.7,3,2.6][v] if v<5 else 2.7
            if v>4: return estampa(L,abeto(L,R,ABETOS[v-5],v+3,nieve),R)
            k=OCRES[{1:0,3:2,4:1}[v]] if t<2 and v in (1,3,4) else [tono(q,.82) for q in COPAS[v]] if t==2 else COPAS[v]
            estampa(L,copa(L,R,k,v+3,nieve),R)
        pieza(f'arbol{v}{t}',4.6,4.6,f,36)
    for v in range(10):
        def f(L,v=v,t=t,nieve=nieve):
            seco=t<3;k=((172,150,82) if seco else (98,150,66))
            if v in (0,5): planta(L,0,0,.85 if v else 1,v+2,(120,132,70) if seco else (58,128,84))
            elif v in (1,3,6):
                r=[0,.95,0,.8,0,0,1.1][v];p=([((168,150,78),(116,104,58),(74,70,50),(40,42,42)),OCRES[1]][v==3] if seco else [((104,158,74),(60,112,60),(34,78,56),(20,50,46)),COPAS[1]][v==6]);o,z=copa(L,r,p,v+20,nieve);L.imagen(o,z*.8+.2,-r*1.3,-r*1.3,r*2.6,r*2.6)
                if v==3: [L.pieza(circ(cos(i*2.4)*.12*(i+1)**.8,sin(i*2.4)*.12*(i+1)**.8,.07),(206,64,60),1.1,.024,.03) for i in range(8)]
            elif v==2: hierbajo(L,0,0,3,k,.8)
            elif v==4: hierbajo(L,0,0,4,k,.4,8) if seco else flores(L,0,0,(236,226,240),5)
            elif v==7: hierbajo(L,0,0,9,k,.4,8) if seco else flores(L,0,0,(236,176,84),9)
            elif v==8: setas(L,0,0,3) if not nieve else [piedra(L,-.3+i*.36,(i%2)*.3,.22,s=i) for i in range(3)]
            else: [pena(L,x,y,a,a*.85,s=int(a*99),h=.4,nieve=nieve>.7) for x,y,a in ((-.35,.1,.42),(.42,-.2,.32),(.3,.45,.24))];hierbajo(L,-.6,.45,2,k,.35,7)
        pieza(f'mata{v}{t}',1.8,1.8,f,44)
for n in (0,1):
    for v in range(8): pieza(f'piedra{v}{n}',3,3,lambda L,v=v,n=n:pena(L,0,0,2,[1.7,1.55,1.8,1.45][v%4],s=v*7+2,nieve=n),40)
    pieza(f'tocon{n}',1,1,lambda L,n=n:tocon(L,0,0,.55,n));pieza(f'tronco{n}',2.2,1.2,lambda L,n=n:tronco(L,0,0,2.8,.32,.1,3,musgo=not n,nieve=n))

# ---- Los edificios: nombre y nivel; con «z», la versión sin cuartos de fuera, para cuando hay vecinos pegados. `NIEVE`, desde qué altura cuaja.
def casa(n,f,desde=1.42,w=6): pieza(n,w,6,f,46);NIEVE[n]=desde
for n in (1,2,3):
    for v in range(3):
        for q in ('','z')[:1 if n==1 else 2]: casa(f'cabana{n}{v}{q}',lambda L,n=n,v=v,q=q:cabana(L,n,v,bool(q)))
    for q in ('','z'):
        if n==1 and q: continue
        for k,f in (('almacen',almacen),('taller',taller),('enfermeria',enfermeria),('escuela',escuela)): casa(f'{k}{n}{q}',lambda L,f=f,n=n,q=q:f(L,n,0,bool(q)))
        casa(f'huerto{n}{q}',lambda L,n=n,q=q:huerto(L,n,0,bool(q)),.15 if n<3 else .7)
    casa(f'torre{n}',lambda L,n=n:torre(L,n),(2.6,3.1,2.55)[n-1],4.6)
for v in range(4): casa(f'tienda{v}',lambda L,v=v:tienda_de(L,v),.5,4.6)
casa('calabozo1',calabozo);pieza('hoguera1',3.2,3.2,hoguera,46)
# Los de nivel 1, además, a medio hacer.
for n in [n for n in PIEZAS if n in ('almacen1','taller1','enfermeria1','escuela1','torre1','huerto1','calabozo1') or n[:-1] in ('cabana1','tienda')]:
    for q in 'ab': pieza(f'{n}_{q}',*[v-AIRE for v in PIEZAS[n][:2]],lambda L,f=PIEZAS[n][3],q=q,t=n=='torre1':a_medias(L,f,q,t),46)
casa('andamio',andamio,1.0);pieza('solar',3.4,3.4,solar,40);[pieza(f'palada{v}',1.9,1.1,lambda L,v=v:nieve_apartada(L,v),44) for v in (0,1)]

# ---- Muralla, máquinas y trastos. Con `n`, además su nieve por encima, desde esa altura.
def cosa(n,w,h,f,nieva=None,S=44):
    pieza(n,w,h,f,S)
    if nieva is not None: NIEVE[n]=nieva
for v in range(6): cosa(f'palo{v}',2.2,2.6,lambda L,v=v:palo(L,v),2)
for v in range(4): cosa(f'sillar{v}',2.6,2.8,lambda L,v=v:sillares(L,v),2);cosa(f'estacas{v}',2.4,2.4,lambda L,v=v:estacas(L,v),.4)
cosa('pasarela',1.4,1.4,pasarela,1.5);cosa('hoja',3.6,2.4,hoja);cosa('pilar',2.6,3,pilar)
cosa('catapulta',2.4,2.2,catapulta);cosa('escorpion0',2.6,2.8,lambda L:escorpion(L,0));cosa('escorpion1',2.6,2.8,lambda L:escorpion(L,1));cosa('canon',2.4,1.8,canon)
for v in (0,1): cosa(f'brazo{v}',3.4,2,lambda L,v=v:cuchara(L,v))
cosa('corral',3,4.6,corral,.7);cosa('columpio',2.6,2.4,columpio,1.4);cosa('asiento',1.2,1,asiento);cosa('tendedero',3.4,2.6,tendedero);cosa('caldero',2,2,caldero);cosa('muneco',2.2,2.2,muneco);cosa('trineo',3,1.8,trineo);cosa('carro',3.2,1.9,carreta);cosa('carro0',3.2,1.9,lambda L:carreta(L,False))
cosa('muelle',3.4,8.8,muelle,.4);cosa('barco0',2.6,2,balsa);cosa('barco1',3,2.6,bote);cosa('barco2',8,4.6,barco)
for v in range(5): cosa(f'tumba{v}',1.4,2,lambda L,v=v:tumba(L,v),.35)
for q in ('madera','piedra','comida'):
    for k in range(1,6): cosa(f'pila_{q}{k}',2.2,2,lambda L,q=q,k=k:pila(L,q,k),.2)
cosa('tajo',1.4,1.4,tajo);cosa('yunque',1.4,1.4,lambda L:yunque(L,0,0));cosa('banco',.8,1.6,lambda L:tronco(L,0,0,1.8,.24,pi/2,4));cosa('mesa',1.6,1.8,lambda L:mesa(L,0,0,1.3,2.0));cosa('encerado',1.2,2,lambda L:[pizarra(L,0,0,2.0) for _ in [L.C.rotate(90),L.Z.rotate(90)][:1]])
# ---- Sobre ruedas
for n,w,h,f in (('coche',3.4,3.2,coche),('autobus',5,3.2,autobus),('camion',4.8,3.6,camion),('tractor',3.4,3.2,tractor),('ambulancia',4.8,3.2,ambulancia),('caravana',4.6,4.4,caravana),('contenedor',4,3.8,contenedor)): cosa('l_'+n,w,h,f,.85)
cosa('l_tren',10,3,vagon,1.8,36)

# ---- Los sitios del valle: `l_` y el nombre que usan `aldea_capas` y `aldea_visita`.
for n,w,h,f,nv in (('piso',5.4,5.4,piso,1.42),('casa',4.4,4.2,ruina,1.42),('garaje',3.8,3.8,garaje,1.42),('granero',4.6,4.8,granero,1.42),('silo',3.6,3.8,silo,1.5),('casita',5.6,4.6,casita,1.42),('gallinas',3,4.6,gallinas,.7),('pozo',2.2,2.2,lambda L:pozo(L,0,0,1.2),.6),('hospital',7,6,hospital,1.42),('farmacia',4,4.4,farmacia,1.2),('tiendita',4.2,4.8,tiendita,1.2),('biblioteca',6.2,5.8,biblioteca,1.42),('quiosco',3,3.2,quiosco,1.0),('estatua',2.8,2.8,estatua,.7),('barracon',5,4.2,barracon,1.42),('iglu',3.8,4.4,iglu,None),('focas',4,3.6,focas,None),('cueva',5,4.6,cueva,.9),('varada',4.2,3.6,varada,.4),('secadero',3.2,3.4,secadero,None),('faro',5,5,faro,.55),('plaza_democracia',4.6,4.6,plaza_democracia,.4),('plaza_dictadura',4,4,plaza_dictadura,1.5),('plaza_comunismo',5.2,5.2,plaza_comunismo,None),('arcos',4,3.2,arcos,.6),('tiendas',5.6,5.8,tiendas,.7)): cosa('l_'+n,w,h,f,nv)
for n,v in enumerate(VIEJAS): cosa(f'l_vieja{n}',4.4,4.4,lambda L,n=n,v=v:vieja(L,*v,n+1),1.42)
for n in range(3): cosa(f'l_cuerda{n}',3.2,1.6,lambda L,n=n:cuerda(L,n),1.1)
for n,k,q in (('comida',(206,116,56),[(196,64,50),(208,168,74),(116,150,68),(206,116,56)]),('madera',(150,104,68),[(150,104,68),(178,136,88)]*2),('medicina',(84,164,116),[(150,200,170),(214,214,206)]*2),('hierro',(106,120,148),[(140,148,170),(112,116,132)]*2)): cosa('l_puesto_'+n,3.4,3,lambda L,k=k,q=q:puesto(L,k,q),1.2)
# ---- Las curiosidades
for n,w,h,f in (('pinguino',1.6,1.6,pinguino),('pinguino0',1.6,1.6,lambda L:pinguino(L,False)),('maleta',1.2,1.2,maleta),('hoyo0',1.8,1.8,lambda L:hoyo(L,0)),('hoyo1',1.8,1.8,lambda L:hoyo(L,1)),('cartel',1.6,1.8,cartel),('sofa',1.8,1.4,lambda L:sofa(L,0,0,0,0,2.2)),('tele',1.6,1.8,lambda L:tele(L,0,0)),('yeti',4,3.4,yeti),('helado',2.6,2.8,helado),('semaforo0',1.8,3,lambda L:semaforo(L,0)),('semaforo1',1.8,3,lambda L:semaforo(L,1)),('ovni',3.4,3.6,ovni),('esquis',2.4,3,esquis),('angel',5,3.2,angel),('nessie',5.6,4.4,nessie)): cosa('g_'+n,w,h,f)
cosa('g_globo',7.6,7.8,globo_,None,30)
# ---- Fichas
F=72
for f in (cuerpo,brazo,brazo_l,ante,ante_l,puno,palma,pierna,talon,pecho,cinto,cara,dormida,manta,fogonazo,carretilla,pata): cosa('f_'+f.__name__,2.1,1.6,f,None,F)
cosa('f_saco',1.9,1.6,saco_dormir,None,F);cosa('f_ala',1.9,1.6,ala_cuervo,None,F)
for v in range(4): cosa(f'f_pelo{v}',1.4,1.2,lambda L,v=v:pelo(L,v),None,F);cosa(f'f_sueno{v}',1.2,1.2,lambda L,v=v:pelo_dormido(L,v),None,F)
OF=['cazador','lenador','pescador','explorador','cantero','constructor','guardia','herrero','inventor','sanador','educador','carnicero','hogar']
for q in OF+['bobo','corona']: cosa('f_gorro_'+q,1.5,1.5,lambda L,q=q:gorro(L,q),None,F)
for q in OF+['nadie','lider','capa']: cosa('f_traje_'+q,1.9,1.5,lambda L,q=q:traje(L,q),None,F)
for q in OF+['palo','cuchillo','lanza','hacha','arco','ballesta','mosquete']: cosa('f_util_'+q,2.8,1.8,lambda L,q=q:util(L,q),None,F)
for q in ('madera','tabla','pescado','piedra','hierro','medicina','comida'): cosa('f_carga_'+q,1.4,1.8,lambda L,q=q:carga(L,q),None,F)
for q in ('andante','corredor','bruto','chillon','hinchado','topo','jefe'):
    for v in range(3 if q=='andante' else 1):
        for p,f in (('muerto',lambda L,q=q,v=v:muerto(L,v,q)),('seta',lambda L,q=q,v=v:seta(L,v,q)),('bicho',lambda L,q=q,v=v:bicho(L,v,q))): cosa(f'f_{p}_{q}{v}',2.4,2.2,f,None,F)
for q,m in (('perro',3),('gallina',2),('cabra',1),('ciervo',1),('conejo',2),('lobo',1),('cuervo',1)):
    for v in range(m): cosa(f'f_{q}{v}',2,1.6,lambda L,q=q,v=v:animal(L,q,v),None,F)

def hornea(n):
    w,h,S,f=PIEZAS[n];L=Lienzo(w*2,h*2,S,sum(map(ord,n)));L.cel=n.startswith('f_')
    with L.en(w,h): f(L)
    o,s=revela_pieza(L);a=np.maximum(o[...,3],s[...,3])>3;y=np.where(a.any(1))[0];x=np.where(a.any(0))[0];b=o[...,3]>3;(b[0].any() or b[-1].any() or b[:,0].any() or b[:,-1].any()) and print(n,'se sale de su lienzo');y2=np.where(b.any(1))[0];x2=np.where(b.any(0))[0]
    # Se recorta lo vacío. La sombra va a la mitad de tamaño: es blanda.
    i=Image.fromarray(o[y2[0]:y2[-1]+1,x2[0]:x2[-1]+1]);i.save(f'{OUT}{n}.webp',quality=84,alpha_quality=80,method=4)
    x0,y0,W,H=x[0],y[0],x[-1]+1-x[0],y[-1]+1-y[0];q=Image.fromarray(s[y0:y0+H,x0:x0+W]).resize((max(1,W//2),max(1,H//2)),Image.BOX);q.save(f'{OUT}{n}_s.webp',quality=40,alpha_quality=100,method=4)
    k=lambda v,m:round((v/S-m)/2,3);t=lambda v:round(v/S/2,3)
    r=[(n,None)]
    if n in NIEVE:
        e=cuaja(L,NIEVE[n],AIRE);a=e[...,3]>8;Y=np.where(a.any(1))[0];X=np.where(a.any(0))[0];e=Image.fromarray(e[Y[0]:Y[-1]+1,X[0]:X[-1]+1]);e.save(f'{OUT}{n}_n.webp',quality=70,alpha_quality=70,method=4);r.append((n+'_n',[k(X[0],w),k(Y[0],h),t(e.width),t(e.height)]))
    r[0]=(n,[k(x2[0],w),k(y2[0],h),t(i.width),t(i.height),k(x0,w),k(y0,h),t(W),t(H)]+[round(v/2,3) if i%3<2 else round(v,3) for i,v in enumerate(L.camas)])
    return r
if __name__=='__main__':
    q=sys.argv[1:];l=[n for n in PIEZAS if not q or any(n.startswith(p) for p in q)];J=OUT+'piezas.json';d=json.load(open(J)) if os.path.exists(J) else {}
    with Pool(4) as p: [d.update(r) for r in p.map(hornea,l,chunksize=1)]
    d={n:v for n,v in d.items() if n.removesuffix('_n') in PIEZAS};json.dump(d,open(J,'w'),separators=(',',':'),sort_keys=True)
    print(len(l),'piezas;',len(d),'en total;',sum(os.path.getsize(OUT+f) for f in os.listdir(OUT))//1024,'KB')
