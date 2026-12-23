"""Crea los efectos de sonido del póker. Uso: python3 herramientas/sonidos_poquer.py"""
import wave
import numpy as np

R, azar = 22050, np.random.default_rng(11)
def golpe(f, s, k, ruido=0.0):
    x = np.arange(int(R * s)) / R
    return (np.sin(2 * np.pi * f * x) + azar.uniform(-1, 1, len(x)) * ruido) * np.exp(-k * x)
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

# Fichas de arcilla: chasquidos cortos y agudos, cada uno un poco distinto.
ficha = lambda: golpe(azar.uniform(2600, 4200), .06, 90, .5) + golpe(azar.uniform(5200, 6800), .06, 120) * .5
guarda("fichas", mezcla(.3, *[(k * .045, ficha() * (1 - k * .12)) for k in range(4)]), .5)
guarda("bote", mezcla(.95, *[(.02 + .75 * (k / 17) ** 1.3, ficha() * azar.uniform(.5, 1)) for k in range(18)]), .55)
# Nudillos en la mesa: pasar.
guarda("toctoc", mezcla(.32, (0, golpe(170, .12, 38, .25)), (.13, golpe(160, .14, 34, .25) * .85)), .6)
guarda("latido", mezcla(.9, (0, golpe(58, .3, 13)), (.22, golpe(50, .4, 10) * .75)), .85)
guarda("plaf", mezcla(.4, (0, golpe(140, .2, 22, 1.3)), (.05, golpe(90, .3, 14, .5) * .6)), .55)
# Un acorde cálido para quien gana.
guarda("ganas", mezcla(1.3, *[(k * .07, golpe(f, 1.2, 3.6) + golpe(2 * f, 1.2, 6) * .3) for k, f in enumerate((392, 494, 587, 784))]), .5)
