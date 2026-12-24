"""Las texturas del suelo de Empalizada: se repiten sin costura y cubren 8 × 8 casillas.
Uso: python3 herramientas/texturas.py   (necesita numpy y Pillow; deja los .webp en assets/valle)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 512
azar = np.random.default_rng(7)


def ruido(celdas, semilla):
    """Ruido suave que casa por los bordes, de 0 a 1."""
    r = np.random.default_rng(semilla).random((celdas, celdas))
    t = np.arange(N) * celdas / N
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    a, b = r[i % celdas], r[(i + 1) % celdas]
    fila = a * (1 - f)[:, None] + b * f[:, None]
    return fila[:, i % celdas] * (1 - f) + fila[:, (i + 1) % celdas] * f


def capas(semilla, *celdas):
    s = sum(ruido(c, semilla + k) * .55 ** k for k, c in enumerate(celdas))
    # Se retuerce un poco, para que no se note la cuadrícula.
    j, i = np.mgrid[0:N, 0:N]
    for k in range(2):
        u, v = ruido(5, semilla + 50 + k), ruido(5, semilla + 60 + k)
        s = s[(j + ((u - .5) * 170).astype(int)) % N, (i + ((v - .5) * 170).astype(int)) % N]
    return (s - s.min()) / (s.max() - s.min())


def tine(mapa, colores):
    """Pinta un mapa de 0 a 1 con escalones de color de borde blando, como capas de aguada."""
    c = np.array([[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in colores], float)
    x = np.clip(mapa, 0, .9999) * (len(c) - 1)
    i = x.astype(int)
    f = np.clip((x - i - .32) / .36, 0, 1)[..., None]
    return c[i] * (1 - f) + c[i + 1] * f


def trazos(img, n, dibuja, semilla):
    """Repite un dibujito `n` veces por toda la hoja, dando la vuelta por los bordes. A cuatro aumentos, para que salga fino."""
    e = 3
    capa = Image.new('RGBA', (N * e, N * e))
    d = ImageDraw.Draw(capa)
    z = np.random.default_rng(semilla)
    for _ in range(n):
        x, y = z.random(2) * N
        s = z.random(6)
        for dx in (-N, 0, N):
            for dy in (-N, 0, N):
                if -40 < x + dx < N + 40 and -40 < y + dy < N + 40:
                    dibuja(d, (x + dx) * e, (y + dy) * e, s, e)
    return Image.alpha_composite(img.convert('RGBA'), capa.resize((N, N), Image.LANCZOS)).convert('RGB')


def guarda(img, nombre):
    img.save(f'assets/valle/{nombre}.webp', quality=82, method=6)


def base(mapa, colores, grano=3):
    a = tine(mapa, colores) + (azar.random((N, N, 1)) - .5) * grano
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'))


# Hierba: aguadas de verde, matas y alguna flor.
def mata(color):
    def f(d, x, y, s, e):
        l = (4 + s[0] * 5) * e
        for k in (-1, 0, 1):
            d.line([(x + k * 2 * e, y), (x + k * (3 + s[1] * 2) * e, y - l * (1 - abs(k) * .3))], fill=color, width=int(1.6 * e))
    return f


def flor(d, x, y, s, e):
    c = [(250, 244, 214, 255), (246, 205, 92, 255), (222, 170, 214, 255)][int(s[0] * 3)]
    for k in range(4):
        a = k * np.pi / 2 + s[1]
        u, v = x + np.cos(a) * 1.7 * e, y + np.sin(a) * 1.7 * e
        d.ellipse([u - 1.3 * e, v - 1.3 * e, u + 1.3 * e, v + 1.3 * e], fill=c)
    d.ellipse([x - e, y - e, x + e, y + e], fill=(196, 128, 40, 255))


def hoja(colores, clara, oscura):
    def f(d, x, y, s, e):
        r = (1.2 + s[0] * 1.8) * e
        d.ellipse([x - r * 1.5, y - r, x + r * 1.5, y + r], fill=colores[int(s[1] * len(colores))])
    return f


h = base(capas(3, 3, 7, 15, 40), ['6dab3b', '72b03d', '78b741', '7dbb43', '82bf46'])
h = trazos(h, 420, mata((72, 132, 44, 150)), 1)
h = trazos(h, 260, mata((166, 216, 92, 150)), 2)
guarda(trazos(h, 34, flor, 3), 'hierba')

# Otoño: la misma hierba, cansada, con hojas caídas.
h = base(capas(3, 3, 7, 15, 40), ['8c9c3c', '93a13e', '9aa640', '9faa42', 'a4ad44'])
h = trazos(h, 420, mata((104, 112, 40, 150)), 1)
h = trazos(h, 240, mata((206, 200, 96, 150)), 2)
guarda(trazos(h, 190, hoja([(203, 112, 44, 255), (222, 158, 58, 255), (168, 74, 42, 255)], 0, 0), 4), 'otono')


# Nieve: casi lisa, con ondas de viento y algún brillo.
def onda(d, x, y, s, e):
    l = (12 + s[0] * 26) * e
    p = [(x + t * l, y + np.sin(t * 3.1) * (2 + s[1] * 3) * e) for t in np.linspace(0, 1, 9)]
    d.line(p, fill=(176, 200, 222, 120), width=int(1.5 * e))


n = base(capas(21, 2, 5, 11), ['e3ecf4', 'e8f0f7', 'eef4fa', 'f3f8fc'], 2)
guarda(trazos(n, 80, onda, 5), 'nieve')


# Tierra: pisada, con piedrecillas y grietas.
def china(d, x, y, s, e):
    r = (1.2 + s[0] * 2.4) * e
    d.ellipse([x - r * 1.3, y - r, x + r * 1.3, y + r], fill=(112, 86, 66, 255))
    d.ellipse([x - r * 1.0, y - r * .95, x + r * 1.15, y + r * .55], fill=(188, 164, 136, 255))


def raya(d, x, y, s, e):
    l = (5 + s[0] * 12) * e
    a = s[1] * 3.1
    d.line([(x, y), (x + np.cos(a) * l, y + np.sin(a) * l * .5)], fill=(128, 92, 62, 110), width=int(1.4 * e))


t = base(capas(41, 4, 9, 22, 50), ['b2865c', 'b88c61', 'bf9467', 'c59a6d'], 4)
guarda(trazos(trazos(t, 170, raya, 6), 90, china, 7), 'tierra')


# Agua: honda, con crestas finas.
def cresta(d, x, y, s, e):
    l = (10 + s[0] * 24) * e
    p = [(x + t * l, y - np.sin(t * np.pi) * (2 + s[1] * 3) * e) for t in np.linspace(0, 1, 9)]
    d.line(p, fill=(150, 206, 214, int(60 + s[2] * 90)), width=int(1.4 * e))


a = base(capas(61, 2, 5, 12), ['286676', '2b6b7b', '2f7484', '337a8a'], 2)
guarda(trazos(a, 90, cresta, 8), 'agua')


# Hielo: claro, con grietas que se parten.
def grieta(d, x, y, s, e):
    a = s[0] * 6.3
    p = [(x, y)]
    for k in range(4):
        a += (s[(k + 1) % 6] - .5) * 1.6
        l = (6 + s[k % 6] * 12) * e
        p.append((p[-1][0] + np.cos(a) * l, p[-1][1] + np.sin(a) * l))
    d.line(p, fill=(236, 248, 252, 190), width=int(1.5 * e))
    d.line([(u + e, v + 1.2 * e) for u, v in p], fill=(112, 160, 186, 110), width=int(1.1 * e))


y = base(capas(81, 3, 6, 14), ['a8cfde', 'aed4e2', 'b6dae7', 'bee0eb'], 2)
guarda(trazos(y, 26, grieta, 9), 'hielo')


# Roca: gris malva, con vetas. Rellena las piedras.
def veta(d, x, y, s, e):
    l = (6 + s[0] * 16) * e
    a = s[1] * 6.3
    d.line([(x, y), (x + np.cos(a) * l, y + np.sin(a) * l)], fill=(74, 70, 92, 90) if s[2] < .6 else (190, 188, 204, 90), width=int(1.5 * e))


r = base(capas(101, 4, 9, 20, 60), ['6b6780', '77738c', '848098', '918ea4'], 6)
guarda(trazos(r, 150, veta, 10), 'roca')
