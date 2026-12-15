#!/usr/bin/env python3
"""Correr con cada arma (Lomi 15/12; el auditor: las celdas 54-59 son su ciclo de CARRERA, no de caminar): de cintura para arriba la guardia APROBADA de la familia (con su arma y sus
capas), y las piernas del ciclo de carrera de su hoja (celdas 54-59), una por fotograma. Piezas de celdas distintas,
sin dibujar nada.
  python3 tools/anim/recetas_correr.py"""
import copy, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

PIERNAS = [54, 55, 56, 57, 58, 59]
# id nuevo: (guardia de la que sale, anim, nombre, familia)
DE = {'DAG-07': None,  # las dagas van en recetas_dagas.py
      'ESP-07-2M': ('ESP-01-2M', 'esp2m_correr', 'Correr con espada a dos manos', 'espada'),
      'ESC-07': ('ESC-01', 'esc_correr', 'Correr con espada y escudo', 'espada'),
      'LAN-07': ('LAN-01', 'lan_correr', 'Correr con lanza', 'lanza'),
      'HAC-07': ('HAC-01', 'hac_correr', 'Correr con hacha', 'hacha'),
      'ARC-07': ('ARC-01', 'arc_correr', 'Correr con arco', 'arco')}


INCLINAR_EXTRA = 2  # el auditor: en sus celdas de carrera el tronco va 2-4 px más adelantado que en la guardia


def _top(c):
    import numpy as np
    return int(np.where((c[..., 3] > 0).any(1))[0][0])


def cuerpos_correr(cuerpo):
    """Un cuerpo por fotograma: la guardia con las piernas 54-59, el tronco algo más inclinado y la coronilla a la
    altura que marca el ciclo de Lomi (misma distancia a su coronilla en todos los fotogramas, sin sacudidas extra)."""
    import trasplante as T
    from producir import celda, rgba
    hoja = rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))
    out, k = [], None
    for cn in PIERNAS:
        c = copy.deepcopy(cuerpo)
        c['piernas'] = cn
        c['inclinar'] = c.get('inclinar', 0) + INCLINAR_EXTRA
        aj = list(c.get('ajuste', [0, 0]))
        p, _, _ = T.pose_partes(hoja, c)
        objetivo = _top(celda(hoja, cn))
        if k is None:
            k = _top(p) - objetivo  # la distancia del primer fotograma se mantiene en todos
        dy = objetivo + k - _top(p)
        if dy:
            c['ajuste'] = [aj[0], aj[1] + dy]
        out.append(c)
    return out


def receta(rid):
    origen, anim, nombre, familia = DE[rid]
    g = json.load(open(os.path.join(PROD, 'recetas', f'{origen}.json')))
    r = copy.deepcopy(g)
    k0 = sorted(g['claves'], key=lambda k: k['f'])[0]
    claves = []
    for i, (cn, cu) in enumerate(zip(PIERNAS, cuerpos_correr(k0['cuerpo']))):
        k = copy.deepcopy(k0)
        k['f'] = i
        k['cuerpo'] = cu
        k.pop('barrido_desde', None)
        k['nota'] = f'guardia de {origen} de cintura arriba, piernas de la celda {cn}'
        claves.append(k)
    r.update(id=rid, base_id=rid if rid != 'ESP-07-2M' else 'ESP-07', anim=anim, nombre=nombre, accion='correr',
             bucle=True, fps=15, impacto=[], cancelable_desde=0, efectos=[], desplazamiento_real_px={},
             dano_mult=0, empuje=0, claves=claves, _version=1,
             _poses=f'Lomi 15/12: guardia aprobada {origen} de cintura arriba + piernas del ciclo de carrera 54-59.')
    for x in ('hitbox', 'estela_recta', 'estela_ancho', 'estela_extra'):
        r.pop(x, None)
    return r


def escribir():
    fam = json.load(open(os.path.join(PROD, 'datos', 'familias.json')))
    for rid, v in DE.items():
        if v is None:
            continue
        r = receta(rid)
        json.dump(r, open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'), ensure_ascii=False, indent=1)
        anims = fam[v[3]]['animaciones']
        clave = r['base_id']
        if clave not in anims:
            nuevo = {}
            for k, a in anims.items():
                nuevo[k] = a
                if k == v[0].replace('-2M', ''):
                    nuevo[clave] = {'id': v[1], 'nombre': v[2], 'accion': 'correr', 'bucle': True}
            if clave not in nuevo:
                nuevo[clave] = {'id': v[1], 'nombre': v[2], 'accion': 'correr', 'bucle': True}
            fam[v[3]]['animaciones'] = nuevo
        print(rid)
    json.dump(fam, open(os.path.join(PROD, 'datos', 'familias.json'), 'w'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    escribir()
