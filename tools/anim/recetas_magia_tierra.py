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


# (nombre, celda base, cambios, nota). v2 (auditor 15/12): sin espejos; el pie de apoyo no se mueve entre un
# fotograma y el siguiente (se desplazan las piernas, y con ellas todo el cuerpo, para que ese pie quede en su x).
POSES = [
    ('PMTA1', 98, {}, 'guardia 98 (estado base); pie izq. x23, der. x43'),
    ('PMTA2', 98, con({'piernas': {'celda': 91, 'mover': [-6, 0]}}, ARRIBA),
     'sube la rodilla del pie de delante (piernas de 91); apoya el izq. en x23; brazos arriba'),
    ('PMTA3', 98, con({'piernas': {'celda': 81, 'mover': [-4, 0]}}, ABAJO),
     'pisotón 1 (piernas abiertas y bajas de 81): el pie der. cae en x40; el izq. sigue en x23; brazos empujan abajo'),
    ('PMTA4', 98, {'piernas': {'celda': 86, 'mover': [-2, 0]}}, 'se levanta (piernas de 86); izq. x23, der. x43'),
    ('PMTA5', 98, con({'piernas': {'celda': 91, 'mover': [-6, 0]}}, ARRIBA),
     'vuelve a subir la rodilla del mismo pie (Lomi 15/12: los dos pisotones con el mismo pie; piernas de 91); '
     'apoya el izq. en x23; brazos arriba'),
    ('PMTA6', 98, {'piernas': {'celda': 81, 'mover': [-4, 0]}, 'tronco': {'mover': [1, 1]}, 'brazo_der': {'girar': -15}},
     'pisotón 2 (piernas de 81): el der. cae otra vez en x40, el izq. sigue en x23; el peso va adelante y abajo '
     '(tronco +1,+1) y solo baja el brazo cercano, distinto del pisotón 1'),
    ('PMTA7', 98, {'brazo_der': {'girar': 15}}, 'carga el brazo cercano (guardia 98)'),
    ('PMTA8', 98, {'brazo_der': {'celda': 107}, 'tronco': {'mover': [2, 0]}},
     'puñetazo 1: brazo cercano estirado de 107 y el tronco 2 px adelante'),
    ('PMTA9', 98, {}, 'recoge el brazo (guardia 98)'),
    ('PMTA10', 107, {'piernas': {'celda': 98}, 'brazo_der': {'celda': 98}, 'cabeza': {'celda': 98}},
     'puñetazo 2: tronco y brazo lejano de 107 (cruza por delante del pecho), cabeza de 98 (la coronilla sube 2 px), '
     'brazo cercano en guardia de 98, piernas de 98'),
    ('PMTA11', 98, {}, 'vuelve a la guardia'),
]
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
