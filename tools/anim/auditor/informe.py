"""Informe de auditoría: une las medidas automáticas (auditor.py) y la revisión visual (revision_manual.json).

Escribe en produccion_anim/AUDITORIA/:
  informe_auditoria.md   errores separados por tipo + estado de cada animación
  hoja_problemas.png     un ejemplo por animación con su estado y el error principal, junto a celdas de Lomi
  estados.json           estado de auditoría por animación (no toca el estado del juego)
Uso: python3 tools/anim/auditor/informe.py [--salida dir]
"""
import argparse, glob, json, os, subprocess, sys, textwrap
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

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..', '..'))
AUD = os.path.join(RAIZ, 'produccion_anim', 'AUDITORIA')
GEN = os.path.join(RAIZ, 'produccion_anim', 'GENERATED')
HOJA = os.path.join(RAIZ, 'assets', 'sprites', 'heroe_poses.png')

TIPOS = [('anatomia', 'Anatomía'), ('estilo', 'Estilo'), ('biomecanica', 'Biomecánica'),
         ('combate', 'Lógica de combate'), ('perspectiva', 'Perspectiva y oclusión'),
         ('continuidad', 'Continuidad'), ('integridad', 'Integridad')]
COLOR = {'APROBADA': (90, 200, 110), 'CORREGIBLE': (235, 190, 60), 'RECHAZADA': (220, 80, 80),
         'PENDIENTE': (150, 150, 160)}
ORDEN = ['RECHAZADA', 'CORREGIBLE', 'PENDIENTE', 'APROBADA']


def fot_rango(f):
    if not f:
        return ''
    return f'f{f[0]}' if len(f) == 1 else f'f{f[0]}-f{f[-1]}'


def cargar(salida):
    subprocess.run([sys.executable, os.path.join(AQUI, 'auditor.py'), '--salida', salida], check=True,
                   stdout=subprocess.DEVNULL)
    auto = json.load(open(os.path.join(salida, 'auditoria_auto.json')))
    man_p = os.path.join(AUD, 'revision_manual.json')
    man = json.load(open(man_p)) if os.path.exists(man_p) else {'animaciones': {}}
    return auto, man


def estado_final(rid, auto, man):
    m = man['animaciones'].get(rid)
    if m:
        return m['estado']
    # sin revisión visual nunca sale APROBADA
    return 'PENDIENTE' if not auto[rid]['estado_auto'].startswith(('RECHAZADA', 'CORREGIBLE')) \
        else auto[rid]['estado_auto']


def hoja(auto, man, salida):
    hoja_o = Image.open(HOJA).convert('RGBA')
    esc, cw, ch = 3, 92, 78
    tile_w, tile_h = cw * esc, ch * esc + 86
    ids = sorted(auto, key=lambda r: (ORDEN.index(estado_final(r, auto, man)), r))
    cols = 6
    filas = (len(ids) + cols - 1) // cols
    refs = [98, 107, 87, 116, 113, 60]
    W = cols * (tile_w + 8) + 8
    H = 40 + 230 + filas * (tile_h + 8) + 8
    im = Image.new('RGBA', (W, H), (28, 30, 38, 255))
    d = ImageDraw.Draw(im); d.font = FUENTE
    d.text((10, 10), 'Auditoría de animaciones de Belatross · arriba: celdas de Lomi (referencia) · '
           'abajo: un fotograma de ejemplo por animación', fill=(235, 235, 235))
    for k, c in enumerate(refs):
        x, y = (c % 12) * 72, (c // 12) * 72
        cel = hoja_o.crop((x + 8, y + 14, x + 66, y + 70)).resize((58 * 3, 56 * 3), Image.NEAREST)
        bg = Image.new('RGBA', cel.size, (92, 98, 112, 255))
        bg.alpha_composite(cel)
        im.paste(bg, (10 + k * (58 * 3 + 10), 34))
        d.text((12 + k * (58 * 3 + 10), 34 + 56 * 3 + 4), f'celda {c}', fill=(220, 220, 220))
    y0 = 40 + 230
    for n, rid in enumerate(ids):
        est = estado_final(rid, auto, man)
        m = man['animaciones'].get(rid, {})
        fr_i = (m.get('ejemplo') or [0])[0]
        gen = glob.glob(os.path.join(GEN, rid, '*', 'fotogramas', f'f{fr_i:02d}.png'))
        x = 8 + (n % cols) * (tile_w + 8)
        y = y0 + (n // cols) * (tile_h + 8)
        d.rectangle((x - 3, y - 3, x + tile_w + 2, y + tile_h + 2), outline=COLOR.get(est, (200, 200, 200)), width=3)
        if gen:
            fr = Image.open(gen[0]).convert('RGBA').crop((22, 14, 22 + cw, 14 + ch)).resize((cw * esc, ch * esc),
                                                                                          Image.NEAREST)
            bg = Image.new('RGBA', fr.size, (92, 98, 112, 255))
            bg.alpha_composite(fr)
            im.paste(bg, (x, y))
        d.rectangle((x, y, x + 120, y + 16), fill=COLOR.get(est, (200, 200, 200)))
        d.text((x + 4, y + 3), est, fill=(20, 20, 20))
        d.text((x + 4, y + ch * esc + 4), f"{rid} f{fr_i} · {auto[rid]['nombre']}", fill=(240, 240, 240))
        errs = [e for e in m.get('errores', []) if e.get('grav') != 'aviso'] or m.get('errores', [])
        if errs:
            t = textwrap.wrap(errs[0]['texto'], 40)[:4]
            for j, line in enumerate(t):
                d.text((x + 4, y + ch * esc + 20 + j * 13), line, fill=(215, 215, 215))
    ruta = os.path.join(salida, 'hoja_problemas.png')
    im.save(ruta)
    return ruta


def informe(auto, man, salida):
    L = ['# Auditoría de animaciones de Belatross', '',
         f"Fecha: {man.get('fecha', '?')} · Base revisada: commit `{man.get('base_commit', '?')}` · "
         'Auditor independiente del productor: no ha modificado ninguna animación ni ningún estado del juego.', '',
         'Método: medidas automáticas (`tools/anim/auditor/auditor.py`) + revisión visual de cada fotograma ampliado '
         'frente a las celdas de Lomi (`revision_manual.json`). Imagen: `hoja_problemas.png`; galerías completas por '
         'familia en `galeria/`.', '']
    # estados
    L += ['## Estado de cada animación', '', '| animación | nombre | estado en el juego | auditoría | error principal |',
          '|---|---|---|---|---|']
    cuenta = {}
    for rid in sorted(auto, key=lambda r: (ORDEN.index(estado_final(r, auto, man)), r)):
        est = estado_final(rid, auto, man)
        cuenta[est] = cuenta.get(est, 0) + 1
        m = man['animaciones'].get(rid, {})
        errs = [e for e in m.get('errores', []) if e.get('grav') != 'aviso']
        princ = errs[0]['texto'].split('. ')[0].rstrip('.') if errs else '—'
        L.append(f"| {rid} | {auto[rid]['nombre']} | {auto[rid]['estado_juego']} | **{est}** | {princ} |")
    L += ['', 'Resumen: ' + ', '.join(f'{k} {v}' for k, v in sorted(cuenta.items(), key=lambda x: ORDEN.index(x[0]))), '']
    # por tipo
    L += ['## Errores por tipo', '']
    for clave, titulo in TIPOS:
        filas = []
        for rid in sorted(auto):
            for e in man['animaciones'].get(rid, {}).get('errores', []):
                if e.get('cat') == clave:
                    filas.append(f"- **{rid}** {fot_rango(e.get('f'))} ({e.get('grav')}): {e['texto']}")
            for h in auto[rid]['hallazgos']:
                if h['categoria'] == clave and h['gravedad'] != 'aviso':
                    filas.append(f"- {rid} {fot_rango(h.get('fotogramas'))} (auto, {h['gravedad']}): {h['texto']}")
        L += [f'### {titulo}', '']
        L += filas or ['- Sin errores detectados.']
        L.append('')
    L += ['## Cómo corregir (propuesta, sin aplicar)', '']
    for rid in sorted(auto):
        c = man['animaciones'].get(rid, {}).get('corregir')
        if c:
            L.append(f'- **{rid}**: {c}')
    L.append('')
    L += ['## Sistema permanente de auditoría (propuesta)', '',
          '1. Puerta obligatoria: nada pasa de `VALIDATED/` a la tarjeta de aprobación de Lomi sin un informe del auditor '
          'en estado APROBADA (o con los errores aceptados por Lomi por escrito).',
          '2. Dos capas: medidas automáticas (`auditor.py`, repetibles y sin falsos «aprobado») + revisión visual '
          'fotograma a fotograma frente a las celdas de Lomi (`revision_manual.json`).',
          '3. Reglas de combate por familia en el checklist (escudo delante, estela solo en el impacto, nada de estela '
          'en bloqueos, cuerda y flecha del arco, peso del hacha) que crecen con cada arma nueva.',
          '4. Bucle con el productor: el auditor pide correcciones concretas por fotograma y revisa de nuevo; '
          'no aprueba por presión ni por tiempo invertido.',
          '5. Correcciones solo con permiso de Lomi, en copias versionadas (`AUDITORIA/correcciones/<ID>/vN/`), '
          'primero por partes de sus celdas y si no, píxel a píxel con sus píxeles.',
          '6. Re-auditoría de todo lo aprobado cuando cambie una norma (como la de poses por partes del 13/12).',
          '', 'Procedimiento completo: `tools/anim/auditor/PROCEDIMIENTO.md`.', '']
    ruta = os.path.join(salida, 'informe_auditoria.md')
    open(ruta, 'w').write('\n'.join(L))
    est = {rid: estado_final(rid, auto, man) for rid in auto}
    json.dump(est, open(os.path.join(salida, 'estados.json'), 'w'), ensure_ascii=False, indent=1)
    return ruta


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--salida', default=AUD)
    a = ap.parse_args()
    os.makedirs(a.salida, exist_ok=True)
    auto, man = cargar(a.salida)
    print(informe(auto, man, a.salida))
    print(hoja(auto, man, a.salida))
    subprocess.run([sys.executable, os.path.join(AQUI, 'galeria.py'), '--por-familia', '--unicos', '--escala', '3',
                    '--salida', os.path.join(a.salida, 'galeria')], check=True)


if __name__ == '__main__':
    main()
