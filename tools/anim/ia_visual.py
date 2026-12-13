"""Etapa C (opcional): poses nuevas propuestas por un modelo visual, con corrección y validación.

No está conectado por defecto: hace falta una clave. Sin clave, el sistema sigue con reutilización (A),
adaptación (B) y composición (D), y los fotogramas que pidan una pose que no existe van a revisión.

Proveedor: API de Gemini (Google AI Studio), modelo de imagen con imágenes de referencia.
  - Configuración: variable de entorno GEMINI_API_KEY (clave de https://aistudio.google.com/apikey) y,
    opcional, BELATROSS_MODELO_IMAGEN (por defecto gemini-3.1-flash-lite-image).
  - Coste aproximado (tarifa estándar, dic. 2026): 0,0336 $ por imagen de 1K en los modelos más baratos
    (gemini-3.1-flash-lite-image, gemini-nano-banana-3); sin nivel gratuito para imagen. Una pose nueva
    suele necesitar 2-4 intentos: ~0,07-0,14 $ por pose.
El modelo NO conserva el pixel art por sí solo: su salida se trata como un boceto. normalizar_pose() la
recorta, la reduce a la escala del personaje, la cuantiza a su paleta de 6 tonos, binariza el alfa, rehace el
contorno de 1 px y apoya los pies en (36, 69). validar_pose() la compara con la anatomía de la auditoría.

Uso: python3 tools/anim/ia_visual.py --probar     (prueba la corrección sin API, con poses degradadas)
"""
import base64, io, json, os, sys, urllib.request
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *  # noqa

MODELO = os.environ.get('BELATROSS_MODELO_IMAGEN', 'gemini-3.1-flash-lite-image')
URL = 'https://generativelanguage.googleapis.com/v1beta/models/{m}:generateContent'


def disponible():
    return bool(os.environ.get('GEMINI_API_KEY'))


def proponer_pose(descripcion, referencias, intentos=3):
    """Pide al modelo una pose nueva. Devuelve lista de imágenes PIL (bocetos) o [] si no hay proveedor."""
    if not disponible():
        registrar('ia_no_disponible', motivo='sin GEMINI_API_KEY', pedido=descripcion)
        return []
    partes = [{'text': (
        'Pixel art sprite, side view facing right, on a flat pure magenta (#FF00FF) background, ONE full-body character. '
        'Keep EXACTLY the same character as the reference sprites: same head size, proportions, outline, '
        'shading and palette. Do not redesign. New pose: ' + descripcion)}]
    for r in referencias:
        b = io.BytesIO()
        Image.open(r).convert('RGBA').save(b, 'PNG')
        partes.append({'inline_data': {'mime_type': 'image/png', 'data': base64.b64encode(b.getvalue()).decode()}})
    cuerpo = json.dumps({'contents': [{'parts': partes}],
                         'generationConfig': {'responseModalities': ['IMAGE']}}).encode()
    salida = []
    for _ in range(intentos):
        req = urllib.request.Request(URL.format(m=MODELO), data=cuerpo, method='POST',
                                     headers={'Content-Type': 'application/json',
                                              'x-goog-api-key': os.environ['GEMINI_API_KEY']})
        try:
            with urllib.request.urlopen(req, timeout=120) as resp:
                d = json.loads(resp.read())
        except Exception as e:
            registrar('ia_error', modelo=MODELO, error=str(e))
            continue
        for c in d.get('candidates', []):
            for p in c.get('content', {}).get('parts', []):
                datos = p.get('inline_data') or p.get('inlineData')
                if datos:
                    salida.append(Image.open(io.BytesIO(base64.b64decode(datos['data']))))
    registrar('ia_pose', modelo=MODELO, pedido=descripcion, referencias=referencias, imagenes=len(salida))
    return salida


def _quitar_fondo(a):
    if (a[..., 3] < 255).mean() > 0.05:
        a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
        return a
    esquinas = np.array([a[0, 0, :3], a[0, -1, :3], a[-1, 0, :3], a[-1, -1, :3]], int)
    fondo = np.median(esquinas, 0)
    dist = np.abs(a[..., :3].astype(int) - fondo).sum(-1)
    a[..., 3] = np.where(dist > 40, 255, 0)
    return a


def normalizar_pose(img, alto_objetivo=42):
    """Boceto (cualquier tamaño) -> celda 72x72 con la paleta, el contorno y el apoyo del personaje."""
    a = _quitar_fondo(np.array(img.convert('RGBA')))
    b = caja(a)
    if b is None:
        return None
    x0, y0, x1, y1 = b
    fig = Image.fromarray(a[y0:y1, x0:x1])
    esc = alto_objetivo / float(y1 - y0)
    w, h = max(1, round((x1 - x0) * esc)), max(1, round((y1 - y0) * esc))
    # reducción por caja (media de cada bloque), luego alfa binario: sin antialias
    rgb = np.array(fig.convert('RGBA').resize((w, h), Image.BOX))
    rgb[..., 3] = np.where(rgb[..., 3] >= 128, 255, 0)
    # paleta: el contorno y la línea interior se rehacen; aquí se cuantiza el relleno a los 4 tonos claros
    rellenos = np.array([PALETA_PJ[k] for k in ('luz', 'medio', 'sombra', 'sombra_honda', 'linea')], int)
    op = rgb[..., 3] > 0
    px = rgb[op][:, :3].astype(int)
    idx = ((px[:, None, :] - rellenos[None]) ** 2).sum(-1).argmin(1)
    rgb[op, :3] = rellenos[idx]
    # contorno de 1 px por fuera de la silueta (como en la hoja)
    borde = np.zeros_like(op)
    borde[1:] |= op[:-1]; borde[:-1] |= op[1:]; borde[:, 1:] |= op[:, :-1]; borde[:, :-1] |= op[:, 1:]
    # los píxeles exteriores de la figura pasan a contorno
    interior = op.copy()
    interior[1:] &= op[:-1]; interior[:-1] &= op[1:]; interior[:, 1:] &= op[:, :-1]; interior[:, :-1] &= op[:, 1:]
    rgb[op & ~interior, :3] = CONTORNO
    out = np.zeros((CELDA, CELDA, 4), np.uint8)
    cx = PIE[0] - w // 2
    cy = PIE[1] - h
    ys, xs = slice(max(0, cy), min(CELDA, cy + h)), slice(max(0, cx), min(CELDA, cx + w))
    out[ys, xs] = rgb[ys.start - cy:ys.stop - cy, xs.start - cx:xs.stop - cx]
    return out


def validar_pose(c, referencias_celdas):
    """Comprueba una pose nueva contra la anatomía medida. Devuelve (ok, detalles)."""
    from auditar import medir_pose, iou
    if c is None:
        return False, {'vacía': True}
    anat = leer_json(ruta_prod('catalogo', 'anatomia.json'))
    m = medir_pose(c)
    if m is None:
        return False, {'vacía': True}
    pdp = anat['poses_de_pie']
    cols = set(colores(c))
    det = {'alto': m['alto'], 'rango_alto': [pdp['alto_min'], pdp['alto_max']],
           'colores_fuera': len(cols - set(PALETA_PJ.values())),
           'pct_contorno': float(m['pct_contorno']), 'pie_y': m['pie_y']}
    mejor = max((iou(c, r) for r in referencias_celdas), default=0.0)
    det['parecido_max'] = round(float(mejor), 3)
    from auditar import medir_pose as mp
    pies_ref = [mp(r)['pie_y'] for r in referencias_celdas if r[..., 3].any()]
    pie_ref = int(np.median(pies_ref)) if pies_ref else PIE[1] + 1
    det['pie_ref'] = pie_ref
    ok = (pdp['alto_min'] - 2 <= m['alto'] <= pdp['alto_max'] + 2 and det['colores_fuera'] == 0
          and abs(m['pie_y'] - pie_ref) <= 3 and mejor >= 0.45 and 0.15 <= m['pct_contorno'] <= 0.6)
    return ok, det


def probar():
    """Sin API: degrada poses reales como lo haría un modelo (x8, suavizado, fondo, colores cercanos)
    y comprueba que normalizar_pose las devuelve al estándar y validar_pose las acepta."""
    from PIL import ImageFilter
    hoja = rgba(os.path.join(PROD, 'ORIGINAL', 'heroe_poses.png'))
    from auditar import iou
    res = []
    for i in (0, 31, 43, 45, 60):
        c = celda(hoja, i)
        b = caja(c)
        grande = Image.fromarray(c).resize((CELDA * 8, CELDA * 8), Image.NEAREST).filter(ImageFilter.GaussianBlur(3))
        fondo = Image.new('RGBA', grande.size, (255, 0, 255, 255))  # croma pedido en el prompt
        fondo.alpha_composite(grande)
        ruido = np.array(fondo).astype(int)
        ruido[..., :3] += np.random.default_rng(i).integers(-12, 12, ruido[..., :3].shape)
        boceto = Image.fromarray(np.clip(ruido, 0, 255).astype(np.uint8))
        n = normalizar_pose(boceto, alto_objetivo=b[3] - b[1])
        ok, det = validar_pose(n, [c])
        res.append((i, ok, round(iou(n, c), 3), det))
        print(f'pose {i}: válida={ok} parecido con el original={iou(n, c):.3f} {det}')
    # y una que NO debe pasar: un rectángulo
    mal = np.zeros((400, 200, 4), np.uint8)
    mal[:, :] = (255, 0, 0, 255)
    n = normalizar_pose(Image.fromarray(mal))
    ok, det = validar_pose(n, [celda(hoja, 0)])
    print('rectángulo rojo: válida =', ok, det)
    return all(r[1] for r in res) and not ok


if __name__ == '__main__':
    if '--probar' in sys.argv:
        sys.exit(0 if probar() else 1)
    print('proveedor disponible:', disponible(), '· modelo:', MODELO)
