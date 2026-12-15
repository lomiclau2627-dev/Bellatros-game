"""Exporta animaciones validadas (o aprobadas) al proyecto de Godot.

- Capa del arma: assets/sprites/armas/<anim>__<arma>.png (el cuerpo sale de heroe_poses.png, así la ropa,
  el pelo y los ojos del Creador siguen funcionando con las animaciones de arma).
- Catálogo para el juego: animaciones/armas/catalogo.json (familias, armas, animaciones, estado).
Solo se exporta lo que está en VALIDATED o APPROVED. El juego usa únicamente las de estado «aprobada»;
las «validada» solo se ven en la escena de pruebas (res://tools/prueba_espadas.tscn).

Uso: python3 tools/anim/exportar.py            (todas)
"""
import glob, os, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa
import armas as A

DEST_PNG = os.path.join(RAIZ, 'assets/sprites/armas')
DEST_CAT = os.path.join(RAIZ, 'animaciones/armas/catalogo.json')


def exportar():
    fam = leer_json(ruta_prod('datos', 'familias.json'))
    cat = {'version': 1, 'generado': ahora(), 'familias': {}, 'armas': {}, 'animaciones': {}}
    for fid, f in fam.items():
        if fid.startswith('_'):
            continue
        cat['familias'][fid] = {'nombre': f['nombre'], 'empunaduras': f['empunaduras'], 'largo_max': f['largo_max'],
                                'acciones': {v['accion']: k for k, v in f.get('animaciones', {}).items()},
                                'comparte_con': f.get('comparte_con', {})}
    for r in sorted(glob.glob(os.path.join(A.DIR_ARMAS, '*.json'))):
        a = leer_json(r)
        cat['armas'][a['id']] = {k: a[k] for k in ('nombre', 'familia', 'empunadura', 'manos', 'alcance_px', 'velocidad',
                                                   'dano_base', 'animaciones_compatibles', 'efectos', 'asimetrica')}
    os.makedirs(DEST_PNG, exist_ok=True)
    exportadas = []
    poses = {}  # índice -> (definición, píxeles)
    for etapa, estado in (('VALIDATED', 'validada'), ('APPROVED', 'aprobada')):  # APPROVED gana
        for meta_r in sorted(glob.glob(os.path.join(PROD, etapa, '*', '*', 'meta.json'))):
            m = leer_json(meta_r)
            d = os.path.dirname(meta_r)
            png = f"{m['anim']}__{m['arma']}.png"
            shutil.copy2(os.path.join(d, 'capa_arma.png'), os.path.join(DEST_PNG, png))
            e = cat['animaciones'].get(m['anim'])
            if e is None or estado == 'aprobada':
                accion = m.get('accion') or next((v['accion'] for k, v in fam[m['familia']]['animaciones'].items() if k == m['id']), m['anim'])
                e = {'id': m['id'], 'nombre': m['nombre'], 'familia': m['familia'], 'empunadura': m['empunadura'],
                     'accion': accion, 'fps': m['fps'], 'bucle': m['bucle'], 'cuerpo': m['cuerpo_celdas'],
                     'capas': [f['capa'] for f in m['fotogramas']], 'impacto': m['impacto'],
                     'cancelable_desde': m['cancelable_desde'],
                     'desplazamiento_real_px': {str(k): v for k, v in m['desplazamiento_real_px'].items()},
                     'hitbox': {str(f['i']): f['hitbox'] for f in m['fotogramas'] if f['hitbox']},
                     'efectos': m['efectos'], 'empuje': m['empuje'], 'dano_mult': m['dano_mult'],
                     'volteable': m['volteable'], 'lienzo': m['lienzo'], 'pie': m['pie'], 'columnas': m['columnas'],
                     'estado': estado, 'hojas_arma': {}}
                cat['animaciones'][m['anim']] = e
            e['hojas_arma'][m['arma']] = 'res://assets/sprites/armas/' + png
            if m.get('poses_nuevas'):
                tira = rgba(os.path.join(d, 'poses_nuevas.png'))
                for k, (idx, defi) in enumerate(sorted(m['poses_nuevas'].items(), key=lambda kv: int(kv[0]))):
                    poses[int(idx)] = (defi, tira[:, k * CELDA:(k + 1) * CELDA])
            exportadas.append(f"{m['id']}/{m['arma']} ({estado})")
    # cuerpo de las poses nuevas: una hoja de 72 px (columna = índice - 1000) para el cuerpo del juego
    if poses:
        import numpy as np
        from PIL import Image
        n = max(poses) - 1000 + 1
        filas = (n + COLUMNAS - 1) // COLUMNAS
        hoja = np.zeros((filas * CELDA, COLUMNAS * CELDA, 4), np.uint8)
        for idx, (defi, px) in poses.items():
            k = idx - 1000
            hoja[(k // COLUMNAS) * CELDA:(k // COLUMNAS + 1) * CELDA, (k % COLUMNAS) * CELDA:(k % COLUMNAS + 1) * CELDA] = px
        Image.fromarray(hoja).save(os.path.join(DEST_PNG, 'cuerpo_armas.png'))
        # poses del Mezclador (Lomi 15/12): mapa para que pelo, ojos y ropa sigan la pose (tools/anim/mezclador.py)
        mezclas = sorted({d['mezcla'] for d, _ in poses.values() if d.get('tipo') == 'mezcla'})
        if mezclas:
            import mezclador as MZ
            hoja_o = rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))
            tiras = {n: MZ.mapa_png(hoja_o, MZ.cargar(n), 6)[1] for n in mezclas}
            atlas = np.zeros((CELDA * len(mezclas), CELDA * 5, 4), np.uint8)
            for k, n in enumerate(mezclas):
                atlas[k * CELDA:(k + 1) * CELDA, :tiras[n].shape[1]] = tiras[n]
            Image.fromarray(atlas).save(os.path.join(DEST_PNG, 'mapas_mezcla.png'))
            for d, _ in poses.values():
                if d.get('tipo') == 'mezcla':
                    d['fila'] = mezclas.index(d['mezcla'])
                    d['bloques'] = tiras[d['mezcla']].shape[1] // CELDA
                    d['mapas'] = 'res://assets/sprites/armas/mapas_mezcla.png'
        cat['poses_nuevas'] = {'hoja': 'res://assets/sprites/armas/cuerpo_armas.png', 'columnas': COLUMNAS, 'primera': 1000,
                               'poses': {str(i): {k: d[k] for k in ('base', 'borrar', 'inclinar', 'tipo', 'arriba', 'piernas', 'cintura',
                                                               'desfase', 'inclinar_desde', 'mezcla', 'fila', 'bloques', 'mapas') if k in d}
                                         for i, (d, _) in sorted(poses.items())}}
    escribir_json(DEST_CAT, cat)
    registrar('exportar', animaciones=exportadas)
    print('exportadas:', ', '.join(exportadas) or 'ninguna')
    return exportadas


if __name__ == '__main__':
    exportar()
