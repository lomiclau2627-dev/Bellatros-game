#!/usr/bin/env python3
"""Recetas de espada a dos manos con poses POR PARTES de las celdas de Lomi (norma suya desde el 13/12):
tronco y brazos de una celda, piernas de otra (siempre la 116, para que los pies no salten); los brazos solo
se giran desde el hombro con RotSprite. No se dibuja ningún brazo.
Las versiones anteriores (brazos dibujados) quedan en produccion_anim/recetas/historial/.
  python3 tools/anim/recetas_partes.py   # reescribe ESP-01/03/05/06-2M (la 04 ya está hecha así)"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

# polígonos de los brazos (en su celda) y su hombro
P116 = [[25, 43], [31, 43], [33, 44], [41, 44], [42, 40], [47, 39], [54, 43], [54, 50], [44, 51], [25, 50]]
P113 = [[30, 44], [35, 44], [37, 45], [42, 43], [45, 41], [51, 41], [52, 52], [44, 52], [36, 52], [30, 51]]
P107 = [[24, 39], [29, 39], [32, 40], [37, 40], [40, 37], [54, 37], [54, 46], [40, 46], [30, 46], [24, 46]]
P85 = [[27, 40], [33, 41], [41, 43], [43, 36], [51, 36], [51, 46], [40, 47], [28, 47]]
PIERNAS = 116


def t116(g=0, inc=0, aj=(0, 0)):
    d = {'partes': True, 'arriba': 116, 'piernas': PIERNAS, 'agarre': [48, 45], 'manos': [43, 41, 53, 48]}
    if g:
        d['brazos'] = {'poli': P116, 'pivote': [29, 46], 'grados': g}
    if inc:
        d['inclinar'] = inc
    if aj != (0, 0):
        d['ajuste'] = list(aj)
    return d


def t113(g=0, inc=0, aj=(0, 0)):
    d = {'partes': True, 'arriba': 113, 'piernas': PIERNAS, 'agarre': [48, 47], 'manos': [43, 43, 53, 51]}
    if g:
        d['brazos'] = {'poli': P113, 'pivote': [33, 47], 'grados': g}
    if inc:
        d['inclinar'] = inc
    if aj != (0, 0):
        d['ajuste'] = list(aj)
    return d


def t107(g=0, inc=0, aj=(0, 0)):
    d = {'partes': True, 'arriba': 107, 'piernas': PIERNAS, 'agarre': [48, 40], 'manos': [42, 37, 53, 44]}
    if g:
        d['brazos'] = {'poli': P107, 'pivote': [28, 42], 'grados': g}
    if inc:
        d['inclinar'] = inc
    if aj != (0, 0):
        d['ajuste'] = list(aj)
    return d


def t85(g=0, inc=0, aj=(0, 0)):
    d = {'partes': True, 'arriba': 85, 'piernas': PIERNAS, 'agarre': [47, 40], 'manos': [44, 37, 50, 44]}
    if g:
        d['brazos'] = {'poli': P85, 'pivote': [33, 45], 'grados': g}
    if inc:
        d['inclinar'] = inc
    if aj != (0, 0):
        d['ajuste'] = list(aj)
    return d


P107G = [[29, 41], [33, 40], [37, 40], [40, 37], [54, 37], [54, 46], [40, 46], [30, 46], [29, 46]]


def guardia(g=-42, aj=(0, 0)):
    """Guardia baja (Lomi 14/12): brazos de 107 girados desde el hombro delantero; el polígono deja fuera
    la cabeza y el hombro de atrás, que se quedan como en tu celda."""
    d = dict(t107(0, 0, aj), agarre=[48, 41])
    d['brazos'] = {'poli': P107G, 'pivote': [31, 43], 'grados': g}
    return d


GUARDIA = guardia()  # Lomi 14/12: brazos rectos 45° hacia abajo (brazos de 107 girados -40°)
AG = 10  # la hoja apunta al frente: más abajo se sale del lienzo
NOTA = ('Método de Lomi (13/12): poses por partes de sus celdas (tronco y brazos de una, piernas de la 116); '
        'los brazos solo se giran desde el hombro. Versión anterior en recetas/historial/.')

CLAVES = {
    'ESP-01-2M': [
        {'f': 0, 'cuerpo': GUARDIA, 'arma': {'angulo': AG}, 'nota': 'guardia baja: tronco 107, brazos -40°'},
        {'f': 4, 'cuerpo': guardia(-40, (0, 1)), 'arma': {'angulo': AG + 2}, 'nota': 'respira: el tronco baja 1 px'},
        {'f': 8, 'cuerpo': GUARDIA, 'arma': {'angulo': AG}, 'nota': 'vuelve'},
    ],
    'ESP-03-2M': [
        {'f': 0, 'cuerpo': GUARDIA, 'arma': {'angulo': AG}, 'nota': 'guardia'},
        {'f': 1, 'cuerpo': t85(), 'arma': {'angulo': 110}, 'barrido_desde': {'angulo': AG}, 'nota': 'sube la espada (tronco 85)'},
        {'f': 2, 'cuerpo': t85(15, -2), 'arma': {'angulo': 160}, 'capa': 'detras', 'barrido_desde': {'angulo': 110},
         'nota': 'armado: espada atrás por encima del hombro (85, brazos +15°, tronco atrás)'},
        {'f': 4, 'cuerpo': t85(15, -2), 'arma': {'angulo': 166}, 'capa': 'detras', 'nota': 'carga'},
        {'f': 5, 'cuerpo': t116(0, 1), 'arma': {'plano': 130}, 'barrido_desde': {'plano': 175}, 'nota': 'tajo: viene hacia la cámara (116)'},
        {'f': 6, 'cuerpo': t116(-4, 2), 'arma': {'plano': 60}, 'barrido_desde': {'plano': 130}},
        {'f': 7, 'cuerpo': t107(0, 2), 'arma': {'plano': 0}, 'barrido_desde': {'plano': 60}, 'nota': 'impacto: brazos extendidos (107)'},
        {'f': 8, 'cuerpo': t107(0, 2), 'arma': {'plano': -20}, 'barrido_desde': {'plano': 10}},
        {'f': 9, 'cuerpo': t113(0, 1), 'arma': {'plano': -50}, 'capa': 'detras', 'barrido_desde': {'plano': -20},
         'nota': 'seguimiento: la hoja se va atrás (113)'},
        {'f': 11, 'cuerpo': t113(0, 1), 'arma': {'plano': -70}, 'capa': 'detras'},
        {'f': 12, 'cuerpo': t113(), 'arma': {'angulo': 10}, 'nota': 'recupera'},
        {'f': 14, 'cuerpo': GUARDIA, 'arma': {'angulo': AG}, 'nota': 'guardia'},
    ],
    'ESP-05-2M': [
        {'f': 0, 'cuerpo': GUARDIA, 'arma': {'angulo': AG}, 'nota': 'guardia'},
        {'f': 2, 'cuerpo': t116(-12, -2), 'arma': {'angulo': 0}, 'capa': 'detras',
         'nota': 'recoge la espada hacia la cadera, tronco atrás (116, brazos -12°)'},
        {'f': 4, 'cuerpo': t116(-14, -3), 'arma': {'angulo': 0}, 'capa': 'detras', 'nota': 'carga'},
        {'f': 5, 'cuerpo': t107(-4, 1), 'arma': {'angulo': 0}, 'estela_recta': 16, 'nota': 'sale del cuerpo (107)'},
        {'f': 6, 'cuerpo': t107(-4, 4), 'arma': {'angulo': 0}, 'estela_recta': 18,
         'nota': 'estocada: brazos de 107 extendidos y el tronco muy adelante'},
        {'f': 7, 'cuerpo': t107(-4, 4), 'arma': {'angulo': 0}, 'estela_recta': 10},
        {'f': 9, 'cuerpo': t107(-4, 3), 'arma': {'angulo': 0}},
        {'f': 10, 'cuerpo': t113(), 'arma': {'angulo': 15}, 'nota': 'recupera'},
        {'f': 12, 'cuerpo': GUARDIA, 'arma': {'angulo': AG}},
    ],
    'ESP-06-2M': [
        {'f': 0, 'cuerpo': GUARDIA, 'arma': {'angulo': AG}},
        {'f': 2, 'cuerpo': t85(), 'arma': {'angulo': 95}, 'barrido_desde': {'angulo': AG},
         'nota': 'hoja vertical delante de la cara: para el golpe (tronco 85)'},
        {'f': 7, 'cuerpo': t85(), 'arma': {'angulo': 95}, 'nota': 'mantiene'},
        {'f': 8, 'cuerpo': t116(0), 'arma': {'angulo': 50}},
        {'f': 10, 'cuerpo': GUARDIA, 'arma': {'angulo': AG}},
    ],
}


def escribir():
    for rid, claves in CLAVES.items():
        p = os.path.join(PROD, 'recetas', f'{rid}.json')
        r = json.load(open(p))
        r['claves'] = claves
        r['_version'] = max(4, r.get('_version', 3) + 1)
        r['_poses'] = NOTA
        json.dump(r, open(p, 'w'), ensure_ascii=False, indent=1)
        print(rid, 'v', r['_version'])


if __name__ == '__main__':
    escribir()
