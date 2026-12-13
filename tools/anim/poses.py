"""Poses de cuerpo nuevas editando píxeles por partes sobre copias de las poses de Lomi.

Se parte de una pose de combate de la hoja (desde la fila 5) sin su brazo delantero, y el brazo se redibuja
en la posición que pide el movimiento: hombro → codo → puño, con el grosor (3 px de relleno + contorno de
1 px), el sombreado (luz arriba, medio, sombra abajo) y el puño de la hoja. Se puede inclinar el tronco
1-2 px desplazando filas enteras (sin re-muestrear: los píxeles no cambian de tamaño).
Todo con la paleta de 6 tonos del personaje.
"""
import math
import numpy as np
from comun import PALETA_PJ, CONTORNO, celda, CELDA

L, M, S, H, LN = (PALETA_PJ[k] for k in ('luz', 'medio', 'sombra', 'sombra_honda', 'linea'))
# Solo poses desde la fila 5 de la hoja (celda 48 en adelante): las 4 primeras filas no se usan (Lomi, 13/12).
PRIMERA_CELDA = 48
# Cuerpos base: hombro delantero y caja (x, y, ancho, alto) donde todo es brazo delantero y se borra.
BASES = {
    98: {'hombro': (43, 43), 'borrar': [45, 36, 27, 14]},   # guardia de combate (la de los combos)
}


def base_sin_brazo(hoja, base=98):
    """Celda base sin el brazo delantero; el corte del hombro se cierra con contorno de 1 px."""
    if base < PRIMERA_CELDA or base not in BASES:
        raise ValueError(f'base {base} no permitida (bases: {sorted(BASES)})')
    c = celda(hoja, base)
    x, y, w, h = BASES[base]['borrar']
    b = c.copy()
    b[y:y + h, x:x + w] = 0
    op = b[..., 3] > 0
    borde = np.zeros_like(op)
    borde[:, 1:] |= op[:, :-1]
    borde[1:] |= op[:-1]
    borde[:-1] |= op[1:]
    borde &= ~op
    zona = np.zeros_like(op)
    zona[y:y + h, x:x + 2] = True
    nuevo = borde & zona
    b[nuevo, :3] = CONTORNO
    b[nuevo, 3] = 255
    return b


def _seg_dist(px, py, a, b):
    ax, ay = a
    bx, by = b
    vx, vy = bx - ax, by - ay
    l2 = vx * vx + vy * vy or 1e-9
    t = max(0.0, min(1.0, ((px - ax) * vx + (py - ay) * vy) / l2))
    qx, qy = ax + t * vx, ay + t * vy
    return math.hypot(px - qx, py - qy), (px - qx, py - qy)


def _tono(off_y, r):
    """Tono según la posición vertical dentro del miembro (luz desde arriba)."""
    f = off_y / max(r, 1e-6)
    if f < -0.25:
        return L
    if f < 0.45:
        return M if f > 0.1 else L
    return S


def dibujar_brazo(base, codo, puno, hombro=BASES[98]['hombro'], r_brazo=1.55, r_antebrazo=1.25, r_puno=1.6):
    """Pinta el brazo delantero encima de la base. Devuelve (celda, punto del puño)."""
    c = base.copy()
    relleno = np.zeros((CELDA, CELDA), bool)
    tonos = np.zeros((CELDA, CELDA, 3), np.uint8)
    segs = [(hombro, codo, r_brazo), (codo, puno, r_antebrazo)]
    for y in range(CELDA):
        for x in range(CELDA):
            px, py = x + 0.5, y + 0.5
            mejor = None
            for a, b, r in segs:
                d, (ox, oy) = _seg_dist(px, py, (a[0] + 0.5, a[1] + 0.5), (b[0] + 0.5, b[1] + 0.5))
                if d <= r and (mejor is None or d < mejor[0]):
                    mejor = (d, oy, r)
            # puño cuadrado de 4x4 con las esquinas recortadas, como los de la hoja
            ddx, ddy = abs(px - puno[0] - 0.5), abs(py - puno[1] - 0.5)
            dp = max(ddx, ddy)
            if dp <= r_puno + 0.4 and ddx + ddy <= 2 * r_puno + 0.2:
                mejor = (dp, py - puno[1] - 0.5, r_puno)
            if mejor:
                relleno[y, x] = True
                tonos[y, x] = _tono(mejor[1], mejor[2])
    # contorno exterior de 1 px (también sobre el cuerpo: separa el brazo del torso, como en la hoja)
    borde = np.zeros_like(relleno)
    borde[1:] |= relleno[:-1]; borde[:-1] |= relleno[1:]; borde[:, 1:] |= relleno[:, :-1]; borde[:, :-1] |= relleno[:, 1:]
    borde &= ~relleno
    # el contorno no se pinta entre el hombro y el torso (el brazo sale del cuerpo)
    hx, hy = hombro
    for y in range(CELDA):
        for x in range(CELDA):
            if borde[y, x] and math.hypot(x - hx, y - hy) < 1.6 and base[y, x, 3]:
                borde[y, x] = False
    c[borde, :3] = CONTORNO
    c[borde, 3] = 255
    c[relleno, :3] = tonos[relleno]
    c[relleno, 3] = 255
    # dedos: una línea interior en el puño, como los puños de la hoja
    kx, ky = puno
    for dy in (0, 1):
        if 0 <= ky + dy < CELDA and relleno[ky + dy, kx]:
            c[ky + dy, kx, :3] = LN
    return c, (int(puno[0]), int(puno[1]))


def inclinar(c, dx, desde=28, hasta=50):
    """Inclina el tronco: desplaza filas enteras (cabeza y torso) dx px; la transición a la cadera es gradual."""
    if dx == 0:
        return c
    out = c.copy()
    for y in range(desde, hasta + 3):
        d = dx if y <= hasta else int(round(dx * (hasta + 3 - y) / 3.0))
        if d == 0:
            continue
        fila = c[y].copy()
        out[y] = 0
        if d > 0:
            out[y, d:] = fila[:-d]
        else:
            out[y, :d] = fila[-d:]
    return out
