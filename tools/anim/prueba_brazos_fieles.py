#!/usr/bin/env python3
"""Prueba de brazos fieles (13/12, pedida por Lomi antes de seguir con poses nuevas).
Método C: el cuerpo ENTERO es una celda original de Lomi cuyos brazos ya están en la posición
del movimiento (no se dibuja ni un píxel de brazo); solo se añade la capa del arma en sus manos.
Saca una comparación: tu celda de referencia (guardia 98) | antes (brazos redibujados) | ahora.
Todo en copias: no toca heroe_poses.png ni nada aprobado."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import rgba, celda, PROD, LIENZO, DESP, CELDA
import armas as A

# nombre, celda original, agarre, ángulo del arma, caja de las manos, fotograma «antes»,
# y la variación: polígono de los brazos, hombro (pivote), giro en grados (+ sube), inclinación del tronco
# y piernas = celda de Lomi de la que salen las piernas (de la cintura para abajo, como en su ejemplo)
POSES = [
    ('Guardia', 116, (48, 45), 38, (43, 41, 53, 48), ('ESP-01-2M', 0),
     dict(poli=[(25, 43), (31, 43), (33, 44), (41, 44), (42, 40), (47, 39), (54, 43), (54, 50), (44, 51), (25, 50)],
          pivote=(29, 46), grados=6, inclinar=0, piernas=98)),
    ('Ataque (corte abajo)', 113, (48, 47), -30, (43, 43, 53, 51), ('ESP-04-2M', None),
     dict(poli=[(30, 44), (35, 44), (37, 45), (42, 43), (45, 41), (51, 41), (52, 52), (44, 52), (36, 52), (30, 51)],
          pivote=(33, 47), grados=-10, inclinar=1, piernas=63)),
    ('Estocada', 107, (48, 40), 0, (42, 37, 53, 44), ('ESP-05-2M', None),
     dict(poli=[(24, 39), (29, 39), (32, 40), (37, 40), (40, 37), (54, 37), (54, 46), (40, 46), (30, 46), (24, 46)],
          pivote=(28, 42), grados=-4, inclinar=3, piernas=55)),
]
SALIDA = os.path.join(PROD, 'pruebas', 'brazos_fieles')


def mover_punto(p, v, desf=(0, 0)):
    """Dónde acaba un punto de los brazos tras girarlos e inclinar el tronco (igual que trasplante.pose)."""
    import math
    th = math.radians(v['grados'])
    dx, dy = p[0] - v['pivote'][0], p[1] - v['pivote'][1]
    x = v['pivote'][0] + math.cos(th) * dx + math.sin(th) * dy
    y = v['pivote'][1] - math.sin(th) * dx + math.cos(th) * dy
    x, y = x + desf[0], y + desf[1]
    if y <= 50:
        x += v['inclinar']
    return (int(round(x)), int(round(y)))


def componer(c, ag, orient, arma, manos):
    H, W = LIENZO
    g = (ag[0] + DESP[0], ag[1] + DESP[1])
    cuerpo = np.zeros((H, W, 4), np.uint8)
    cuerpo[DESP[1]:DESP[1] + CELDA, DESP[0]:DESP[0] + CELDA] = c
    capa = A.dibujar(arma, g, orient, (H, W))
    x0, y0, x1, y1 = manos  # las manos de Lomi tapan el mango: ahí el cuerpo va delante
    zona = np.zeros((H, W), bool)
    zona[y0 + DESP[1]:y1 + DESP[1] + 1, x0 + DESP[0]:x1 + DESP[0] + 1] = True
    capa[zona & (cuerpo[..., 3] > 0)] = 0
    comp = cuerpo.copy()
    m = capa[..., 3] > 0
    comp[m] = capa[m]
    return comp


def fotograma_antes(rid, f):
    meta = os.path.join(PROD, 'GENERATED', rid, 'mandoble', 'fotogramas')
    if not os.path.isdir(meta):
        return None
    fs = sorted(os.listdir(meta))
    if f is None:  # el fotograma de impacto
        import json
        r = json.load(open(os.path.join(PROD, 'recetas', f'{rid}.json')))
        f = r['impacto'][len(r['impacto']) // 2]
    return rgba(os.path.join(meta, fs[f]))


def caja(img, e):
    fondo = Image.new('RGBA', (img.shape[1], img.shape[0]), (214, 222, 234, 255))
    fondo.alpha_composite(Image.fromarray(img))
    return fondo.crop((26, 26, 126, 96)).resize((100 * e, 70 * e), Image.NEAREST)


def main():
    os.makedirs(SALIDA, exist_ok=True)
    hoja = rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))
    arma = A.cargar('mandoble')
    H, W = LIENZO
    e = 4
    try:
        fuente = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 15)
    except OSError:
        fuente = None
    cols = ['Tu celda original', 'Antes (brazos dibujados)', 'Ahora (partes de tus celdas)']
    img = Image.new('RGBA', (3 * 100 * e, len(POSES) * (70 * e + 26) + 26), (40, 46, 62, 255))
    d = ImageDraw.Draw(img)
    for k, t in enumerate(cols):
        d.text((k * 100 * e + 8, 5), t, fill=(255, 220, 120), font=fuente)
    ref = np.zeros((H, W, 4), np.uint8)
    ref[DESP[1]:DESP[1] + CELDA, DESP[0]:DESP[0] + CELDA] = celda(hoja, 98)
    for n, (nombre, cel, ag, ang, manos, (rid, fa), v) in enumerate(POSES):
        y = 26 + n * (70 * e + 26)
        import trasplante as T
        import poses as PS
        a0 = celda(hoja, cel)
        brazos = T.pose(a0, v['poli'], v['pivote'], v['grados'])
        desf, ya, yb = T.desfase(a0, celda(hoja, v['piernas']))
        c = T.empalmar(brazos, celda(hoja, v['piernas']), T.cintura(a0), T.cintura(celda(hoja, v['piernas'])))
        if v['inclinar']:
            arriba = int(np.where((c[..., 3] > 0).any(1))[0].min())
            c = PS.inclinar(c, v['inclinar'], desde=min(28, arriba))
        esq = [mover_punto((x, y), v, desf) for x in (manos[0], manos[2]) for y in (manos[1], manos[3])]
        manos2 = (min(p[0] for p in esq), min(p[1] for p in esq), max(p[0] for p in esq), max(p[1] for p in esq))
        ahora = componer(c, mover_punto(ag, v, desf), {'angulo': ang + v['grados']}, arma, manos2)
        orig = np.zeros((H, W, 4), np.uint8)
        orig[DESP[1]:DESP[1] + CELDA, DESP[0]:DESP[0] + CELDA] = celda(hoja, cel)
        Image.fromarray(ahora).save(os.path.join(SALIDA, f'{n + 1}_{nombre.split()[0].lower()}.png'))
        antes = fotograma_antes(rid, fa)
        for k, im in enumerate([orig, antes, ahora]):
            if im is not None:
                img.paste(caja(im, e), (k * 100 * e, y + 22))
        d.text((8, y + 3), f"{nombre}: tronco y brazos de tu celda {cel} ({v['grados']:+d}°) + piernas de tu celda {v['piernas']}", fill=(225, 230, 240), font=fuente)
    out = os.path.join(SALIDA, 'comparacion.png')
    img.save(out)
    print(out)


if __name__ == '__main__':
    main()
