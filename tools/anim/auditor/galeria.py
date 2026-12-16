"""Galería de auditoría: una fila por animación con todos sus fotogramas ampliados.

No modifica nada: lee produccion_anim/GENERATED/<ID>/<arma>/ y escribe en la carpeta de salida.
Uso: python3 tools/anim/auditor/galeria.py [--ids ESC-06,LAN-03] [--familia ESC] [--salida dir] [--escala 3]
"""
import argparse, glob, json, os, sys
from PIL import Image, ImageDraw, ImageFont


def fuente(t=11):
    for r in ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/Library/Fonts/Arial.ttf',
              'C:/Windows/Fonts/arial.ttf'):
        try:
            return ImageFont.truetype(r, t)
        except Exception:
            pass
    return ImageFont.load_default()


FUENTE = fuente()

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
GEN = os.path.join(RAIZ, 'produccion_anim', 'GENERATED')
CAT = os.path.join(RAIZ, 'animaciones', 'armas', 'catalogo.json')
RECORTE = (16, 8, 120, 96)           # zona útil del lienzo 128x96 (pies en 64,93)
FONDO = (58, 62, 74, 255)
COL_ESTADO = {'aprobada': (90, 200, 110), 'validada': (230, 190, 70), 'borrador': (180, 180, 180)}


def estados():
    try:
        c = json.load(open(CAT))
        return {v['id']: v.get('estado', '?') for v in c['animaciones'].values()}
    except Exception:
        return {}


def carpetas(ids=None, familia=None):
    out = []
    for d in sorted(glob.glob(os.path.join(GEN, '*', '*', 'meta.json'))):
        d = os.path.dirname(d)
        rid = os.path.basename(os.path.dirname(d))
        if ids and rid not in ids:
            continue
        if familia and not rid.startswith(familia):
            continue
        out.append((rid, d))
    return out


def fila(rid, d, estado, esc, unicos=False):
    m = json.load(open(os.path.join(d, 'meta.json')))
    fs = sorted(glob.glob(os.path.join(d, 'fotogramas', 'f*.png')))
    idx = list(range(len(fs)))
    if unicos:  # quita fotogramas idénticos al anterior (deja ver solo los cambios)
        prev, keep = None, []
        for i, f in enumerate(fs):
            b = Image.open(f).convert('RGBA').tobytes()
            if b != prev:
                keep.append(i)
            prev = b
        idx = keep
    w, h = RECORTE[2] - RECORTE[0], RECORTE[3] - RECORTE[1]
    cw, ch = w * esc, h * esc
    cab = 22
    pie = 30
    im = Image.new('RGBA', (max(1, len(idx)) * (cw + 4) + 4, cab + ch + pie), FONDO)
    dr = ImageDraw.Draw(im); dr.font = FUENTE
    dr.text((6, 5), f"{rid}  {m.get('nombre','')}  [{m.get('arma')}]  {len(fs)} f @ {m.get('fps')} fps",
            fill=(240, 240, 240))
    dr.rectangle((im.width - 110, 3, im.width - 6, 18), fill=COL_ESTADO.get(estado, (200, 90, 90)))
    dr.text((im.width - 104, 5), estado.upper(), fill=(20, 20, 20))
    imp = set(m.get('impacto') or [])
    fot = m.get('fotogramas', [])
    for k, i in enumerate(idx):
        f = fs[i]
        fr = Image.open(f).convert('RGBA').crop(RECORTE).resize((cw, ch), Image.NEAREST)
        x = 4 + k * (cw + 4)
        fondo = Image.new('RGBA', (cw, ch), (92, 98, 112, 255) if i not in imp else (112, 84, 84, 255))
        fondo.alpha_composite(fr)
        im.paste(fondo, (x, cab))
        # suelo y eje de referencia
        dr.line((x, cab + (93 - RECORTE[1]) * esc, x + cw - 1, cab + (93 - RECORTE[1]) * esc), fill=(60, 200, 255))
        info = fot[i] if i < len(fot) else {}
        t = f"f{i} c{info.get('cuerpo','?')} {info.get('capa','')}"
        if 'capa2' in info or (info.get('arma2') is not None):
            t += f"/{info.get('capa2', '')}"
        dr.text((x + 2, cab + ch + 3), t, fill=(230, 230, 230))
        if info.get('tipo') == 'clave':
            dr.text((x + 2, cab + ch + 15), 'CLAVE' + ('  IMPACTO' if i in imp else ''), fill=(255, 220, 120))
        elif i in imp:
            dr.text((x + 2, cab + ch + 15), 'IMPACTO', fill=(255, 140, 140))
    return im


def apilar(filas):
    W = max(f.width for f in filas)
    H = sum(f.height + 6 for f in filas)
    im = Image.new('RGBA', (W, H), (30, 32, 40, 255))
    y = 0
    for f in filas:
        im.paste(f, (0, y))
        y += f.height + 6
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--ids')
    ap.add_argument('--familia')
    ap.add_argument('--escala', type=int, default=3)
    ap.add_argument('--salida', default=os.path.join(RAIZ, 'produccion_anim', 'AUDITORIA', 'galeria'))
    ap.add_argument('--por-anim', action='store_true', help='una imagen por animación')
    ap.add_argument('--unicos', action='store_true', help='solo fotogramas distintos del anterior')
    ap.add_argument('--por-familia', action='store_true', help='una imagen por prefijo (ESC, LAN...)')
    a = ap.parse_args()
    os.makedirs(a.salida, exist_ok=True)
    est = estados()
    ids = set(a.ids.split(',')) if a.ids else None
    cs = carpetas(ids, a.familia)
    grupos = {}
    for rid, d in cs:
        clave = (rid.split('-')[0] if a.por_familia else 'galeria') if not a.por_anim else rid
        grupos.setdefault(clave, []).append(fila(rid, d, est.get(rid, '?'), a.escala, a.unicos))
    for k, fs in grupos.items():
        ruta = os.path.join(a.salida, f'{k}.png')
        apilar(fs).save(ruta)
        print(ruta)


if __name__ == '__main__':
    main()
