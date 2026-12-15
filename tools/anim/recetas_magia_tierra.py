#!/usr/bin/env python3
"""Ataque normal de magia de tierra (Lomi 15/12 19:09), hecho con el Mezclador: partes de sus celdas, sin dibujar.
Desde su guardia 98: pisotón con un pie, pisotón con el otro, puñetazo con un brazo y puñetazo con el otro.
Sin efectos (solo el movimiento del personaje). Cada pose sale como receta del Mezclador (PMTA1..), así Lomi puede
abrirla y retocarla allí.
  python3 tools/anim/recetas_magia_tierra.py   -> produccion_anim/MEZCLAS/PMTA*.json y .png"""
import os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mezclador as MZ
from comun import PROD, rgba, escribir_json
from PIL import Image

N = MZ.nueva
ARRIBA = {'brazo_der': {'girar': 15}, 'brazo_izq': {'girar': -15}}   # brazos suben al levantar el pie
ABAJO = {'brazo_der': {'girar': -15}, 'brazo_izq': {'girar': 15}}    # y empujan hacia abajo en el pisotón


def con(*ds):
    out = {}
    for d in ds:
        for k, v in d.items():
            out.setdefault(k, {}).update(v)
    return out


# (nombre, celda base, cambios, nota). v4 (Lomi 15/12 19:18): en el segundo pisotón la pierna de atrás pasa por
# delante y pisa: el personaje avanza un paso (el pie que se queda en el suelo no se mueve; se desplazan las piernas,
# y con ellas todo el cuerpo). Todo empieza 7 px a la izquierda para que el paso quepa en la celda de 72.
A = -7  # punto de partida
POSES = [
    ('PMTA1', 98, {'piernas': {'mover': [A, 0]}}, 'guardia 98 (estado base); pie de atrás x16, de delante x36'),
    ('PMTA2', 98, con({'piernas': {'celda': 91, 'mover': [A - 6, 0]}}, ARRIBA),
     'sube la rodilla del pie de delante (piernas de 91); apoya el de atrás en x16; brazos arriba'),
    ('PMTA3', 98, con({'piernas': {'celda': 81, 'mover': [A - 4, 0]}}, ABAJO),
     'pisotón 1 (piernas abiertas y bajas de 81): el de delante cae en x33; el de atrás sigue en x16; brazos abajo'),
    ('PMTA4', 98, {'piernas': {'celda': 86, 'mover': [A - 5, 0]}},
     'pasa el peso al pie de delante (piernas de 86): sigue en x33'),
    ('PMTA5', 98, {'piernas': {'celda': 69, 'mover': [A + 1, 0]}, 'brazo_der': {'girar': 8}, 'brazo_izq': {'girar': -8}},
     'paso: la pierna de atrás pasa junto a la de apoyo (piernas de 69, apoya en x33); brazos a medio subir'),
    ('PMTA6', 98, con({'piernas': {'celda': 91, 'mover': [A + 11, 0]}}, ARRIBA),
     'la pierna de atrás pasa por delante con la rodilla arriba (piernas de 91); apoya en el pie que estaba delante, '
     'x33; brazos arriba'),
    ('PMTA7', 98, {'piernas': {'celda': 81, 'mover': [A + 13, 0]}, 'tronco': {'mover': [1, 1]}, 'brazo_der': {'girar': -15}},
     'pisotón 2 (piernas de 81): pisa delante en x50; el de apoyo sigue en x33; el peso va adelante y abajo y solo '
     'baja el brazo cercano'),
    ('PMTA8', 98, {'piernas': {'mover': [A + 14, 0]}, 'brazo_der': {'girar': 15}},
     'carga el brazo cercano (guardia 98 un paso más adelante: pie de delante x50)'),
    ('PMTA9', 98, {'piernas': {'mover': [A + 14, 0]}, 'brazo_der': {'celda': 107}, 'tronco': {'mover': [2, 0]}},
     'puñetazo 1: brazo cercano estirado de 107 y el tronco 2 px adelante'),
    ('PMTA10', 98, {'piernas': {'mover': [A + 14, 0]}}, 'recoge el brazo (guardia 98)'),
    ('PMTA11', 107, {'piernas': {'celda': 98, 'mover': [A + 14, 0]}, 'brazo_der': {'celda': 98}, 'cabeza': {'celda': 98}},
     'puñetazo 2: tronco y brazo lejano de 107 (cruza por delante del pecho), cabeza de 98, brazo cercano en guardia '
     'de 98, piernas de 98'),
    ('PMTA12', 98, {'piernas': {'mover': [A + 14, 0]}}, 'vuelve a la guardia, un paso (14 px) más adelante'),
]
AVANCE_PX = 14
FPS = 12


def generar():
    hoja = rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))
    res = []
    for nombre, base, cambios, nota in POSES:
        rec = N(nombre, base, cambios)
        rec['nota_pose'] = nota
        escribir_json(MZ.ruta(nombre, 'json'), rec)
        img, _ = MZ.componer(hoja, rec)
        Image.fromarray(img).save(MZ.ruta(nombre, 'png'))
        res.append((nombre, img))
    return res


if __name__ == '__main__':
    print([n for n, _ in generar()])
