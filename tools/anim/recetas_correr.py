#!/usr/bin/env python3
"""Correr con cada arma (Lomi 15/12).
- Las piernas, el tronco, los brazos y la cabeza son sus celdas del ciclo de carrera (54-59) tal cual: los brazos
  van en movimiento, no en la pose de guardia (Lomi: «mientras andan… las armas guardadas en la espalda, cintura…
  o en las manos en movimiento, no en la misma pose que la guardia»).
- El arma va GUARDADA: a la espalda (espada a dos manos, hacha, lanza, arco, escudo) o al cinto (dagas, espada de
  espada y escudo). Se sujeta a un punto del cuerpo que se calcula en cada celda (hombro de atrás, cadera), así sube y
  baja con el ciclo; el ángulo se retrasa un poco respecto al cuerpo para que se note la inercia (el auditor).
- Las celdas 54-59 son de CARRERA (el auditor 15/12); para caminar hacen falta otras piernas.
  python3 tools/anim/recetas_correr.py"""
import copy, json, os, sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

CICLO = [54, 55, 56, 57, 58, 59]


def _hoja():
    from producir import rgba
    return rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))


def anclas(cn, hoja=None):
    """Puntos del cuerpo en la celda: 'espalda' (entre los omóplatos, pegado al contorno de atrás), 'cadera'
    (delante de la cintura) y 'coronilla' (y de lo más alto)."""
    import trasplante as T
    from producir import celda
    c = celda(hoja if hoja is not None else _hoja(), cn)
    a = c[..., 3] > 0
    top = int(np.where(a.any(1))[0][0])
    # nuca: el punto más a la izquierda (atrás) de la cabeza, unas filas por encima de la barbilla
    yh = top + 8
    xs = np.where(a[yh])[0]
    nuca = int(xs.min())
    ye = top + 16  # entre los omóplatos: bajo la cabeza
    xs = np.where(a[ye, nuca - 2:nuca + 12])[0]
    xe = nuca - 2 + (int(xs.min()) if len(xs) else 4) + 2
    yc, xc = T.cintura(c)
    xs = np.where(a[yc])[0]
    return {'espalda': [xe, ye], 'cadera': [int(round(xc)), int(yc) + 1], 'coronilla': top,
            'cadera_atras': [int(xs.min()) + 2, int(yc) + 1]}


# por familia: (receta de la guardia aprobada de la que se copia el arma, anim, nombre, familia, colocación)
# colocación: lista de (arma 'arma'|'arma2', ancla, desplazamiento [dx, dy], ángulo, capa 'delante'|'detras')
DE = {
    'DAG-07': ('DAG-01', 'dag_correr', 'Correr con dagas', 'dagas',
               [('arma', 'cadera', [1, 0], -160, 'delante'), ('arma2', 'cadera_atras', [1, 0], -165, 'detras')]),
    'ESP-07-2M': ('ESP-01-2M', 'esp2m_correr', 'Correr con espada a dos manos', 'espada',
                  [('arma', 'espalda', [-1, -9], -122, 'detras')]),
    'ESC-07': ('ESC-01', 'esc_correr', 'Correr con espada y escudo', 'espada',
               [('arma', 'cadera', [0, 0], -165, 'delante'), ('arma2', 'espalda', [-6, 4], {'angulo': 0, 'ancho': 5.5}, 'detras')]),
    'LAN-07': ('LAN-01', 'lan_correr', 'Correr con lanza', 'lanza',
               [('arma', 'espalda', [0, 0], 140, 'detras')]),
    'HAC-07': ('HAC-01', 'hac_correr', 'Correr con hacha', 'hacha',
               [('arma', 'espalda', [0, 2], 118, 'detras')]),
    'ARC-07': ('ARC-01', 'arc_correr', 'Correr con arco', 'arco',
               [('arma', 'espalda', [-6, 3], 20, 'detras')]),
}
INERCIA = 2.0  # grados por píxel que sube o baja el cuerpo respecto al fotograma anterior (el arma se queda atrás)


def receta(rid):
    origen, anim, nombre, familia, coloca = DE[rid]
    g = json.load(open(os.path.join(PROD, 'recetas', f'{origen}.json')))
    hoja = _hoja()
    an = [anclas(cn, hoja) for cn in CICLO]
    claves = []
    for i, cn in enumerate(CICLO):
        a = an[i]
        dy = a['coronilla'] - an[i - 1]['coronilla']  # i-1 = -1: el ciclo es un bucle
        cuerpo = {'partes': True, 'arriba': cn, 'piernas': cn}
        k = {'f': i, 'guardada': True}
        for arma, ancla, d, ang, capa in coloca:
            pt = [a[ancla][0] + d[0], a[ancla][1] + d[1]]
            ori = dict(ang) if isinstance(ang, dict) else {'angulo': ang}
            ori['angulo'] = round(ori['angulo'] - INERCIA * dy, 1)
            if arma == 'arma':
                cuerpo['agarre'] = pt
                k['arma'] = ori
                k['capa'] = capa
            else:
                cuerpo['agarre2'] = pt
                k['arma2'] = ori
                k['capa2'] = capa
        k['cuerpo'] = cuerpo
        k['nota'] = f'tu celda {cn} entera; arma guardada'
        claves.append(k)
    r = copy.deepcopy(g)
    r.update(id=rid, base_id=rid if rid != 'ESP-07-2M' else 'ESP-07', anim=anim, nombre=nombre, accion='correr',
             bucle=True, fps=15, impacto=[], cancelable_desde=0, efectos=[], desplazamiento_real_px={},
             dano_mult=0, empuje=0, claves=claves, _version=3,
             _poses='Lomi 15/12: sus celdas de carrera 54-59 enteras (brazos en movimiento) y el arma guardada.')
    for x in ('hitbox', 'estela_recta', 'estela_ancho', 'estela_extra'):
        r.pop(x, None)
    return r


def escribir():
    fam = json.load(open(os.path.join(PROD, 'datos', 'familias.json')))
    for rid, v in DE.items():
        r = receta(rid)
        json.dump(r, open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'), ensure_ascii=False, indent=1)
        anims = fam[v[3]]['animaciones']
        clave = r['base_id']
        if clave not in anims:
            anims[clave] = {'id': v[1], 'nombre': v[2], 'accion': 'correr', 'bucle': True}
        print(rid)
    json.dump(fam, open(os.path.join(PROD, 'datos', 'familias.json'), 'w'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    escribir()
