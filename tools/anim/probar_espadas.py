"""Prueba de que las animaciones de espada a dos manos sirven para CUALQUIER espada larga.

Crea un juego de espadas de prueba muy distintas (largo, ancho, guarda, mango, colores, dibujadas en
horizontal o en vertical, con la punta a un lado o al otro) como PNG sueltos, las mete en ENTRADA y deja
que el pipeline haga todo solo: detecta que son espadas, si son largas (dos manos) o no, el punto de
agarre (centro del mango), el tamaño y la orientación, las registra en datos/armas y produce y valida las
5 animaciones a dos manos con cada una. Después hace una hoja con todas y un informe de las que no encajan.

Trabaja SIEMPRE en una copia del repositorio (no toca el juego):
  cp -r . /tmp/copia && rm -rf /tmp/copia/.git && python3 /tmp/copia/tools/anim/probar_espadas.py --salida /ruta/resultados
Para mirar en Godot: godot --headless --fixed-fps 60 --path /tmp/copia res://tools/prueba_espadas.tscn -- --comprobar
También acepta PNG propios: --png espada1.png espada2.png (se prueban junto a las de ejemplo).
"""
import argparse, glob, json, os, shutil, sys
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa
import armas as A

ACERO = {"hoja_luz": "#eef2f8", "hoja_medio": "#b4bccc", "hoja_sombra": "#7c8598", "contorno": "#16141e"}
# nombre: (hoja_largo, hoja_ancho, guarda_ancho, guarda_grueso, mango, pomo, colores extra, orientación)
VARIANTES = {
    'espada_larga': (24, 4, 9, 2, 7, 2, {}, 'derecha'),
    'espada_bastarda': (27, 4, 11, 2, 8, 2, {"guarda_luz": "#c8ccd8", "guarda_sombra": "#7c8598"}, 'arriba'),
    'katana': (26, 3, 5, 1, 9, 1, {"mango_luz": "#3a3550", "mango_sombra": "#24203a", "guarda_luz": "#d8b050"}, 'izquierda'),
    'claymore': (30, 5, 13, 2, 9, 2, {"guarda_luz": "#a8b0c0", "guarda_sombra": "#606878"}, 'abajo'),
    'espada_negra': (25, 4, 10, 2, 7, 2, {"hoja_luz": "#9088a8", "hoja_medio": "#5c5474", "hoja_sombra": "#3a3450",
                                          "guarda_luz": "#c04050", "guarda_sombra": "#7a2030"}, 'derecha'),
    'espada_mango_corto': (24, 4, 9, 2, 4, 1, {}, 'derecha'),   # debe salir: mango corto para dos manos
    'espada_ancha': (17, 5, 9, 2, 5, 2, {}, 'derecha'),         # espada corta: a una mano, no entra en las de dos
    'espada_gigante': (40, 6, 15, 3, 10, 3, {}, 'derecha'),     # demasiado larga para el lienzo
}


def png_espada(nombre, v, dest):
    L, w, gw, gg, m, p, cols, orient = v
    c = dict(ACERO, guarda_luz="#e0b450", guarda_sombra="#9a6a28", mango_luz="#8a5634", mango_sombra="#5a3420")
    c.update(cols)
    arma = {'id': nombre, 'familia': 'espada', 'colores': c,
            'dimensiones_px': {'hoja_largo': L, 'hoja_ancho': w, 'guarda_ancho': gw, 'guarda_grueso': gg,
                               'mango_largo': m, 'pomo': p}}
    tam = (gw + 8, L + gg + m + p + 10)
    capa = A.dibujar(arma, (m // 2 + p + 4, tam[0] // 2), {'angulo': 0}, tam)
    b = caja(capa)
    capa = capa[b[1]:b[3], b[0]:b[2]]
    if orient == 'izquierda':
        capa = capa[:, ::-1]
    elif orient == 'arriba':
        capa = np.rot90(capa, 1)
    elif orient == 'abajo':
        capa = np.rot90(capa, -1)
    Image.fromarray(np.ascontiguousarray(capa)).save(dest)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--salida', required=True)
    ap.add_argument('--png', nargs='*', default=[])
    a = ap.parse_args()
    if os.path.isdir(os.path.join(RAIZ, '.git')):
        sys.exit('ejecútalo en una copia del repositorio sin .git (cp -r . /tmp/copia && rm -rf /tmp/copia/.git)')
    os.makedirs(a.salida, exist_ok=True)
    entrada = os.path.join(PROD, 'ENTRADA')
    os.makedirs(entrada, exist_ok=True)
    for n, v in VARIANTES.items():
        png_espada(n, v, os.path.join(entrada, n + '.png'))
        shutil.copy2(os.path.join(entrada, n + '.png'), os.path.join(a.salida, 'espada_' + n + '.png') if not n.startswith('espada') else os.path.join(a.salida, n + '.png'))
    for r in a.png:
        shutil.copy2(r, entrada)
    import pipeline
    lote = pipeline.ejecutar(todo=True)
    # resultados por espada
    recs = [r for r in sorted(glob.glob(ruta_prod('recetas', '*-2M.json')))]
    rids = [os.path.basename(r)[:-5] for r in recs]
    filas, informe = [], ['# Espadas probadas con las animaciones a dos manos', '']
    nombres = [os.path.splitext(os.path.basename(f))[0] for f in sorted(glob.glob(os.path.join(entrada, '*.png')))]
    nombres = ['mandoble'] + nombres
    for n in nombres:
        arma = leer_json(os.path.join(A.DIR_ARMAS, n + '.json'))
        if arma is None:
            informe.append(f'- **{n}**: no se reconoció como arma')
            continue
        if arma['familia'] != 'espada' or arma['empunadura'] != 'dos_manos':
            informe.append(f"- **{n}**: {arma['familia']}, {arma['empunadura'].replace('_', ' ')} → no usa las animaciones a dos manos "
                           f"(largo {arma.get('dimensiones_px', {}).get('largo', '?')} px)")
            continue
        estado, fallos = {}, []
        for rid in rids:
            for etapa in ('APPROVED', 'VALIDATED', 'REJECTED'):
                v = leer_json(os.path.join(PROD, etapa, rid, n, 'validacion.json'))
                if v:
                    estado[rid] = etapa
                    if etapa == 'REJECTED':
                        fallos += [f"{rid}: {p['prueba']} {p.get('detalle', '')}".strip() for p in v.get('pruebas', []) if not p['ok']]
                    break
        bien = all(e != 'REJECTED' for e in estado.values()) and len(estado) == len(rids)
        mango = arma.get('mango_px') or arma.get('dimensiones_px', {}).get('mango_largo')
        largo = arma.get('dimensiones_px', {}).get('largo') or A.largo_total(arma)
        informe.append(f"- **{n}**: {'ENCAJA' if bien else 'NO ENCAJA'} · largo {largo} px, mango {mango} px, agarre {arma.get('sprite_agarre', 'centro del mango')}"
                       + ('' if bien else ' · ' + '; '.join(sorted(set(fallos)))[:400]))
        filas.append((n, bien))
    informe += ['', '## Lote del pipeline', '', open(ruta_prod('registro', 'ultimo_lote.md'), encoding='utf-8').read()]
    open(os.path.join(a.salida, 'informe_espadas.md'), 'w', encoding='utf-8').write('\n'.join(informe) + '\n')
    hoja(filas, rids, a.salida)
    print('\n'.join(informe[:len(nombres) + 2]))


def hoja(filas, rids, salida, esc=2):
    """Hoja de contacto: una fila por espada; columnas = fotogramas clave de las 5 animaciones."""
    claves = {'ESP-01-2M': [0], 'ESP-03-2M': [2, 6, 7], 'ESP-04-2M': [2, 7], 'ESP-05-2M': [2, 6], 'ESP-06-2M': [3]}
    cols = [(r, f) for r in rids for f in claves.get(r, [0])]
    W, H = 128, 96
    cw, ch = 128, 80  # lienzo entero (sin la franja vacía de arriba)
    x0, y0 = 0, 16
    img = Image.new('RGBA', (160 + len(cols) * cw * esc, 20 + len(filas) * ch * esc), (40, 46, 62, 255))
    d = ImageDraw.Draw(img)
    for k, (r, f) in enumerate(cols):
        d.text((160 + k * cw * esc + 4, 4), f'{r} f{f}', fill=(255, 220, 120))
    for j, (n, bien) in enumerate(filas):
        y = 20 + j * ch * esc
        d.text((6, y + 8), n, fill=(255, 255, 255))
        d.text((6, y + 24), 'ENCAJA' if bien else 'NO ENCAJA', fill=(120, 230, 140) if bien else (255, 110, 90))
        for k, (r, f) in enumerate(cols):
            src = None
            for etapa in ('APPROVED', 'VALIDATED', 'REJECTED'):
                p = os.path.join(PROD, etapa, r, n, 'hoja_completa.png')
                if os.path.exists(p):
                    src = p
                    break
            if not src:
                continue
            h = Image.open(src).convert('RGBA')
            c = h.crop(((f % 8) * W + x0, (f // 8) * H + y0, (f % 8) * W + x0 + cw, (f // 8) * H + y0 + ch))
            bg = Image.new('RGBA', c.size, (214, 222, 234, 255))
            bg.alpha_composite(c)
            img.alpha_composite(bg.resize((cw * esc, ch * esc), Image.NEAREST), (160 + k * cw * esc, y))
    img.save(os.path.join(salida, 'hoja_espadas.png'))


if __name__ == '__main__':
    main()
