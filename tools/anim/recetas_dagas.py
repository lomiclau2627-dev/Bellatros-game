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


# Cabeza de la guardia (celda 113, inclinada hacia el rival) pegada en otros troncos: la mirada no cambia
# durante el ataque (Lomi 15/12: «coger la cabeza, los brazos, las piernas de distintas poses»).
H113 = [[27, 28], [47, 28], [47, 39], [45, 43], [38, 45], [30, 45], [26, 40]]
CABEZA_113_EN_107 = [{'celda': 113, 'poli': H113, 'origen': [37, 30], 'destino': [33, 26], 'nombre': 'cabeza 113',
                      'quitar': [[20.5, 23], [42.5, 23], [42.5, 36], [38.5, 39], [24.5, 39], [20.5, 37]]}]


def t(celda, aj=(0, 0), inc=0, piernas=PIERNAS, piezas=None):
    d, b = PUNOS[celda]
    s = {'partes': True, 'arriba': celda, 'piernas': piernas, 'agarre': list(d)}
    if piezas:
        s['piezas'] = piezas
    if b:
        s['agarre2'] = list(b)
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    if inc:
        s['inclinar'] = inc
    return s


CERCA_Q = [[43, 36], [57, 36], [57, 50], [39, 50], [39, 44], [43, 41]]  # brazo cercano de la 98 (se quita)
LEJOS_Q = [[15, 42], [25, 40], [25, 52], [15, 52]]  # brazo lejano de la 98 (se quita)
PUNO_D = [60, [46, 37, 54, 46], [50, 41], 0]  # tu puño de la 60


def brazos(cerca=((43, 49), (47, 48)), lejos=((37, 51), (42, 52)), aj=(0, 0)):
    """Tronco, cabeza y piernas de su celda 98; los dos brazos se redibujan doblados (hombro, codo, muñeca) con el
    perfil y el grosor de los suyos y sus puños de la 60. El lejano va por detrás del torso pero su mano asoma."""
    s = {'partes': True, 'arriba': 98, 'piernas': PIERNAS, 'agarre': [49, 41], 'brazos_nuevos': [
        {'quitar': LEJOS_Q, 'hombro': [30, 44], 'codo': list(lejos[0]), 'mano': list(lejos[1]), 'puno': PUNO_D,
         'detras': True, 'mano_delante': True, 'sujeta': 'arma2', 'ancho': [5, 4]},
        {'quitar': CERCA_Q, 'hombro': [38, 44], 'codo': list(cerca[0]), 'mano': list(cerca[1]), 'puno': PUNO_D,
         'sujeta': 'arma', 'ancho': [5, 4]}]}
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    return s


def guardia(aj=(0, 0)):
    """Guardia de Lomi (su imagen del 14/12, revisada por el auditor): el brazo cercano baja, dobla el codo y el
    antebrazo sube un poco hasta el puño delante del vientre; la mano lejana asoma entera debajo; dagas en X."""
    s = {'partes': True, 'arriba': 113, 'piernas': PIERNAS, 'agarre': [50, 50], 'agarre2': [42, 50], 'inclinar': 1,
         'brazos': {'poli': [[38, 46], [54, 46], [54, 52], [44, 52], [38, 51]], 'pivote': [38, 48], 'grados': -12},
         'punos': [[50, 48], [50, 50], [42, 50]],
         'brazos_nuevos': [{'quitar': [[45, 41], [54, 41], [54, 45.6], [45, 45.6]], 'hombro': [40, 45], 'grados': 0, 'largo': 0, 'solo_quitar': True}]}
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    return s


G = guardia()
GD = {'arma': {'angulo': -130, 'escorzo': 1.0}, 'arma2': {'angulo': -50, 'escorzo': 1.0}, 'capa2': 'delante'}
BASE = {'familia': 'dagas', 'empunadura': 'doble', 'arma_piloto': 'daga', 'fps': 24, '_version': 6,
        '_poses': 'Poses por partes de las celdas de Lomi; piernas siempre de la 98. Ningún brazo dibujado.'}

import recetas_correr as RC  # noqa: E402

RECETAS = {
    'DAG-01': dict(anim='dag_guardia', nombre='Guardia con dagas', accion='guardia', bucle=True, fps=8, impacto=[],
                   cancelable_desde=0, efectos=[], desplazamiento_real_px={}, dano_mult=0, empuje=0, claves=[
        {'f': 0, 'cuerpo': G, **GD, 'nota': 'guardia (Lomi 14/12 23:09): tronco y brazo cercano de su celda 113, brazo lejano oculto por el ángulo; su daga asoma tras el puño cercano'},
        {'f': 4, 'cuerpo': guardia((0, 1)), 'arma': {'angulo': -127, 'escorzo': 1.0}, 'arma2': {'angulo': -53, 'escorzo': 1.0}, 'capa2': 'delante', 'nota': 'respira'},
        {'f': 8, 'cuerpo': G, **GD}]),
    'DAG-07': dict(anim='dag_correr', nombre='Correr con dagas', accion='correr', bucle=True, fps=15, impacto=[],
                   cancelable_desde=0, efectos=[], desplazamiento_real_px={}, dano_mult=0, empuje=0,
                   _poses='Lomi 15/12: de cintura para arriba la guardia (celda 113), algo más inclinada, y piernas de su ciclo de carrera (54-59).',
                   claves=[dict({'f': i, 'cuerpo': cu, **GD}, nota='piernas de la celda %d' % cn)
                           for i, (cn, cu) in enumerate(zip(RC.PIERNAS, RC.cuerpos_correr(G)))]),
    'DAG-03': dict(anim='dag_tajo_cruzado', nombre='Tajo cruzado', accion='ataque_1', bucle=False, impacto=[4, 5],
                   cancelable_desde=7, efectos=[{'f': 4, 'tipo': 'sonido_corte'}], desplazamiento_real_px={'4': 3},
                   dano_mult=1.0, empuje=40, estela_ancho=0.8, estela_extra=2.0, claves=[
        {'f': 0, 'cuerpo': G, **GD, 'nota': 'guardia'},
        {'f': 1, 'cuerpo': G, 'arma': {'angulo': -40, 'escorzo': 1.0}, 'arma2': {'angulo': -50, 'escorzo': 1.0},
         'capa2': 'delante', 'nota': 'anticipación: la daga cercana gira hacia delante'},
        {'f': 2, 'cuerpo': brazos(((43, 47), (48, 41)), ((37, 52), (44, 54))), 'arma': {'angulo': 10},
         'arma2': {'angulo': -120}, 'capa2': 'delante', 'nota': 'el brazo cercano sube'},
        {'f': 3, 'cuerpo': t(89, inc=-1), 'arma': {'angulo': 60}, 'arma2': {'angulo': -150},
         'nota': 'arma el brazo arriba (tronco 89)'},
        {'f': 4, 'cuerpo': t(110, inc=1), 'arma': {'angulo': -15}, 'arma2': {'angulo': -165}, 'capa2': 'delante',
         'barrido_desde': {'angulo': 60}, 'nota': 'Lomi 14/12: al acabar los brazos quedan cruzados y las puntas hacia fuera'},
        {'f': 6, 'cuerpo': t(110, inc=1), 'arma': {'angulo': -20}, 'arma2': {'angulo': -160}, 'capa2': 'delante'},
        {'f': 7, 'cuerpo': G, 'arma': {'angulo': -75, 'escorzo': 1.0}, 'arma2': {'angulo': -50, 'escorzo': 1.0}, 'capa2': 'delante',
         'nota': 'vuelve a la guardia: la daga cercana gira hacia abajo'},
        {'f': 8, 'cuerpo': G, **GD}]),
    'DAG-04': dict(anim='dag_punalada', nombre='Puñalada', accion='ataque_2', bucle=False, impacto=[4, 5],
                   cancelable_desde=7, efectos=[{'f': 4, 'tipo': 'sonido_corte'}], desplazamiento_real_px={'4': 5},
                   dano_mult=1.1, empuje=50, estela_recta_ancho=0, claves=[
        {'f': 0, 'cuerpo': G, **GD},
        {'f': 1, 'cuerpo': G, 'arma': {'angulo': -60, 'escorzo': 1.0}, 'arma2': {'angulo': -30, 'escorzo': 1.0}, 'capa2': 'delante',
         'nota': 'puente: las dagas empiezan a girar al frente'},
        {'f': 2, 'cuerpo': t(98, inc=-2), 'arma': {'angulo': 0}, 'arma2': {'angulo': 0}, 'nota': 'gira las dos dagas al frente y carga atrás'},
        {'f': 4, 'cuerpo': t(107, inc=2), 'arma': {'angulo': 0}, 'arma2': {'angulo': 0}, 'capa2': 'delante', 'estela_recta': 10,
         'nota': 'puñalada doble: los dos brazos estirados (tronco 107)'},
        {'f': 6, 'cuerpo': t(107, inc=2), 'arma': {'angulo': 0}, 'arma2': {'angulo': 0}, 'capa2': 'delante'},
        {'f': 7, 'cuerpo': G, 'arma': {'angulo': -75, 'escorzo': 1.0}, 'arma2': {'angulo': -50, 'escorzo': 1.0}, 'capa2': 'delante',
         'nota': 'vuelve a la guardia: la daga cercana gira hacia abajo'},
        {'f': 8, 'cuerpo': G, **GD}]),
    'DAG-05': dict(anim='dag_descendente', nombre='Golpe descendente', accion='ataque_3', bucle=False, impacto=[4, 5, 6],
                   cancelable_desde=8, efectos=[{'f': 4, 'tipo': 'sonido_corte'}], desplazamiento_real_px={'4': 4},
                   dano_mult=1.3, empuje=70, estela_ancho=0.8, estela_extra=2.0, claves=[
        {'f': 0, 'cuerpo': G, **GD},
        {'f': 2, 'cuerpo': t(89, inc=-1), 'arma': {'angulo': -90}, 'arma2': {'angulo': -110},
         'nota': 'alza la daga sobre la cabeza (tronco 89)'},
        {'f': 4, 'cuerpo': t(87, inc=1), 'arma': {'angulo': -60}, 'arma2': {'angulo': -110}, 'capa2': 'delante',
         'barrido_desde': {'angulo': 60}, 'nota': 'clava hacia abajo con las dos dagas a la vista (tronco 87)'},
        {'f': 6, 'cuerpo': t(87, inc=1), 'arma': {'angulo': -65}, 'arma2': {'angulo': -115}, 'capa2': 'delante'},
        {'f': 9, 'cuerpo': G, **GD}]),
    'DAG-06': dict(anim='dag_bloqueo', nombre='Bloqueo cruzado', accion='bloqueo', bucle=False, impacto=[2, 3, 4, 5, 6],
                   cancelable_desde=7, efectos=[{'f': 2, 'tipo': 'parada'}], desplazamiento_real_px={}, dano_mult=0,
                   empuje=30, claves=[
        {'f': 0, 'cuerpo': G, **GD},
        {'f': 2, 'cuerpo': brazos(((42, 49), (46, 44)), ((36, 49), (42, 47))), 'arma': {'angulo': -100},
         'arma2': {'angulo': -80}, 'capa2': 'delante',
         'nota': 'bloqueo: piernas de la guardia, solo suben y se cruzan los brazos; hojas hacia abajo (Lomi 14/12)'},
        {'f': 6, 'cuerpo': brazos(((42, 49), (46, 44)), ((36, 49), (42, 47))), 'arma': {'angulo': -100},
         'arma2': {'angulo': -80}, 'capa2': 'delante'},
        {'f': 8, 'cuerpo': G, **GD}]),
}


def escribir():
    for rid, r in RECETAS.items():
        out = dict(BASE, id=rid, base_id=rid, **r)
        json.dump(out, open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'), ensure_ascii=False, indent=1)
        print(rid)


if __name__ == '__main__':
    escribir()
