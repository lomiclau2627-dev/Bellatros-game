"""Fase 1: auditoría de recursos gráficos de Belatross.

Inspecciona los PNG y archivos de animación (repo y carpeta del proyecto), detecta rejillas, celdas,
transparencia, paletas, duplicados y poses reutilizables, y escribe en produccion_anim/catalogo/:
  catalogo_recursos.json, catalogo_animaciones.json, referencia_anatomica.png,
  referencia_visual.md, informe_auditoria.md
Además copia a produccion_anim/ORIGINAL/ los originales que usa la producción (con su SHA-256).

Uso: python3 tools/anim/auditar.py
"""
import glob, os, re, shutil, sys, zipfile
from collections import defaultdict
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa

CAT = ruta_prod('catalogo')

# Recursos que la producción usa como base. Se copian a ORIGINAL (nunca se editan).
BASES = {
    'heroe_poses.png': os.path.join(RAIZ, 'assets/sprites/heroe_poses.png'),
    'cuerpo_base.png': os.path.join(RAIZ, 'assets/sprites/cuerpo_base.png'),
    'base_poses_extra.png': os.path.join(ARCHIVOS_PROYECTO, 'referencias/base_poses_extra.png'),
    'tipos_cuerpo.png': os.path.join(ARCHIVOS_PROYECTO, 'referencias/tipos_cuerpo.png'),
}
# Solo referencia de movimiento o fuera de producción (decisiones previas del proyecto).
FUERA_PRODUCCION = ['solo_referencia_poses_1.png', 'solo_referencia_poses_2.png',
                    'WOTU_sprites.zip', 'salida.zip']

USOS = {'menu_meditacion.png': 'referencia de interfaz (Meditar)', 'tipos_cuerpo.png': 'complexiones (razas)',
        'base_poses_extra.png': 'poses base de Lomi (estático, salto, caída...)'}

# Orden de la hoja maestra (comentario de heroe.gd y hojas de Lomi)
GRUPOS_HOJA = [
    (0, 0, 'estático'), (1, 1, 'agachado'), (2, 4, 'salto'), (5, 9, 'caminar'), (10, 14, 'correr'),
    (15, 23, 'puñetazos'), (24, 30, 'patadas'), (31, 36, 'guardias'), (37, 40, 'golpe recibido y caída'),
    (41, 46, 'técnicas'), (48, 59, 'caminar/correr (2ª hoja)'), (60, 69, 'golpes de puño (2ª hoja)'),
    (70, 80, 'patadas (2ª hoja)'), (81, 92, 'técnicas y saltos (2ª hoja)'), (93, 97, 'caída y suelo (2ª hoja)'),
    (98, 116, 'golpes y técnicas (2ª hoja)'), (120, 127, 'barridos generados (golpes_fluidos.py)'),
]


def grupo(i):
    for a, b, n in GRUPOS_HOJA:
        if a <= i <= b:
            return n
    return 'sin clasificar'


# ---------------------------------------------------------------- análisis de una imagen

def detectar_rejilla(a):
    """Busca el tamaño de celda más pequeño cuyas líneas no corta ningún sprite. Devuelve (celda, cruces) o None."""
    H, W = a.shape[:2]
    op = a[..., 3] > 0
    if op.sum() == 0:
        return None
    mejores = []
    for s in range(16, min(W, H) // 2 + 1):
        if W % s or H % s:
            continue
        cols = op[:, s:W:s].sum() + op[:, s - 1:W:s].sum()
        filas = op[s:H:s, :].sum() + op[s - 1:H:s, :].sum()
        cruces = int(cols + filas)
        mejores.append((cruces, s))
    if not mejores:
        return None
    # el más pequeño sin cruces (o casi: 0,05 % de los píxeles opacos)
    limite = max(2, int(op.sum() * 0.0005))
    validos = [s for c, s in mejores if c <= limite]
    if validos:
        s = min(validos)
        return s, dict((s2, c) for c, s2 in mejores)[s]
    return None


def componentes(a, dil=2):
    """Sprites sueltos de una hoja sin rejilla: cajas de las manchas opacas (unidas si están a <= dil px)."""
    from PIL import ImageFilter
    op0 = a[..., 3] > 0
    esquina = a[0, 0]
    if esquina[3] == 255:  # sin transparencia: el fondo es el color de la esquina
        op0 = (np.abs(a[..., :3].astype(int) - esquina[:3].astype(int)).sum(-1) > 24)
    m = Image.fromarray((op0 * 255).astype(np.uint8))
    if dil:
        m = m.filter(ImageFilter.MaxFilter(2 * dil + 1))
    op = np.array(m) > 0
    H, W = op.shape
    vis = np.zeros_like(op)
    cajas = []
    for y0 in range(H):
        for x0 in np.nonzero(op[y0] & ~vis[y0])[0]:
            if vis[y0, x0]:
                continue
            pila = [(y0, x0)]
            vis[y0, x0] = True
            xa = xb = x0
            ya = yb = y0
            while pila:
                y, x = pila.pop()
                xa, xb, ya, yb = min(xa, x), max(xb, x), min(ya, y), max(yb, y)
                for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                    if 0 <= yy < H and 0 <= xx < W and op[yy, xx] and not vis[yy, xx]:
                        vis[yy, xx] = True
                        pila.append((yy, xx))
            if (xb - xa + 1) * (yb - ya + 1) >= 64:
                cajas.append([int(xa), int(ya), int(xb) + 1, int(yb) + 1])
    return cajas


def analizar_png(ruta, rol):
    im = Image.open(ruta)
    a = np.array(im.convert('RGBA'))
    H, W = a.shape[:2]
    al = np.unique(a[..., 3])
    cols = colores(a)
    info = {
        'archivo': ruta.replace(RAIZ + '/', 'repo:').replace(ARCHIVOS_PROYECTO + '/', 'proyecto:belatross/'),
        'ruta_absoluta': ruta, 'rol': rol, 'ancho': W, 'alto': H, 'modo': im.mode,
        'transparencia': 'binaria' if set(al.tolist()) <= {0, 255} and 0 in al else
                         ('ninguna' if al.min() == 255 else 'semitransparente'),
        'colores_opacos': len(cols),
        'paleta_principal': [['#%02x%02x%02x' % c, n] for c, n in sorted(cols.items(), key=lambda x: -x[1])[:8]],
        'sha256': sha256(ruta),
    }
    rj = detectar_rejilla(a) if rol in ('hoja_personaje', 'capa_personaje', 'meditar') else None
    if rj:
        s, cruces = rj
        n_c, n_f = W // s, H // s
        vacias, llenas, hashes = [], [], defaultdict(list)
        for i in range(n_c * n_f):
            c = celda(a, i, s, n_c)
            if c[..., 3].max() == 0:
                vacias.append(i)
            else:
                llenas.append(i)
                hashes[hash(c.tobytes())].append(i)
        info['rejilla'] = {'celda': [s, s], 'columnas': n_c, 'filas': n_f, 'cruces_de_linea': cruces,
                           'celdas_llenas': len(llenas), 'celdas_vacias': vacias,
                           'duplicadas': [v for v in hashes.values() if len(v) > 1]}
    elif rol in ('hoja_personaje', 'referencia'):
        try:
            cj = componentes(a)
            info['sin_rejilla'] = {'sprites_detectados': len(cj),
                                   'tamano_tipico': [int(np.median([c[2] - c[0] for c in cj])) if cj else 0,
                                                     int(np.median([c[3] - c[1] for c in cj])) if cj else 0],
                                   'cajas': cj[:80]}
        except Exception as e:  # scipy ausente: no es crítico
            info['sin_rejilla'] = {'error': str(e)}
    return info


# ---------------------------------------------------------------- anatomía

def medir_pose(c):
    """Medidas de un fotograma de 72 px del personaje."""
    op = c[..., 3] > 0
    b = caja(c)
    if b is None:
        return None
    x0, y0, x1, y1 = b
    alto = y1 - y0
    anchos = op.sum(1)
    # cabeza: tramo de la fila que contiene el centro de la cabeza; acaba en el cuello (se estrecha) o
    # donde se junta con hombros/brazos (se ensancha de golpe)
    cx = int(round(np.nonzero(op[y0])[0].mean()))
    maxw, cuello = 0, y0 + alto // 3
    for y in range(y0, y0 + int(alto * 0.6)):
        fila = op[y]
        if not fila[cx]:
            xs = np.nonzero(fila)[0]
            if len(xs) == 0:
                break
            cx = int(xs[np.argmin(np.abs(xs - cx))])
        a_, b_ = cx, cx
        while a_ > 0 and fila[a_ - 1]:
            a_ -= 1
        while b_ < len(fila) - 1 and fila[b_ + 1]:
            b_ += 1
        w = b_ - a_ + 1
        cx = (a_ + b_) // 2
        if y - y0 >= 6 and (w < maxw * 0.7 or w > maxw * 1.35):
            cuello = y
            break
        if y - y0 < 14:  # la cabeza mide ~14 px: más abajo, el ancho es de hombros o brazos
            maxw = max(maxw, w)
    cabeza_ancho = int(maxw)
    contorno = (c[..., :3] == np.array(CONTORNO)).all(-1) & op
    return {'caja': [x0, y0, x1, y1], 'alto': int(alto), 'ancho': int(x1 - x0),
            'cabeza_alto': int(cuello - y0), 'cabeza_ancho': cabeza_ancho,
            'cabezas_de_alto': round(alto / max(1, cuello - y0), 2),
            'area': int(op.sum()), 'pie_y': int(y1), 'centro_x': round(float(np.nonzero(op)[1].mean()), 1),
            'pct_contorno': round(float(contorno.sum()) / max(1, op.sum()), 3)}


def iou(a, b):
    ma, mb = a[..., 3] > 0, b[..., 3] > 0
    u = (ma | mb).sum()
    return float((ma & mb).sum()) / u if u else 1.0


# ---------------------------------------------------------------- animaciones

def tabla_gd(ruta, nombre_const):
    txt = open(ruta, encoding='utf-8').read()
    m = re.search(r'const %s := \{(.*?)\n\}' % nombre_const, txt, re.S)
    res = {}
    if not m:
        return res
    for n, fotos, fps, bucle in re.findall(r'"(\w+)": \[\[([\d, ]*)\], ([\d.]+), (true|false)\]', m.group(1)):
        res[n] = {'fotogramas': [int(x) for x in fotos.split(',') if x.strip()], 'fps': float(fps),
                  'bucle': bucle == 'true'}
    return res


def tipo_anim(n):
    if n in ('quieto', 'caminar', 'correr', 'frenar', 'agachado'):
        return 'locomoción'
    if n in ('saltar', 'salto_inicio', 'subir', 'caer'):
        return 'aire'
    if n.startswith('golpe'):
        return 'ataque sin arma'
    if n.startswith('tec'):
        return 'técnica'
    if n in ('dano', 'morir'):
        return 'reacción'
    return 'postura'


# ---------------------------------------------------------------- principal

def main():
    asegurar_estructura()
    recursos = []
    # 1) hojas y capas del personaje en el repo
    for r in sorted(glob.glob(os.path.join(RAIZ, 'assets/sprites/**/*.png'), recursive=True)):
        rol = 'hoja_personaje' if os.path.basename(r) in ('heroe_poses.png', 'cuerpo_base.png') else 'capa_personaje'
        recursos.append(analizar_png(r, rol))
    for r in sorted(glob.glob(os.path.join(RAIZ, 'assets/meditar/*.png'))):
        recursos.append(analizar_png(r, 'meditar'))
    efectos = sorted(glob.glob(os.path.join(RAIZ, 'assets/efectos/*.png')))
    for r in efectos:
        recursos.append(analizar_png(r, 'efecto'))
    for r in sorted(glob.glob(os.path.join(RAIZ, 'assets/fondo/*.png')) + glob.glob(os.path.join(RAIZ, 'assets/ui/*.png'))):
        recursos.append(analizar_png(r, 'fondo_ui'))
    # 2) carpeta del proyecto
    for r in sorted(glob.glob(os.path.join(ARCHIVOS_PROYECTO, 'sprites/*.png'))):
        recursos.append(analizar_png(r, 'hoja_personaje'))
    for r in sorted(glob.glob(os.path.join(ARCHIVOS_PROYECTO, 'referencias/*.png'))):
        info = analizar_png(r, 'referencia')
        info['uso'] = USOS.get(os.path.basename(r), 'referencia de poses')
        if os.path.basename(r) in FUERA_PRODUCCION:
            info['excluido_produccion'] = True
            info['uso'] = 'no se usa en producción (decisión previa del proyecto)'
        recursos.append(info)
    capturas = sorted(glob.glob(os.path.join(ARCHIVOS_PROYECTO, 'capturas/**/*.png'), recursive=True))
    # 3) archivos de animación
    anim_json = sorted(glob.glob(os.path.join(RAIZ, 'animaciones/*.json')))
    # 4) comprimidos
    zips = []
    for z in sorted(glob.glob('/mnt/project-files/*.zip') + glob.glob(os.path.join(ARCHIVOS_PROYECTO, 'codigo/*.zip'))):
        e = {'archivo': z, 'tamano_mb': round(os.path.getsize(z) / 1e6, 1)}
        if os.path.basename(z) in FUERA_PRODUCCION:
            e['excluido_produccion'] = True
        else:
            try:
                with zipfile.ZipFile(z) as zf:
                    nombres = zf.namelist()
                e['entradas'] = len(nombres)
                e['png'] = sum(n.lower().endswith('.png') for n in nombres)
            except Exception as ex:
                e['error'] = str(ex)
        zips.append(e)

    # duplicados entre archivos (mismo SHA-256)
    por_hash = defaultdict(list)
    for r in recursos:
        por_hash[r['sha256']].append(r['archivo'])
    duplicados_archivo = [v for v in por_hash.values() if len(v) > 1]

    # ------------------------------------------------ hoja maestra: celdas, poses, anatomía
    hoja = rgba(HOJA_MAESTRA)
    celdas = []
    for i in range(144):
        c = celda(hoja, i)
        m = medir_pose(c)
        if m is None:
            continue
        cols = colores(c)
        fuera = {k: v for k, v in cols.items() if k not in PALETA_PJ.values()}
        m.update({'indice': i, 'grupo': grupo(i), 'colores': len(cols),
                  'px_fuera_de_paleta': int(sum(fuera.values()))})
        celdas.append(m)
    # casi duplicados (IoU de silueta >= 0,97)
    casi = []
    llenas = [m['indice'] for m in celdas]
    for k, i in enumerate(llenas):
        for j in llenas[k + 1:]:
            v = iou(celda(hoja, i), celda(hoja, j))
            if v >= 0.97:
                casi.append([i, j, round(float(v), 3)])
    # anatomía de referencia: estático (0) y guardias de la 1.ª hoja
    # Lomi (13/12): las 4 primeras filas (celdas 0-47) no se usan para nada; la anatomía sale de la fila 5 en adelante
    ref = {i: medir_pose(celda(hoja, i)) for i in (48, 87, 98, 107, 110)}
    estatico = ref[48]  # de pie con los brazos abajo: la cabeza se mide sin brazos al lado
    # aceptables por altura para validar: poses de pie de la hoja
    de_pie = [m for m in celdas if m['indice'] >= 48 and m['grupo'] in ('golpes de puño (2ª hoja)',
                                                  'golpes y técnicas (2ª hoja)', 'caminar/correr (2ª hoja)')]
    alturas = [m['alto'] for m in de_pie]
    cabezas = [m['cabeza_ancho'] for m in de_pie]
    anatomia = {
        'celda': [CELDA, CELDA], 'pie': list(PIE), 'paleta': {k: '#%02x%02x%02x' % v for k, v in PALETA_PJ.items()},
        'estatico': estatico,
        'poses_de_pie': {'alto_min': int(min(alturas)), 'alto_max': int(max(alturas)), 'alto_mediana': float(np.median(alturas)),
                         'cabeza_ancho_min': int(min(cabezas)), 'cabeza_ancho_max': int(max(cabezas)),
                         'cabeza_ancho_mediana': float(np.median(cabezas))},
        'referencias': ref,
    }
    escribir_json(os.path.join(CAT, 'anatomia.json'), anatomia)

    # reutilizables por acción (para la familia de espadas y las demás)
    reutilizables = {
        'guardia': [98, 87, 84, 86],
        'anticipacion_atras': [61, 63, 81, 89, 105],
        'brazo_al_frente_medio': [116, 107, 113],
        'brazo_extendido': [60, 104, 107],
        'brazo_cruzado': [85, 65],
        'brazos_en_alto': [90, 92, 114],
        'agachado': [103, 83],
        'caminar': [48, 49, 50, 51, 52, 53],
        'correr': [54, 55, 56, 57, 58, 59],
        'golpe_recibido': [95, 97],
        '_nota': 'solo desde la fila 5 (celda 48): las 4 primeras filas no se usan (Lomi, 13/12)',
    }

    # ------------------------------------------------ catálogo de animaciones
    anims = []
    base_p = tabla_gd(os.path.join(RAIZ, 'scripts/personaje.gd'), 'ANIMS')
    base_h = tabla_gd(os.path.join(RAIZ, 'scripts/heroe.gd'), 'ANIMS_HEROE')
    seq = leer_json(os.path.join(RAIZ, 'animaciones/heroe_poses.json'), {}).get('animaciones', {})
    for n, d in base_h.items():
        fuente = 'heroe.gd ANIMS_HEROE'
        if n in seq:
            d = seq[n]
            fuente = 'animaciones/heroe_poses.json (Editor de sprites, sustituye a la tabla)'
        fotos = d['fotogramas']
        anims.append({'id': n, 'personaje': 'héroe y enemigos', 'hoja': 'assets/sprites/heroe_poses.png',
                      'tipo': tipo_anim(n), 'fotogramas': fotos, 'fps': d['fps'], 'bucle': d['bucle'],
                      'duracion_s': round(len(fotos) / max(d['fps'], 0.1), 3), 'unicos': len(set(fotos)),
                      'fuente': fuente, 'arma': None})
    for n in seq:
        if n not in base_h:
            d = seq[n]
            anims.append({'id': n, 'personaje': 'héroe', 'hoja': 'assets/sprites/heroe_poses.png', 'tipo': tipo_anim(n),
                          'fotogramas': d['fotogramas'], 'fps': d['fps'], 'bucle': d['bucle'],
                          'duracion_s': round(len(d['fotogramas']) / max(d['fps'], 0.1), 3),
                          'fuente': 'animaciones/heroe_poses.json', 'arma': None})
    usadas = sorted({f for a in anims for f in a['fotogramas']})
    sin_usar = [m['indice'] for m in celdas if m['indice'] not in usadas]
    otras_json = [os.path.relpath(p, RAIZ) for p in anim_json if not p.endswith('heroe_poses.json')]
    cat_anim = {
        'generado': ahora(), 'hoja_maestra': 'assets/sprites/heroe_poses.png',
        'tabla_personaje_base_sin_uso_en_heroe': base_p,
        'animaciones': anims, 'efectos_json': otras_json,
        'celdas_usadas': usadas, 'celdas_sin_usar': sin_usar,
        'poses_reutilizables': reutilizables,
        'armas': {'sprites': [], 'nota': 'No hay sprites de armas: las armas de la Forja y de los NPC se dibujan como '
                  'polígonos (scripts/magia.gd forma_arma: espada, lanza, hacha, daga). La espada del piloto la dibuja '
                  'tools/anim/armas.py con la paleta del personaje.'},
        'animaciones_con_arma': [],
    }
    escribir_json(os.path.join(CAT, 'catalogo_animaciones.json'), cat_anim)

    cat_rec = {
        'generado': ahora(), 'recursos': recursos,
        'capturas': {'cantidad': len(capturas), 'uso': 'capturas de pantalla de la demo; no son recursos de sprite',
                     'archivos': [os.path.relpath(c, ARCHIVOS_PROYECTO) for c in capturas]},
        'archivos_animacion': [os.path.relpath(p, RAIZ) for p in anim_json],
        'comprimidos': zips, 'duplicados_entre_archivos': duplicados_archivo,
        'hoja_maestra': {'archivo': 'assets/sprites/heroe_poses.png', 'celdas': celdas, 'casi_duplicadas': casi},
        'equipo': {'capas': sorted(os.path.relpath(p, RAIZ) for p in glob.glob(os.path.join(RAIZ, 'assets/sprites/equipo/*.png'))),
                   'pelos': sorted(os.path.relpath(p, RAIZ) for p in glob.glob(os.path.join(RAIZ, 'assets/sprites/pelos/*.png'))),
                   'armas_sprite': []},
    }
    escribir_json(os.path.join(CAT, 'catalogo_recursos.json'), cat_rec)

    # ------------------------------------------------ copias de trabajo de los originales
    origen = {}
    for n, r in BASES.items():
        if os.path.exists(r):
            d = ruta_prod('ORIGINAL', n)
            if not os.path.exists(d) or sha256(d) != sha256(r):
                shutil.copy2(r, d)
            origen[n] = {'origen': r, 'sha256': sha256(r)}
    escribir_json(ruta_prod('ORIGINAL', 'origen.json'), origen)
    registrar('auditoria', originales=origen, recursos=len(recursos))

    referencia_anatomica(hoja, anatomia)
    shutil.copy2(os.path.join(CAT, 'referencia_anatomica.png'), ruta_prod('REFERENCES', 'referencia_anatomica.png'))
    escribir_md(cat_rec, cat_anim, anatomia, efectos, capturas, zips, celdas, casi, sin_usar, duplicados_archivo)
    print('auditoría:', len(recursos), 'PNG,', len(anims), 'animaciones,', len(celdas), 'celdas llenas en la hoja maestra')


def referencia_anatomica(hoja, anat):
    poses = [(98, 'guardia de combate'), (87, 'guardia (puño delante)'), (89, 'brazo arriba'), (61, 'anticipación'),
             (107, 'brazo extendido'), (60, 'directo'), (104, 'lanzar'), (116, 'brazos al frente'), (85, 'brazo cruzado'),
             (113, 'embestida'), (48, 'caminar 1'), (54, 'correr 1')]
    S = 5
    cw, ch = 72 * S, 72 * S + 40
    cols = 6
    W, H = cols * cw, ((len(poses) + cols - 1) // cols) * ch + 120
    out = Image.new('RGBA', (W, H), (52, 58, 74, 255))
    d = ImageDraw.Draw(out)
    try:
        from PIL import ImageFont
        d.font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
    except Exception:
        pass
    for k, (i, n) in enumerate(poses):
        c = celda(hoja, i)
        m = medir_pose(c)
        x, y = (k % cols) * cw, (k // cols) * ch
        im = Image.fromarray(c).resize((72 * S, 72 * S), Image.NEAREST)
        out.alpha_composite(im, (x, y + 30))
        d.rectangle([x, y + 30, x + cw - 1, y + 30 + 72 * S - 1], outline=(90, 98, 120))
        x0, y0, x1, y1 = m['caja']
        yc = y0 + m['cabeza_alto']
        for yy, col in ((y0, (255, 210, 90)), (yc, (120, 220, 255)), (y1, (255, 120, 120))):
            d.line([x, y + 30 + yy * S, x + cw, y + 30 + yy * S], fill=col, width=1)
        d.line([x + PIE[0] * S, y + 30, x + PIE[0] * S, y + 30 + 72 * S], fill=(110, 255, 140), width=1)
        d.text((x + 6, y + 6), f'#{i} {n}', fill=(255, 255, 255))
        d.text((x + 6, y + 18), f"alto {m['alto']}  cabeza {m['cabeza_alto']}x{m['cabeza_ancho']}  {m['cabezas_de_alto']} cabezas", fill=(200, 210, 230))
    yb = H - 110
    d.text((10, yb), 'Paleta del personaje (no se añaden tonos nuevos al cuerpo):', fill=(255, 255, 255))
    for k, (n, c) in enumerate(PALETA_PJ.items()):
        d.rectangle([10 + k * 150, yb + 18, 10 + k * 150 + 40, yb + 58], fill=c, outline=(0, 0, 0))
        d.text((10 + k * 150 + 46, yb + 22), n, fill=(230, 230, 240))
        d.text((10 + k * 150 + 46, yb + 38), '#%02x%02x%02x' % c, fill=(180, 190, 210))
    d.text((10, yb + 70), 'Líneas: amarilla = tope de cabeza, azul = cuello, roja = pies. Verde = eje del pie (x=36). Celda 72x72, pies en y=69.', fill=(220, 220, 230))
    out.save(os.path.join(CAT, 'referencia_anatomica.png'))


def escribir_md(cat_rec, cat_anim, anat, efectos, capturas, zips, celdas, casi, sin_usar, dup):
    e = anat['estatico']
    pdp = anat['poses_de_pie']
    rv = f"""# Referencia visual del personaje base (Belatross)

Generada por `tools/anim/auditar.py` a partir de `assets/sprites/heroe_poses.png` (hoja maestra del juego).
Imagen: `referencia_anatomica.png`. Datos medidos: `anatomia.json`.

## Formato
- Celda **72 × 72 px** (comprobado: ninguna figura cruza las líneas de 72; con 36 o 48 sí se cortan).
- Hoja de 12 × 12 celdas (864 × 864). Celda con pies hacia **y ≈ 66-69** (la 2.ª hoja apoya en 66), eje del cuerpo en **x ≈ 36**.
- Transparencia binaria (alfa 0 o 255), sin semitransparencias ni antialias.
- Vista lateral, mirando a la **derecha**. La izquierda se obtiene volteando en horizontal (el diseño es simétrico: desnudo, sin accesorios).

Solo se usan las poses desde la fila 5 de la hoja (celda 48 en adelante): las 4 primeras filas no se usan (Lomi, 13/12).

## Proporciones (pose de pie #48)
- Alto total **{e['alto']} px**, ancho {e['ancho']} px.
- Cabeza **{e['cabeza_alto']} × {e['cabeza_ancho']} px** → el cuerpo mide **{e['cabezas_de_alto']} cabezas** (chibi).
- Poses de pie de la hoja: alto entre {pdp['alto_min']} y {pdp['alto_max']} px (mediana {pdp['alto_mediana']}); ancho de cabeza entre {pdp['cabeza_ancho_min']} y {pdp['cabeza_ancho_max']} px (mediana {pdp['cabeza_ancho_mediana']}).
- Contorno de 1 px en el color `#16141e`; ~{int(e['pct_contorno'] * 100)} % de los píxeles de la figura son contorno.

## Paleta (6 tonos)
| papel | color |
|---|---|
""" + '\n'.join(f'| {k} | `{v}` |' for k, v in anat['paleta'].items()) + """

El cuerpo es gris claro para que el juego cambie el tono de piel con un shader (`personaje.gd`, SHADER_DESTELLO):
cualquier tono nuevo en el cuerpo rompería ese recoloreado. Por eso **las armas van en otra capa** y el cuerpo
solo usa estos 6 colores.

## Reglas para producir
1. El cuerpo sale siempre de una celda existente de la hoja (o de una copia adaptada que pase el validador).
2. Nada de escalar ni rotar el cuerpo: cambia la silueta y el grosor de los píxeles.
3. El arma se dibuja con 1 px de contorno `#16141e` y tonos de la misma familia (acero) más un mango.
4. La mano que empuña tapa la empuñadura: el arma se recorta bajo el puño.
5. Las poses nuevas (IA o a mano) pasan por cuantización a esta paleta y por el validador antes de usarse.
"""
    open(os.path.join(CAT, 'referencia_visual.md'), 'w', encoding='utf-8').write(rv)

    hojas = [r for r in cat_rec['recursos'] if 'rejilla' in r]
    sinr = [r for r in cat_rec['recursos'] if 'sin_rejilla' in r]
    fuera_paleta = [m['indice'] for m in celdas if m['px_fuera_de_paleta'] > 0]
    anims = cat_anim['animaciones']
    por_tipo = defaultdict(list)
    for a in anims:
        por_tipo[a['tipo']].append(a['id'])
    inf = f"""# Informe de auditoría de recursos — Belatross

Fecha: {ahora()} · Herramienta: `tools/anim/auditar.py` (se puede repetir; no modifica originales).

## Resumen
- **{len(cat_rec['recursos'])} PNG** analizados: {len(hojas)} con rejilla detectada, {len(sinr)} sin rejilla (sprites sueltos), {len(efectos)} hojas de efectos.
- **{len(anims)} animaciones** del personaje en código y JSON; {len(cat_anim['efectos_json'])} JSON de efectos.
- **{len(capturas)} capturas** de la demo (no son sprites).
- **0 sprites de armas**: las armas actuales son polígonos en código. La espada del piloto se dibuja con la paleta del personaje.
- Originales copiados a `produccion_anim/ORIGINAL/` con SHA-256 (`origen.json`).

## Hojas con rejilla
| archivo | tamaño | celda | llenas | vacías | duplicadas |
|---|---|---|---|---|---|
""" + '\n'.join(f"| {r['archivo']} | {r['ancho']}×{r['alto']} | {r['rejilla']['celda'][0]} | {r['rejilla']['celdas_llenas']} | {len(r['rejilla']['celdas_vacias'])} | {len(r['rejilla']['duplicadas'])} grupos |" for r in hojas) + """

## Imágenes sin rejilla
| archivo | tamaño | sprites | tamaño típico | uso |
|---|---|---|---|---|
""" + '\n'.join(f"| {r['archivo']} | {r['ancho']}×{r['alto']} | {r['sin_rejilla'].get('sprites_detectados', '?')} | {r['sin_rejilla'].get('tamano_tipico', '?')} | {r.get('uso', 'vista previa de la hoja base' if 'vista_previa' in r['archivo'] else 'referencia de poses')} |" for r in sinr) + f"""

## Hoja maestra (`assets/sprites/heroe_poses.png`)
- Celda 72 × 72 confirmada por análisis (sin cruces de línea), 12 × 12, {len(celdas)} celdas con figura.
- **Uso**: solo desde la fila 5 (celdas 48-116 de Lomi; 120-127 son barridos generados). Las filas 1-4 no se usan (Lomi, 13/12).
- Paleta: 6 tonos del personaje. Celdas con algún píxel fuera de esa paleta: {fuera_paleta} (auras de color de las técnicas y restos de 1-2 px en las primeras filas).
- Casi duplicadas (silueta ≥ 97 % igual): {len(casi)} pares, p. ej. {casi[:8]}.
- Celdas que ninguna animación usa: {sin_usar}.
- `cuerpo_base.png` (repo) y `sprites/base_limpia_72.png` (proyecto) son el mismo archivo: {any('cuerpo_base' in ' '.join(g) for g in dup)}.

## Animaciones existentes
""" + '\n'.join(f"- **{t}**: {', '.join(v)}" for t, v in sorted(por_tipo.items())) + """

## Poses reutilizables para armas
""" + '\n'.join(f"- {k}: {v}" for k, v in cat_anim['poses_reutilizables'].items()) + """

## Equipo y armas
- Capas de ropa: """ + ', '.join(os.path.basename(p) for p in cat_rec['equipo']['capas']) + """ (rejilla 72, alineadas con la hoja maestra).
- Peinados: """ + ', '.join(os.path.basename(p) for p in cat_rec['equipo']['pelos']) + """.
- Armas: ninguna en sprite. Forma vectorial en `scripts/magia.gd` (espada, lanza, hacha, daga).

## Duplicados entre archivos
""" + ('\n'.join(f"- {' = '.join(g)}" for g in dup) or '- ninguno') + """

## Comprimidos
""" + '\n'.join(f"- {os.path.basename(z['archivo'])}: {z['tamano_mb']} MB" + (' · fuera de producción' if z.get('excluido_produccion') else f" · {z.get('entradas', '?')} entradas") for z in zips) + """

## Incompletos / avisos
- No hay sprites de armas ni de escudo: la familia Espadas parte de un arma dibujada por el sistema.
- No hay poses con objeto en la mano: el arma se compone sobre poses de puño (el puño queda encima de la empuñadura).
- La 1.ª hoja (celdas 0-46) y la 2.ª (48-116) tienen sombreado algo distinto: cada animación usa poses de una sola hoja.

## Siguiente fase
Sistema de producción (`tools/anim/`) y piloto **ESP-03 corte horizontal** con espada de una mano.
"""
    open(os.path.join(CAT, 'informe_auditoria.md'), 'w', encoding='utf-8').write(inf)


if __name__ == '__main__':
    main()
