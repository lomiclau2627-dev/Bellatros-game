#!/usr/bin/env python3
"""ESPADA Y ESCUDO con poses por partes de las celdas de Lomi (su norma del 13/12): tronco y brazos de una celda,
piernas siempre de su guardia 98. La espada va en el puño delantero y el escudo en el de atrás (por detrás del
cuerpo, asomando; en el bloqueo, delante). No se dibuja ningún brazo.
  python3 tools/anim/recetas_escudo.py"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from producir import PROD

PIERNAS = 98
PUNOS = {98: ((49, 41), (21, 47)), 60: ((51, 42), (20, 37)), 87: ((51, 44), (19, 51)), 89: ((51, 35), (19, 48)),
         107: ((50, 40), (45, 41))}


def t(celda, inc=0, aj=(0, 0)):
    d, b = PUNOS[celda]
    s = {'partes': True, 'arriba': celda, 'piernas': PIERNAS, 'agarre': list(d), 'agarre2': list(b)}
    if inc:
        s['inclinar'] = inc
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    return s


ESC = {'angulo': 0}
# Lomi 14/12: en guardia el escudo delante y la espada detrás
GUA = {'capa': 'detras', 'capa2': 'delante'}
ESP_ATRAS = {'angulo': 120}  # la espada recogida atrás y arriba, lista para contraatacar


CERCA_Q = [[43, 36], [57, 36], [57, 50], [39, 50], [39, 44], [43, 41]]  # brazo cercano de la 98
LEJOS_Q = [[15, 42], [25, 40], [25, 52], [15, 52]]  # brazo lejano de la 98
PUNO_D = [60, [46, 37, 54, 46], [50, 41], 0]  # tu puño de la 60 (mira al frente)
PUNO_I = [98, [17, 43, 24, 51], [21, 47], 180]  # tu puño lejano de la 98 (mira atrás)


def cubre(gl=-5, ll=13, inc=0, aj=(0, 0)):
    """Lomi 14/12: el escudo delante, entre el cuerpo y la amenaza, tapando la mano (brazo lejano dibujado al
    frente por detrás del torso, la cabeza queda delante). El brazo cercano no se ve, como si estuviera al otro
    lado: solo asoma parte de la espada por detrás del cuerpo. Tronco y piernas de tu celda 98."""
    s = {'partes': True, 'arriba': 98, 'piernas': PIERNAS, 'agarre': [31, 48], 'brazos_nuevos': [
        {'quitar': LEJOS_Q, 'hombro': [30, 44], 'grados': gl, 'largo': ll, 'puno': PUNO_D, 'detras': True,
         'sujeta': 'arma2', 'ancho': [5, 4], 'desplaza_agarre': [-3, 0]},
        {'quitar': CERCA_Q, 'hombro': [38, 45], 'grados': 0, 'largo': 0, 'solo_quitar': True}]}
    if inc:
        s['inclinar'] = inc
    if aj != (0, 0):
        s['ajuste'] = list(aj)
    return s


def tajo(grados, largo):
    """Final del tajo (Lomi 14/12): brazo de la espada estirado 45° o más hacia abajo. Tronco de tu celda 87 sin su
    brazo delantero; el brazo nuevo sigue el perfil y el grosor de tus brazos y lleva tu puño de la celda 60."""
    s = t(87)
    s['brazo_nuevo'] = {'quitar': [[44, 41], [62, 38], [62, 51], [44, 51]], 'hombro': [42, 46], 'grados': grados,
                        'largo': largo, 'ancho': [5, 4], 'puno': [60, [46, 37, 54, 46], [50, 41]]}
    return s
BASE = {'familia': 'espada', 'empunadura': 'con_escudo', 'arma_piloto': 'espada_escudo', 'arma2_id': 'piezas/escudo_redondo',
        'fps': 24, '_version': 4,
        '_poses': 'Poses por partes de las celdas de Lomi; piernas siempre de la 98; espada delante, escudo en la mano de atrás.'}
RECETAS = {
    'ESC-01': dict(anim='esc_guardia', nombre='Guardia con espada y escudo', accion='guardia', bucle=True, fps=8, impacto=[],
                   cancelable_desde=0, efectos=[], desplazamiento_real_px={}, dano_mult=0, empuje=0, claves=[
        {'f': 0, 'cuerpo': cubre(), 'arma': ESP_ATRAS, 'arma2': ESC, **GUA, 'nota': 'guardia: tu celda 98, escudo delante'},
        {'f': 4, 'cuerpo': cubre(aj=(0, 1)), 'arma': {'angulo': 116}, 'arma2': ESC, **GUA, 'nota': 'respira'},
        {'f': 8, 'cuerpo': cubre(), 'arma': ESP_ATRAS, 'arma2': ESC, **GUA}]),
    'ESC-03': dict(anim='esc_tajo', nombre='Tajo con espada y escudo', accion='ataque_1', bucle=False, impacto=[4, 5],
                   cancelable_desde=7, efectos=[{'f': 4, 'tipo': 'sonido_corte'}, {'f': 5, 'tipo': 'chispas_acero'}],
                   desplazamiento_real_px={'4': 3}, dano_mult=1.0, empuje=50, estela_ancho=0.8, estela_extra=2.0, claves=[
        {'f': 0, 'cuerpo': cubre(), 'arma': ESP_ATRAS, 'arma2': ESC, **GUA},
        {'f': 2, 'cuerpo': t(89, inc=-1), 'arma': {'angulo': 120}, 'arma2': ESC, 'capa2': 'delante', 'barrido_desde': {'angulo': 120},
         'nota': 'alza la espada (tronco 89)'},
        {'f': 4, 'cuerpo': tajo(-45, 6), 'arma': {'angulo': -32}, 'arma2': ESC, 'capa2': 'delante', 'barrido_desde': {'angulo': 120},
         'nota': 'tajo: el brazo baja estirado a 45° (tronco 87, brazo nuevo con tu puño)'},
        {'f': 6, 'cuerpo': tajo(-55, 7), 'arma': {'angulo': -38}, 'arma2': ESC, 'capa2': 'delante', 'nota': 'más recorrido: termina a 55°'},
        {'f': 7, 'cuerpo': t(98), 'arma': {'angulo': 5}, 'arma2': ESC, 'capa2': 'delante', 'nota': 'recupera'},
        {'f': 10, 'cuerpo': cubre(), 'arma': ESP_ATRAS, 'arma2': ESC, **GUA, 'barrido_desde': {'angulo': 95}}]),
    'ESC-05': dict(anim='esc_estocada', nombre='Estocada con escudo', accion='ataque_3', bucle=False, impacto=[4, 5],
                   cancelable_desde=7, efectos=[{'f': 4, 'tipo': 'sonido_corte'}], desplazamiento_real_px={'4': 6},
                   dano_mult=1.1, empuje=60, estela_recta_ancho=0, claves=[
        {'f': 0, 'cuerpo': cubre(), 'arma': ESP_ATRAS, 'arma2': ESC, **GUA},
        {'f': 2, 'cuerpo': t(98, inc=-2), 'arma': {'angulo': 0}, 'arma2': ESC, 'capa2': 'delante', 'barrido_desde': {'angulo': 120}, 'nota': 'apunta y carga atrás'},
        {'f': 4, 'cuerpo': t(60, inc=3), 'arma': {'angulo': 0}, 'arma2': ESC, 'capa2': 'delante', 'estela_recta': 12,
         'nota': 'estocada: brazo estirado (tronco 60)'},
        {'f': 6, 'cuerpo': t(60, inc=3), 'arma': {'angulo': 0}, 'arma2': ESC, 'capa2': 'delante'},
        {'f': 8, 'cuerpo': cubre(), 'arma': ESP_ATRAS, 'arma2': ESC, **GUA, 'barrido_desde': {'angulo': 95}}]),
    'ESC-06': dict(anim='esc_bloqueo', nombre='Bloqueo con el escudo', accion='bloqueo', bucle=False, impacto=[2, 3, 4, 5, 6],
                   cancelable_desde=7, efectos=[{'f': 2, 'tipo': 'parada'}], desplazamiento_real_px={}, dano_mult=0, empuje=50,
                   claves=[
        {'f': 0, 'cuerpo': cubre(), 'arma': ESP_ATRAS, 'arma2': ESC, **GUA},
        {'f': 2, 'cuerpo': cubre(5, 15, inc=-1), 'arma': {'angulo': 135}, 'arma2': ESC, 'capa': 'detras', 'capa2': 'delante',
         'nota': 'Lomi 14/12: escudo estirado delante, entre el cuerpo y la amenaza; espada recogida atrás (tronco 60)'},
        {'f': 6, 'cuerpo': cubre(5, 15, inc=-1), 'arma': {'angulo': 135}, 'arma2': ESC, 'capa': 'detras', 'capa2': 'delante'},
        {'f': 8, 'cuerpo': cubre(), 'arma': ESP_ATRAS, 'arma2': ESC, **GUA}]),
}


def escribir():
    for rid, r in RECETAS.items():
        json.dump(dict(BASE, id=rid, base_id=rid, **r), open(os.path.join(PROD, 'recetas', f'{rid}.json'), 'w'),
                  ensure_ascii=False, indent=1)
        print(rid)


if __name__ == '__main__':
    escribir()
