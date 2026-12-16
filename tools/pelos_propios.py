"""Peinados propios (dibujados por código) para el héroe: una hoja de capa por peinado, alineada con
assets/sprites/heroe_poses.png (celdas de 72x72, 12x12). En cada celda se busca la cabeza (la parte más
gruesa del cuerpo en la mitad de arriba) y se pinta el pelo encima, mirando a la derecha como las poses.
El pelo va en 4 grises (luz, medio, sombra y contorno) para que el juego lo tiña con el color elegido.

Uso: python3 tools/pelos_propios.py  ->  assets/sprites/pelos/<peinado>.png
"""
import os, math
import numpy as np
from PIL import Image

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
C = 72
LUZ, MEDIO, SOMBRA, LINEA = (236, 236, 236, 255), (176, 176, 176, 255), (116, 116, 116, 255), (28, 26, 34, 255)
PEINADOS = ['corto', 'largo', 'coleta', 'punta', 'mono']


def distancia(m):
    """Distancia de cada píxel opaco al borde (en píxeles, aproximada con erosiones)."""
    d = np.zeros(m.shape, int)
    cur = m.copy()
    k = 0
    while cur.any() and k < 20:
        k += 1
        d[cur] = k
        n = cur.copy()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n &= np.roll(np.roll(cur, dy, 0), dx, 1)
        cur = n
    return d


def cabeza(celda):
    """Centro y radio de la cabeza. Se busca un círculo lleno con aire por encima y a los lados
    (la cabeza redonda del chibi) en la parte de arriba de la figura; así no la confunde con el pecho
    ni con un brazo levantado."""
    m = celda[..., 3] > 0
    if m.sum() < 60:
        return None
    ys, xs = np.nonzero(m)
    top = ys.min()
    yy, xx = np.mgrid[0:C, 0:C]
    mejor = None
    for r in (7.0, 8.0, 9.0):
        for cy in range(top + 4, min(top + 22, C - 4)):
            for cx in range(xs.min(), xs.max() + 1):
                d = np.hypot(xx - cx, yy - cy)
                dentro = d <= r
                anillo = (d > r + 1.5) & (d <= r + 3.5) & (yy < cy - r * 0.3)
                if anillo.sum() == 0:
                    continue
                lleno = m[dentro].mean()
                aire = 1.0 - m[anillo].mean()
                p = lleno * 1.0 + aire * 0.9 + r * 0.02
                if mejor is None or p > mejor[0]:
                    mejor = (p, cx, cy, r)
    if mejor is None or mejor[0] < 1.2:
        return None
    return float(mejor[1]), float(mejor[2]), mejor[3]


def forma(peinado, x, y, r):
    """True si el píxel (x, y), relativo al centro de la cabeza, es pelo. La cara mira a +x."""
    dist = math.hypot(x, y * 1.05)
    casco = dist <= r + 1.2 and (y < -r * 0.15 - 0.2 * x or (x < -r * 0.35 and y < r * 0.45))
    if peinado == 'corto':
        flequillo = dist <= r + 1.2 and y < -r * 0.05 and x > r * 0.2 and (int(x) % 3 != 0)
        return casco or flequillo
    if peinado == 'largo':
        # melena por detrás que cae hasta los hombros, más estrecha abajo y acabada en mechones
        ancho = r + 1.8 - max(0.0, y - r * 0.4) * 0.25
        puntas = r + 6 + (2 if int(x) % 3 == 0 else 0)
        melena = x < -r * 0.25 and x > -ancho and -r < y < puntas
        return casco or melena
    if peinado == 'coleta':
        # coleta que sale de detrás de la cabeza y cae hacia atrás
        cola = math.hypot(x + r + 2.5, (y + r * 0.3) * 0.8) < 3.2 or math.hypot(x + r + 4, (y - 2) * 0.7) < 2.6 or math.hypot(x + r + 4.5, y - 7) < 2
        return casco or cola
    if peinado == 'punta':
        pinchos = False
        for px, alto in ((-6, 6), (-2, 8), (2, 7), (5, 5), (-9, 4)):
            if y < -r + 2 and y > -r - alto and abs(x - px) < (y + r + alto) * 0.4:
                pinchos = True
        return casco or pinchos
    if peinado == 'mono':
        mono = math.hypot(x + r * 0.55, y + r + 1.5) < 3.6
        return casco or mono
    return False


def pintar(peinado, celda):
    out = np.zeros_like(celda)
    c = cabeza(celda)
    if c is None:
        return out
    cx, cy, r = c
    m = np.zeros((C, C), bool)
    for py in range(C):
        for px in range(C):
            if forma(peinado, px + 0.5 - cx, py + 0.5 - cy, r):
                m[py, px] = True
    if not m.any():
        return out
    ys, xs = np.nonzero(m)
    for py, px in zip(ys, xs):
        x, y = px + 0.5 - cx, py + 0.5 - cy
        # luz arriba-delante, sombra abajo-detrás
        t = (y / (r + 6)) - 0.35 * (x / (r + 4))
        out[py, px] = LUZ if t < -0.55 else (MEDIO if t < 0.1 else SOMBRA)
    borde = np.zeros_like(m)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        borde |= np.roll(np.roll(m, dy, 0), dx, 1)
    borde &= ~m
    out[borde] = LINEA
    return out


def main():
    hoja = np.array(Image.open(os.path.join(R, 'assets/sprites/heroe_poses.png')).convert('RGBA'))
    filas, cols = hoja.shape[0] // C, hoja.shape[1] // C
    os.makedirs(os.path.join(R, 'assets/sprites/pelos'), exist_ok=True)
    for p in PEINADOS:
        capa = np.zeros_like(hoja)
        for i in range(filas * cols):
            fy, fx = divmod(i, cols)
            capa[fy * C:(fy + 1) * C, fx * C:(fx + 1) * C] = pintar(p, hoja[fy * C:(fy + 1) * C, fx * C:(fx + 1) * C])
        Image.fromarray(capa).save(os.path.join(R, 'assets/sprites/pelos/%s.png' % p), optimize=True)
        print(p)


if __name__ == '__main__':
    main()
