"""Ropa y armadura propias (dibujadas por código) para el equipo del RPG: una hoja de capa por pieza,
alineada con assets/sprites/heroe_poses.png como los peinados. En gris (luz, medio, sombra, contorno)
para que el juego la tiña con el color de cada objeto.
- capucha y yelmo: se colocan sobre la cabeza que encuentra tools/pelos_propios.py.
- torso, piernas y pies: toman el propio cuerpo por bandas (del cuello a la cadera, de la cadera a los
  tobillos y los pies), así siguen cada pose con su sombreado.
Uso: python3 tools/equipo_propio.py  ->  assets/sprites/equipo/<pieza>.png"""
import os, sys, math
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pelos_propios import cabeza, C, LUZ, MEDIO, SOMBRA, LINEA

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def contorno(out, m, cuerpo):
    borde = np.zeros_like(m)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        borde |= np.roll(np.roll(m, dy, 0), dx, 1)
    borde &= ~m
    out[borde] = LINEA


def tocado(tipo, celda):
    out = np.zeros_like(celda)
    c = cabeza(celda)
    if c is None:
        return out
    cx, cy, r = c
    m = np.zeros((C, C), bool)
    for py in range(C):
        for px in range(C):
            x, y = px + 0.5 - cx, py + 0.5 - cy
            d = math.hypot(x, y * 1.05)
            if tipo == 'capucha':
                # deja ver la cara (mira a +x) y cae un poco por la nuca
                cara = x > -r * 0.35 and y > -r * 0.5
                caida = -r - 1.8 < x < -r * 0.2 and 0 < y < r + 3
                m[py, px] = (d <= r + 1.6 and not cara) or caida
            else:  # yelmo
                casco = d <= r + 1.6 and y < -r * 0.05
                nasal = r * 0.45 < x < r * 0.8 and -r * 0.1 <= y < r * 0.45
                nuca = x < -r * 0.3 and d <= r + 1.6 and y < r * 0.5
                m[py, px] = casco or nasal or nuca
    ys, xs = np.nonzero(m)
    for py, px in zip(ys, xs):
        x, y = px + 0.5 - cx, py + 0.5 - cy
        t = (y / (r + 6)) - 0.35 * (x / (r + 4))
        out[py, px] = LUZ if t < -0.5 else (MEDIO if t < 0.15 else SOMBRA)
    if tipo == 'yelmo':  # remaches y filo del casco
        fila = int(round(cy - r * 0.05))
        for px in range(C):
            if 0 <= fila < C and m[fila, px]:
                out[fila, px] = SOMBRA
    contorno(out, m, celda)
    return out


def banda(tipo, celda):
    out = np.zeros_like(celda)
    c = cabeza(celda)
    a = celda[..., 3] > 0
    if c is None or not a.any():
        return out
    cx, cy, r = c
    ys = np.nonzero(a)[0]
    fondo = ys.max()
    cuello = int(cy + r)
    cadera = cuello + 12
    tobillo = fondo - 4
    lim = {'torso': (cuello + 1, cadera), 'piernas': (cadera + 1, tobillo), 'pies': (tobillo + 1, fondo)}[tipo]
    m = np.zeros((C, C), bool)
    m[lim[0]:lim[1] + 1] = a[lim[0]:lim[1] + 1]
    gris = celda[..., :3].max(-1)
    for py, px in zip(*np.nonzero(m)):
        g = gris[py, px]
        out[py, px] = LUZ if g > 228 else (MEDIO if g > 175 else (SOMBRA if g > 90 else LINEA))
    return out


def main():
    hoja = np.array(Image.open(os.path.join(R, 'assets/sprites/heroe_poses.png')).convert('RGBA'))
    filas, cols = hoja.shape[0] // C, hoja.shape[1] // C
    os.makedirs(os.path.join(R, 'assets/sprites/equipo'), exist_ok=True)
    for pieza in sys.argv[1:] or ['capucha', 'yelmo', 'torso', 'piernas', 'pies']:
        capa = np.zeros_like(hoja)
        for i in range(filas * cols):
            fy, fx = divmod(i, cols)
            celda = hoja[fy * C:(fy + 1) * C, fx * C:(fx + 1) * C]
            capa[fy * C:(fy + 1) * C, fx * C:(fx + 1) * C] = tocado(pieza, celda) if pieza in ('capucha', 'yelmo') else banda(pieza, celda)
        Image.fromarray(capa).save(os.path.join(R, 'assets/sprites/equipo/%s.png' % pieza), optimize=True)
        print(pieza)


if __name__ == '__main__':
    main()
