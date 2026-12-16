"""Dibujo de armas en pixel art a partir de sus metadatos (produccion_anim/datos/armas/<id>.json).

El arma se describe en coordenadas locales: el origen es el centro del mango (punto de agarre) y la hoja
apunta a +u. Cada píxel de pantalla se transforma a (u, v) y se muestrea 4x4 para decidir la pieza y el tono:
sin escalar ni rotar imágenes, así el grosor de píxel y el contorno de 1 px se mantienen como en el personaje.

Dos formas de orientar:
- angulo: giro en el plano de la pantalla (grados, 0 = adelante, 90 = arriba). Cortes verticales, guardia.
- plano: giro en un plano horizontal visto de lado (phi: 180 = atrás, 90 = hacia la cámara, 0 = adelante).
  La hoja se acorta (escorzo) y baja un poco al venir hacia la cámara. Cortes horizontales.
"""
import math, os
import numpy as np
from comun import PROD, leer_json

DIR_ARMAS = os.path.join(PROD, 'datos', 'armas')


def hexrgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def cargar(arma_id):
    a = leer_json(os.path.join(DIR_ARMAS, arma_id + '.json'))
    if a is None:
        raise FileNotFoundError('arma sin metadatos: ' + arma_id)
    return a


def direccion(orient):
    """(eje unitario en pantalla, factor de escorzo, cara visible) a partir de {'angulo'} o {'plano', 'k'}."""
    if 'plano' in orient:
        phi = math.radians(orient['plano'])
        k = orient.get('k', 0.32)
        dx, dy = math.cos(phi), k * math.sin(phi)  # hacia la cámara = abajo en pantalla
        largo = math.hypot(dx, dy)
        if largo < 1e-3:
            dx, dy, largo = 0.0, 1.0, 1e-3
        return (dx / largo, dy / largo), max(largo, 0.18)
    th = math.radians(orient.get('angulo', 0.0))
    # 'escorzo' opcional: la hoja apunta en parte hacia la cámara y se ve más corta (dagas, Lomi 15/12)
    return (math.cos(th), -math.sin(th)), float(orient.get('escorzo', 1.0))


def piezas(arma):
    d = arma['dimensiones_px']
    L, w = d['hoja_largo'], d['hoja_ancho'] / 2.0
    g, gw = d['guarda_grueso'], d['guarda_ancho'] / 2.0
    m, p = d['mango_largo'], d['pomo']
    u_guarda = m / 2.0
    u_hoja = u_guarda + g
    return L, w, g, gw, m, p, u_guarda, u_hoja


def pieza_en(arma, u, v):
    """Pieza y tono en coordenadas locales (sin escorzo), o None."""
    L, w, g, gw, m, p, ug, uh = piezas(arma)
    if arma.get('tipo') == 'hacha':
        # hacha: asta larga y la cabeza en la punta, con el filo hacia +v (delante al alzarla)
        ancho = arma['dimensiones_px']['hoja_ancho']
        if ug - 1 <= u <= ug + L and -2.0 <= v <= ancho:
            k = (u - (ug - 1)) / (L + 1)
            # el filo se abre en abanico hacia fuera
            if v > 1.0 and v > ancho * (0.55 + 0.45 * abs(2 * k - 1)) and abs(2 * k - 1) > 0.15:
                return None
            if v > ancho - 1.6 or (v > 1.0 and abs(2 * k - 1) > 0.75):
                return 'hoja_luz'
            return 'hoja_medio' if v < 1.0 else 'hoja_sombra'
        if -m / 2.0 - p <= u <= ug + L - 1 and abs(v) <= 1.0:
            return 'mango_luz' if int(math.floor(u)) % 2 == 0 else 'mango_sombra'
        return None
    if uh <= u <= uh + L:
        punta = uh + L - u
        ancho = w if punta > 3.5 else w * max(punta, 0.0) / 3.5
        if abs(v) <= ancho:
            if v < -0.35:
                return 'hoja_luz'
            return 'hoja_medio' if v < 0.75 else 'hoja_sombra'
    if ug <= u < uh and abs(v) <= gw:
        return 'guarda_luz' if v < 0 else 'guarda_sombra'
    if -m / 2.0 <= u < ug and abs(v) <= 1.0:
        return 'mango_luz' if int(math.floor(u)) % 2 == 0 else 'mango_sombra'
    if -m / 2.0 - p <= u < -m / 2.0 and abs(v) <= 1.5:
        return 'guarda_luz' if v < 0 else 'guarda_sombra'
    return None


def _sprite(arma):
    """Arma dibujada por Lomi (PNG): se carga una vez, apuntando a la derecha, con su punto de agarre."""
    if '_px' not in arma:
        from PIL import Image
        ruta = arma['sprite'] if os.path.isabs(arma['sprite']) else os.path.join(PROD, arma['sprite'])
        a = np.array(Image.open(ruta).convert('RGBA'))
        a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
        gx, gy = arma['sprite_agarre']
        if arma.get('sprite_orientacion') == 'arriba':  # hoja hacia arriba: girar 90° a la derecha
            h = a.shape[0]
            a = np.rot90(a, -1).copy()
            gx, gy = h - 1 - gy, gx
        arma['_px'], arma['_ag'] = a, (gx, gy)
    return arma['_px'], arma['_ag']


def dibujar_sprite(arma, agarre, orient, tam):
    """Gira el PNG del arma muestreando por el vecino más cercano (4x4 votos): conserva sus colores exactos."""
    H, W = tam
    a, (sx0, sy0) = _sprite(arma)
    (ax, ay), esc = direccion(orient)
    px, py = -ay, ax
    if ax < 0:
        px, py = -px, -py
    alcance = max(a.shape[:2]) * 1.5
    gx, gy = agarre
    out = np.zeros((H, W, 4), np.uint8)
    sub = [(i + 0.5) / 4.0 for i in range(4)]
    for y in range(max(0, int(gy - alcance)), min(H, int(gy + alcance))):
        for x in range(max(0, int(gx - alcance)), min(W, int(gx + alcance))):
            votos = {}
            for sy in sub:
                for sx in sub:
                    dx, dy = x + sx - gx - 0.5, y + sy - gy - 0.5
                    u = (dx * ax + dy * ay) / esc
                    v = dx * px + dy * py
                    ix, iy = int(math.floor(sx0 + 0.5 + u)), int(math.floor(sy0 + 0.5 + v))
                    if 0 <= iy < a.shape[0] and 0 <= ix < a.shape[1] and a[iy, ix, 3]:
                        c = tuple(int(t) for t in a[iy, ix, :3])
                        votos[c] = votos.get(c, 0) + 1
            if votos and sum(votos.values()) >= 6:
                c = max(votos.items(), key=lambda kv: kv[1])[0]
                out[y, x, :3] = c
                out[y, x, 3] = 255
    return out


def colores_arma(arma):
    if 'sprite' in arma:
        a, _ = _sprite(arma)
        op = a[..., 3] > 0
        return {tuple(int(t) for t in c) for c in a[op][:, :3]}
    return {hexrgb(v) for v in arma['colores'].values()}


def largo_total(arma):
    if arma.get('tipo') == 'orbe':
        return arma['dimensiones_px']['radio'] + 6
    if arma.get('tipo') == 'arco':
        return arma['dimensiones_px']['radio'] + 6
    if 'sprite' in arma:
        a, (gx, gy) = _sprite(arma)
        return a.shape[1] + 2
    d = arma['dimensiones_px']
    return d['hoja_largo'] + d['guarda_grueso'] + d['mango_largo'] + d['pomo'] + 3


def dibujar_arco(arma, agarre, orient, tam, tiro=None, flecha=False):
    """Arco: dos palas curvas que nacen del puño y se van hacia atrás; la cuerda va de punta a punta o, al tensar,
    hasta «tiro» (la mano de atrás). flecha=True añade la flecha montada en la cuerda."""
    from PIL import Image, ImageDraw
    H, W = tam
    (ax, ay), _ = direccion(orient)
    px, py = -ay, ax
    d = arma['dimensiones_px']
    R, B = d['radio'], d['curva']
    cols = {k: hexrgb(v) for k, v in arma['colores'].items()}
    gx, gy = agarre[0] + 0.5, agarre[1] + 0.5
    pts = []
    for i in range(-10, 11):
        t = i / 10.0
        u, v = -B * t * t, R * t
        pts.append((gx + u * ax + v * px, gy + u * ay + v * py))
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    dr.line(pts, fill=tuple(cols['mango_luz']) + (255,), width=2)
    out = contornear(np.array(im), cols['contorno'])
    im2 = Image.fromarray(out)
    dr = ImageDraw.Draw(im2)
    a, b = pts[0], pts[-1]
    cuerda = [a, tuple(tiro), b] if tiro is not None else [a, b]
    # la cuerda: 1 px, color de sombra del mango
    capa_c = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(capa_c).line(cuerda, fill=tuple(cols['mango_sombra']) + (255,), width=1)
    if flecha and tiro is not None:
        fx, fy = tiro
        ex, ey = gx + ax * 6, gy + ay * 6
        ImageDraw.Draw(capa_c).line([(fx, fy), (ex, ey)], fill=tuple(cols['mango_luz']) + (255,), width=1)
        ImageDraw.Draw(capa_c).polygon([(ex + ax * 3, ey + ay * 3), (ex + px * 1.5, ey + py * 1.5), (ex - px * 1.5, ey - py * 1.5)],
                                       fill=tuple(cols['hoja_luz']) + (255,))
    cc = np.array(capa_c)
    o = np.array(im2)
    m = (cc[..., 3] > 0) & (o[..., 3] == 0)
    o[m] = cc[m]
    return o


def dibujar_escudo(arma, agarre, orient, tam):
    """Escudo redondo visto de canto (de perfil se ve como un óvalo alto), con el brazo detrás."""
    from PIL import Image, ImageDraw
    H, W = tam
    d = arma['dimensiones_px']
    rx, ry = d.get('escudo_rx', 3.5), d.get('escudo_ry', 8)
    # a la espalda se ve algo girado: más ancho (orient 'ancho', Lomi 15/12 al correr)
    rx = orient.get('ancho', rx)
    cols = {k: hexrgb(v) for k, v in arma['colores'].items()}
    (ax, ay), _ = direccion(orient)
    cx, cy = agarre[0] + 0.5 + ax * 1.5, agarre[1] + 0.5 + ay * 1.5
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    dr.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=tuple(cols['hoja_medio']) + (255,),
               outline=tuple(cols['guarda_sombra']) + (255,))
    dr.ellipse([cx - rx + 1, cy - ry + 1, cx, cy + ry - 1], fill=tuple(cols['hoja_luz']) + (255,))
    dr.rectangle([cx - 0.5, cy - 1, cx + 0.5, cy + 1], fill=tuple(cols['guarda_luz']) + (255,))
    return contornear(np.array(im), cols['contorno'])


def dibujar_orbe(arma, agarre, orient, tam):
    """Foco de magia: esfera de energía que flota junto al puño, en la dirección de orient."""
    from PIL import Image, ImageDraw
    H, W = tam
    r = arma['dimensiones_px']['radio']
    cols = {k: hexrgb(v) for k, v in arma['colores'].items()}
    (ax, ay), _ = direccion(orient)
    cx, cy = agarre[0] + 0.5 + ax * (r + 0.5), agarre[1] + 0.5 + ay * (r + 0.5)
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    dr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=tuple(cols['hoja_medio']) + (255,))
    dr.ellipse([cx - r + 1, cy - r + 1, cx + r - 2, cy + r - 2], fill=tuple(cols['hoja_luz']) + (255,))
    dr.point([(cx - 1, cy - 1)], fill=tuple(cols['guarda_luz']) + (255,))
    return contornear(np.array(im), cols['hoja_sombra'])


def dibujar(arma, agarre, orient, tam):
    """Capa RGBA (alto, ancho) con el arma; agarre = (x, y) en píxeles de la capa."""
    if arma.get('tipo') == 'orbe':
        return dibujar_orbe(arma, agarre, orient, tam)
    if arma.get('tipo') == 'escudo':
        return dibujar_escudo(arma, agarre, orient, tam)
    if arma.get('tipo') == 'arco':
        return dibujar_arco(arma, agarre, orient, tam)
    if 'sprite' in arma:
        return dibujar_sprite(arma, agarre, orient, tam)
    H, W = tam
    (ax, ay), esc = direccion(orient)
    px, py = -ay, ax  # perpendicular (v positivo = lado de sombra)
    if ax < 0:  # la luz viene de arriba: la cara iluminada mira hacia arriba también al apuntar atrás
        px, py = -px, -py
    cols = {k: hexrgb(v) for k, v in arma['colores'].items()}
    L, w, g, gw, m, p, ug, uh = piezas(arma)
    alcance = (uh + L) * esc + gw + 2
    gx, gy = agarre
    out = np.zeros((H, W, 4), np.uint8)
    x0, x1 = max(0, int(gx - alcance - 2)), min(W, int(gx + alcance + 3))
    y0, y1 = max(0, int(gy - alcance - 2)), min(H, int(gy + alcance + 3))
    sub = [(i + 0.5) / 4.0 for i in range(4)]
    for y in range(y0, y1):
        for x in range(x0, x1):
            votos = {}
            for sy in sub:
                for sx in sub:
                    dx, dy = x + sx - gx - 0.5, y + sy - gy - 0.5
                    u = (dx * ax + dy * ay)
                    v = (dx * px + dy * py)
                    # escorzo: solo a lo largo del eje (la hoja se acorta, el ancho no)
                    u = u / esc
                    k = pieza_en(arma, u, v)
                    if k:
                        votos[k] = votos.get(k, 0) + 1
            if votos:
                k, n = max(votos.items(), key=lambda kv: kv[1])
                if sum(votos.values()) >= 6:
                    out[y, x, :3] = cols[k]
                    out[y, x, 3] = 255
    return contornear(out, cols['contorno'])


def contornear(capa, color):
    op = capa[..., 3] > 0
    borde = np.zeros_like(op)
    borde[1:] |= op[:-1]
    borde[:-1] |= op[1:]
    borde[:, 1:] |= op[:, :-1]
    borde[:, :-1] |= op[:, 1:]
    borde &= ~op
    capa = capa.copy()
    capa[borde, :3] = color
    capa[borde, 3] = 255
    return capa


def barrido(arma, agarre, desde, hasta, tam, pasos=14, grosor=0.55, extra=0.0):
    """Estela del filo entre dos orientaciones: media luna que se estrecha hacia el principio del giro.
    desde/hasta: dicts de orientación del mismo tipo ('plano' o 'angulo')."""
    H, W = tam
    if 'sprite' in arma:
        a, (sx0, _) = _sprite(arma)
        L, uh = a.shape[1] - sx0 - 4, 4
    else:
        L, w, g, gw, m, p, ug, uh = piezas(arma)
    out = np.zeros((H, W, 4), np.uint8)
    clave = 'plano' if 'plano' in desde else 'angulo'
    luz, medio = (236, 244, 255), (176, 196, 226)
    for i in range(pasos * 4 + 1):
        t = i / (pasos * 4.0)
        o = dict(desde)
        o[clave] = desde[clave] + (hasta[clave] - desde[clave]) * t
        (ax, ay), esc = direccion(o)
        # cerca del final la estela es ancha (casi toda la hoja); al principio solo la punta
        r1 = (uh + L) * esc + extra
        r0 = r1 - (L * esc) * (grosor * t ** 1.5 + 0.08)
        r = r0
        while r <= r1:
            x, y = int(round(agarre[0] + ax * r)), int(round(agarre[1] + ay * r))
            if 0 <= x < W and 0 <= y < H:
                c = luz if r > r1 - max(1.2, (r1 - r0) * 0.45) else medio
                if out[y, x, 3] == 0 or c == luz:
                    out[y, x, :3] = c
                    out[y, x, 3] = 255
            r += 0.5
    # contorno de 1 px como los barridos de la hoja (golpes_fluidos.py): se lee también sobre el cuerpo claro
    return contornear(out, (22, 20, 30))


def estela_recta(arma, agarre, orient, retroceso, tam, ancho=0):
    """Estela de una estocada: la silueta de la hoja arrastrada hacia atrás retroceso px a lo largo de su eje."""
    H, W = tam
    (ax, ay), esc = direccion(orient)
    out = np.zeros((H, W, 4), np.uint8)
    n = max(2, int(retroceso))
    for k in range(1, n + 1):
        g = (agarre[0] - ax * k, agarre[1] - ay * k)
        capa = dibujar(arma, g, orient, tam)
        m = capa[..., 3] > 0
        # solo la parte de la hoja (no el mango): tonos claros de estela, más estrecha cuanto más atrás
        c = (236, 244, 255) if k < n * 0.6 else (176, 196, 226)
        nuevo = m & (out[..., 3] == 0)
        out[nuevo, :3] = c
        out[nuevo, 3] = 255
    # más ancha: se engorda ancho px hacia los lados del eje (más rápida y visible)
    for _ in range(int(ancho)):
        m = out[..., 3] > 0
        g = m.copy()
        if abs(ax) >= abs(ay):
            g[1:] |= m[:-1]; g[:-1] |= m[1:]
        else:
            g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
        nuevo = g & ~m
        out[nuevo, :3] = (176, 196, 226)
        out[nuevo, 3] = 255
    return contornear(out, (22, 20, 30))
