"""Utilidades comunes del sistema de animaciones de Belatross (rutas, paleta, hojas, registro).

Todo trabaja sobre copias: los recursos originales solo se leen.
"""
import datetime, hashlib, json, os
import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROD = os.path.join(RAIZ, 'produccion_anim')
ETAPAS = ['ORIGINAL', 'REFERENCES', 'WORKING', 'GENERATED', 'VALIDATED', 'APPROVED', 'REJECTED']
ARCHIVOS_PROYECTO = '/mnt/project-files/belatross'

# Hoja maestra del juego (12 x 12 celdas de 72 px). Pies en (36, 69) de cada celda.
HOJA_MAESTRA = os.path.join(RAIZ, 'assets/sprites/heroe_poses.png')
CELDA = 72
COLUMNAS = 12
PIE = (36, 69)

# Paleta del personaje (medida en la auditoría): luz, medio, sombra, sombra honda, línea interior, contorno.
PALETA_PJ = {
    'luz': (245, 245, 251), 'medio': (200, 200, 206), 'sombra': (150, 150, 156),
    'sombra_honda': (95, 95, 101), 'linea': (40, 40, 46), 'contorno': (22, 20, 30),
}
CONTORNO = PALETA_PJ['contorno']


def ruta_prod(*partes):
    p = os.path.join(PROD, *partes)
    os.makedirs(os.path.dirname(p) if os.path.splitext(p)[1] else p, exist_ok=True)
    return p


def asegurar_estructura():
    os.makedirs(PROD, exist_ok=True)
    # Godot no debe importar nada de producción: solo lo exportado a assets/ y animaciones/
    open(os.path.join(PROD, '.gdignore'), 'a').close()
    for e in ETAPAS:
        os.makedirs(os.path.join(PROD, e), exist_ok=True)


def sha256(ruta):
    h = hashlib.sha256()
    with open(ruta, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()


def leer_json(ruta, defecto=None):
    if not os.path.exists(ruta):
        return defecto
    with open(ruta, encoding='utf-8') as f:
        return json.load(f)


def escribir_json(ruta, datos):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, 'w', encoding='utf-8') as f:
        json.dump(datos, f, ensure_ascii=False, indent=1)
        f.write('\n')


def ahora():
    return datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')


def registrar(evento, **datos):
    """Registro de producción (qué originales, qué herramientas/modelos y qué resultado)."""
    ruta = ruta_prod('registro', 'registro.jsonl')
    with open(ruta, 'a', encoding='utf-8') as f:
        f.write(json.dumps({'t': ahora(), 'evento': evento, **datos}, ensure_ascii=False) + '\n')


def rgba(ruta):
    return np.array(Image.open(ruta).convert('RGBA'))


def celda(hoja, i, c=CELDA, cols=COLUMNAS):
    x, y = (i % cols) * c, (i // cols) * c
    return hoja[y:y + c, x:x + c].copy()


def caja(a):
    """Caja (x0, y0, x1, y1) de los píxeles opacos, o None."""
    ys, xs = np.nonzero(a[..., 3] > 0)
    if len(xs) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def colores(a):
    m = a[..., 3] > 0
    if not m.any():
        return {}
    px = a[m][:, :3]
    u, n = np.unique(px.reshape(-1, 3), axis=0, return_counts=True)
    return {tuple(int(v) for v in c): int(k) for c, k in zip(u, n)}
