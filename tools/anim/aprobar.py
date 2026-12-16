"""Aprobación humana: pasa una animación validada a APPROVED y la exporta como «aprobada» (entra en el juego).
Uso: python3 tools/anim/aprobar.py ESP-03 [--arma espada_corta] [--rechazar "motivo"]
"""
import argparse, os, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa
from exportar import exportar

ap = argparse.ArgumentParser()
ap.add_argument('id')
ap.add_argument('--arma')
ap.add_argument('--rechazar')
a = ap.parse_args()
r = leer_json(ruta_prod('recetas', a.id + '.json'))
arma = a.arma or r['arma_piloto']
src = os.path.join(PROD, 'VALIDATED', a.id, arma)
if not os.path.isdir(src):
    sys.exit(f'{a.id}/{arma} no está en VALIDATED: valídala primero')
dst = os.path.join(PROD, 'REJECTED' if a.rechazar else 'APPROVED', a.id, arma)
shutil.rmtree(dst, ignore_errors=True)
shutil.move(src, dst)
if a.rechazar:
    open(os.path.join(dst, 'motivo_rechazo.txt'), 'w', encoding='utf-8').write(a.rechazar + '\n')
registrar('rechazar' if a.rechazar else 'aprobar', id=a.id, arma=arma, motivo=a.rechazar)
exportar()
print(('rechazada: ' if a.rechazar else 'aprobada: ') + f'{a.id}/{arma}')
