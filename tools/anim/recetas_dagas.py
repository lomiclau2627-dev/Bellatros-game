#!/usr/bin/env python3
"""Familia DAGAS con poses por partes de las celdas de Lomi (su norma del 13/12): el tronco y los brazos de una
celda suya y siempre las piernas de su guardia 98 (así los pies no saltan). Una daga en cada mano; la de atrás
solo se ve donde no tapa el cuerpo. No se dibuja ningún brazo.
  python3 tools/anim/recetas_dagas.py"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

PIERNAS = 98
# puños de cada celda (detectados con producir.buscar_agarre y revisados a ojo)
PUNOS = {98: ((49, 41), (21, 47)), 60: ((51, 42), (20, 37)),
         110: ((46, 49), (25, 50)), 89: ((51, 35), (19, 48)), 63: ((50, 47), None),
         87: ((51, 44), (19, 51)), 107: ((50, 40), (45, 41))}


def t(celda, aj=(0, 0), inc=0):
    d, b = PUNOS[celda]
    s = {'partes': True, 'arriba': celda, 'piernas': PIERNAS, 'agarre': list(d)}
    if b:
        s['agarre2'] = list(b)
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    if inc:
        s['inclinar'] = inc
    return s


G = t(98)
BASE = {'familia': 'dagas', 'empunadura': 'doble', 'arma_piloto': 'daga', 'fps': 24, '_version': 3,
        '_poses': 'Poses por partes de las celdas de Lomi; piernas siempre de la 98. Ningún brazo dibujado.'}

RECETAS = {
    'DAG-01': dict(anim='dag_guardia', nombre='Guardia con dagas', accion='guardia', bucle=True, fps=8, impacto=[],
                   cancelable_desde=0, efectos=[], desplazamiento_real_px={}, dano_mult=0, empuje=0, claves=[
        {'f': 0, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}, 'nota': 'guardia: tu celda 98, dagas invertidas'},
        {'f': 4, 'cuerpo': t(98, (0, 1)), 'arma': {'angulo': -50}, 'arma2': {'angulo': -136}, 'nota': 'respira'},
        {'f': 8, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}}]),
    'DAG-03': dict(anim='dag_tajo_cruzado', nombre='Tajo cruzado', accion='ataque_1', bucle=False, impacto=[4, 5],
                   cancelable_desde=7, efectos=[{'f': 4, 'tipo': 'sonido_corte'}], desplazamiento_real_px={'4': 3},
                   dano_mult=1.0, empuje=40, estela_ancho=0.8, estela_extra=2.0, claves=[
        {'f': 0, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}, 'nota': 'guardia'},
        {'f': 2, 'cuerpo': t(89, inc=-1), 'arma': {'angulo': 60}, 'arma2': {'angulo': -150}, 'nota': 'arma el brazo arriba (tronco 89)'},
        {'f': 4, 'cuerpo': t(110, inc=1), 'arma': {'angulo': -15}, 'arma2': {'angulo': -165}, 'capa2': 'delante',
         'barrido_desde': {'angulo': 60}, 'nota': 'Lomi 14/12: al acabar los brazos quedan cruzados y las puntas hacia fuera'},
        {'f': 6, 'cuerpo': t(110, inc=1), 'arma': {'angulo': -20}, 'arma2': {'angulo': -160}, 'capa2': 'delante'},
        {'f': 8, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}}]),
    'DAG-04': dict(anim='dag_punalada', nombre='Puñalada', accion='ataque_2', bucle=False, impacto=[4, 5],
                   cancelable_desde=7, efectos=[{'f': 4, 'tipo': 'sonido_corte'}], desplazamiento_real_px={'4': 5},
                   dano_mult=1.1, empuje=50, estela_recta_ancho=0, claves=[
        {'f': 0, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}},
        {'f': 2, 'cuerpo': t(98, inc=-2), 'arma': {'angulo': 0}, 'arma2': {'angulo': 0}, 'nota': 'gira las dos dagas al frente y carga atrás'},
        {'f': 4, 'cuerpo': t(107, inc=2), 'arma': {'angulo': 0}, 'arma2': {'angulo': 0}, 'capa2': 'delante', 'estela_recta': 10,
         'nota': 'puñalada doble: los dos brazos estirados (tronco 107)'},
        {'f': 6, 'cuerpo': t(107, inc=2), 'arma': {'angulo': 0}, 'arma2': {'angulo': 0}, 'capa2': 'delante'},
        {'f': 8, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}}]),
    'DAG-05': dict(anim='dag_descendente', nombre='Golpe descendente', accion='ataque_3', bucle=False, impacto=[4, 5, 6],
                   cancelable_desde=8, efectos=[{'f': 4, 'tipo': 'sonido_corte'}], desplazamiento_real_px={'4': 4},
                   dano_mult=1.3, empuje=70, estela_ancho=0.8, estela_extra=2.0, claves=[
        {'f': 0, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}},
        {'f': 2, 'cuerpo': t(89, inc=-1), 'arma': {'angulo': -90}, 'arma2': {'angulo': -110},
         'nota': 'alza la daga sobre la cabeza (tronco 89)'},
        {'f': 4, 'cuerpo': t(87, inc=1), 'arma': {'angulo': -60}, 'arma2': {'angulo': -110}, 'capa2': 'delante',
         'barrido_desde': {'angulo': 60}, 'nota': 'clava hacia abajo con las dos dagas a la vista (tronco 87)'},
        {'f': 6, 'cuerpo': t(87, inc=1), 'arma': {'angulo': -65}, 'arma2': {'angulo': -115}, 'capa2': 'delante'},
        {'f': 9, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}}]),
    'DAG-06': dict(anim='dag_bloqueo', nombre='Bloqueo cruzado', accion='bloqueo', bucle=False, impacto=[2, 3, 4, 5, 6],
                   cancelable_desde=7, efectos=[{'f': 2, 'tipo': 'parada'}], desplazamiento_real_px={}, dano_mult=0,
                   empuje=30, claves=[
        {'f': 0, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}},
        {'f': 2, 'cuerpo': t(110, inc=-1), 'arma': {'angulo': -110}, 'arma2': {'angulo': -70}, 'capa2': 'delante',
         'nota': 'cruza las dagas con las hojas hacia abajo (Lomi 14/12)'},
        {'f': 6, 'cuerpo': t(110, inc=-1), 'arma': {'angulo': -110}, 'arma2': {'angulo': -70}, 'capa2': 'delante'},
        {'f': 8, 'cuerpo': G, 'arma': {'angulo': -55}, 'arma2': {'angulo': -140}}]),
}


def escribir():
    for rid, r in RECETAS.items():
        out = dict(BASE, id=rid, base_id=rid, **r)
        json.dump(out, open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'), ensure_ascii=False, indent=1)
        print(rid)


if __name__ == '__main__':
    escribir()
