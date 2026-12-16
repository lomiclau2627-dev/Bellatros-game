#!/usr/bin/env python3
"""Animaciones con las poses que Lomi hace en el «Mezclador de poses» (su norma del 15/12 19:05: las poses nuevas
salen del Mezclador y pasan por el auditor). La pose es su PNG tal cual (tools/anim/mezclador.py lo repite píxel a
píxel); aquí solo se pone el arma en sus manos.
  python3 tools/anim/recetas_mezcla.py"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD


def m(nombre, agarre, agarre2=None, punos=None):
    s = {'mezcla': nombre, 'agarre': list(agarre)}
    if agarre2:
        s['agarre2'] = list(agarre2)
    if punos:
        s['punos'] = [list(p) for p in punos]
    return s


# PDB = Pose Dagas Base (Lomi): manos juntas delante del vientre; la lejana (brazo de su celda 87) por encima.
PDB = m('PDB', (43, 53), (45, 48))
DAGAS_PDB = {'capa2': 'delante'}

PENDIENTE = {  # guardia PDB: con las manos una encima de otra las hojas salen en Λ, no en X (por revisar)
    'DAG-01M': {
        'familia': 'dagas', 'empunadura': 'doble', 'arma_piloto': 'daga', 'fps': 8, '_version': 1,
        '_poses': 'Pose PDB de Lomi (Mezclador) tal cual; solo se añaden las dagas.',
        'id': 'DAG-01M', 'base_id': 'DAG-01', 'anim': 'dag_guardia_pdb', 'nombre': 'Guardia con dagas (PDB de Lomi)',
        'accion': 'guardia', 'bucle': True, 'impacto': [], 'cancelable_desde': 0, 'efectos': [],
        'desplazamiento_real_px': {}, 'dano_mult': 0, 'empuje': 0,
        'claves': [
            dict({'f': 0, 'cuerpo': PDB, 'arma': {'angulo': -130, 'escorzo': 1.0}, 'arma2': {'angulo': -50, 'escorzo': 1.0},
                  'nota': 'PDB de Lomi; dagas en X bajo las manos'}, **DAGAS_PDB),
            dict({'f': 4, 'cuerpo': PDB, 'arma': {'angulo': -127, 'escorzo': 1.0}, 'arma2': {'angulo': -53, 'escorzo': 1.0},
                  'nota': 'respira: las hojas se mueven 3°'}, **DAGAS_PDB),
            dict({'f': 7, 'cuerpo': PDB, 'arma': {'angulo': -130, 'escorzo': 1.0}, 'arma2': {'angulo': -50, 'escorzo': 1.0}},
                 **DAGAS_PDB)],
    },
}

if __name__ == '__main__':
    fam_r = os.path.join(PROD, 'datos', 'familias.json')
    fam = json.load(open(fam_r))
    for rid, r in {}.items():  # nada activo todavía
        json.dump(r, open(os.path.join(PROD, 'recetas', rid + '.json'), 'w'), ensure_ascii=False, indent=1)
        anims = fam[r['familia']]['animaciones']
        anims[rid] = {'id': r['anim'], 'nombre': r['nombre'], 'accion': r['accion'], 'bucle': r['bucle']}
    json.dump(fam, open(fam_r, 'w'), ensure_ascii=False, indent=1)
    print(sorted(RECETAS))
