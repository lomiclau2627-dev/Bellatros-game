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


def _tramos(m):
    """Máscara -> lista de tramos [y, x0, x1] (x1 incluido), para guardarla en el catálogo y repetirla en Godot."""
    out = []
    for y in range(m.shape[0]):
        xs = np.where(m[y])[0]
        if not len(xs):
            continue
        x0 = p = int(xs[0])
        for x in xs[1:]:
            x = int(x)
            if x != p + 1:
                out.append([y, x0, p])
                x0 = x
            p = x
        out.append([y, x0, p])
    return out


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
    # solo se rellena el torso (las columnas de la cintura): fuera de él no hay cuerpo que inventar
    yc = cintura(cuerpo)[0]
    xs_t = np.where(cuerpo[yc, :, 3] > 0)[0]
    x_t0, x_t1 = (xs_t.min(), xs_t.max()) if len(xs_t) else (0, w - 1)
    for x in range(w):
        ys = np.where(m[:, x])[0]
        if not len(ys):
            continue
        if x < x_t0 or x > x_t1:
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


def mover(p, pivote, grados, desf, inclinar):
    """Dónde acaba un punto del tronco/brazos de la celda de arriba tras girar, empalmar e inclinar."""
    import math
    th = math.radians(grados)
    dx, dy = p[0] - pivote[0], p[1] - pivote[1]
    x = pivote[0] + math.cos(th) * dx + math.sin(th) * dy
    y = pivote[1] - math.sin(th) * dx + math.cos(th) * dy
    x, y = x + desf[0], y + desf[1]
    if y <= 50:
        x += inclinar
    return [int(round(x)), int(round(y))]


def dibujar_brazo(c, hombro, grados, largo, ancho=(5, 4), puno=None, base_puno=0):
    """Brazo recto nuevo (Lomi 14/12: «haz el brazo siguiendo los píxeles»): se barre el perfil de sus brazos
    (contorno, luz f5, medio c8, sombra 96, contorno) desde el hombro con el grosor de sus celdas, y al final va
    SU puño (de otra celda), girado con RotSprite. Devuelve (celda, agarre)."""
    import math
    from producir import celda as _celda
    out = c.copy()
    th = math.radians(grados)
    ux, uy = math.cos(th), -math.sin(th)
    nx, ny = -uy, ux
    tono = {k: np.array(list(bytes.fromhex(v)) + [255], np.uint8) for k, v in
            (('l', 'f5f5fb'), ('m', 'c8c8ce'), ('s', '96969c'))}
    for y in range(c.shape[0]):
        for x in range(c.shape[1]):
            px, py = x + 0.5 - hombro[0], y + 0.5 - hombro[1]
            t, d = px * ux + py * uy, px * nx + py * ny
            if t < -0.5 or t > largo + 0.5:
                continue
            w = ancho[0] + (ancho[1] - ancho[0]) * max(0.0, min(1.0, t / largo))
            half = w / 2 + 1
            if abs(d) > half:
                continue
            if abs(d) > half - 1:
                out[y, x] = CONTORNO
                continue
            k = (d + w / 2) / w
            out[y, x] = tono['l'] if k < 0.4 else (tono['m'] if k < 0.75 else tono['s'])
    ag = (int(round(hombro[0] + ux * (largo + 3))), int(round(hombro[1] + uy * (largo + 3))))
    if puno:
        hoja, n, (x0, y0, x1, y1), (fx, fy) = puno
        src = _celda(hoja, n)
        f = np.zeros_like(src)
        f[y0:y1 + 1, x0:x1 + 1] = src[y0:y1 + 1, x0:x1 + 1]
        f = rotar(f, (fx, fy), grados - base_puno)
        ys, xs = np.where(f[..., 3] > 0)
        ty, tx = ys + ag[1] - fy, xs + ag[0] - fx
        ok = (ty >= 0) & (ty < c.shape[0]) & (tx >= 0) & (tx < c.shape[1])
        out[ty[ok], tx[ok]] = f[ys[ok], xs[ok]]
    return out, ag


def dibujar_brazo_codo(c, hombro, codo, mano, ancho=(5, 4), puno=None, base_puno=0):
    """Brazo doblado (hombro -> codo -> muñeca) con el perfil de los brazos de Lomi; su puño va en la muñeca,
    girado en la dirección del antebrazo. Devuelve (celda, agarre)."""
    import math
    out = c.copy()
    tono = {k: np.array(list(bytes.fromhex(v)) + [255], np.uint8) for k, v in
            (('l', 'f5f5fb'), ('m', 'c8c8ce'), ('s', '96969c'))}
    segs = [(hombro, codo, ancho[0]), (codo, mano, ancho[1])]
    # 1) contorno de los dos tramos, 2) relleno encima (así el codo queda limpio)
    for paso in ('contorno', 'relleno'):
        for (ax, ay), (bx, by), w in segs:
            L = math.hypot(bx - ax, by - ay) or 1
            ux, uy = (bx - ax) / L, (by - ay) / L
            nx, ny = -uy, ux
            if nx + ny * 0.3 < 0:  # el lado de luz arriba
                nx, ny = -nx, -ny
            for y in range(c.shape[0]):
                for x in range(c.shape[1]):
                    px, py = x + 0.5 - ax, y + 0.5 - ay
                    t, d = px * ux + py * uy, px * nx + py * ny
                    if t < -1.2 or t > L + 1.2:
                        continue
                    half = w / 2
                    if paso == 'contorno':
                        if abs(d) <= half + 1:
                            if abs(d) > half:
                                # no dobles la línea: si justo por fuera ya hay contorno del cuerpo, este sobra
                                sg = 1 if d > 0 else -1
                                qx, qy = int(round(x + nx * sg)), int(round(y + ny * sg))
                                if (0 <= qx < c.shape[1] and 0 <= qy < c.shape[0] and c[qy, qx, 3] > 0
                                        and (c[qy, qx, :3] == CONTORNO[:3]).all()):
                                    continue
                            out[y, x] = CONTORNO
                    elif abs(d) <= half and -0.6 <= t <= L + 0.6:
                        k = (half - d) / w if True else 0
                        k = (d + half) / w
                        out[y, x] = tono['s'] if k < 0.3 else (tono['m'] if k < 0.6 else tono['l'])
    L = math.hypot(mano[0] - codo[0], mano[1] - codo[1]) or 1
    ux, uy = (mano[0] - codo[0]) / L, (mano[1] - codo[1]) / L
    ag = (int(round(mano[0] + ux * 3)), int(round(mano[1] + uy * 3)))
    if puno:
        from producir import celda as _celda
        hoja, n, (x0, y0, x1, y1), (fx, fy) = puno
        src = _celda(hoja, n)
        f = np.zeros_like(src)
        f[y0:y1 + 1, x0:x1 + 1] = src[y0:y1 + 1, x0:x1 + 1]
        f = rotar(f, (fx, fy), math.degrees(math.atan2(-uy, ux)) - base_puno)
        ys, xs = np.where(f[..., 3] > 0)
        ty, tx = ys + ag[1] - fy, xs + ag[0] - fx
        ok = (ty >= 0) & (ty < c.shape[0]) & (tx >= 0) & (tx < c.shape[1])
        out[ty[ok], tx[ok]] = f[ys[ok], xs[ok]]
    return out, ag


def pose_partes(hoja, spec):
    """Pose por partes de las celdas de Lomi (su método del 13/12).
    spec = {'partes': True, 'arriba': celda, 'piernas': celda, 'agarre': [x, y] (en la celda de arriba),
            'manos': [x0, y0, x1, y1], 'brazos': {'poli': [...], 'pivote': [x, y], 'grados': g} (opcional),
            'inclinar': n, 'ajuste': [dx, dy] (opcional)}
    Devuelve (celda, agarre, definición)."""
    import poses as P
    from producir import celda
    A, B = celda(hoja, spec['arriba']), celda(hoja, spec['piernas'])
    br = spec.get('brazos') or {'poli': [[0, 0]], 'pivote': [0, 0], 'grados': 0}
    ca, cb = cintura(A), cintura(B)
    sup = pose(A, br['poli'], br['pivote'], br['grados']) if spec.get('brazos') else A
    bn = spec.get('brazo_nuevo')
    if bn:
        sup, _ = separar(A, bn['quitar'])
    bns = spec.get('brazos_nuevos') or []
    for b in bns:
        sup, _ = separar(sup, b['quitar'])
    aj = tuple(spec.get('ajuste', (0, 0)))
    (dx, dy), ya, yb = desfase(A, B, ca, cb, aj)
    c = empalmar(sup, B, ca, cb, aj)
    ag_nuevo = None
    ags = {}
    for b in bns:
        if b.get('solo_quitar'):
            continue  # brazo que no se ve (queda al otro lado del cuerpo)
        hb = (b['hombro'][0] + dx, b['hombro'][1] + dy)
        p = b['puno']
        if b.get('codo'):
            cd = (b['codo'][0] + dx, b['codo'][1] + dy)
            mn = (b['mano'][0] + dx, b['mano'][1] + dy)
            capa, agb = dibujar_brazo_codo(np.zeros_like(c) if b.get('detras') else c, hb, cd, mn,
                                           tuple(b.get('ancho', (5, 4))), (hoja, p[0], p[1], p[2]),
                                           p[3] if len(p) > 3 else 0)
            if b.get('detras'):
                m = (capa[..., 3] > 0) & (c[..., 3] == 0)
                if b.get('mano_delante'):
                    # el brazo va por detrás del torso pero la mano asoma por delante (Lomi 14/12)
                    yy, xx = np.mgrid[0:c.shape[0], 0:c.shape[1]]
                    m |= (capa[..., 3] > 0) & ((xx - agb[0]) ** 2 + (yy - agb[1]) ** 2 <= 4.5 ** 2)
                c[m] = capa[m]
            else:
                c = capa
            off = b.get('desplaza_agarre', (0, 0))
            ags[b.get('sujeta', 'arma')] = [agb[0] + off[0], agb[1] + off[1]]
            continue
        if b.get('detras'):
            vacio = np.zeros_like(c)
            capa, agb = dibujar_brazo(vacio, hb, b['grados'], b['largo'], tuple(b.get('ancho', (5, 4))),
                                      (hoja, p[0], p[1], p[2]), p[3] if len(p) > 3 else 0)
            m = (capa[..., 3] > 0) & (c[..., 3] == 0)
            c[m] = capa[m]
        else:
            c, agb = dibujar_brazo(c, hb, b['grados'], b['largo'], tuple(b.get('ancho', (5, 4))),
                                   (hoja, p[0], p[1], p[2]), p[3] if len(p) > 3 else 0)
        off = b.get('desplaza_agarre', (0, 0))  # p. ej. el escudo un poco hacia el cuerpo para tapar el puño entero
        ags[b.get('sujeta', 'arma')] = [agb[0] + off[0], agb[1] + off[1]]
    if 'arma' in ags:
        ag_nuevo = tuple(ags['arma'])
    if bn:
        hb = (bn['hombro'][0] + dx, bn['hombro'][1] + dy)
        c, ag_nuevo = dibujar_brazo(c, hb, bn['grados'], bn['largo'], tuple(bn.get('ancho', (5, 4))),
                                    (hoja, bn['puno'][0], bn['puno'][1], bn['puno'][2]))
    if spec.get('brazos'):
        # los brazos girados hacia abajo pueden pasar de la cintura: van encima de las piernas
        _, capa = separar(A, br['poli'])
        capa = rotar(capa, br['pivote'], br['grados'])
        h, w = capa.shape[:2]
        mov = np.zeros_like(capa)
        ys, xs = np.where(capa[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < h) & (tx >= 0) & (tx < w)
        mov[ty[ok], tx[ok]] = capa[ys[ok], xs[ok]]
        m = mov[..., 3] > 0
        c[m] = mov[m]
    piezas = []
    for pz in spec.get('piezas') or []:
        # pieza de OTRA celda de Lomi (cabeza, brazo, tronco...): se copia tal cual dentro de su polígono y se
        # pega con el punto «origen» sobre «destino» (coordenadas de la celda de arriba, como los hombros).
        # «quitar» borra antes lo que tapa (p. ej. la cabeza de la celda de arriba). Lomi 15/12.
        src = celda(hoja, pz['celda'])
        ox, oy = pz['destino'][0] - pz['origen'][0] + dx, pz['destino'][1] - pz['origen'][1] + dy
        h, w = c.shape[:2]
        rq = []
        if pz.get('quitar'):
            mq = mascara_poligono([[x + dx, y + dy] for x, y in pz['quitar']], h)
            c[mq] = 0
            rq = _tramos(mq)
        ms = mascara_poligono(pz['poli'], h) & (src[..., 3] > 0)
        ys, xs = np.where(ms)
        ty, tx = ys + oy, xs + ox
        ok = (ty >= 0) & (ty < h) & (tx >= 0) & (tx < w)
        ys, xs, ty, tx = ys[ok], xs[ok], ty[ok], tx[ok]
        if pz.get('debajo'):
            libre = c[ty, tx, 3] == 0
            ys, xs, ty, tx = ys[libre], xs[libre], ty[libre], tx[libre]
        c[ty, tx] = src[ys, xs]
        mo = mascara_poligono(pz['poli'], h)  # el polígono entero: la capa de pelo puede sobresalir del cuerpo
        piezas.append({'celda': pz['celda'], 'mover': [int(ox), int(oy)], 'quitar': rq, 'copiar': _tramos(mo),
                       'debajo': bool(pz.get('debajo')), 'nombre': pz.get('nombre', '')})
    inc = spec.get('inclinar', 0)
    desde = 28
    if inc:
        desde = min(28, int(np.where((c[..., 3] > 0).any(1))[0].min()))
        c = P.inclinar(c, inc, desde=desde)
    mv = lambda p: mover(p, br['pivote'], br['grados'], (dx, dy), inc)
    ag = mv(spec['agarre']) if not ag_nuevo else ([ag_nuevo[0] + inc, ag_nuevo[1]] if ag_nuevo[1] <= 50 else list(ag_nuevo))
    caja = None
    if spec.get('manos'):
        x0, y0, x1, y1 = spec['manos']
        esq = [mv((x, y)) for x in (x0, x1) for y in (y0, y1)]
        caja = [min(p[0] for p in esq), min(p[1] for p in esq), max(p[0] for p in esq), max(p[1] for p in esq)]
    ag2 = mv(spec['agarre2']) if spec.get('agarre2') else None
    if 'arma2' in ags:
        ag2 = ags['arma2']
    defi = {'tipo': 'partes', 'base': spec['arriba'], 'arriba': spec['arriba'], 'piernas': spec['piernas'],
            'cintura': [int(ya), int(yb)], 'desfase': [int(dx), int(dy)], 'inclinar': inc, 'inclinar_desde': desde,
            'brazos': spec.get('brazos') or ({'poli': bn['quitar'], 'pivote': bn['hombro'], 'grados': bn['grados']} if bn else None),
            'brazo_nuevo': bn, 'brazos_nuevos': bns or None, 'borrar': [], 'segmentos': [], 'manos': [ag] + ([ag2] if ag2 else []),
            'caja_manos': caja, 'agarre2': ag2}
    if piezas:
        defi['piezas'] = piezas
    if spec.get('punos'):
        # puños que tapan el arma (lanza: el asta pasa por delante del cuerpo salvo por las manos)
        defi['punos'] = [mv(q) for q in spec['punos']]
    return c, tuple(ag), defi


def referencia_partes(hoja, d):
    """La misma pose SIN girar los brazos: fuera de los brazos tiene que coincidir píxel a píxel."""
    import poses as P
    from producir import celda
    A, B = celda(hoja, d['arriba']), celda(hoja, d['piernas'])
    ya, yb = d['cintura']
    xa = cintura(A)[1]
    # mismo desfase que la pose (incluye el «ajuste»)
    c = empalmar(A, B, (ya, xa), (yb, xa + d['desfase'][0]), ajuste=(0, d['desfase'][1] - (yb - ya)))
    if d.get('inclinar'):
        c = P.inclinar(c, d['inclinar'], desde=d.get('inclinar_desde', 28))
    return c


def mascara_brazos(d, tam=72):
    """Zona de los brazos (antes y después de girarlos) en la pose final."""
    m = np.zeros((tam, tam), bool)
    for pz in d.get('piezas') or []:
        # zona tocada por las piezas de otras celdas (antes de inclinar): lo que se quitó y lo que se pegó
        for y, x0, x1 in pz['quitar']:
            m[y, x0:x1 + 1] = True
        ox, oy = pz['mover']
        for y, x0, x1 in pz['copiar']:
            if 0 <= y + oy < tam:
                m[y + oy, max(0, x0 + ox):max(0, min(tam, x1 + ox + 1))] = True
    if d.get('piezas') and d.get('inclinar'):
        import poses as P
        mm = np.zeros((tam, tam, 4), np.uint8)
        mm[m] = 255
        m = m | (P.inclinar(mm, d['inclinar'], desde=d.get('inclinar_desde', 28))[..., 3] > 0)
    br = d.get('brazos')
    if not br and not d.get('brazos_nuevos'):
        return m
    for g in ((0, br['grados']) if br else ()):
        pol = [mover(p, br['pivote'], g, d['desfase'], d.get('inclinar', 0)) for p in br['poli']]
        m |= mascara_poligono(pol, tam)
    for b in d.get('brazos_nuevos') or []:
        dx, dy = d['desfase']
        m |= mascara_poligono([[x + dx, y + dy] for x, y in b['quitar']], tam)
        hx, hy = b['hombro'][0] + dx, b['hombro'][1] + dy
        import math
        if b.get('codo'):
            yy, xx = np.mgrid[0:tam, 0:tam]
            pts = [(hx, hy), (b['codo'][0] + dx, b['codo'][1] + dy), (b['mano'][0] + dx, b['mano'][1] + dy)]
            for (ax, ay), (bx2, by2) in zip(pts, pts[1:]):
                vx, vy = bx2 - ax, by2 - ay
                t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / max(1e-6, vx * vx + vy * vy), 0, 1)
                m |= (xx - ax - t * vx) ** 2 + (yy - ay - t * vy) ** 2 <= 7 ** 2
            continue
        th = math.radians(b.get('grados', 0))
        gx, gy = hx + math.cos(th) * (b['largo'] + 3), hy - math.sin(th) * (b['largo'] + 3)
        yy, xx = np.mgrid[0:tam, 0:tam]
        vx, vy = gx - hx, gy - hy
        t = np.clip(((xx - hx) * vx + (yy - hy) * vy) / max(1e-6, vx * vx + vy * vy), 0, 1)
        m |= (xx - hx - t * vx) ** 2 + (yy - hy - t * vy) ** 2 <= 7 ** 2
    bn = d.get('brazo_nuevo')
    if bn and d.get('manos'):
        # brazo dibujado: cápsula del hombro al puño (radio 7, cabe el puño entero)
        hx, hy = bn['hombro'][0] + d['desfase'][0], bn['hombro'][1] + d['desfase'][1]
        gx, gy = d['manos'][0]
        yy, xx = np.mgrid[0:tam, 0:tam]
        vx, vy = gx - hx, gy - hy
        t = np.clip(((xx - hx) * vx + (yy - hy) * vy) / max(1e-6, vx * vx + vy * vy), 0, 1)
        m |= (xx - hx - t * vx) ** 2 + (yy - hy - t * vy) ** 2 <= 7 ** 2
    # margen de 2 px por el muestreo de RotSprite y la transición gradual de la inclinación
    for _ in range(2):
        p = np.pad(m, 1)
        m = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return m
