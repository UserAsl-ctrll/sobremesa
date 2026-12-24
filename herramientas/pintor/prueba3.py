from edificios import *
from PIL import Image
import sys
def caja(f,w=6,h=6,S=44):
    L=Lienzo(w*2,h*2,S,7);suelo(L,lambda X,Y:1.3-np.abs(X-w)*0.9+(Y>h+3)*0-(Y<h+2.6)*3,None,.6,5)
    with L.en(w,h): f(L)
    return L.revela(.05,0)
if __name__=='__main__':
    q={'casas':[lambda L:cabana(L,1,0),lambda L:cabana(L,1,1),lambda L:cabana(L,2,0),lambda L:cabana(L,3,2),lambda L:tienda_de(L,0),lambda L:hoguera(L)],
       'obra':[lambda L:almacen(L,1),lambda L:almacen(L,3),lambda L:taller(L,1),lambda L:taller(L,3),lambda L:torre(L,1),lambda L:torre(L,3)],
       'mas':[lambda L:enfermeria(L,1),lambda L:enfermeria(L,3),lambda L:escuela(L,1),lambda L:escuela(L,3),lambda L:huerto(L,1),lambda L:huerto(L,3),lambda L:calabozo(L),lambda L:huerto(L,2),lambda L:torre(L,2)]}[sys.argv[1]]
    I=[Image.fromarray(caja(f)) for f in q];w=I[0].width;o=Image.new('RGB',(w*3,w*((len(I)+2)//3)))
    for i,a in enumerate(I): o.paste(a,(i%3*w,i//3*w))
    o.save('/tmp/claude-0/s/219635311933/scratchpad/p/ed_'+sys.argv[1]+'.png')
