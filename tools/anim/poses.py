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
    # guardia de combate (la de los combos). Brazo trasero: el hombro real queda tapado por el torso; se usa
    # uno algo más adelantado para que el brazo alcance la empuñadura por detrás del cuerpo.
    98: {'hombro': (43, 43), 'borrar': [45, 36, 27, 14],
         'hombro_tras': (29, 46), 'borrar_tras': [14, 43, 12, 9]},
}
LARGO_BRAZO = (7.0, 7.0)  # hombro-codo y codo-puño, medidos en los brazos extendidos de la hoja


def cajas_borrar(base, dos_manos=False):
    d = BASES[base]
    return [d['borrar']] + ([d['borrar_tras']] if dos_manos else [])


def base_sin_brazo(hoja, base=98, dos_manos=False):
    """Celda base sin el brazo delantero (y sin el trasero si es a dos manos); los cortes se cierran con
    contorno de 1 px."""
    if base < PRIMERA_CELDA or base not in BASES:
        raise ValueError(f'base {base} no permitida (bases: {sorted(BASES)})')
    b = celda(hoja, base).copy()
    cajas = cajas_borrar(base, dos_manos)
    for x, y, w, h in cajas:
        b[y:y + h, x:x + w] = 0
    op = b[..., 3] > 0
    borde = np.zeros_like(op)
    borde[:, 1:] |= op[:, :-1]
    borde[:, :-1] |= op[:, 1:]
    borde[1:] |= op[:-1]
    borde[:-1] |= op[1:]
    borde &= ~op
    zona = np.zeros_like(op)
    for x, y, w, h in cajas:
        zona[max(0, y - 1):y + h + 1, max(0, x - 1):x + w + 1] = True
    nuevo = borde & zona
    b[nuevo, :3] = CONTORNO
    b[nuevo, 3] = 255
    return b


def codo_ik(hombro, mano, abajo=True, largos=LARGO_BRAZO):
    """Codo por cinemática inversa de dos segmentos. Si la mano no llega, el brazo se estira hacia ella
    y se devuelve la mano alcanzada (el validador lo detecta)."""
    (sx, sy), (hx, hy) = hombro, mano
    l1, l2 = largos
    dx, dy = hx - sx, hy - sy
    d = math.hypot(dx, dy) or 1e-6
    if d >= l1 + l2 - 0.3:
        f = (l1 + l2 - 0.3) / d
        hx, hy = sx + dx * f, sy + dy * f
        d = l1 + l2 - 0.3
    a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    h = math.sqrt(max(l1 * l1 - a * a, 0.0))
    mx, my = sx + dx * a / d, sy + dy * a / d
    # dos soluciones; «abajo» = el codo queda por debajo de la línea hombro-mano
    ox, oy = -dy / d * h, dx / d * h
    c1, c2 = (mx + ox, my + oy), (mx - ox, my - oy)
    codo = max((c1, c2), key=lambda c: c[1]) if abajo else min((c1, c2), key=lambda c: c[1])
    return (int(round(codo[0])), int(round(codo[1]))), (int(round(hx)), int(round(hy)))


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


def dibujar_brazo(base, codo, puno, hombro=BASES[98]['hombro'], r_brazo=1.55, r_antebrazo=1.25, r_puno=1.6, detras=False, oscuro=None):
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
    if oscuro is None:
        oscuro = detras
    if detras:
        # brazo lejano: queda detrás del cuerpo (solo se pinta donde no hay cuerpo)
        libre = base[..., 3] == 0
        borde &= libre
        relleno &= libre
    if oscuro:  # el brazo lejano va un tono más oscuro, como el brazo trasero de la hoja
        osc = {L: M, M: S, S: H}
        for y, x in zip(*np.nonzero(relleno)):
            t = tuple(int(v) for v in tonos[y, x])
            tonos[y, x] = osc.get(t, t)
    c[borde, :3] = CONTORNO
    c[borde, 3] = 255
    c[relleno, :3] = tonos[relleno]
    c[relleno, 3] = 255
    # dedos: una línea interior en el puño, como los puños de la hoja
    kx, ky = puno
    for dy in (0, 1):
        if 0 <= ky + dy < CELDA and 0 <= kx < CELDA and relleno[ky + dy, kx]:
            c[ky + dy, kx, :3] = LN
    return c, (int(puno[0]), int(puno[1]))


def inclinar(c, dx, desde=28, hasta=50):
    return inclinar_f(c, dx, desde, hasta)


def inclinar_f(c, dx, desde=28, hasta=50):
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


def pose_dos_manos(hoja, base, agarre, eje, sep=4.5, inclinar=0, codo_delante_abajo=True, codo_tras_abajo=True, hombro_tras=None):
    """Pose a dos manos: las dos manos en el mango, a sep px una de otra a lo largo del eje del arma y
    centradas en «agarre». Cada brazo coge la mano que le queda más cerca (si la hoja apunta atrás, el brazo
    lejano coge junto a la guarda). Brazo lejano: sale de detrás del torso, antebrazo y mano por delante y un
    tono más oscuro; brazo cercano por encima de todo. Devuelve (celda, agarre, info)."""
    d = BASES[base]
    b = base_sin_brazo(hoja, base, dos_manos=True)
    gx, gy = agarre
    m1 = (gx + eje[0] * sep / 2, gy + eje[1] * sep / 2)
    m2 = (gx - eje[0] * sep / 2, gy - eje[1] * sep / 2)
    st = tuple(hombro_tras) if hombro_tras else d['hombro_tras']
    lejos_t = lambda m: math.hypot(m[0] - st[0], m[1] - st[1])
    tras, dela = (m1, m2) if lejos_t(m1) < lejos_t(m2) else (m2, m1)
    tras = (int(round(tras[0])), int(round(tras[1])))
    dela = (int(round(dela[0])), int(round(dela[1])))
    codo_t, tras_ok = codo_ik(st, tras, codo_tras_abajo)
    # brazos estirados: el tronco gira y el hombro lejano se adelanta (como mucho 5 px, siempre bajo la barbilla)
    for adelanta in range(1, 6):
        if tras_ok == tras:
            break
        st = (st[0] + 1, st[1])
        codo_t, tras_ok = codo_ik(st, tras, codo_tras_abajo)
    # brazo lejano: nace del hombro de atrás (borde del torso, bajo la barbilla) y cruza el pecho hasta el mango,
    # con el mismo grosor que el brazo del personaje y un tono más oscuro (correcciones de Lomi, 13/12)
    c = dibujar_brazo(b, codo_t, tras_ok, hombro=st, oscuro=False, r_brazo=1.55, r_antebrazo=1.3)[0]
    codo_d, dela_ok = codo_ik(d['hombro'], dela, codo_delante_abajo)
    c, _ = dibujar_brazo(c, codo_d, dela_ok, hombro=d['hombro'])
    info = {'hombro_tras': list(st), 'codo': list(codo_d), 'mano': list(dela_ok), 'codo_tras': list(codo_t), 'mano_tras': list(tras_ok),
            'alcanza': dela_ok == dela and tras_ok == tras}
    ag = (gx, gy)
    if inclinar:
        c = inclinar_f(c, inclinar)
        if gy <= 52:
            ag = (gx + inclinar, gy)
            info['mano'][0] += inclinar
            info['mano_tras'][0] += inclinar
    return c, (int(round(ag[0])), int(round(ag[1]))), info


def pose_brazos(hoja, base, delante, detras, inclinar=0):
    """Pose con los dos brazos libres (dagas, escudo, magia...): cada brazo con su codo y su puño.
    delante/detras = {'puno': (x, y), 'codo': (x, y)} o {'puno': (x, y), 'codo_abajo': bool} (codo por IK).
    El brazo de atrás nace del hombro de atrás: si va hacia delante cruza el pecho (como en la celda 116 de
    Lomi); si va hacia atrás sale por la espalda. Mismo grosor y tonos que los brazos de la hoja.
    Devuelve (celda, puño delantero, info)."""
    d = BASES[base]
    b = base_sin_brazo(hoja, base, dos_manos=True)
    st = d['hombro_tras']

    def brazo(c, hombro, sp, **kw):
        puno = tuple(sp['puno'])
        if 'codo' in sp:
            codo, mano = tuple(sp['codo']), puno
        else:
            codo, mano = codo_ik(hombro, puno, sp.get('codo_abajo', True))
        c, _ = dibujar_brazo(c, codo, mano, hombro=hombro, **kw)
        return c, list(codo), list(mano)

    c, codo_t, mano_t = brazo(b, st, detras, r_brazo=1.55, r_antebrazo=1.3)
    c, codo_d, mano_d = brazo(c, d['hombro'], delante)
    info = {'hombro_tras': list(st), 'codo': codo_d, 'mano': mano_d, 'codo_tras': codo_t, 'mano_tras': mano_t}
    if inclinar:
        c = inclinar_f(c, inclinar)
        for k in ('mano', 'mano_tras'):
            if info[k][1] <= 52:
                info[k] = [info[k][0] + inclinar, info[k][1]]
    return c, tuple(info['mano']), info
