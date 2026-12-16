"""Combos del héroe más fluidos: añade fotogramas de barrido (smear) a la hoja de poses y reparte
los golpes que Lomi montó en el Editor de sprites en 9 golpes sueltos (3 combos de 3).

- Amplía assets/sprites/heroe_poses.png de 10 a 12 filas. Los fotogramas nuevos (120 en adelante) son
  barridos: el puño o el pie que golpea deja un trazo sólido que se estrecha hacia atrás, como en los
  juegos de lucha 2D. El cuerpo es el dibujo de Lomi sin tocar; solo se pinta el trazo detrás.
- Escribe también las técnicas (neutra, arriba, abajo, lado) con el mismo criterio.
- Escribe en animaciones/heroe_poses.json los golpes golpe1_1..golpe3_3 (24 fps; los fotogramas repetidos
  son pausas: anticipación, impacto que se mantiene y recuperación) y quita golpe1/2/3, que eran el combo entero.

Uso: python3 tools/golpes_fluidos.py   (se puede repetir: parte siempre de las 10 filas originales)
"""
import json, os
import numpy as np
from PIL import Image

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HOJA = os.path.join(R, 'assets/sprites/heroe_poses.png')
JSON = os.path.join(R, 'animaciones/heroe_poses.json')
C, COLS, FILAS_ORIG, FILAS = 72, 12, 10, 12

# barrido nuevo -> (fotograma de impacto, zona del puño/pie (x0, y0, x1, y1), dirección del trazo, largo)
BARRIDOS = {
    120: (60, (40, 34, 58, 48), (-1, 0), 14),      # directo (combo 1, golpe 1)
    121: (62, (42, 32, 56, 45), (-1, 0.6), 12),    # cruzado hacia arriba (combo 1, golpe 2)
    122: (63, (46, 40, 60, 52), (-1, 0.25), 16),   # embestida final (combo 1, golpe 3)
    123: (80, (48, 34, 64, 47), (-1, 0.5), 14),    # patada lateral extendida (combo 2, golpe 2)
    124: (79, (42, 36, 58, 48), (-1, 0.4), 10),    # patada lateral subiendo (combo 2, golpe 2)
    125: (89, (44, 28, 56, 40), (-1, 0.7), 12),    # gancho (combo 3, golpe 2)
    126: (100, (44, 38, 54, 50), (-1, 0), 14),     # puño cargado (combo 3, golpe 1)
    127: (104, (44, 34, 60, 46), (-1, 0), 12),     # mano que lanza la técnica neutra
}

# 24 fps. Cada golpe: anticipación -> barrido -> impacto mantenido -> recuperación.
FPS = 24
GOLPES = {
    # combo 1 (golpear): directo, cruzado y embestida, de las poses de golpe1 de Lomi (60, 61, 59, 62, 63)
    'golpe1_1': [98, 98, 120, 60, 60, 60, 98, 98],
    'golpe1_2': [61, 61, 61, 121, 62, 62, 62, 62, 59, 59],
    'golpe1_3': [59, 59, 59, 59, 122, 63, 63, 63, 63, 63, 63, 98, 98],
    # combo 2 (abajo + golpear): barrido bajo, patada lateral y patada en giro, de golpe2 (70-80)
    'golpe2_1': [78, 78, 70, 70, 70, 70, 78, 78],
    'golpe2_2': [72, 72, 71, 71, 124, 79, 123, 80, 80, 80, 80, 77, 77],
    'golpe2_3': [78, 78, 78, 74, 74, 73, 73, 73, 73, 77, 77],
    # combo 3 (arriba + golpear): puño cargado, gancho y rodillazo con salto, de golpe3 (98-103, 89)
    'golpe3_1': [98, 98, 99, 99, 99, 126, 100, 100, 100, 100, 98],
    'golpe3_2': [98, 125, 89, 89, 89, 89, 98, 98],
    'golpe3_3': [98, 98, 101, 101, 101, 101, 102, 102, 102, 103, 103, 103, 103],
}

# Técnicas (mismo criterio): preparación, fotograma en que sale el elemento, se mantiene y vuelve a la guardia.
# El fotograma de salida de cada una está en Heroe.SALIDA_TECNICA: ahí se lanza el efecto.
TECNICAS = {
    'tecnica': [81, 81, 81, 82, 82, 82, 85, 85, 127, 104, 104, 104, 104, 104, 104, 98, 98],      # neutra
    'tecnica_arriba': [81, 81, 81, 114, 114, 110, 110, 108, 108, 107, 107, 107, 107, 107, 98, 98],
    'tecnica_abajo': [81, 81, 81, 83, 83, 88, 88, 103, 103, 103, 103, 103, 103, 1, 1],
    'tec_cortina': [0, 1, 1, 1, 92, 92, 92, 90, 90, 90, 90, 90, 90, 90, 98, 98],                   # arriba
    'tec_oleada': [0, 0, 92, 92, 92, 1, 1, 1, 1, 1, 1, 1, 1, 1, 98, 98],                           # abajo
    'tec_embestida': [81, 81, 81, 58, 58, 59, 76, 76, 76, 76, 76, 76, 63, 63, 63, 98],             # lado
}


def _erosion(m):
    r = m.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        r &= np.roll(np.roll(m, dy, 0), dx, 1)
    return r


def barrido(B, zona, d, largo):
    x0, y0, x1, y1 = zona
    mb = B[..., 3] > 0
    m = np.zeros_like(mb)
    m[y0:y1, x0:x1] = mb[y0:y1, x0:x1]
    u = np.array(d, float)
    u /= np.linalg.norm(u)
    trazo = np.zeros_like(mb)
    claro = np.zeros_like(mb)
    cur = m.copy()
    for s in range(1, largo + 1):
        if s in (int(largo * 0.45), int(largo * 0.75)):
            cur = _erosion(cur)  # el trazo se estrecha hacia la cola
        if not cur.any():
            break
        sh = np.roll(np.roll(cur, int(round(u[1] * s)), 0), int(round(u[0] * s)), 1)
        trazo |= sh
        if s < largo * 0.45:
            claro |= sh
    trazo &= ~mb
    out = np.zeros_like(B)
    # grises claros: el sombreador de piel los cambia al tono elegido, igual que el cuerpo
    out[trazo] = [214, 217, 228, 255]
    out[trazo & claro] = [246, 247, 251, 255]
    borde = np.zeros_like(trazo)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        borde |= np.roll(np.roll(trazo, dy, 0), dx, 1)
    borde &= ~trazo & ~mb
    out[borde] = [34, 34, 46, 255]
    out[mb] = B[mb]
    return out


def main():
    img = np.array(Image.open(HOJA).convert('RGBA'))
    img = img[:FILAS_ORIG * C]  # parte de la hoja original
    hoja = np.zeros((FILAS * C, COLS * C, 4), np.uint8)
    hoja[:FILAS_ORIG * C] = img

    def celda(i):
        r, c = divmod(i, COLS)
        return hoja[r * C:(r + 1) * C, c * C:(c + 1) * C]

    for nuevo, (f, zona, d, largo) in BARRIDOS.items():
        celda(nuevo)[:] = barrido(celda(f).copy(), zona, d, largo)
    Image.fromarray(hoja).save(HOJA, optimize=True)

    datos = json.load(open(JSON))
    datos['filas'] = FILAS
    anims = datos['animaciones']
    for viejo in ('golpe1', 'golpe2', 'golpe3'):
        anims.pop(viejo, None)
    for nombre, fotos in list(GOLPES.items()) + list(TECNICAS.items()):
        anims[nombre] = {'fotogramas': fotos, 'fps': float(FPS), 'bucle': False}
    datos['animaciones'] = dict(sorted(anims.items()))
    json.dump(datos, open(JSON, 'w'), indent=1, ensure_ascii=False)
    open(JSON, 'a').write('\n')
    print('hoja', hoja.shape, '-> animaciones', len(datos['animaciones']))


if __name__ == '__main__':
    main()
