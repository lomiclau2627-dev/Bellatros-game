#!/usr/bin/env python3
"""Trasplante de brazos REALES de la hoja de Lomi (13/12).
No dibuja brazos: recorta los brazos (hombro → mano) de una celda original, los gira alrededor del
hombro con RotSprite (Scale2x ×3 y muestreo al centro: no inventa colores ni cambia grosor ni largo)
y los vuelve a pegar. Lo que el brazo tapaba del torso se rellena con el propio torso de esa celda
(columna de abajo). Además puede inclinar levemente el tronco (poses.inclinar).
Siempre trabaja sobre copias en memoria: heroe_poses.png no se toca."""
import numpy as np
from PIL import Image, ImageDraw

CONTORNO = np.array([0x28, 0x28, 0x2e, 255], np.uint8)


def mascara_poligono(poli, tam=72):
    m = Image.new('L', (tam, tam), 0)
    ImageDraw.Draw(m).polygon([tuple(p) for p in poli], fill=1, outline=1)
    return np.array(m, bool)


def scale2x(a):
    h, w = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode='edge')
    E = p[1:-1, 1:-1]
    B, H = p[:-2, 1:-1], p[2:, 1:-1]
    D, F = p[1:-1, :-2], p[1:-1, 2:]
    ig = lambda x, y: (x == y).all(-1)
    c = ~ig(B, H) & ~ig(D, F)
    o = np.zeros((h * 2, w * 2, a.shape[2]), a.dtype)
    o[0::2, 0::2] = np.where((c & ig(D, B))[..., None], D, E)
    o[0::2, 1::2] = np.where((c & ig(B, F))[..., None], F, E)
    o[1::2, 0::2] = np.where((c & ig(D, H))[..., None], D, E)
    o[1::2, 1::2] = np.where((c & ig(H, F))[..., None], F, E)
    return o


def rotar(capa, pivote, grados, mover=(0, 0)):
    """RotSprite: escala ×8 con Scale2x y muestrea al centro de cada píxel rotado."""
    if not grados and mover == (0, 0):
        return capa.copy()
    up = scale2x(scale2x(scale2x(capa)))
    h, w = capa.shape[:2]
    th = np.radians(grados)
    co, si = np.cos(th), np.sin(th)
    yy, xx = np.mgrid[0:h, 0:w]
    px, py = pivote
    # destino -> origen (rotación inversa); ángulo positivo = sube (sentido antihorario en pantalla)
    dx, dy = xx + 0.5 - px - mover[0], yy + 0.5 - py - mover[1]
    sx = co * dx - si * dy + px
    sy = si * dx + co * dy + py
    ux, uy = np.floor(sx * 8).astype(int), np.floor(sy * 8).astype(int)
    ok = (ux >= 0) & (uy >= 0) & (ux < w * 8) & (uy < h * 8)
    o = np.zeros_like(capa)
    o[ok] = up[uy[ok], ux[ok]]
    return o


def separar(c, poli):
    """(cuerpo sin brazos con el torso rellenado, capa de los brazos)."""
    m = mascara_poligono(poli) & (c[..., 3] > 0)
    brazos = np.zeros_like(c)
    brazos[m] = c[m]
    cuerpo = c.copy()
    cuerpo[m] = 0
    h, w = m.shape
    relleno = np.zeros((h, w), bool)
    for x in range(w):
        ys = np.where(m[:, x])[0]
        if not len(ys):
            continue
        # el torso sigue por debajo del brazo: copio la primera fila de torso que hay debajo
        abajo = next((y for y in range(ys.max() + 1, min(h, ys.max() + 5)) if cuerpo[y, x, 3] > 0 and
                      not (cuerpo[y, x] == CONTORNO).all() and cuerpo[y, x, :3].max() > 0x40), None)
        arriba = next((y for y in range(ys.min() - 1, max(-1, ys.min() - 4), -1) if cuerpo[y, x, 3] > 0), None)
        if abajo is None or arriba is None:
            continue
        for y in ys:
            cuerpo[y, x] = cuerpo[abajo, x]
            relleno[y, x] = True
    # contorno donde el relleno toca el vacío
    a = cuerpo[..., 3] > 0
    vac = np.pad(~a, 1, constant_values=True)
    borde = relleno & (vac[:-2, 1:-1] | vac[2:, 1:-1] | vac[1:-1, :-2] | vac[1:-1, 2:])
    cuerpo[borde] = CONTORNO
    return cuerpo, brazos


def componer(cuerpo, brazos):
    o = cuerpo.copy()
    m = brazos[..., 3] > 0
    o[m] = brazos[m]
    return o


def pose(c, poli, pivote, grados=0, mover=(0, 0), inclinar=0):
    """Celda nueva: brazos reales girados `grados` alrededor del hombro y tronco inclinado."""
    import poses as P
    cuerpo, brazos = separar(c, poli)
    brazos = rotar(brazos, pivote, grados, mover)
    out = componer(cuerpo, brazos)
    if inclinar:
        arriba = int(np.where((out[..., 3] > 0).any(1))[0].min())
        out = P.inclinar(out, inclinar, desde=min(28, arriba))
    return out


def cintura(c, desde=44, hasta=58):
    """Fila más estrecha del cuerpo entre el pecho y la cadera, y su centro."""
    a = c[..., 3] > 0
    mejor = None
    for y in range(desde, hasta):
        xs = np.where(a[y])[0]
        if len(xs) and (mejor is None or xs.max() - xs.min() < mejor[1]):
            mejor = (y, xs.max() - xs.min(), (xs.min() + xs.max()) / 2)
    return mejor[0], mejor[2]


def desfase(arriba, abajo, cint_arriba=None, cint_abajo=None, ajuste=(0, 0)):
    ya, xa = cint_arriba or cintura(arriba)
    yb, xb = cint_abajo or cintura(abajo)
    return (int(round(xb - xa)) + ajuste[0], yb - ya + ajuste[1]), ya, yb


def empalmar(arriba, abajo, cint_arriba=None, cint_abajo=None, ajuste=(0, 0)):
    """Pose nueva con dos celdas de Lomi: de la cintura para arriba una, de la cintura para abajo otra
    (como en el ejemplo de Lomi del 13/12). Se alinean por la cintura; no se dibuja nada."""
    (dx, dy), ya, yb = desfase(arriba, abajo, cint_arriba, cint_abajo, ajuste)
    out = np.zeros_like(abajo)
    out[yb + 1:] = abajo[yb + 1:]
    sup = np.zeros_like(arriba)
    h, w = arriba.shape[:2]
    for y in range(0, ya + 1):
        ty = y + dy
        if 0 <= ty < h:
            fila = np.zeros_like(arriba[y])
            if dx >= 0:
                fila[dx:] = arriba[y, :w - dx]
            else:
                fila[:dx] = arriba[y, -dx:]
            sup[ty] = fila
    m = sup[..., 3] > 0
    out[m] = sup[m]
    return out
