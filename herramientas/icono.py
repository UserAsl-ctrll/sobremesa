"""Pone docs/logo.png como icono de la app y docs/logo/arranque.png en la pantalla de arranque, en Android, iPhone y web.

python3 herramientas/icono.py   (necesita Pillow y numpy)
"""
import glob
import os

import numpy as np
from PIL import Image, ImageDraw

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
logo = Image.open('docs/logo.png').convert('RGB')
busto = Image.open('docs/logo/arranque.png').convert('RGB')
en = lambda n, de=logo: de.resize((n, n), Image.LANCZOS)


def redondo(n):
    """Con las esquinas redondeadas, para los Android que no las recortan ellos."""
    m = Image.new('L', (n * 4, n * 4))
    ImageDraw.Draw(m).rounded_rectangle((0, 0, n * 4 - 1, n * 4 - 1), n * 4 * .2, fill=255)
    r = en(n).convert('RGBA')
    r.putalpha(m.resize((n, n), Image.LANCZOS))
    return r


def holgado(n):
    """Android recorta un tercio con la forma de cada móvil: el dibujo va más pequeño y el borde se alarga."""
    d = round(n * 82 / 108)
    a = (n - d) // 2
    return Image.fromarray(np.pad(np.asarray(en(d)), ((a, n - d - a), (a, n - d - a), (0, 0)), 'edge'))


res = 'android/app/src/main/res'
for nombre, k in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
    redondo(round(48 * k)).save(f'{res}/mipmap-{nombre}/ic_launcher.png', optimize=True)
    holgado(round(108 * k)).save(f'{res}/mipmap-{nombre}/ic_launcher_fondo.png', optimize=True)
    en(round(192 * k), busto).save(f'{res}/mipmap-{nombre}/arranque.png', optimize=True)
for nombre, k in {'': 1, '@2x': 2, '@3x': 3}.items():
    en(192 * k, busto).save(f'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{nombre}.png', optimize=True)
for f in glob.glob('ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png') + glob.glob('web/icons/*.png') + ['web/favicon.png']:
    en(Image.open(f).width).save(f, optimize=True)
