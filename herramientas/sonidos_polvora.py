"""Crea los efectos de sonido de Pólvora. Uso: python3 herramientas/sonidos_polvora.py"""
import wave
import numpy as np

R, azar = 22050, np.random.default_rng(7)
t = lambda s: np.arange(int(R * s)) / R
ruido = lambda s: azar.uniform(-1, 1, int(R * s))
cae = lambda x, k: x * np.exp(-k * np.arange(len(x)) / R)
def grave(x, n):
    return np.convolve(x, np.ones(n) / n, "same")
def tono(f0, f1, s, cuadrada=True):
    f = 2 * np.pi * np.cumsum(np.geomspace(f0, f1, int(R * s))) / R
    return np.sign(np.sin(f)) * .6 if cuadrada else np.sin(f)
def une(*l):
    return np.concatenate(l)
def suma(*l):
    r = np.zeros(max(map(len, l)))
    for x in l: r[:len(x)] += x
    return r
def guarda(nombre, x, volumen=.85):
    x = np.round(x / np.abs(x).max() * 24) / 24 * volumen  # pocos escalones: suena a consola antigua
    x[-200:] *= np.linspace(1, 0, 200)
    with wave.open(f"assets/sonidos/{nombre}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())

guarda("disparo", suma(cae(ruido(.28), 22), cae(tono(420, 50, .22), 16) * .9))
guarda("baja", suma(cae(grave(ruido(.4), 5), 11) * 1.6, cae(tono(190, 40, .35), 9) * .7))
guarda("bum", suma(cae(grave(ruido(.9), 14), 5) * 3, cae(tono(110, 28, .8, False), 5) * 1.3))
guarda("paso", suma(cae(tono(170, 90, .07), 40), cae(ruido(.05), 90) * .5), .5)
guarda("clinc", suma(cae(tono(2300, 2100, .3, False), 13), cae(tono(3500, 3400, .25, False), 17) * .6))
guarda("derrumbe", cae(grave(ruido(.7), 22) * (1 + .6 * np.sign(np.sin(2 * np.pi * 17 * t(.7)))), 4))
guarda("palanca", une(*[une(cae(ruido(.03), 120), np.zeros(int(R * .035))) for _ in range(6)]), .6)
guarda("tope", suma(cae(tono(330, 300, .1), 30), cae(ruido(.04), 100)), .6)
guarda("moneda8", une(cae(tono(988, 988, .07), 10), cae(tono(1319, 1319, .3), 11)), .5)
guarda("premio8", une(*[cae(tono(f, f, .09), 8) for f in (523, 659, 784, 1047)], cae(tono(1319, 1319, .4), 7)), .6)
guarda("gana8", une(*[cae(tono(f, f, d), 5) for f, d in ((392, .12), (523, .12), (659, .12), (784, .24), (659, .12), (1047, .6))]), .6)
guarda("pierde8", une(*[cae(tono(f, f * .97, d), 4) for f, d in ((392, .2), (370, .2), (349, .2), (262, .7))]), .6)

guarda("poder", une(cae(tono(180, 1400, .32), 2), cae(tono(1400, 1400, .25), 9)))
guarda("rayo", suma(cae(tono(1800, 60, .6), 5), cae(ruido(.5), 9) * .8, cae(tono(90, 30, .7, False), 4)))
silba = lambda s: (tono(740, 730, s, False) + tono(932, 920, s, False) + ruido(int(s * R) / R)[:int(R * s)] * .15)
guarda("silbato", une(cae(silba(.18), 2), np.zeros(1100), cae(silba(.55), 3)), .55)
traca = cae(grave(ruido(1.2), 9), 1.2) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 9 * t(1.2))))
guarda("tren", suma(traca * 2, une(cae(silba(.8), 2), np.zeros(10)) * .35))
guarda("martillo", suma(cae(tono(240, 90, .18), 22), cae(grave(ruido(.2), 3), 30)))

# La cuenta del golpe: cada sumando, una nota más arriba.
for n, f in enumerate((523, 587, 659, 784, 880, 1047, 1175, 1319)):
    guarda(f"suma{n + 1}", suma(cae(tono(f, f, .22), 14), cae(tono(f * 2, f * 2, .12, False), 24) * .5), .55)

# Música: galope en mi menor. Melodía propia; `lucha` es la misma idea más rápida y con más bombo.
NOTA = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}
hz = lambda n: 440 * 2 ** ((NOTA[n[:-1]] + 12 * int(n[-1]) - 57) / 12)
def pulso(f, s, ancho=.25, fuerza=1.0):
    x = t(s); e = np.minimum(1, x / .006) * np.exp(-3.2 * x / s) * np.minimum(1, (s - x) / .01)
    return ((x * f % 1 < ancho) * 2 - 1.0) * e * fuerza
def silbido(f, s):
    x = t(s); vib = 1 + .006 * np.sin(2 * np.pi * 5.5 * x) * np.minimum(1, x * 4)
    return np.sin(2 * np.pi * np.cumsum(f * vib) / R) * np.minimum(1, x / .03) * np.minimum(1, (s - x) / .05)
MELODIA = [("E4", 3), ("G4", 1), ("B4", 4), ("A4", 2), ("G4", 2), ("F#4", 4), ("G4", 3), ("A4", 1), ("B4", 4), ("D5", 2), ("B4", 2), ("E4", 4),
           ("C5", 3), ("B4", 1), ("A4", 4), ("B4", 2), ("A4", 2), ("G4", 4), ("F#4", 3), ("G4", 1), ("A4", 2), ("F#4", 2), ("E4", 6), ("", 2)]
BAJO = ["E2", "E2", "G2", "B1", "C2", "G2", "B1", "E2"]
ACORDE = {"E2": ["E3", "G3", "B3"], "G2": ["G3", "B3", "D4"], "B1": ["F#3", "A3", "B3"], "C2": ["E3", "G3", "C4"]}
def musica(nombre, negra, vueltas, fuerte):
    paso = negra / 4; compas = negra * 4; total = int(R * compas * 8 * vueltas); x = np.zeros(total + R)
    def pon(k, s): i = int(k * R); s = s[:len(x) - i]; x[i:i + len(s)] += s
    for v in range(vueltas):
        base = v * compas * 8
        for c, b in enumerate(BAJO):
            for q in range(4):
                for d, g in ((0, 1), (2, .5), (3, .7)):  # tacatá, tacatá: el galope
                    k = base + c * compas + (q * 4 + d) * paso
                    pon(k, pulso(hz(b) * (1 if q % 2 == 0 else 1.5), paso * 1.6, .5, .22 * g))
                    if fuerte or v % 2: pon(k, cae(ruido(.04), 110) * .16 * g)
                if q % 2: pon(base + c * compas + q * negra, cae(ruido(.09), 45) * (.3 if fuerte else .14))
                if fuerte: pon(base + c * compas + q * negra, cae(tono(120, 45, .1, False), 28) * .5)
            for q in range(8):
                pon(base + c * compas + q * negra / 2, pulso(hz(ACORDE[b][q % 3]), negra / 2, .125, .07))
        k = base
        for n, d in MELODIA * 2:
            if k >= base + compas * 8 - .001: break
            s = d * paso * 2
            if n and (fuerte or v % 2 == 0 or v == vueltas - 1): pon(k, silbido(hz(n), s) * .2 + pulso(hz(n), s, .25, .06))
            k += s
    x[:R] += x[total:total + R]  # la cola suena sobre el principio: no se nota el corte
    x = x[:total]; x = np.tanh(x * 1.4); x = x / np.abs(x).max() * .5
    with wave.open(f"assets/sonidos/{nombre}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
musica("musica", .50, 2, False)
musica("lucha", .40, 2, True)

# Van al final para que lo de arriba salga siempre idéntico.
guarda("alma", suma(cae(tono(420, 1680, .5, False), 5), cae(tono(630, 2520, .5, False), 6) * .5, np.concatenate([np.zeros(int(R * .12)), cae(tono(840, 3360, .4, False), 7) * .35])), .5)
guarda("yunque", suma(cae(tono(1480, 1460, .5, False), 9), cae(tono(2210, 2190, .4, False), 12) * .7, cae(tono(3730, 3700, .25, False), 20) * .4, cae(ruido(.03), 120)), .6)
# Gente que jalea: ruido con cuerpo de voz que sube y se apaga, y unas palmas sueltas.
gentio = grave(ruido(1.1), 7) * np.minimum(1, t(1.1) / .12) * np.exp(-2.4 * t(1.1)) * (1 + .5 * np.sin(2 * np.pi * 6 * t(1.1)))
palmas = np.zeros(int(R * 1.1))
for k in azar.uniform(.05, .95, 26):
    x = cae(ruido(.03), 110); palmas[int(k * R):int(k * R) + len(x)] += x * .35
guarda("publico", suma(gentio * 2.2, palmas), .5)

# Azar, armas y músculos.
guarda("bocado", une(*[une(suma(cae(ruido(.07), 60), cae(tono(260, 120, .07), 40) * .5), np.zeros(int(R * .06))) for _ in range(3)]), .55)
guarda("crece", suma(cae(tono(90, 420, .5), 2), cae(tono(135, 630, .5), 3) * .5), .55)
guarda("encoge", cae(tono(900, 90, .55, False) * (1 + .4 * np.sin(2 * np.pi * 22 * t(.55))), 3), .5)
guarda("empuje", suma(cae(tono(130, 40, .3), 10), cae(grave(ruido(.3), 9), 14) * 2), .8)
guarda("rodillo", une(*[une(cae(tono(f, f, .028), 60), np.zeros(int(R * .022))) for f in (880, 990, 1100, 990) * 5]), .3)
guarda("escopetazo", suma(cae(ruido(.5), 11), cae(tono(220, 30, .4), 9) * 1.1, np.concatenate([np.zeros(int(R * .3)), cae(ruido(.05), 90) * .5, np.zeros(int(R * .06)), cae(ruido(.05), 90) * .6])))
guarda("llamas", cae(grave(ruido(.9), 4) * (1 + .5 * np.sin(2 * np.pi * 13 * t(.9))), 2.6), .7)
guarda("silba", grave(ruido(.5), 3) * np.abs(np.sin(2 * np.pi * 7 * t(.5))) * np.exp(-1.5 * t(.5)), .4)
guarda("gordo", une(*[cae(tono(f, f, .07), 6) for f in (784, 988, 1175, 1568) * 3], cae(tono(1568, 1568, .5), 5)), .6)
guarda("mala", une(*[cae(tono(f, f * .94, .16), 5) for f in (330, 311, 294)], cae(tono(277, 180, .6), 3)), .55)

# Cuchillos, cestas y barreras.
guarda("tajo", grave(ruido(.16), 2) * np.sin(np.pi * np.minimum(1, t(.16) / .16)) ** 2 * np.linspace(.4, 1, int(R * .16)), .5)
guarda("clava", suma(cae(ruido(.05), 90), cae(tono(190, 60, .2), 18), cae(tono(2400, 1900, .12, False), 40) * .5), .75)
guarda("cesta", une(*[suma(cae(grave(ruido(.09), 4), 45) * 1.5, cae(tono(f, f * .8, .09), 40) * .4) for f in (240, 180, 210)]), .6)
guarda("madera", suma(*[np.concatenate([np.zeros(int(R * d)), cae(ruido(.12), 35), ]) for d in (0, .05, .11, .19)], cae(tono(160, 55, .35), 9)), .75)
