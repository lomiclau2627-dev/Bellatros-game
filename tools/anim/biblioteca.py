"""Biblioteca maestra de poses de Belatross (produccion_anim/biblioteca).

Cada pose tiene ficha (poses/<ID>.json), imagen por versión (poses/<ID>/vN.png) y entrada en el índice
(biblioteca.json). Tipos:
  original  - celda de heroe_poses.png de Lomi (fila 5 en adelante, celda 48+), copiada: el original no se toca.
  derivada  - construida por partes con poses.py sobre una pose original (brazos, inclinación...). Su
              «construccion» es el mismo spec que usan las recetas, así que se puede rehacer siempre igual.
Las recetas pueden pedir una pose por su identificador ("cuerpo": "ATQ-004"); producir.py la resuelve aquí.
Una animación aprobada fija la versión de cada pose que usa (fijadas.json): un cambio posterior de la pose no
la toca hasta que se apruebe de nuevo.

Uso:
  python3 tools/anim/biblioteca.py iniciar            da de alta originales y migra las derivadas en uso
  python3 tools/anim/biblioteca.py listar [--cat ATQ] [--arma espada] [--emp dos_manos]
  python3 tools/anim/biblioteca.py nueva --cat HAB --desc "..." --spec '{...}' [--arma ..] [--emp ..] [--orient '{"angulo":0}']
  python3 tools/anim/biblioteca.py version ATQ-004 --spec '{...}'     nueva versión (la anterior se conserva)
  python3 tools/anim/biblioteca.py aprobar ATQ-004 [--version 2]
  python3 tools/anim/biblioteca.py hoja [--cat ATQ] [--estado borrador] [--salida ruta.png]
  python3 tools/anim/biblioteca.py relaciones          recalcula «usada en» y anteriores/posteriores
"""
import argparse, glob, json, os, re, sys
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa

BIB = os.path.join(PROD, 'biblioteca')
POSES = os.path.join(BIB, 'poses')
INDICE = os.path.join(BIB, 'biblioteca.json')
FIJADAS = os.path.join(BIB, 'fijadas.json')
CATEGORIAS = {'GUA': 'Guardia', 'MOV': 'Movimiento', 'ATQ': 'Ataques', 'DEF': 'Defensa', 'SAL': 'Saltos',
              'DAN': 'Daño', 'REC': 'Recuperación', 'HAB': 'Habilidades especiales'}
SIMILITUD_DUPLICADO = 0.97
BARRIDOS = set(range(120, 128))  # celdas de estela (smear) de la hoja: no son poses del cuerpo


# ------------------------------------------------------------------ acceso

def ficha(pid):
    return leer_json(os.path.join(POSES, pid + '.json'))


def guardar(f):
    escribir_json(os.path.join(POSES, f['id'] + '.json'), f)
    idx = leer_json(INDICE, {'version': 1, 'poses': {}})
    idx['poses'][f['id']] = {k: f.get(k) for k in ('categoria', 'descripcion', 'tipo', 'estado', 'version_actual',
                                                     'empunadura', 'armas_compatibles', 'origen')}
    idx['actualizado'] = ahora()
    escribir_json(INDICE, idx)


def todas():
    return [leer_json(r) for r in sorted(glob.glob(os.path.join(POSES, '*.json')))]


def nuevo_id(cat):
    n = [int(f['id'].split('-')[1]) for f in todas() if f['id'].startswith(cat + '-')]
    return f'{cat}-{(max(n) + 1 if n else 1):03d}'


def version(f, v=None):
    v = v or f['version_actual']
    return next(x for x in f['versiones'] if x['v'] == v)


def resolver(pid, rid=None):
    """Lo que producir.py necesita para una pose: número de celda (original) o spec (derivada).
    Si la receta rid está aprobada con esta pose fijada, se usa esa versión."""
    f = ficha(pid)
    if f is None:
        raise KeyError(f'la pose {pid} no está en la biblioteca')
    v = leer_json(FIJADAS, {}).get(rid, {}).get(pid) if rid else None
    ver = version(f, v)
    return ver['celda'] if f['tipo'] == 'original' else ver['construccion']


def resolver_receta(r):
    """Copia de la receta con los identificadores de pose cambiados por su celda o spec."""
    r = json.loads(json.dumps(r))
    for k in r['claves']:
        if isinstance(k.get('cuerpo'), str):
            k['pose_id'] = k['cuerpo']
            k['cuerpo'] = resolver(k['cuerpo'], r['id'])
    return r


# ------------------------------------------------------------------ construir y validar

def hoja_maestra():
    return rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))


def construir(spec, orient=None):
    """Imagen 72x72 y definición de una pose derivada (mismo código que usan las animaciones)."""
    from producir import pose_nueva
    c, puno, idx, defi = pose_nueva(hoja_maestra(), spec, orient or {'angulo': 0})
    return c, idx, defi


def validar_pose_bib(c, defi=None, excluir=None):
    """Una pose solo entra si pasa: anatomía (alto, pies, paleta, contorno, parecido con las de Lomi),
    cuerpo de Lomi intacto fuera de lo redibujado y que no sea un duplicado de otra pose."""
    from ia_visual import validar_pose
    import poses as P
    hoja = hoja_maestra()
    refs = [celda(hoja, i) for i in range(P.PRIMERA_CELDA, 120)]
    ok, det = validar_pose(c, refs)
    pruebas = {'anatomía y paleta': ok}
    if defi:
        base = P.inclinar(celda(hoja, defi['base']), defi.get('inclinar', 0))
        m = np.ones((CELDA, CELDA), bool)
        ai = abs(defi.get('inclinar', 0))
        for x, y, w, h in defi['borrar']:
            m[max(0, y - 2):y + h + 2, max(0, x - 3 - ai):x + w + 3 + ai] = False
        yy, xx = np.mgrid[0:CELDA, 0:CELDA]
        inc = defi.get('inclinar', 0)
        for seg in defi['segmentos']:
            for (ax, ay), (bx, by) in zip(seg[:-1], seg[1:]):
                for t in np.linspace(0, 1, 24):
                    for off in range(min(0, inc), max(0, inc) + 1):
                        m &= (xx - (ax + (bx - ax) * t + off)) ** 2 + (yy - (ay + (by - ay) * t)) ** 2 > 4.2 ** 2
        dif = int((c[m] != base[m]).any(-1).sum())
        det['px_cambiados_fuera'] = dif
        pruebas['cuerpo intacto fuera de lo redibujado'] = dif == 0
        # brazos que nacen del hombro: el primer punto de cada brazo es un hombro de la pose base
        hombros = [list(P.BASES[defi['base']]['hombro'])]
        pruebas['brazos desde el hombro'] = all(seg[0] == hombros[0] or abs(seg[0][1] - 46) <= 2 and 27 <= seg[0][0] <= 36
                                                for seg in defi['segmentos'])
    from auditar import iou
    dup = None
    for f in todas():
        if f['id'] == excluir:
            continue
        p = os.path.join(POSES, f['id'], f"v{f['version_actual']}.png")
        if os.path.exists(p) and iou(c, rgba(p)) >= SIMILITUD_DUPLICADO and (c == rgba(p)).all(-1).mean() > 0.995:
            dup = f['id']
            break
    det['duplicado_de'] = dup
    pruebas['no duplicada'] = dup is None
    return all(pruebas.values()), pruebas, det


def alta(cat, desc, tipo, img, celda_n=None, spec=None, orient=None, defi=None, idx=None, empunadura='ninguna',
         armas=None, origen=None, estado='borrador', pid=None):
    pid = pid or nuevo_id(cat)
    os.makedirs(os.path.join(POSES, pid), exist_ok=True)
    Image.fromarray(img).save(os.path.join(POSES, pid, 'v1.png'))
    anclajes = None
    if defi:
        anclajes = {'hombros': [s[0] for s in defi['segmentos']], 'codos': [s[1] for s in defi['segmentos']],
                    'manos': defi['manos']}
    f = {'id': pid, 'categoria': cat, 'categoria_nombre': CATEGORIAS[cat], 'descripcion': desc, 'tipo': tipo,
         'origen': origen, 'orientacion': {'mira': 'derecha', 'volteable': True},
         'empunadura': empunadura, 'armas_compatibles': armas or [], 'anclajes': anclajes,
         'anteriores': [], 'posteriores': [], 'usada_en': [], 'estado': estado, 'version_actual': 1,
         'versiones': [{'v': 1, 'png': f'poses/{pid}/v1.png', 'sha256': sha256(os.path.join(POSES, pid, 'v1.png')),
                        'fecha': ahora(), 'estado': estado, 'celda': celda_n, 'construccion': spec,
                        'orient_muestra': orient, 'indice_godot': idx if idx is not None else celda_n}]}
    guardar(f)
    registrar('biblioteca_alta', id=pid, tipo=tipo, categoria=cat)
    return f


# ------------------------------------------------------------------ iniciar (alta de originales y migración)

CAT_ANIM = [('salto', 'SAL'), ('subir', 'SAL'), ('caer', 'SAL'), ('dano', 'DAN'), ('morir', 'DAN'),
            ('caminar', 'MOV'), ('correr', 'MOV'), ('guardia', 'GUA'), ('quieto', 'GUA'),
            ('golpe', 'ATQ'), ('tec', 'HAB'), ('carga', 'HAB'), ('frenar', 'MOV')]


def cat_de_fila(i):
    """Categoría para celdas que aún no usa ninguna animación, por la fila de la hoja."""
    if i < 60: return 'MOV'
    if i < 81: return 'ATQ'
    if i < 86: return 'HAB'
    if i in (86, 98): return 'GUA'
    if i in (91, 92, 93): return 'SAL'
    if 94 <= i <= 97: return 'DAN'
    if 107 <= i <= 118: return 'HAB'
    return 'ATQ'


def iniciar():
    if todas():
        sys.exit('la biblioteca ya está iniciada (usa «relaciones» para recalcular)')
    os.makedirs(POSES, exist_ok=True)
    open(os.path.join(BIB, '.gdignore'), 'w').close() if not os.path.exists(os.path.join(PROD, '.gdignore')) else None
    hoja = hoja_maestra()
    anims = leer_json(os.path.join(RAIZ, 'animaciones', 'heroe_poses.json'))['animaciones']
    usos = {}
    for n, a in anims.items():
        for c in a['fotogramas']:
            usos.setdefault(c, []).append(n)
    ids_celda = {}
    for i in range(48, 144):
        if i in BARRIDOS:
            continue
        c = celda(hoja, i)
        if not c[..., 3].any():
            continue
        cat = next((ct for pre, ct in CAT_ANIM if any(u.startswith(pre) for u in usos.get(i, []))), cat_de_fila(i))
        if i == 98:
            cat = 'GUA'
        desc = (f"Celda {i} de tu hoja; la usan: {', '.join(sorted(set(usos[i])))}" if i in usos
                else f'Celda {i} de tu hoja (aún sin animación)')
        if i == 98:
            desc = 'Guardia de combate (celda 98): base de las poses editadas de armas'
        f = alta(cat, desc, 'original', c, celda_n=i, origen={'hoja': 'heroe_poses.png', 'celda': i},
                 empunadura='ninguna', estado='aprobada')
        ids_celda[i] = f['id']
    # derivadas en uso: las poses clave de las recetas (spec del cuerpo), sin duplicar
    vistas = {}
    for r in sorted(glob.glob(ruta_prod('recetas', '*.json'))):
        rec = leer_json(r)
        for k in rec['claves']:
            cu = k['cuerpo']
            if isinstance(cu, int):
                k['cuerpo'] = ids_celda[cu]
                continue
            if isinstance(cu, str):
                continue
            clave = json.dumps(cu, sort_keys=True)
            if clave not in vistas:
                c, idx, defi = construir(cu, k['arma'])
                nota = (k.get('nota') or '').lower()
                cat = ('REC' if 'recupera' in nota else 'GUA' if 'guardia' in nota and 'vuelve' not in nota
                       else 'DEF' if rec.get('accion') == 'bloqueo' else 'GUA' if rec.get('accion') == 'guardia' else 'ATQ')
                emp = 'dos_manos' if cu.get('dos_manos') else 'una_mano'
                desc = (k.get('nota') or f"{rec['nombre']}, fotograma {k['f']}").capitalize()
                f = alta(cat, desc, 'derivada', c, spec=cu, orient=k['arma'], defi=defi, idx=idx,
                         empunadura=emp, armas=[rec['familia']],
                         origen={'receta': rec['id'], 'fotograma': k['f'], 'base': cu.get('base', 98),
                                 'referencia': 'hoja a lápiz de Lomi (13/12)' if emp == 'dos_manos' else 'ESP-03 v3'},
                         estado='aprobada' if os.path.isdir(os.path.join(PROD, 'APPROVED', rec['id'])) else 'validada')
                vistas[clave] = f['id']
            k['cuerpo'] = vistas[clave]
        escribir_json(r, rec)
    # las animaciones aprobadas fijan su versión
    fij = {}
    for d in glob.glob(os.path.join(PROD, 'APPROVED', '*')):
        rid = os.path.basename(d)
        rec = leer_json(ruta_prod('recetas', rid + '.json'))
        fij[rid] = {k['cuerpo']: 1 for k in rec['claves']}
    escribir_json(FIJADAS, fij)
    relaciones()
    print(f'{len(ids_celda)} originales y {len(vistas)} derivadas dadas de alta')


def relaciones():
    """usada_en y anteriores/posteriores, sacados de las recetas y de las animaciones del héroe."""
    fs = {f['id']: f for f in todas()}
    por_celda = {f['versiones'][0]['celda']: f['id'] for f in fs.values() if f['tipo'] == 'original'}
    for f in fs.values():
        f['usada_en'], f['anteriores'], f['posteriores'] = [], [], []
    secuencias = []
    anims = leer_json(os.path.join(RAIZ, 'animaciones', 'heroe_poses.json'))['animaciones']
    for n, a in anims.items():
        secuencias.append(('héroe: ' + n, [por_celda.get(c) for c in a['fotogramas']]))
    for r in sorted(glob.glob(ruta_prod('recetas', '*.json'))):
        rec = leer_json(r)
        secuencias.append((rec['id'], [k['cuerpo'] if isinstance(k['cuerpo'], str) else por_celda.get(k['cuerpo'])
                                       for k in sorted(rec['claves'], key=lambda k: k['f'])]))
    for nombre, seq in secuencias:
        seq = [s for s in seq if s]
        for i, p in enumerate(seq):
            if nombre not in fs[p]['usada_en']:
                fs[p]['usada_en'].append(nombre)
            if i and seq[i - 1] != p:
                for a, b in ((p, seq[i - 1]),):
                    if b not in fs[a]['anteriores']:
                        fs[a]['anteriores'].append(b)
                    if a not in fs[b]['posteriores']:
                        fs[b]['posteriores'].append(a)
    for f in fs.values():
        guardar(f)


# ------------------------------------------------------------------ nuevas, versiones, aprobar

def nueva(cat, desc, spec, orient=None, arma=None, emp=None, origen=None):
    c, idx, defi = construir(spec, orient)
    ok, pruebas, det = validar_pose_bib(c, defi)
    if not ok:
        print(f'NO entra: {desc}\n  {pruebas}\n  {det}')
        return None, pruebas, det
    emp = emp or ('dos_manos' if spec.get('dos_manos') else 'una_mano' if 'codo' in spec else 'ninguna')
    f = alta(cat, desc, 'derivada', c, spec=spec, orient=orient, defi=defi, idx=idx, empunadura=emp,
             armas=arma or [], origen=origen, estado='borrador')
    print(f"{f['id']}: {desc} (borrador, validada)")
    return f, pruebas, det


def nueva_version(pid, spec, orient=None):
    f = ficha(pid)
    c, idx, defi = construir(spec, orient)
    ok, pruebas, det = validar_pose_bib(c, defi, excluir=pid)
    if not ok:
        print(f'NO entra la versión nueva de {pid}: {pruebas} {det}')
        return None
    v = max(x['v'] for x in f['versiones']) + 1
    Image.fromarray(c).save(os.path.join(POSES, pid, f'v{v}.png'))
    f['versiones'].append({'v': v, 'png': f'poses/{pid}/v{v}.png', 'sha256': sha256(os.path.join(POSES, pid, f'v{v}.png')),
                           'fecha': ahora(), 'estado': 'borrador', 'celda': None, 'construccion': spec,
                           'orient_muestra': orient, 'indice_godot': idx})
    f['version_actual'] = v
    f['estado'] = 'borrador'
    guardar(f)
    print(f'{pid} v{v} (borrador). Las animaciones aprobadas siguen con su versión fijada.')
    return f


def aprobar(pid, v=None):
    f = ficha(pid)
    ver = version(f, v)
    ver['estado'] = 'aprobada'
    if ver['v'] == f['version_actual']:
        f['estado'] = 'aprobada'
    guardar(f)
    print(f"{pid} v{ver['v']} aprobada")


# ------------------------------------------------------------------ hoja de contacto

def hoja(cat=None, estado=None, salida=None, esc=3, cols=8):
    fs = [f for f in todas() if (not cat or f['categoria'] == cat) and (not estado or f['estado'] == estado)]
    if not fs:
        print('nada que mostrar')
        return None
    W, H = 56, 48  # recorte alrededor del cuerpo (x 8..64, y 24..72)
    fil = (len(fs) + cols - 1) // cols
    img = Image.new('RGBA', (cols * W * esc, fil * (H * esc + 30)), (40, 46, 62, 255))
    d = ImageDraw.Draw(img)
    for k, f in enumerate(fs):
        x, y = (k % cols) * W * esc, (k // cols) * (H * esc + 30)
        c = rgba(os.path.join(POSES, f['id'], f"v{f['version_actual']}.png"))[24:72, 8:64]
        bg = Image.new('RGBA', (W, H), (214, 222, 234, 255))
        bg.alpha_composite(Image.fromarray(c))
        img.alpha_composite(bg.resize((W * esc, H * esc), Image.NEAREST), (x, y + 30))
        d.text((x + 4, y + 2), f"{f['id']}  {f['estado']}", fill=(255, 220, 120))
        d.text((x + 4, y + 15), f['descripcion'][:30], fill=(220, 226, 240))
    salida = salida or os.path.join(BIB, 'hojas', f"{cat or 'todas'}{'_' + estado if estado else ''}.png")
    os.makedirs(os.path.dirname(salida), exist_ok=True)
    img.save(salida)
    print(salida)
    return salida


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('orden', choices=['iniciar', 'listar', 'nueva', 'version', 'aprobar', 'hoja', 'relaciones'])
    ap.add_argument('id', nargs='?')
    ap.add_argument('--cat')
    ap.add_argument('--desc')
    ap.add_argument('--spec')
    ap.add_argument('--orient')
    ap.add_argument('--arma', action='append')
    ap.add_argument('--emp')
    ap.add_argument('--estado')
    ap.add_argument('--version', type=int)
    ap.add_argument('--salida')
    a = ap.parse_args()
    if a.orden in ('version', 'aprobar') and not (a.id and ficha(a.id)):
        sys.exit(f'falta el ID de una pose que exista (p. ej. {a.orden} HAB-021)')
    if a.orden == 'iniciar':
        iniciar()
    elif a.orden == 'relaciones':
        relaciones()
    elif a.orden == 'listar':
        for f in todas():
            if (a.cat and f['categoria'] != a.cat) or (a.emp and f['empunadura'] != a.emp) or \
                    (a.arma and not set(a.arma) & set(f['armas_compatibles'])) or (a.estado and f['estado'] != a.estado):
                continue
            print(f"{f['id']}  v{f['version_actual']}  {f['estado']:9}  {f['tipo']:8}  {f['empunadura']:9}  {f['descripcion']}")
    elif a.orden == 'nueva':
        nueva(a.cat, a.desc, json.loads(a.spec), json.loads(a.orient) if a.orient else None, a.arma, a.emp)
    elif a.orden == 'version':
        nueva_version(a.id, json.loads(a.spec), json.loads(a.orient) if a.orient else None)
    elif a.orden == 'aprobar':
        aprobar(a.id, a.version)
    elif a.orden == 'hoja':
        hoja(a.cat, a.estado, a.salida)
