"""Poses de Lomi hechas con el «Mezclador de poses» (artefacto, 15/12).

Lomi (15/12 19:05): las poses nuevas se generan con el Mezclador. Ella guarda cada pose en el Mezclador
(nombre, PNG de 72x72 y receta con las celdas, ajustes, orden y recortes de cada parte). Aquí:

  * importar(fichero_db, nombres)  copia sus poses a produccion_anim/MEZCLAS/<NOMBRE>.json y .png (sin tocarlas).
  * componer(hoja, receta)         repite el Mezclador en Python (mismo algoritmo que su app.html: uniones por
                                   hombro/cuello/cintura, giro con Scale2x x3 y muestreo a 1/8, espejo, orden de
                                   capas y relleno del tronco). El resultado tiene que ser su PNG píxel a píxel.
  * mapas(hoja, receta)            para cada parte (en orden de pintado), de qué píxel de qué celda sale cada píxel
                                   de la pose. Godot (scripts/armas_anim.gd) lo usa para que pelo, ojos y ropa
                                   sigan la pose: cada capa coge el mismo píxel de su propia celda.

Uso: python3 tools/anim/mezclador.py importar <db_list.txt> [NOMBRE ...]
     python3 tools/anim/mezclador.py comprobar [NOMBRE ...]
"""
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from comun import PROD, rgba, celda, leer_json, escribir_json  # noqa: E402

T = 72
PARTES = {'cabeza': 1, 'brazo_izq': 2, 'brazo_der': 3, 'tronco': 4, 'piernas': 5}
PARENT = {1: 4, 2: 4, 3: 4, 4: 5, 5: 0}
CONT = np.array([0x28, 0x28, 0x2e, 255], np.uint8)
DIR = os.path.join(PROD, 'MEZCLAS')


def de_rle(s):
    a = np.zeros(T * T, np.uint8)
    i = 0
    for p in s.split(','):
        n = int(p[1:], 16)
        a[i:i + n] = int(p[0])
        i += n
    return a.reshape(T, T)


def _oscuro(v):
    return v[0] < 100 and v[1] < 100 and v[2] < 100


class _Mezcla:
    def __init__(self, hoja, receta):
        self.hoja = hoja
        self.r = receta
        self.lab = {int(c): de_rle(s) for c, s in receta['recortes'].items()}
        self.rell = receta.get('rellenar_tronco', True)
        self.S = {}
        for nom, q in receta['partes'].items():
            p = PARTES[nom]
            self.S[p] = {'c': int(q['celda']), 'src': PARTES[q.get('parte', nom)], 'dx': q['mover'][0], 'dy': q['mover'][1],
                         'rot': q['girar'], 'flip': bool(q['espejo']), 'vis': q.get('visible', True)}
        self.orden = [PARTES[n] for n in receta['orden']]
        self._cel = {}

    def cel(self, c):
        if c not in self._cel:
            self._cel[c] = celda(self.hoja, c)
        return self._cel[c]

    # --- capa de una parte (igual que capa() del Mezclador), con el origen de cada píxel ---
    def capa(self, c, p):
        L, C = self.lab[c], self.cel(c)
        o = np.zeros((T, T, 4), np.uint8)
        org = np.full((T, T, 2), -1, int)  # (x, y) de origen en la celda
        m = L == p
        o[m] = C[m]
        ys, xs = np.nonzero(m)
        org[ys, xs, 0], org[ys, xs, 1] = xs, ys
        if p == 4 and self.rell:
            f = np.zeros((T, T), bool)
            for x in range(T):
                for y in range(T):
                    if L[y, x] not in (2, 3):
                        continue
                    arr = ab = -1
                    for k in range(1, 5):
                        if y - k < 0:
                            break
                        if L[y - k, x] == 4:
                            arr = y - k
                            break
                    for k in range(1, 7):
                        if y + k >= T:
                            break
                        if L[y + k, x] == 4 and not _oscuro(C[y + k, x]):
                            ab = y + k
                            break
                    if arr < 0 or ab < 0:
                        continue
                    o[y, x] = C[ab, x]
                    org[y, x] = (x, ab)
                    f[y, x] = True
            for y, x in zip(*np.nonzero(f)):
                def vac(xx, yy):
                    return xx < 0 or yy < 0 or xx >= T or yy >= T or o[yy, xx, 3] == 0
                if vac(x - 1, y) or vac(x + 1, y) or vac(x, y - 1) or vac(x, y + 1):
                    o[y, x] = CONT
        return o, org

    # --- uniones y matrices (mismo orden de operaciones que el Mezclador) ---
    def union(self, c, a, b):
        L = self.lab[c]
        sx = sy = n = 0
        for y in range(T):
            for x in range(T):
                if L[y, x] != a:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    X, Y = x + dx, y + dy
                    if 0 <= X < T and 0 <= Y < T and L[Y, X] == b:
                        sx += (x + X) / 2 + .5
                        sy += (y + Y) / 2 + .5
                        n += 1
        return [sx / n, sy / n] if n else None

    def centro(self, c, p):
        ys, xs = np.nonzero(self.lab[c] == p)
        return [float((xs + .5).sum() / len(xs)), float((ys + .5).sum() / len(ys))] if len(xs) else [36, 36]

    def uniones(self, p):
        q = self.S[p]
        par = PARENT[p]
        src = q['src']
        if not par:
            j = self.union(q['c'], src, 4) or self.centro(q['c'], src)
            return j, j
        jc = self.union(q['c'], src, par) or self.centro(q['c'], src)
        jp = self.union(self.S[par]['c'], par, p) or jc
        return jc, jp

    def local(self, p):
        q = self.S[p]
        jc, jp = self.uniones(p)
        t = [math.floor(jp[0] - jc[0] + .5) + q['dx'], math.floor(jp[1] - jc[1] + .5) + q['dy']]
        m = _tr(jc[0] + t[0], jc[1] + t[1])
        if q['rot']:
            m = _mul(m, _ro(q['rot']))
        if q['flip']:
            m = _mul(m, [-1, 0, 0, 1, 0, 0])
        return _mul(m, _tr(-jc[0], -jc[1]))

    def mundo(self, p):
        par = PARENT[p]
        if not par:
            return self.local(p)
        if p == 4:
            q = self.S[5]
            return _mul(_tr(q['dx'], q['dy']), self.local(4))
        return _mul(self.mundo(par), self.local(p))

    def giro_total(self, p):
        g, f, k = 0, False, p
        while k:
            if k == 5 and p != 5:
                break
            g += self.S[k]['rot'] * (-1 if f else 1)
            if self.S[k]['flip']:
                f = not f
            k = PARENT[k]
        return g

    def componer(self):
        out = np.zeros((T, T, 4), np.uint8)
        mapas = []  # por parte, en orden de pintado: (celda, mapa[y, x] = (sx, sy) o -1, parte de origen, relleno)
        for p in self.orden:
            q = self.S[p]
            if not q['vis'] or q['c'] not in self.lab:
                continue
            M = self.mundo(p)
            I = _inv(M)
            g = self.giro_total(p) % 360
            rot = abs(M[1]) > 1e-6 or abs(M[2]) > 1e-6 or g != 0
            base, org = self.capa(q['c'], q['src'])
            src = _up8(base) if rot else base
            mapa = np.full((T, T, 2), -1, int)
            for y in range(T):
                for x in range(T):
                    sx, sy = _ap(I, (x + .5, y + .5))
                    if rot:
                        ux, uy = math.floor(sx * 8), math.floor(sy * 8)
                        if ux < 0 or uy < 0 or ux >= T * 8 or uy >= T * 8:
                            continue
                        v = src[uy, ux]
                        ix, iy = ux // 8, uy // 8
                    else:
                        ix, iy = math.floor(sx + 1e-6), math.floor(sy + 1e-6)
                        if ix < 0 or iy < 0 or ix >= T or iy >= T:
                            continue
                        v = src[iy, ix]
                    mapa[y, x] = (ix, iy)
                    if v[3] > 0:
                        out[y, x] = v
            mapas.append({'parte': p, 'celda': q['c'], 'src': q['src'], 'mapa': mapa, 'org': org})
        return out, mapas


def _mul(m, n):
    return [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3],
            m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5]]


def _tr(x, y):
    return [1, 0, 0, 1, x, y]


def _ro(g):
    t = g * math.pi / 180
    c, s = math.cos(t), math.sin(t)
    return [c, -s, s, c, 0, 0]


def _inv(m):
    d = m[0] * m[3] - m[1] * m[2]
    return [m[3] / d, -m[1] / d, -m[2] / d, m[0] / d, (m[2] * m[5] - m[3] * m[4]) / d, (m[1] * m[4] - m[0] * m[5]) / d]


def _ap(m, p):
    return m[0] * p[0] + m[2] * p[1] + m[4], m[1] * p[0] + m[3] * p[1] + m[5]


def _s2x(a):
    h, w = a.shape[:2]
    u = a.view(np.uint32).reshape(h, w) if a.ndim == 3 else a
    pad = np.pad(u, 1, mode='edge')
    E = u
    B, H = pad[:-2, 1:-1], pad[2:, 1:-1]
    D, F = pad[1:-1, :-2], pad[1:-1, 2:]
    cond = (B != H) & (D != F)
    e0 = np.where(cond & (D == B), D, E)
    e1 = np.where(cond & (B == F), F, E)
    e2 = np.where(cond & (D == H), D, E)
    e3 = np.where(cond & (H == F), F, E)
    o = np.zeros((h * 2, w * 2), np.uint32)
    o[0::2, 0::2], o[0::2, 1::2], o[1::2, 0::2], o[1::2, 1::2] = e0, e1, e2, e3
    return o


def _up8(a):
    u = np.ascontiguousarray(a).view(np.uint32).reshape(T, T)
    u = _s2x(_s2x(_s2x(u)))
    return u.view(np.uint8).reshape(T * 8, T * 8, 4)


def componer(hoja, receta):
    return _Mezcla(hoja, receta).componer()


def _etiqueta_extendida(L, alcance):
    """Etiqueta de la parte más cercana para cada píxel (hasta 'alcance' px del cuerpo)."""
    lab = L.copy()
    act = L.copy()
    for _ in range(alcance):
        nueva = act.copy()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            vec = np.roll(np.roll(act, dy, 0), dx, 1)
            m = (nueva == 0) & (vec > 0)
            nueva[m] = vec[m]
        act = nueva
    lab[lab == 0] = act[lab == 0]
    return lab


def mapa_png(hoja, receta, alcance=4):
    m = _Mezcla(hoja, receta)
    out, mapas = m.componer()
    tira = np.zeros((T, T * len(mapas), 4), np.uint8)
    for k, d in enumerate(mapas):
        L = m.lab[d['celda']]
        ext = _etiqueta_extendida(L, alcance)
        mp, org = d['mapa'], d['org']
        for y in range(T):
            for x in range(T):
                sx, sy = mp[y, x]
                if sx < 0:
                    continue
                if L[sy, sx] == d['src']:
                    ox, oy = org[sy, sx]
                elif d['src'] == 4 and org[sy, sx, 0] >= 0:  # relleno del tronco bajo los brazos
                    ox, oy = org[sy, sx]
                elif L[sy, sx] == 0 and ext[sy, sx] == d['src']:
                    ox, oy = sx, sy
                else:
                    continue
                tira[y, k * T + x] = (ox, oy, d['celda'], 255)
    return out, tira


def ruta(nombre, ext):
    return os.path.join(DIR, f'{nombre}.{ext}')


def cargar(nombre):
    return leer_json(ruta(nombre, 'json'))


def importar(fichero, nombres=None):
    """Copia las poses guardadas en el Mezclador (db_list de la colección «mezclas») a produccion_anim/MEZCLAS.
    Si un nombre está repetido se queda la última guardada."""
    import base64
    import io
    from PIL import Image
    os.makedirs(DIR, exist_ok=True)
    docs = {}
    for linea in open(fichero, encoding='utf-8'):
        i = linea.find('{')
        if i < 0:
            continue
        try:
            o = json.loads(linea[i:])
        except ValueError:
            continue
        d = o.get('data') or {}
        n = ''.join(ch for ch in str(d.get('nombre', '')) if ch.isalnum() or ch in '_-')
        if not n or (nombres and n not in nombres):
            continue
        if n in docs and docs[n]['data'].get('t', 0) > d.get('t', 0):
            continue
        docs[n] = o
    for n, o in sorted(docs.items()):
        d = o['data']
        rec = json.loads(d['receta']) if isinstance(d['receta'], str) else d['receta']
        rec['id_mezclador'] = o['id']
        rec['guardada'] = o.get('updatedAt')
        escribir_json(ruta(n, 'json'), rec)
        Image.open(io.BytesIO(base64.b64decode(d['png'].split(',', 1)[1]))).convert('RGBA').save(ruta(n, 'png'))
    return sorted(docs)


def comprobar(nombres=None):
    hoja = rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))
    res = {}
    for f in sorted(os.listdir(DIR)):
        if not f.endswith('.json'):
            continue
        n = f[:-5]
        if nombres and n not in nombres:
            continue
        out, _ = componer(hoja, cargar(n))
        suyo = rgba(ruta(n, 'png'))
        dif = int((out != suyo).any(-1).sum())
        res[n] = dif
    return res


if __name__ == '__main__':
    if sys.argv[1] == 'importar':
        print(importar(sys.argv[2], sys.argv[3:] or None))
    elif sys.argv[1] == 'comprobar':
        for n, d in comprobar(sys.argv[2:] or None).items():
            print(n, 'IGUAL' if d == 0 else f'{d} px distintos')


NOMBRES = {v: k for k, v in PARTES.items()}
ORDEN_BASE = ['brazo_izq', 'piernas', 'tronco', 'cabeza', 'brazo_der']  # el del Mezclador (estadoBase)


def recortes():
    """Recortes de partes de todas las celdas: los automáticos del Mezclador con los que Lomi corrigió encima."""
    return leer_json(os.path.join(DIR, '_recortes.json'))


def nueva(nombre, base, cambios=None, orden=None):
    """Receta en el formato del Mezclador. base = celda de todas las partes; cambios = {parte: {celda, parte,
    mover, girar, espejo, visible}} (solo lo que cambia)."""
    partes = {}
    for n in PARTES:
        q = {'celda': base, 'parte': n, 'mover': [0, 0], 'girar': 0, 'espejo': False, 'visible': True}
        q.update((cambios or {}).get(n, {}))
        partes[n] = q
    rc = recortes()
    usadas = sorted({str(q['celda']) for q in partes.values()})
    return {'nombre': nombre, 'hoja': 'heroe_poses.png', 'tam': T, 'partes': partes, 'orden': orden or ORDEN_BASE,
            'rellenar_tronco': True, 'recortes': {c: rc[c] for c in usadas}}


def estado_mezclador(rec):
    """El 'estado' que guarda el Mezclador (para abrir la pose allí): partes 1-5 con c, dx, dy, rot, flip, vis, src."""
    st = {'partes': {}, 'orden': [PARTES[n] for n in rec['orden']], 'relleno': rec.get('rellenar_tronco', True),
          'fantasma': None}
    for n, q in rec['partes'].items():
        p = {'c': q['celda'], 'dx': q['mover'][0], 'dy': q['mover'][1], 'rot': q['girar'], 'flip': q['espejo'],
             'vis': q.get('visible', True)}
        if q.get('parte', n) != n:
            p['src'] = PARTES[q['parte']]
        st['partes'][str(PARTES[n])] = p
    return st
