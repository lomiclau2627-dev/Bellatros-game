"""Auditor de animaciones de Belatross: comprobaciones automáticas (capa 1 del sistema de auditoría).

Es INDEPENDIENTE del productor (producir.py / validar.py): no reutiliza su informe, vuelve a medir
desde los fotogramas generados y la hoja de Lomi. NO modifica nada del juego ni de producción:
solo escribe informes en produccion_anim/AUDITORIA/ (o en --salida).

Las comprobaciones automáticas no bastan para aprobar: el estado final lo pone la revisión visual
(revision_manual.json), que el informe combina con estas medidas. Ver tools/anim/auditor/PROCEDIMIENTO.md.

Uso:
  python3 tools/anim/auditor/auditor.py                 # todas las animaciones de GENERATED
  python3 tools/anim/auditor/auditor.py --ids ESC-06    # solo algunas
  python3 tools/anim/auditor/auditor.py --json          # vuelca el resultado en stdout
"""
import argparse, glob, json, math, os, sys
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..', '..'))
PROD = os.path.join(RAIZ, 'produccion_anim')
GEN = os.path.join(PROD, 'GENERATED')
HOJA = os.path.join(RAIZ, 'assets', 'sprites', 'heroe_poses.png')
HOJA_NUEVAS = os.path.join(RAIZ, 'assets', 'sprites', 'armas', 'cuerpo_armas.png')
CATALOGO = os.path.join(RAIZ, 'animaciones', 'armas', 'catalogo.json')
SALIDA = os.path.join(PROD, 'AUDITORIA')

CELDA, COLS = 72, 12
DESP = (28, 24)                      # celda de 72 dentro del lienzo 128x96
PALETA = {(245, 245, 251), (200, 200, 206), (150, 150, 156), (95, 95, 101), (40, 40, 46), (22, 20, 30)}
PRIMERA_FILA_VALIDA = 48             # norma de Lomi: solo desde la fila 5
EJE_CUERPO_X = 36                    # eje del cuerpo en la celda (mirando a la derecha)

# Umbrales (ajustables; documentados en PROCEDIMIENTO.md)
U = {
    'area_rel': 0.12,         # variación de área del cuerpo frente a su celda de origen
    'salto_pie': 3,           # px que pueden moverse los pies sin desplazamiento declarado
    'giro_max': 100,          # grados que puede girar el arma entre dos fotogramas sin estela
    'cara_px': 6,             # px del arma/estela delante de la cara para avisar
    'escudo_detras_x': 32,    # x (celda) por debajo de la cual el escudo queda a la espalda
    'cabeza_px': 4,           # px de brazo que pueden cambiar dentro de la cabeza
}

CATEGORIAS = ['integridad', 'anatomia', 'estilo', 'biomecanica', 'combate', 'perspectiva', 'continuidad']


def rgba(p):
    return np.array(Image.open(p).convert('RGBA'))


def celda(hoja, i):
    x, y = (i % COLS) * CELDA, (i // COLS) * CELDA
    return hoja[y:y + CELDA, x:x + CELDA]


def caja(mask):
    ys, xs = np.nonzero(mask)
    if len(xs) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())


class Hallazgos:
    def __init__(self):
        self.l = []

    def add(self, cat, grav, texto, f=None, datos=None):
        # grav: 'grave' (bloquea), 'media' (corregible), 'aviso' (revisar a ojo)
        self.l.append({'categoria': cat, 'gravedad': grav, 'fotogramas': f, 'texto': texto, 'datos': datos})


def caja_cabeza(silueta, cuerpo):
    """Caja de la cabeza: filas de arriba del cuerpo, centrada en la coronilla (no incluye brazos alzados)."""
    b = caja(cuerpo if cuerpo.sum() else silueta)
    if b is None:
        return None
    x0, y0, x1, y1 = b
    top = np.nonzero(cuerpo[y0:y0 + 3].any(axis=0))[0]
    if len(top) == 0:
        return None
    cx = int(round(top.mean()))
    return max(0, cx - 9), y0, cx + 9, y0 + 15



def referencia_con_piezas(T, hoja, v):
    """referencia_partes + las piezas pegadas de otras celdas (cabeza de otra celda, etc.), sin girar brazos.
    Así, con una cabeza trasplantada, el chequeo de «brazo en la cara» compara con esa cabeza y no con la vieja."""
    if not v.get('piezas'):
        return T.referencia_partes(hoja, v)
    import poses as P
    sin = dict(v); sin['inclinar'] = 0
    c = T.referencia_partes(hoja, sin).copy()
    for pz in v['piezas']:
        src = celda(hoja, pz['celda'])
        ox, oy = pz['mover']
        for y, x0, x1 in pz['quitar']:
            c[y, x0:x1 + 1] = 0
        for y, x0, x1 in pz['copiar']:
            for x in range(x0, x1 + 1):
                if 0 <= y + oy < CELDA and 0 <= x + ox < CELDA and src[y, x, 3] > 0:
                    if not (pz.get('debajo') and c[y + oy, x + ox, 3] > 0):
                        c[y + oy, x + ox] = src[y, x]
    if v.get('inclinar'):
        c = P.inclinar(c, v['inclinar'], desde=v.get('inclinar_desde', 28))
    return c

def cuerpo_de(idx, hoja, nuevas):
    if idx >= 1000:
        k = idx - 1000
        return celda(nuevas, k) if nuevas is not None and (k // COLS) * CELDA < nuevas.shape[0] else None
    return celda(hoja, idx)


def stats_cuerpo(c):
    m = c[..., 3] > 0
    b = caja(m)
    if b is None:
        return None
    x0, y0, x1, y1 = b
    cabeza = m[y0:y0 + 12]
    anchos = cabeza.sum(axis=1)
    return {'area': int(m.sum()), 'alto': y1 - y0 + 1, 'ancho': x1 - x0 + 1, 'caja': b,
            'cabeza_ancho': int(anchos.max()) if len(anchos) else 0}


def auditar(gen, hoja, nuevas, estados):
    meta = json.load(open(os.path.join(gen, 'meta.json')))
    rid = meta['id']
    H = Hallazgos()
    fot = meta.get('fotogramas', [])
    n = meta.get('n', len(fot))
    fs = sorted(glob.glob(os.path.join(gen, 'fotogramas', 'f*.png')))
    W, Hh = meta.get('lienzo', [128, 96])

    # ---------------- integridad
    if len(fs) != n:
        H.add('integridad', 'grave', f'{len(fs)} fotogramas en disco y {n} en meta.json')
    frames = []
    for i, f in enumerate(fs):
        a = rgba(f)
        if a.shape[:2] != (Hh, W):
            H.add('integridad', 'grave', f'tamaño {a.shape[1]}x{a.shape[0]} (se espera {W}x{Hh})', [i])
        al = np.unique(a[..., 3])
        if not set(al.tolist()) <= {0, 255}:
            H.add('integridad', 'media', 'semitransparencias (el pixel art es alfa 0/255)', [i])
        if (a[..., 3] > 0).sum() < 150:
            H.add('integridad', 'grave', 'fotograma vacío o casi vacío', [i])
        frames.append(a)
    capa_hoja = os.path.join(gen, 'capa_arma.png')
    capas = []
    if os.path.exists(capa_hoja):
        ch = rgba(capa_hoja)
        cols = meta.get('columnas', 8)
        for i in range(len(frames)):
            x, y = (i % cols) * W, (i // cols) * Hh
            capas.append(ch[y:y + Hh, x:x + W])
    else:
        H.add('integridad', 'media', 'sin capa_arma.png: no se puede separar cuerpo y arma')
        capas = [np.zeros_like(fr) for fr in frames]

    # cuerpo visible = fotograma donde no hay arma
    cuerpos = []
    for fr, ca in zip(frames, capas):
        m = (fr[..., 3] > 0) & (ca[..., 3] == 0)
        cuerpos.append(m)

    # ---------------- estilo: colores del cuerpo
    for i, (fr, m) in enumerate(zip(frames, cuerpos)):
        px = fr[m][:, :3]
        if len(px):
            u = {tuple(int(v) for v in c) for c in np.unique(px, axis=0)}
            fuera = u - PALETA
            if fuera:
                H.add('estilo', 'media', f'{len(fuera)} colores fuera de la paleta de Lomi en el cuerpo '
                      '(rompen el recoloreado de piel)', [i], sorted(fuera)[:6])

    # ---------------- anatomía: celdas de cuerpo
    poses_nuevas = meta.get('poses_nuevas', {}) or {}
    for idx in sorted(set(meta.get('cuerpo_celdas', []))):
        if idx < 1000 and idx < PRIMERA_FILA_VALIDA:
            H.add('anatomia', 'grave', f'usa la celda {idx}, de las 4 primeras filas (prohibido por Lomi)')
        c = cuerpo_de(idx, hoja, nuevas)
        if c is None:
            H.add('integridad', 'media', f'no encuentro el cuerpo {idx} en cuerpo_armas.png')
            continue
        s = stats_cuerpo(c)
        info = poses_nuevas.get(str(idx))
        if idx >= 1000 and info:
            origen = info.get('arriba', info.get('base'))
            if origen is not None and origen < PRIMERA_FILA_VALIDA:
                H.add('anatomia', 'grave', f'pose {idx}: tronco de la celda {origen} (filas 1-4)')
            so = stats_cuerpo(celda(hoja, origen)) if origen is not None else None
            if so and s:
                rel = (s['area'] - so['area']) / so['area']
                if abs(rel) > U['area_rel']:
                    H.add('anatomia', 'media', f'pose {idx}: el cuerpo tiene {rel:+.0%} de área frente a su celda '
                          f'{origen} (miembros alargados, engordados o recortados)', None,
                          {'area': s['area'], 'area_origen': so['area']})
            if info.get('brazo_nuevo'):
                H.add('anatomia', 'aviso', f'pose {idx}: brazo dibujado de cero (permitido por Lomi el 14/12); '
                      'revisar a ojo grosor, largo, codo y puño frente a su hoja')
            if info.get('tipo') != 'partes':
                H.add('anatomia', 'media', f'pose {idx}: brazo redibujado con el método antiguo (poses.py), '
                      'que Lomi rechazó el 13/12; rehacer por partes de sus celdas')
            pi = info.get('piernas')
            if pi is not None and origen is not None and pi != origen:
                pass  # empalme por la cintura: normal según la norma de Lomi

    # ---------------- anatomía: brazos dentro de la zona de la cabeza (Lomi 14/12: «los brazos nacen del
    # hombro, no de la cara»). Se compara cada pose por partes con sus celdas sin tocar.
    pn_ruta = os.path.join(gen, 'poses_nuevas.png')
    if os.path.exists(pn_ruta) and poses_nuevas:
        try:
            sys.path.insert(0, os.path.join(RAIZ, 'tools', 'anim'))
            import trasplante as T
            pn = rgba(pn_ruta)
            for i, k in enumerate(sorted(poses_nuevas, key=int)):
                v = poses_nuevas[k]
                if v.get('tipo') != 'partes' or pn.shape[1] < (i + 1) * CELDA:
                    continue
                c = pn[:, i * CELDA:(i + 1) * CELDA]
                ref = referencia_con_piezas(T, hoja, v)
                hb = caja_cabeza(ref[..., 3] > 0, ref[..., 3] > 0)
                if hb is None:
                    continue
                x0, y0, x1, y1 = hb
                z = (slice(y0, y0 + 17), slice(max(0, x0 - 1), x1 + 2))
                dif = (c[z] != ref[z]).any(-1) & ((c[z][..., 3] > 0) | (ref[z][..., 3] > 0))
                # Quitar un brazo (entrada 'solo_quitar' o polígono 'quitar') no es «brazo en la cara»:
                # se descuentan los píxeles dentro de los polígonos de borrado.
                quitar = [b.get('quitar') for b in (v.get('brazos_nuevos') or []) if b and b.get('quitar')]
                if quitar:
                    from PIL import Image as _I, ImageDraw as _D
                    mk = _I.new('L', (CELDA, CELDA), 0)
                    for pol in quitar:
                        _D.Draw(mk).polygon([tuple(q) for q in pol], fill=1)
                    dif &= ~(np.array(mk, bool)[z])
                if int(dif.sum()) > U['cabeza_px']:
                    H.add('anatomia', 'media', f'pose {k}: {int(dif.sum())} px cambiados dentro de la cabeza: '
                          'brazo por delante de la cara o naciendo de ella (debe nacer del hombro)')
        except Exception as e:  # la comprobación no debe tumbar el resto
            H.add('integridad', 'aviso', f'no pude comparar las poses con la cabeza original: {e}')

    # ---------------- continuidad
    pies = []
    for m in cuerpos:
        b = caja(m)
        if b is None:
            pies.append(None)
            continue
        fila = m[b[3] - 2:b[3] + 1]
        xs = np.nonzero(fila.any(axis=0))[0]
        pies.append((int(xs.min()), int(xs.max()), b[3]))
    desp = meta.get('desplazamiento_real_px') or {}
    for i in range(1, len(pies)):
        a, b = pies[i - 1], pies[i]
        if a and b and not desp:
            d = max(abs(a[0] - b[0]), abs(a[1] - b[1]), abs(a[2] - b[2]))
            if d > U['salto_pie']:
                H.add('continuidad', 'media', f'los pies saltan {d} px entre f{i-1} y f{i} sin desplazamiento declarado',
                      [i - 1, i])
    for i in range(1, len(cuerpos)):
        a, b = cuerpos[i - 1], cuerpos[i]
        inter = (a & b).sum()
        uni = (a | b).sum()
        if uni and inter / uni < 0.45:
            H.add('continuidad', 'aviso', f'cambio brusco de silueta entre f{i-1} y f{i} '
                  f'(coinciden {inter/uni:.0%}); falta un intermedio o es un corte deliberado', [i - 1, i])
    ang = [((f.get('arma') or {}).get('angulo')) for f in fot]
    barr = [bool(f.get('barrido')) for f in fot]
    imp = set(meta.get('impacto') or [])
    for i in range(1, len(ang)):
        if ang[i] is None or ang[i - 1] is None:
            continue
        d = abs((ang[i] - ang[i - 1] + 180) % 360 - 180)
        if d > U['giro_max'] and not (barr[i] or barr[i - 1]):
            H.add('continuidad', 'media', f'el arma gira {d:.0f}° de golpe entre f{i-1} y f{i} sin estela '
                  '(se teletransporta)', [i - 1, i])
    capa = [f.get('capa') for f in fot]
    for i in range(1, len(capa)):
        if capa[i] != capa[i - 1] and ang[i] is not None and ang[i - 1] is not None:
            d = abs((ang[i] - ang[i - 1] + 180) % 360 - 180)
            if d < 25:
                H.add('perspectiva', 'aviso', f'el arma pasa de {capa[i-1]} a {capa[i]} del cuerpo entre f{i-1} y f{i} '
                      f'girando solo {d:.0f}°: comprobar que el cambio de plano está justificado', [i - 1, i])

    # ---------------- combate
    accion = meta.get('accion') or ''
    estela_fuera = [i for i, b in enumerate(barr) if b and i not in imp and (i + 1) not in imp]
    if estela_fuera:
        H.add('combate', 'media', 'estela de golpe fuera de la ventana de impacto (en la anticipación o la '
              'recuperación se lee como un ataque)', estela_fuera)
    if accion == 'bloqueo' and any(barr):
        H.add('combate', 'media', 'el bloqueo dibuja estela de golpe: un bloqueo no barre, frena',
              [i for i, b in enumerate(barr) if b])
    if meta.get('empunadura') == 'con_escudo':
        detras = []
        for i, f in enumerate(fot):
            ag2 = (f.get('pose') or {}).get('agarre2')
            if ag2 is None:
                ag2 = (poses_nuevas.get(str(f.get('cuerpo'))) or {}).get('agarre2')
            if ag2 is not None and ag2[0] < U['escudo_detras_x']:
                detras.append(i)
        if detras:
            grav = 'grave' if accion in ('bloqueo', 'guardia') and len(detras) > len(fot) // 2 else 'media'
            H.add('combate', grav, 'el escudo queda a la espalda del personaje (no está entre él y la amenaza)',
                  detras)

    # ---------------- perspectiva: arma o estela pintada encima de la cara
    cara = {}
    for i, (fr, ca, m) in enumerate(zip(frames, capas, cuerpos)):
        hb = caja_cabeza(fr[..., 3] > 0, m)
        if hb is None:
            continue
        x0, y0, x1, y1 = hb
        zona = (slice(y0, y1 + 1), slice(x0, x1 + 1))
        encima = (ca[zona][..., 3] > 0) & np.all(fr[zona][..., :3] == ca[zona][..., :3], axis=-1) \
            & (fr[zona][..., 3] > 0)
        k = int(encima.sum())
        if k >= U['cara_px']:
            cara[i] = k
    if cara:
        H.add('perspectiva', 'aviso', f'el arma o la estela tapan la cara en {len(cara)} fotogramas '
              f'(máx. {max(cara.values())} px): confirmar que la profundidad lo justifica y que no hay '
              'cara por delante del arma en otro fotograma', sorted(cara))

    return meta, H


def agrupar(H):
    porcat = {c: [] for c in CATEGORIAS}
    for h in H.l:
        porcat.setdefault(h['categoria'], []).append(h)
    return porcat


def estado_auto(H):
    g = [h['gravedad'] for h in H.l]
    if 'grave' in g:
        return 'RECHAZADA'
    if 'media' in g:
        return 'CORREGIBLE'
    return 'APROBABLE (falta revisión visual)'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--ids')
    ap.add_argument('--salida', default=SALIDA)
    ap.add_argument('--json', action='store_true')
    a = ap.parse_args()
    hoja = rgba(HOJA)
    nuevas = rgba(HOJA_NUEVAS) if os.path.exists(HOJA_NUEVAS) else None
    try:
        cat = json.load(open(CATALOGO))
        estados = {v['id']: v.get('estado') for v in cat['animaciones'].values()}
    except Exception:
        estados = {}
    ids = set(a.ids.split(',')) if a.ids else None
    res = {}
    for mp in sorted(glob.glob(os.path.join(GEN, '*', '*', 'meta.json'))):
        gen = os.path.dirname(mp)
        rid = os.path.basename(os.path.dirname(gen))
        if ids and rid not in ids:
            continue
        meta, H = auditar(gen, hoja, nuevas, estados)
        res[rid] = {'nombre': meta.get('nombre'), 'arma': meta.get('arma'), 'accion': meta.get('accion'),
                    'estado_juego': estados.get(rid), 'estado_auto': estado_auto(H), 'hallazgos': H.l}
    os.makedirs(a.salida, exist_ok=True)
    with open(os.path.join(a.salida, 'auditoria_auto.json'), 'w') as f:
        json.dump(res, f, ensure_ascii=False, indent=1)
    if a.json:
        print(json.dumps(res, ensure_ascii=False, indent=1))
    else:
        for rid, r in res.items():
            c = {}
            for h in r['hallazgos']:
                c[h['gravedad']] = c.get(h['gravedad'], 0) + 1
            print(f"{rid:10s} {r['estado_juego'] or '-':9s} auto={r['estado_auto']:12s} {c}")


if __name__ == '__main__':
    main()
