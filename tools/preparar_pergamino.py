"""Prepara el pergamino del menú (UI-MENU-PERGAMINO) a partir del PNG original de Lomi.
Solo quita el fondo negro opaco (relleno desde los bordes, sin tocar el dibujo) y recorta al pergamino.
Uso: python3 tools/preparar_pergamino.py  ->  assets/ui/menu/pergamino.png
Original: referencias/menu/pergamino_lomi.png (no se edita).
"""
import os
from collections import deque
import numpy as np
from PIL import Image

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UMBRAL = 24  # canal máximo por debajo del cual un píxel unido al borde es fondo


def main():
    im = np.array(Image.open(os.path.join(R, 'referencias/menu/pergamino_lomi.png')).convert('RGBA'))
    h, w = im.shape[:2]
    oscuro = im[..., :3].max(axis=2) < UMBRAL
    fondo = np.zeros((h, w), bool)
    cola = deque()
    for x in range(w):
        cola.extend([(0, x), (h - 1, x)])
    for y in range(h):
        cola.extend([(y, 0), (y, w - 1)])
    while cola:
        y, x = cola.popleft()
        if 0 <= y < h and 0 <= x < w and oscuro[y, x] and not fondo[y, x]:
            fondo[y, x] = True
            cola.extend([(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)])
    im[fondo, 3] = 0
    ys, xs = np.nonzero(~fondo)
    im = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    Image.fromarray(im).save(os.path.join(R, 'assets/ui/menu/pergamino.png'), optimize=True)
    print('pergamino', im.shape[1], 'x', im.shape[0])


if __name__ == '__main__':
    main()
