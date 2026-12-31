"""El logo de Pólvora: triángulo, círculo, equis y cuadrado, en columna. Lo dibuja y lo pone en la app, en el arranque y en el menú, en Android, iPhone y web.

python3 herramientas/icono.py   (necesita Pillow)

Para cambiarlo se tocan solo SIGNOS, los tamaños o los colores, y se vuelve a ejecutar.
"""
import glob
import os
from math import cos, hypot, pi, sin

from PIL import Image, ImageDraw

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
BLANCO, NEGRO, HUESO = '#FFFFFF', '#000000', '#FFEBCF'  # El icono, y el logo sobre el fondo oscuro del juego


def figura(lados, radio, y=50, gira=0):
    """Un polígono regular cerrado: con muchos lados es un círculo."""
    return [(round(50 + radio * sin(2 * pi * (n + gira) / lados), 2), round(y - radio * cos(2 * pi * (n + gira) / lados), 2)) for n in range(lados)]


# Cada signo cabe en 100 × 100. Una lista de dos puntos es un trazo; de más, una figura cerrada.
SIGNOS = [
    [figura(3, 45.7, 64.4)],
    [figura(60, 39)],
    [[(10.7, 10.7), (89.3, 89.3)], [(89.3, 10.7), (10.7, 89.3)]],
    [figura(4, 50.2, gira=.5)],
]
GROSOR, PASO = 12, 124
ALTO = PASO * (len(SIGNOS) - 1) + 100
TRAZOS = [[(x, round(y + n * PASO, 2)) for x, y in t] for n, s in enumerate(SIGNOS) for t in s]
CAMINO = ''.join('M' + 'L'.join(f'{x:g} {y:g}' for x, y in t) + 'Z' * (len(t) > 2) for t in TRAZOS)


def logo(n, alto=.74, color=NEGRO, fondo=None):
    """Un cuadrado de n píxeles con los signos en medio. Sin fondo, es transparente."""
    g = 4 * n
    k, m = g * alto / ALTO, Image.new('L', (g, g))
    d, w = ImageDraw.Draw(m), GROSOR * k / 2
    for t in TRAZOS:
        t = [(g / 2 + (x - 50) * k, g / 2 + (y - ALTO / 2) * k) for x, y in t]
        if len(t) == 2:
            (x, y), (u, v) = t
            l = hypot(u - x, v - y)
            p, q = (u - x) / l * w, (v - y) / l * w
            d.polygon([(x - q, y + p), (u - q, v + p), (u + q, v - p), (x + q, y - p)], fill=255)
            continue
        # De una figura se pinta el borde de fuera y se vacía el de dentro: así las esquinas salen en punta.
        x, y = (sum(c) / len(t) for c in zip(*t))
        lado = w / (hypot(t[0][0] - x, t[0][1] - y) * cos(pi / len(t)))
        for e, tinta in (1 + lado, 255), (1 - lado, 0):
            d.polygon([(x + (u - x) * e, y + (v - y) * e) for u, v in t], fill=tinta)
    m = m.resize((n, n), Image.LANCZOS)
    if fondo:
        r = Image.new('RGB', (n, n), fondo)
        r.paste(color, (0, 0, n, n), m)
    else:
        r = Image.new('RGBA', (n, n), color)
        r.putalpha(m)
    return r


def redondo(n):
    """Con las esquinas redondeadas, para los Android que no las recortan ellos."""
    m = Image.new('L', (n * 4, n * 4))
    ImageDraw.Draw(m).rounded_rectangle((0, 0, n * 4 - 1, n * 4 - 1), n * 4 * .2, fill=255)
    r = logo(n, fondo=BLANCO).convert('RGBA')
    r.putalpha(m.resize((n, n), Image.LANCZOS))
    return r


def escribe(f, t):
    with open(f, 'w') as s:
        s.write(t)


logo(1024, fondo=BLANCO).save('docs/logo.png', optimize=True)
logo(1024, .9, HUESO).save('docs/logo/claro.png', optimize=True)
logo(1024, .9).save('docs/logo/oscuro.png', optimize=True)
escribe('docs/logo/polvora.svg', f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 {ALTO}"><path fill="none" stroke="{NEGRO}" stroke-width="{GROSOR}" d="{CAMINO}"/></svg>\n')
logo(288, 1, HUESO).crop((112, 0, 176, 288)).save('assets/logo/logo.webp', lossless=True)

res = 'android/app/src/main/res'
# Android recorta los bordes con la forma de cada móvil: de 108, solo se ven seguro los 66 del centro. Aquí el logo mide 54.
for nombre, color in {'signos': NEGRO, 'signos_claros': HUESO}.items():
    escribe(f'{res}/drawable/{nombre}.xml', f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Lo hace herramientas/icono.py. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="{ALTO * 2}" android:viewportHeight="{ALTO * 2}">
    <group android:translateX="{ALTO - 50}" android:translateY="{ALTO // 2}">
        <path android:strokeColor="{color}" android:strokeWidth="{GROSOR}" android:pathData="{CAMINO}" />
    </group>
</vector>
''')
for nombre, k in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
    redondo(round(48 * k)).save(f'{res}/mipmap-{nombre}/ic_launcher.png', optimize=True)
    logo(round(192 * k), .7, HUESO).save(f'{res}/mipmap-{nombre}/arranque.png', optimize=True)
for nombre, k in {'': 1, '@2x': 2, '@3x': 3}.items():
    logo(192 * k, .7, HUESO).save(f'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{nombre}.png', optimize=True)
for f in glob.glob('ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png') + glob.glob('web/icons/*.png') + ['web/favicon.png']:
    with Image.open(f) as i:
        n = i.width
    logo(n, .62 if 'maskable' in f else .74, fondo=BLANCO).save(f, optimize=True)
