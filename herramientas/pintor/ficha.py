"""`python3 ficha.py salida.png nombre…`: enseña piezas ya horneadas sobre hierba, con su sombra y, si se pide `nombre+n`, con nieve."""
import sys,json,os
from PIL import Image
O='../../assets/valle/';J=json.load(open(O+'piezas.json'));P=int(os.environ.get('P',88));C=int(os.environ.get('C',528))
def pon(f,n,r):
    i=Image.open(O+n+'.webp').convert('RGBA').resize((max(1,int(r[2]*P)),max(1,int(r[3]*P))));f.alpha_composite(i,(int(C/2+r[0]*P),int(C/2+r[1]*P)))
def una(n):
    n,_,nev=n.partition('+');f=Image.new('RGBA',(C,C),(226,234,242,255) if nev else (116,160,72,255));r=J[n]
    if len(r)>4:
        s=Image.open(O+n+'_s.webp').convert('RGBA');s.putalpha(s.getchannel('A').point(lambda v:int(v*.62)));s=s.resize((int(r[6]*P),int(r[7]*P)));f.alpha_composite(s,(max(0,int(C/2+r[4]*P)),max(0,int(C/2+r[5]*P))))
    pon(f,n,r)
    if nev and n+'_n' in J: pon(f,n+'_n',J[n+'_n'])
    return f.convert('RGB')
if __name__=='__main__':
    l=sys.argv[2:];k=min(6 if len(l)>12 else 4,len(l));o=Image.new('RGB',(C*k,C*((len(l)+k-1)//k)))
    for i,n in enumerate(l): o.paste(una(n),(i%k*C,i//k*C))
    o.save(sys.argv[1])
