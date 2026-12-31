"""El logo de Pólvora: un caballo de una pieza. Lo dibuja y lo pone en la app, en el arranque y en el menú, en Android, iPhone y web.

python3 herramientas/icono.py   (necesita Pillow)

Para cambiarlo se toca solo CABALLO o los colores, y se vuelve a ejecutar.
"""
import glob
import os
from math import cos, pi, sin

from PIL import Image, ImageDraw

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
HUESO, NOCHE = '#FFEBCF', '#10172E'  # NOCHE es también el color `noche` de colors.xml
# Mide 600 × 720. Todo son rectas menos el lomo, un cuarto de círculo.
CABALLO = 'M100 720V560L300 360H0V220L220 0V80H340A260 260 0 0 1 600 340V720Z'
PUNTOS = [(100, 720), (100, 560), (300, 360), (0, 360), (0, 220), (220, 0), (220, 80), (340, 80)] + [
    (340 + 260 * sin(k * pi / 180), 340 - 260 * cos(k * pi / 180)) for k in range(91)] + [(600, 720)]


def caballo(n, alto=.64, color=HUESO, fondo=None):
    """Un cuadrado de n píxeles con el caballo en medio. Sin fondo, es transparente."""
    g = 4 * n
    k, m = g * alto / 720, Image.new('L', (g, g))
    ImageDraw.Draw(m).polygon([(g / 2 + (x - 300) * k, g / 2 + (y - 360) * k) for x, y in PUNTOS], fill=255)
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
    r = caballo(n, fondo=NOCHE).convert('RGBA')
    r.putalpha(m.resize((n, n), Image.LANCZOS))
    return r


def escribe(f, t):
    with open(f, 'w') as s:
        s.write(t)


caballo(1024, fondo=NOCHE).save('docs/logo.png', optimize=True)
caballo(1024, .9).save('docs/logo/claro.png', optimize=True)
caballo(1024, .9, NOCHE).save('docs/logo/oscuro.png', optimize=True)
escribe('docs/logo/polvora.svg', f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 720"><path fill="{HUESO}" d="{CABALLO}"/></svg>\n')
caballo(288, 1).crop((24, 0, 264, 288)).save('assets/logo/logo.webp', lossless=True)

res = 'android/app/src/main/res'
# Android recorta los bordes con la forma de cada móvil: de 108, solo se ven seguro los 66 del centro.
escribe(f'{res}/drawable/caballo.xml', f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Lo hace herramientas/icono.py. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="1728" android:viewportHeight="1728">
    <group android:translateX="564" android:translateY="504">
        <path android:fillColor="{HUESO}" android:pathData="{CABALLO}" />
    </group>
</vector>
''')
for nombre, k in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
    redondo(round(48 * k)).save(f'{res}/mipmap-{nombre}/ic_launcher.png', optimize=True)
    caballo(round(192 * k), .6).save(f'{res}/mipmap-{nombre}/arranque.png', optimize=True)
for nombre, k in {'': 1, '@2x': 2, '@3x': 3}.items():
    caballo(192 * k, .6).save(f'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{nombre}.png', optimize=True)
for f in glob.glob('ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png') + glob.glob('web/icons/*.png') + ['web/favicon.png']:
    with Image.open(f) as i:
        n = i.width
    caballo(n, .54 if 'maskable' in f else .64, fondo=NOCHE).save(f, optimize=True)
