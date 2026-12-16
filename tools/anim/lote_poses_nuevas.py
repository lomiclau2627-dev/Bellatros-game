#!/usr/bin/env python3
"""Primer lote de poses NUEVAS para la biblioteca (13/12, «pero también crea nuevas»).
Todas parten de la guardia de combate de Lomi (celda 98): torso, cabeza y piernas intactos;
solo se redibujan los brazos por partes (hombro, codo, puño) con el grosor y tonos de su hoja.
Entran como «borrador»: nada se usa en el juego hasta que Lomi las apruebe.

  python3 tools/anim/lote_poses_nuevas.py            # da de alta las que falten
  python3 tools/anim/lote_poses_nuevas.py --muestra  # solo la hoja de muestra (con arma de ejemplo)
"""
import os, sys, json
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import biblioteca as B

# (clave, categoría, descripción, spec, orientación, arma de muestra para la hoja)
LOTE = [
    # --- Magia
    ('mag_concentrar', 'HAB', 'Magia: concentra, manos juntas ante el pecho',
     {'base': 98, 'brazos': {'delante': {'puno': [46, 48], 'codo_abajo': True},
                             'detras': {'puno': [43, 49], 'codo_abajo': True}}}, None, None),
    ('mag_lanzar_1', 'HAB', 'Magia: lanza con una mano, la otra atrás',
     {'base': 98, 'inclinar': 1, 'brazos': {'delante': {'puno': [56, 42], 'codo': [50, 42]},
                                            'detras': {'puno': [24, 52], 'codo_abajo': True}}}, None, 'orbe'),
    ('mag_lanzar_2', 'HAB', 'Magia: lanza con las dos manos al frente',
     {'base': 98, 'inclinar': 2, 'brazos': {'delante': {'puno': [56, 43], 'codo': [50, 44]},
                                            'detras': {'puno': [54, 46], 'codo': [41, 48]}}}, None, 'orbe'),
    ('mag_invocar', 'HAB', 'Magia: brazo en alto, invoca',
     {'base': 98, 'brazos': {'delante': {'puno': [47, 29], 'codo': [47, 36]},
                             'detras': {'puno': [33, 55], 'codo_abajo': True}}}, None, 'orbe_alto'),
    ('mag_cortina', 'HAB', 'Magia: brazos arriba al frente (cortina)',
     {'base': 98, 'brazos': {'delante': {'puno': [56, 33], 'codo': [51, 40]},
                             'detras': {'puno': [49, 36], 'codo': [39, 46]}}}, None, None),
    ('mag_suelo', 'HAB', 'Magia: empuja hacia el suelo con las dos manos',
     {'base': 98, 'brazos': {'delante': {'puno': [51, 54], 'codo_abajo': True},
                             'detras': {'puno': [47, 56], 'codo_abajo': True}}}, None, None),
    ('mag_escudo', 'DEF', 'Magia: escudo, palma abierta al frente',
     {'base': 98, 'brazos': {'delante': {'puno': [55, 40], 'codo': [49, 44]},
                             'detras': {'puno': [40, 50], 'codo_abajo': True}}}, None, 'barrera'),
    # --- Defensa sin arma
    ('def_cubrirse', 'DEF', 'Se cubre la cara con los antebrazos',
     {'base': 98, 'brazos': {'delante': {'puno': [48, 36], 'codo': [50, 46]},
                             'detras': {'puno': [44, 37], 'codo': [41, 47]}}}, None, None),
    # --- Espada y escudo
    ('esc_guardia', 'GUA', 'Espada y escudo: escudo delante, espada atrás',
     {'base': 98, 'brazos': {'delante': {'puno': [51, 45], 'codo': [46, 50]},
                             'detras': {'puno': [24, 43], 'codo': [24, 50]}}}, None, 'escudo'),
    ('esc_empuje', 'ATQ', 'Espada y escudo: golpe con el escudo',
     {'base': 98, 'inclinar': 2, 'brazos': {'delante': {'puno': [56, 45], 'codo': [50, 46]},
                                            'detras': {'puno': [26, 50], 'codo_abajo': True}}}, None, 'escudo'),
    # --- Dagas
    ('dag_guardia', 'GUA', 'Dagas: guardia baja, agarre invertido',
     {'base': 98, 'brazos': {'delante': {'puno': [52, 47], 'codo_abajo': True},
                             'detras': {'puno': [41, 43], 'codo_abajo': True}}}, None, 'dagas'),
    ('dag_cruce', 'ATQ', 'Dagas: corte cruzado ante el pecho',
     {'base': 98, 'inclinar': 1, 'brazos': {'delante': {'puno': [40, 51], 'codo': [47, 47]},
                                            'detras': {'puno': [52, 44], 'codo': [40, 47]}}}, None, 'dagas'),
    ('dag_punalada', 'ATQ', 'Dagas: puñalada con la mano de atrás',
     {'base': 98, 'inclinar': 3, 'brazos': {'delante': {'puno': [37, 48], 'codo_abajo': True},
                                            'detras': {'puno': [56, 45], 'codo': [43, 47]}}}, None, 'dagas'),
    # --- Lanza (manos separadas en el asta)
    ('lan_guardia', 'GUA', 'Lanza: guardia, punta al frente',
     {'base': 98, 'dos_manos': True, 'agarre': [44, 49], 'sep': 8}, {'angulo': 12}, 'lanza'),
    ('lan_estocada', 'ATQ', 'Lanza: estocada larga',
     {'base': 98, 'dos_manos': True, 'agarre': [51, 46], 'sep': 9, 'inclinar': 3}, {'angulo': 2}, 'lanza'),
    # --- Arco
    ('arc_tensar', 'ATQ', 'Arco: tensa la cuerda hasta la cara',
     {'base': 98, 'brazos': {'delante': {'puno': [56, 42], 'codo': [50, 42]},
                             'detras': {'puno': [38, 41], 'codo': [30, 41]}}}, None, 'arco'),
    # --- Recuperación
    ('rec_respirar', 'REC', 'Recupera el aliento, brazos sueltos',
     {'base': 98, 'brazos': {'delante': {'puno': [46, 56], 'codo_abajo': True},
                             'detras': {'puno': [33, 57], 'codo_abajo': True}}}, None, None),
]

ORIGEN = 'lote 1 de poses nuevas (13/12): solo brazos editados sobre la guardia 98'
REG = os.path.join(B.BIB, 'lote_1.json')


def dar_de_alta():
    hechas = B.leer_json(REG, {})
    for clave, cat, desc, spec, orient, _ in LOTE:
        if clave in hechas and B.ficha(hechas[clave]):
            continue
        f, pruebas, det = B.nueva(cat, desc, spec, orient, origen={'lote': 1, 'nota': ORIGEN})
        if f:
            hechas[clave] = f['id']
        else:
            hechas[clave] = None
            print('  rechazada:', clave, det)
    B.escribir_json(REG, hechas)
    return hechas


# ------------------------------------------------------------------ hoja de muestra (arma solo de ejemplo)
OSC, MAD, MET, LUZ = (22, 20, 30, 255), (120, 80, 44, 255), (200, 206, 220, 255), (120, 200, 255, 200)


def _prop(d, tipo, info, e):
    """Accesorio de muestra dibujado encima, solo para que se entienda la pose (no forma parte de ella)."""
    m = info['manos'] if info else []
    if tipo == 'lanza' and len(m) == 2:
        (x1, y1), (x2, y2) = m
        dx, dy = x1 - x2, y1 - y2
        n = max((dx * dx + dy * dy) ** .5, 1e-3)
        ux, uy = dx / n, dy / n
        a, b = (x2 - ux * 12, y2 - uy * 12), (x1 + ux * 16, y1 + uy * 16)
        d.line([(a[0] * e, a[1] * e), (b[0] * e, b[1] * e)], fill=MAD, width=e)
        d.polygon([(b[0] * e, (b[1] - 1.5) * e), ((b[0] + ux * 5) * e, (b[1] + uy * 5) * e), (b[0] * e, (b[1] + 1.5) * e)], fill=MET)
    elif tipo == 'dagas':
        for (x, y) in m:
            d.line([(x * e, y * e), (x * e - 2 * e, (y + 6) * e)], fill=MET, width=e)
    elif tipo == 'escudo' and m:
        x, y = m[0]
        d.ellipse([(x - 1) * e, (y - 7) * e, (x + 4) * e, (y + 7) * e], fill=(150, 110, 70, 255), outline=OSC, width=e)
        if len(m) > 1:
            x2, y2 = m[1]
            d.line([(x2 * e, y2 * e), ((x2 - 3) * e, (y2 - 11) * e)], fill=MET, width=e)
    elif tipo == 'arco' and len(m) == 2:
        x, y = m[0]
        d.arc([(x - 4) * e, (y - 12) * e, (x + 3) * e, (y + 12) * e], -80, 80, fill=MAD, width=e)
        d.line([((x + 0.5) * e, (y - 11) * e), (m[1][0] * e, m[1][1] * e), ((x + 0.5) * e, (y + 11) * e)], fill=OSC, width=1)
    elif tipo in ('orbe', 'orbe_alto') and m:
        x, y = m[0]
        y -= 4 if tipo == 'orbe_alto' else 0
        x += 4 if tipo == 'orbe' else 0
        d.ellipse([(x - 3) * e, (y - 3) * e, (x + 3) * e, (y + 3) * e], fill=LUZ)
    elif tipo == 'barrera' and m:
        x, y = m[0]
        d.arc([(x - 4) * e, (y - 14) * e, (x + 6) * e, (y + 14) * e], -70, 70, fill=LUZ, width=2 * e)


def muestra(salida):
    hechas = B.leer_json(REG, {})
    filas = [(k, c, d, s, o, p) for k, c, d, s, o, p in LOTE if hechas.get(k)]
    e, W, H, cols = 5, 60, 50, 4
    fil = (len(filas) + cols - 1) // cols
    img = Image.new('RGBA', (cols * W * e, fil * (H * e + 40)), (40, 46, 62, 255))
    dr = ImageDraw.Draw(img)
    try:
        from PIL import ImageFont
        fuente = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 14)
    except OSError:
        fuente = None
    for n, (k, cat, desc, spec, orient, prop) in enumerate(filas):
        pid = hechas[k]
        f = B.ficha(pid)
        c = B.rgba(os.path.join(B.POSES, pid, f"v{f['version_actual']}.png"))
        cel = Image.new('RGBA', (72, 72), (214, 222, 234, 255))
        cel.alpha_composite(Image.fromarray(c))
        cel = cel.resize((72 * e, 72 * e), Image.NEAREST)
        if prop:
            _prop(ImageDraw.Draw(cel), prop, f.get('anclajes'), e)
        cel = cel.crop((6 * e, 22 * e, (6 + W) * e, (22 + H) * e))
        x, y = (n % cols) * W * e, (n // cols) * (H * e + 40)
        img.paste(cel, (x, y + 40))
        dr.text((x + 6, y + 3), f'{pid}  ({cat})', fill=(255, 220, 120), font=fuente)
        dr.text((x + 6, y + 18), desc[:36], fill=(225, 230, 240), font=fuente)
    os.makedirs(os.path.dirname(salida), exist_ok=True)
    img.save(salida)
    print(salida)


if __name__ == '__main__':
    if '--muestra' not in sys.argv:
        dar_de_alta()
    muestra(os.path.join(B.BIB, 'hojas', 'lote_1_muestra.png'))
