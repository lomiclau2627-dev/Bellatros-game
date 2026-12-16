#!/usr/bin/env python3
"""MAGIA con poses por partes de las celdas de Lomi (su norma del 13/12): tronco y brazos de una celda,
piernas siempre de su guardia 98. El foco (esfera) flota junto al puño delantero; el efecto del elemento lo
pone el juego. No se dibuja ningún brazo.
  python3 tools/anim/recetas_magia.py"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

PIERNAS = 98
PUNOS = {98: (49, 41), 60: (51, 42), 107: (50, 40), 116: (48, 45), 108: (47, 34), 85: (46, 41)}


def t(celda, inc=0, aj=(0, 0)):
    s = {'partes': True, 'arriba': celda, 'piernas': PIERNAS, 'agarre': list(PUNOS[celda])}
    if inc:
        s['inclinar'] = inc
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    return s


BASE = {'familia': 'magia', 'empunadura': 'foco', 'arma_piloto': 'foco_arcano', 'fps': 24, '_version': 1,
        '_poses': 'Poses por partes de las celdas de Lomi; piernas siempre de la 98; foco junto al puño delantero.'}
RECETAS = {
    'MAG-01': dict(anim='mag_guardia', nombre='Guardia mágica', accion='guardia', bucle=True, fps=8, impacto=[],
                   cancelable_desde=0, efectos=[], desplazamiento_real_px={}, dano_mult=0, empuje=0, claves=[
        {'f': 0, 'cuerpo': t(98), 'arma': {'angulo': 70}, 'nota': 'guardia: tu celda 98, el foco sobre el puño'},
        {'f': 4, 'cuerpo': t(98, aj=(0, 1)), 'arma': {'angulo': 80}, 'nota': 'respira; el foco sube'},
        {'f': 8, 'cuerpo': t(98), 'arma': {'angulo': 70}}]),
    'MAG-03': dict(anim='mag_lanzar_1', nombre='Lanzar con una mano', accion='ataque_1', bucle=False, impacto=[4],
                   cancelable_desde=7, efectos=[{'f': 4, 'tipo': 'proyectil_elemento'}], desplazamiento_real_px={'4': 2},
                   dano_mult=1.0, empuje=30, claves=[
        {'f': 0, 'cuerpo': t(98), 'arma': {'angulo': 70}},
        {'f': 2, 'cuerpo': t(98, inc=-2), 'arma': {'angulo': 90}, 'nota': 'concentra, tronco atrás'},
        {'f': 4, 'cuerpo': t(60, inc=2), 'arma': {'angulo': 0}, 'nota': 'lanza: el brazo se estira (tronco 60)'},
        {'f': 6, 'cuerpo': t(60, inc=2), 'arma': {'angulo': 0}},
        {'f': 8, 'cuerpo': t(98), 'arma': {'angulo': 70}}]),
    'MAG-04': dict(anim='mag_lanzar_2', nombre='Lanzar con las dos manos', accion='ataque_2', bucle=False, impacto=[5],
                   cancelable_desde=8, efectos=[{'f': 5, 'tipo': 'proyectil_elemento_grande'}], desplazamiento_real_px={'5': 3},
                   dano_mult=1.4, empuje=60, claves=[
        {'f': 0, 'cuerpo': t(98), 'arma': {'angulo': 70}},
        {'f': 2, 'cuerpo': t(116, inc=-2), 'arma': {'angulo': 20}, 'nota': 'junta las manos ante el pecho (tronco 116)'},
        {'f': 4, 'cuerpo': t(116, inc=-2), 'arma': {'angulo': 20}, 'nota': 'carga'},
        {'f': 5, 'cuerpo': t(107, inc=3), 'arma': {'angulo': 0}, 'nota': 'lanza con los dos brazos estirados (tronco 107)'},
        {'f': 7, 'cuerpo': t(107, inc=3), 'arma': {'angulo': 0}},
        {'f': 9, 'cuerpo': t(98), 'arma': {'angulo': 70}}]),
    'MAG-05': dict(anim='mag_invocar', nombre='Invocar en alto', accion='ataque_3', bucle=False, impacto=[4, 5],
                   cancelable_desde=8, efectos=[{'f': 4, 'tipo': 'invocacion_elemento'}], desplazamiento_real_px={},
                   dano_mult=1.6, empuje=40, claves=[
        {'f': 0, 'cuerpo': t(98), 'arma': {'angulo': 70}},
        {'f': 2, 'cuerpo': t(108, inc=-1), 'arma': {'angulo': 90}, 'nota': 'alza el brazo con el foco (tronco 108)'},
        {'f': 5, 'cuerpo': t(108, inc=-1), 'arma': {'angulo': 90}},
        {'f': 8, 'cuerpo': t(98), 'arma': {'angulo': 70}}]),
    'MAG-06': dict(anim='mag_escudo', nombre='Escudo mágico', accion='bloqueo', bucle=False, impacto=[2, 3, 4, 5, 6],
                   cancelable_desde=7, efectos=[{'f': 2, 'tipo': 'barrera_elemento'}], desplazamiento_real_px={}, dano_mult=0,
                   empuje=40, claves=[
        {'f': 0, 'cuerpo': t(98), 'arma': {'angulo': 70}},
        {'f': 2, 'cuerpo': t(85, inc=-1), 'arma': {'angulo': 10}, 'nota': 'se cubre con los puños delante de la cara (tronco 85)'},
        {'f': 6, 'cuerpo': t(85, inc=-1), 'arma': {'angulo': 10}},
        {'f': 8, 'cuerpo': t(98), 'arma': {'angulo': 70}}]),
}


def escribir():
    for rid, r in RECETAS.items():
        json.dump(dict(BASE, id=rid, base_id=rid, **r), open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'),
                  ensure_ascii=False, indent=1)
        print(rid)


if __name__ == '__main__':
    escribir()
