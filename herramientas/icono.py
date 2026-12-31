"""El logo de Pólvora: cómo mueven la torre, el alfil, el caballo y la dama. Lo dibuja y lo pone en la app, en el arranque y en el menú, en Android, iPhone y web.

python3 herramientas/icono.py   (necesita Pillow)

Para cambiarlo se tocan solo SIGNOS, los tamaños o los colores, y se vuelve a ejecutar.
"""
import glob
import os
from math import hypot

from PIL import Image, ImageDraw

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
BLANCO, NEGRO, HUESO = '#FFFFFF', '#000000', '#FFEBCF'  # El icono, y el logo sobre el fondo oscuro del juego
# Cada signo cabe en 100 × 100 y son trazos: por dónde pasa la línea.
SIGNOS = [
    [[(50, 2), (50, 98)], [(2, 50), (98, 50)]],
    [[(12, 12), (88, 88)], [(88, 12), (12, 88)]],
    [[(23, 6), (23, 88), (84, 88)]],
    [[(50, 2), (50, 98)], [(2, 50), (98, 50)], [(16, 16), (84, 84)], [(84, 16), (16, 84)]],
]
GROSOR, PASO = 15, 124
ALTO = PASO * (len(SIGNOS) - 1) + 100
TRAZOS = [[(x, y + n * PASO) for x, y in t] for n, s in enumerate(SIGNOS) for t in s]
CAMINO = ''.join('M' + 'L'.join(f'{x} {y}' for x, y in t) for t in TRAZOS)


def logo(n, alto=.74, color=NEGRO, fondo=None):
    """Un cuadrado de n píxeles con los signos en medio. Sin fondo, es transparente."""
    g = 4 * n
    k, m = g * alto / ALTO, Image.new('L', (g, g))
    d, w = ImageDraw.Draw(m), GROSOR * k / 2
    for t in TRAZOS:
        for (x, y), (u, v) in zip(t, t[1:]):
            x, u, y, v = g / 2 + (x - 50) * k, g / 2 + (u - 50) * k, g / 2 + (y - ALTO / 2) * k, g / 2 + (v - ALTO / 2) * k
            l = hypot(u - x, v - y)
            p, q = (u - x) / l * w, (v - y) / l * w
            d.polygon([(x - q, y + p), (u - q, v + p), (u + q, v - p), (x + q, y - p)], fill=255)
        for x, y in t[1:-1]:  # Las esquinas, en ángulo recto.
            x, y = g / 2 + (x - 50) * k, g / 2 + (y - ALTO / 2) * k
            d.rectangle((x - w, y - w, x + w, y + w), fill=255)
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
