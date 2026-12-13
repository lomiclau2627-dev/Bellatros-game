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

# nombre, celda original, agarre (en la celda), orientación del arma, caja de las manos (van delante del mango), fotograma «antes»
POSES = [
    ('Guardia', 116, (48, 45), {'angulo': 38}, (43, 41, 53, 48), ('ESP-01-2M', 0)),
    ('Ataque (corte abajo)', 113, (48, 47), {'angulo': -30}, (43, 43, 53, 51), ('ESP-04-2M', None)),
    ('Estocada', 107, (48, 40), {'angulo': 0}, (42, 37, 53, 44), ('ESP-05-2M', None)),
]
SALIDA = os.path.join(PROD, 'pruebas', 'brazos_fieles')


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
    return fondo.crop((24, 30, 112, 96)).resize((88 * e, 66 * e), Image.NEAREST)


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
    cols = ['Tu personaje (celda 98)', 'Antes (brazos dibujados)', 'Ahora (tus brazos)']
    img = Image.new('RGBA', (3 * 88 * e, len(POSES) * (66 * e + 26) + 26), (40, 46, 62, 255))
    d = ImageDraw.Draw(img)
    for k, t in enumerate(cols):
        d.text((k * 88 * e + 8, 5), t, fill=(255, 220, 120), font=fuente)
    ref = np.zeros((H, W, 4), np.uint8)
    ref[DESP[1]:DESP[1] + CELDA, DESP[0]:DESP[0] + CELDA] = celda(hoja, 98)
    for n, (nombre, cel, ag, orient, manos, (rid, fa)) in enumerate(POSES):
        y = 26 + n * (66 * e + 26)
        c = celda(hoja, cel)
        ahora = componer(c, ag, orient, arma, manos)
        Image.fromarray(ahora).save(os.path.join(SALIDA, f'{n + 1}_{nombre.split()[0].lower()}.png'))
        antes = fotograma_antes(rid, fa)
        for k, im in enumerate([ref, antes, ahora]):
            if im is not None:
                img.paste(caja(im, e), (k * 88 * e, y + 22))
        d.text((8, y + 3), f'{nombre}: celda {cel} de tu hoja, sin tocar + mandoble', fill=(225, 230, 240), font=fuente)
    out = os.path.join(SALIDA, 'comparacion.png')
    img.save(out)
    print(out)


if __name__ == '__main__':
    main()
