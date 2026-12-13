"""Pruebas del sistema: el validador detecta errores inyectados y corrige los que sabe corregir;
la corrección de poses de IA funciona sin API. Uso: python3 tools/anim/probar_sistema.py [ID] [arma]"""
import os, shutil, sys, tempfile
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa
from validar import validar_dir, corregir
import ia_visual

rid = sys.argv[1] if len(sys.argv) > 1 else 'ESP-03'
arma = sys.argv[2] if len(sys.argv) > 2 else 'espada_corta'
base = os.path.join(PROD, 'GENERATED', rid, arma)
fallos = 0


def caso(nombre, estropear, debe_fallar, se_corrige=False):
    global fallos
    with tempfile.TemporaryDirectory() as t:
        d = os.path.join(t, 'x')
        shutil.copytree(base, d)
        estropear(d)
        inf, _ = validar_dir(d)
        detect = [p['prueba'] for p in inf.fallos]
        ok = any(debe_fallar in p for p in detect)
        arreglado = None
        if se_corrige:
            corregir(d, inf)
            arreglado = not any(debe_fallar in p['prueba'] for p in validar_dir(d)[0].fallos)
            ok = ok and arreglado
        print(f"{'✓' if ok else '✗'} {nombre}: detectado={detect}{'' if arreglado is None else f' · corregido={arreglado}'}")
        fallos += 0 if ok else 1


def editar(d, archivo, f):
    r = os.path.join(d, archivo)
    a = np.array(Image.open(r).convert('RGBA'))
    f(a)
    Image.fromarray(a).save(r)


inf, _ = validar_dir(base)
print('✓ original pasa' if not inf.fallos else f'✗ el original falla: {[p["prueba"] for p in inf.fallos]}')
fallos += 1 if inf.fallos else 0
caso('alfa semitransparente', lambda d: editar(d, 'hoja_completa.png', lambda a: a.__setitem__((slice(0, 96), slice(0, 128), 3), np.where(a[:96, :128, 3] > 0, 180, 0))),
     'transparencia', se_corrige=True)
caso('color ajeno en el arma', lambda d: [editar(d, n, lambda a: a.__setitem__((a[..., 3] > 0) & (np.arange(a.shape[1])[None, :] < 128) & (np.arange(a.shape[0])[:, None] < 96), (255, 0, 0, 255))) for n in ('capa_arma.png',)],
     'colores', se_corrige=True)
caso('cuerpo retocado (anatomía)', lambda d: editar(d, 'hoja_completa.png', lambda a: a.__setitem__((slice(96 + 50, 96 + 56), slice(128 + 60, 128 + 66)), (245, 245, 251, 255))), 'silueta')
caso('fotograma vacío', lambda d: [editar(d, n, lambda a: a.__setitem__((slice(96, 192), slice(256, 384)), 0)) for n in ('hoja_completa.png', 'capa_arma.png')], 'vacíos')
caso('hoja con otro tamaño', lambda d: Image.open(os.path.join(d, 'capa_arma.png')).crop((0, 0, 1000, 192)).save(os.path.join(d, 'capa_arma.png')), 'dimensiones')
caso('PNG roto', lambda d: open(os.path.join(d, 'capa_arma.png'), 'wb').write(b'roto'), 'se abre')


def mover_agarre(d):
    m = leer_json(os.path.join(d, 'meta.json'))
    m['fotogramas'][6]['agarre'] = [5, 5]
    escribir_json(os.path.join(d, 'meta.json'), m)


caso('arma fuera de la mano', mover_agarre, 'mano')


def salto(d):
    m = leer_json(os.path.join(d, 'meta.json'))
    m['impacto'] = [3, 2]
    escribir_json(os.path.join(d, 'meta.json'), m)


caso('ventana de impacto mal escrita', salto, 'impacto')
def fila_prohibida(d):
    m = leer_json(os.path.join(d, 'meta.json'))
    m['fotogramas'][0]['cuerpo'] = 31
    escribir_json(os.path.join(d, 'meta.json'), m)


caso('pose de las 4 primeras filas', fila_prohibida, 'primeras filas')
caso('pose nueva con la cabeza retocada', lambda d: editar(d, 'poses_nuevas.png', lambda a: a.__setitem__((slice(30, 34), slice(30, 34)), (150, 150, 156, 255))), 'poses nuevas')
print('IA (sin API): corrección de bocetos')
if not ia_visual.probar():
    fallos += 1
print('FIN fallos=', fallos)
sys.exit(1 if fallos else 0)
