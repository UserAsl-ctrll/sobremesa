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
