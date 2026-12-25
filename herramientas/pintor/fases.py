"""Un edificio a medio hacer. De cada uno salen dos piezas más: `_a`, el suelo con sus cimientos, y `_b`, las paredes en pie y todavía sin muebles.

No hay nada que dibujar aparte: se pinta el edificio de siempre con el pincel callado, y solo suena lo que toca en cada fase."""
import edificios as E
from cosas import *
SUELO=('suelo_de','tarima','tablas','losas','porche','escalon')
PARED=('muro','sillar','viga','poste','rollo','viento','tejadillo','chimenea','cerca','reja','bancal','redondel','hogar')
def _suena(f,como=None):
    def g(L,*a,**k):
        v,L.calla=L.calla,False
        try: return (como or f)(L,*a,**k)
        finally: L.calla=v
    return g
def _zocalo(L,x0,y0,x1,y1,*a,**k):
    """La primera hilada: un madero sobre piedras."""
    T=hypot(x1-x0,y1-y0)
    with L.en(x0,y0,atan2(y1-y0,x1-x0)):
        L.pieza(rect(-.1,-.17,T+.2,.34,.04),(150,140,134),.2,.045,.07);L.pieza(rect(0,-.09,T,.18,.03),tono(TRONCO,1.0),.34,.03,.05)
        for i in range(int(T/.62)+1): L.tinta(linea((i*.62,-.17),(i*.62,-.09)),.02,150,tiembla=0);L.tinta(linea((i*.62+.3,.09),(i*.62+.3,.17)),.02,150,tiembla=0)
def a_medias(L,f,fase,torre=False):
    """Pinta `f` como está en esa fase. Una torre empieza por las patas y no por el suelo."""
    abre=SUELO if fase=='a' else SUELO+PARED;cambia={}
    if fase=='a': cambia=dict(muro=_zocalo,sillar=_zocalo,poste=lambda L,x,y,l=.36,k=VIGA,h=1:poste(L,x,y,l*.8,k,.6))
    if torre and fase=='a': abre=('viga',);cambia={}
    antes={n:getattr(E,n) for n in set(SUELO+PARED)}
    try:
        for n in abre: setattr(E,n,_suena(antes[n]))
        for n,g in cambia.items(): setattr(E,n,_suena(antes[n],g))
        L.calla=True;f(L)
    finally:
        for n,g in antes.items(): setattr(E,n,g)
        L.calla=False;L.luces=[];L.camas=[]
