"""Producción de una animación de arma a partir de su receta (produccion_anim/recetas/<ID>.json).

Método por fotograma (se elige el más adecuado y se registra):
  A reutilizar  - celda existente de la hoja maestra, sin tocar.
  B adaptar     - celda existente + arma compuesta (capa propia), puño encima de la empuñadura.
  C ia_visual   - pose nueva propuesta por un modelo visual (tools/anim/ia_visual.py), cuantizada a la paleta.
  D componer    - estelas/barridos y capa del arma dibujados con Python (armas.py).
Primero se producen las poses clave; después los intermedios (interpolando solo el arma cuando el cuerpo
no cambia). Todo se escribe en produccion_anim/WORKING y GENERATED; nunca en los originales.

Uso: python3 tools/anim/producir.py ESP-03 [--arma espada_corta]
"""
import argparse, json, math, os, shutil, sys
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa
import armas as A

LIENZO = (96, 128)        # alto, ancho de cada fotograma con arma
DESP = (28, 24)            # dónde va la celda de 72 dentro del lienzo
PIE_LIENZO = (PIE[0] + DESP[0], PIE[1] + DESP[1])  # (64, 93)
COLS_HOJA = 8


def receta(rid):
    r = leer_json(ruta_prod('recetas', rid + '.json'))
    if r is None:
        raise FileNotFoundError('no hay receta ' + rid)
    return r


def _componentes(m):
    """Componentes conexas (8 vecinos) de una máscara: listas de (y, x)."""
    vist = np.zeros_like(m, bool)
    out = []
    for y0, x0 in zip(*np.nonzero(m)):
        if vist[y0, x0]:
            continue
        pila, comp = [(y0, x0)], []
        vist[y0, x0] = True
        while pila:
            y, x = pila.pop()
            comp.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < m.shape[0] and 0 <= xx < m.shape[1] and m[yy, xx] and not vist[yy, xx]:
                        vist[yy, xx] = True
                        pila.append((yy, xx))
        out.append(comp)
    return out


def buscar_agarre(c, zona, d):
    """Centro del puño: píxel opaco más lejano en la dirección d dentro de la zona, retrocedido 2,5 px,
    y promediado con los píxeles del puño que lo rodean."""
    x0, y0, x1, y1 = zona
    op = c[..., 3] > 0
    ys, xs = np.nonzero(op[y0:y1, x0:x1])
    if len(xs) == 0:
        return None
    xs, ys = xs + x0, ys + y0
    dn = np.array(d, float) / max(1e-6, math.hypot(*d))
    proy = xs * dn[0] + ys * dn[1]
    sel = proy >= proy.max() - 1.0
    ex, ey = xs[sel].mean(), ys[sel].mean()
    cx, cy = ex - dn[0] * 2.5, ey - dn[1] * 2.5
    cerca = (xs - cx) ** 2 + (ys - cy) ** 2 <= 2.5 ** 2
    if cerca.any():
        cx, cy = xs[cerca].mean(), ys[cerca].mean()
    return int(round(cx)), int(round(cy))


REGISTRO_POSES = None

INDICE_POSE_NUEVA = 1000  # en Godot, las celdas >= 1000 son poses nuevas (assets/sprites/armas/cuerpo_armas.png)


def pose_nueva(hoja, spec, orient=None, arma=None):
    """Pose editada por partes (tools/anim/poses.py). Devuelve (celda, agarre, índice para Godot, definición).
    Una mano: brazo delantero (hombro, codo, puño). Dos manos: los dos brazos, con las manos en el mango
    según la orientación del arma en ese fotograma."""
    import poses as P
    b = spec.get('base', 98)
    dx = spec.get('inclinar', 0)
    if spec.get('mezcla'):
        # pose de Lomi hecha con el Mezclador (15/12): su PNG tal cual, repetido aquí píxel a píxel
        import mezclador as MZ
        rec = MZ.cargar(spec['mezcla'])
        c, _ = MZ.componer(hoja, rec)
        puno = tuple(spec['agarre'])
        defi = {'tipo': 'mezcla', 'mezcla': spec['mezcla'], 'base': int(rec['partes']['tronco']['celda']), 'borrar': [],
                'inclinar': 0, 'manos': [list(spec['agarre'])] + ([list(spec['agarre2'])] if spec.get('agarre2') else []),
                'agarre2': spec.get('agarre2'), 'punos': spec.get('punos'), 'segmentos': []}
        return _registrar_pose(spec, {}, c, puno, defi)
    if spec.get('partes'):
        import trasplante as T
        c, puno, defi = T.pose_partes(hoja, spec)
        return _registrar_pose(spec, {}, c, puno, defi)
    if spec.get('brazos'):
        br = spec['brazos']
        c, puno, info = P.pose_brazos(hoja, b, br['delante'], br['detras'], inclinar=dx)
        segs = [[list(P.BASES[b]['hombro']), info['codo'], info['mano']],
                [info['hombro_tras'], info['codo_tras'], info['mano_tras']]]
        manos = [info['mano'], info['mano_tras']]
        clave_extra = {}
        defi = {'base': b, 'borrar': P.cajas_borrar(b, True), 'inclinar': dx, 'segmentos': segs, 'manos': manos}
        return _registrar_pose(spec, clave_extra, c, puno, defi)
    if spec.get('dos_manos'):
        (ex, ey), esc = A.direccion(orient)
        c, puno, info = P.pose_dos_manos(hoja, b, tuple(spec['agarre']), (ex * esc, ey * esc),
                                         sep=spec.get('sep', 4.5), inclinar=dx,
                                         codo_delante_abajo=spec.get('codo_abajo', True),
                                         hombro_tras=spec.get('hombro_tras'))
        if not info['alcanza']:
            registrar('pose_no_alcanza', spec=spec, info=info)
        segs = [[list(P.BASES[b]['hombro']), info['codo'], info['mano']],
                [info['hombro_tras'], info['codo_tras'], info['mano_tras']]]
        manos = [info['mano'], info['mano_tras']]
        clave_extra = {'eje': [round(ex * esc, 2), round(ey * esc, 2)]}
    else:
        base = P.base_sin_brazo(hoja, b)
        c, puno = P.dibujar_brazo(base, tuple(spec['codo']), tuple(spec['puno']), hombro=P.BASES[b]['hombro'])
        if dx:
            c = P.inclinar(c, dx)
            if puno[1] <= 52:
                puno = (puno[0] + dx, puno[1])
        segs = [[list(P.BASES[b]['hombro']), list(spec['codo']), list(spec['puno'])]]
        manos = [list(puno)]
        clave_extra = {}
    defi = {'base': b, 'borrar': P.cajas_borrar(b, bool(spec.get('dos_manos'))), 'inclinar': dx,
            'segmentos': segs, 'manos': manos}
    return _registrar_pose(spec, clave_extra, c, puno, defi)


def _registrar_pose(spec, clave_extra, c, puno, defi):
    """Índice fijo para Godot (1000+) de cada pose construida: el mismo spec da siempre el mismo índice."""
    reg_r = ruta_prod('datos', 'poses_nuevas.json')
    reg = leer_json(reg_r, {})
    clave = json.dumps(dict({k: spec[k] for k in sorted(spec)}, **clave_extra), sort_keys=True)
    if clave not in reg:
        reg[clave] = len(reg)
        escribir_json(reg_r, reg)
    return c, puno, INDICE_POSE_NUEVA + reg[clave], defi


def suave(t):
    return t * t * (3 - 2 * t)


def plan_fotogramas(r):
    """Lista de fotogramas: claves tal cual e intermedios calculados."""
    claves = sorted(r['claves'], key=lambda k: k['f'])
    n = claves[-1]['f'] + 1
    fot = []
    for i in range(n):
        a = max((k for k in claves if k['f'] <= i), key=lambda k: k['f'])
        b = min((k for k in claves if k['f'] >= i), key=lambda k: k['f'])
        if a['f'] == i:
            fot.append(dict(a, tipo='clave'))
            continue
        f = dict(a, tipo='intermedio', f=i)
        f.pop('barrido_desde', None)
        f.pop('estela_recta', None)
        f.pop('nota', None)
        if a['cuerpo'] == b['cuerpo'] and set(a['arma']) == set(b['arma']):
            t = suave((i - a['f']) / float(b['f'] - a['f']))
            k = 'plano' if 'plano' in a['arma'] else 'angulo'
            f['arma'] = dict(a['arma'])
            f['arma'][k] = a['arma'][k] + (b['arma'][k] - a['arma'][k]) * t
            if a.get('arma2') and b.get('arma2') and set(a['arma2']) == set(b['arma2']):
                k2 = 'plano' if 'plano' in a['arma2'] else 'angulo'
                f['arma2'] = dict(a['arma2'])
                f['arma2'][k2] = a['arma2'][k2] + (b['arma2'][k2] - a['arma2'][k2]) * t
            f['interpolado'] = [a['f'], b['f'], round(t, 3)]
        else:
            f['mantiene'] = a['f']
        fot.append(f)
    return fot


def producir(rid, arma_id=None, salida_extra=None):
    asegurar_estructura()
    r = receta(rid)
    import biblioteca
    r = biblioteca.resolver_receta(r)
    arma_id = arma_id or r['arma_piloto']
    arma = A.cargar(arma_id)
    if arma['familia'] != r['familia']:
        raise ValueError(f"{arma_id} es de la familia {arma['familia']}, la receta es de {r['familia']}")
    hoja = rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))
    H, W = LIENZO
    trabajo = ruta_prod('WORKING', rid, arma_id)
    gen = ruta_prod('GENERATED', rid, arma_id)
    for d in (trabajo, gen):
        shutil.rmtree(d, ignore_errors=True)
        os.makedirs(os.path.join(d, 'fotogramas'), exist_ok=True)
    plan = plan_fotogramas(r)
    # 1) poses clave primero (se guardan aparte para revisarlas), 2) intermedios
    orden = [p for p in plan if p['tipo'] == 'clave'] + [p for p in plan if p['tipo'] != 'clave']
    res = {}
    for p in orden:
        if isinstance(p['cuerpo'], dict):
            c, ag, idx, defi = pose_nueva(hoja, p['cuerpo'], p['arma'], arma)
            p['indice'] = idx
            p['pose_nueva'] = c
            p['pose_def'] = defi
        else:
            import poses as P
            if p['cuerpo'] < P.PRIMERA_CELDA:
                raise ValueError(f"fotograma {p['f']}: la celda {p['cuerpo']} es de las 4 primeras filas, que no se usan")
            c = celda(hoja, p['cuerpo'])
            p['indice'] = p['cuerpo']
            ag = buscar_agarre(c, p['agarre']['zona'], p['agarre']['dir'])
        if ag is None:
            raise RuntimeError(f"fotograma {p['f']}: no se encuentra el puño en la zona {p['agarre']['zona']}")
        g = (ag[0] + DESP[0], ag[1] + DESP[1])
        cuerpo = np.zeros((H, W, 4), np.uint8)
        cuerpo[DESP[1]:DESP[1] + CELDA, DESP[0]:DESP[0] + CELDA] = c
        if arma.get('tipo') == 'arco' and p.get('tensa') and 'pose_def' in p and p['pose_def'].get('agarre2'):
            t2 = p['pose_def']['agarre2']
            capa = A.dibujar_arco(arma, g, p['arma'], (H, W), tiro=(t2[0] + DESP[0] + 0.5, t2[1] + DESP[1] + 0.5),
                                  flecha=p.get('flecha', True))
            # la cuerda tensada y la flecha pasan por detrás de la cabeza y del torso
            _yy, _xx = np.mgrid[0:H, 0:W]
            capa[(cuerpo[..., 3] > 0) & ((_xx - g[0]) ** 2 + (_yy - g[1]) ** 2 > 9)] = 0
        else:
            capa = A.dibujar(arma, g, p['arma'], (H, W))
        if p.get('estela_recta'):
            est = A.estela_recta(arma, g, p['arma'], p['estela_recta'], (H, W), ancho=r.get('estela_recta_ancho', 0))
            # la estela de la estocada sale de detrás del cuerpo: no lo tapa
            m = (est[..., 3] > 0) & (capa[..., 3] == 0) & (cuerpo[..., 3] == 0)
            capa[m] = est[m]
        if p.get('barrido_desde'):
            est = A.barrido(arma, g, p['barrido_desde'], p['arma'], (H, W), grosor=r.get('estela_ancho', 0.55),
                            extra=r.get('estela_extra', 0.0))
            # la estela va bajo el arma
            m = (est[..., 3] > 0) & (capa[..., 3] == 0)
            capa[m] = est[m]
        yy, xx = np.mgrid[0:H, 0:W]
        g2 = None
        if p.get('arma2') and arma.get('tipo') != 'arco' and 'pose_def' in p and p['pose_def'].get('agarre2'):
            # segunda arma (dagas: una en cada mano). Va en la misma capa; si es «detras», solo se ve
            # donde no hay cuerpo, así queda detrás aunque la capa se pinte delante.
            a2 = p['pose_def']['agarre2']
            g2 = (a2[0] + DESP[0], a2[1] + DESP[1])
            arma_b = A.cargar(r['arma2_id']) if r.get('arma2_id') else arma
            capa2 = A.dibujar(arma_b, g2, p['arma2'], (H, W))
            if arma_b.get('tipo') != 'escudo':
                capa2[((xx - g2[0]) ** 2 + (yy - g2[1]) ** 2 <= 2.6 ** 2) & (cuerpo[..., 3] > 0)] = 0
            if p.get('capa2', 'detras') == 'detras':
                capa2[cuerpo[..., 3] > 0] = 0
            elif p.get('capa') == 'detras':
                # espada detrás y escudo delante (Lomi 14/12: el escudo tapa la mano): la espada se recorta con el
                # cuerpo aquí y la capa entera va delante, así el escudo queda por encima de la mano
                capa[cuerpo[..., 3] > 0] = 0
                p['capa'] = 'delante'
                p['espada_detras'] = True
            m2 = (capa2[..., 3] > 0) & (capa[..., 3] == 0)
            capa[m2] = capa2[m2]
        # el puño tapa la empuñadura
        if p.get('guardada'):
            # arma guardada (Lomi 15/12): no hay puño; la capa ya decide si va delante o detrás del cuerpo
            puno = np.zeros((H, W), bool)
        elif 'pose_def' in p and p['pose_def'].get('punos'):
            # el agarre está entre los dos puños (lanza): solo tapan los puños, el asta va delante de lo demás
            puno = np.zeros((H, W), bool)
        elif 'pose_def' in p and p['pose_def'].get('caja_manos') is None and p['pose_def'].get('tipo') in ('partes', 'mezcla'):
            puno = ((xx - g[0]) ** 2 + (yy - g[1]) ** 2 <= 2.6 ** 2) & (cuerpo[..., 3] > 0)
        elif 'pose_def' in p and p['pose_def'].get('caja_manos'):
            # pose por partes: las manos de Lomi van delante del mango en toda su caja
            x0, y0, x1, y1 = p['pose_def']['caja_manos']
            puno = (xx >= x0 + DESP[0]) & (xx <= x1 + DESP[0]) & (yy >= y0 + DESP[1]) & (yy <= y1 + DESP[1]) & (cuerpo[..., 3] > 0)
        elif 'pose_def' in p and len(p['pose_def']['manos']) > 1:
            # dos manos: el puño cercano tapa el mango; el lejano queda detrás del mango
            mx, my = p['pose_def']['manos'][0]
            mx, my = mx + DESP[0], my + DESP[1]
            puno = ((xx - mx) ** 2 + (yy - my) ** 2 <= 2.6 ** 2) & (cuerpo[..., 3] > 0)
        else:
            puno = ((xx - g[0]) ** 2 + (yy - g[1]) ** 2 <= 3.2 ** 2) & (cuerpo[..., 3] > 0)
        if 'pose_def' in p and p['pose_def'].get('punos') and not p.get('guardada'):
            for qx, qy in p['pose_def']['punos']:
                puno |= ((xx - qx - DESP[0]) ** 2 + (yy - qy - DESP[1]) ** 2 <= 2.6 ** 2) & (cuerpo[..., 3] > 0)
        capa[puno] = 0
        if p.get('guardada'):
            # arma guardada (el auditor 15/12): ningún trozo suelto de menos de ~4 px que asome entre el cuerpo
            vis = capa[..., 3] > 0
            if p.get('capa') == 'detras':
                vis &= cuerpo[..., 3] == 0
            for comp_px in _componentes(vis):
                ys_k = [q[0] for q in comp_px]
                xs_k = [q[1] for q in comp_px]
                if max(max(ys_k) - min(ys_k), max(xs_k) - min(xs_k)) + 1 < 5:
                    for q in comp_px:
                        capa[q] = 0
        if p.get('cabeza_delante'):
            # armas largas que cruzan el cuerpo (lanza): van delante del torso pero la cabeza las tapa
            filas = np.nonzero((cuerpo[..., 3] > 0).any(1))[0]
            if len(filas):
                cab = (yy <= filas.min() + 13) & (cuerpo[..., 3] > 0)
                capa[cab] = 0
        delante = p.get('capa', 'delante') == 'delante'
        comp = cuerpo.copy()
        if delante:
            m = capa[..., 3] > 0
            comp[m] = capa[m]
        else:
            m = (capa[..., 3] > 0) & (cuerpo[..., 3] == 0)
            comp[m] = capa[m]
        metodo = 'B adaptar' if not isinstance(p['cuerpo'], dict) else 'B pose nueva por partes'
        if p.get('barrido_desde') or p.get('estela_recta'):
            metodo += ' + D estela'
        res[p['f']] = {'plan': p, 'cuerpo': cuerpo, 'capa': capa, 'comp': comp, 'agarre_celda': ag,
                       'agarre': g, 'metodo': metodo}
        if p['tipo'] == 'clave':
            Image.fromarray(comp).save(os.path.join(trabajo, f"clave_{p['f']:02d}.png"))
    n = len(plan)
    # hojas: completa (cuerpo + arma) y capa del arma sola, misma rejilla
    filas = (n + COLS_HOJA - 1) // COLS_HOJA
    completa = np.zeros((filas * H, COLS_HOJA * W, 4), np.uint8)
    capa_h = np.zeros_like(completa)
    fotos = []
    for i in range(n):
        f = res[i]
        x, y = (i % COLS_HOJA) * W, (i // COLS_HOJA) * H
        completa[y:y + H, x:x + W] = f['comp']
        capa_h[y:y + H, x:x + W] = f['capa']
        Image.fromarray(f['comp']).save(os.path.join(gen, 'fotogramas', f'f{i:02d}.png'))
        # hitbox: lo que ocupa el arma (hoja + estela) en los fotogramas de impacto, relativo al pie
        hb = None
        if i in r['impacto']:
            b = caja(f['capa'])
            if b:
                hb = [b[0] - PIE_LIENZO[0], b[1] - PIE_LIENZO[1], b[2] - b[0], b[3] - b[1]]
        p = f['plan']
        fotos.append({'i': i, 'tipo': p['tipo'], 'cuerpo': p['indice'], 'pose': p['cuerpo'] if isinstance(p['cuerpo'], dict) else None,
                      'agarre': list(f['agarre']),
                      'arma': {k: round(v, 2) for k, v in p['arma'].items()}, 'capa': p.get('capa', 'delante'),
                      'barrido': bool(p.get('barrido_desde') or p.get('estela_recta')), 'metodo': f['metodo'],
                      'arma2': {k: round(v, 2) for k, v in p['arma2'].items()} if p.get('arma2') else None,
                      'manos': p['pose_def']['manos'] if 'pose_def' in p else [list(f['agarre_celda'])],
                      'hitbox': hb, 'interpolado': p.get('interpolado'), 'mantiene': p.get('mantiene'),
                      'mano_oculta': bool(p.get('espada_detras') or p.get('guardada')),
                      'guardada': bool(p.get('guardada'))})
    Image.fromarray(completa).save(os.path.join(gen, 'hoja_completa.png'))
    nuevas = {}
    for i in range(n):
        p = res[i]['plan']
        if 'pose_nueva' in p:
            nuevas[p['indice']] = p['pose_nueva']
    if nuevas:
        tira_p = np.zeros((CELDA, CELDA * len(nuevas), 4), np.uint8)
        for k, idx in enumerate(sorted(nuevas)):
            tira_p[:, k * CELDA:(k + 1) * CELDA] = nuevas[idx]
        Image.fromarray(tira_p).save(os.path.join(gen, 'poses_nuevas.png'))
    Image.fromarray(capa_h).save(os.path.join(gen, 'capa_arma.png'))
    fps = r['fps']
    meta = {
        'id': rid, 'base_id': r.get('base_id', rid), 'accion': r.get('accion'), 'anim': r['anim'], 'nombre': r['nombre'], 'familia': r['familia'], 'empunadura': r['empunadura'],
        'arma': arma_id, 'fps': fps, 'bucle': r['bucle'], 'n': n, 'duracion_s': round(n / fps, 3),
        'lienzo': [W, H], 'pie': list(PIE_LIENZO), 'columnas': COLS_HOJA, 'filas': filas,
        'cuerpo_celdas': [f['cuerpo'] for f in fotos], 'impacto': r['impacto'],
        'poses_nuevas': {str(k): poses_def(res, k) for k in sorted(nuevas)},
        'cancelable_desde': r.get('cancelable_desde', n), 'recuperacion': [r['impacto'][-1] + 1, n - 1] if r['impacto'] else [],
        'desplazamiento_real_px': {int(k): v for k, v in r.get('desplazamiento_real_px', {}).items()},
        'efectos': r.get('efectos', []), 'empuje': r.get('empuje', 60), 'dano_mult': r.get('dano_mult', 1.0),
        'volteable': not arma.get('asimetrica', False),
        'fotogramas': fotos,
        'origen': {'hoja_maestra': 'produccion_anim/ORIGINAL/heroe_poses.png',
                   'sha256_hoja': sha256(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png')),
                   'arma': f'produccion_anim/datos/armas/{arma_id}.json', 'receta': f'produccion_anim/recetas/{rid}.json',
                   'herramientas': ['tools/anim/producir.py', 'tools/anim/armas.py'], 'modelos_ia': []},
        'generado': ahora(),
    }
    escribir_json(os.path.join(gen, 'meta.json'), meta)
    aseprite_json(gen, meta)
    vista_previa(gen, meta, res)
    registrar('producir', id=rid, arma=arma_id, fotogramas=n,
              metodos=sorted({f['metodo'] for f in fotos}), modelos_ia=[])
    print(f'{rid}/{arma_id}: {n} fotogramas en {os.path.relpath(gen, RAIZ)}')
    return gen


def poses_def(res, idx):
    """Cómo rehacer una pose nueva en otra capa (pelo, ropa...): su celda base, la caja del brazo borrado
    y la inclinación. El juego lo aplica a las hojas de capas al cargarlas."""
    for f in res.values():
        p = f['plan']
        if p.get('indice') == idx:
            return p['pose_def']
    return None


def aseprite_json(gen, meta):
    """Datos de la hoja en el formato de Aseprite (array), para abrirla en Aseprite/LibreSprite o importarla."""
    W, H = meta['lienzo']
    fr = []
    for f in meta['fotogramas']:
        i = f['i']
        fr.append({'filename': f"{meta['anim']} {i}", 'frame': {'x': (i % meta['columnas']) * W, 'y': (i // meta['columnas']) * H, 'w': W, 'h': H},
                   'rotated': False, 'trimmed': False, 'spriteSourceSize': {'x': 0, 'y': 0, 'w': W, 'h': H},
                   'sourceSize': {'w': W, 'h': H}, 'duration': int(round(1000 / meta['fps']))})
    d = {'frames': fr, 'meta': {'app': 'belatross tools/anim', 'image': 'hoja_completa.png', 'format': 'RGBA8888',
                                'size': {'w': meta['columnas'] * W, 'h': meta['filas'] * H}, 'scale': '1',
                                'frameTags': [{'name': meta['anim'], 'from': 0, 'to': meta['n'] - 1, 'direction': 'forward'},
                                              ] + ([{'name': 'impacto', 'from': meta['impacto'][0], 'to': meta['impacto'][-1], 'direction': 'forward'}] if meta['impacto'] else [])}}
    escribir_json(os.path.join(gen, 'hoja_completa.aseprite.json'), d)


def vista_previa(gen, meta, res, esc=4):
    """GIF a tamaño x4 (derecha e izquierda) y tira de fotogramas con número, impacto e hitbox."""
    W, H = meta['lienzo']
    fondo = (58, 66, 86, 255)
    cuadros = []
    for i in range(meta['n']):
        f = res[i]['comp']
        img = Image.new('RGBA', (W * 2, H), fondo)
        a = Image.fromarray(f)
        img.alpha_composite(a, (0, 0))
        img.alpha_composite(a.transpose(Image.FLIP_LEFT_RIGHT), (W, 0))
        d = ImageDraw.Draw(img)
        d.line([0, PIE_LIENZO[1] + 1, W * 2, PIE_LIENZO[1] + 1], fill=(90, 100, 124))
        if i in meta['impacto']:
            d.rectangle([2, 2, 6, 6], fill=(255, 90, 60))
        cuadros.append(img.resize((W * 2 * esc, H * esc), Image.NEAREST).convert('P', palette=Image.ADAPTIVE, colors=64))
    dur = [int(round(1000 / meta['fps']))] * meta['n']
    dur[-1] = 400
    cuadros[0].save(os.path.join(gen, 'vista_previa.gif'), save_all=True, append_images=cuadros[1:], duration=dur, loop=0, disposal=2)
    lenta = [d * 4 for d in dur[:-1]] + [800]
    cuadros[0].save(os.path.join(gen, 'vista_previa_lenta.gif'), save_all=True, append_images=cuadros[1:], duration=lenta, loop=0, disposal=2)
    # tira
    cols = 8
    filas = (meta['n'] + cols - 1) // cols
    e2 = 3
    tira = Image.new('RGBA', (cols * W * e2, filas * (H * e2 + 18)), (40, 46, 62, 255))
    d = ImageDraw.Draw(tira)
    for i in range(meta['n']):
        x, y = (i % cols) * W * e2, (i // cols) * (H * e2 + 18)
        bg = Image.new('RGBA', (W, H), fondo)
        bg.alpha_composite(Image.fromarray(res[i]['comp']))
        tira.alpha_composite(bg.resize((W * e2, H * e2), Image.NEAREST), (x, y + 18))
        f = meta['fotogramas'][i]
        etiqueta = f"{i}  {'NUEVA' if f['pose'] else 'celda ' + str(f['cuerpo'])}  {'CLAVE' if f['tipo'] == 'clave' else 'interm.'}"
        d.text((x + 4, y + 3), etiqueta, fill=(255, 220, 120) if f['tipo'] == 'clave' else (190, 200, 220))
        if f['hitbox']:
            hx, hy, hw, hh = f['hitbox']
            d.rectangle([x + (hx + PIE_LIENZO[0]) * e2, y + 18 + (hy + PIE_LIENZO[1]) * e2,
                         x + (hx + hw + PIE_LIENZO[0]) * e2, y + 18 + (hy + hh + PIE_LIENZO[1]) * e2], outline=(255, 80, 60))
            d.text((x + W * e2 - 60, y + 3), 'IMPACTO', fill=(255, 100, 80))
        gx, gy = f['agarre']
        d.rectangle([x + gx * e2, y + 18 + gy * e2, x + gx * e2 + e2, y + 18 + gy * e2 + e2], outline=(80, 255, 120))
    tira.save(os.path.join(gen, 'tira.png'))


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('id')
    ap.add_argument('--arma')
    a = ap.parse_args()
    producir(a.id, a.arma)
