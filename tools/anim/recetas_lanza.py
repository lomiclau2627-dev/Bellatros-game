#!/usr/bin/env python3
"""Familia LANZA con poses por partes de las celdas de Lomi (su norma del 13/12): tronco y brazos de una celda,
piernas siempre de su guardia 98. El asta pasa por los DOS puños de la celda (agarre en el punto medio y ángulo
de un puño al otro), así las manos de Lomi la sujetan tal cual. No se dibuja ningún brazo.
  python3 tools/anim/recetas_lanza.py"""
import json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

PIERNAS = 98
PUNOS = {98: ((49, 41), (21, 47)), 60: ((51, 42), (20, 37)), 87: ((51, 44), (19, 51)), 89: ((51, 35), (19, 48))}


def t(celda, inc=0, aj=(0, 0), giro=0):
    """Pose y orientación del asta que pasa por los dos puños (+ giro opcional en grados)."""
    (fx, fy), (bx, by) = PUNOS[celda]
    s = {'partes': True, 'arriba': celda, 'piernas': PIERNAS, 'agarre': [round((fx + bx) / 2), round((fy + by) / 2)],
         'punos': [[fx, fy], [bx, by]]}
    if inc:
        s['inclinar'] = inc
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    ang = math.degrees(math.atan2(-(fy - by), fx - bx)) + giro
    return s, {'angulo': round(ang, 1)}


def k(f, celda, nota=None, **kw):
    extra = {x: kw.pop(x) for x in list(kw) if x in ('barrido_desde', 'estela_recta', 'capa')}
    s, o = t(celda, **kw)
    d = {'f': f, 'cuerpo': s, 'arma': o}  # Lomi 14/12: el asta va delante de todo el cuerpo salvo de las dos manos
    d.update(extra)
    if nota:
        d['nota'] = nota
    return d


BASE = {'familia': 'lanza', 'empunadura': 'dos_manos', 'arma_piloto': 'lanza', 'fps': 24, '_version': 2,
        '_poses': 'Poses por partes de las celdas de Lomi; piernas siempre de la 98; el asta pasa por sus dos puños.'}
RECETAS = {
    'LAN-01': dict(anim='lan_guardia', nombre='Guardia con lanza', accion='guardia', bucle=True, fps=8, impacto=[],
                   cancelable_desde=0, efectos=[], desplazamiento_real_px={}, dano_mult=0, empuje=0, claves=[
        k(0, 98, 'guardia: tu celda 98, el asta en los dos puños'),
        k(4, 98, 'respira', aj=(0, 1)),
        k(8, 98)]),
    'LAN-03': dict(anim='lan_estocada', nombre='Estocada larga', accion='ataque_1', bucle=False, impacto=[4, 5, 6],
                   cancelable_desde=8, efectos=[{'f': 4, 'tipo': 'sonido_corte'}], desplazamiento_real_px={'4': 8, '5': 4},
                   dano_mult=1.2, empuje=100, estela_recta_ancho=0, claves=[
        k(0, 98, 'guardia'),
        k(2, 98, 'recoge la lanza, tronco atrás', inc=-3),
        k(4, 60, 'estocada: el brazo delantero se estira (tronco 60)', inc=3, estela_recta=14),
        k(6, 60, inc=3),
        k(8, 98)]),
    'LAN-04': dict(anim='lan_golpe_alto', nombre='Golpe alto con la lanza', accion='ataque_2', bucle=False,
                   impacto=[5, 6], cancelable_desde=8, efectos=[{'f': 5, 'tipo': 'sonido_corte'}],
                   desplazamiento_real_px={'5': 3}, dano_mult=1.3, empuje=60, estela_ancho=0.8, estela_extra=2.0, claves=[
        k(0, 98, 'guardia'),
        k(2, 89, 'alza la lanza (tronco 89)', inc=-2),
        k(3, 89, inc=-2),
        k(5, 87, 'golpea hacia delante y abajo (tronco 87)', inc=3, giro=-8, barrido_desde={'angulo': 22}),
        k(6, 87, inc=3, giro=-8),
        k(9, 98)]),
    'LAN-06': dict(anim='lan_bloqueo', nombre='Bloqueo con el asta', accion='bloqueo', bucle=False, impacto=[2, 3, 4, 5, 6],
                   cancelable_desde=7, efectos=[{'f': 2, 'tipo': 'parada'}], desplazamiento_real_px={}, dano_mult=0, empuje=30,
                   claves=[
        k(0, 98),
        k(2, 89, 'levanta el asta delante para parar (tronco 89)', inc=-2),
        k(6, 89, inc=-2),
        k(8, 98)]),
}


def escribir():
    for rid, r in RECETAS.items():
        json.dump(dict(BASE, id=rid, base_id=rid, **r), open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'),
                  ensure_ascii=False, indent=1)
        print(rid)


if __name__ == '__main__':
    escribir()
