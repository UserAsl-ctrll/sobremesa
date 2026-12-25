"""Un pintor de mapas vistos desde arriba. Cada cosa se dibuja con su color y con su altura; la luz, las sombras y la tinta salen de ahí.
Unidad: la casilla (lo que ocupa una persona). La luz viene del noreste."""
import numpy as np, skia
from scipy import ndimage as nd
from scipy.spatial import Voronoi
from math import *

TINTA=(38,24,26)
def _val(x,y,s):
    n=(x.astype(np.int64)*374761393+y.astype(np.int64)*668265263+s*1274126177)&0xffffffff
    n=((n^(n>>13))*1274126177)&0xffffffff
    return ((n^(n>>16))&0xffff)/65535.0
def ruido(x,y,s=0):
    x=np.asarray(x,float);y=np.asarray(y,float)
    i=np.floor(x);j=np.floor(y);u=x-i;v=y-j;u=u*u*(3-2*u);v=v*v*(3-2*v)
    return (_val(i,j,s)*(1-u)+_val(i+1,j,s)*u)*(1-v)+(_val(i,j+1,s)*(1-u)+_val(i+1,j+1,s)*u)*v
def fbm(x,y,s=0,n=4):
    t=0;a=.5;k=0
    for o in range(n): t=t+a*ruido(x*2**o,y*2**o,s+o*17);k+=a;a*=.5
    return t/k
def paso(a,b,x): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mez(a,b,t):
    t=np.asarray(t)[...,None];return np.asarray(a,float)*(1-t)+np.asarray(b,float)*t
def tono(c,f): return tuple(int(max(0,min(255,v*f))) for v in c)
def col(c,a=255): return skia.Color(int(c[0]),int(c[1]),int(c[2]),int(a))

class Lienzo:
    def __init__(s,w,h,S=40,semilla=1):
        s.w,s.h,s.S=w,h,S;s.W,s.H=int(w*S),int(h*S);s.r=np.random.default_rng(semilla)
        s.c=np.zeros((s.H,s.W,4),np.uint8);s.z=np.zeros((s.H,s.W,4),np.uint8);s.l=np.zeros((s.H,s.W,3),np.float32)
        s.sc=skia.Surface(s.c,colorType=skia.kRGBA_8888_ColorType);s.sz=skia.Surface(s.z,colorType=skia.kRGBA_8888_ColorType)
        s.C=s.sc.getCanvas();s.Z=s.sz.getCanvas()
        for q in (s.C,s.Z): q.scale(S,S)
        s.base=0;s.luces=[];s.cel=False;s.camas=[];s.fase=None;s.calla=False
    def en(s,x,y,g=0,e=1):
        class K:
            def __enter__(k):
                for q in (s.C,s.Z): q.save();q.translate(x,y);q.rotate(degrees(g));q.scale(e,e)
            def __exit__(k,*a):
                for q in (s.C,s.Z): q.restore()
        return K()
    def dentro_de(s,p):
        """Recorta el color y la altura a esa forma, hasta que acabe el `with`."""
        class K:
            def __enter__(k): [(q.save(),q.clipPath(p,True)) for q in (s.C,s.Z)]
            def __exit__(k,*a): [q.restore() for q in (s.C,s.Z)]
        return K()
    # ---- Trazos
    def _tiembla(s,p,a=.018):
        q=skia.Path();m=skia.PathMeasure(p,False)
        while True:
            L=m.getLength()
            if L>0:
                n=max(22,int(L/.13));t0=s.r.uniform(0,99)
                pts=[]
                for k in range(n+1):
                    r=m.getPosTan(L*k/n)
                    o,t=r if isinstance(r,tuple) else (r[0],r[1])
                    d=(float(ruido(t0+k*min(.5,L/n*2.2),.5))-.5)*2*a
                    pts.append(skia.Point(o.x()-t.y()*d,o.y()+t.x()*d))
                q.addPoly(pts,m.isClosed())
            if not m.nextContour(): break
        return q
    def tinta(s,p,g=.05,a=235,c=TINTA,tiembla=.018):
        q=s._tiembla(p,tiembla) if tiembla else p
        P=skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=g,Color=col(c,a),StrokeCap=skia.Paint.kRound_Cap,StrokeJoin=skia.Paint.kRound_Join)
        if not s.calla: s.C.drawPath(q,P)
    def alto(s,p,h,blur=0):
        v=int(max(0,min(255,(s.base+h)*40)))
        P=skia.Paint(AntiAlias=True,Color=skia.Color(v,v,v))
        if blur: P.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,blur))
        if not s.calla: s.Z.drawPath(p,P)
    def mancha(s,p,c,a=255,blur=0,modo=None):
        P=skia.Paint(AntiAlias=True,Color=col(c,a))
        if blur: P.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,blur))
        if modo: P.setBlendMode(modo)
        if not s.calla: s.C.drawPath(p,P)
    def pieza(s,p,c,h=.3,g=.05,canto=.16,brillo=.5,sombra=.55,dentro=None):
        """Un cuerpo: color, oscuro hacia el suroeste, luz al noreste y su línea."""
        if s.cel: return s._cel(p,c,h,g,canto,brillo,sombra,dentro)
        s.mancha(p,c);s.alto(p,h)
        s.C.save();s.C.clipPath(p,True)
        if dentro: dentro()
        def ribete(dx,dy,k,a):
            q=skia.Path(p);q.offset(dx,dy)
            P=skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=canto*1.6,Color=col(k,a),MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,canto*.55))
            if not s.calla: s.C.drawPath(q,P)
        if sombra: ribete(-canto*.35,canto*.35,tono(c,.32),int(200*sombra))
        if brillo: ribete(canto*.45,-canto*.45,tuple(min(255,v*1.25+38) for v in c),int(190*brillo))
        s.C.restore()
        if g: s.tinta(p,g)
    def _cel(s,p,c,h,g,canto,brillo,sombra,dentro):
        """Lo mismo, a tinta: sombra y luz de borde duro y línea gruesa. Es como se pintan las fichas."""
        s.mancha(p,c);s.alto(p,h);s.C.save();s.C.clipPath(p,True)
        if dentro: dentro()
        def borde(d,k,a):
            q=skia.Path(p);q.offset(d,-d);s.C.save();s.C.clipPath(q,skia.ClipOp.kDifference,True);s.mancha(p,k,a);s.C.restore()
        if sombra: borde(canto*.85,tono(c,.68),255)
        if brillo and canto>.045: borde(-canto*.4,tuple(min(255,v*1.14+18) for v in c),int(min(255,360*brillo)))
        s.C.restore()
        if g: s.tinta(p,g*1.3,255,(26,18,22),.006)
    def imagen(s,rgba,h,x,y,w,hh):
        """Pega una estampa hecha a píxeles, con su altura."""
        if s.calla: return
        i=skia.Image.fromarray(np.ascontiguousarray(rgba),colorType=skia.kRGBA_8888_ColorType,copy=True) if True else None
        o=skia.SamplingOptions(skia.CubicResampler.Mitchell())
        s.C.drawImageRect(i,skia.Rect.MakeXYWH(x,y,w,hh),o)
        k=np.zeros_like(rgba);v=np.clip((h+s.base)*40,0,255).astype(np.uint8)
        a=(rgba[...,3]>110);k[...,0]=k[...,1]=k[...,2]=v;k[...,3]=np.where(a,255,0);k[~a]=0
        s.Z.drawImageRect(skia.Image.fromarray(np.ascontiguousarray(k),colorType=skia.kRGBA_8888_ColorType,copy=True),skia.Rect.MakeXYWH(x,y,w,hh),skia.SamplingOptions(skia.FilterMode.kLinear))
    def luz(s,x,y,r,f=1.,c=(255,190,110)):
        m=s.C.getTotalMatrix();p=m.mapXY(x,y);s.luces.append((p.x(),p.y(),r*s.S,f,c))
    # ---- Revelado: aquí se vuelve pintura
    def revela(s,rejilla=.07,vineta=.5):
        S=s.S;c=s.c[...,:3].astype(np.float32);z=s.z[...,0].astype(np.float32)/40
        # Sombra arrojada, blanda en la punta.
        som=np.zeros_like(z);pend=1.45
        for k in range(2,int(3.4*S),2):
            d=int(k*.76);e=int(k*.65);q=np.zeros_like(z)
            if d>=s.W or e>=s.H: break
            q[e:,:-d if d else None]=z[:s.H-e,d:]
            som=np.maximum(som,np.clip((q-z-k/S*pend)*5,0,1))
        som=nd.gaussian_filter(som,S*.035)
        # Rincones: oscuro donde lo de alrededor está más alto.
        ao=np.clip(nd.gaussian_filter(z,S*.13)-z,0,1.2)*.55+np.clip(nd.gaussian_filter(z,S*.5)-z,0,1.6)*.34
        ao=np.clip(ao,0,.62)
        f=(1-.56*som)*(1-ao)
        tin=np.stack([f**1.12,f**1.02,f**.84],-1)
        c=c*tin
        yy,xx=np.mgrid[0:s.H,0:s.W].astype(np.float32)
        for x,y,r,fu,k in s.luces:
            x0,x1,y0,y1=[int(v) for v in (max(0,x-r),min(s.W,x+r),max(0,y-r),min(s.H,y+r))]
            if x1<=x0 or y1<=y0: continue
            d=np.hypot(xx[y0:y1,x0:x1]-x,yy[y0:y1,x0:x1]-y)/r;g=(np.clip(1-d,0,1)**1.7*fu)[...,None]
            t=c[y0:y1,x0:x1];c[y0:y1,x0:x1]=t*(1+g*np.array(k)/255*.75)+g*np.array(k)*.10
        # Aguadas y pincelada sobre todo el papel.
        X,Y=xx/S,yy/S
        a=fbm(X*.16,Y*.16,5,3);b=fbm(X*3.2+fbm(X,Y,8,2)*3,Y*1.4,9,3)
        c*=(.86+.28*a)[...,None]*(.955+.09*b)[...,None]
        if rejilla:
            m=np.minimum(np.abs((X+.5)%1-.5),np.abs((Y+.5)%1-.5));c*=(1-rejilla*1.5*(m<.016))[...,None]
        if vineta:
            d=np.maximum(np.abs(X/s.w-.5),np.abs(Y/s.h-.5))*2;v=paso(.72,1.05,d+(a-.5)*.3)*vineta;c*=(1-v)[...,None]*1.0;c+=v[...,None]*np.array([6,10,22])
        g=c.mean(-1,keepdims=True);c=g+(c-g)*.90;return np.clip(c*np.array([1.03,1.0,.97]),0,255).astype(np.uint8)

# ---------------------------------------------------------------- Formas
def rect(x,y,w,h,r=0):
    p=skia.Path();R=skia.Rect.MakeXYWH(x,y,w,h);p.addRoundRect(R,r,r) if r else p.addRect(R);return p
def circ(x,y,r): return skia.Path.Circle(x,y,r)
def poli(l,cierra=True): p=skia.Path();p.addPoly([skia.Point(*map(float,q)) for q in l],cierra);return p
def suave(l,cierra=True):
    n=len(l);p=skia.Path()
    if cierra:
        m=[((l[i][0]+l[(i+1)%n][0])/2,(l[i][1]+l[(i+1)%n][1])/2) for i in range(n)]
        p.moveTo(*m[-1])
        for i in range(n): p.quadTo(l[i][0],l[i][1],m[i][0],m[i][1])
        p.close()
    else:
        p.moveTo(*l[0])
        for i in range(1,n-1): p.quadTo(l[i][0],l[i][1],(l[i][0]+l[i+1][0])/2,(l[i][1]+l[i+1][1])/2)
        p.lineTo(*l[-1])
    return p
def canto(r,x,y,a,b,n=8,raro=.16,roma=.5):
    """Una piedra: polígono irregular con las esquinas gastadas."""
    g=r.uniform(0,6.28);l=[]
    for k in range(n):
        t=g+(k+r.uniform(-.25,.25))/n*2*pi;q=1+r.uniform(-raro,raro);l.append((x+cos(t)*a*q,y+sin(t)*b*q))
    p=skia.Path()
    for i in range(n):
        A,B,C=l[i-1],l[i],l[(i+1)%n];u=(B[0]+(A[0]-B[0])*roma*.5,B[1]+(A[1]-B[1])*roma*.5);v=(B[0]+(C[0]-B[0])*roma*.5,B[1]+(C[1]-B[1])*roma*.5)
        p.moveTo(*u) if i==0 else p.lineTo(*u)
        p.quadTo(B[0],B[1],v[0],v[1])
    p.close();return p
def linea(*l): return poli(l,False)

# ---------------------------------------------------------------- Piezas sueltas
def revela_pieza(L,papel=True):
    """Lo mismo que `revela`, pero suelto: devuelve el dibujo con transparencia y, aparte, la sombra que echa en el suelo."""
    S=L.S;a=L.c[...,3].astype(np.float32)/255;c=L.c[...,:3].astype(np.float32);z=L.z[...,0].astype(np.float32)/40;som=np.zeros_like(z)
    for k in range(2,int(3.4*S),2):
        d=int(k*.76);e=int(k*.65);q=np.zeros_like(z)
        if d>=L.W or e>=L.H: break
        q[e:,:-d if d else None]=z[:L.H-e,d:];som=np.maximum(som,np.clip((q-z-k/S*1.45)*5,0,1))
    som=nd.gaussian_filter(som,S*.035)
    ao=np.clip(np.clip(nd.gaussian_filter(z,S*.13)-z,0,1.2)*.55+np.clip(nd.gaussian_filter(z,S*.5)-z,0,1.6)*.34,0,.62)
    f=(1-.56*som)*(1-ao);luz=1-.42*(som>.5) if L.cel else f;c=c*np.stack([luz**1.12,luz**1.02,luz**.84],-1);yy,xx=np.mgrid[0:L.H,0:L.W].astype(np.float32)
    for x,y,r,fu,k in L.luces:
        g=(np.clip(1-np.hypot(xx-x,yy-y)/r,0,1)**1.7*fu)[...,None];c=c*(1+g*np.array(k)/255*.75)+g*np.array(k)*.10
    if papel and not L.cel: c*=(.955+.09*fbm(xx/S*3.2+fbm(xx/S,yy/S,8,2)*3,yy/S*1.4,9,3))[...,None]
    g=c.mean(-1,keepdims=True);c=(g+(c-g)*.90)*np.array([1.03,1.0,.97])
    o=np.zeros((L.H,L.W,4),np.uint8);o[...,:3]=np.clip(c,0,255);o[...,3]=a*255
    q=np.clip((1-f)/.62,0,1);q=np.where(a>.6,np.maximum(q,.9*a*(z>.12)),q);s=np.zeros((L.H,L.W,4),np.uint8);s[...,:3]=(10,13,28);s[...,3]=q*255
    return o,s
