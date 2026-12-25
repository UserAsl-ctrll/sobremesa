"""Crea la música, el ambiente y los golpes de Empalizada en `assets/sonidos/aldea/`. Todo se calcula aquí: no hay grabaciones de nadie.

Uso: python3 herramientas/sonidos_empalizada.py            todos
     python3 herramientas/sonidos_empalizada.py horda lobo  solo esos

Para añadir un sonido basta una función con `@suena(...)`: el nombre de la función es el del archivo. Necesita numpy, scipy y ffmpeg.
Lo que se repite en bucle empieza y acaba en silencio: así no se oye la costura, que en cada móvil dura algo distinto.
"""
import os, subprocess, sys, zlib
import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

R = 44100
azar = np.random.default_rng(1)
SONIDOS = {}


def suena(lufs=-20, pico=.8, kbps=64, estereo=False):
    """`lufs`: lo fuerte que se oye. En los golpes manda `pico`, con `lufs=None`."""
    def _(f):
        SONIDOS[f.__name__] = (f, lufs, pico, kbps, estereo)
        return f
    return _


# ------------------------------------------------------------------ Piezas sueltas

t = lambda s: np.arange(int(R * s)) / R
ruido = lambda s: azar.uniform(-1, 1, int(R * s))
hz = lambda n: 440 * 2 ** ((n - 69) / 12)
NOTA = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
def m(n):
    """«D4» a su número de tecla."""
    return NOTA[n[:-1]] + 12 * int(n[-1]) + 12


def filtro(x, bajo=None, alto=None, orden=2):
    """Deja pasar entre `bajo` y `alto` hercios."""
    if bajo and alto: s = butter(orden, [bajo, alto], "band", fs=R, output="sos")
    elif bajo: s = butter(orden, bajo, "high", fs=R, output="sos")
    else: s = butter(orden, alto, "low", fs=R, output="sos")
    return sosfilt(s, x)


def lento(s, cada, bajo=0, alto=1):
    """Una curva que vaga sin prisa entre dos valores, con un cambio cada tantos segundos."""
    n = int(s / cada) + 4
    p = azar.uniform(0, 1, n)
    x = np.arange(int(R * s)) / R / cada
    i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
    return bajo + (alto - bajo) * (p[i] * (1 - f) + p[i + 1] * f)


def forma(x, sube=.005, baja=.05):
    """Quita los chasquidos de los extremos."""
    x = x.copy(); a, b = max(1, int(R * sube)), max(1, int(R * baja))
    x[:a] *= np.linspace(0, 1, a) ** 2
    x[-b:] *= np.linspace(1, 0, b) ** 2
    return x


def cae(x, k):
    return x * np.exp(-k * np.arange(len(x)) / R)


def barre(f0, f1, s, curva=1.0):
    """La fase de un tono que va de una altura a otra."""
    u = np.linspace(0, 1, int(R * s)) ** curva
    return 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** u) / R


def modos(s, l):
    """Algo que se golpea: cada modo es (altura, fuerza, lo deprisa que se apaga)."""
    x = t(s)
    return sum(a * np.sin(2 * np.pi * f * x + azar.uniform(0, 6)) * np.exp(-k * x) for f, a, k in l)


class Pista:
    """Una mesa de mezclas de dos canales: `pon` coloca un sonido en un segundo, a un lado y con más o menos eco."""
    def __init__(self, s):
        self.seco = np.zeros((2, int(R * s))); self.eco = np.zeros((2, int(R * s)))

    def pon(self, x, cuando, vol=1.0, lado=0.0, eco=.3):
        i = int(R * cuando); n = min(len(x), self.seco.shape[1] - i)
        if n <= 0 or i < 0: return
        for c, g in ((0, np.cos((lado + 1) * np.pi / 4)), (1, np.sin((lado + 1) * np.pi / 4))):
            self.seco[c, i:i + n] += x[:n] * vol * g
            self.eco[c, i:i + n] += x[:n] * vol * eco * (.6 + .4 * g)

    def mezcla(self, sala=2.4, brillo=4200, sube=.02, baja=3.0):
        """El eco de un valle nevado: largo y apagado."""
        l = []
        for c in range(2):
            n = np.random.default_rng(40 + c).normal(0, 1, int(R * sala)) * np.exp(-6.2 * t(sala) / sala)
            grave_ = filtro(n, alto=brillo * .35); n = filtro(n, bajo=160, alto=brillo)
            # Lo agudo se apaga antes, como en la nieve.
            u = np.minimum(1, t(sala) / (sala * .5)); n = n * (1 - u) + grave_ * u
            n = np.concatenate([np.zeros(int(R * .018)), n]); n /= np.sqrt((n ** 2).sum())
            l.append(self.seco[c] + fftconvolve(self.eco[c], n)[:self.seco.shape[1]])
        return np.array([forma(x, sube, baja) for x in l])


# ------------------------------------------------------------------ Instrumentos

def cuerda(n, s=2.6, dulce=.5, vivo=.996, pua=.18):
    """Laúd o arpa: un pellizco que da vueltas por la cuerda y se va gastando (Karplus-Strong)."""
    p = R / hz(n) - 1; k = int(p); w = p - k
    largo = int(R * s)
    e = np.zeros(largo); b = azar.uniform(-1, 1, k + 1)
    b = lfilter([1 - dulce], [1, -dulce], b); b -= b.mean()
    q = max(1, int(k * pua)); b = b - np.roll(b, q)   # dónde se pellizca
    e[:len(b)] = b
    d = .06 + .16 * dulce
    vuelta = np.convolve([d, 1 - 2 * d, d], [1 - w, w]) * vivo ** (220 / hz(n))
    a = np.zeros(k + 4); a[0] = 1; a[k:k + 4] -= vuelta
    y = lfilter([1], a, e)
    caja = filtro(y, 90, 260) * .5 + filtro(y, 350, 700) * .35
    y = forma(y + caja, .001, .25)
    return y / (np.abs(y).max() + 1e-9)


def flauta(n, s, aire=.05, desde=None):
    """Una flauta de madera, con su aire y su temblor al final de la nota."""
    x = t(s); f = np.full(len(x), hz(n))
    if desde is not None:
        u = np.minimum(1, x / .07); f = hz(desde) * (f / hz(desde)) ** (u * u * (3 - 2 * u))
    temblor = np.clip((x - .3) / .5, 0, 1)
    f = f * (1 + .0045 * np.sin(2 * np.pi * 4.9 * x) * temblor) * (1 + .0015 * lento(s, .2, -1, 1))
    fase = 2 * np.pi * np.cumsum(f) / R
    y = np.sin(fase) + .22 * np.sin(2 * fase + .4) + .10 * np.sin(3 * fase) + .03 * np.sin(4 * fase)
    soplo = filtro(ruido(s), hz(n) * .9, min(9000, hz(n) * 5)) * aire * 5
    ataque = np.exp(-x * 28) * filtro(ruido(s), 1500, 6000) * .5
    vol = np.minimum(1, x / .06) * (.86 + .14 * np.sin(2 * np.pi * 4.9 * x + 1) * temblor) * np.clip((s - x) / .12, 0, 1) ** .7
    return (y * .75 + soplo + ataque) * vol


def manto(notas, s, sube=1.4, baja=1.8, brillo=900):
    """Muchos arcos muy suaves a la vez."""
    x = t(s); y = np.zeros(len(x))
    for n in notas:
        for d in (-.07, -.03, .02, .06):
            f = hz(n + d) * (1 + .0012 * np.sin(2 * np.pi * azar.uniform(3.8, 5.4) * x + azar.uniform(0, 6)))
            fase = np.cumsum(f) / R + azar.uniform()
            y += 2 * (fase % 1) - 1
    y = filtro(filtro(y, alto=brillo), bajo=70) * (.85 + .15 * lento(s, .9))
    vol = np.clip(x / sube, 0, 1) * np.clip((s - x) / baja, 0, 1)
    return y * vol * vol * (3 - 2 * vol) / len(notas) / 2.2


def zanfona(notas, s, sube=2.0, baja=2.0, brillo=1500):
    """El zumbido de una rueda contra las cuerdas. Raspa un poco, y no para."""
    x = t(s); rueda = 1 + .10 * np.sin(2 * np.pi * 5.3 * x) + .05 * np.sin(2 * np.pi * 2.65 * x + 1)
    y = np.zeros(len(x))
    for n in notas:
        for d in (-.04, .05):
            fase = np.cumsum(np.full(len(x), hz(n + d))) / R + azar.uniform()
            y += np.tanh(3 * np.sin(2 * np.pi * fase)) + .5 * (2 * (fase % 1) - 1)
    y = filtro(y, 60, brillo) + .02 * filtro(ruido(s), 1500, 4500)
    vol = np.clip(x / sube, 0, 1) * np.clip((s - x) / baja, 0, 1)
    return y * rueda * vol / len(notas) / 2


def trompa(n, s, desde=None, fuerza=1.0):
    """Un cuerno de caza: abre al empezar y se cierra al irse."""
    x = t(s); f = np.full(len(x), hz(n))
    if desde is not None: f = hz(desde) + (hz(n) - hz(desde)) * np.clip(x / .12, 0, 1)
    f = f * (1 + .004 * np.sin(2 * np.pi * 5.1 * x) * np.clip((x - .4) / .5, 0, 1))
    fase = 2 * np.pi * np.cumsum(f) / R
    abre = np.clip(x / .09, 0, 1) * (.75 + .25 * np.exp(-x * 3)) * np.clip((s - x) / .2, 0, 1) * fuerza
    y = sum(np.sin(k * fase) * abre ** (1 + .32 * k) / k ** .75 for k in range(1, 13))
    return filtro(y, 90, 3200) * .5


def bombo(fuerte=1.0, s=.9, n=33):
    """Un tambor grande de piel."""
    y = np.sin(barre(hz(n) * 2.6, hz(n), s, .22)) * np.exp(-5.2 * t(s))
    y = y * .7 + .55 * modos(s, [(hz(n) * 1.59, 1, 9), (hz(n) * 2.14, .8, 11), (hz(n) * 2.65, .6, 14)])   # lo que se oye en el altavoz de un móvil
    y += cae(filtro(ruido(s), 200, 1400), 55) * .7 * fuerte + cae(filtro(ruido(s), 1500, 5000), 120) * .25 * fuerte
    return forma(np.tanh(y * 1.3), .001, .1)


def pandero(fuerte=1.0, s=.35):
    """El toque seco de los dedos en un pandero."""
    y = modos(s, [(196, .8, 16), (312, .6, 20), (447, .4, 26)]) + cae(filtro(ruido(s), 900, 5200), 38) * 1.1
    return forma(y * fuerte, .001, .05) * .6


def sonaja(s=.12):
    return forma(cae(filtro(ruido(s), 5200, 11000), 34), .012, .03)


# ------------------------------------------------------------------ Músicas. Todas en re y con la misma idea: re, la, sol, fa, mi, re.

@suena(lufs=-20, kbps=112, estereo=True)
def calma():
    """De día: un laúd que mece y una flauta que cuenta la idea. En seis por ocho. Al final calla un rato, para que se oiga el valle."""
    c = .285; compas = 6 * c
    acordes = [("D3", "A3", "D4", "F4"), ("C3", "G3", "C4", "E4"), ("G2", "G3", "B3", "D4"), ("D3", "A3", "D4", "F4"),
               ("F2", "A3", "C4", "F4"), ("C3", "G3", "C4", "E4"), ("A2", "A3", "C4", "E4"), ("D3", "A3", "D4", "F4")]
    melodia = [("D4", 3), ("A4", 3), ("G4", 2), ("F4", 1), ("E4", 3), ("D4", 2), ("E4", 1), ("G4", 3), ("F4", 2), ("E4", 1), ("D4", 3),
               ("A4", 3), ("C5", 3), ("B4", 2), ("A4", 1), ("G4", 3), ("A4", 1.5), ("G4", 1.5), ("E4", 3), ("D4", 6)]
    p = Pista(compas * 28 + 12)
    for v in range(28):
        a = acordes[v % 8] if v < 24 else acordes[(0, 1, 2, 3)[v - 24]]
        for k, i in enumerate((0, 1, 2, 3, 2, 1)):
            if v == 27 and k > 0: break
            if v < 4 and k in (4,): continue
            n = m(a[i]) + (12 if v >= 16 and k == 3 and v % 2 else 0)
            p.pon(cuerda(n, 2.8, .55 - .1 * (k == 0)), (v * 6 + k) * c + azar.normal(0, .007) + .02, (.42 if k == 0 else .25) * azar.uniform(.88, 1.08), -.25 + .12 * i, .35)
        if 8 <= v < 27:
            p.pon(manto([m(x) for x in a[1:]], compas * 1.35, .8, 1.0, 750), v * compas, .16, .1, .5)
        if v >= 12 and v < 27:
            p.pon(pandero(.5), (v * 6) * c, .10, .35, .3); p.pon(pandero(.35), (v * 6 + 3) * c, .06, .35, .3)
    for vuelta in (4, 16):
        x, antes = vuelta * 6 * c, None
        for n, d in melodia:
            p.pon(flauta(m(n) + 12 * (vuelta == 16 and False), d * c * 1.02, .05, antes), x, .15 if vuelta == 4 else .17, .2, .55)
            antes = m(n); x += d * c
        if vuelta == 16:   # la segunda vez, otra voz por debajo
            x = vuelta * 6 * c
            for n, d in melodia:
                b = m(n) - (3 if NOTA[n[:-1]] in (5, 0, 7) else 4 if NOTA[n[:-1]] in (4, 9, 11) else 5)
                p.pon(flauta(b, d * c, .04), x + .015, .075, -.35, .6); x += d * c
    p.pon(cuerda(m("D2"), 5, .6), compas * 27, .35, 0, .5)
    return p.mezcla(2.6, baja=5)


@suena(lufs=-24, kbps=96, estereo=True)
def noche():
    """De noche: muy pocas notas de arpa, muy lejos unas de otras, y un manto que respira."""
    p = Pista(76)
    for i, (l, s) in enumerate([(("D3", "A3", "E4"), 12), (("A#2", "F3", "D4"), 12), (("F2", "C3", "A3"), 12), (("C3", "G3", "D4"), 12), (("D3", "A3", "F4"), 14)]):
        p.pon(manto([m(x) for x in l], s + 3, 4, 5, 560), i * 11.6, .34, 0, .7)
    idea = [(1.5, "D5"), (3.2, "A4"), (7.2, "G4"), (8.1, "F4"), (9.6, "E4"), (13.4, "D5"), (15, "F5"), (19.2, "E5"), (20, "D5"), (21.4, "A4"),
            (25.6, "C5"), (27.2, "A4"), (31.4, "G4"), (32.3, "A4"), (36.8, "D5"), (38.4, "E5"), (39.2, "D5"), (42.6, "G4"), (47.4, "F4"), (49, "E4"), (50.8, "D4")]
    for x, n in idea:
        p.pon(cuerda(m(n), 4.5, .72, .9975), x, .30, azar.uniform(-.5, .5), .95)
        if azar.random() < .4: p.pon(cuerda(m(n) - 12, 4.5, .75, .9975), x + .02, .14, 0, .8)
    for x, n, d in ((24, "D4", 2.6), (27, "F4", 1.2), (28.3, "E4", 3.4), (46, "A3", 2.2), (48.4, "C4", 1.2), (49.8, "D4", 4.4)):
        p.pon(flauta(m(n), d, .09), x, .10, .3, 1.0)
    return p.mezcla(4.2, 3200, sube=.5, baja=7)


@suena(lufs=-22, kbps=96, estereo=True)
def tension():
    """La horda se ve venir: la zanfona no para, el tambor late y la nota de al lado roza."""
    s = 44; p = Pista(s)
    p.pon(zanfona([m("D2"), m("A2"), m("D3")], s - 2, 4, 5, 900), 0, .30, 0, .35)
    for x in np.arange(3, s - 7, 2.0):
        u = min(1, x / 22)
        p.pon(bombo(.6, n=37), x, .30 + .30 * u, 0, .35); p.pon(bombo(.5, n=37), x + .34, .17 + .20 * u, 0, .35)
    for x, l in ((6, ("D#4", "A4")), (14, ("F4", "G#4")), (22, ("D#4", "A4")), (29, ("D#4", "G#4", "D5"))):
        p.pon(manto([m(n) for n in l], 7.5, 4.5, 2.4, 1500), x, .20, .25 if x % 4 else -.25, .8)
    for x, n, d in ((10, "D3", 1.6), (11.6, "A3", 3), (26, "D3", 1.2), (27.2, "A3", 1.2), (28.4, "G#3", 3.6)):
        p.pon(trompa(m(n), d, None, .7), x, .13, -.2, 1.0)
    for x in np.arange(18, s - 7, .5):
        p.pon(sonaja(), x, .05 + .05 * ((x * 2) % 4 == 0), .5, .3)
    return p.mezcla(3.2, 3400, sube=1.0, baja=4.5)


@suena(lufs=-17, kbps=112, estereo=True)
def horda():
    """Ya están aquí: tambores, bajo que galopa y el cuerno con la misma idea de la flauta, pero a gritos."""
    c = 60 / 138 / 2; compas = 8 * c; v = 24
    p = Pista(compas * v + 3.2)
    bajos = ["D2", "D2", "A#1", "C2", "D2", "D2", "F2", "A1"]
    quinta = {"D2": ("D3", "A3"), "A#1": ("A#2", "F3"), "C2": ("C3", "G3"), "F2": ("F3", "C4"), "A1": ("A2", "E3")}
    for i in range(v):
        x0, b = i * compas, bajos[i % 8]
        lleno = i >= 4
        for k in range(8):
            x = x0 + k * c + azar.normal(0, .002)
            if k in (0, 3, 6): p.pon(bombo(1.0, .7, 37), x, .58 if k == 0 else .40, 0, .14)
            if lleno and k in (2, 4, 7): p.pon(pandero(1.1), x, .26, .4, .2)
            if i % 4 == 3 and k >= 5: p.pon(bombo(.9, .5, 43), x, .34, -.4, .2); p.pon(bombo(.8, .4, 48), x + c / 2, .22, .4, .2)
            p.pon(sonaja(.08), x, .10 if k % 2 else .16, -.5, .1)
            if k in (0, 2, 3, 5, 6, 7): p.pon(cuerda(m(b) + 12 * (k in (3, 7)), .55, .25, .99, .1), x, .42 if k == 0 else .30, -.1, .08)
        if lleno: p.pon(zanfona([m(n) for n in quinta[b]], compas * 1.02, .03, .05, 1700), x0, .20, .15, .2)
    idea = [("D3", 4), ("A3", 4), ("G3", 2), ("F3", 2), ("E3", 4), ("F3", 2), ("G3", 2), ("A3", 4), ("C4", 3), ("A3", 1), ("G3", 4),
            ("D4", 6), ("C4", 2), ("A3", 6), ("F3", 2), ("A#3", 3), ("A3", 1), ("G3", 2), ("F3", 2), ("E3", 4), ("C#4", 4)]
    for de, sube in ((8, 0), (16, 0)):
        x, antes = de * compas, None
        for n, d in idea:
            p.pon(trompa(m(n) + sube, d * c * .96, antes), x, .27, -.2, .45)
            if de == 16: p.pon(trompa(m(n) + 12, d * c * .9, None, .8), x + .01, .11, .35, .5)
            antes = m(n); x += d * c
    p.pon(bombo(1.2, 1.4, 34), v * compas, .8, 0, .5); p.pon(trompa(m("D3"), 1.3), v * compas, .22, -.2, .6)
    p.pon(cuerda(m("D2"), 2.4, .3), v * compas, .5, 0, .4)
    return p.mezcla(1.9, 4600, sube=.005, baja=1.2)


# ------------------------------------------------------------------ Ambiente, en bucle

def _aire(s, bajo, alto, racha, silbo):
    fuerza = lento(s, racha) * .65 + lento(s, racha / 3.1) * .35
    x = ruido(s)
    grueso = filtro(x, bajo, alto) * (.25 + fuerza)
    fino = filtro(x, alto, alto * 3.2) * fuerza ** 2.4 * .6
    # El silbido entre los troncos: un tono que sube con la racha.
    f = silbo * (.75 + .6 * fuerza); z = np.sin(2 * np.pi * np.cumsum(f * (1 + .01 * lento(s, .11, -1, 1))) / R)
    aulla = z * filtro(np.abs(filtro(x, 300, 900)), alto=9) * fuerza ** 3 * 1.6
    return grueso + fino + aulla


@suena(lufs=-27, kbps=72, estereo=True)
def viento():
    return np.array([forma(_aire(26, 110, 520, 3.4, 410), 3, 3) for _ in range(2)])


@suena(lufs=-20, kbps=80, estereo=True)
def ventisca():
    return np.array([forma(_aire(24, 130, 900, 1.9, 620) + .25 * filtro(ruido(24), 2500, 7000) * lento(24, 1.1), 2.5, 2.5) for _ in range(2)])


@suena(lufs=-25, kbps=72)
def fuego():
    s = 18; y = filtro(ruido(s), 70, 420) * (.35 + .5 * lento(s, .35)) * .8 + filtro(ruido(s), 900, 3600) * (.05 + .08 * lento(s, .2))
    for _ in range(190):   # chasquidos, casi siempre en racimo
        i = azar.uniform(.2, s - .5)
        for k in range(azar.integers(1, 5)):
            f, d = azar.uniform(900, 5200), azar.uniform(.004, .03)
            x = cae(filtro(ruido(.05), f * .6, min(16000, f * 1.6)), 1 / d) * azar.uniform(.2, 1) ** 2 * 3.2
            j = int(R * (i + k * azar.uniform(.01, .07))); y[j:j + len(x)] += x[:max(0, len(y) - j)]
    for _ in range(9):     # un leño que se parte
        x = cae(filtro(ruido(.16), 250, 1600), 34) * 2.6; j = int(R * azar.uniform(.5, s - 1)); y[j:j + len(x)] += x
    return forma(y, 1.2, 1.2)


@suena(lufs=-27, kbps=72)
def agua():
    s = 20; y = filtro(ruido(s), 300, 1500) * (.2 + .25 * lento(s, .6))
    for _ in range(620):   # burbujas: cada una es un tono que sube
        f, d = azar.uniform(420, 1700), azar.uniform(.02, .07)
        x = np.sin(barre(f, f * azar.uniform(1.15, 1.6), d)) * np.sin(np.linspace(0, np.pi, int(R * d))) ** 1.4 * azar.uniform(.05, .45)
        j = int(R * azar.uniform(.1, s - .2)); y[j:j + len(x)] += x
    return forma(y, 1.6, 1.6)


@suena(lufs=-28, kbps=72, estereo=True)
def pajaros():
    """Solo cuando se ha ido la nieve."""
    p = Pista(26); clases = []
    for _ in range(4):
        base = azar.uniform(2600, 4700)
        clases.append(([(base * azar.uniform(.8, 1.3), base * azar.uniform(.75, 1.35), azar.uniform(.05, .15), azar.uniform(.02, .07)) for _ in range(azar.integers(2, 6))], azar.uniform(-.9, .9)))
    x = .6
    while x < 23:
        silabas, lado = clases[azar.integers(4)]; y = x; lejos = azar.uniform(.12, .5)
        for _ in range(azar.integers(1, 4)):
            for f0, f1, d, hueco in silabas:
                fase = barre(f0, f1, d); z = np.sin(fase + 1.2 * np.sin(2 * np.pi * 38 * t(d)[:len(fase)])) * np.sin(np.linspace(0, np.pi, len(fase))) ** .8
                p.pon(z, y, lejos, lado, .8); y += d + hueco
            y += azar.uniform(.08, .3)
        x = y + azar.uniform(.2, 2.1)
    return p.mezcla(1.6, 6500, sube=.3, baja=2)


# ------------------------------------------------------------------ Golpes y voces. Los que más se repiten llevan número, para que no suenen iguales.

def _lejos(y, sala=1.2, cuanto=.5, brillo=3500):
    p = Pista(len(y) / R + sala); p.pon(y, 0, 1, 0, cuanto)
    return p.mezcla(sala, brillo, .001, .3).mean(0)


def _madera(f, s=.32, seco=1.0):
    return modos(s, [(f, 1, 26), (f * 1.72, .7, 34), (f * 2.63, .5, 48), (f * 3.9, .3, 70)]) + cae(filtro(ruido(s), 700, 5500), 95) * 1.5 * seco


for _k in (1, 2, 3):
    def _f(k=_k): return _lejos(np.concatenate([_madera(178 + 23 * k), np.zeros(200)]) + np.concatenate([cae(filtro(ruido(.32), 2200, 7000), 60) * .35, np.zeros(200)]), .7, .35)
    _f.__name__ = f"hacha{_k}"; suena(None, .7)(_f)
    def _f(k=_k): return _lejos(modos(.4, [(1480 + 210 * k, .8, 24), (2310 + 160 * k, .6, 30), (3920, .35, 42)]) * .6 + cae(filtro(ruido(.4), 1200, 7500), 75) * 1.2 + cae(filtro(ruido(.4), 180, 700), 45) * .8, .7, .3)
    _f.__name__ = f"pico{_k}"; suena(None, .6)(_f)
    def _f(k=_k): return _lejos(_madera(330 + 55 * k, .22, .7) + modos(.22, [(2650 + 130 * k, .25, 38)]), .5, .25)
    _f.__name__ = f"martillo{_k}"; suena(None, .6)(_f)
    def _f(k=_k): return _lejos(modos(1.1, [(820 + 12 * k, .5, 7), (1985 + 9 * k, .8, 6), (3140, .5, 9), (4720, .3, 13), (6480, .15, 18)]) + cae(filtro(ruido(1.1), 1500, 8000), 110), .8, .3)
    _f.__name__ = f"yunque{_k}"; suena(None, .5)(_f)

for _k in (1, 2, 3, 4):
    def _f(k=_k):
        """Nieve pisada: no es un golpe, son cien granos que ceden uno tras otro."""
        s = .27; y = np.zeros(int(R * s))
        for _ in range(130):
            i = azar.beta(1.6, 2.6) * (s - .03); f = azar.uniform(700, 3800) * (1 + .3 * np.sin(k))
            x = cae(filtro(ruido(.014), f * .7, f * 1.5), 330) * azar.uniform(.2, 1); j = int(R * i); y[j:j + len(x)] += x
        return forma(y + filtro(ruido(s), 90, 380) * np.sin(np.linspace(0, np.pi, len(y))) ** 2 * .22, .004, .05)
    _f.__name__ = f"nieve{_k}"; suena(None, .5)(_f)
    def _f(k=_k): return forma(cae(filtro(ruido(.16), 120, 700 + 90 * k), 38) * 1.4 + cae(filtro(ruido(.16), 1200, 3800), 60) * .25, .003, .04)
    _f.__name__ = f"tierra{_k}"; suena(None, .45)(_f)

for _k in (1, 2, 3):
    def _f(k=_k):
        """Lo que viene del bosque: una garganta que ya no sabe hablar."""
        s = 1.5 + .25 * k; x = t(s); f = (74 + 9 * k) * (1 + .28 * np.sin(np.pi * x / s)) * (1 + .05 * lento(s, .06, -1, 1))
        fase = np.cumsum(f) / R; y = (2 * (fase % 1) - 1) + .5 * np.sign(np.sin(np.pi * fase * 2)) * lento(s, .04) + ruido(s) * .35
        abre = np.sin(np.pi * x / s)
        y = filtro(y, 260, 480 + 90 * k) + filtro(y, 780, 1150) * abre * .8 + filtro(y, 2200, 2900) * .16
        return _lejos(np.tanh(y * abre ** .8 * 1.8), 1.4, .7, 2600)
    _f.__name__ = f"gemido{_k}"; suena(None, .6)(_f)


def _campana(f, s, brillo=1.0):
    return modos(s, [(f * .5, .5, .9), (f, .8, 1.3), (f * 1.19, .55, 1.7), (f * 1.5, .4, 2.2), (f * 2.0, .6 * brillo, 2.6), (f * 2.51, .35 * brillo, 3.6), (f * 3.01, .3 * brillo, 4.8), (f * 4.1, .2 * brillo, 8)]) + cae(filtro(ruido(s), 1200, 6000), 90) * .5


@suena(None, .75, 80)
def campana():
    """La del aviso: dos toques."""
    p = Pista(4.2)
    for x in (0, .62): p.pon(_campana(392, 3.2), x, .5, 0, .35)
    return p.mezcla(1.8, 5000, .001, 1.2).mean(0)

@suena(None, .8, 80)
def alarma():
    """Que se levante todo el mundo: la campana sin parar."""
    p = Pista(4.4)
    for k in range(8): p.pon(_campana(392 if k % 2 == 0 else 370, 1.9), k * .3, .42, 0, .3)
    return p.mezcla(1.6, 5000, .001, 1.0).mean(0)

@suena(None, .8, 80)
def cuerno():
    """Algo grave pide respuesta."""
    p = Pista(3.8); p.pon(trompa(m("D3"), .7), 0, .5, 0, .6); p.pon(trompa(m("A3"), 1.7, m("D3")), .62, .55, 0, .7)
    return p.mezcla(2.2, 3000, .002, 1.0).mean(0)

@suena(None, .6, 80)
def hallazgo():
    """Algo bueno: un arpa que sube."""
    p = Pista(3.2)
    for k, n in enumerate(("D4", "F4", "A4", "D5", "E5", "A5")): p.pon(cuerda(m(n), 2.2, .45), k * .085, .4, 0, .5)
    return p.mezcla(1.8, 6000, .001, 1.0).mean(0)

@suena(None, .7, 80)
def pena():
    """Ha muerto alguien: una campanada muy grave y tres notas que bajan."""
    p = Pista(5.4); p.pon(_campana(147, 4.6, .3), 0, .5, 0, .5)
    for x, n, d in ((.5, "F4", .8), (1.3, "E4", .8), (2.1, "D4", 2.0)): p.pon(flauta(m(n), d, .08), x, .22, 0, .8)
    return p.mezcla(2.6, 3000, .001, 1.4).mean(0)

@suena(None, .65, 80)
def obra():
    """Terminada: tres martillazos y un acorde."""
    p = Pista(2.8)
    for k, x in enumerate((0, .16, .32)): p.pon(_madera(300 + 40 * k), x, .5, 0, .25)
    for k, n in enumerate(("D3", "A3", "D4", "F#4")): p.pon(cuerda(m(n), 2, .5), .52 + k * .02, .35, 0, .4)
    return p.mezcla(1.5, 5000, .001, .8).mean(0)

@suena(None, .5)
def toque():
    """Los botones son de madera, y suenan a madera."""
    return forma(_madera(520, .1, .5), .001, .03)

@suena(None, .5)
def hoja():
    """Un pergamino que se abre."""
    s = .34; return forma(filtro(ruido(s), 1400, 8000) * (lento(s, .02) ** 2) * np.sin(np.linspace(0, np.pi, int(R * s))) ** .7, .01, .08)

@suena(None, .7)
def tajo():
    s = .3; silba = filtro(ruido(s), 900, 4200) * np.exp(-((t(s) - .06) / .035) ** 2) * .8
    y = silba; y[int(R * .09):] += cae(filtro(ruido(s), 90, 900), 30)[:len(y) - int(R * .09)] * 2.4
    return _lejos(forma(y, .003, .05), .5, .25)

@suena(None, .6)
def flecha():
    s = .42; y = modos(s, [(210, 1, 22), (433, .5, 30)]) * .7 + filtro(ruido(s), 1800, 6000) * np.exp(-((t(s) - .11) / .07) ** 2) * .6
    return _lejos(forma(y, .001, .08), .6, .3)

@suena(None, .85)
def mosquete():
    s = .9; y = cae(ruido(s), 60) * 1.4 + cae(filtro(ruido(s), 60, 900), 9) * 2.2 + np.sin(barre(150, 42, s, .3)) * np.exp(-11 * t(s))
    return _lejos(forma(np.tanh(y * 1.4), .0005, .2), 2.0, .8, 2600)

@suena(None, .5)
def buho():
    y = []
    for f, d, h in ((392, .16, .09), (392, .1, .22), (376, .5, 0)):
        x = t(d); y += [np.sin(barre(f, f * .93, d)) * np.sin(np.linspace(0, np.pi, len(x))) ** .8 + filtro(ruido(d), 300, 600)[:len(x)] * .1, np.zeros(int(R * h))]
    return _lejos(np.concatenate(y), 2.4, 1.0, 1800)

@suena(None, .5)
def lobo():
    s = 3.4; x = t(s); u = x / s
    f = 330 * 2 ** (np.interp(u, [0, .16, .6, .82, 1], [0, .72, .78, .5, .1])) * (1 + .006 * np.sin(2 * np.pi * 5.4 * x) * np.clip(u * 3 - 1, 0, 1))
    fase = 2 * np.pi * np.cumsum(f) / R; y = np.sin(fase) + .35 * np.sin(2 * fase) + .12 * np.sin(3 * fase)
    return _lejos(y * np.clip(x / .35, 0, 1) * np.clip((s - x) / .9, 0, 1), 3.0, 1.3, 1500)

@suena(None, .65)
def ladrido():
    def uno(f):
        s = .17; x = t(s); fase = np.cumsum(f * (1 + .55 * np.sin(np.pi * np.minimum(1, x / .12)))) / R
        y = np.tanh(3 * np.sin(2 * np.pi * fase)) + ruido(s) * .55
        return (filtro(y, 420, 1300) + .5 * filtro(y, 1700, 3000)) * np.sin(np.linspace(0, np.pi, len(x))) ** .6
    return _lejos(np.concatenate([uno(255), np.zeros(int(R * .13)), uno(240)]), .9, .4)

@suena(None, .45)
def gallo():
    """Solo si hay gallinas, y solo una vez al amanecer."""
    trozos = [(520, 640, .16), (650, 700, .13), (720, 930, .22), (930, 560, .75)]
    y = []
    for f0, f1, d in trozos:
        n = int(R * d); x = np.arange(n) / R
        fase = np.cumsum(np.linspace(f0, f1, n) * (1 + .012 * np.sin(2 * np.pi * 17 * x))) / R
        z = np.tanh(2.5 * np.sin(2 * np.pi * fase)) + .15 * azar.uniform(-1, 1, n)
        y += [(filtro(z, 800, 2600) + .4 * filtro(z, 500, 900)) * np.clip(x / .02, 0, 1) * np.clip((d - x) / .05, 0, 1), np.zeros(int(R * .02))]
    return _lejos(np.concatenate(y), 1.6, .7, 3200)


# ------------------------------------------------------------------ Al disco

def guarda(nombre, donde):
    global azar
    f, lufs, pico, kbps, estereo = SONIDOS[nombre]
    azar = np.random.default_rng(zlib.crc32(nombre.encode()))
    x = np.atleast_2d(f())
    x = x - x.mean(1, keepdims=True); x = np.array([filtro(c, bajo=35) for c in x])
    if lufs is None:
        x = x / np.abs(x).max() * pico
    else:
        # Fuerte según el oído: se quita lo muy grave, y se miran solo los ratos en que suena.
        y = np.array([filtro(c, bajo=120) for c in x]); n = R * 4 // 10
        e = (y[:, :y.shape[1] // n * n] ** 2).reshape(len(y), -1, n).mean(2).sum(0); e = e[e > e.max() * .01]
        x = x * 10 ** ((lufs + .7 - 10 * np.log10(e.mean())) / 20)
        x = np.tanh(x / .95) * .95
    ruta = f"{donde}/{nombre}.mp3"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", str(len(x)), "-i", "-", "-map_metadata", "-1", "-c:a", "libmp3lame", "-b:a", f"{kbps}k", ruta],
                   input=x.T.astype("<f4").tobytes(), check=True)
    return f"{nombre}: {x.shape[1] / R:.1f} s, {os.path.getsize(ruta) // 1024} KB, pico {np.abs(x).max():.2f}"


if __name__ == "__main__":
    aqui = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sonidos", "aldea")
    os.makedirs(aqui, exist_ok=True)
    for n in sys.argv[1:] or SONIDOS: print(guarda(n, aqui), flush=True)
