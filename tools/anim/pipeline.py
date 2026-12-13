"""Herramienta automática: detecta recursos nuevos o cambiados y produce, valida y exporta lo que toque.

Pasos (cada trabajo es independiente: si uno falla se registra y se sigue con los demás):
  1. Detecta archivos nuevos o cambiados en produccion_anim/ENTRADA/ (PNG de armas y JSON de metadatos),
     en produccion_anim/datos/armas/ y en produccion_anim/recetas/ (por su SHA-256).
  2. Clasifica cada PNG (arma o no), su familia (nombre del archivo o forma) y su empuñadura (largo).
  3. Crea los metadatos del arma (dimensiones, punto de agarre, alcance) en datos/armas/<id>.json.
  4. Busca las animaciones compatibles de su familia (recetas con la misma familia y empuñadura).
  5. Las que necesitan poses nuevas (p. ej. dos manos sin receta) se apuntan en registro/pendientes.json;
     con GEMINI_API_KEY se pedirían propuestas a ia_visual.py.
  6-9. Produce los fotogramas, los valida (con corrección automática) y exporta a Godot.
  10. Actualiza el catálogo (animaciones/armas/catalogo.json) y escribe registro/ultimo_lote.md.

Uso:
  python3 tools/anim/pipeline.py               una pasada
  python3 tools/anim/pipeline.py --todo        rehace todo aunque no haya cambios
  nohup python3 tools/anim/pipeline.py --vigilar 30 > produccion_anim/registro/vigilar.log 2>&1 &
"""
import argparse, glob, os, re, shutil, sys, time, traceback
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa
import armas as A

ENTRADA = os.path.join(PROD, 'ENTRADA')
ESTADO = os.path.join(PROD, 'registro', 'estado_pipeline.json')
PALABRAS = {'espada': ['espada', 'sword', 'katana', 'sable', 'mandoble', 'florete', 'claymore', 'montante', 'bastarda', 'estoque', 'tizona'],
            'hacha': ['hacha', 'axe'], 'lanza': ['lanza', 'spear', 'pica', 'alabarda'],
            'arco': ['arco', 'bow'], 'baston': ['baston', 'bastón', 'staff', 'vara']}
HERRAMIENTAS = ['producir.py', 'armas.py', 'validar.py', 'poses.py']
LARGAS = ['larga', 'mandoble', 'claymore', 'bastarda', 'katana', 'montante', 'greatsword', 'longsword', 'zweih']


def huella_herramientas():
    return {h: sha256(os.path.join(os.path.dirname(os.path.abspath(__file__)), h)) for h in HERRAMIENTAS}


def familia_de(nombre, a):
    n = nombre.lower()
    for f, ps in PALABRAS.items():
        if any(p in n for p in ps):
            return f, 'nombre'
    b = caja(a)
    largo = max(b[2] - b[0], b[3] - b[1])
    ancho = min(b[2] - b[0], b[3] - b[1])
    perfil = (a[..., 3] > 0).sum(1 if a.shape[0] > a.shape[1] else 0)
    if largo > 44 and perfil.max() < 3 * np.median(perfil):
        return 'lanza', 'forma (muy larga, sin guarda)'
    if ancho >= largo * 0.35:
        return 'hacha', 'forma (cabeza ancha)'
    return 'espada', 'forma (larga y estrecha)'


def clasificar_png(ruta):
    """Devuelve metadatos de arma a partir de un PNG, o None si no parece un arma."""
    a = np.array(Image.open(ruta).convert('RGBA'))
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
    b = caja(a)
    if b is None:
        return None, 'imagen vacía'
    x0, y0, x1, y1 = b
    w, h = x1 - x0, y1 - y0
    if max(w, h) < 2.4 * min(w, h) or max(w, h) > 80:
        return None, f'no parece un arma suelta ({w}x{h} px)'
    a = a[y0:y1, x0:x1]
    arriba = h > w
    perfil = (a[..., 3] > 0).sum(1 if arriba else 0)  # ancho a lo largo del eje largo
    n = len(perfil)
    # la punta es el extremo más estrecho (si empatan, el más largo desde la parte más ancha = la guarda)
    ini, fin = perfil[:3].mean(), perfil[-3:].mean()
    if abs(ini - fin) < 0.5:
        punta_al_inicio = int(np.argmax(perfil)) > n / 2
    else:
        punta_al_inicio = ini < fin
    # agarre: centro del mango, entre el pomo y la guarda (la parte más ancha cerca del pomo)
    p_pomo = perfil[::-1] if punta_al_inicio else perfil
    zona = p_pomo[:max(3, int(n * 0.45))]
    guarda = int(np.argmax(zona)) if zona.max() > np.median(p_pomo) else int(n * 0.24)
    pos = max(1, guarda // 2)
    mango = max(0, guarda - 2)  # sin contorno ni pomo
    eje = n - 1 - pos if punta_al_inicio else pos
    linea = a[eje, :, 3] if arriba else a[:, eje, 3]
    centro = int(np.nonzero(linea)[0].mean()) if linea.any() else (w // 2 if arriba else h // 2)
    if arriba:
        if not punta_al_inicio:
            a = a[::-1]
            eje = n - 1 - eje
        agarre, orient = [centro, eje], 'arriba'
    else:
        if punta_al_inicio:
            a = a[:, ::-1]
            eje = n - 1 - eje
        agarre, orient = [eje, centro], 'derecha'
    nombre = os.path.splitext(os.path.basename(ruta))[0]
    ident = re.sub(r'[^a-z0-9_]', '_', nombre.lower()).strip('_')
    fam, motivo = familia_de(nombre, a)
    fams = leer_json(ruta_prod('datos', 'familias.json'))
    lm = fams[fam]['largo_max']
    # espada larga (por nombre o por largo) = a dos manos; el resto de espadas, a una
    larga = fam == 'espada' and (any(p in nombre.lower() for p in LARGAS) or n >= fams[fam].get('largo_min_dos_manos', 26))
    emp = 'dos_manos' if larga or ('una_mano' in lm and n > lm['una_mano']) else 'una_mano'
    dest = ruta_prod('ORIGINAL', 'armas', ident + '.png')
    Image.fromarray(a).save(dest)
    meta = {'id': ident, 'nombre': nombre.replace('_', ' ').capitalize(), 'familia': fam, 'empunadura': emp,
            'manos': ['delantera'] if emp == 'una_mano' else ['delantera', 'trasera'],
            'dimensiones_px': {'largo': int(n), 'ancho': int(min(w, h))},
            'sprite': os.path.relpath(dest, PROD), 'sprite_orientacion': orient, 'sprite_agarre': agarre,
            'punto_agarre': f'detectado: centro del mango ({mango} px desde el pomo hasta la guarda)',
            'mango_px': int(mango),
            'posicion': {'en_mano': 'las dos manos en el mango' if emp == 'dos_manos' else 'mano delantera'},
            'alcance_px': int(n - pos), 'velocidad': 1.0 if n <= 30 else 0.85, 'dano_base': 8 + n // 6,
            'animaciones_compatibles': [], 'efectos': {'impacto': 'chispas_acero'}, 'asimetrica': False,
            'origen': f'{os.path.relpath(ruta, RAIZ)} (clasificado por {motivo})'}
    return meta, f'{fam} / {emp} por {motivo}'


def recetas():
    res = {}
    for r in glob.glob(ruta_prod('recetas', '*.json')):
        d = leer_json(r)
        res[d['id']] = d
    return res


def ejecutar(todo=False):
    asegurar_estructura()
    os.makedirs(ENTRADA, exist_ok=True)
    est = leer_json(ESTADO, {'archivos': {}, 'trabajos': {}})
    lote = {'inicio': ahora(), 'nuevos': [], 'trabajos': [], 'errores': [], 'pendientes': []}
    # 1-3) entrada
    for r in sorted(glob.glob(os.path.join(ENTRADA, '*'))):
        h = sha256(r)
        clave_r = os.path.relpath(r, PROD)
        if est['archivos'].get(clave_r) == h and not todo:
            continue
        try:
            if r.lower().endswith('.json'):
                d = leer_json(r)
                if 'familia' not in d or 'id' not in d:
                    raise ValueError('el JSON de arma necesita al menos id y familia')
                escribir_json(os.path.join(A.DIR_ARMAS, d['id'] + '.json'), d)
                lote['nuevos'].append(f"{os.path.basename(r)} → arma {d['id']} ({d['familia']})")
            elif r.lower().endswith('.png'):
                meta, motivo = clasificar_png(r)
                if meta is None:
                    lote['nuevos'].append(f'{os.path.basename(r)} → no clasificado: {motivo}')
                else:
                    escribir_json(os.path.join(A.DIR_ARMAS, meta['id'] + '.json'), meta)
                    lote['nuevos'].append(f"{os.path.basename(r)} → arma {meta['id']}: {motivo}")
            est['archivos'][clave_r] = h
        except Exception as e:
            lote['errores'].append({'archivo': r, 'error': str(e)})
            registrar('pipeline_error', archivo=r, error=str(e))
    # 4-9) trabajos: cada arma x cada receta compatible
    herr = huella_herramientas()
    rs = recetas()
    fams = leer_json(ruta_prod('datos', 'familias.json'))
    for ra in sorted(glob.glob(os.path.join(A.DIR_ARMAS, '*.json'))):
        arma = leer_json(ra)
        compatibles = [rid for rid, r in rs.items() if r['familia'] == arma['familia'] and r['empunadura'] == arma['empunadura']]
        familia_anims = fams.get(arma['familia'], {}).get('animaciones', {})
        hechas = {rs[rid].get('base_id', rid) for rid in compatibles}
        faltan = [k for k in familia_anims if k not in hechas]
        if faltan:
            lote['pendientes'].append({'arma': arma['id'], 'faltan': faltan,
                                       'motivo': f"sin receta para {arma['familia']} {arma['empunadura']}"})
        for rid in compatibles:
            clave = f"{rid}/{arma['id']}"
            huella = {'arma': sha256(ra), 'receta': sha256(ruta_prod('recetas', rid + '.json')), 'herramientas': herr}
            if 'sprite' in arma:
                huella['sprite'] = sha256(os.path.join(PROD, arma['sprite']))
            if est['trabajos'].get(clave, {}).get('huella') == huella and not todo:
                continue
            try:
                from producir import producir
                from validar import validar
                producir(rid, arma['id'])
                ok, destino = validar(rid, arma['id'])
                est['trabajos'][clave] = {'huella': huella, 'ok': ok, 'fecha': ahora()}
                lote['trabajos'].append({'trabajo': clave, 'resultado': 'validada' if ok else 'a revisión',
                                         'informe': os.path.relpath(os.path.join(destino, 'informe_validacion.md'), RAIZ)})
            except Exception as e:
                lote['errores'].append({'trabajo': clave, 'error': str(e), 'traza': traceback.format_exc()[-600:]})
                registrar('pipeline_error', trabajo=clave, error=str(e))
    # 10) exportar y catálogo
    try:
        from exportar import exportar
        exportar()
    except Exception as e:
        lote['errores'].append({'trabajo': 'exportar', 'error': str(e)})
    escribir_json(ESTADO, est)
    escribir_json(ruta_prod('registro', 'pendientes.json'), lote['pendientes'])
    lote['fin'] = ahora()
    md = [f"# Último lote ({lote['inicio']})", '', '## Nuevos'] + [f'- {n}' for n in lote['nuevos'] or ['ninguno']]
    md += ['', '## Trabajos'] + [f"- {t['trabajo']}: **{t['resultado']}** ({t['informe']})" for t in lote['trabajos']] + (['- nada que rehacer'] if not lote['trabajos'] else [])
    md += ['', '## Pendientes (necesitan receta o poses nuevas)'] + [f"- {p['arma']}: {', '.join(p['faltan'])} ({p['motivo']})" for p in lote['pendientes']]
    md += ['', '## Errores'] + ([f"- {e.get('trabajo', e.get('archivo'))}: {e['error']}" for e in lote['errores']] or ['- ninguno'])
    open(ruta_prod('registro', 'ultimo_lote.md'), 'w', encoding='utf-8').write('\n'.join(md) + '\n')
    registrar('pipeline', nuevos=len(lote['nuevos']), trabajos=len(lote['trabajos']), errores=len(lote['errores']))
    print('\n'.join(md))
    return lote


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--todo', action='store_true')
    ap.add_argument('--vigilar', type=int, default=0, help='segundos entre pasadas (0 = una sola)')
    a = ap.parse_args()
    if a.vigilar:
        while True:
            ejecutar(a.todo)
            a.todo = False
            time.sleep(a.vigilar)
    else:
        l = ejecutar(a.todo)
        sys.exit(1 if l['errores'] else 0)
