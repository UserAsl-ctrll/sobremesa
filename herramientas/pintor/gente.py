"""La gente, desde arriba: cabeza y gorro grandes, abrigo liso, manos que se ven y botas que asoman. Mira hacia la derecha.

Un cuerpo son piezas sueltas que el juego junta y mueve: piernas, brazos (`brazo`, del hombro al codo; `ante`, del codo a la muñeca), manos,
torso, traje del oficio y cabeza. Todas a la misma escala, en casillas del pintor: los hombros están en (0, ±.54).
Lo que cambia de color de una persona a otra (abrigo, manos, cara y pelo) va en blanco, y el juego lo tiñe. Lo demás ya lleva su color.
Tres tonos por cosa (luz, color y sombra), línea gorda por fuera y las justas por dentro. Un oficio nuevo es un caso en `gorro`, `traje` y `util`."""
from fichas import *
def une(*l):
    p=l[0]
    for q in l[1:]: p=skia.Op(p,q,skia.PathOp.kUnion_PathOp)
    return p
def pliegue(L,*pts,g=.036,a=150): L.tinta(suave(pts,False) if len(pts)>2 else linea(*pts),g,a,ORILLO,.004)
def ovalo(x,y,a,b=None,g=0,n=16): b=b or a;return suave([(x+cos(t)*a*cos(g)-sin(t)*b*sin(g),y+cos(t)*a*sin(g)+sin(t)*b*cos(g)) for t in np.arange(n)*2*pi/n])
def tubo(x0,y0,x1,y1,a,b): d=atan2(y1-y0,x1-x0);c,s=cos(d),sin(d);T=hypot(x1-x0,y1-y0);return une(circ(x0,y0,a),circ(x1,y1,b),poli([(x0+u*c-v*s,y0+u*s+v*c) for u,v in ((0,-a),(T,-b),(T,b),(0,a))]))
def manga(L,p,h,g=.0):
    """Una manga sin su línea: la línea es otra pieza que va debajo, y así el codo no tiene costura."""
    L.mancha(p,BL);L.alto(p,h);L.C.save();L.C.clipPath(p,True)
    L.mancha(rect(-1,.075,3,1),tono(BL,.7));L.mancha(rect(-1,-1,3,.89),(255,255,255));L.C.restore()
def filo(L,p,g=.15): L.mancha(p,ORILLO);L.tinta(p,g,255,ORILLO,0)
BRAZO=tubo(0,0,.44,0,.2,.18);ANTE=tubo(0,0,.24,0,.18,.17)
def brazo(L): manga(L,BRAZO,.7);pliegue(L,(.1,-.1),(.17,0),(.14,.1))
def brazo_l(L): filo(L,BRAZO)
def ante(L): manga(L,ANTE,.74);L.pieza(suave([(.17,-.21),(.33,-.21),(.37,0),(.33,.21),(.17,.21),(.14,0)]),tono(BL,.93),.8,.05,.06)
def ante_l(L): filo(L,ANTE)
def puno(L):
    """La mano cerrada: cuatro nudillos y el pulgar cruzado."""
    d=[circ(.14,y,.085) for y in (-.165,-.055,.055,.165)];L.pieza(une(suave([(-.2,-.17),(.0,-.25),(.16,-.24),(.16,.24),(.0,.25),(-.2,.17)]),*d),BL,.86,.052,.07)
    for y in (-.11,0,.11): pliegue(L,(.06,y),(.21,y),g=.034,a=200)
    L.pieza(suave([(-.12,.12),(-.02,.22),(.08,.12),(.08,-.02),(.0,-.06),(-.1,.0)]),BL,.9,.04,.04)
def palma(L):
    """La mano abierta, que sujeta, empuja o se cae."""
    d=[tubo(.04,y,.04+cos(g)*l,y+sin(g)*l,.062,.055) for y,l,g in ((-.15,.27,-.3),(-.055,.33,-.09),(.05,.32,.1),(.145,.25,.32))];L.pieza(une(suave([(-.18,-.15),(0,-.24),(.13,-.2),(.16,0),(.13,.2),(0,.24),(-.18,.15)]),tubo(-.06,-.14,.04,-.34,.075,.06),*d),BL,.86,.05,.06)
    pliegue(L,(-.06,.1),(.02,.0),(.0,-.12),a=110)
PANO=(92,82,78);BOTA=(142,82,42)
def pierna(L):
    """El pantalón y la bota por delante, con la cadera en (0, 0)."""
    L.pieza(tubo(-.3,0,.12,0,.18,.18),PANO,.2,.055,.08)
    L.pieza(suave([(.02,-.18),(.2,-.21),(.5,-.21),(.7,-.13),(.74,0),(.7,.13),(.5,.21),(.2,.21),(.02,.18)]),BOTA,.22,.06,.09);L.pieza(suave([(.0,-.2),(.16,-.21),(.2,0),(.16,.21),(.0,.2),(-.05,0)]),tono(BOTA,1.2),.3,.05,.05);pliegue(L,(.52,-.18),(.47,0),(.52,.18),g=.04,a=210)
    for x in (.29,.38): pliegue(L,(x,-.08),(x+.02,.08),g=.045,a=230)
def talon(L):
    """La pierna que queda atrás: se le ve la suela y el tacón."""
    L.pieza(tubo(.2,0,-.24,0,.18,.17),PANO,.2,.055,.08);L.pieza(suave([(-.18,-.18),(-.34,-.2),(-.62,-.17),(-.72,0),(-.62,.17),(-.34,.2),(-.18,.18)]),BOTA,.22,.06,.09)
    L.pieza(suave([(-.5,-.13),(-.64,-.12),(-.69,0),(-.64,.12),(-.5,.13),(-.46,0)]),(74,46,36),.3,.044,.04);L.pieza(suave([(-.14,-.2),(-.27,-.2),(-.31,0),(-.27,.2),(-.14,.2),(-.1,0)]),tono(BOTA,1.2),.3,.048,.05)
TORSO=suave([(-.46,-.24),(-.4,-.56),(-.04,-.74),(.24,-.6),(.33,-.2),(.33,.2),(.24,.6),(-.04,.74),(-.4,.56),(-.46,.24)])
def cuerpo(L):
    L.pieza(TORSO,BL,.8,.062,.15)
    for u in (-1,1): pliegue(L,(-.3,u*.5),(-.12,u*.5),(.04,u*.4))
def pecho(L):
    """El torso de quien se ha caído de espaldas: el cuello a la izquierda y la cintura a la derecha."""
    L.pieza(suave([(-.5,-.3),(-.38,-.58),(-.1,-.62),(.2,-.46),(.62,-.4),(.66,0),(.62,.4),(.2,.46),(-.1,.62),(-.38,.58),(-.5,.3)]),BL,.5,.062,.13);L.pieza(suave([(-.52,-.2),(-.3,-.12),(-.14,0),(-.3,.12),(-.52,.2)]),tono(BL,.84),.52,.045,.04)
    pliegue(L,(-.12,0),(.2,.02),(.44,0));[L.mancha(circ(x,.07,.03),ORILLO,200) for x in (.02,.2,.38)];[pliegue(L,(.0,u*.4),(.16,u*.3),(.3,u*.34)) for u in (-1,1)]
def cinto(L):
    """Lo que lleva a la cintura, de frente: hebilla, bolsa y cartuchos."""
    L.pieza(suave([(.4,-.43),(.62,-.45),(.66,0),(.62,.45),(.4,.43),(.42,0)]),(112,68,42),.6,.052,.05)
    for i in range(3): L.pieza(rect(.41,.13+i*.095,.2,.06,.028),(212,196,150),.66,.03,.02)
    L.pieza(rect(.4,-.4,.24,.2,.05),(150,98,58),.66,.045,.05);L.pieza(rect(.4,-.12,.25,.2,.04),(222,176,84),.68,.045,.04);L.pieza(rect(.47,-.065,.11,.09,.02),(112,68,42),.7,.03,0)
# ---- La cabeza
def cara(L):
    """Orejas y nariz: asoman por debajo del pelo y dicen hacia dónde mira."""
    for u in (-1,1): L.pieza(ovalo(.03,u*.36,.1,.09),BL,.98,.046,.04)
    L.pieza(une(ovalo(.02,0,.36,.35),tubo(.3,0,.42,0,.08,.065)),BL,1.0,.055,.07)
def mechon(L,p,h=1.2): L.pieza(suave(p),BL,h,.058,.1)
def pelo(L,v):
    if v==0: # Corto, con raya a un lado.
        mechon(L,[(.3,-.22),(.36,.02),(.28,.28),(.02,.4),(-.28,.34),(-.45,.1),(-.45,-.12),(-.3,-.34),(.0,-.41),(.2,-.35)]);mechon(L,[(.34,-.16),(.4,.06),(.26,.3),(.04,.22),(-.12,-.02),(-.14,-.22),(.1,-.24)],1.26);pliegue(L,(.22,-.06),(.24,.06),(.16,.17));pliegue(L,(-.2,.02),(-.32,.08),(-.32,.18))
    elif v==1: # Alborotado.
        l=[(cos(g)*q,sin(g)*q) for i,g in enumerate(np.arange(18)*.349) for q in [(.55 if i%2 else .36)*(1+.12*((i*7)%5-2)/2)]];L.pieza(poli(l),BL,1.2,.058,.11);[pliegue(L,(cos(g)*.1,sin(g)*.1),(cos(g+.35)*.2,sin(g+.35)*.2),(cos(g+.3)*.32,sin(g+.3)*.32)) for g in (.2,2.2,4.2)]
    elif v==2: # Melena larga, que cae por la espalda.
        mechon(L,[(.32,-.18),(.32,.18),(.12,.4),(-.2,.45),(-.54,.42),(-.84,.26),(-.74,.1),(-.9,-.02),(-.74,-.16),(-.82,-.32),(-.52,-.45),(-.2,-.45),(.12,-.4)]);pliegue(L,(.28,0),(.0,.01),(-.24,0));[pliegue(L,(.0,u*.26),(-.4,u*.28),(-.62,u*.22)) for u in (-1,1)]
    else: # Recogido, con moño.
        mechon(L,[(.34,-.16),(.34,.16),(.14,.39),(-.18,.38),(-.4,.18),(-.4,-.18),(-.18,-.38),(.14,-.39)]);[pliegue(L,(.24,y*.9),(.0,y*1.15),(-.32,y*.35)) for y in (-.17,.17)];L.pieza(ovalo(-.52,0,.19,.2),BL,1.34,.054,.09);pliegue(L,(-.46,-.08),(-.58,-.02),(-.5,.08));pliegue(L,(-.37,-.13),(-.35,0),(-.37,.13),g=.06,a=255)
def dormida(L):
    """La cara de quien duerme, o se ha caído, boca arriba: la coronilla a la izquierda, la barbilla a la derecha."""
    for u in (-1,1): L.pieza(ovalo(.02,u*.34,.1,.09),BL,.5,.044,.04)
    L.pieza(suave([(-.36,-.12),(-.24,-.3),(.0,-.35),(.24,-.27),(.39,-.1),(.39,.1),(.24,.27),(.0,.35),(-.24,.3),(-.36,.12)]),BL,.6,.058,.08)
    for u in (-1,1): pliegue(L,(.0,u*.08),(.06,u*.145),(.0,u*.21),g=.046,a=255);pliegue(L,(-.09,u*.08),(-.12,u*.15),(-.08,u*.22))
    pliegue(L,(.08,-.05),(.17,-.045),(.17,.04),g=.036,a=220);pliegue(L,(.25,-.07),(.27,0),(.25,.07),g=.04,a=240)
def pelo_dormido(L,v):
    if v==2: L.pieza(suave([(-.1,-.38),(.16,-.5),(.0,-.62),(-.36,-.5),(-.58,-.2),(-.62,.1),(-.44,.46),(-.1,.64),(.16,.54),(-.04,.38),(-.2,.2),(-.18,-.14)]),BL,.62,.056,.09)
    elif v==1: L.pieza(poli([(-.02,-.34),(-.12,-.5),(-.24,-.38),(-.4,-.46),(-.4,-.28),(-.58,-.22),(-.46,-.08),(-.6,.06),(-.44,.14),(-.5,.32),(-.34,.32),(-.28,.48),(-.14,.38),(-.02,.36),(-.16,.2),(-.1,.06),(-.2,-.04),(-.1,-.18)]),BL,.64,.056,.08)
    else: L.pieza(suave([(.02,-.36),(-.2,-.42),(-.42,-.26),(-.48,0),(-.42,.26),(-.2,.42),(.02,.36),(-.12,.22),(-.2,.02),(-.12,-.2)]),BL,.64,.056,.09)
    if v==3: L.pieza(circ(-.56,.08,.15),BL,.68,.05,.07)
    pliegue(L,(-.24,-.26),(-.34,-.08),(-.33,.1))
def ala(L,a,b,x,k,cinta,copa=.42,h=1.5,hunde=True):
    """Un sombrero redondo: el ala con su canto, la cinta, la copa y lo hundido."""
    L.pieza(ovalo(x,0,a,b),k,h,.075,.11);L.tinta(ovalo(x+.01,0,a*.86,b*.86),.03,120,ORILLO,0)
    L.pieza(ovalo(x-.05,0,copa+.055,copa+.075),cinta,h+.1,.055,.05);L.pieza(ovalo(x-.03,0,copa*.93,copa),tono(k,1.1),h+.4,.058,.09)
    if hunde: p=ovalo(x-.01,0,copa*.6,copa*.68);L.mancha(p,tono(k,.92));L.tinta(p,.03,140,ORILLO,0)
def casquete(L,k,h,a=.5,b=.49,x=-.02,g=.066,canto=.12): L.pieza(ovalo(x,0,a,b),k,h,g,canto)
def gorro(L,q):
    h=1.45
    if q=='cazador': # Una piel de lobo: orejas, hocico y los ojos cerrados.
        for u in (-1,1): L.pieza(poli([(.06,u*.26),(-.1,u*.64),(-.3,u*.3)]),(112,116,130),h+.05,.058,.07);L.mancha(poli([(-.03,u*.34),(-.1,u*.52),(-.2,u*.34)]),(206,164,154))
        L.pieza(poli([(.34,-.24),(.42,0),(.34,.24),(.14,.46),(-.06,.44),(-.18,.54),(-.3,.4),(-.46,.4),(-.48,.22),(-.64,.14),(-.54,0),(-.64,-.14),(-.48,-.22),(-.46,-.4),(-.3,-.4),(-.18,-.54),(-.06,-.44),(.14,-.46)]),(148,152,166),h,.064,.12)
        L.pieza(suave([(.18,-.2),(.46,-.15),(.7,-.1),(.74,0),(.7,.1),(.46,.15),(.18,.2),(.1,0)]),(196,198,206),h+.2,.056,.07);L.pieza(ovalo(.7,0,.07,.08),(46,40,48),h+.3,.036,.03);[pliegue(L,(.14,u*.24),(.22,u*.3),(.31,u*.24),g=.05,a=255) for u in (-1,1)]
    elif q=='lenador': # Gorro de lana con la vuelta doblada, y la barba por delante.
        L.pieza(suave([(.2,-.32),(.42,-.3),(.6,-.18),(.74,0),(.6,.18),(.42,.3),(.2,.32)]),(176,98,50),1.05,.058,.08);[pliegue(L,(.5,y),(.6,y*.8)) for y in (-.12,.0,.12)]
        casquete(L,(134,46,42),h,.5,.5);L.pieza(ovalo(-.05,0,.38,.39),(196,68,56),h+.25,.054,.1)
        [pliegue(L,(-.05+cos(g)*.41,sin(g)*.42),(-.03+cos(g)*.47,sin(g)*.47)) for g in np.arange(16)*.3927];L.pieza(ovalo(-.08,0,.15),(238,228,210),h+.4,.05,.06)
    elif q=='pescador': # Gorro de agua amarillo, largo por detrás.
        L.pieza(suave([(.56,-.2),(.56,.2),(.34,.5),(-.06,.55),(-.5,.54),(-.86,.32),(-.96,0),(-.86,-.32),(-.5,-.54),(-.06,-.55),(.34,-.5)]),(222,164,48),h,.075,.12);L.tinta(suave([(.46,-.16),(.46,.16),(.28,.42),(-.4,.45),(-.76,.24),(-.82,0),(-.76,-.24),(-.4,-.45),(.28,-.42)]),.03,120,ORILLO,0)
        L.pieza(ovalo(-.02,0,.36,.37),(246,198,76),h+.4,.058,.09);[pliegue(L,(-.02+cos(g)*.08,sin(g)*.08),(-.02+cos(g)*.3,sin(g)*.3)) for g in (0,1.257,2.513,3.77,5.027)]
    elif q=='explorador': # Ala ancha y cuentas en la cinta. La pluma dice de quién es.
        ala(L,.7,.68,-.02,(150,90,46),(74,48,40),.44);[L.pieza(ovalo(-.07+cos(g)*.47,sin(g)*.49,.055),k,h+.6,.034,.03) for g,k in ((-.95,(92,190,184)),(-.68,(236,220,180)),(-.41,(92,190,184)))]
        L.pieza(suave([(.08,.44),(-.16,.52),(-.56,.62),(-.92,.52),(-.7,.44),(-.36,.36),(-.04,.36)]),(206,72,54),h+.7,.05,.06);pliegue(L,(.02,.42),(-.36,.49),(-.76,.51))
    elif q=='cantero': # Casco de hierro con candil.
        L.pieza(ovalo(0,0,.6,.56),(112,108,120),h,.07,.1);L.pieza(ovalo(-.03,0,.44,.42),(158,154,168),h+.3,.056,.1);[L.pieza(circ(cos(g)*.52,sin(g)*.485,.034),(206,202,212),h+.1,.022,0) for g in np.arange(8)*.785+.39]
        L.pieza(rect(.22,-.15,.3,.3,.06),(104,72,48),h+.45,.05,.05);L.pieza(circ(.42,0,.11),(255,226,130),h+.55,.04,.03);L.luz(.5,0,1.1,.6)
    elif q=='constructor': # Gorra de paño con visera, y el lápiz en la oreja.
        L.pieza(suave([(.24,-.4),(.62,-.32),(.76,0),(.62,.32),(.24,.4)]),(126,92,52),h-.05,.062,.08);casquete(L,(196,150,84),h,.5,.5,-.04)
        [pliegue(L,(-.06+cos(g)*.07,sin(g)*.07),(-.06+cos(g)*.42,sin(g)*.42)) for g in np.arange(6)*1.047+.52];L.pieza(circ(-.06,0,.07),(126,92,52),h+.2,.038,.03)
        with L.en(.0,.47,.12): L.pieza(une(rect(-.3,-.05,.5,.1),poli([(.2,-.05),(.36,0),(.2,.05)])),(240,184,62),h+.1,.042,.03);L.mancha(poli([(.29,-.022),(.36,0),(.29,.022)]),ORILLO)
    elif q=='guardia': # Yelmo cerrado, con su rendija y un penacho.
        L.pieza(suave([(.32,-.38),(.56,-.2),(.62,0),(.56,.2),(.32,.38),(.0,.5),(-.36,.42),(-.54,.14),(-.54,-.14),(-.36,-.42),(.0,-.5)]),(166,174,190),h,.072,.13);pliegue(L,(.36,-.32),(.49,-.14),(.52,0),(.49,.14),(.36,.32),g=.075,a=255)
        L.pieza(suave([(.6,-.06),(.2,-.075),(-.5,-.05),(-.5,.05),(.2,.075),(.6,.06)]),(208,214,226),h+.15,.046,.05);[L.mancha(circ(x,u*y,.03),ORILLO,170) for u in (-1,1) for x,y in ((.16,.33),(-.12,.36),(-.34,.26))]
        L.pieza(suave([(.06,-.04),(-.16,-.17),(-.52,-.22),(-.88,-.12),(-1.06,.06),(-.82,.1),(-.64,.19),(-.38,.13),(-.1,.12)]),(202,52,48),h+.5,.056,.08);pliegue(L,(-.12,0),(-.44,-.03),(-.84,.02))
    elif q=='herrero': # Capucha de cuero cosida y la careta levantada.
        casquete(L,(118,76,52),h,.5,.48,-.04);pliegue(L,(.2,0),(-.1,.01),(-.5,0));[pliegue(L,(x,-.05),(x+.01,.05),g=.036,a=190) for x in (-.4,-.26,-.12)]
        L.pieza(suave([(.12,-.44),(.42,-.4),(.6,-.18),(.6,.18),(.42,.4),(.12,.44),(.24,0)]),(136,140,154),h+.3,.062,.08);L.pieza(rect(.38,-.22,.11,.44,.05),(52,46,56),h+.32,.036,.02);[L.pieza(circ(.2,u*.36,.055),(222,178,92),h+.4,.034,.02) for u in (-1,1)]
    elif q=='inventor': # Las gafas en la frente, sobre el pelo.
        pliegue(L,(.26,-.3),(-.02,-.45),(-.36,-.33),(-.47,0),(-.36,.33),(-.02,.45),(.26,.3),g=.15,a=255);L.tinta(suave([(.26,-.3),(-.02,-.45),(-.36,-.33),(-.47,0),(-.36,.33),(-.02,.45),(.26,.3)],False),.085,255,(130,80,50),0)
        L.pieza(rect(.24,-.06,.12,.12),(160,110,54),h+.05,.034,.02)
        for u in (-1,1): L.pieza(circ(.3,u*.2,.195),(216,162,76),h+.1,.06,.05);L.pieza(circ(.31,u*.2,.115),(112,208,214),h+.2,.04,.04);L.mancha(ovalo(.33,u*.2-.05,.045,.03),(240,254,252))
    elif q=='sanador': # Capucha blanca con ribete y su cruz.
        L.pieza(suave([(.4,-.28),(.5,0),(.4,.28),(.14,.52),(-.22,.5),(-.56,.32),(-.86,.1),(-.86,-.1),(-.56,-.32),(-.22,-.5),(.14,-.52)]),(240,236,226),h,.07,.12);pliegue(L,(.16,-.45),(.33,-.25),(.4,0),(.33,.25),(.16,.45),g=.06,a=255);L.tinta(suave([(.16,-.45),(.33,-.25),(.4,0),(.33,.25),(.16,.45)],False),.045,255,(200,58,52),0)
        L.pieza(une(rect(-.36,-.075,.44,.15,.02),rect(-.215,-.22,.15,.44,.02)),(206,56,50),h+.05,.036,.03)
    elif q=='educador': # Boina, con su rabillo.
        L.pieza(suave([(.38,-.28),(.42,.06),(.28,.44),(-.1,.62),(-.5,.5),(-.62,.12),(-.54,-.26),(-.24,-.5),(.12,-.48)]),(122,82,154),h,.07,.14);pliegue(L,(.24,.1),(.06,.24),(-.16,.24));pliegue(L,(-.24,-.26),(-.4,-.04),(-.36,.2));L.pieza(tubo(-.08,0,.02,.02,.05,.04),(84,54,110),h+.3,.036,.03)
    elif q=='carnicero': # Pañuelo atado y bigote.
        for u in (-1,1): L.pieza(suave([(.36,u*.01),(.48,u*.1),(.58,u*.3),(.44,u*.26),(.33,u*.12)]),(92,56,38),1.1,.042,.03);L.pieza(suave([(-.4,0),(-.64,u*.08),(-.86,u*.3),(-.66,u*.28),(-.42,u*.14)]),(222,214,202),h-.1,.046,.05)
        casquete(L,(244,238,226),h,.44,.47,-.06);[L.tinta(suave([(.3,y*.8),(-.06,y*1.15),(-.46,y*.45)],False),.07,255,(206,72,64),0) for y in (-.26,0,.26)];L.tinta(ovalo(-.06,0,.44,.47),.066,255,ORILLO,0)
    elif q=='hogar': # Pañoleta con lunares y el nudo atrás.
        [L.pieza(suave([(-.42,0),(-.64,u*.06),(-.9,u*.28),(-.7,u*.32),(-.46,u*.14)]),(170,62,58),h-.1,.048,.05) for u in (-1,1)];casquete(L,(212,88,76),h,.46,.49,-.05)
        [L.mancha(circ(x,y,.05),(250,234,212)) for x,y in ((.2,-.17),(.22,.15),(.02,-.02),(-.12,-.29),(-.12,.27),(-.28,-.06),(.04,-.36),(.02,.38))]
    elif q=='bobo': # Gorro de lana con orejeras y pompón: se tiñe.
        for u in (-1,1): L.pieza(ovalo(-.06,u*.46,.15,.13),tono(BL,.84),h-.1,.052,.05)
        casquete(L,BL,h,.48,.47,-.04);[pliegue(L,(x,-.36),(x+.05,0),(x,.36),g=.04,a=130) for x in (-.3,.16)];L.pieza(poli([(-.07+cos(t)*r,sin(t)*r) for i,t in enumerate(np.arange(18)*.349) for r in [.24 if i%2 else .18]]),(255,252,246),h+.4,.05,.05)
    elif q=='corona': # Un aro de oro sobre el pelo.
        a=poli([(cos(g)*r,sin(g)*r) for i in range(32) for g in [i/32*2*pi+.098] for r in [(.58 if i%4==0 else .44)]]);b=circ(0,0,.29);L.C.save();L.C.clipPath(b,skia.ClipOp.kDifference,True);L.pieza(a,(244,190,66),h+.2,.064,.08);L.C.restore();L.tinta(b,.055,255,ORILLO,0)
        [L.pieza(circ(cos(g)*.375,sin(g)*.375,.05),k,h+.3,.03,.02) for g,k in zip(np.arange(8)*.785,((224,60,60),(80,176,214))*4)]
# ---- Lo que se lleva encima del abrigo
def mochila(L,x,k,w=.42,d=.62): L.pieza(rect(x-w/2,-d/2,w,d,.12),k,1.0,.06,.1);L.pieza(rect(x-w*.36,-d*.34,w*.5,d*.68,.07),tono(k,1.14),1.1,.045,.06)
def cuello(L,k,h=1.05,p=1.): L.pieza(poli([(-.04+cos(t)*r*p,sin(t)*r*p*1.08) for i,t in enumerate(np.arange(22)*.2856) for r in [.62 if i%2 else .54]]),k,h,.058,.1)
def tirantes(L,k=CUEROO): [correa(L,[(.3,u*.34),(-.02,u*.44),(-.42,u*.34)],k,.095) for u in (-1,1)]
def delantal(L,k): L.pieza(suave([(.02,-.46),(.32,-.5),(.44,0),(.32,.5),(.02,.46),(.1,0)]),k,.95,.056,.08)
def traje(L,q):
    if q=='nadie': correa(L,[(.3,-.36),(-.05,.05),(-.4,.42)],g=.1);L.pieza(suave([(-.3,.32),(-.2,.52),(-.38,.72),(-.6,.62),(-.56,.36)]),(166,120,72),1.0,.056,.07)
    elif q=='cazador':
        with L.en(-.5,.04,-1.15): L.pieza(rect(-.42,-.16,.86,.32,.12),(140,86,50),.95,.06,.08);[(pliegue(L,(.4,y),(.62,y*1.5),g=.05,a=255),L.pieza(poli([(.5,y*1.5-.07),(.76,y*1.7-.07),(.82,y*1.7),(.76,y*1.7+.07),(.5,y*1.5+.07)]),k,1.05,.04,.03)) for y,k in ((-.09,(240,230,210)),(.01,(214,74,58)),(.11,(240,230,210)))]
        cuello(L,(126,118,122))
    elif q=='lenador':
        with L.dentro_de(TORSO): [L.tinta(linea((x,-.7),(x,.7)),.07,150,(74,28,28),0) for x in (-.3,-.04,.2)];[L.tinta(linea((-.42,y),(.3,y)),.07,150,(74,28,28),0) for y in (-.52,.52)]
        L.tinta(TORSO,.08,255,ORILLO,0);tirantes(L)
    elif q=='pescador':
        L.pieza(suave([(-.36,-.5),(-.7,-.44),(-.94,-.06),(-.8,.38),(-.42,.46),(-.3,0)]),(190,148,92),.9,.06,.1);[pliegue(L,(-.86+i*.16,-.28),(-.68+i*.12,0),(-.8+i*.16,.3)) for i in range(3)];cuello(L,(196,142,44),1.0,.9)
    elif q=='explorador': mochila(L,-.62,(122,130,80),.5,.74);L.pieza(rect(-1.1,-.56,.27,1.12,.13),(186,110,72),1.15,.06,.08);[pliegue(L,(-1.08,y),(-.85,y),g=.07,a=255) for y in (-.3,.3)];tirantes(L);cuello(L,(204,76,56),1.02,.82)
    elif q=='cantero': [hombrera(L,u,(134,92,62),n=1,a=.32,b=.28) for u in (-1,1)];correa(L,[(.3,.34),(-.05,-.02),(-.4,-.38)],g=.1)
    elif q=='constructor':
        with L.en(-.62,.0,1.42): [L.pieza(rect(-.48+i*.1,-.06+i*.16,.92,.17,.08),k,1.0+.04*i,.052,.05) for i,k in enumerate(((244,234,212),(206,226,236)))]
        tirantes(L,CUERO)
    elif q=='guardia':
        L.pieza(suave([(-.12,-.58),(-.06,0),(-.12,.58),(-.6,.68),(-.84,.4),(-.76,.12),(-.92,-.08),(-.78,-.36),(-.6,-.68)]),(158,46,48),.7,.064,.12);[pliegue(L,(-.3,y),(-.7,y*1.05)) for y in (-.3,.3)];[hombrera(L,u,(166,174,190),n=2,a=.36,b=.3) for u in (-1,1)]
    elif q=='herrero': delantal(L,(112,72,48));[correa(L,[(.14,u*.42),(-.12,u*.24),(-.44,-u*.14)],g=.09) for u in (-1,1)];hombrera(L,-1,(122,80,54),n=1,a=.32,b=.28)
    elif q=='inventor': L.pieza(rect(-.86,-.4,.54,.8,.12),(130,88,60),1.0,.062,.1);[(L.pieza(circ(-.62,y,.15),(214,154,76),1.2,.05,.05),L.pieza(circ(-.62,y,.075),k,1.3,.034,.03)) for y,k in ((-.19,(120,232,204)),(.19,(244,126,84)))];L.luz(-.62,-.19,.8,.5,(140,240,210));tirantes(L)
    elif q=='sanador': L.pieza(suave([(.24,-.36),(.32,0),(.24,.36),(.04,.68),(-.26,.7),(-.62,.4),(-.7,0),(-.62,-.4),(-.26,-.7),(.04,-.68)]),(238,232,220),1.0,.062,.11);L.pieza(suave([(-.24,.54),(-.1,.74),(-.28,.92),(-.54,.84),(-.5,.58)]),(166,114,70),1.05,.056,.07);L.pieza(une(rect(-.42,.69,.24,.08),rect(-.34,.61,.08,.24)),(210,56,52),1.1,.024,.02)
    elif q=='educador': correa(L,[(.3,-.36),(-.05,.05),(-.4,.42)],g=.1);L.pieza(rect(-.72,.3,.4,.5,.06),(150,92,54),1.0,.056,.08);[L.pieza(rect(-.67+i*.12,.35,.11,.38),k,1.1,.034,.03) for i,k in enumerate(((204,66,58),(78,138,166),(240,204,122)))];cuello(L,(230,176,82),1.05,.82);L.pieza(suave([(-.3,-.24),(-.56,-.34),(-.92,-.28),(-.98,-.46),(-.56,-.56),(-.22,-.44)]),(230,176,82),1.0,.054,.07);pliegue(L,(-.76,-.34),(-.78,-.48),g=.05)
    elif q=='carnicero': delantal(L,(240,232,220));[L.mancha(ovalo(x,y,r,r*.8),(186,52,48)) for x,y,r in ((.28,-.3,.09),(.22,.34,.07),(.3,.24,.04))];[correa(L,[(.12,u*.44),(-.12,u*.24),(-.44,-u*.14)],(222,214,202),.075) for u in (-1,1)]
    elif q=='hogar': L.pieza(suave([(.24,-.34),(.3,0),(.24,.34),(.0,.72),(-.32,.68),(-.7,.12),(-.76,0),(-.7,-.12),(-.32,-.68),(.0,-.72)]),(126,146,112),1.0,.062,.11)
    elif q=='capa': # Se tiñe: la capa larga de quien manda.
        L.pieza(suave([(-.1,-.62),(-.04,0),(-.1,.62),(-.6,.74),(-1.08,.6),(-1.02,.32),(-1.2,.12),(-1.06,-.06),(-1.22,-.26),(-1.04,-.58),(-.6,-.74)]),BL,.7,.068,.14);[pliegue(L,(-.4,y),(-.72,y*1.12),(-1.0,y*1.05),g=.042) for y in (-.32,.3)]
    elif q=='lider': [hombrera(L,u,(226,174,78),n=1,a=.32,b=.26) for u in (-1,1)];cuello(L,(244,238,226),1.1,1.02);[L.mancha(ovalo(x,y,.045,.03),(60,48,50)) for x,y in ((-.36,-.34),(-.54,0),(-.36,.34))]
def util(L,q):
    """Con la mano en (0, 0)."""
    p=lambda a,b,k=MADC,g=.15:L.pieza(rect(a,-g/2,b-a,g,g*.4),k,1.0,.05,.05)
    if q in('lenador','hacha'): p(-.3,1.24);L.pieza(suave([(.84,-.06),(.66,-.68),(1.0,-.62),(1.42,-.7),(1.24,-.06)]),(178,186,200),1.1,.054,.08);pliegue(L,(.74,-.56),(1.02,-.52),(1.34,-.58),a=110)
    elif q=='cantero': p(-.3,1.1);L.pieza(suave([(.92,-.86),(1.24,-.38),(1.32,0),(1.24,.38),(.92,.86),(1.0,.3),(1.02,0),(1.0,-.3)]),(138,142,158),1.1,.052,.07)
    elif q in('constructor','herrero'): p(-.2,.85);L.pieza(rect(.68,-.36,.44,.72,.07),(178,186,200) if q=='constructor' else (112,116,132),1.1,.054,.08)
    elif q=='pescador': p(-.4,2.2,MADC,.09)
    elif q in('carnicero','cuchillo'):
        p(-.16,.2,(96,60,42),.17)
        if q=='carnicero': L.pieza(rect(.2,-.32,.82,.46,.06),(190,198,212),1.1,.052,.07);L.mancha(circ(.9,-.22,.045),ORILLO)
        else: L.pieza(rect(.16,-.16,.09,.32,.03),(214,170,88),1.12,.04,.03);L.pieza(suave([(.25,-.11),(.7,-.12),(1.2,.0),(.9,.11),(.25,.11)]),(196,226,232),1.1,.05,.06)
    elif q=='sanador': L.pieza(rect(-.05,-.28,.66,.56,.1),(246,242,234),1.0,.052,.08);L.pieza(une(rect(.08,-.065,.4,.13),rect(.215,-.2,.13,.4)),(210,56,52),1.05,.03,.02)
    elif q=='educador': L.pieza(rect(0,-.4,.58,.8,.05),(196,60,58),1.0,.052,.06);L.pieza(rect(.06,-.33,.45,.66),(250,244,228),1.02,.03,.02);pliegue(L,(.285,-.33),(.285,.33),a=220);[pliegue(L,(x,s*.08),(x,s*.25),g=.03,a=110) for x in (.14,.21,.36,.43) for s in (-1,1)]
    elif q=='inventor': p(-.1,.65,(176,184,198),.13);L.pieza(circ(.8,0,.23),(124,236,206),1.2,.05,.07);L.luz(.8,0,1.0,.6,(140,240,210))
    elif q=='explorador': p(-.1,.35,MADO);L.pieza(circ(.6,0,.29),(255,220,120),1.2,.056,.07);L.luz(.58,0,1.4,.7)
    elif q=='hogar': p(-.4,.85);L.pieza(suave([(.82,-.14),(1.3,-.36),(1.38,0),(1.3,.36),(.82,.14)]),(228,186,98),1.02,.05,.06);[pliegue(L,(1.0,y*.5),(1.28,y)) for y in (-.16,0,.16)];L.pieza(rect(.76,-.17,.15,.34,.03),(196,66,60),1.05,.04,.03)
    elif q in('guardia','lanza'): p(-1.0,1.5,MADC,.13);L.pieza(suave([(1.42,-.06),(1.56,-.24),(1.8,-.16),(2.24,0),(1.8,.16),(1.56,.24),(1.42,.06)]),(196,204,216),1.1,.052,.07)
    elif q in('cazador','arco'): s=skia.Path();s.moveTo(0,-.98);s.quadTo(.84,0,0,.98);L.tinta(s,.25,255,ORILLO,0);L.tinta(s,.14,255,(186,122,70),0);cabo(L,[(0,-.96),(-.1,0),(0,.96)],.024);p(-.2,.95,MADC,.07);L.pieza(poli([(.88,-.13),(1.26,0),(.88,.13)]),(196,204,216),1.1,.036,.03)
    elif q=='palo': L.pieza(suave([(-.24,-.09),(.8,-.2),(1.36,-.22),(1.5,0),(1.36,.22),(.8,.2),(-.24,.09)]),(158,106,62),1.0,.056,.08);[L.pieza(circ(x,y,.04),(196,204,216),1.1,.026,0) for x,y in ((1.05,-.1),(1.25,.08),(.85,.08))]
    elif q=='ballesta': L.pieza(rect(-.4,-.12,1.4,.24,.07),(158,104,60),1.0,.054,.07);s=skia.Path();s.moveTo(.42,-.76);s.quadTo(1.16,0,.42,.76);L.tinta(s,.25,255,ORILLO,0);L.tinta(s,.14,255,(138,142,158),0);cabo(L,[(.42,-.74),(.12,0),(.42,.74)],.024);L.pieza(poli([(.9,-.1),(1.24,0),(.9,.1)]),(196,204,216),1.1,.036,.03)
    elif q=='mosquete': # Dos cañones.
        L.pieza(suave([(-.62,-.17),(-.3,-.13),(.36,-.13),(.36,.13),(-.3,.13),(-.62,.17)]),(158,96,54),1.0,.054,.07);[L.pieza(rect(.26,y,1.42,.13,.04),(150,178,190),1.1,.046,.04) for y in (-.135,.005)];L.pieza(rect(.74,-.16,.14,.32,.03),(222,176,84),1.15,.036,.03)
def fogonazo(L):
    """La llama del disparo: una estrella que sale de la boca del cañón, en (0, 0)."""
    p=lambda e:[(-.06*e,-.12*e),(.1*e,-.34*e),(.28*e,-.17*e),(.52*e,-.42*e),(.56*e,-.15*e),(1.05*e,0),(.56*e,.15*e),(.52*e,.42*e),(.28*e,.17*e),(.1*e,.34*e),(-.06*e,.12*e)]
    L.pieza(poli(p(1.)),(255,150,40),1.2,.05,0);L.mancha(poli([(x*.82,y*.72) for x,y in p(1.)]),(255,214,60));L.mancha(poli([(x*.5,y*.42) for x,y in p(1.)]),(255,250,214));L.luz(.4,0,1.6,.6)
def carretilla(L):
    """La carretilla, con las varas en (0, ±.36) y la rueda por delante."""
    [L.pieza(rect(-.1,u*.36-.07,1.0,.14,.05),MADC,.5,.05,.05) for u in (-1,1)];L.pieza(rect(1.5,-.12,.46,.24,.1),(96,92,104),.4,.054,.06);L.pieza(suave([(.5,-.5),(1.2,-.56),(1.7,-.34),(1.76,0),(1.7,.34),(1.2,.56),(.5,.5),(.46,0)]),(176,120,70),.7,.064,.1);p=suave([(.62,-.38),(1.2,-.42),(1.56,-.26),(1.6,0),(1.56,.26),(1.2,.42),(.62,.38),(.6,0)]);L.mancha(p,(98,64,44));L.tinta(p,.045,255,ORILLO,0)
def carga(L,q):
    if q=='madera': [L.pieza(rect(-.16+i*.3,-1.0,.3,2.0,.13),tono((172,112,66),1.05-.12*i),1.0,.054,.08) for i in range(2)];[L.pieza(ovalo(-.01+i*.3,s*.97,.13,.07),(232,196,140),1.05,.04,.03) for i in range(2) for s in (-1,1)]
    elif q=='tabla': tablas(L,-.2,-1.2,.6,2.4,MADC,.3,True,s=2,alto=1.0);L.tinta(rect(-.2,-1.2,.6,2.4),.065,255,ORILLO,0)
    elif q=='pescado': [(L.pieza(suave([(-.34,y),(0,y-.17),(.32,y-.02),(.54,y-.15),(.54,y+.15),(.32,y+.02),(0,y+.17)]),(136,190,216),1.0,.048,.06),L.mancha(circ(-.18,y-.03,.034),ORILLO)) for y in (-.36,0,.36)]
    elif q=='piedra': [L.pieza(canto(np.random.default_rng(i+4),x,y,.34,.3),(168,164,176),1.0+i*.1,.054,.09) for i,(x,y) in enumerate(((0,-.32),(.1,.32),(.32,0)))]
    elif q=='hierro': [L.pieza(rect(-.12+i*.05,-.5+i*.32,.62,.32,.05),(150,160,184),1.0+.1*i,.052,.07) for i in range(3)]
    elif q=='medicina': L.pieza(rect(-.18,-.44,.68,.88,.08),(246,242,234),1.0,.056,.08);L.pieza(une(rect(-.03,-.075,.38,.15),rect(.085,-.19,.15,.38)),(210,56,52),1.05,.03,.02)
    else: L.pieza(ovalo(.14,0,.5,.52),(206,154,94),.9,.06,.09);p=ovalo(.14,0,.38,.4);L.mancha(p,(120,78,48));L.tinta(p,.045,255,ORILLO,0);[L.pieza(circ(x,y,.18),k,1.1,.042,.05) for x,y,k in ((.0,-.17,(222,68,56)),(.32,-.04,(150,194,76)),(.08,.18,(240,176,70)))]
def saco_dormir(L): L.pieza(suave([(-.6,-.45),(0,-.55),(1.2,-.5),(1.5,0),(1.2,.5),(0,.55),(-.6,.45)]),BL,.4,.064,.16);[pliegue(L,(x,-.44),(x+.1,0),(x,.44)) for x in (.2,.65,1.1)];L.pieza(rect(-.95,-.42,.55,.84,.16),(244,240,230),.35,.056,.1)
def manta(L): L.pieza(suave([(-.1,-.44),(.5,-.5),(1.2,-.46),(1.25,0),(1.2,.46),(.5,.5),(-.1,.44)]),BL,.5,.05,.16);[pliegue(L,(x,-.36),(x+.12,0),(x-.04,.34)) for x in (.3,.75)]
