#!/usr/bin/env python3
"""Familia ARCO con poses por partes de las celdas de Lomi (su norma del 13/12): tronco y brazos de una celda,
piernas siempre de su guardia 98. El arco va en el puño delantero; al tensar, la cuerda llega al puño de atrás
de esa misma celda (agarre2). No se dibuja ningún brazo.
  python3 tools/anim/recetas_arco.py"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

PIERNAS = 98
PUNOS = {98: ((49, 41), (21, 47)), 60: ((51, 42), (20, 37)), 87: ((51, 44), (19, 51)), 107: ((50, 40), (45, 41))}


def t(celda, inc=0, aj=(0, 0)):
    d, b = PUNOS[celda]
    s = {'partes': True, 'arriba': celda, 'piernas': PIERNAS, 'agarre': list(d), 'agarre2': list(b)}
    if inc:
        s['inclinar'] = inc
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    return s


BASE = {'familia': 'arco', 'empunadura': 'dos_manos', 'arma_piloto': 'arco', 'fps': 24, '_version': 1,
        '_poses': 'Poses por partes de las celdas de Lomi; piernas siempre de la 98; la cuerda llega a su puño de atrás.'}
RECETAS = {
    'ARC-01': dict(anim='arc_guardia', nombre='Guardia con arco', accion='guardia', bucle=True, fps=8, impacto=[],
                   cancelable_desde=0, efectos=[], desplazamiento_real_px={}, dano_mult=0, empuje=0, claves=[
        {'f': 0, 'cuerpo': t(98), 'arma': {'angulo': 10}, 'nota': 'guardia: tu celda 98, arco en el puño delantero'},
        {'f': 4, 'cuerpo': t(98, aj=(0, 1)), 'arma': {'angulo': 6}, 'nota': 'respira'},
        {'f': 8, 'cuerpo': t(98), 'arma': {'angulo': 10}}]),
    'ARC-03': dict(anim='arc_disparo', nombre='Tensar y disparar', accion='ataque_1', bucle=False, impacto=[7],
                   cancelable_desde=9, efectos=[{'f': 7, 'tipo': 'flecha'}], desplazamiento_real_px={}, dano_mult=1.0,
                   empuje=30, claves=[
        {'f': 0, 'cuerpo': t(98), 'arma': {'angulo': 10}},
        {'f': 2, 'cuerpo': t(87), 'arma': {'angulo': 0}, 'tensa': True, 'nota': 'monta la flecha (tronco 87)'},
        {'f': 4, 'cuerpo': t(60, inc=-1), 'arma': {'angulo': 0}, 'tensa': True,
         'nota': 'tensa del todo: la mano de atrás de tu celda 60 tira de la cuerda'},
        {'f': 6, 'cuerpo': t(60, inc=-1), 'arma': {'angulo': 0}, 'tensa': True},
        {'f': 7, 'cuerpo': t(60, inc=1), 'arma': {'angulo': 2}, 'nota': 'suelta: la flecha sale'},
        {'f': 9, 'cuerpo': t(60), 'arma': {'angulo': 4}},
        {'f': 11, 'cuerpo': t(98), 'arma': {'angulo': 10}}]),
    'ARC-04': dict(anim='arc_disparo_rapido', nombre='Disparo rápido', accion='ataque_2', bucle=False, impacto=[4],
                   cancelable_desde=6, efectos=[{'f': 4, 'tipo': 'flecha'}], desplazamiento_real_px={}, dano_mult=0.7,
                   empuje=20, claves=[
        {'f': 0, 'cuerpo': t(98), 'arma': {'angulo': 10}},
        {'f': 2, 'cuerpo': t(87), 'arma': {'angulo': 0}, 'tensa': True,
         'nota': 'Lomi 14/12: el disparo rápido es la primera parte del tensado (tronco 87, como ARC-03)'},
        {'f': 3, 'cuerpo': t(87), 'arma': {'angulo': 0}, 'tensa': True},
        {'f': 4, 'cuerpo': t(87, inc=1), 'arma': {'angulo': 2}, 'nota': 'suelta sin llegar a tensar del todo'},
        {'f': 5, 'cuerpo': t(87, inc=1), 'arma': {'angulo': 4}},
        {'f': 7, 'cuerpo': t(98), 'arma': {'angulo': 10}}]),
}


def escribir():
    for rid, r in RECETAS.items():
        json.dump(dict(BASE, id=rid, base_id=rid, **r), open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'),
                  ensure_ascii=False, indent=1)
        print(rid)


if __name__ == '__main__':
    escribir()
