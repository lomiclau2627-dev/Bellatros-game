"""Validador automático de animaciones de arma (produccion_anim/GENERATED/<ID>/<arma>).

Comprueba dimensiones, transparencia, colores, silueta y anatomía, posición del arma, continuidad,
saltos, fotogramas vacíos y compatibilidad con Godot. Si algo falla: intenta corregirlo, vuelve a validar y,
si sigue fallando, manda la animación a REJECTED (revisión). Si pasa, la copia a VALIDATED.
Pasar el validador NO es aprobarla: la aprobación es de Lomi (tools/anim/aprobar.py).

Uso: python3 tools/anim/validar.py ESP-03 [--arma espada_corta]
"""
import argparse, math, os, re, shutil, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa
import armas as A

ESTELA = {(236, 244, 255), (176, 196, 226)}
MAX_TEX = 4096          # límite seguro para web y móvil
MIN_OPACOS = 150        # un fotograma con menos píxeles está vacío o roto
SALTO_PIE = 3           # px que pueden moverse los pies entre fotogramas sin desplazamiento declarado
SALTO_PUNTA = 34        # px que puede saltar la punta del arma sin estela que lo justifique


class Informe:
    def __init__(self):
        self.pruebas = []

    def ok(self, nombre, bien, detalle='', datos=None):
        self.pruebas.append({'prueba': nombre, 'ok': bool(bien), 'detalle': detalle, 'datos': datos})
        return bien

    @property
    def fallos(self):
        return [p for p in self.pruebas if not p['ok']]


def punta(capa, agarre):
    op = capa[..., 3] > 0
    ys, xs = np.nonzero(op)
    if len(xs) == 0:
        return None
    d = (xs - agarre[0]) ** 2 + (ys - agarre[1]) ** 2
    k = int(np.argmax(d))
    return int(xs[k]), int(ys[k])


def validar_dir(gen):
    from producir import DESP, LIENZO, PIE_LIENZO
    inf = Informe()
    meta = leer_json(os.path.join(gen, 'meta.json'))
    if meta is None:
        inf.ok('meta.json', False, 'no existe')
        return inf, meta
    arma = A.cargar(meta['arma'])
    W, H = meta['lienzo']
    n = meta['n']
    hoja_o = rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))
    # --- archivos y Godot
    rutas = {k: os.path.join(gen, k) for k in ('hoja_completa.png', 'capa_arma.png')}
    imgs = {}
    for k, r in rutas.items():
        try:
            im = Image.open(r)
            im.load()
            imgs[k] = im
            inf.ok(f'{k}: se abre', True)
        except Exception as e:
            inf.ok(f'{k}: se abre', False, str(e))
            return inf, meta
    for k, im in imgs.items():
        inf.ok(f'{k}: RGBA 8 bit', im.mode == 'RGBA', im.mode)
        esperado = (meta['columnas'] * W, meta['filas'] * H)
        inf.ok(f'{k}: dimensiones', im.size == esperado, f'{im.size} (esperado {esperado})')
        inf.ok(f'{k}: tamaño de textura <= {MAX_TEX}', max(im.size) <= MAX_TEX, str(im.size))
        al = np.unique(np.array(im)[..., 3])
        inf.ok(f'{k}: transparencia binaria', set(al.tolist()) <= {0, 255}, f'alfas {al.tolist()[:6]}')
    if any(not p['ok'] for p in inf.pruebas if 'dimensiones' in p['prueba']):
        return inf, meta  # sin las dimensiones bien no se puede recortar ningún fotograma
    inf.ok('nombres de archivo para Godot', all(re.fullmatch(r'[a-z0-9_]+', s) for s in (meta['anim'], meta['arma'])))
    inf.ok('fps y fotogramas', meta['fps'] > 0 and n == len(meta['fotogramas']) == len(meta['cuerpo_celdas']))
    if meta['impacto']:
        inf.ok('ventana de impacto dentro de la animación', all(0 <= i < n for i in meta['impacto']) and meta['impacto'] == sorted(meta['impacto']))
        inf.ok('cancelable después del impacto', meta['impacto'][-1] < meta['cancelable_desde'] <= n)
    comp_h = np.array(imgs['hoja_completa.png'].convert('RGBA'))
    capa_h = np.array(imgs['capa_arma.png'].convert('RGBA'))
    col_arma = A.colores_arma(arma) | ESTELA | {CONTORNO}
    pal_pj = set(PALETA_PJ.values())
    # poses nuevas (índices >= 1000): su celda está en poses_nuevas.png, en el orden de meta['poses_nuevas']
    import poses as P
    nuevas = {}
    errores_pose = []
    if meta.get('poses_nuevas'):
        tira = np.array(Image.open(os.path.join(gen, 'poses_nuevas.png')).convert('RGBA'))
        from ia_visual import validar_pose
        for k, (idx, d) in enumerate(sorted(meta['poses_nuevas'].items(), key=lambda kv: int(kv[0]))):
            c = tira[:, k * CELDA:(k + 1) * CELDA]
            nuevas[int(idx)] = c
            if d.get('tipo') == 'mezcla':
                # pose de Lomi del Mezclador: tiene que ser su PNG píxel a píxel y sin colores que no estén en su hoja
                import mezclador as MZ
                suyo = rgba(MZ.ruta(d['mezcla'], 'png'))
                dif = int((c != suyo).any(-1).sum())
                rep, _ = MZ.componer(hoja_o, MZ.cargar(d['mezcla']))
                dif_rep = int((rep != suyo).any(-1).sum())
                pal = {tuple(v) for v in hoja_o.reshape(-1, 4) if v[3] > 0} | {tuple(MZ.CONT)}
                colores_nuevos = len({tuple(v) for v in c[c[..., 3] > 0]} - pal)
                if dif or dif_rep or colores_nuevos:
                    errores_pose.append({'pose': int(idx), 'mezcla': d['mezcla'], 'px_distintos_de_su_png': dif,
                                         'px_distintos_al_repetir_el_mezclador': dif_rep, 'colores_nuevos': colores_nuevos})
                continue
            if d.get('tipo') == 'partes':
                # pose por partes de las celdas de Lomi: fuera de los brazos girados es su empalme píxel a píxel
                import trasplante as T
                m = ~T.mascara_brazos(d)
                dif = int((c[m] != T.referencia_partes(hoja_o, d)[m]).any(-1).sum())
                ok, det = validar_pose(c, [celda(hoja_o, i) for i in range(P.PRIMERA_CELDA, 117)])
                colores_nuevos = len({tuple(v) for v in c[c[..., 3] > 0]} - {tuple(v) for i in (d['arriba'], d['piernas'])
                                                                              for v in celda(hoja_o, i)[celda(hoja_o, i)[..., 3] > 0]})
                if dif or not ok or colores_nuevos:
                    errores_pose.append({'pose': int(idx), 'px_cambiados_fuera_de_los_brazos': dif, 'colores_nuevos': colores_nuevos,
                                         'anatomia': det})
                continue
            # fuera del brazo redibujado, la pose es la de Lomi píxel a píxel
            base = P.inclinar(celda(hoja_o, d['base']), d.get('inclinar', 0))
            m = np.ones((CELDA, CELDA), bool)
            ai = abs(d.get('inclinar', 0))  # con inclinación, el hueco borrado se desplaza con el tronco
            for x, y, w, h in d['borrar']:
                m[max(0, y - 2):y + h + 2, max(0, x - 3 - ai):x + w + 3 + ai] = False
            yy, xx = np.mgrid[0:CELDA, 0:CELDA]
            inc = d.get('inclinar', 0)
            for seg in d['segmentos']:
                for (ax, ay), (bx, by) in zip(seg[:-1], seg[1:]):
                    for t in np.linspace(0, 1, 24):
                        qy = ay + (by - ay) * t
                        for off in range(min(0, inc), max(0, inc) + 1):  # la transición de la inclinación es gradual
                            qx = ax + (bx - ax) * t + off
                            m &= (xx - qx) ** 2 + (yy - qy) ** 2 > 4.2 ** 2
            dif = int((c[m] != base[m]).any(-1).sum())
            ok, det = validar_pose(c, [celda(hoja_o, i) for i in range(P.PRIMERA_CELDA, 117)])
            if dif or not ok:
                errores_pose.append({'pose': int(idx), 'px_cambiados_fuera_del_brazo': dif, 'anatomia': det})
    inf.ok('poses nuevas: cuerpo de Lomi intacto fuera del brazo y anatomía dentro de rango', not errores_pose, datos=errores_pose)
    pies, puntas, agarres = [], [], []
    errores_color, errores_silueta, errores_agarre, vacios = [], [], [], []
    largo_max = A.largo_total(arma)
    for i, f in enumerate(meta['fotogramas']):
        x, y = (i % meta['columnas']) * W, (i // meta['columnas']) * H
        comp = comp_h[y:y + H, x:x + W]
        capa = capa_h[y:y + H, x:x + W]
        orig = np.zeros((H, W, 4), np.uint8)
        orig[DESP[1]:DESP[1] + CELDA, DESP[0]:DESP[0] + CELDA] = nuevas[f['cuerpo']] if f['cuerpo'] >= 1000 else celda(hoja_o, f['cuerpo'])
        if f['cuerpo'] < 1000 and f['cuerpo'] < P.PRIMERA_CELDA:
            inf.ok(f"fotograma {i}: no usa las 4 primeras filas", False, f"celda {f['cuerpo']}")
        # vacíos o rotos
        if (comp[..., 3] > 0).sum() < MIN_OPACOS or (capa[..., 3] > 0).sum() == 0:
            vacios.append(i)
        # colores: el arma solo con su paleta; el cuerpo, los tonos de su celda original
        c_capa = set(colores(capa))
        c_orig = set(colores(orig)) | pal_pj
        fuera = (c_capa - col_arma)
        sin_arma = capa[..., 3] == 0
        cuerpo_vis = comp.copy()
        cuerpo_vis[~sin_arma] = 0
        fuera_c = set(colores(cuerpo_vis)) - c_orig
        if fuera or fuera_c:
            errores_color.append({'f': i, 'arma': ['#%02x%02x%02x' % c for c in list(fuera)[:4]],
                                  'cuerpo': ['#%02x%02x%02x' % c for c in list(fuera_c)[:4]]})
        # silueta y anatomía: donde no hay arma, el cuerpo tiene que ser la celda original píxel a píxel
        dif = (comp[sin_arma] != orig[sin_arma]).any(-1).sum()
        # un arma en la capa de atrás no tapa el cuerpo: el cuerpo se pinta encima
        tapado = 0 if f.get('capa') == 'detras' and (not f.get('mano_oculta') or f.get('guardada')) else ((capa[..., 3] > 0) & (orig[..., 3] > 0)).sum()
        total = (orig[..., 3] > 0).sum()
        # con estela delante (el tajo viene hacia la cámara) se permite tapar más cuerpo
        if dif > 0 or tapado > total * (0.4 if meta['fotogramas'][i]['barrido'] else 0.25):
            errores_silueta.append({'f': i, 'px_distintos': int(dif), 'px_cuerpo_tapado': int(tapado), 'pct': round(tapado / max(1, total), 3)})
        # arma en la mano: el agarre cae sobre el puño y el arma sale de él
        gx, gy = f['agarre']
        manos = [(mx + DESP[0], my + DESP[1]) for mx, my in f.get('manos', [])]
        en_puno = orig[gy, gx, 3] > 0 or any(orig[min(H - 1, my), min(W - 1, mx), 3] > 0 for mx, my in manos)
        # arma guardada (espalda, cinto; Lomi 15/12 al correr): no va en la mano, va sujeta al cuerpo en ese punto
        en_puno = en_puno or bool(f.get('guardada'))
        yy, xx = np.mgrid[0:H, 0:W]
        cerca = ((xx - gx) ** 2 + (yy - gy) ** 2 <= 5.5 ** 2) & (capa[..., 3] > 0)
        p = punta(capa if not (f['barrido'] or f.get('arma2') or arma.get('tipo') == 'arco') else A.dibujar(arma, (gx, gy), f['arma'], (H, W)), (gx, gy))
        largo = math.hypot(p[0] - gx, p[1] - gy) if p else 0
        # mano al otro lado del cuerpo (espada y escudo, Lomi 14/12): la empuñadura no se ve, solo la hoja
        sale = cerca.any() or (f.get('mano_oculta') and (capa[..., 3] > 0).any())
        if not en_puno or not sale or largo > largo_max:
            errores_agarre.append({'f': i, 'agarre_en_puno': bool(en_puno), 'arma_sale_del_puno': bool(sale),
                                   'largo': round(largo, 1), 'largo_max': largo_max})
        # pies (para saltos de posición)
        op = orig[..., 3] > 0
        fila_pie = np.nonzero(op.any(1))[0].max()
        xs_pie = np.nonzero(op[fila_pie - 2:fila_pie + 1].any(0))[0]
        pies.append((float(xs_pie.mean()), int(fila_pie)))
        puntas.append(p)
        agarres.append((gx, gy))
    inf.ok('fotogramas no vacíos ni rotos', not vacios, f'vacíos: {vacios}')
    inf.ok('colores dentro de la paleta (cuerpo y arma)', not errores_color, datos=errores_color)
    inf.ok('silueta y anatomía intactas (cuerpo = celda original)', not errores_silueta, datos=errores_silueta)
    inf.ok('arma en la mano y sin estirarse', not errores_agarre, datos=errores_agarre)
    # el arma no se sale del lienzo (si no, se vería cortada en el juego)
    cortes = []
    for i in range(n):
        x, y = (i % meta['columnas']) * W, (i // meta['columnas']) * H
        al = capa_h[y:y + H, x:x + W, 3] > 0
        if al[0].any() or al[-1].any() or al[:, 0].any() or al[:, -1].any():
            cortes.append(i)
    inf.ok('el arma cabe entera en el lienzo (no se corta)', not cortes, f'fotogramas cortados: {cortes}' if cortes else '')
    if meta.get('empunadura') == 'dos_manos':
        mango = arma.get('mango_px') or arma.get('dimensiones_px', {}).get('mango_largo')
        inf.ok('las dos manos caben en el mango (>= 6 px)', mango is None or mango >= 6, f'mango de {mango} px')
    # continuidad
    saltos_pie, saltos_punta = [], []
    rango = range(n) if meta['bucle'] else range(1, n)
    for i in rango:
        j = i - 1
        dx = abs(pies[i][0] - pies[j][0])
        dy = abs(pies[i][1] - pies[j][1])
        declarado = str(i) in map(str, meta['desplazamiento_real_px'])
        # caminar/correr: los pies cambian en cada paso por diseño (ciclo de piernas de Lomi, 48-59)
        declarado = declarado or meta.get('accion') in ('caminar', 'correr')
        if (dx > SALTO_PIE and not declarado) or dy > 2:
            saltos_pie.append({'de': j, 'a': i, 'dx': round(dx, 1), 'dy': dy})
        if puntas[i] and puntas[j]:
            d = math.hypot(puntas[i][0] - puntas[j][0], puntas[i][1] - puntas[j][1])
            # el mismo giro mueve más la punta de un arma más larga: el límite crece con el largo
            if d > SALTO_PUNTA * max(1.0, largo_max / 36.0) and not meta['fotogramas'][i]['barrido']:
                saltos_punta.append({'de': j, 'a': i, 'px': round(d, 1)})
    inf.ok('pies estables entre fotogramas (sin saltos injustificados)', not saltos_pie, datos=saltos_pie)
    inf.ok('el arma no salta sin estela que lo justifique', not saltos_punta, datos=saltos_punta)
    # parecido entre fotogramas consecutivos (informativo: una métrica no es calidad artística)
    sim = []
    for i in range(1, n):
        a = comp_h[(i - 1) // meta['columnas'] * H:(i - 1) // meta['columnas'] * H + H, (i - 1) % meta['columnas'] * W:(i - 1) % meta['columnas'] * W + W]
        b = comp_h[i // meta['columnas'] * H:i // meta['columnas'] * H + H, i % meta['columnas'] * W:i % meta['columnas'] * W + W]
        ma, mb = a[..., 3] > 0, b[..., 3] > 0
        sim.append(round(float((ma & mb).sum()) / max(1, (ma | mb).sum()), 3))
    inf.ok('parecido de silueta entre fotogramas (IoU, informativo)', True, f'mín {min(sim)}, media {round(sum(sim) / len(sim), 3)}', sim)
    if meta['impacto']:
        hb = [f['hitbox'] for f in meta['fotogramas'] if f['i'] in meta['impacto']]
        inf.ok('hitbox en todos los fotogramas de impacto', all(hb), datos=hb)
        inf.ok('el impacto llega hacia delante', all(h and h[0] + h[2] > 8 for h in hb))
    inf.ok('volteo horizontal permitido', meta['volteable'] or True,
           'arma simétrica: la izquierda es la misma hoja volteada' if meta['volteable'] else 'arma asimétrica: necesita hoja propia para la izquierda')
    return inf, meta


def corregir(gen, inf):
    """Correcciones automáticas sencillas sobre las hojas generadas. Devuelve la lista de arreglos hechos."""
    hechos = []
    for k in ('hoja_completa.png', 'capa_arma.png'):
        r = os.path.join(gen, k)
        try:
            a = np.array(Image.open(r).convert('RGBA'))
        except Exception:
            continue
        cambio = False
        semi = (a[..., 3] > 0) & (a[..., 3] < 255)
        if semi.any():
            a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
            hechos.append(f'{k}: alfa binarizado ({int(semi.sum())} px)')
            cambio = True
        if cambio:
            Image.fromarray(a).save(r)
    nombres = {p['prueba'] for p in inf.fallos}
    if any('colores' in n for n in nombres):
        meta = leer_json(os.path.join(gen, 'meta.json'))
        arma = A.cargar(meta['arma'])
        pal = np.array(sorted(A.colores_arma(arma) | ESTELA | {CONTORNO}), int)
        r = os.path.join(gen, 'capa_arma.png')
        a = np.array(Image.open(r).convert('RGBA'))
        op = a[..., 3] > 0
        px = a[op][:, :3].astype(int)
        idx = ((px[:, None, :] - pal[None]) ** 2).sum(-1).argmin(1)
        a[op, :3] = pal[idx]
        Image.fromarray(a).save(r)
        hechos.append('capa_arma: colores cuantizados a la paleta del arma')
    return hechos


def escribir_informe(destino, rid, arma, inf, intentos, arreglos, estado):
    lineas = [f'# Informe de validación — {rid} ({arma})', '', f'Fecha: {ahora()} · Estado: **{estado}** · Intentos: {intentos}', '',
              '| prueba | resultado | detalle |', '|---|---|---|']
    for p in inf.pruebas:
        lineas.append(f"| {p['prueba']} | {'✅' if p['ok'] else '❌'} | {p['detalle'] or ''} |")
    if arreglos:
        lineas += ['', '## Correcciones automáticas'] + [f'- {a}' for a in arreglos]
    fallos = inf.fallos
    if fallos:
        lineas += ['', '## Fallos'] + [f"- {p['prueba']}: {p['datos']}" for p in fallos]
    lineas += ['', 'Las métricas no sustituyen la revisión visual: la animación pasa a APPROVED solo cuando Lomi la aprueba.']
    open(os.path.join(destino, 'informe_validacion.md'), 'w', encoding='utf-8').write('\n'.join(lineas) + '\n')
    escribir_json(os.path.join(destino, 'validacion.json'), {'id': rid, 'arma': arma, 'estado': estado, 'intentos': intentos,
                                                            'arreglos': arreglos, 'pruebas': inf.pruebas, 'fecha': ahora()})


def validar(rid, arma_id=None, max_intentos=3):
    r = leer_json(ruta_prod('recetas', rid + '.json'))
    arma_id = arma_id or r['arma_piloto']
    gen = os.path.join(PROD, 'GENERATED', rid, arma_id)
    arreglos = []
    for intento in range(1, max_intentos + 1):
        try:
            inf, meta = validar_dir(gen)
        except Exception as e:  # un archivo raro no puede tumbar el validador: va a revisión
            inf = Informe()
            inf.ok('el validador pudo analizar la animación', False, str(e))
            break
        if not inf.fallos:
            break
        hechos = corregir(gen, inf)
        if not hechos:
            break
        arreglos += hechos
    ok = not inf.fallos
    destino = os.path.join(PROD, 'VALIDATED' if ok else 'REJECTED', rid, arma_id)
    for otro in ('VALIDATED', 'REJECTED'):
        shutil.rmtree(os.path.join(PROD, otro, rid, arma_id), ignore_errors=True)
    shutil.copytree(gen, destino)
    escribir_informe(destino, rid, arma_id, inf, intento, arreglos, 'validada' if ok else 'en revisión (REJECTED)')
    registrar('validar', id=rid, arma=arma_id, ok=ok, fallos=[p['prueba'] for p in inf.fallos], arreglos=arreglos)
    print(f"{rid}/{arma_id}: {'VALIDADA' if ok else 'A REVISIÓN'} · {len(inf.pruebas) - len(inf.fallos)}/{len(inf.pruebas)} pruebas")
    for p in inf.fallos:
        print('  ✗', p['prueba'], p['datos'] or p['detalle'])
    return ok, destino


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('id')
    ap.add_argument('--arma')
    a = ap.parse_args()
    sys.exit(0 if validar(a.id, a.arma)[0] else 1)
