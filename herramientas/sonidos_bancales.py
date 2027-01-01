"""Crea los sonidos de Bancales: madera, agua y tierra, sin notas electrónicas. Uso: python3 herramientas/sonidos_bancales.py"""
import wave
import numpy as np

R, azar = 22050, np.random.default_rng(5)
t = lambda s: np.arange(int(R * s)) / R
def golpe(f, s, k):
    return np.sin(2 * np.pi * f * t(s)) * np.exp(-k * t(s))
def suave(x, n):
    return np.convolve(x, np.ones(n) / n, "same")
def mezcla(largo, *l):
    r = np.zeros(int(R * largo))
    for cuando, x in l:
        i = int(R * cuando); x = x[:len(r) - i]; r[i:i + len(x)] += x
    return r
def guarda(nombre, x, volumen):
    x = x / np.abs(x).max() * volumen
    x[-200:] *= np.linspace(1, 0, 200)
    with wave.open(f"assets/sonidos/{nombre}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())

def piedra(f=1):  # Un canto sobre madera: clic seco y caja que resuena.
    return mezcla(.22, (0, golpe(1900 * f, .05, 110)), (0, golpe(620 * f, .12, 48) * .9), (0, golpe(210, .2, 26) * .7), (0, azar.uniform(-1, 1, 400) * np.linspace(1, 0, 400) ** 3 * .5))
def gota(f):
    x = t(.16)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + 2.2 * x)) / R) * np.exp(-26 * x)
def tierra(s, n, k):
    return suave(azar.uniform(-1, 1, int(R * s)), n) * np.exp(-k * t(s)) * np.minimum(1, t(s) * 18)

guarda("b_piedra", piedra(), .75)
guarda("b_piedra2", piedra(.84), .7)
guarda("b_caen", mezcla(.7, *[(k * .07 + azar.uniform(0, .02), piedra(1.1 - k * .05) * (1 - k * .11)) for k in range(6)]), .7)
guarda("b_agua", mezcla(.6, (0, gota(520)), (.11, gota(700) * .8), (.2, gota(610) * .6), (.33, gota(880) * .5)), .5)
guarda("b_tierra", mezcla(1.0, (0, tierra(1.0, 60, 4) * 3), (.05, golpe(58, .7, 6) * .5), *[(azar.uniform(.1, .7), piedra(.6) * .12) for _ in range(7)]), .8)
guarda("b_viento", suave(azar.uniform(-1, 1, int(R * .9)), 9) * np.sin(np.pi * t(.9) / .9) ** 2, .5)
guarda("b_toca", golpe(820, .06, 70), .3)
# Campanas de viento para quien gana; dos maderas graves para quien pierde.
guarda("b_gana", mezcla(2.0, *[(k * .13, golpe(f, 1.6, 2.8) + golpe(f * 2.76, 1.6, 7) * .25) for k, f in enumerate((523, 587, 784, 880, 1175))]), .5)
guarda("b_pierde", mezcla(1.0, (0, golpe(196, .6, 7)), (.26, golpe(147, .7, 6))), .55)
