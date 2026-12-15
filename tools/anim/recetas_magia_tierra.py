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


# (nombre, celda base, cambios, nota)
POSES = [
    ('PMTA1', 98, {}, 'guardia 98 (estado base)'),
    ('PMTA2', 98, con({'piernas': {'celda': 91}}, ARRIBA), 'sube la rodilla del pie de delante (piernas de 91); brazos arriba'),
    ('PMTA3', 98, con({'piernas': {'celda': 81}}, ABAJO), 'pisotón 1: piernas abiertas y bajas de 81; brazos empujan abajo'),
    ('PMTA4', 98, {'piernas': {'celda': 86}}, 'se levanta (piernas de 86)'),
    ('PMTA5', 98, con({'piernas': {'celda': 101, 'espejo': True}}, ARRIBA), 'sube la rodilla del otro pie (piernas de 101 en espejo); brazos arriba'),
    ('PMTA6', 98, con({'piernas': {'celda': 81}}, ABAJO), 'pisotón 2 (piernas de 81); brazos abajo'),
    ('PMTA7', 98, {'brazo_der': {'girar': 15}}, 'carga el brazo cercano'),
    ('PMTA8', 98, {'brazo_der': {'celda': 87}}, 'puñetazo 1: brazo cercano estirado de 87'),
    ('PMTA9', 98, {}, 'recoge el brazo (guardia 98)'),
    ('PMTA10', 107, {'piernas': {'celda': 98}, 'brazo_der': {'celda': 98}}, 'puñetazo 2: tronco, cabeza y brazo lejano de 107 (cruza por delante del pecho), brazo cercano en guardia de 98, piernas de 98'),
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
