#!/usr/bin/env python3
"""Familia HACHA a dos manos: reutiliza las poses por partes de la espada a dos manos (norma de Lomi del 13/12),
mismos tiempos, con el hacha de guerra (armas.py tipo hacha). La biblioteca de poses se comparte entre familias.
  python3 tools/anim/recetas_hacha.py"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

DE = {'HAC-01': ('ESP-01-2M', 'hac_guardia', 'Guardia con hacha', 'guardia'),
      'HAC-03': ('ESP-03-2M', 'hac_tajo_h', 'Tajo horizontal con hacha', 'ataque_1'),
      'HAC-04': ('ESP-04-2M', 'hac_golpe_v', 'Hachazo de arriba abajo', 'ataque_2'),
      'HAC-06': ('ESP-06-2M', 'hac_bloqueo', 'Bloqueo con el asta', 'bloqueo')}


def escribir():
    for rid, (origen, anim, nombre, accion) in DE.items():
        r = json.load(open(os.path.join(PROD, 'recetas', f'{origen}.json')))
        r.update(id=rid, base_id=rid, familia='hacha', arma_piloto='hacha_guerra', anim=anim, nombre=nombre, accion=accion,
                 _version=1, _poses=f'Mismas poses por partes que {origen} (celdas de Lomi), con el hacha.')
        if accion != 'guardia' and accion != 'bloqueo':
            r['dano_mult'] = round(r.get('dano_mult', 1) * 1.15, 2)
        json.dump(r, open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'), ensure_ascii=False, indent=1)
        print(rid)


if __name__ == '__main__':
    escribir()
